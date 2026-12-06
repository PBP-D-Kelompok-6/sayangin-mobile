import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:sayangin_mobile/impact/widgets.dart';

import '../donation_api.dart';
import '../models.dart';
import '../widgets.dart';
import 'kebutuhan_form_page.dart';
import 'kelola_kebutuhan_page.dart';
import 'riwayat_donasi_page.dart';
import 'tawaran_masuk_page.dart';

class LembagaDashboardPage extends StatefulWidget {
  final String? bannerMessage;

  const LembagaDashboardPage({super.key, this.bannerMessage});

  @override
  State<LembagaDashboardPage> createState() => _LembagaDashboardPageState();
}

class _LembagaDashboardPageState extends State<LembagaDashboardPage> {
  String? _bannerMessage;
  late Future<_DashboardBundle> _future;

  @override
  void initState() {
    super.initState();
    _bannerMessage = widget.bannerMessage;
    _load();
  }

  void _load() {
    final api = DonationApi(context.read<CookieRequest>());
    _future = Future.wait([
      api.fetchLembagaDashboard(),
      api.fetchKebutuhanSaya(),
      api.fetchPenawaran(),
    ]).then(
      (results) => _DashboardBundle(
        stats: results[0] as LembagaDashboard,
        kebutuhan: results[1] as List<Kebutuhan>,
        penawaran: results[2] as List<Penawaran>,
      ),
    );
  }

  void _reload([String? message]) {
    setState(() {
      if (message != null) _bannerMessage = message;
      _load();
    });
  }

  Future<void> _openCreateForm() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const KebutuhanFormPage()),
    );
    if (!mounted) return;
    if (result != null) {
      _reload(result);
    } else {
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ImpactColors.paper,
      drawer: const DonationDrawer(),
      appBar: AppBar(
        backgroundColor: ImpactColors.paper,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        iconTheme: const IconThemeData(color: ImpactColors.ink),
        title: const Row(
          children: [
            Text(
              'sayangin ',
              style: TextStyle(
                fontFamily: 'Georgia',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: ImpactColors.ink,
              ),
            ),
            DonationBadge(
              text: 'MITRA',
              backgroundColor: DonationPalette.softRose,
              textColor: ImpactColors.maroon,
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: ImpactColors.border),
        ),
      ),
      body: FutureBuilder<_DashboardBundle>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: ImpactColors.maroon));
          }
          if (snapshot.hasError) {
            return ErrorView(error: snapshot.error!, onRetry: _reload);
          }

          final bundle = snapshot.data!;
          final aktifList = bundle.kebutuhan.where((k) => k.status == 'aktif').toList();
          final tawaranMenunggu =
              bundle.penawaran.where((p) => p.status == 'menunggu' || p.status == 'diterima').toList();

          return RefreshIndicator(
            color: ImpactColors.maroon,
            onRefresh: () async => _reload(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                if (_bannerMessage != null) ...[
                  DonationBanner(
                    message: _bannerMessage!,
                    onDismiss: () => setState(() => _bannerMessage = null),
                  ),
                  const SizedBox(height: 14),
                ],

                const DonationEyebrow('DASHBOARD LEMBAGA'),
                const SizedBox(height: 4),
                const DonationSerifTitle(
                  normalText: 'Halo, ',
                  italicAccent: 'Mitra Sayangin',
                  fontSize: 32,
                ),
                const SizedBox(height: 14),

                Align(
                  alignment: Alignment.centerLeft,
                  child: DonationPillButton(
                    label: '+ Buat kebutuhan',
                    onPressed: _openCreateForm,
                  ),
                ),
                const SizedBox(height: 18),

                // Grid 3 Kartu Statistik
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        value: '${bundle.stats.jumlahMenunggu}',
                        label: 'Tawaran\nmenunggu',
                        style: _StatStyle.dark,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatCard(
                        value: '${bundle.stats.kebutuhanAktif}',
                        label: 'Kebutuhan\naktif',
                        style: _StatStyle.maroon,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatCard(
                        value: '${bundle.stats.diterimaBulanIni}',
                        label: 'Diterima\nbln ini',
                        style: _StatStyle.neutral,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Panel Tawaran Masuk
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: DonationPalette.cardPanel,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Tawaran masuk',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: ImpactColors.ink,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(builder: (_) => const RiwayatDonasiPage()),
                              );
                            },
                            child: const Text(
                              'Lihat riwayat',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: ImpactColors.maroon,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (tawaranMenunggu.isEmpty)
                        const Text(
                          'Belum ada tawaran masuk yang perlu diproses.',
                          style: TextStyle(fontSize: 13, color: ImpactColors.inkMuted),
                        )
                      else ...[
                        ...tawaranMenunggu.take(2).map(
                              (p) => Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${p.jumlah} ${p.namaBarang} · @${p.donaturUsername}',
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          color: ImpactColors.ink,
                                        ),
                                      ),
                                    ),
                                    DonationBadge(text: p.statusLabel),
                                  ],
                                ),
                              ),
                            ),
                        const SizedBox(height: 12),
                        DonationOutlinePillButton(
                          label: 'Buka kotak tawaran',
                          expand: true,
                          height: 38,
                          onPressed: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(builder: (_) => const TawaranMasukPage()),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Panel Kebutuhan Aktif
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: ImpactColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Kebutuhan aktif',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: ImpactColors.ink,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(builder: (_) => const KelolaKebutuhanPage()),
                              );
                            },
                            child: const Text(
                              'Kelola',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: ImpactColors.maroon,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (aktifList.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Text(
                            'Belum ada kebutuhan aktif. Klik "+ Buat kebutuhan" untuk menayangkan.',
                            style: TextStyle(fontSize: 13, color: ImpactColors.inkMuted),
                          ),
                        )
                      else
                        ...aktifList.take(3).map(
                              (k) => Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            k.namaBarang,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: ImpactColors.ink,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '${k.terpenuhi} / ${k.jumlah}',
                                          style: const TextStyle(
                                            fontFamily: 'monospace',
                                            fontSize: 12,
                                            color: ImpactColors.inkSoft,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    DonationProgressBar(percent: k.persen),
                                  ],
                                ),
                              ),
                            ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: const LembagaBottomNav(currentIndex: 0),
    );
  }
}

