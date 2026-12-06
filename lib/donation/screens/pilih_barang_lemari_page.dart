import 'package:flutter/material.dart';
import 'package:sayangin_mobile/impact/widgets.dart';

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
      backgroundColor: ImpactColors.paper,
      appBar: AppBar(
        backgroundColor: ImpactColors.paper,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        iconTheme: const IconThemeData(color: ImpactColors.ink),
        title: const Text(
          'Pilih barang dari lemari',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: ImpactColors.ink),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: ImpactColors.border),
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

          // Banner Ringkasan Kebutuhan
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
                    color: ImpactColors.ink,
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
                  style: const TextStyle(fontSize: 12.5, color: ImpactColors.inkSoft, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // State Cocok vs State Kosong / Belum Cocok
          if (cocok.isEmpty) ...[
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: ImpactColors.border),
              ),
              child: Column(
                children: [
                  const Icon(Icons.checkroom_outlined, size: 40, color: ImpactColors.inkMuted),
                  const SizedBox(height: 10),
                  const Text(
                    'Belum ada barang di lemari yang cocok',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: ImpactColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Kamu tetap bisa menawarkan barang lain secara langsung dengan mengisi detail barang di halaman berikutnya.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: ImpactColors.inkMuted, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  DonationPillButton(
                    label: 'Tawarkan barang langsung',
                    icon: Icons.add,
                    expand: true,
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => KirimDonasiPage(kebutuhan: kebutuhan),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ] else ...[
            ...cocok.map(
              (item) => Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: ImpactColors.border)),
                ),
                child: Row(
                  children: [
                    if (item.fotoUrl.isNotEmpty) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(
                          item.fotoUrl,
                          width: 52,
                          height: 52,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _placeholderThumb(),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.namaBarang,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: ImpactColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${item.kategoriLabel}${item.ukuran.isNotEmpty ? ' · ukuran ${item.ukuran}' : ''}',
                            style: const TextStyle(fontSize: 12.5, color: ImpactColors.inkMuted),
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
          ],

          // Bagian Belum Cocok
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
                  border: Border(bottom: BorderSide(color: ImpactColors.border)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.namaBarang,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: ImpactColors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.kategoriLabel}${item.ukuran.isNotEmpty ? ' · ukuran ${item.ukuran}' : ''} · kategori atau ukuran berbeda',
                      style: const TextStyle(fontSize: 12, color: ImpactColors.inkMuted),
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

  Widget _placeholderThumb() {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: ImpactColors.grey100,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(Icons.checkroom_outlined, color: ImpactColors.inkMuted),
    );
  }
}