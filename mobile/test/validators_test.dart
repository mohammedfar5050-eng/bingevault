import 'package:bingevault/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators', () {
    test('email accepts valid and rejects invalid addresses', () {
      expect(Validators.email('viewer@example.com'), isNull);
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('viewer@'), isNotNull);
      expect(Validators.email('no-at-sign.com'), isNotNull);
    });

    test('password needs 8+ characters with letters and a number', () {
      expect(Validators.password('short1'), 'Use at least 8 characters');
      expect(Validators.password('allletters'), 'Use letters and at least one number');
      expect(Validators.password('binge2026'), isNull);
    });

    test('confirm password must match', () {
      final v = Validators.confirmPassword(() => 'binge2026');
      expect(v('binge2026'), isNull);
      expect(v('binge2027'), 'Passwords do not match');
    });

    test('integer range validation', () {
      expect(Validators.intInRange('0', min: 1, max: 600, field: 'Runtime'), 'Runtime must be between 1 and 600');
      expect(Validators.intInRange('abc', min: 1, max: 600, field: 'Runtime'), 'Runtime must be a whole number');
      expect(Validators.intInRange('45', min: 1, max: 600), isNull);
    });

    test('watched episodes cannot exceed total', () {
      expect(Validators.watchedEpisodes('11', '10'), 'Cannot exceed 10 episodes');
      expect(Validators.watchedEpisodes('10', '10'), isNull);
    });

    test('server URL must be http(s) with a host', () {
      expect(Validators.serverUrl('https://api.example.com'), isNull);
      expect(Validators.serverUrl('ftp://x.com'), isNotNull);
      expect(Validators.serverUrl('localhost'), isNotNull);
    });
  });
}
