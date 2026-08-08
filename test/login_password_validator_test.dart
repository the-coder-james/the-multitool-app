import 'package:flutter_test/flutter_test.dart';
import 'package:the_multitool/core/auth/login_screen.dart';

void main() {
  group('validatePassword on sign-in', () {
    test('accepts a password shorter than the new minimum', () {
      // The regression this guards: raising the policy to 12 must not lock
      // out an account created under the previous 6-character rule. The
      // server owns that decision and still accepts the stored password.
      expect(validatePassword('short1', isSignUp: false), isNull);
      expect(validatePassword('a', isSignUp: false), isNull);
    });

    test('still requires something to be entered', () {
      expect(validatePassword('', isSignUp: false), 'Enter your password');
      expect(validatePassword(null, isSignUp: false), 'Enter your password');
    });
  });

  group('validatePassword on sign-up', () {
    test('enforces the minimum length', () {
      expect(
        validatePassword('short1', isSignUp: true),
        'At least $minPasswordLength characters',
      );
    });

    test('accepts a password at or above the minimum', () {
      expect(validatePassword('a' * minPasswordLength, isSignUp: true), isNull);
      expect(
        validatePassword('a' * (minPasswordLength + 5), isSignUp: true),
        isNull,
      );
    });

    test('one character short is rejected', () {
      // Boundary: the policy is "at least", not "more than".
      expect(
        validatePassword('a' * (minPasswordLength - 1), isSignUp: true),
        isNotNull,
      );
    });

    test('an empty password reports the emptiness, not the length', () {
      expect(validatePassword('', isSignUp: true), 'Enter your password');
    });
  });
}
