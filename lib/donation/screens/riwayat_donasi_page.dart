import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:sayangin_mobile/impact/widgets.dart';

import '../donation_api.dart';
import '../models.dart';
import '../widgets.dart';
import 'lembaga_dashboard_page.dart';

class RiwayatDonasiPage extends StatefulWidget {
  const RiwayatDonasiPage({super.key});

  @override
  State<RiwayatDonasiPage> createState() => _RiwayatDonasiPageState();
}

class _RiwayatDonasiPageState extends State<RiwayatDonasiPage> {
  late Future<List<Penawaran>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = DonationApi(context.read<CookieRequest>()).fetchPenawaran();
  }

  void _reload() => setState(_load);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ImpactColors.paper,
      appBar: AppBar(
        backgroundColor: ImpactColors.paper,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        iconTheme: const IconThemeData(color: ImpactColors.ink),
        title: const Text(
          'Riwayat',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: ImpactColors.ink),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: ImpactColors.border),
        ),
      ),
      body: FutureBuilder<List<Penawaran>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: ImpactColors.maroon));
          }
          if (snapshot.hasError) {
            return ErrorView(error: snapshot.error!, onRetry: _reload);
          }

          final riwayat = (snapshot.data ?? [])
              .where((p) => p.status == 'selesai' || p.status == 'ditolak')
              .toList();

          if (riwayat.isEmpty) {
            return const DonationEmptyView(
              icon: Icons.history_outlined,
              title: 'Belum ada riwayat donasi',
              subtitle: 'Donasi yang sudah selesai diterima akan tercatat di sini.',
            );
          }

          return RefreshIndicator(
            color: ImpactColors.maroon,
            onRefresh: () async => _reload(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                const DonationEyebrow('MITRA · DONASI'),
                const SizedBox(height: 4),
                const DonationSerifTitle(normalText: 'Riwayat ', italicAccent: 'donasi'),
                const SizedBox(height: 12),
                ...riwayat.map((item) {
                  final diterima = item.status == 'selesai';
                  return Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: ImpactColors.border)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${item.jumlah} ${item.namaBarang}',
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: ImpactColors.ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '@${item.donaturUsername} · ${item.kondisiLabel.toLowerCase()}',
                                style: const TextStyle(fontSize: 12.5, color: ImpactColors.inkMuted),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        DonationBadge(
                          text: item.statusLabel,
                          backgroundColor:
                              diterima ? DonationPalette.successBg : DonationPalette.dangerBg,
                          textColor:
                              diterima ? DonationPalette.successGreen : DonationPalette.dangerRed,
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: const LembagaBottomNav(currentIndex: 3),
    );
  }
}