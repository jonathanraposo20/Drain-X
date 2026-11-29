import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:drainx_mobile/core/auth/auth_service.dart';
import 'package:drainx_mobile/core/network/api_client.dart';

void main() {
  setUp(() {
    AuthService().setSessionForTesting(null);
  });

  group('ApiClient timeout & exception classification', () {
    test('defaults to 60-second requestTimeout and allows override', () {
      expect(ApiClient.defaultRequestTimeout, const Duration(seconds: 60));
      final defaultClient = ApiClient(
        httpClient: MockClient((_) async => http.Response('[]', 200)),
      );
      expect(defaultClient.requestTimeout, const Duration(seconds: 60));

      final customClient = ApiClient(
        httpClient: MockClient((_) async => http.Response('[]', 200)),
        requestTimeout: const Duration(seconds: 15),
      );
      expect(customClient.requestTimeout, const Duration(seconds: 15));
    });

    test('classifies TimeoutException as slow/waking backend', () async {
      final client = ApiClient(
        httpClient: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 80));
          return http.Response('[]', 200);
        }),
        requestTimeout: const Duration(milliseconds: 15),
      );

      await expectLater(
        client.getIncidents(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 0)
              .having(
                (e) => e.message,
                'message',
                allOf(contains('timed out'), contains('waking up')),
              ),
        ),
      );
    });

    test('classifies SocketException / ClientException as network connection problem', () async {
      final client = ApiClient(
        httpClient: MockClient((_) async {
          throw const SocketException('Failed host lookup');
        }),
      );

      await expectLater(
        client.getIncidents(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 0)
              .having(
                (e) => e.message,
                'message',
                allOf(
                  contains('Unable to connect to DRAIN-X backend'),
                  contains('internet connection'),
                ),
              ),
        ),
      );
    });

    test('classifies FormatException and TypeError as invalid backend response', () async {
      final badJsonClient = ApiClient(
        httpClient: MockClient((_) async => http.Response('<html>bad</html>', 200)),
      );

      await expectLater(
        badJsonClient.getIncidents(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 0)
              .having(
                (e) => e.message,
                'message',
                contains('invalid or unexpected response'),
              ),
        ),
      );

      final wrongTypeClient = ApiClient(
        httpClient: MockClient((_) async => http.Response('{"not":"a list"}', 200)),
      );

      await expectLater(
        wrongTypeClient.getIncidents(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 0)
              .having(
                (e) => e.message,
                'message',
                contains('invalid or unexpected response'),
              ),
        ),
      );
    });

    test('preserves HTTP error ApiException details and does not retry POST createIncident', () async {
      var postAttempts = 0;
      final client = ApiClient(
        httpClient: MockClient((req) async {
          postAttempts++;
          return http.Response('{"detail":"Validation error"}', 400);
        }),
      );

      await expectLater(
        client.createIncident(
          category: 'FLOODING',
          description: 'Water on road',
          latitude: 15.49,
          longitude: 73.82,
          severity: 'HIGH',
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having((e) => e.message, 'message', contains('Validation error')),
        ),
      );
      expect(postAttempts, 1);

      var timeoutPostAttempts = 0;
      final timeoutClient = ApiClient(
        httpClient: MockClient((_) async {
          timeoutPostAttempts++;
          throw TimeoutException('slow');
        }),
      );

      await expectLater(
        timeoutClient.createIncident(
          category: 'FLOODING',
          description: 'Water on road',
          latitude: 15.49,
          longitude: 73.82,
          severity: 'HIGH',
        ),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 0)),
      );
      expect(timeoutPostAttempts, 1);
    });
  });
}
