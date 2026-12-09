// Halaman utama (Beranda) & kerangka navigasi aplikasi Sayangin.
// Mengikuti palet warna global (AppColors) serta struktur halaman web (templates/index.html).
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_provider.dart';
import '../../auth/models.dart';
import '../../auth/screens/login_page.dart';
import '../../auth/screens/register_page.dart';
import '../../donation/screens/donation_page.dart';
import '../../donation/screens/lembaga_dashboard_page.dart';
import '../../impact/screens/impact_dashboard_page.dart';
import '../../impact/screens/leaderboard_page.dart';
import '../../impact/widgets.dart' show SectionTitle;
import '../../lemari/screens/lemari_page.dart';
import '../../marketplace/screens/catalog_page.dart';
import '../../marketplace/widgets.dart' show marketRoute, marketTheme;
import '../../profile/screens/profile_page.dart';
import '../../shared/app_colors.dart';
import 'lembaga_home_page.dart';

class MainNavigationPage extends StatefulWidget {
  final int initialIndex;

  const MainNavigationPage({super.key, this.initialIndex = 0});

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  late int _currentIndex = widget.initialIndex;
  bool? _lastIsLembaga;

  void _selectTab(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isLembaga = auth.isLembaga;

    // Saat peran berubah (mis. masuk/keluar akun Lembaga), kembalikan ke tab Beranda.
    if (_lastIsLembaga != null && _lastIsLembaga != isLembaga) {
      _currentIndex = 0;
    }
    _lastIsLembaga = isLembaga;

    final pages = isLembaga
        ? <Widget>[
            LembagaHomePage(
              onNavigateToProfile: () => _selectTab(2),
              onNavigateToDonation: () => _selectTab(1),
            ),
            LembagaDashboardPage(
              key: ValueKey('lembaga-donation-${auth.authVersion}'),
              embeddedInMainNav: true,
            ),
            ProfilePage(key: ValueKey('lembaga-profile-${auth.authVersion}')),
          ]
        // Urutan sama dengan tab bar web versi HP: Beranda, Lemari, Marketplace, Donasi, Dampak
        : <Widget>[
            HomePage(
              onNavigateToImpact: () => _selectTab(4),
              onNavigateToLemari: () => _selectTab(1),
              onNavigateToDonation: () => _selectTab(3),
              onNavigateToMarketplace: () => _selectTab(2),
            ),
            LemariPage(
              key: ValueKey('lemari-${auth.authVersion}'),
              onLoginRequested: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginPage()),
                );
              },
            ),
            // Katalog Marketplace sebagai tab; tema dipasang di sini karena tidak lewat marketRoute.
            Builder(
              builder: (context) =>
                  Theme(data: marketTheme(context), child: const CatalogPage()),
            ),
            DonationPage(
              key: ValueKey('donation-${auth.authVersion}'),
              embeddedInMainNav: true,
            ),
            ImpactDashboardPage(
              key: ValueKey('impact-${auth.authVersion}'),
              onLoginRequested: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginPage()),
                );
              },
            ),
          ];

    final destinations = isLembaga
        ? const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home, color: AppColors.maroon),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.volunteer_activism_outlined),
              selectedIcon: Icon(
                Icons.volunteer_activism,
                color: AppColors.maroon,
              ),
              label: 'Donasi',
            ),
            NavigationDestination(
              icon: Icon(Icons.business_outlined),
              selectedIcon: Icon(Icons.business, color: AppColors.maroon),
              label: 'Profil',
            ),
          ]
        : const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.checkroom_outlined),
              label: 'Lemari',
            ),
            NavigationDestination(
              icon: Icon(Icons.shopping_bag_outlined),
              label: 'Marketplace',
            ),
            NavigationDestination(
              icon: Icon(Icons.favorite_border),
              label: 'Donasi',
            ),
            NavigationDestination(
              icon: Icon(Icons.auto_awesome_outlined),
              label: 'Dampak',
            ),
          ];

    final safeIndex = _currentIndex.clamp(0, pages.length - 1);

    return Scaffold(
      body: IndexedStack(index: safeIndex, children: pages),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        // Gaya tab bar web versi HP (marketplace.css .tabbar): tinggi 64, label 11px,
        // aktif = maroon tebal tanpa latar pil.
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            height: 64,
            backgroundColor: AppColors.paper,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            indicatorColor: Colors.transparent,
            overlayColor: const WidgetStatePropertyAll(Colors.transparent),
            labelTextStyle: WidgetStateProperty.resolveWith(
              (s) => GoogleFonts.interTight(
                fontSize: 11,
                fontWeight: s.contains(WidgetState.selected)
                    ? FontWeight.w600
                    : FontWeight.w400,
                color: s.contains(WidgetState.selected)
                    ? AppColors.maroon
                    : AppColors.inkSoft,
              ),
            ),
            iconTheme: WidgetStateProperty.resolveWith(
              (s) => IconThemeData(
                size: 22,
                color: s.contains(WidgetState.selected)
                    ? AppColors.maroon
                    : AppColors.inkSoft,
              ),
            ),
          ),
          child: NavigationBar(
            selectedIndex: safeIndex,
            onDestinationSelected: _selectTab,
            destinations: destinations,
          ),
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  final VoidCallback? onNavigateToImpact;
  final VoidCallback? onNavigateToLemari;
  final VoidCallback? onNavigateToDonation;
  final VoidCallback? onNavigateToMarketplace;

  const HomePage({
    super.key,
    this.onNavigateToImpact,
    this.onNavigateToLemari,
    this.onNavigateToDonation,
    this.onNavigateToMarketplace,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedPhase = 0;

  static const List<
    ({String tab, String title, String description, IconData icon})
  >
  _phases = [
    (
      tab: '1 · Catat',
      title: 'Catat di Lemari Digital',
      description: 'Foto barangmu dan masukkan ke Lemari Digital. Satu menit per barang.',
      icon: Icons.checkroom_outlined,
    ),
    (
      tab: '2 · Pilih',
      title: 'Diingatkan sebelum terlupakan',
      description: 'Saat barang lama tak dipakai, kami tanya: jual, donasi, atau simpan dengan alasan?',
      icon: Icons.notifications_active_outlined,
    ),
    (
      tab: '3 · Salurkan',
      title: 'Jual atau donasikan tepat sasaran',
      description: 'Tayangkan langsung ke Marketplace atau cocokkan dengan kebutuhan spesifik lembaga mitra.',
      icon: Icons.volunteer_activism_outlined,
    ),
  ];

  void _openImpact() {
    if (widget.onNavigateToImpact != null) {
      widget.onNavigateToImpact!();
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ImpactDashboardPage(onLoginRequested: _openLogin),
        ),
      );
    }
  }

  void _openLemari() {
    if (widget.onNavigateToLemari != null) {
      widget.onNavigateToLemari!();
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LemariPage(onLoginRequested: _openLogin),
        ),
      );
    }
  }

  void _openLeaderboard() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LeaderboardPage(onLoginRequested: _openLogin),
      ),
    );
  }

  void _openDonation() {
    if (widget.onNavigateToDonation != null) {
      widget.onNavigateToDonation!();
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const DonationPage()),
      );
    }
  }

  void _openMarketplace() {
    if (widget.onNavigateToMarketplace != null) {
      widget.onNavigateToMarketplace!();
    } else {
      Navigator.push(context, marketRoute(const CatalogPage()));
    }
  }

  void _openLogin() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  void _openRegister({String initialRole = 'PERSONAL'}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RegisterPage(initialRole: initialRole)),
    );
  }

  void _openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfilePage()),
    );
  }

  Future<void> _logout() async {
    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Kamu sudah keluar dari akun.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final phase = _phases[_selectedPhase];
    final auth = context.watch<AuthProvider>();
    final user = auth.user;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: AppColors.maroon,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.favorite, size: 16, color: Colors.white),
            ),
            const SizedBox(width: 10),
            Text(
              'sayangin',
              style: text.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Papan Peringkat',
            onPressed: _openLeaderboard,
            icon: const Icon(Icons.leaderboard_outlined),
          ),
          if (auth.isLoggedIn && user != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                tooltip: 'Lihat Profil',
                onPressed: _openProfile,
                padding: EdgeInsets.zero,
                icon: CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.maroon,
                  foregroundColor: Colors.white,
                  child: Text(
                    user.initials,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton(
                onPressed: _openLogin,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.maroon,
                  textStyle: const TextStyle(fontWeight: FontWeight.w700),
                ),
                child: const Text('Masuk'),
              ),
            ),
        ],
      ),
      drawer: _AppDrawer(
        user: auth.isLoggedIn ? user : null,
        onOpenProfile: _openProfile,
        onOpenImpact: _openImpact,
        onOpenLemari: _openLemari,
        onOpenDonation: _openDonation,
        onOpenMarketplace: _openMarketplace,
        onOpenLeaderboard: _openLeaderboard,
        onOpenLogin: _openLogin,
        onOpenRegister: _openRegister,
        onLogout: _logout,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _HeroBanner(
            user: auth.isLoggedIn ? user : null,
            onOpenImpact: _openImpact,
            onOpenLeaderboard: _openLeaderboard,
            onOpenLogin: _openLogin,
            onOpenRegister: _openRegister,
          ),
          const SizedBox(height: 20),
          const _StatementCard(),
          SectionTitle('Cara kerja (3 langkah)'),
          SegmentedButton<int>(
            segments: [
              for (var i = 0; i < _phases.length; i++)
                ButtonSegment<int>(value: i, label: Text(_phases[i].tab)),
            ],
            selected: {_selectedPhase},
            showSelectedIcon: false,
            onSelectionChanged: (selected) =>
                setState(() => _selectedPhase = selected.first),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.grey100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(phase.icon, color: AppColors.maroon, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        phase.title,
                        style: text.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        phase.description,
                        style: text.bodyMedium?.copyWith(
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SectionTitle('Jelajahi modul'),
          _ModuleGrid(
            onOpenImpact: _openImpact,
            onOpenLemari: _openLemari,
            onOpenDonation: _openDonation,
            onOpenMarketplace: _openMarketplace,
            onOpenLeaderboard: _openLeaderboard,
          ),
          SectionTitle('Dampak bersama'),
          _CommunityImpactCard(
            onOpenImpact: _openImpact,
            onOpenLeaderboard: _openLeaderboard,
          ),
          SectionTitle('Pertanyaan umum'),
          const _FaqSection(),
        ],
      ),
    );
  }
}

