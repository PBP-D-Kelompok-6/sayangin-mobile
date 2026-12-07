import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:sayangin_mobile/auth/auth_provider.dart';
import 'package:sayangin_mobile/auth/models.dart';
import 'package:sayangin_mobile/profile/models.dart';
import 'package:sayangin_mobile/profile/profile_api.dart';
import 'package:sayangin_mobile/profile/screens/edit_lembaga_profile_page.dart';
import 'package:sayangin_mobile/profile/screens/edit_preferences_page.dart';
import 'package:sayangin_mobile/profile/screens/edit_profile_page.dart';
import 'package:sayangin_mobile/profile/screens/profile_page.dart';

class _FakeAuthProvider extends AuthProvider {
  AuthUser? _fakeUser;

  _FakeAuthProvider(super.request, this._fakeUser);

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
}

class _FakeProfileApi extends ProfileApi {
  final ProfileOverview overview;
  Map<String, dynamic>? lastProfileUpdate;
  Map<String, dynamic>? lastPreferencesUpdate;
  Map<String, dynamic>? lastLembagaUpdate;

  _FakeProfileApi(super.request, this.overview);

  @override
  Future<ProfileOverview> fetchProfile(AuthUser user) async => overview;

  @override
  Future<UpdatedPersonalUser> updateProfile({
    required String fullName,
    required String email,
    required String phoneNumber,
  }) async {
    lastProfileUpdate = {
      'full_name': fullName,
      'email': email,
      'phone_number': phoneNumber,
    };
    return UpdatedPersonalUser(
      username: overview.personal?.user.username ?? 'user',
      email: email,
      firstName: fullName.split(' ').first,
      fullName: fullName,
      phoneNumber: phoneNumber,
    );
  }

  @override
  Future<UserPreferences> updatePreferences({
    required List<String> sizes,
    required List<String> categories,
    required bool reminderEnabled,
    required bool emailNewsEnabled,
  }) async {
    lastPreferencesUpdate = {
      'sizes': sizes,
      'categories': categories,
      'reminder': reminderEnabled,
      'email_newsletter': emailNewsEnabled,
    };
    return UserPreferences(
      sizes: sizes,
      categories: categories,
      reminderEnabled: reminderEnabled,
      emailNewsEnabled: emailNewsEnabled,
    );
  }

  @override
  Future<InstitutionData> saveLembagaProfile({
    required String name,
    required String institutionType,
    required String address,
    String city = '',
    String personInCharge = '',
    String contactPhone = '',
    String email = '',
    String description = '',
    int? beneficiariesCount,
    int? foundedYear,
    String legalDocumentName = '',
  }) async {
    lastLembagaUpdate = {
      'name': name,
      'institution_type': institutionType,
      'address': address,
      'city': city,
      'person_in_charge': personInCharge,
      'contact_phone': contactPhone,
      'email': email,
      'description': description,
      'beneficiaries_count': beneficiariesCount,
      'founded_year': foundedYear,
      'legal_document_name': legalDocumentName,
    };
    return InstitutionData(
      id: 3,
      name: name,
      institutionType: institutionType,
      institutionTypeDisplay:
          institutionTypeOptions[institutionType] ?? institutionType,
      description: description,
      address: address,
      city: city,
      personInCharge: personInCharge,
      contactPhone: contactPhone,
      legalDocumentName: legalDocumentName,
      beneficiariesCount: beneficiariesCount,
      foundedYear: foundedYear,
      isVerified: false,
      isComplete: true,
    );
  }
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

