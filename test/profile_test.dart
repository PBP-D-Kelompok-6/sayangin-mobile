import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:sayangin_mobile/auth/auth_provider.dart';
import 'package:sayangin_mobile/auth/models.dart';
import 'package:sayangin_mobile/profile/models.dart';
import 'package:sayangin_mobile/profile/profile_api.dart';
import 'package:sayangin_mobile/profile/screens/profile_page.dart';

class _FakeAuthProvider extends AuthProvider {
  final AuthUser? _fakeUser;

  _FakeAuthProvider(super.request, this._fakeUser);

  @override
  AuthUser? get user => _fakeUser;

  @override
  bool get isLoggedIn => _fakeUser != null;
}

class _FakeProfileApi extends ProfileApi {
  final ProfileOverview overview;

  _FakeProfileApi(super.request, this.overview);

  @override
  Future<ProfileOverview> fetchProfile(AuthUser user) async => overview;
}

const _personalJson = {
  'status': 'ok',
  'user': {
    'id': 7,
    'username': 'nadia.r',
    'email': 'nadia@email.com',
    'first_name': 'Nadia',
    'full_name': 'Nadia Rahma',
    'phone_number': '08123456789',
    'role': 'PERSONAL',
  },
  'impact': {
    'counts': {'terjual': 1, 'dibeli': 2, 'donasi': 1, 'lemari': 5},
    'points': 50,
    'earned_badges': 3,
    'total_badges': 6,
    'wardrobe_count': 5,
  },
  'preferences': {
    'sizes': ['M', 'L'],
    'categories': ['Atasan', 'Luaran'],
    'reminder_enabled': true,
    'email_news_enabled': false,
  },
  'addresses': [
    {
      'id': 1,
      'label': 'RUMAH',
      'label_display': 'Rumah',
      'recipient_name': 'Nadia Rahma',
      'phone_number': '08123456789',
      'address': 'Jl. Margonda No. 1',
      'city': 'Depok',
      'postal_code': '16424',
      'is_primary': true,
      'formatted_address': 'Jl. Margonda No. 1, Depok 16424',
    },
  ],
  'primary_address': {
    'id': 1,
    'label': 'RUMAH',
    'label_display': 'Rumah',
    'recipient_name': 'Nadia Rahma',
    'phone_number': '08123456789',
    'address': 'Jl. Margonda No. 1',
    'city': 'Depok',
    'postal_code': '16424',
    'is_primary': true,
    'formatted_address': 'Jl. Margonda No. 1, Depok 16424',
  },
};

const _lembagaJson = {
  'status': 'ok',
  'exists': true,
  'is_complete': true,
  'user': {
    'id': 12,
    'username': 'panti_harapan',
    'email': 'panti@email.com',
    'role': 'LEMBAGA',
    'has_usable_password': true,
    'google_connected': false,
    'google_email': '',
  },
  'institution': {
    'id': 3,
    'name': 'Panti Asuhan Harapan',
    'institution_type': 'PANTI_ASUHAN',
    'institution_type_display': 'Panti Asuhan',
    'description': 'Rumah asuh anak yatim di Depok.',
    'address': 'Jl. Merdeka No. 10',
    'city': 'Depok',
    'person_in_charge': 'Ibu Siti',
    'contact_phone': '0811112222',
    'legal_document_name': 'akta-panti.pdf',
    'beneficiaries_count': 32,
    'founded_year': 2016,
    'is_verified': true,
    'is_complete': true,
  },
  'stats': {'kebutuhan_aktif': 4, 'tawaran_menunggu': 2, 'donasi_selesai': 9},
};

void main() {
  group('Profile models', () {
    test('PersonalProfileData.fromJson mem-parse profil personal lengkap', () {
      final data = PersonalProfileData.fromJson(_personalJson);

      expect(data.user.displayName, 'Nadia Rahma');
      expect(data.impact.points, 50);
      expect(data.impact.earnedBadges, 3);
      expect(data.impact.wardrobeCount, 5);
      expect(data.preferences.sizes, ['M', 'L']);
      expect(data.preferences.reminderEnabled, isTrue);
      expect(data.preferences.emailNewsEnabled, isFalse);
      expect(data.addresses, hasLength(1));
      expect(data.addresses.first.isPrimary, isTrue);
      expect(data.primaryAddress?.city, 'Depok');
    });

    test(
      'LembagaProfileData.fromJson mem-parse profil lembaga & statistik',
      () {
        final data = LembagaProfileData.fromJson(_lembagaJson);

        expect(data.exists, isTrue);
        expect(data.isComplete, isTrue);
        expect(data.user.isLembaga, isTrue);
        expect(data.institution?.name, 'Panti Asuhan Harapan');
        expect(data.institution?.isVerified, isTrue);
        expect(data.stats.kebutuhanAktif, 4);
        expect(data.stats.tawaranMenunggu, 2);
        expect(data.stats.donasiSelesai, 9);
      },
    );
  });

  group('ProfilePage', () {
    testWidgets('menampilkan ajakan masuk saat belum login', (tester) async {
      final request = CookieRequest();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<CookieRequest>.value(value: request),
            ChangeNotifierProvider<AuthProvider>(
              create: (_) => _FakeAuthProvider(request, null),
            ),
          ],
          child: const MaterialApp(home: ProfilePage()),
        ),
      );

      expect(find.text('Belum masuk ke akun'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
    });

    testWidgets('menampilkan profil akun Personal', (tester) async {
      final request = CookieRequest();
      final personal = PersonalProfileData.fromJson(_personalJson);
      final api = _FakeProfileApi(request, ProfileOverview.personal(personal));

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<CookieRequest>.value(value: request),
            ChangeNotifierProvider<AuthProvider>(
              create: (_) => _FakeAuthProvider(request, personal.user),
            ),
          ],
          child: MaterialApp(home: ProfilePage(api: api)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nadia Rahma'), findsWidgets);
      expect(find.text('50'), findsOneWidget);
      expect(find.text('3/6'), findsOneWidget);
      expect(find.text('Jl. Margonda No. 1, Depok 16424'), findsOneWidget);
      expect(find.text('Utama'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Atasan'), 250);
      expect(find.text('Atasan'), findsOneWidget);
      expect(find.text('Aktif'), findsOneWidget);
      expect(find.text('Nonaktif'), findsOneWidget);
    });

    testWidgets('menampilkan profil akun Lembaga Mitra', (tester) async {
      final request = CookieRequest();
      final lembaga = LembagaProfileData.fromJson(_lembagaJson);
      final api = _FakeProfileApi(request, ProfileOverview.lembaga(lembaga));

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<CookieRequest>.value(value: request),
            ChangeNotifierProvider<AuthProvider>(
              create: (_) => _FakeAuthProvider(request, lembaga.user),
            ),
          ],
          child: MaterialApp(home: ProfilePage(api: api)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Panti Asuhan Harapan'), findsWidgets);
      expect(find.text('Terverifikasi'), findsWidgets);
      expect(find.text('Ibu Siti'), findsOneWidget);
      expect(find.text('akta-panti.pdf'), findsOneWidget);
    });
  });
}
