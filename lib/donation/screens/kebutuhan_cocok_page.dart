import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../impact/widgets.dart' show ErrorView;
import '../../shared/app_colors.dart';
import '../donation_api.dart';
import '../models.dart';
import '../widgets.dart';
import 'kebutuhan_aktif_page.dart';
import 'kirim_donasi_page.dart';
import 'pilih_barang_lemari_page.dart';

class KebutuhanCocokPage extends StatefulWidget {
  final List<LemariBarangItem> lemariItems;
  final LemariBarangItem? selectedItem;

  const KebutuhanCocokPage({
    super.key,
    this.lemariItems = const [],
    this.selectedItem,
  });

  @override
  State<KebutuhanCocokPage> createState() => _KebutuhanCocokPageState();
}

class _KebutuhanCocokPageState extends State<KebutuhanCocokPage> {
  late Future<List<Kebutuhan>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = DonationApi(context.read<CookieRequest>()).fetchKebutuhanAktif();
  }

  void _reload() => setState(_load);

  List<LemariBarangItem> get _candidateItems {
    if (widget.selectedItem != null) return [widget.selectedItem!];
    return widget.lemariItems;
  }

  List<Kebutuhan> _filterCocok(List<Kebutuhan> all) {
    final candidates = _candidateItems;
    if (candidates.isEmpty) return all;
    return all.where((k) {
      return candidates.any(
        (b) => k.cocokDengan(
          kategoriBarang: b.kategori,
          ukuranBarang: b.ukuran,
          kondisiBarang: b.kondisi,
        ),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selectedItem;
    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        backgroundColor: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        iconTheme: const IconThemeData(color: AppColors.ink),
        title: const Text(
          'Cocok dengan lemarimu',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        actions: const [DonationHeaderAvatar()],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
      ),
      body: FutureBuilder<List<Kebutuhan>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.maroon),
            );
          }
          if (snapshot.hasError) {
            return ErrorView(
              error: donationErrorMessage(
                snapshot.error!,
                fallback: 'Gagal memuat kebutuhan yang cocok. Periksa koneksi internetmu lalu coba lagi.',
              ),
              onRetry: _reload,
            );
          }

          final matched = _filterCocok(snapshot.data ?? []);
          if (matched.isEmpty) {
            return DonationEmptyView(
              icon: Icons.checkroom_outlined,
              title: selected != null
                  ? 'Belum ada kebutuhan yang cocok untuk ${selected.namaBarang}'
                  : 'Belum ada kebutuhan yang cocok',
              subtitle: 'Saat ini belum ada kebutuhan aktif yang sesuai dengan ukuran dan kategori barang ini. Kamu tetap bisa melihat seluruh kebutuhan aktif lembaga mitra.',
              actionLabel: selected != null
                  ? 'Lihat semua kebutuhan aktif'
                  : 'Kembali ke Donasikan',
              onAction: () {
                if (selected != null) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const KebutuhanAktifPage(showDrawer: false),
                    ),
                  );
                } else {
                  Navigator.pop(context);
                }
              },
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              DonationEyebrow(
                selected != null
                    ? 'DONASI · ${selected.namaBarang}'
                    : 'DONASI · COCOK DENGAN LEMARIMU',
              ),
              const SizedBox(height: 4),
              const DonationSerifTitle(
                normalText: 'Siap kamu ',
                italicAccent: 'donasikan',
              ),
              const SizedBox(height: 10),
              ...matched.map(
                (item) => KebutuhanCard(
                  item: item,
                  actionLabel: selected != null
                      ? 'Donasikan barang ini'
                      : 'Pilih dari lemari',
                  onAction: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => selected != null
                            ? KirimDonasiPage(
                                kebutuhan: item,
                                lemariItem: selected,
                              )
                            : PilihBarangLemariPage(
                                kebutuhan: item,
                                lemariItems: widget.lemariItems,
                              ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
