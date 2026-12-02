import 'dart:async';
import 'dart:convert';
import 'dart:io';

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
  String? _token;
  String? _cacheUserId;
  bool _isOffline = false;

  bool get hasSession => _token != null;
  bool get isOffline => _isOffline;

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

  Future<TrackFlowUser> login(String login, String password) async =>
      _saveSession(await _request('/auth/login',
          method: 'POST', body: {'login': login, 'password': password}));

  Future<TrackFlowUser> register(Map<String, dynamic> values) async =>
      _saveSession(
          await _request('/auth/register', method: 'POST', body: values));

  Future<void> logout() async {
    try {
      await _request('/auth/logout',
          method: 'POST', body: {}, authenticated: true);
    } finally {
      await clearSession();
    }
  }

  Future<void> clearSession() async {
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

  Future<Map<String, dynamic>> summary() =>
      _request('/summary', authenticated: true);

  Future<List<TrackFlowTransaction>> transactions() async {
    final response = await _request('/transactions', authenticated: true);
    return (response['transactions'] as List<dynamic>)
        .map((item) =>
            TrackFlowTransaction.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>> reports(String month) =>
      _request('/reports?month=${Uri.encodeQueryComponent(month)}',
          authenticated: true);

  Future<Map<String, dynamic>> settings() =>
      _request('/settings', authenticated: true);

  Future<Map<String, dynamic>> saveSettings(Map<String, dynamic> values) async {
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
    await _request('/change-password',
        method: 'POST',
        body: {'currentPassword': currentPassword, 'newPassword': newPassword},
        authenticated: true);
  }

  Future<List<dynamic>> sessions() async =>
      (await _request('/sessions', authenticated: true))['sessions']
          as List<dynamic>;

  Future<void> deleteAccount(String password) async {
    await _request('/account',
        method: 'DELETE', body: {'password': password}, authenticated: true);
    await clearSession();
  }

  Future<void> submitFeedback(String message) async {
    await _request('/feedback',
        method: 'POST', body: {'message': message}, authenticated: true);
  }

  Future<Map<String, dynamic>> notifications() =>
      _request('/notifications', authenticated: true);

  Future<void> markNotificationRead(int id) async {
    await _request('/notifications/$id/read',
        method: 'PATCH', body: {}, authenticated: true);
  }

  Future<void> markAllNotificationsRead() async {
    await _request('/notifications/read-all',
        method: 'PATCH', body: {}, authenticated: true);
  }

  Future<void> deleteNotification(int? id) async {
    await _request(id == null ? '/notifications' : '/notifications/$id',
        method: 'DELETE', authenticated: true);
  }

  Future<void> saveTransaction(
    Map<String, dynamic> values, {
    int? id,
  }) async {
    await _request(id == null ? '/transactions' : '/transactions/$id',
        method: id == null ? 'POST' : 'PATCH',
        body: values,
        authenticated: true);
  }

  Future<void> deleteTransaction(int id) async {
    await _request('/transactions/$id', method: 'DELETE', authenticated: true);
  }

  Future<void> saveWallet(Map<String, dynamic> values, {int? id}) async {
    await _request(id == null ? '/wallets' : '/wallets/$id',
        method: id == null ? 'POST' : 'PATCH',
        body: values,
        authenticated: true);
  }

  Future<void> deleteWallet(int id) async {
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
