import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../impact/widgets.dart' show ErrorView;
import '../../shared/app_colors.dart';
import '../donation_api.dart';
import '../models.dart';
import '../widgets.dart';
import 'pilih_barang_lemari_page.dart';

class KebutuhanCocokPage extends StatefulWidget {
  final List<LemariBarangItem> lemariItems;

  const KebutuhanCocokPage({super.key, this.lemariItems = const []});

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

  List<Kebutuhan> _filterCocok(List<Kebutuhan> all) {
    if (widget.lemariItems.isEmpty) return all;
    return all.where((k) {
      return widget.lemariItems.any(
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
    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        backgroundColor: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        iconTheme: const IconThemeData(color: AppColors.ink),
        title: const Text(
          'Cocok dengan lemarimu',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink),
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
            return const Center(child: CircularProgressIndicator(color: AppColors.maroon));
          }
          if (snapshot.hasError) {
            return ErrorView(error: snapshot.error!, onRetry: _reload);
          }

          final matched = _filterCocok(snapshot.data ?? []);
          if (matched.isEmpty) {
            return DonationEmptyView(
              icon: Icons.checkroom_outlined,
              title: 'Belum ada kebutuhan yang cocok',
              subtitle: 'Saat ini belum ada kebutuhan aktif yang sesuai dengan ukuran dan kategori barang di lemarimu.',
              actionLabel: 'Kembali ke Donasikan',
              onAction: () => Navigator.pop(context),
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              const DonationEyebrow('DONASI · COCOK DENGAN LEMARIMU'),
              const SizedBox(height: 4),
              const DonationSerifTitle(
                normalText: 'Siap kamu ',
                italicAccent: 'donasikan',
              ),
              const SizedBox(height: 10),
              ...matched.map(
                (item) => KebutuhanCard(
                  item: item,
                  actionLabel: 'Pilih dari lemari',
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
              ),
            ],
          );
        },
      ),
    );
  }
}