import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:sayangin_mobile/auth/auth_provider.dart';
import 'package:sayangin_mobile/auth/models.dart';
import 'package:sayangin_mobile/impact/screens/impact_dashboard_page.dart';
import 'package:sayangin_mobile/lemari/screens/lemari_page.dart';
import 'package:sayangin_mobile/main/screens/home_page.dart';
import 'package:sayangin_mobile/main/screens/lembaga_home_page.dart';

class _FakeRoleAuthProvider extends AuthProvider {
  AuthUser? _fakeUser;

  _FakeRoleAuthProvider(super.request, this._fakeUser);

  @override
  AuthUser? get user => _fakeUser;

  @override
  bool get isLoggedIn => _fakeUser != null;

  void switchUser(AuthUser? next) {
    _fakeUser = next;
    notifyListeners();
  }
}

const _personalUser = AuthUser(
  id: 1,
  username: 'nadia.r',
  email: 'nadia@email.com',
  firstName: 'Nadia',
  fullName: 'Nadia Rahma',
  phoneNumber: '08123456789',
  role: 'PERSONAL',
  googleConnected: false,
  googleEmail: '',
  hasUsablePassword: true,
  onboardingComplete: true,
);

const _lembagaUserIncomplete = AuthUser(
  id: 2,
  username: 'panti_harapan',
  email: 'panti@email.com',
  firstName: 'panti_harapan',
  fullName: '',
  phoneNumber: '',
  role: 'LEMBAGA',
  googleConnected: false,
  googleEmail: '',
  hasUsablePassword: true,
  onboardingComplete: false,
);

Widget _wrapWithRole(AuthUser? user, Widget child) {
  final request = CookieRequest();
  return MultiProvider(
    providers: [
      Provider<CookieRequest>.value(value: request),
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => _FakeRoleAuthProvider(request, user),
      ),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('Role-based navigation & home', () {
    testWidgets(
      'LembagaHomePage menampilkan portal Mitra tanpa menu Dampak/Marketplace/Lemari',
      (tester) async {
        await tester.pumpWidget(
          _wrapWithRole(_lembagaUserIncomplete, const LembagaHomePage()),
        );

        expect(find.text('MITRA'), findsOneWidget);
        expect(find.text('PORTAL LEMBAGA MITRA'), findsOneWidget);
        expect(find.text('Lengkapi Profil'), findsOneWidget);
        expect(find.text('Profil & Data Lembaga'), findsOneWidget);
        expect(find.text('Kelola Kebutuhan'), findsOneWidget);

        // Fitur khusus Personal tidak muncul di Beranda Lembaga
        expect(find.text('Dampak & Sosial'), findsNothing);
        expect(find.text('Marketplace'), findsNothing);
        expect(find.text('Lemari Digital'), findsNothing);
      },
    );

    testWidgets(
      'MainNavigationPage menyembunyikan tab Dampak untuk akun Lembaga',
      (tester) async {
        await tester.pumpWidget(
          _wrapWithRole(_lembagaUserIncomplete, const MainNavigationPage()),
        );

        final navBar = find.byType(NavigationBar);
        expect(
          find.descendant(of: navBar, matching: find.text('Beranda')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: navBar, matching: find.text('Donasi')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: navBar, matching: find.text('Profil')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: navBar, matching: find.text('Dampak')),
          findsNothing,
        );
        expect(
          find.descendant(of: navBar, matching: find.text('Lemari')),
          findsNothing,
        );
        expect(find.byType(LembagaHomePage), findsOneWidget);
      },
    );

    testWidgets(
      'MainNavigationPage menampilkan tab Dampak untuk akun Personal',
      (tester) async {
        await tester.pumpWidget(
          _wrapWithRole(_personalUser, const MainNavigationPage()),
        );

        final navBar = find.byType(NavigationBar);
        expect(
          find.descendant(of: navBar, matching: find.text('Beranda')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: navBar, matching: find.text('Dampak')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: navBar, matching: find.text('Lemari')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: navBar, matching: find.text('Donasi')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: navBar, matching: find.text('Marketplace')),
          findsOneWidget,
        );
        expect(find.byType(HomePage), findsOneWidget);
        expect(find.byType(LembagaHomePage), findsNothing);
      },
    );

    testWidgets(
      'ImpactDashboardPage memblokir akun Lembaga dengan pesan ramah',
      (tester) async {
        await tester.pumpWidget(
          _wrapWithRole(_lembagaUserIncomplete, const ImpactDashboardPage()),
        );

        expect(find.text('Khusus Akun Personal'), findsOneWidget);
        expect(find.text('Lihat papan peringkat'), findsOneWidget);
      },
    );

    testWidgets('LemariPage memblokir akun Lembaga dengan pesan ramah', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithRole(_lembagaUserIncomplete, const LemariPage()),
      );

      expect(find.text('Khusus Akun Personal'), findsOneWidget);
    });
  });
}
