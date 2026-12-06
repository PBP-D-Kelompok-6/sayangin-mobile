import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:sayangin_mobile/impact/widgets.dart';

import '../donation_api.dart';
import '../models.dart';
import '../widgets.dart';
import 'lembaga_dashboard_page.dart';

class TawaranMasukPage extends StatefulWidget {
  const TawaranMasukPage({super.key});

  @override
  State<TawaranMasukPage> createState() => _TawaranMasukPageState();
}

class _TawaranMasukPageState extends State<TawaranMasukPage> {
  String? _bannerMessage;
  bool _bannerError = false;
  late Future<List<Penawaran>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = DonationApi(context.read<CookieRequest>()).fetchPenawaran();
  }

  void _reload([String? msg]) {
    setState(() {
      if (msg != null) {
        _bannerMessage = msg;
        _bannerError = false;
      }
      _load();
    });
  }

  Future<void> _terima(Penawaran item) async {
    try {
      await DonationApi(context.read<CookieRequest>()).terimaPenawaran(item.id);
      if (!mounted) return;
      _reload('Tawaran diterima. Menunggu pengiriman barang dari @${item.donaturUsername}.');
    } on DonationApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _bannerMessage = e.message;
        _bannerError = true;
      });
    }
  }

  Future<void> _tolak(Penawaran item) async {
    final ok = await showDonationConfirmDialog(
      context: context,
      title: 'Tolak tawaran ini?',
      message: 'Tawaran "${item.jumlah} ${item.namaBarang}" dari @${item.donaturUsername} akan ditolak.',
      cancelLabel: 'Batal',
      confirmLabel: 'OK',
      isDestructive: true,
    );
    if (!ok || !mounted) return;

    try {
      await DonationApi(context.read<CookieRequest>()).tolakPenawaran(item.id);
      if (!mounted) return;
      _reload('Tawaran dari @${item.donaturUsername} telah ditolak.');
    } on DonationApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _bannerMessage = e.message;
        _bannerError = true;
      });
    }
  }

  Future<void> _tandaiDiterima(Penawaran item) async {
    final ok = await showDonationConfirmDialog(
      context: context,
      title: 'Barang sudah diterima secara fisik?',
      message: 'Status donasi akan dipindahkan ke riwayat selesai dan progres kebutuhan akan bertambah.',
      cancelLabel: 'Batal',
      confirmLabel: 'OK',
    );
    if (!ok || !mounted) return;

    try {
      await DonationApi(context.read<CookieRequest>()).selesaikanPenawaran(item.id);
      if (!mounted) return;
      _reload('Barang "${item.namaBarang}" ditandai sudah diterima!');
    } on DonationApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _bannerMessage = e.message;
        _bannerError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Penawaran>>(
      future: _future,
      builder: (context, snapshot) {
        final all = snapshot.data ?? [];
        final aktif = all.where((p) => p.status == 'menunggu' || p.status == 'diterima').toList();
        final pendingCount = all.where((p) => p.status == 'menunggu').length;

        return Scaffold(
          backgroundColor: ImpactColors.paper,
          appBar: AppBar(
            backgroundColor: ImpactColors.paper,
            surfaceTintColor: Colors.transparent,
            centerTitle: false,
            iconTheme: const IconThemeData(color: ImpactColors.ink),
            title: const Text(
              'Tawaran masuk',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: ImpactColors.ink),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1, color: ImpactColors.border),
            ),
          ),
          body: Builder(
            builder: (context) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: ImpactColors.maroon));
              }
              if (snapshot.hasError) {
                return ErrorView(error: snapshot.error!, onRetry: _reload);
              }
              if (aktif.isEmpty) {
                return const DonationEmptyView(
                  icon: Icons.inbox_outlined,
                  title: 'Belum ada tawaran masuk',
                  subtitle: 'Tawaran barang dari donatur akan muncul di sini untuk kamu tinjau.',
                );
              }

              return RefreshIndicator(
                color: ImpactColors.maroon,
                onRefresh: () async => _reload(),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                  children: [
                    if (_bannerMessage != null) ...[
                      DonationBanner(
                        message: _bannerMessage!,
                        isError: _bannerError,
                        onDismiss: () => setState(() => _bannerMessage = null),
                      ),
                      const SizedBox(height: 14),
                    ],
                    const DonationEyebrow('MITRA · DONASI'),
                    const SizedBox(height: 4),
                    const DonationSerifTitle(normalText: 'Tawaran ', italicAccent: 'masuk'),
                    const SizedBox(height: 12),
                    ...aktif.map((item) => _buildOfferCard(item)),
                  ],
                ),
              );
            },
          ),
          bottomNavigationBar: LembagaBottomNav(
            currentIndex: 2,
            pendingOffersCount: pendingCount,
          ),
        );
      },
    );
  }

  Widget _buildOfferCard(Penawaran item) {
    final isWaitingItem = item.status == 'diterima';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: ImpactColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${item.jumlah} ${item.namaBarang}${item.ukuran.isNotEmpty ? ', ukuran ${item.ukuran}' : ''}',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: ImpactColors.ink,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'dari @${item.donaturUsername} · ${item.kondisiLabel.toLowerCase()} · ${item.metodeLabel}',
            style: const TextStyle(fontSize: 12.5, color: ImpactColors.inkMuted),
          ),
          if (item.pesan.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '"${item.pesan}"',
              style: const TextStyle(
                fontSize: 13,
                fontStyle: FontStyle.italic,
                color: ImpactColors.inkSoft,
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (!isWaitingItem)
            Row(
              children: [
                DonationOutlinePillButton(
                  label: 'Tolak',
                  height: 36,
                  textColor: DonationPalette.dangerRed,
                  onPressed: () => _tolak(item),
                ),
                const SizedBox(width: 10),
                DonationPillButton(
                  label: 'Terima',
                  height: 36,
                  onPressed: () => _terima(item),
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Menunggu barang${item.tanggalRencana != null ? ' · ${formatShortDate(item.tanggalRencana!)}' : ''}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: ImpactColors.maroon,
                    ),
                  ),
                ),
                DonationPillButton(
                  label: 'Tandai diterima',
                  height: 36,
                  onPressed: () => _tandaiDiterima(item),
                ),
              ],
            ),
        ],
      ),
    );
  }
}