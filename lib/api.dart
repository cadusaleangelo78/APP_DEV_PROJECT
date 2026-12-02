import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'models.dart';

abstract interface class TrackFlowStorage {
  Future<String?> read({required String key});
  Future<void> write({required String key, required String value});
  Future<void> delete({required String key});
}

class FlutterTrackFlowStorage implements TrackFlowStorage {
  FlutterTrackFlowStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read({required String key}) => _storage.read(key: key);

  @override
  Future<void> write({required String key, required String value}) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete({required String key}) => _storage.delete(key: key);
}

class TrackFlowApi {
  TrackFlowApi({
    http.Client? client,
    TrackFlowStorage? storage,
    String? baseUrl,
    this.localOnly = false,
  })  : _client = client ?? http.Client(),
        _storage = storage ?? FlutterTrackFlowStorage(),
        baseUrl = baseUrl ??
            const String.fromEnvironment(
              'API_BASE_URL',
              defaultValue: 'http://192.168.1.39:3000/api',
            );

  final http.Client _client;
  final TrackFlowStorage _storage;
  final String baseUrl;
  final bool localOnly;
  String? _token;
  String? _cacheUserId;
  bool _isOffline = false;
  Map<String, dynamic>? _localData;

  bool get hasSession => _token != null;
  bool get isOffline => localOnly || _isOffline;
  bool get isReadOnlyOffline => !localOnly && _isOffline;
  bool get hasLocalAccount => localOnly && _localData?['credentials'] != null;

  static const _localStorageKey = 'trackflow_local_data';
  static const _localSessionKey = 'trackflow_local_session';
  static const _passwordIterations = 60000;
  static const _defaultSettings = <String, dynamic>{
    'transactionNotifications': true,
    'incomeNotifications': true,
    'expenseNotifications': true,
    'budgetReminders': true,
    'monthlySummaries': true,
    'securityNotifications': true,
    'theme': 'system',
  };

  Future<TrackFlowUser> initializeLocal() async {
    if (!localOnly) {
      throw StateError('Local initialization requires localOnly mode.');
    }
    final stored = await _storage.read(key: _localStorageKey);
    if (stored == null) {
      _localData = {
        'user': {
          'id': 1,
          'fullName': 'My Profile',
          'username': 'local_user',
          'email': 'local@device.invalid',
          'phone': '0000000',
        },
        'settings': Map<String, dynamic>.from(_defaultSettings),
        'wallets': <Map<String, dynamic>>[],
        'transactions': <Map<String, dynamic>>[],
        'notifications': <Map<String, dynamic>>[],
        'nextWalletId': 1,
        'nextTransactionId': 1,
        'nextNotificationId': 1,
      };
      await _saveLocal();
    } else {
      _localData = jsonDecode(stored) as Map<String, dynamic>;
    }
    _isOffline = true;
    _localSessionActive = hasLocalAccount &&
        await _storage.read(key: _localSessionKey) == 'true';
    return TrackFlowUser.fromJson(
        _localData!['user'] as Map<String, dynamic>);
  }

  bool _localSessionActive = false;

  Uint8List _deriveLocalPassword(String password, Uint8List salt) {
    final hmac = Hmac(sha256, utf8.encode(password));
    var block = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final derived = Uint8List.fromList(block);
    for (var iteration = 1; iteration < _passwordIterations; iteration++) {
      block = hmac.convert(block).bytes;
      for (var index = 0; index < derived.length; index++) {
        derived[index] ^= block[index];
      }
    }
    return derived;
  }

  bool _passwordMatches(String password, Map<String, dynamic> credentials) {
    final salt = base64Url.decode(credentials['salt'] as String);
    final expected = base64Url.decode(credentials['passwordHash'] as String);
    final actual = _deriveLocalPassword(password, salt);
    if (expected.length != actual.length) return false;
    var difference = 0;
    for (var index = 0; index < expected.length; index++) {
      difference |= expected[index] ^ actual[index];
    }
    return difference == 0;
  }

