import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:sayangin_mobile/impact/widgets.dart';

import '../donation_api.dart';
import '../models.dart';
import '../widgets.dart';
import 'donasiku_page.dart';
import 'kebutuhan_cocok_page.dart';
import 'pilih_barang_lemari_page.dart';

class KebutuhanAktifPage extends StatefulWidget {
  final List<LemariBarangItem> lemariItems;
  final bool showDrawer;

  const KebutuhanAktifPage({
    super.key,
    this.lemariItems = const [],
    this.showDrawer = true,
  });

  @override
  State<KebutuhanAktifPage> createState() => _KebutuhanAktifPageState();
}

class _KebutuhanAktifPageState extends State<KebutuhanAktifPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedKategori = '';
  late Future<List<Kebutuhan>> _future;

  // Chip filter populer sesuai kategori di pilihan.py
  static const List<MapEntry<String, String>> _filterChips = [
    MapEntry('', 'Semua'),
    MapEntry('atasan', 'Atasan'),
    MapEntry('luaran', 'Luaran'),
    MapEntry('bawahan', 'Bawahan'),
    MapEntry('sepatu', 'Sepatu'),
    MapEntry('tas', 'Tas'),
    MapEntry('buku', 'Buku'),
    MapEntry('mainan', 'Mainan'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _load() {
    _future = DonationApi(context.read<CookieRequest>()).fetchKebutuhanAktif(
      q: _searchCtrl.text,
      kategori: _selectedKategori,
    );
  }

  void _reload() => setState(_load);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ImpactColors.paper,
      drawer: widget.showDrawer ? const DonationDrawer() : null,
      appBar: AppBar(
        backgroundColor: ImpactColors.paper,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        iconTheme: const IconThemeData(color: ImpactColors.ink),
        title: const Text(
          'Kebutuhan aktif',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: ImpactColors.ink,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: ImpactColors.border),
        ),
      ),
      body: RefreshIndicator(
        color: ImpactColors.maroon,
        onRefresh: () async => _reload(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            const DonationEyebrow('DONASI · LEMBAGA TERVERIFIKASI'),
            const SizedBox(height: 4),
            const DonationSerifTitle(
              normalText: 'Yang sedang ',
              italicAccent: 'dibutuhkan',
            ),
            const SizedBox(height: 14),

            // Tombol cocokkan dengan lemari
            DonationPillButton(
              label: 'Tawarkan barang dari lemarimu',
              icon: Icons.checkroom_outlined,
              expand: true,
              height: 44,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => KebutuhanCocokPage(lemariItems: widget.lemariItems),
                  ),
                );
              },
            ),
            const SizedBox(height: 14),

            // Pencarian
            TextField(
              controller: _searchCtrl,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _reload(),
              decoration: InputDecoration(
                hintText: 'Cari barang yang dibutuhkan...',
                hintStyle: const TextStyle(fontSize: 14, color: ImpactColors.inkMuted),
                prefixIcon: const Icon(Icons.search, size: 20, color: ImpactColors.inkMuted),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18, color: ImpactColors.inkMuted),
                        onPressed: () {
                          _searchCtrl.clear();
                          _reload();
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: ImpactColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: ImpactColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: ImpactColors.maroon),
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),

            // Filter Chips Horizontal
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _filterChips.map((chip) {
                  final active = _selectedKategori == chip.key;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(chip.value),
                      selected: active,
                      showCheckmark: false,
                      labelStyle: TextStyle(
                        fontSize: 13,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                        color: active ? Colors.white : ImpactColors.ink,
                      ),
                      backgroundColor: Colors.white,
                      selectedColor: ImpactColors.ink,
                      side: BorderSide(
                        color: active ? ImpactColors.ink : ImpactColors.ink.withValues(alpha: 0.18),
                      ),
                      shape: const StadiumBorder(),
                      onSelected: (_) {
                        _selectedKategori = chip.key;
                        _reload();
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),

            // Daftar Kebutuhan dari API
            FutureBuilder<List<Kebutuhan>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator(color: ImpactColors.maroon)),
                  );
                }
                if (snapshot.hasError) {
                  return ErrorView(error: snapshot.error!, onRetry: _reload);
                }

                final items = snapshot.data ?? [];
                if (items.isEmpty) {
                  return const DonationEmptyView(
                    icon: Icons.volunteer_activism_outlined,
                    title: 'Belum ada kebutuhan aktif',
                    subtitle: 'Coba ubah filter atau kata kunci pencarianmu.',
                  );
                }

                return Column(
                  children: items
                      .map(
                        (item) => KebutuhanCard(
                          item: item,
                          actionLabel: 'Tawarkan barang',
                          onAction: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PilihBarangLemariPage(
                                  kebutuhan: item,
                                  lemariItems: widget.lemariItems,
                                ),
                              ),
                            );
                          },
                        ),
                      )
                      .toList(),
                );
              },
            ),

            const SizedBox(height: 16),

            // Kartu Status Donasiku (sesuai donor-status-card di HTML)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: DonationPalette.cardPanel,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pantau tawaran donasimu',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: ImpactColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Lihat status konfirmasi lembaga dan riwayat barang yang sudah kamu donasikan.',
                    style: TextStyle(fontSize: 13, color: ImpactColors.inkSoft, height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  DonationOutlinePillButton(
                    label: 'Lihat Donasiku',
                    expand: true,
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const DonasikuPage()),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}