class _HeroBanner extends StatelessWidget {
  final AuthUser? user;
  final VoidCallback onOpenImpact;
  final VoidCallback onOpenLeaderboard;
  final VoidCallback onOpenLogin;
  final VoidCallback onOpenRegister;

  const _HeroBanner({
    required this.user,
    required this.onOpenImpact,
    required this.onOpenLeaderboard,
    required this.onOpenLogin,
    required this.onOpenRegister,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const RadialGradient(
          center: Alignment(0.75, -0.75),
          radius: 1.25,
          colors: [Color(0x997A1E2A), AppColors.night],
        ),
        color: AppColors.night,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (user != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0x26F4EEEB),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Halo, ${user!.displayName} · ${user!.roleLabel}',
                style: text.labelSmall?.copyWith(
                  color: const Color(0xFFF4EEEB),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            'EKONOMI SIRKULAR PRELOVED',
            style: text.labelSmall?.copyWith(
              color: const Color(0xFFCFC3BE),
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Barang lama,\ndisayang lagi.',
            style: text.headlineMedium?.copyWith(
              color: const Color(0xFFF4EEEB),
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Jual, donasikan tepat sasaran, atau simpan dengan sadar. Pantau jejak kebaikan dari setiap barang di lemarimu.',
            style: text.bodyMedium?.copyWith(
              color: const Color(0xFFCFC3BE),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              if (user == null) ...[
                FilledButton.icon(
                  onPressed: onOpenLogin,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFF4EEEB),
                    foregroundColor: AppColors.ink,
                  ),
                  icon: const Icon(Icons.login, size: 18),
                  label: const Text('Masuk'),
                ),
                OutlinedButton.icon(
                  onPressed: onOpenRegister,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFF4EEEB),
                    side: const BorderSide(color: Color(0x55CFC3BE)),
                  ),
                  icon: const Icon(Icons.person_add_outlined, size: 18),
                  label: const Text('Daftar'),
                ),
              ] else ...[
                FilledButton.icon(
                  onPressed: onOpenImpact,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFF4EEEB),
                    foregroundColor: AppColors.ink,
                  ),
                  icon: const Icon(Icons.auto_awesome, size: 18),
                  label: const Text('Lihat Dampak'),
                ),
                OutlinedButton.icon(
                  onPressed: onOpenLeaderboard,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFF4EEEB),
                    side: const BorderSide(color: Color(0x55CFC3BE)),
                  ),
                  icon: const Icon(Icons.emoji_events_outlined, size: 18),
                  label: const Text('Papan Peringkat'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _StatementCard extends StatelessWidget {
  const _StatementCard();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.grey100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '( 01 ) TENTANG KAMI',
            style: text.labelSmall?.copyWith(
              color: AppColors.maroon,
              letterSpacing: 1.1,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Setiap barang di lemarimu punya jalan pulang',
            style: text.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Dipakai orang lain lewat Marketplace, diteruskan ke lembaga yang membutuhkan, atau disimpan kembali dengan alasan.',
            style: text.bodyMedium?.copyWith(color: AppColors.inkSoft),
          ),
        ],
      ),
    );
  }
}

