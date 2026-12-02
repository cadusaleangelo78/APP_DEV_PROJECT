import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trackflow/api.dart';

void main() {
  test('local-only mode saves wallets and transactions without a server',
      () async {
    final storage = _MemoryTrackFlowStorage();
    final api = TrackFlowApi(
      client: MockClient((_) async {
        throw http.ClientException('Local mode must not make requests.');
      }),
      storage: storage,
      localOnly: true,
    );
    final user = await api.initializeLocal();
    expect(user.fullName, 'My Profile');
    expect(api.isOffline, isTrue);
    expect(api.isReadOnlyOffline, isFalse);

    await api.saveWallet({
      'name': 'Everyday',
      'bankName': 'Everyday',
      'type': 'cash',
      'initialBalance': 100,
    });
    await api.saveTransaction({
      'walletId': 1,
      'type': 'expense',
      'amount': 12.50,
      'description': 'Lunch',
      'date': '2026-12-02',
      'category': 'Food',
    });

    final summary = await api.summary();
    expect(summary['expenses'], 1250);
    expect(summary['balance'], 8750);
    expect((await api.transactions()).single.description, 'Lunch');

    final reopened = TrackFlowApi(storage: storage, localOnly: true);
    await reopened.initializeLocal();
    expect((await reopened.transactions()).single.amount, 1250);
    expect((await reopened.summary())['balance'], 8750);
    await api.dispose();
    await reopened.dispose();
  });

  test('local registration and sign-in work without network access',
      () async {
    final storage = _MemoryTrackFlowStorage();
    final api = TrackFlowApi(
      client: MockClient((_) async {
        throw http.ClientException('Local authentication must not connect.');
      }),
      storage: storage,
      localOnly: true,
    );
    await api.initializeLocal();
    expect(api.hasLocalAccount, isFalse);

    final registered = await api.register({
      'fullName': 'Local User',
      'username': 'local_user',
      'email': 'local@example.test',
      'phone': '1234567890',
      'password': 'correct horse battery',
      'dateOfBirth': '1995-01-01',
    });
    expect(registered.email, 'local@example.test');
    expect(await api.currentUser(), isNotNull);
    expect(api.hasLocalAccount, isTrue);
    await api.logout();
    expect(await api.currentUser(), isNull);

    final reopened = TrackFlowApi(storage: storage, localOnly: true);
    await reopened.initializeLocal();
    expect(await reopened.currentUser(), isNull);
    expect(
      (await reopened.login('LOCAL_USER', 'correct horse battery')).username,
      'local_user',
    );
    await expectLater(
      reopened.login('local_user', 'incorrect password'),
      throwsA(isA<TrackFlowApiException>()),
    );
    await api.dispose();
    await reopened.dispose();
  });

  test('restores cached account data when authenticated requests go offline',
      () async {
    final storage = _MemoryTrackFlowStorage();
    final settings = {
      'user': {
        'id': 42,
        'fullName': 'Offline User',
        'username': 'offline_user',
        'email': 'offline@example.test',
      },
      'settings': {'theme': 'dark'},
    };
    final summary = {
      'income': 12000,
      'expenses': 4000,
      'balance': 8000,
      'wallets': [],
      'recent': [],
    };
    final online = TrackFlowApi(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/auth/login')) {
          return http.Response(
            jsonEncode({
              'sessionToken': 'session-token',
              'user': settings['user'],
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/settings')) {
          return http.Response(jsonEncode(settings), 200);
        }
        if (request.url.path.endsWith('/summary')) {
          return http.Response(jsonEncode(summary), 200);
        }
        return http.Response('{"error":"Unexpected request."}', 404);
      }),
      storage: storage,
      baseUrl: 'https://test.example/api',
    );

    await online.login('offline_user', 'password');
    expect(await online.settings(), settings);
    expect(await online.summary(), summary);
    await online.dispose();

    final offline = TrackFlowApi(
      client: MockClient((_) async {
        throw http.ClientException('Network unavailable');
      }),
      storage: storage,
      baseUrl: 'https://test.example/api',
    );
    await offline.restoreSession();

    expect(await offline.settings(), settings);
    expect(await offline.summary(), summary);
    expect(offline.isOffline, isTrue);
    await expectLater(
      offline.saveSettings({'theme': 'light'}),
      throwsA(
        isA<TrackFlowApiException>().having(
          (error) => error.message,
          'message',
          contains('read-only'),
        ),
      ),
    );
    await offline.dispose();
  });

  test('does not use cached account data for an unauthorized response',
      () async {
    final storage = _MemoryTrackFlowStorage()
      ..values['session_token'] = 'session-token'
      ..values['offline_user_id_session-token'] = '42'
      ..values[
              'offline_cache_42_${base64Url.encode(utf8.encode('/settings'))}'] =
          '{"settings":{"theme":"dark"}}';
    final api = TrackFlowApi(
      client: MockClient((_) async => http.Response(
            '{"error":"Please sign in to continue."}',
            401,
          )),
      storage: storage,
      baseUrl: 'https://test.example/api',
    );
    await api.restoreSession();

    await expectLater(
      api.settings(),
      throwsA(
        isA<TrackFlowApiException>().having(
          (error) => error.statusCode,
          'statusCode',
          401,
        ),
      ),
    );
    expect(api.isOffline, isFalse);
    await api.dispose();
  });

  test('keeps the signed-in profile available if offline data is not cached',
      () async {
    final storage = _MemoryTrackFlowStorage();
    final online = TrackFlowApi(
      client: MockClient((request) async => http.Response(
            jsonEncode({
              'sessionToken': 'session-token',
              'user': {
                'id': 42,
                'fullName': 'Offline User',
                'username': 'offline_user',
                'email': 'offline@example.test',
              },
            }),
            200,
          )),
      storage: storage,
      baseUrl: 'https://test.example/api',
    );
    final originalUser = await online.login('offline_user', 'password');
    await online.dispose();

    final offline = TrackFlowApi(
      client: MockClient((_) async {
        throw http.ClientException('Network unavailable');
      }),
      storage: storage,
      baseUrl: 'https://test.example/api',
    );
    await offline.restoreSession();

    final cachedUser = await offline.cachedUser();
    expect(cachedUser?.id, originalUser.id);
    expect(cachedUser?.email, originalUser.email);
    await expectLater(
      offline.settings(),
      throwsA(
        isA<TrackFlowApiException>().having(
          (error) => error.message,
          'message',
          contains('syncing your account'),
        ),
      ),
    );
    await offline.dispose();
  });
}

class _MemoryTrackFlowStorage implements TrackFlowStorage {
  final Map<String, String> values = {};

  @override
  Future<String?> read({required String key}) async => values[key];

  @override
  Future<void> write({required String key, required String value}) async {
    values[key] = value;
  }

  @override
  Future<void> delete({required String key}) async {
    values.remove(key);
  }
}
