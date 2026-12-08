import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:sayangin_mobile/auth/auth_provider.dart';
import 'package:sayangin_mobile/auth/models.dart';
import 'package:sayangin_mobile/profile/profile_api.dart';
import 'package:sayangin_mobile/profile/screens/change_password_page.dart';
import 'package:sayangin_mobile/profile/screens/delete_account_page.dart';

class _FakeSecurityAuthProvider extends AuthProvider {
  AuthUser? _fakeUser;
  bool sessionCleared = false;

  _FakeSecurityAuthProvider(super.request, this._fakeUser);

  @override
  AuthUser? get user => _fakeUser;

  @override
  bool get isLoggedIn => _fakeUser != null;

  @override
  void updateUserSummary({
    String? fullName,
    String? firstName,
    String? email,
    String? phoneNumber,
    bool? hasUsablePassword,
    bool? onboardingComplete,
  }) {
    if (_fakeUser == null) return;
    _fakeUser = _fakeUser!.copyWith(
      fullName: fullName,
      firstName: firstName,
      email: email,
      phoneNumber: phoneNumber,
      hasUsablePassword: hasUsablePassword,
      onboardingComplete: onboardingComplete,
    );
    notifyListeners();
  }

  @override
  Future<void> clearSessionLocally() async {
    sessionCleared = true;
    _fakeUser = null;
    notifyListeners();
  }
}

class _FakeSecurityApi extends ProfileApi {
  Map<String, String>? lastPasswordPayload;
  Map<String, String>? lastDeletePayload;

  _FakeSecurityApi(super.request);

  @override
  Future<String> changePassword({
    String oldPassword = '',
    required String newPassword1,
    required String newPassword2,
  }) async {
    lastPasswordPayload = {
      'old_password': oldPassword,
      'new_password1': newPassword1,
      'new_password2': newPassword2,
    };
    return 'Kata sandi berhasil diperbarui.';
  }

  @override
  Future<String> deleteAccount({
    String password = '',
    String confirmText = '',
  }) async {
    lastDeletePayload = {'password': password, 'confirm_text': confirmText};
    return 'Akun Anda telah dihapus.';
  }
}

AuthUser _user({bool hasUsablePassword = true, String role = 'PERSONAL'}) =>
    AuthUser(
      id: 7,
      username: 'nadia.r',
      email: 'nadia@email.com',
      firstName: 'Nadia',
      fullName: 'Nadia Rahma',
      phoneNumber: '08123456789',
      role: role,
      googleConnected: !hasUsablePassword,
      googleEmail: hasUsablePassword ? '' : 'nadia@gmail.com',
      hasUsablePassword: hasUsablePassword,
      onboardingComplete: true,
    );