  group('EditProfilePage & EditPreferencesPage', () {
    testWidgets(
      'EditProfilePage memvalidasi form dan menyimpan perubahan ke API & AuthProvider',
      (tester) async {
        final request = CookieRequest();
        final personal = PersonalProfileData.fromJson(_personalJson);
        final authProvider = _FakeAuthProvider(request, personal.user);
        final api = _FakeProfileApi(
          request,
          ProfileOverview.personal(personal),
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<CookieRequest>.value(value: request),
              ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ],
            child: MaterialApp(
              home: EditProfilePage(user: personal.user, api: api),
            ),
          ),
        );

        // Uji validasi kosong & email tidak valid
        await tester.enterText(find.byType(TextFormField).at(0), '');
        await tester.enterText(find.byType(TextFormField).at(1), 'salah-email');
        await tester.tap(find.widgetWithText(FilledButton, 'Simpan perubahan'));
        await tester.pumpAndSettle();

        expect(find.text('Nama lengkap wajib diisi.'), findsOneWidget);
        expect(find.text('Format email belum benar.'), findsOneWidget);

        // Uji simpan valid
        await tester.enterText(find.byType(TextFormField).at(0), 'Nadia Putri');
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'nadia.putri@email.com',
        );
        await tester.enterText(find.byType(TextFormField).at(2), '08999999999');
        await tester.tap(find.widgetWithText(FilledButton, 'Simpan perubahan'));
        await tester.pumpAndSettle();

        expect(api.lastProfileUpdate, {
          'full_name': 'Nadia Putri',
          'email': 'nadia.putri@email.com',
          'phone_number': '08999999999',
        });
        expect(authProvider.user?.fullName, 'Nadia Putri');
        expect(authProvider.user?.email, 'nadia.putri@email.com');
      },
    );

    testWidgets(
      'EditPreferencesPage mengirim chip ukuran, kategori, dan switch terbaru',
      (tester) async {
        final request = CookieRequest();
        final personal = PersonalProfileData.fromJson(_personalJson);
        final api = _FakeProfileApi(
          request,
          ProfileOverview.personal(personal),
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<CookieRequest>.value(value: request),
              ChangeNotifierProvider<AuthProvider>(
                create: (_) => _FakeAuthProvider(request, personal.user),
              ),
            ],
            child: MaterialApp(
              home: EditPreferencesPage(
                preferences: personal.preferences,
                api: api,
              ),
            ),
          ),
        );

        // Awalnya sizes=['M','L'], categories=['Atasan','Luaran'], reminder=true, newsletter=false
        await tester.tap(find.widgetWithText(FilterChip, 'S'));
        await tester.tap(find.widgetWithText(FilterChip, 'L'));
        await tester.tap(find.widgetWithText(FilterChip, 'Tas'));
        await tester.pump();

        await tester.ensureVisible(find.text('Kabar barang baru lewat email'));
        await tester.tap(find.text('Kabar barang baru lewat email'));
        await tester.pump();

        await tester.ensureVisible(
          find.widgetWithText(FilledButton, 'Simpan preferensi'),
        );
        await tester.tap(
          find.widgetWithText(FilledButton, 'Simpan preferensi'),
        );
        await tester.pumpAndSettle();

        expect(api.lastPreferencesUpdate, {
          'sizes': ['S', 'M'],
          'categories': ['Atasan', 'Luaran', 'Tas'],
          'reminder': true,
          'email_newsletter': true,
        });
      },
    );

    testWidgets(
      'EditLembagaProfilePage memvalidasi field wajib dan menyimpan profil lembaga',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final request = CookieRequest();
        final lembaga = LembagaProfileData.fromJson(_lembagaJson);
        final authProvider = _FakeAuthProvider(request, lembaga.user);
        final api = _FakeProfileApi(request, ProfileOverview.lembaga(lembaga));

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<CookieRequest>.value(value: request),
              ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ],
            child: MaterialApp(
              home: EditLembagaProfilePage(data: lembaga, api: api),
            ),
          ),
        );

        // Kosongkan nama & alamat -> validasi gagal
        await tester.enterText(find.byType(TextFormField).at(0), '');
        await tester.enterText(find.byType(TextFormField).at(1), '');
        await tester.tap(
          find.widgetWithText(FilledButton, 'Simpan profil lembaga'),
        );
        await tester.pumpAndSettle();

        expect(find.text('Nama lembaga wajib diisi.'), findsOneWidget);
        expect(find.text('Alamat lembaga wajib diisi.'), findsOneWidget);

        // Isi valid & simpan
        await tester.enterText(
          find.byType(TextFormField).at(0),
          'Yayasan Kasih Baru',
        );
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'Jl. Nusantara No. 8',
        );
        await tester.enterText(find.byType(TextFormField).at(2), 'Bandung');
        await tester.enterText(
          find.byType(TextFormField).at(5),
          'kasih@yayasan.org',
        );

        await tester.tap(
          find.widgetWithText(FilledButton, 'Simpan profil lembaga'),
        );
        await tester.pumpAndSettle();

        expect(api.lastLembagaUpdate?['name'], 'Yayasan Kasih Baru');
        expect(api.lastLembagaUpdate?['address'], 'Jl. Nusantara No. 8');
        expect(api.lastLembagaUpdate?['city'], 'Bandung');
        expect(api.lastLembagaUpdate?['email'], 'kasih@yayasan.org');
        expect(authProvider.user?.email, 'kasih@yayasan.org');
      },
    );
  });
}
