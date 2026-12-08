import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:sayangin_mobile/auth/auth_provider.dart';
import 'package:sayangin_mobile/auth/models.dart';
import 'package:sayangin_mobile/lemari/lemari_api.dart';
import 'package:sayangin_mobile/lemari/models.dart';
import 'package:sayangin_mobile/lemari/screens/lemari_form_page.dart';
import 'package:sayangin_mobile/lemari/screens/lemari_page.dart';
import 'package:sayangin_mobile/lemari/widgets.dart';

class _FakeLemariAuthProvider extends AuthProvider {
  final AuthUser? _fakeUser;

  _FakeLemariAuthProvider(super.request, this._fakeUser);

  @override
  AuthUser? get user => _fakeUser;

  @override
  bool get isLoggedIn => _fakeUser != null;
}

const _lembagaUser = AuthUser(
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

Widget _wrapLemari(AuthUser? user, Widget child) {
  final request = CookieRequest();
  return MultiProvider(
    providers: [
      Provider<CookieRequest>.value(value: request),
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => _FakeLemariAuthProvider(request, user),
      ),
    ],
    child: MaterialApp(home: child),
  );
}

// Memastikan JSON dari /lemari/api/... (lemari/api.py di repo web) bisa dibaca model Lemari.
// Bentuk JSON di sini disalin dari respons asli API.
const itemJson = {
  'id': 1,
  'name': 'Kemeja linen',
  'category': 'atasan',
  'category_label': 'Atasan',
  'size': 'M',
  'last_used': '3–6 bulan lalu',
  'color': 'Putih',
  'purchased_at': '',
  'notes': '',
  'reminder_enabled': true,
  'photo_url': null,
  'status': null,
  'created_at': '2026-12-01T16:37:05.734337Z',
};

