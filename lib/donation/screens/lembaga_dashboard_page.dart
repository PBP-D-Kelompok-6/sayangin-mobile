import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_provider.dart';
import '../../impact/widgets.dart' show ErrorView;
import '../../shared/app_colors.dart';
import '../donation_api.dart';
import '../models.dart';
import '../widgets.dart';
import 'kebutuhan_form_page.dart';
import 'kelola_kebutuhan_page.dart';
import 'riwayat_donasi_page.dart';
import 'tawaran_masuk_page.dart';

class LembagaDashboardPage extends StatefulWidget {
  final String? bannerMessage;
  final bool embeddedInMainNav;
  final int initialTab;

  const LembagaDashboardPage({
    super.key,
    this.bannerMessage,
    this.embeddedInMainNav = false,
    this.initialTab = 0,
  });

  @override
  State<LembagaDashboardPage> createState() => _LembagaDashboardPageState();
}

class _LembagaDashboardPageState extends State<LembagaDashboardPage> {
  late int _tabIndex = widget.initialTab;
  int _kebutuhanRefreshVersion = 0;
  int _tawaranRefreshVersion = 0;
  int _riwayatRefreshVersion = 0;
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
    _future =
        Future.wait([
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
      _kebutuhanRefreshVersion++;
      _tawaranRefreshVersion++;
      _riwayatRefreshVersion++;
    });
  }

  void _onKebutuhanChanged() {
    setState(() {
      _load();
      _tawaranRefreshVersion++;
      _riwayatRefreshVersion++;
    });
  }

  void _onTawaranChanged() {
    setState(() {
      _load();
      _kebutuhanRefreshVersion++;
      _riwayatRefreshVersion++;
    });
  }

  void _switchTab(int index) {
    setState(() {
      _tabIndex = index;
      _load();
      if (index == 1) _kebutuhanRefreshVersion++;
      if (index == 2) _tawaranRefreshVersion++;
      if (index == 3) _riwayatRefreshVersion++;
    });
  }

  Future<void> _openCreateForm() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const KebutuhanFormPage()),
    );
    if (!mounted) return;
    _reload(result);
  }

  @override
  Widget build(BuildContext context) {
    final lembagaName =
        context.watch<AuthProvider>().user?.displayName ?? 'Mitra Sayangin';

    final appBarTitle = switch (_tabIndex) {
      1 => const Text(
        'Kebutuhan',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
      2 => const Text(
        'Tawaran masuk',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
      3 => const Text(
        'Riwayat',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
      _ => const Row(
        children: [
          Text(
            'sayangin ',
            style: TextStyle(
              fontFamily: 'Georgia',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          DonationBadge(
            text: 'MITRA',
            backgroundColor: DonationPalette.softRose,
            textColor: AppColors.maroon,
          ),
        ],
      ),
    };

    return Scaffold(
      backgroundColor: AppColors.paper,
      drawer: widget.embeddedInMainNav || Navigator.canPop(context)
          ? null
          : const DonationDrawer(),
      appBar: AppBar(
        backgroundColor: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        iconTheme: const IconThemeData(color: AppColors.ink),
        title: appBarTitle,
        actions: [
          if (_tabIndex == 1)
            TextButton(
              onPressed: _openCreateForm,
              child: const Text(
                '+ Baru',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.maroon,
                ),
              ),
            ),
          const DonationHeaderAvatar(),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(widget.embeddedInMainNav ? 49 : 1),
          child: Column(
            children: [
              Container(height: 1, color: AppColors.border),
              if (widget.embeddedInMainNav) _buildTopTabSwitcher(),
            ],
          ),
        ),
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          _buildDashboardBody(lembagaName),
          KelolaKebutuhanPage(
            embedded: true,
            refreshVersion: _kebutuhanRefreshVersion,
            onDataChanged: _onKebutuhanChanged,
          ),
          TawaranMasukPage(
            embedded: true,
            refreshVersion: _tawaranRefreshVersion,
            onDataChanged: _onTawaranChanged,
          ),
          RiwayatDonasiPage(
            embedded: true,
            refreshVersion: _riwayatRefreshVersion,
          ),
        ],
      ),
      bottomNavigationBar: widget.embeddedInMainNav
          ? null
          : FutureBuilder<_DashboardBundle>(
              future: _future,
              builder: (context, snapshot) {
                final pendingCount = snapshot.data?.stats.jumlahMenunggu ?? 0;
                return NavigationBar(
                  selectedIndex: _tabIndex,
                  backgroundColor: Colors.white,
                  surfaceTintColor: Colors.transparent,
                  indicatorColor: DonationPalette.softRose,
                  onDestinationSelected: _switchTab,
                  destinations: [
                    const NavigationDestination(
                      icon: Icon(Icons.dashboard_outlined),
                      selectedIcon: Icon(
                        Icons.dashboard,
                        color: AppColors.maroon,
                      ),
                      label: 'Dashboard',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.inventory_2_outlined),
                      selectedIcon: Icon(
                        Icons.inventory_2,
                        color: AppColors.maroon,
                      ),
                      label: 'Kebutuhan',
                    ),
                    NavigationDestination(
                      icon: Badge(
                        isLabelVisible: pendingCount > 0,
                        label: Text('$pendingCount'),
                        backgroundColor: AppColors.maroon,
                        child: const Icon(Icons.inbox_outlined),
                      ),
                      selectedIcon: Badge(
                        isLabelVisible: pendingCount > 0,
                        label: Text('$pendingCount'),
                        backgroundColor: AppColors.maroon,
                        child: const Icon(Icons.inbox, color: AppColors.maroon),
                      ),
                      label: 'Tawaran',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.history_outlined),
                      selectedIcon: Icon(
                        Icons.history,
                        color: AppColors.maroon,
                      ),
                      label: 'Riwayat',
                    ),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildTopTabSwitcher() {
    const tabs = ['Dashboard', 'Kebutuhan', 'Tawaran', 'Riwayat'];
    return Container(
      height: 48,
      width: double.infinity,
      color: AppColors.paper,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final active = _tabIndex == i;
          return Expanded(
            child: InkWell(
              onTap: () => _switchTab(i),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: active ? AppColors.maroon : AppColors.border,
                      width: active ? 2 : 1,
                    ),
                  ),
                ),
                child: Text(
                  tabs[i],
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active ? AppColors.maroon : AppColors.inkMuted,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildDashboardBody(String lembagaName) {
    return FutureBuilder<_DashboardBundle>(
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
              fallback: 'Gagal memuat dashboard lembaga. Periksa koneksi internetmu lalu coba lagi.',
            ),
            onRetry: _reload,
          );
        }

        final bundle = snapshot.data!;
        final aktifList = bundle.kebutuhan
            .where((k) => k.status == 'aktif')
            .toList();
        final tawaranMenunggu = bundle.penawaran
            .where((p) => p.status == 'menunggu' || p.status == 'diterima')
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
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              if (_bannerMessage != null) ...[
                DonationBanner(
                  message: _bannerMessage!,
                  onDismiss: () => setState(() => _bannerMessage = null),
                ),
                const SizedBox(height: 14),
              ],

              DonationSerifTitle(
                normalText: 'Halo, ',
                italicAccent: lembagaName,
                fontSize: 34,
              ),
              const SizedBox(height: 16),

              Align(
                alignment: Alignment.centerLeft,
                child: DonationPillButton(
                  label: '+ Buat kebutuhan',
                  height: 40,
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

              // Panel Tawaran Masuk (#F2F0ED)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 20,
                ),
                decoration: BoxDecoration(
                  color: DonationPalette.offersPanel,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: DonationSerifTitle(
                            normalText: 'Tawaran ',
                            italicAccent: 'masuk',
                            fontSize: 22,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _switchTab(3),
                          child: const Text(
                            'Lihat riwayat',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.maroon,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (tawaranMenunggu.isEmpty)
                      const Text(
                        'Belum ada tawaran masuk.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: AppColors.inkMuted,
                        ),
                      )
                    else ...[
                      ...tawaranMenunggu
                          .take(2)
                          .map(
                            (p) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${p.jumlah} ${p.namaBarang} · @${p.donaturUsername}',
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                  ),
                                  DonationBadge(text: p.statusLabel),
                                ],
                              ),
                            ),
                          ),
                      const SizedBox(height: 6),
                      DonationOutlinePillButton(
                        label: 'Buka kotak tawaran',
                        expand: true,
                        height: 38,
                        onPressed: () => _switchTab(2),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Panel Kebutuhan Aktif
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 20,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: DonationSerifTitle(
                            normalText: 'Kebutuhan ',
                            italicAccent: 'aktif',
                            fontSize: 22,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _switchTab(1),
                          child: const Text(
                            'Kelola',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.maroon,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (aktifList.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: Text(
                          'Belum ada kebutuhan aktif. Klik "+ Buat kebutuhan" untuk menayangkan.',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      )
                    else
                      ...aktifList
                          .take(3)
                          .map(
                            (k) => Padding(
                              padding: const EdgeInsets.only(top: 14),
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
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.ink,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${k.terpenuhi} / ${k.jumlah}',
                                        style: const TextStyle(
                                          fontFamily: 'monospace',
                                          fontSize: 12,
                                          color: AppColors.inkSoft,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  DonationProgressBar(percent: k.persen),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${k.tenggat != null ? 'Tenggat ${formatShortDate(k.tenggat!)} · ' : ''}${k.statusLabel}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.inkSoft,
                                    ),
                                  ),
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

  const _StatCard({
    required this.value,
    required this.label,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    final Decoration decoration;
    final Color numColor;
    final Color labelColor;

    switch (style) {
      case _StatStyle.dark:
        decoration = BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: AppColors.night,
          gradient: const RadialGradient(
            center: Alignment.topRight,
            radius: 1.2,
            colors: [Color(0xA67A1E2A), AppColors.night],
          ),
        );
        numColor = const Color(0xFFF4EEEB);
        labelColor = const Color(0xFFCFC3BE);
      case _StatStyle.maroon:
        decoration = BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: AppColors.maroon,
        );
        numColor = Colors.white;
        labelColor = const Color(0xFFF7ECEE);
      case _StatStyle.neutral:
        decoration = BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: DonationPalette.warmNeutral,
        );
        numColor = AppColors.ink;
        labelColor = AppColors.inkSoft;
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 16),
      decoration: decoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Georgia',
              fontSize: 34,
              height: 1,
              color: numColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(fontSize: 12, height: 1.35, color: labelColor),
          ),
        ],
      ),
    );
  }
}
