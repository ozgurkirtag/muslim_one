import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:muslim_one/screens/prayer_times/prayer_times_screen.dart';

void main() {
  test(
    'Prayer endpoints cannot downgrade TLS or send to another host',
    () async {
      final client = PrayerClient(
        MockClient((_) async => fail('request escaped')),
      );
      for (final url in [
        'http://api.aladhan.com/v1',
        'https://example.com/',
        'https://api.open-meteo.com/',
        'https://geocoding-api.open-meteo.com/',
      ]) {
        await expectLater(
          client.get(Uri.parse(url)),
          throwsA(isA<http.ClientException>()),
        );
      }
      client.close();
    },
  );
  test('Only direct HTTPS requests reach prayer services', () async {
    final client = PrayerClient(
      MockClient((req) async {
        expect(req.followRedirects, isFalse);
        return http.Response('ok', 200);
      }),
    );
    for (final host in ['api.aladhan.com']) {
      expect((await client.get(Uri.https(host, '/'))).statusCode, 200);
    }
    client.close();
  });
}
