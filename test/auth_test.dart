import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:sayangin_mobile/auth/auth_api.dart';
import 'package:sayangin_mobile/auth/auth_provider.dart';
import 'package:sayangin_mobile/auth/models.dart';
import 'package:sayangin_mobile/auth/screens/login_page.dart';
import 'package:sayangin_mobile/auth/screens/register_page.dart';

Widget _wrapWithAuth(Widget child) {
  return MultiProvider(
    providers: [
      Provider<CookieRequest>(create: (_) => CookieRequest()),
      ChangeNotifierProvider<AuthProvider>(
        create: (context) => AuthProvider(context.read<CookieRequest>()),
      ),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  group('Auth models', () {
    test('AuthResult.fromJson mem-parse akun PERSONAL', () {
      final result = AuthResult.fromJson({
        'status': 'ok',
        'message': 'Berhasil masuk.',
        'next_step': 'show_main',
        'user': {
          'id': 7,
          'username': 'nadia.r',
          'email': 'nadia@email.com',
          'first_name': 'Nadia',
          'full_name': 'Nadia Rahma',
          'phone_number': '08123456789',
          'role': 'PERSONAL',
          'google_connected': false,
          'google_email': '',
          'has_usable_password': true,
          'onboarding_complete': true,
        },
      });

      expect(result.nextStep, 'show_main');
      expect(result.user.id, 7);
      expect(result.user.isPersonal, isTrue);
      expect(result.user.isLembaga, isFalse);
      expect(result.user.displayName, 'Nadia Rahma');
      expect(result.user.initials, 'NR');
      expect(result.user.roleLabel, 'Personal');
    });

    test('AuthUser.fromJson mem-parse akun LEMBAGA tanpa full_name', () {
      final user = AuthUser.fromJson({
        'id': 12,
        'username': 'panti_harapan',
        'email': 'panti@email.com',
        'first_name': '',
        'full_name': '',
        'phone_number': '',
        'role': 'LEMBAGA',
        'google_connected': false,
        'google_email': '',
        'has_usable_password': true,
        'onboarding_complete': false,
      });

      expect(user.isLembaga, isTrue);
      expect(user.isPersonal, isFalse);
      expect(user.displayName, 'panti_harapan');
      expect(user.initials, 'P');
      expect(user.roleLabel, 'Lembaga Mitra');
    });

    test('AuthApiException.fieldError membaca list maupun string', () {
      const error = AuthApiException('Periksa isian.', {
        'email': ['Email sudah terpakai.'],
        'password': 'Kata sandi minimal 8 karakter.',
      });

      expect(error.fieldError('email'), 'Email sudah terpakai.');
      expect(error.fieldError('password'), 'Kata sandi minimal 8 karakter.');
      expect(error.fieldError('username'), isNull);
    });
  });

  group('Auth screens', () {
    testWidgets(
      'LoginPage memvalidasi field kosong dan bisa berpindah ke RegisterPage',
      (tester) async {
        await tester.pumpWidget(_wrapWithAuth(const LoginPage()));

        expect(find.text('Masuk ke akun'), findsOneWidget);

        await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
        await tester.pumpAndSettle();

        expect(find.text('Email atau username wajib diisi.'), findsOneWidget);
        expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);

        await tester.tap(find.widgetWithText(TextButton, 'Daftar'));
        await tester.pumpAndSettle();

        expect(find.text('Buat akun'), findsOneWidget);
      },
    );

    testWidgets(
      'RegisterPage memvalidasi email, password, konfirmasi, dan pilihan peran',
      (tester) async {
        await tester.pumpWidget(_wrapWithAuth(const RegisterPage()));

        expect(find.text('Buat akun'), findsOneWidget);
        expect(find.text('Pribadi'), findsOneWidget);
        expect(find.text('Lembaga mitra'), findsOneWidget);

        await tester.tap(find.text('Lembaga mitra'));
        await tester.pump();

        await tester.enterText(find.byType(TextFormField).at(0), 'bukan-email');
        await tester.enterText(find.byType(TextFormField).at(2), 'short');
        await tester.enterText(find.byType(TextFormField).at(3), 'beda1234');

        await tester.ensureVisible(find.widgetWithText(FilledButton, 'Daftar'));
        await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
        await tester.pumpAndSettle();

        expect(find.text('Masukkan alamat email yang valid.'), findsOneWidget);
        expect(find.text('Kata sandi minimal 8 karakter.'), findsOneWidget);
        expect(find.text('Kata sandi tidak cocok.'), findsOneWidget);
      },
    );
  });
}
