import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:sayangin_mobile/auth/auth_provider.dart';
import 'package:sayangin_mobile/donation/donation_api.dart';
import 'package:sayangin_mobile/donation/models.dart';
import 'package:sayangin_mobile/donation/screens/kebutuhan_form_page.dart';
import 'package:sayangin_mobile/donation/screens/kirim_donasi_page.dart';
import 'package:sayangin_mobile/donation/screens/pilih_barang_lemari_page.dart';

class _FakeDonationCookieRequest extends CookieRequest {
  final Future<dynamic> Function(String url)? onGet;

  _FakeDonationCookieRequest({this.onGet});

  @override
  Future<dynamic> get(String url) async {
    if (onGet != null) return onGet!(url);
    return const [];
  }
}

Kebutuhan _kebutuhan({
  String kategori = 'buku',
  List<String> ukuranList = const [],
  String kondisiMin = 'terawat',
}) {
  return Kebutuhan(
    id: 1,
    namaLembaga: 'Panti Kasih',
    namaBarang: 'Buku cerita anak',
    kategori: kategori,
    jumlah: 2,
    terpenuhi: 0,
    sisa: 2,
    persen: 0,
    ukuran: ukuranList.join(', '),
    ukuranList: ukuranList,
    kondisiMin: kondisiMin,
    tenggat: null,
    fotoUrl: '',
    cerita: '',
    status: 'aktif',
    kedaluwarsa: false,
    jumlahTawaranMenunggu: 0,
    dibuat: DateTime(2026, 12, 1),
    diubah: DateTime(2026, 12, 1),
  );
}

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
  group('Donation models', () {
    test(
      'LemariBarangItem.fromJson membaca field dari WardrobeItemSerializer',
      () {
        final item = LemariBarangItem.fromJson({
          'id': 42,
          'name': 'Buku Matematika',
          'category': 'buku',
          'category_label': 'Buku',
          'size': '',
          'last_used': '3–6 bulan lalu',
          'photo_url': '/lemari/foto/42/',
          'status': null,
        });

        expect(item.lemariId, '42');
        expect(item.namaBarang, 'Buku Matematika');
        expect(item.kategori, 'buku');
        expect(item.kategoriLabel, 'Buku');
        expect(item.fotoUrl, '/lemari/foto/42/');
        // Serializer lemari belum menyediakan kondisi barang; Donasi memakai default web.
        expect(item.kondisi, 'terawat');
      },
    );

    test(
      'kebutuhan cocok dengan kategori, ukuran, dan kondisi yang memenuhi',
      () {
        final kebutuhan = _kebutuhan(
          kategori: 'atasan',
          ukuranList: const ['M', 'L'],
          kondisiMin: 'terawat',
        );

        expect(
          kebutuhan.cocokDengan(
            kategoriBarang: 'atasan',
            ukuranBarang: 'M',
            kondisiBarang: 'seperti_baru',
          ),
          isTrue,
        );
        expect(
          kebutuhan.cocokDengan(
            kategoriBarang: 'bawahan',
            ukuranBarang: 'M',
            kondisiBarang: 'terawat',
          ),
          isFalse,
        );
        expect(
          kebutuhan.cocokDengan(
            kategoriBarang: 'atasan',
            ukuranBarang: 'XL',
            kondisiBarang: 'terawat',
          ),
          isFalse,
        );
        expect(
          kebutuhan.cocokDengan(
            kategoriBarang: 'atasan',
            ukuranBarang: 'M',
            kondisiBarang: 'cacat',
          ),
          isFalse,
        );
      },
    );
  });

  group('PilihBarangLemariPage', () {
    testWidgets(
      'menampilkan barang cocok dan memisahkan barang yang belum cocok',
      (tester) async {
        final cocok = LemariBarangItem(
          lemariId: '42',
          namaBarang: 'Buku Matematika',
          kategori: 'buku',
          ukuran: '',
        );
        final belumCocok = LemariBarangItem(
          lemariId: '43',
          namaBarang: 'Blazer',
          kategori: 'luaran',
          ukuran: '',
        );

        await tester.pumpWidget(
          _wrapWithAuth(
            PilihBarangLemariPage(
              kebutuhan: _kebutuhan(),
              lemariItems: [cocok, belumCocok],
            ),
          ),
        );

        expect(find.text('Buku Matematika'), findsOneWidget);
        expect(find.text('Pilih'), findsOneWidget);
        expect(find.text('Belum cocok'), findsOneWidget);
        expect(find.text('Blazer'), findsOneWidget);
      },
    );

    testWidgets(
      'menampilkan aksi Tambah barang saat tidak ada barang yang cocok',
      (tester) async {
        await tester.pumpWidget(
          _wrapWithAuth(
            PilihBarangLemariPage(
              kebutuhan: _kebutuhan(),
              lemariItems: [
                LemariBarangItem(
                  lemariId: '43',
                  namaBarang: 'Blazer',
                  kategori: 'luaran',
                  ukuran: '',
                ),
              ],
            ),
          ),
        );

        expect(
          find.text('Belum ada barang di lemari yang cocok'),
          findsOneWidget,
        );
        expect(find.text('Tambah barang'), findsOneWidget);
        expect(find.byIcon(Icons.add), findsOneWidget);
        expect(find.text('Blazer'), findsOneWidget);
      },
    );
  });

  group('Defensive parsing & DonationApi error handling', () {
    test(
      'fromJson defensif terhadap field null/kosong dan tanggal tidak valid',
      () {
        final kebutuhan = Kebutuhan.fromJson(const {
          'tenggat': 'bukan-tanggal',
          'dibuat': null,
          'diubah': '',
        });
        expect(kebutuhan.id, 0);
        expect(kebutuhan.jumlah, 1);
        expect(kebutuhan.tenggat, isNull);
        expect(kebutuhan.ukuranList, isEmpty);

        final penawaran = Penawaran.fromJson(const {
          'tanggal_rencana': 'invalid',
          'diputuskan_pada': '',
        });
        expect(penawaran.id, 0);
        expect(penawaran.jumlah, 1);
        expect(penawaran.tanggalRencana, isNull);
        expect(penawaran.diputuskanPada, isNull);

        final dashboard = LembagaDashboard.fromJson(const {});
        expect(dashboard.jumlahMenunggu, 0);
        expect(dashboard.kebutuhanAktif, 0);
        expect(dashboard.diterimaBulanIni, 0);
      },
    );

    test('donationErrorMessage menyembunyikan exception mentah', () {
      expect(
        donationErrorMessage(DonationApiException('Akses ditolak.')),
        'Akses ditolak.',
      );
      expect(
        donationErrorMessage(
          const FormatException('Unexpected HTML'),
          fallback: 'Gagal memuat data.',
        ),
        'Gagal memuat data.',
      );
    });

    test(
      'DonationApi menerjemahkan 403 DRF dan menangkap FormatException',
      () async {
        final api403 = DonationApi(
          _FakeDonationCookieRequest(
            onGet: (_) async => {
              'detail': 'Authentication credentials were not provided.',
            },
          ),
        );
        await expectLater(
          api403.fetchKebutuhanSaya(),
          throwsA(
            isA<DonationApiException>().having(
              (e) => e.message,
              'message',
              contains('Sesi login kamu belum aktif'),
            ),
          ),
        );

        final apiHtml = DonationApi(
          _FakeDonationCookieRequest(
            onGet: (_) async => throw const FormatException('<html>502</html>'),
          ),
        );
        await expectLater(
          apiHtml.fetchKebutuhanAktif(),
          throwsA(
            isA<DonationApiException>().having(
              (e) => e.message,
              'message',
              contains('data JSON yang valid'),
            ),
          ),
        );
      },
    );
  });

  group('Donation forms', () {
    testWidgets(
      'KebutuhanFormPage aman untuk kategori tak dikenal dan memvalidasi nama & URL foto',
      (tester) async {
        final legacy = _kebutuhan(kategori: 'kategori_tidak_dikenal');
        await tester.pumpWidget(
          _wrapWithAuth(KebutuhanFormPage(kebutuhan: legacy)),
        );

        expect(find.text('Ubah kebutuhan'), findsOneWidget);

        // Kosongkan nama barang dan isi URL foto tidak valid.
        await tester.enterText(find.byType(TextFormField).first, '');
        await tester.enterText(
          find.byWidgetPredicate(
            (w) => w is TextField && w.decoration?.hintText == 'https://...',
          ),
          'ftp://bad',
        );
        await tester.tap(find.text('Tayangkan'));
        await tester.pumpAndSettle();

        expect(find.text('Nama barang wajib diisi.'), findsOneWidget);
        expect(
          find.text(
            'Masukkan URL foto yang valid (diawali http:// atau https://).',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            'Periksa kembali kolom yang masih kosong atau tidak valid.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'KirimDonasiPage mewajibkan centang konfirmasi kelayakan sebelum kirim',
      (tester) async {
        await tester.pumpWidget(
          _wrapWithAuth(KirimDonasiPage(kebutuhan: _kebutuhan())),
        );

        await tester.tap(find.text('Kirim tawaran'));
        await tester.pump();

        expect(
          find.text('Centang konfirmasi kelayakan barang terlebih dahulu.'),
          findsOneWidget,
        );
      },
    );
  });
}