class _DashboardBundle {
  final LembagaDashboard stats;
  final List<Kebutuhan> kebutuhan;
  final List<Penawaran> penawaran;

  _DashboardBundle({
    required this.stats,
    required this.kebutuhan,
    required this.penawaran,
  });
}

enum _StatStyle { dark, maroon, neutral }

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  final _StatStyle style;

  const _StatCard({required this.value, required this.label, required this.style});

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color numColor;
    final Color labelColor;

    switch (style) {
      case _StatStyle.dark:
        bg = ImpactColors.night;
        numColor = const Color(0xFFF4EEEB);
        labelColor = const Color(0xFFCFC3BE);
      case _StatStyle.maroon:
        bg = ImpactColors.maroon;
        numColor = Colors.white;
        labelColor = const Color(0xFFF7ECEE);
      case _StatStyle.neutral:
        bg = DonationPalette.warmNeutral;
        numColor = ImpactColors.ink;
        labelColor = ImpactColors.inkSoft;
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Georgia',
              fontSize: 32,
              height: 1,
              color: numColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(fontSize: 12, height: 1.3, color: labelColor),
          ),
        ],
      ),
    );
  }
}

/// Bottom Navigation Bar bersama untuk seluruh 4 halaman utama Mitra/Lembaga.
class LembagaBottomNav extends StatelessWidget {
  final int currentIndex;
  final int pendingOffersCount;

  const LembagaBottomNav({
    super.key,
    required this.currentIndex,
    this.pendingOffersCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: currentIndex,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: DonationPalette.softRose,
      onDestinationSelected: (idx) {
        if (idx == currentIndex) return;
        final Widget target;
        switch (idx) {
          case 0:
            target = const LembagaDashboardPage();
          case 1:
            target = const KelolaKebutuhanPage();
          case 2:
            target = const TawaranMasukPage();
          default:
            target = const RiwayatDonasiPage();
        }
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => target),
        );
      },
      destinations: [
        const NavigationDestination(
          icon: Icon(Icons.dashboard_outlined),
          selectedIcon: Icon(Icons.dashboard, color: ImpactColors.maroon),
          label: 'Dashboard',
        ),
        const NavigationDestination(
          icon: Icon(Icons.inventory_2_outlined),
          selectedIcon: Icon(Icons.inventory_2, color: ImpactColors.maroon),
          label: 'Kebutuhan',
        ),
        NavigationDestination(
          icon: Badge(
            isLabelVisible: pendingOffersCount > 0,
            label: Text('$pendingOffersCount'),
            backgroundColor: ImpactColors.maroon,
            child: const Icon(Icons.inbox_outlined),
          ),
          selectedIcon: Badge(
            isLabelVisible: pendingOffersCount > 0,
            label: Text('$pendingOffersCount'),
            backgroundColor: ImpactColors.maroon,
            child: const Icon(Icons.inbox, color: ImpactColors.maroon),
          ),
          label: 'Tawaran',
        ),
        const NavigationDestination(
          icon: Icon(Icons.history_outlined),
          selectedIcon: Icon(Icons.history, color: ImpactColors.maroon),
          label: 'Riwayat',
        ),
      ],
    );
  }
}