import 'package:flutter_test/flutter_test.dart';
import 'package:jftsensei_app/screens/reset_password_screen.dart';

void main() {
  test('resetTokenFromRoute', () {
    expect(resetTokenFromRoute('https://jftsensei-livid.vercel.app/reset-password?token=a-b_1'), 'a-b_1');
    expect(resetTokenFromRoute('jftsensei://app/reset-password?token=a-b_1'), 'a-b_1');
    expect(resetTokenFromRoute('/reset-password?token=a-b_1'), 'a-b_1');
    expect(resetTokenFromRoute('/reset-password'), '');
    expect(resetTokenFromRoute('/'), isNull);
    expect(resetTokenFromRoute(null), isNull);
  });
}