class _ModuleGrid extends StatelessWidget {
  final VoidCallback onOpenImpact;
  final VoidCallback onOpenLemari;
  final VoidCallback onOpenDonation;
  final VoidCallback onOpenMarketplace;
  final VoidCallback onOpenLeaderboard;

  const _ModuleGrid({
    required this.onOpenImpact,
    required this.onOpenLemari,
    required this.onOpenDonation,
    required this.onOpenMarketplace,
    required this.onOpenLeaderboard,
  });

  @override
  Widget build(BuildContext context) {
    final modules = [
      (
        number: '01',
        title: 'Dampak & Sosial',
        subtitle: 'Poin dampak, tantangan pribadi, lencana, & peringkat',
        icon: Icons.auto_awesome_outlined,
        highlighted: true,
        onTap: onOpenImpact,
      ),
      (
        number: '02',
        title: 'Papan Peringkat',
        subtitle: 'Lihat kontributor dampak tertinggi bulan ini',
        icon: Icons.leaderboard_outlined,
        highlighted: false,
        onTap: onOpenLeaderboard,
      ),
      (
        number: '03',
        title: 'Marketplace',
        subtitle: 'Belanja & jual barang preloved layak pakai',
        icon: Icons.shopping_bag_outlined,
        highlighted: false,
        onTap: onOpenMarketplace,
      ),
      (
        number: '04',
        title: 'Lemari Digital',
        subtitle: 'Catat & rawat isi lemarimu dengan pengingat',
        icon: Icons.checkroom_outlined,
        highlighted: false,
        onTap: onOpenLemari,
      ),
      (
        number: '05',
        title: 'Donasi Tepat Sasaran',
        subtitle: 'Salurkan barang sesuai kebutuhan lembaga mitra',
        icon: Icons.favorite_border,
        highlighted: true,
        onTap: onOpenDonation,
      ),
    ];

    return Column(
      children: [
        for (final mod in modules)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: mod.highlighted ? AppColors.maroon : AppColors.border,
                width: mod.highlighted ? 1.4 : 1,
              ),
            ),
            child: ListTile(
              onTap: mod.onTap,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              leading: CircleAvatar(
                backgroundColor: mod.highlighted
                    ? AppColors.maroon
                    : AppColors.grey100,
                foregroundColor: mod.highlighted ? Colors.white : AppColors.ink,
                child: Icon(mod.icon, size: 20),
              ),
              title: Row(
                children: [
                  Text(
                    mod.number,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.inkMuted,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      mod.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  mod.subtitle,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.inkSoft),
                ),
              ),
              trailing: const Icon(
                Icons.arrow_forward,
                size: 18,
                color: AppColors.inkMuted,
              ),
            ),
          ),
      ],
    );
  }
}