void main() {
  group('ChangePasswordPage', () {
    testWidgets(
      'memvalidasi dan mengirim ubah kata sandi (akun dengan password)',
      (tester) async {
        final request = CookieRequest();
        final auth = _FakeSecurityAuthProvider(
          request,
          _user(hasUsablePassword: true),
        );
        final api = _FakeSecurityApi(request);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<CookieRequest>.value(value: request),
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ],
            child: MaterialApp(
              home: ChangePasswordPage(hasUsablePassword: true, api: api),
            ),
          ),
        );

        // Validasi gagal saat kosong / pendek / tidak cocok
        await tester.enterText(find.byType(TextFormField).at(1), '1234');
        await tester.enterText(find.byType(TextFormField).at(2), 'beda1234');
        await tester.tap(
          find.widgetWithText(FilledButton, 'Simpan kata sandi'),
        );
        await tester.pumpAndSettle();

        expect(find.text('Masukkan kata sandi saat ini.'), findsOneWidget);
        expect(
          find.text('Kata sandi baru minimal 8 karakter.'),
          findsOneWidget,
        );
        expect(
          find.text('Konfirmasi kata sandi baru belum cocok.'),
          findsOneWidget,
        );

        // Kirim valid
        await tester.enterText(find.byType(TextFormField).at(0), 'oldpass123');
        await tester.enterText(find.byType(TextFormField).at(1), 'newpass1234');
        await tester.enterText(find.byType(TextFormField).at(2), 'newpass1234');
        await tester.tap(
          find.widgetWithText(FilledButton, 'Simpan kata sandi'),
        );
        await tester.pumpAndSettle();

        expect(api.lastPasswordPayload, {
          'old_password': 'oldpass123',
          'new_password1': 'newpass1234',
          'new_password2': 'newpass1234',
        });
      },
    );

    testWidgets(
      'menyembunyikan kata sandi lama untuk akun tanpa password (Google)',
      (tester) async {
        final request = CookieRequest();
        final auth = _FakeSecurityAuthProvider(
          request,
          _user(hasUsablePassword: false),
        );
        final api = _FakeSecurityApi(request);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<CookieRequest>.value(value: request),
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ],
            child: MaterialApp(
              home: ChangePasswordPage(hasUsablePassword: false, api: api),
            ),
          ),
        );

        expect(find.text('Atur Kata Sandi'), findsOneWidget);
        expect(find.byType(TextFormField), findsNWidgets(2));

        await tester.enterText(find.byType(TextFormField).at(0), 'baru12345');
        await tester.enterText(find.byType(TextFormField).at(1), 'baru12345');
        await tester.tap(
          find.widgetWithText(FilledButton, 'Simpan kata sandi'),
        );
        await tester.pumpAndSettle();

        expect(api.lastPasswordPayload, {
          'old_password': '',
          'new_password1': 'baru12345',
          'new_password2': 'baru12345',
        });
        expect(auth.user?.hasUsablePassword, isTrue);
      },
    );
  });

  group('DeleteAccountPage', () {
    testWidgets(
      'menghapus akun dengan konfirmasi kata sandi dan membersihkan sesi',
      (tester) async {
        final request = CookieRequest();
        final auth = _FakeSecurityAuthProvider(
          request,
          _user(hasUsablePassword: true),
        );
        final api = _FakeSecurityApi(request);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<CookieRequest>.value(value: request),
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ],
            child: MaterialApp(
              home: DeleteAccountPage(
                hasUsablePassword: true,
                isLembaga: false,
                api: api,
              ),
            ),
          ),
        );

        await tester.enterText(find.byType(TextFormField).first, 'password123');
        await tester.tap(
          find.widgetWithText(FilledButton, 'Hapus akun permanen'),
        );
        await tester.pumpAndSettle();

        expect(find.text('Hapus akun permanen?'), findsOneWidget);
        await tester.tap(find.widgetWithText(TextButton, 'Ya, hapus permanen'));
        await tester.pumpAndSettle();

        expect(api.lastDeletePayload, {
          'password': 'password123',
          'confirm_text': '',
        });
        expect(auth.sessionCleared, isTrue);
        expect(auth.isLoggedIn, isFalse);
      },
    );

    testWidgets('memvalidasi teks HAPUS untuk akun tanpa kata sandi', (
      tester,
    ) async {
      final request = CookieRequest();
      final auth = _FakeSecurityAuthProvider(
        request,
        _user(hasUsablePassword: false),
      );
      final api = _FakeSecurityApi(request);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<CookieRequest>.value(value: request),
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ],
          child: MaterialApp(
            home: DeleteAccountPage(
              hasUsablePassword: false,
              isLembaga: true,
              api: api,
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField).first, 'SALAH');
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus akun lembaga'));
      await tester.pumpAndSettle();
      expect(
        find.text('Teks konfirmasi tidak cocok. Ketik HAPUS dengan benar.'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextFormField).first, 'HAPUS');
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus akun lembaga'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Ya, hapus permanen'));
      await tester.pumpAndSettle();

      expect(api.lastDeletePayload, {'password': '', 'confirm_text': 'HAPUS'});
      expect(auth.sessionCleared, isTrue);
    });
  });
}