void main() {
  test('WardrobeItem.fromJson', () {
    final item = WardrobeItem.fromJson(itemJson);
    expect(item.categoryLabel, 'Atasan');
    expect(item.reminderEnabled, true);
    expect(item.photoUrl, isNull);
    expect(item.status, isNull);
    expect(item.createdAt.toUtc().year, 2026);
  });

  test('WardrobeItem.fromJson dengan status dan foto', () {
    final item = WardrobeItem.fromJson({
      ...itemJson,
      'photo_url': 'http://testserver/lemari/foto/1/',
      'status': {'jenis': 'dijual', 'label': 'Terjual'},
    });
    expect(item.photoUrl, 'http://testserver/lemari/foto/1/');
    expect(item.status!.kind, 'dijual');
    expect(item.status!.label, 'Terjual');
  });

  test('LemariSummary.fromJson', () {
    final summary = LemariSummary.fromJson({
      'total': 1,
      'dijual': 0,
      'didonasikan': 0,
      'reminders': [itemJson],
      'pilihan': {
        'kategori': [
          {'value': 'atasan', 'label': 'Atasan'},
          {'value': 'luaran', 'label': 'Luaran'},
        ],
        'ukuran': ['S', 'M', '38'],
        'terakhir_dipakai': [
          'Kurang dari 1 bulan',
          '1–3 bulan lalu',
          '3–6 bulan lalu',
          'Lebih dari 6 bulan',
          'Lupa',
        ],
      },
    });
    expect(summary.total, 1);
    expect(summary.reminders.single.name, 'Kemeja linen');
    expect(summary.categories['luaran'], 'Luaran');
    expect(summary.lastUsedOptions.last, 'Lupa');
    expect(summary.sizes, ['S', 'M', '38']);
  });

  test('SellForm.fromJson dan SellResult.fromJson', () {
    final form = SellForm.fromJson({
      'values': {
        'title': 'Kemeja linen',
        'category': 'atasan',
        'size': 'M',
        'condition': 'terawat',
        'condition_notes': 'Kancing lengkap',
        'price': '',
        'weight': 800,
        'shipped_from': 'Rumah · Depok',
      },
      'listing_id': null,
      'product_id': null,
      'blocked': null,
      'pilihan': {
        'kategori': [
          {'value': 'atasan', 'label': 'Atasan'},
        ],
        'ukuran': ['S', 'M'],
        'kondisi': [
          {'value': 'terawat', 'label': 'Bekas, terawat'},
        ],
      },
    });
    expect(form.values['weight'], 800);
    expect(form.listingId, isNull);
    expect(form.blocked, isNull);
    expect(form.conditions['terawat'], 'Bekas, terawat');

    final result = SellResult.fromJson({
      'listing_id': 3,
      'product_id': 12,
      'item': {
        ...itemJson,
        'status': {'jenis': 'dijual', 'label': 'Dijual'},
      },
    });
    expect(result.productId, 12);
    expect(result.item.status!.label, 'Dijual');
  });

  // "Kapan dibeli" disimpan "YYYY-MM" seperti di web, ditampilkan "Agustus 2025"
  test('monthLabel', () {
    expect(monthLabel('2025-08'), 'Agustus 2025');
    expect(monthLabel('2024-12'), 'Desember 2024');
    expect(monthLabel('kemarin'), 'kemarin');
    expect(monthLabel('2025-13'), '2025-13');
  });

  test('fromJson defensif terhadap field null atau kosong', () {
    final item = WardrobeItem.fromJson(const {});
    expect(item.id, 0);
    expect(item.name, '');
    expect(item.reminderEnabled, false);
    expect(item.photoUrl, isNull);
    expect(item.status, isNull);

    final summary = LemariSummary.fromJson(const {});
    expect(summary.total, 0);
    expect(summary.reminders, isEmpty);
    expect(summary.categories, isEmpty);

    final sellForm = SellForm.fromJson(const {});
    expect(sellForm.values, isEmpty);
    expect(sellForm.categories, isEmpty);
    expect(sellForm.conditions, isEmpty);

    final sellResult = SellResult.fromJson(const {});
    expect(sellResult.listingId, 0);
    expect(sellResult.productId, 0);
  });

  test(
    'lemariErrorMessage menjaga pesan API dan menyembunyikan exception mentah',
    () {
      expect(
        lemariErrorMessage(LemariApiException('Barang tidak ditemukan.')),
        'Barang tidak ditemukan.',
      );
      expect(
        lemariErrorMessage(
          const FormatException('Unexpected character'),
          fallback: 'Gagal memuat data.',
        ),
        'Gagal memuat data.',
      );
    },
  );

  group('Lemari widget tests', () {
    setUpAll(() {
      GoogleFonts.config.allowRuntimeFetching = false;
    });

    testWidgets(
      'LemariPage menampilkan ajakan masuk dan tombol Masuk untuk tamu',
      (tester) async {
        var loginTapped = false;
        await tester.pumpWidget(
          _wrapLemari(
            null,
            LemariPage(onLoginRequested: () => loginTapped = true),
          ),
        );

        expect(find.text('Masuk untuk membuka lemarimu'), findsOneWidget);
        expect(find.text('Masuk'), findsOneWidget);

        await tester.tap(find.text('Masuk'));
        await tester.pump();
        expect(loginTapped, isTrue);
      },
    );

    testWidgets('LemariPage memblokir akun Lembaga dengan pesan ramah', (
      tester,
    ) async {
      await tester.pumpWidget(_wrapLemari(_lembagaUser, const LemariPage()));

      expect(find.text('Khusus Akun Personal'), findsOneWidget);
    });

    testWidgets(
      'LemariFormPage aman bila kategori awal tidak ada di daftar pilihan',
      (tester) async {
        final summary = LemariSummary(
          total: 1,
          sold: 0,
          donated: 0,
          reminders: const [],
          categories: const {'atasan': 'Atasan'},
          sizes: const ['M'],
          lastUsedOptions: const ['Kurang dari 1 bulan'],
        );
        final legacyItem = WardrobeItem.fromJson({
          ...itemJson,
          'category': 'kategori_lama_tidak_ada',
        });

        await tester.pumpWidget(
          _wrapLemari(null, LemariFormPage(options: summary, item: legacyItem)),
        );

        expect(find.text('Ubah '), findsNothing);
        expect(find.text('Simpan perubahan'), findsOneWidget);

        await tester.tap(find.text('Simpan perubahan'));
        await tester.pump();

        expect(
          find.text(
            'Lengkapi foto, nama barang, kategori, dan terakhir dipakai.',
          ),
          findsOneWidget,
        );
      },
    );
  });
}