class _CommunityImpactCard extends StatelessWidget {
  final VoidCallback onOpenImpact;
  final VoidCallback onOpenLeaderboard;

  const _CommunityImpactCard({
    required this.onOpenImpact,
    required this.onOpenLeaderboard,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '1.240',
                      style: text.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.maroon,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'barang terselamatkan',
                      style: text.bodySmall?.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 40, color: AppColors.border),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '480',
                      style: text.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'donasi tersalurkan',
                      style: text.bodySmall?.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: onOpenImpact,
                  style: FilledButton.styleFrom(backgroundColor: AppColors.ink),
                  child: const Text('Buka Dasbor Dampak'),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: onOpenLeaderboard,
                child: const Text('Peringkat'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FaqSection extends StatelessWidget {
  const _FaqSection();

  static const List<({String q, String a})> _items = [
    (
      q: 'Bagaimana kondisi barang dijamin?',
      a: 'Penjual wajib memilih kondisi dan menambahkan foto cacat. Kalau barang tidak sesuai, ajukan masalah dari halaman Lacak pesanan.',
    ),
    (
      q: 'Apakah donasi benar-benar sampai?',
      a: 'Lembaga mitra mengonfirmasi setiap barang yang diterima, dan statusnya bisa kamu lacak serta menambah poin Dampak.',
    ),
    (
      q: 'Bagaimana lembaga bisa bergabung?',
      a: 'Daftar sebagai lembaga mitra dan lengkapi profil serta dokumen legalitas lembaga untuk mempublikasikan kebutuhan barang.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < _items.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            ExpansionTile(
              initiallyExpanded: i == 0,
              tilePadding: const EdgeInsets.symmetric(horizontal: 16),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              title: Text(
                _items[i].q,
                style: text.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _items[i].a,
                    style: text.bodySmall?.copyWith(
                      color: AppColors.inkSoft,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AppDrawer extends StatelessWidget {
  final AuthUser? user;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenImpact;
  final VoidCallback onOpenLemari;
  final VoidCallback onOpenDonation;
  final VoidCallback onOpenMarketplace;
  final VoidCallback onOpenLeaderboard;
  final VoidCallback onOpenLogin;
  final VoidCallback onOpenRegister;
  final VoidCallback onLogout;

  const _AppDrawer({
    required this.user,
    required this.onOpenProfile,
    required this.onOpenImpact,
    required this.onOpenLemari,
    required this.onOpenDonation,
    required this.onOpenMarketplace,
    required this.onOpenLeaderboard,
    required this.onOpenLogin,
    required this.onOpenRegister,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Drawer(
      backgroundColor: AppColors.paper,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            if (user != null)
              InkWell(
                onTap: () {
                  Navigator.pop(context);
                  onOpenProfile();
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 16, 16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: AppColors.maroon,
                        foregroundColor: Colors.white,
                        child: Text(
                          user!.initials,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user!.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                            Text(
                              user!.email.isNotEmpty
                                  ? user!.email
                                  : '@${user!.username}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(
                                color: AppColors.inkMuted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.grey100,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                user!.roleLabel,
                                style: text.labelSmall?.copyWith(
                                  color: AppColors.maroon,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right,
                        color: AppColors.inkMuted,
                      ),
                    ],
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'sayangin',
                      style: text.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Barang lama, disayang lagi.',
                      style: text.bodySmall?.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            const Divider(height: 1),
            if (user == null) ...[
              ListTile(
                leading: const Icon(Icons.login, color: AppColors.maroon),
                title: const Text('Masuk'),
                subtitle: const Text('Gunakan akun personal atau lembaga'),
                onTap: () {
                  Navigator.pop(context);
                  onOpenLogin();
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.person_add_outlined,
                  color: AppColors.ink,
                ),
                title: const Text('Daftar Akun'),
                subtitle: const Text('Buat akun baru gratis'),
                onTap: () {
                  Navigator.pop(context);
                  onOpenRegister();
                },
              ),
              const Divider(height: 1),
            ],
            ListTile(
              leading: const Icon(Icons.home_outlined, color: AppColors.ink),
              title: const Text('Beranda'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(
                Icons.auto_awesome_outlined,
                color: AppColors.maroon,
              ),
              title: const Text('Dampak & Tantangan'),
              subtitle: const Text('Dasbor poin, tantangan, & lencana'),
              onTap: () {
                Navigator.pop(context);
                onOpenImpact();
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.leaderboard_outlined,
                color: AppColors.ink,
              ),
              title: const Text('Papan Peringkat'),
              subtitle: const Text('10 besar kontributor dampak'),
              onTap: () {
                Navigator.pop(context);
                onOpenLeaderboard();
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(
                Icons.shopping_bag_outlined,
                color: AppColors.inkMuted,
              ),
              title: const Text('Marketplace'),
              onTap: () {
                Navigator.pop(context);
                onOpenMarketplace();
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.checkroom_outlined,
                color: AppColors.ink,
              ),
              title: const Text('Lemari Digital'),
              subtitle: const Text('Isi lemari & pengingat barang lama'),
              onTap: () {
                Navigator.pop(context);
                onOpenLemari();
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.favorite_border,
                color: AppColors.maroon,
              ),
              title: const Text('Donasi'),
              onTap: () {
                Navigator.pop(context);
                onOpenDonation();
              },
            ),
            if (user != null) ...[
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout, color: AppColors.maroon),
                title: const Text(
                  'Keluar',
                  style: TextStyle(
                    color: AppColors.maroon,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  onLogout();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
