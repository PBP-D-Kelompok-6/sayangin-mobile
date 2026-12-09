import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../impact/widgets.dart' show ErrorView;
import '../../shared/app_colors.dart';
import '../donation_api.dart';
import '../models.dart';
import '../widgets.dart';

class RiwayatDonasiPage extends StatefulWidget {
  final bool embedded;
  final int refreshVersion;

  const RiwayatDonasiPage({
    super.key,
    this.embedded = false,
    this.refreshVersion = 0,
  });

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

  @override
  void didUpdateWidget(covariant RiwayatDonasiPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshVersion != widget.refreshVersion) {
      setState(_load);
    }
  }

  void _load() {
    _future = DonationApi(context.read<CookieRequest>()).fetchPenawaran();
  }

  void _reload() => setState(_load);

  @override
  Widget build(BuildContext context) {
    final body = FutureBuilder<List<Penawaran>>(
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
              fallback: 'Gagal memuat riwayat donasi. Periksa koneksi internetmu lalu coba lagi.',
            ),
            onRetry: _reload,
          );
        }

        final riwayat = (snapshot.data ?? [])
            .where((p) => p.status == 'selesai' || p.status == 'ditolak')
            .toList();

        return RefreshIndicator(
          color: AppColors.maroon,
          onRefresh: () async {
            _reload();
            try {
              await _future;
            } catch (_) {}
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              if (riwayat.isEmpty)
                const DonationEmptyView(
                  icon: Icons.history_outlined,
                  title: 'Belum ada riwayat donasi',
                  subtitle: 'Donasi yang sudah selesai diterima akan tercatat di sini.',
                )
              else ...[
                const DonationEyebrow('MITRA · DONASI'),
                const SizedBox(height: 4),
                const DonationSerifTitle(
                  normalText: 'Riwayat ',
                  italicAccent: 'donasi',
                ),
                const SizedBox(height: 12),
                ...riwayat.map((item) {
                  final diterima = item.status == 'selesai';
                  return Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: AppColors.border)),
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
                                  color: AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '@${item.donaturUsername} · ${item.kondisiLabel.toLowerCase()}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        DonationBadge(
                          text: item.statusLabel,
                          backgroundColor: diterima
                              ? DonationPalette.successBg
                              : DonationPalette.dangerBg,
                          textColor: diterima
                              ? DonationPalette.successGreen
                              : DonationPalette.dangerRed,
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ],
          ),
        );
      },
    );

    if (widget.embedded) return body;

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        backgroundColor: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        iconTheme: const IconThemeData(color: AppColors.ink),
        title: const Text(
          'Riwayat',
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
      body: body,
    );
  }
}
