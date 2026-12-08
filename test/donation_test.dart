import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:sayangin_mobile/auth/auth_provider.dart';
import 'package:sayangin_mobile/donation/models.dart';
import 'package:sayangin_mobile/donation/screens/pilih_barang_lemari_page.dart';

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
    test('LemariBarangItem.fromJson membaca field dari WardrobeItemSerializer', () {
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
    });

    test('kebutuhan cocok dengan kategori, ukuran, dan kondisi yang memenuhi', () {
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
    });
  });

  group('PilihBarangLemariPage', () {
    testWidgets('menampilkan barang cocok dan memisahkan barang yang belum cocok', (tester) async {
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
    });

    testWidgets('menampilkan aksi Tambah barang saat tidak ada barang yang cocok', (tester) async {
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

      expect(find.text('Belum ada barang di lemari yang cocok'), findsOneWidget);
      expect(find.text('Tambah barang'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
      expect(find.text('Blazer'), findsOneWidget);
    });
  });
}