  Future<TrackFlowUser> _activateLocalAccount(
      Map<String, dynamic> user, String password) async {
    final salt = Uint8List.fromList(
        List<int>.generate(16, (_) => Random.secure().nextInt(256)));
    _local['user'] = user;
    _local['credentials'] = {
      'salt': base64Url.encode(salt),
      'passwordHash': base64Url.encode(_deriveLocalPassword(password, salt)),
    };
    _localSessionActive = true;
    await _saveLocal();
    await _storage.write(key: _localSessionKey, value: 'true');
    return TrackFlowUser.fromJson(Map<String, dynamic>.from(user));
  }

  Map<String, dynamic> get _local {
    final data = _localData;
    if (data == null) {
      throw StateError('Call initializeLocal before using local storage.');
    }
    return data;
  }

  Future<void> _saveLocal() async {
    await _storage.write(
      key: _localStorageKey,
      value: jsonEncode(_local),
    );
  }

  List<Map<String, dynamic>> get _localWallets =>
      (_local['wallets'] as List<dynamic>).cast<Map<String, dynamic>>();

  List<Map<String, dynamic>> get _localTransactions =>
      (_local['transactions'] as List<dynamic>)
          .cast<Map<String, dynamic>>();

  List<Map<String, dynamic>> get _localNotifications =>
      (_local['notifications'] as List<dynamic>)
          .cast<Map<String, dynamic>>();

  Map<String, dynamic> _walletWithBalance(Map<String, dynamic> wallet) {
    final transactions =
        _localTransactions.where((item) => item['walletId'] == wallet['id']);
    final balance = transactions.fold<int>(
      (wallet['initialBalance'] as num).toInt(),
      (total, item) => total +
          ((item['type'] == 'income' ? 1 : -1) *
              (item['amount'] as num).toInt()),
    );
    return {...wallet, 'balance': balance};
  }

  Map<String, dynamic> _localSummary() {
    final transactions = _localTransactions;
    final income = transactions
        .where((item) => item['type'] == 'income')
        .fold<int>(0, (total, item) => total + (item['amount'] as int));
    final expenses = transactions
        .where((item) => item['type'] == 'expense')
        .fold<int>(0, (total, item) => total + (item['amount'] as int));
    final wallets = _localWallets.map(_walletWithBalance).toList();
    return {
      'income': income,
      'expenses': expenses,
      'balance': wallets.fold<int>(
          0, (total, wallet) => total + (wallet['balance'] as int)),
      'wallets': wallets,
      'recent': transactions.take(6).toList(),
    };
  }

  Future<void> restoreSession() async {
    _token = await _storage.read(key: 'session_token');
    if (_token != null) {
      _cacheUserId = await _storage.read(key: 'offline_user_id_$_token');
    }
  }

  Future<TrackFlowUser?> cachedUser() async {
    if (_token == null) return null;
    final cached = await _storage.read(key: 'offline_user_$_token');
    if (cached == null) return null;
    return TrackFlowUser.fromJson(jsonDecode(cached) as Map<String, dynamic>);
  }

  String _cacheKey(String path) =>
      'offline_cache_${_cacheUserId}_${base64Url.encode(utf8.encode(path))}';

  Future<Map<String, dynamic>?> _readCachedResponse(String path) async {
    if (_cacheUserId == null) return null;
    final cached = await _storage.read(key: _cacheKey(path));
    if (cached == null) return null;
    return jsonDecode(cached) as Map<String, dynamic>;
  }

  Future<void> _writeCachedResponse(
      String path, Map<String, dynamic> response) async {
    if (_cacheUserId == null) return;
    await _storage.write(
      key: _cacheKey(path),
      value: jsonEncode(response),
    );
  }

  Future<Map<String, dynamic>> _useOfflineCache(
      String path, Object cause) async {
    _isOffline = true;
    final cached = await _readCachedResponse(path);
    if (cached != null) return cached;
    throw TrackFlowApiException(
      'Offline access requires signing in and syncing your account on this device while connected.',
      statusCode: null,
      cause: cause,
    );
  }

