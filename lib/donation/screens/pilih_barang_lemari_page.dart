import 'package:flutter/material.dart';

import '../../shared/app_colors.dart';
import '../models.dart';
import '../widgets.dart';
import 'kirim_donasi_page.dart';

class PilihBarangLemariPage extends StatelessWidget {
  final Kebutuhan kebutuhan;
  final List<LemariBarangItem> lemariItems;

  const PilihBarangLemariPage({
    super.key,
    required this.kebutuhan,
    this.lemariItems = const [],
  });

  @override
  Widget build(BuildContext context) {
    final cocok = <LemariBarangItem>[];
    final belumCocok = <LemariBarangItem>[];

    for (final item in lemariItems) {
      if (kebutuhan.cocokDengan(
        kategoriBarang: item.kategori,
        ukuranBarang: item.ukuran,
        kondisiBarang: item.kondisi,
      )) {
        cocok.add(item);
      } else {
        belumCocok.add(item);
      }
    }

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        backgroundColor: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        iconTheme: const IconThemeData(color: AppColors.ink),
        title: const Text(
          'Pilih barang',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink),
        ),
        actions: const [DonationHeaderAvatar()],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          DonationEyebrow('DONASI KE ${kebutuhan.namaLembaga}'),
          const SizedBox(height: 4),
          const DonationSerifTitle(
            normalText: 'Pilih barang ',
            italicAccent: 'dari lemarimu',
          ),
          const SizedBox(height: 14),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: DonationPalette.cardPanel,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Butuh: ${kebutuhan.namaBarang}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    kebutuhan.kategoriLabel,
                    if (kebutuhan.ukuranLabel.isNotEmpty) 'ukuran ${kebutuhan.ukuranLabel}',
                    'minimal ${kebutuhan.kondisiMinLabel.toLowerCase()}',
                    if (kebutuhan.tenggat != null) 'tenggat ${formatFullDate(kebutuhan.tenggat!)}',
                  ].join(' · '),
                  style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          if (cocok.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.checkroom_outlined,
                    size: 40,
                    color: AppColors.inkMuted,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Belum ada barang di lemari yang cocok',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const SizedBox(height: 16),
                  DonationPillButton(
                    label: 'Tambah barang',
                    icon: Icons.add,
                    expand: true,
                    height: 42,
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Fitur tambah barang belum tersedia.'),
                        ),
                      );
                    },
                  ),
                ],
              ),
            )
          else
            ...cocok.map(
              (item) => Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.namaBarang,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${item.kategoriLabel}${item.ukuran.isNotEmpty ? ' · ukuran ${item.ukuran}' : ''}',
                            style: const TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
                          ),
                        ],
                      ),
                    ),
                    DonationPillButton(
                      label: 'Pilih',
                      height: 36,
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => KirimDonasiPage(
                              kebutuhan: kebutuhan,
                              lemariItem: item,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),

          if (belumCocok.isNotEmpty) ...[
            const SizedBox(height: 24),
            const DonationSerifTitle(
              normalText: 'Belum ',
              italicAccent: 'cocok',
              fontSize: 22,
            ),
            const SizedBox(height: 8),
            ...belumCocok.map(
              (item) => Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppColors.border)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.namaBarang,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.kategoriLabel}${item.ukuran.isNotEmpty ? ' · ukuran ${item.ukuran}' : ''} · kategori atau ukuran berbeda',
                      style: const TextStyle(fontSize: 12, color: AppColors.inkMuted),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