  TrackFlowApiException _connectionError(Object cause,
      {required bool authenticated}) {
    if (authenticated && _token != null) {
      _isOffline = true;
      return TrackFlowApiException(
        'You’re offline. Saved information is read-only until you reconnect.',
        statusCode: null,
        cause: cause,
      );
    }
    return TrackFlowApiException(
      'Could not reach TrackFlow. Check your connection and API address.',
      statusCode: null,
      cause: cause,
    );
  }

  Future<Map<String, dynamic>> _request(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
    bool authenticated = false,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{
      'Accept': 'application/json',
      'X-TrackFlow-Client': 'mobile',
      if (body != null) 'Content-Type': 'application/json',
      if (authenticated && _token != null) 'Authorization': 'Bearer $_token',
    };
    final request = http.Request(method, uri)..headers.addAll(headers);
    if (body != null) request.body = jsonEncode(body);
    try {
      final streamed =
          await _client.send(request).timeout(const Duration(seconds: 15));
      final response = await http.Response.fromStream(streamed);
      final decoded = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw TrackFlowApiException(
          decoded['error'] as String? ??
              'Something went wrong. Please try again.',
          statusCode: response.statusCode,
        );
      }
      _isOffline = false;
      if (authenticated && method == 'GET' && _token != null) {
        final responseUser = decoded['user'];
        if (_cacheUserId == null && responseUser is Map<String, dynamic>) {
          final id = responseUser['id'];
          if (id is int) {
            _cacheUserId = '$id';
            await _storage.write(
              key: 'offline_user_id_$_token',
              value: _cacheUserId!,
            );
          }
        }
        await _writeCachedResponse(path, decoded);
      }
      return decoded;
    } on TrackFlowApiException {
      rethrow;
    } on http.ClientException catch (error) {
      if (authenticated && method == 'GET') {
        return _useOfflineCache(path, error);
      }
      throw _connectionError(error, authenticated: authenticated);
    } on IOException catch (error) {
      if (authenticated && method == 'GET') {
        return _useOfflineCache(path, error);
      }
      throw _connectionError(error, authenticated: authenticated);
    } on TimeoutException catch (error) {
      if (authenticated && method == 'GET') {
        return _useOfflineCache(path, error);
      }
      throw _connectionError(error, authenticated: authenticated);
    }
  }

  Future<TrackFlowUser> _saveSession(Map<String, dynamic> response) async {
    final token = response['sessionToken'] as String?;
    if (token == null || token.isEmpty) {
      throw const TrackFlowApiException('The server did not create a session.');
    }
    final user =
        TrackFlowUser.fromJson(response['user'] as Map<String, dynamic>);
    _token = token;
    _cacheUserId = '${user.id}';
    await _storage.write(key: 'session_token', value: token);
    await _storage.write(
      key: 'offline_user_id_$token',
      value: _cacheUserId!,
    );
    await _storage.write(
      key: 'offline_user_$token',
      value: jsonEncode(response['user']),
    );
    return user;
  }

  Future<TrackFlowUser?> currentUser() async {
    if (localOnly) {
      if (!_localSessionActive) return null;
      return TrackFlowUser.fromJson(
          Map<String, dynamic>.from(_local['user'] as Map));
    }
    if (_token == null) return null;
    try {
      final response = await _request('/auth/me', authenticated: true);
      return TrackFlowUser.fromJson(response['user'] as Map<String, dynamic>);
    } on TrackFlowApiException catch (error) {
      if (error.statusCode == 401) {
        await clearSession();
        return null;
      }
      rethrow;
    }
  }

  Future<TrackFlowUser> login(String login, String password) async {
    if (localOnly) {
      if (!hasLocalAccount) {
        throw const TrackFlowApiException(
            'Create a local account on this device first.');
      }
      final user = _local['user'] as Map<String, dynamic>;
      if (login.trim().toLowerCase() !=
              (user['email'] as String).toLowerCase() &&
          login.trim().toLowerCase() !=
              (user['username'] as String).toLowerCase()) {
        throw const TrackFlowApiException(
            'No local account matches that email or username.');
      }
      if (!_passwordMatches(
          password, _local['credentials'] as Map<String, dynamic>)) {
        throw const TrackFlowApiException('The password is incorrect.');
      }
      _localSessionActive = true;
      await _storage.write(key: _localSessionKey, value: 'true');
      return TrackFlowUser.fromJson(Map<String, dynamic>.from(user));
    }
    return _saveSession(await _request('/auth/login',
        method: 'POST', body: {'login': login, 'password': password}));
  }

  Future<TrackFlowUser> register(Map<String, dynamic> values) async {
    if (localOnly) {
      final fullName = (values['fullName'] as String).trim();
      final username = (values['username'] as String).trim();
      final email = (values['email'] as String).trim().toLowerCase();
      final phone = (values['phone'] as String).trim();
      final password = values['password'] as String;
      if (fullName.length < 2 ||
          !RegExp(r'^[a-zA-Z0-9_]{3,24}$').hasMatch(username) ||
          !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email) ||
          phone.length < 7 ||
          password.length < 8) {
        throw const TrackFlowApiException(
            'Check your name, username, email, phone, and password and try again.');
      }
      if (hasLocalAccount) {
        throw const TrackFlowApiException(
            'A local account already exists on this device. Sign in instead.');
      }
      return _activateLocalAccount(
        {
          'id': 1,
          'fullName': fullName,
          'username': username,
          'email': email,
          'phone': phone,
        },
        password,
      );
    }
    return _saveSession(
        await _request('/auth/register', method: 'POST', body: values));
  }

  Future<void> logout() async {
    if (localOnly) {
      _localSessionActive = false;
      await _storage.delete(key: _localSessionKey);
      return;
    }
    try {
      await _request('/auth/logout',
          method: 'POST', body: {}, authenticated: true);
    } finally {
      await clearSession();
    }
  }

  Future<void> clearSession() async {
    if (localOnly) return;
    _token = null;
    _cacheUserId = null;
    _isOffline = false;
    await _storage.delete(key: 'session_token');
  }

  Future<Map<String, dynamic>> requestResetCode(String email) =>
      _request('/auth/forgot', method: 'POST', body: {'email': email});

  Future<void> verifyResetCode(String email, String code) async {
    await _request('/auth/verify-code',
        method: 'POST', body: {'email': email, 'code': code});
  }

  Future<void> resetPassword(String email, String password) async {
    await _request('/auth/reset-password',
        method: 'POST', body: {'email': email, 'password': password});
  }

  Future<Map<String, dynamic>> summary() async {
    if (localOnly) return _localSummary();
    return _request('/summary', authenticated: true);
  }

  Future<List<TrackFlowTransaction>> transactions() async {
    if (localOnly) {
      return _localTransactions
          .map(TrackFlowTransaction.fromJson)
          .toList(growable: false);
    }
    final response = await _request('/transactions', authenticated: true);
    return (response['transactions'] as List<dynamic>)
        .map((item) =>
            TrackFlowTransaction.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>> reports(String month) async {
    if (localOnly) {
      final selected = _localTransactions.where((item) {
        final date = item['date'] as String;
        return date.startsWith(month);
      }).toList();
      final totals = <String, int>{'income': 0, 'expenses': 0};
      final categoryBreakdown = <String, int>{};
      for (final item in selected) {
        final type = item['type'] as String;
        totals[type == 'income' ? 'income' : 'expenses'] =
            totals[type == 'income' ? 'income' : 'expenses']! +
                (item['amount'] as int);
        if (type == 'expense') {
          final category = item['category'] as String;
          categoryBreakdown[category] =
              (categoryBreakdown[category] ?? 0) + (item['amount'] as int);
        }
      }
      return {
        'month': month,
        'totals': totals,
        'categoryBreakdown': categoryBreakdown.entries
            .map((entry) => {'category': entry.key, 'amount': entry.value})
            .toList(),
        'months': <Map<String, dynamic>>[],
        'week': {'income': 0, 'expenses': 0},
      };
    }
    return _request('/reports?month=${Uri.encodeQueryComponent(month)}',
        authenticated: true);
  }

  Future<Map<String, dynamic>> settings() async {
    if (localOnly) {
      return {
        'user': Map<String, dynamic>.from(_local['user'] as Map),
        'settings': Map<String, dynamic>.from(_local['settings'] as Map),
      };
    }
    return _request('/settings', authenticated: true);
  }

  Future<Map<String, dynamic>> saveSettings(Map<String, dynamic> values) async {
    if (localOnly) {
      (_local['settings'] as Map<String, dynamic>).addAll(values);
      await _saveLocal();
      return {'settings': Map<String, dynamic>.from(_local['settings'] as Map)};
    }
    final response = await _request('/settings',
        method: 'PATCH', body: values, authenticated: true);
    final cached = await _readCachedResponse('/settings');
    if (cached != null) {
      cached['settings'] = response['settings'];
      await _writeCachedResponse('/settings', cached);
    }
    return response;
  }

  Future<TrackFlowUser> saveProfile(Map<String, dynamic> values) async {
    if (localOnly) {
      final user = _local['user'] as Map<String, dynamic>;
      user.addAll(values);
      await _saveLocal();
      return TrackFlowUser.fromJson(Map<String, dynamic>.from(user));
    }
    final response = await _request('/profile',
        method: 'PATCH', body: values, authenticated: true);
    final user =
        TrackFlowUser.fromJson(response['user'] as Map<String, dynamic>);
    final cached = await _readCachedResponse('/settings');
    if (cached != null) {
      cached['user'] = response['user'];
      await _writeCachedResponse('/settings', cached);
    }
    return user;
  }

  Future<void> changePassword(
      String currentPassword, String newPassword) async {
    if (localOnly) {
      throw const TrackFlowApiException(
          'Password accounts are not used in local-only mode.');
    }
    await _request('/change-password',
        method: 'POST',
        body: {'currentPassword': currentPassword, 'newPassword': newPassword},
        authenticated: true);
  }

  Future<List<dynamic>> sessions() async {
    if (localOnly) return <dynamic>[];
    return (await _request('/sessions', authenticated: true))['sessions']
        as List<dynamic>;
  }

  Future<void> deleteAccount(String password) async {
    if (localOnly) {
      _local['wallets'] = <Map<String, dynamic>>[];
      _local['transactions'] = <Map<String, dynamic>>[];
      _local['notifications'] = <Map<String, dynamic>>[];
      await _saveLocal();
      return;
    }
    await _request('/account',
        method: 'DELETE', body: {'password': password}, authenticated: true);
    await clearSession();
  }

  Future<void> submitFeedback(String message) async {
    if (localOnly) {
      throw const TrackFlowApiException(
          'Feedback submission requires an internet connection.');
    }
    await _request('/feedback',
        method: 'POST', body: {'message': message}, authenticated: true);
  }

  Future<Map<String, dynamic>> notifications() async {
    if (localOnly) {
      final notifications = _localNotifications;
      return {
        'notifications': notifications,
        'unread': notifications
            .where((item) => (item['isRead'] as int) == 0)
            .length,
      };
    }
    return _request('/notifications', authenticated: true);
  }

  Future<void> markNotificationRead(int id) async {
    if (localOnly) {
      final item = _localNotifications.firstWhere((item) => item['id'] == id);
      item['isRead'] = 1;
      await _saveLocal();
      return;
    }
    await _request('/notifications/$id/read',
        method: 'PATCH', body: {}, authenticated: true);
  }

  Future<void> markAllNotificationsRead() async {
    if (localOnly) {
      for (final item in _localNotifications) {
        item['isRead'] = 1;
      }
      await _saveLocal();
      return;
    }
    await _request('/notifications/read-all',
        method: 'PATCH', body: {}, authenticated: true);
  }

  Future<void> deleteNotification(int? id) async {
    if (localOnly) {
      if (id == null) {
        _local['notifications'] = <Map<String, dynamic>>[];
      } else {
        _localNotifications.removeWhere((item) => item['id'] == id);
      }
      await _saveLocal();
      return;
    }
    await _request(id == null ? '/notifications' : '/notifications/$id',
        method: 'DELETE', authenticated: true);
  }

  Future<void> saveTransaction(
    Map<String, dynamic> values, {
    int? id,
  }) async {
    if (localOnly) {
      final walletId = (values['walletId'] as num?)?.toInt();
      final wallet = _localWallets
          .where((item) => item['id'] == walletId)
          .firstOrNull;
      if (wallet == null) {
        throw const TrackFlowApiException('Choose one of your wallets.');
      }
      final amount = num.tryParse('${values['amount']}');
      if (amount == null || amount <= 0) {
        throw const TrackFlowApiException('Enter an amount greater than zero.');
      }
      final transaction = <String, dynamic>{
        'id': id ?? _local['nextTransactionId'],
        'walletId': walletId,
        'type': values['type'],
        'amount': (amount * 100).round(),
        'description': values['description'],
        'date': values['date'],
        'category': values['category'],
        'walletName': wallet['name'],
      };
      if (id == null) {
        _localTransactions.insert(0, transaction);
        _local['nextTransactionId'] = (_local['nextTransactionId'] as int) + 1;
      } else {
        final index = _localTransactions.indexWhere((item) => item['id'] == id);
        if (index < 0) {
          throw const TrackFlowApiException('Transaction not found.');
        }
        _localTransactions[index] = transaction;
      }
      await _saveLocal();
      return;
    }
    await _request(id == null ? '/transactions' : '/transactions/$id',
        method: id == null ? 'POST' : 'PATCH',
        body: values,
        authenticated: true);
  }

  Future<void> deleteTransaction(int id) async {
    if (localOnly) {
      _localTransactions.removeWhere((item) => item['id'] == id);
      await _saveLocal();
      return;
    }
    await _request('/transactions/$id', method: 'DELETE', authenticated: true);
  }

  Future<void> saveWallet(Map<String, dynamic> values, {int? id}) async {
    if (localOnly) {
      final balance = num.tryParse('${values['initialBalance']}') ?? 0;
      final wallet = <String, dynamic>{
        'id': id ?? _local['nextWalletId'],
        'name': values['name'],
        'bankName': values['bankName'] ?? values['name'],
        'cardholderName': values['cardholderName'] ?? '',
        'cardColor': values['cardColor'] ?? '#347F71',
        'type': values['type'],
        'initialBalance': (balance * 100).round(),
        'lastFour': values['lastFour'],
        'createdAt': DateTime.now().toIso8601String(),
      };
      if (id == null) {
        _localWallets.insert(0, wallet);
        _local['nextWalletId'] = (_local['nextWalletId'] as int) + 1;
      } else {
        final index = _localWallets.indexWhere((item) => item['id'] == id);
        if (index < 0) throw const TrackFlowApiException('Wallet not found.');
        _localWallets[index] = wallet;
      }
      await _saveLocal();
      return;
    }
    await _request(id == null ? '/wallets' : '/wallets/$id',
        method: id == null ? 'POST' : 'PATCH',
        body: values,
        authenticated: true);
  }

  Future<void> deleteWallet(int id) async {
    if (localOnly) {
      if (_localTransactions.any((item) => item['walletId'] == id)) {
        throw const TrackFlowApiException(
            'This wallet has transaction history. Remove or move its transactions first.');
      }
      _localWallets.removeWhere((item) => item['id'] == id);
      await _saveLocal();
      return;
    }
    await _request('/wallets/$id', method: 'DELETE', authenticated: true);
  }

  Future<void> dispose() async => _client.close();
}

class TrackFlowApiException implements Exception {
  const TrackFlowApiException(this.message, {this.statusCode, this.cause});

  final String message;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() => message;
}
