// Halaman utama (Beranda) & kerangka navigasi aplikasi Sayangin.
// Diselaraskan dengan desain editorial web (templates/index.html, menu.html, footer.html, umum.css).
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_provider.dart';
import '../../auth/models.dart';
import '../../auth/screens/login_page.dart';
import '../../auth/screens/register_page.dart';
import '../../donation/donation_api.dart';
import '../../donation/screens/donation_page.dart';
import '../../donation/screens/lembaga_dashboard_page.dart';
import '../../impact/screens/impact_dashboard_page.dart';
import '../../impact/screens/leaderboard_page.dart';
import '../../lemari/screens/lemari_page.dart';
import '../../marketplace/screens/catalog_page.dart';
import '../../marketplace/widgets.dart' show marketRoute, marketTheme;
import '../../profile/screens/profile_page.dart';
import '../../shared/app_colors.dart';
import '../../shared/editorial_header.dart';
import '../widgets/editorial_ui.dart';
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

  // Index tab Donasi di masing-masing konfigurasi navbar (lihat daftar `pages` di build).
  static const int _personalDonationTabIndex = 3;
  static const int _lembagaDonationTabIndex = 1;

  // Naik setiap kali tab Donasi dibuka, dipakai untuk memaksa halaman Donasi refresh.
  int _donationRefreshTick = 0;

  void _selectTab(int index) {
    setState(() {
      final donationIndex = _lastIsLembaga == true
          ? _lembagaDonationTabIndex
          : _personalDonationTabIndex;
      if (index == donationIndex && _currentIndex != donationIndex) {
        _donationRefreshTick++;
      }
      _currentIndex = index;
    });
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
              key: ValueKey(
                'lembaga-donation-${auth.authVersion}-$_donationRefreshTick',
              ),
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
              key: ValueKey('marketplace-${auth.authVersion}'),
              builder: (context) =>
                  Theme(data: marketTheme(context), child: const CatalogPage()),
            ),
            DonationPage(
              key: ValueKey(
                'donation-${auth.authVersion}-$_donationRefreshTick',
              ),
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

typedef _NeedPreview = ({
  String itemName,
  String lembagaName,
  int fulfilled,
  int target,
});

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
  final GlobalKey _faqKey = GlobalKey();
  int _selectedPhase = 0;
  List<_NeedPreview> _needs = _fallbackNeeds;

  static const List<
    ({String tab, String imageFile, String description, IconData fallbackIcon})
  >
  _phases = [
    (
      tab: '1 · Catat',
      imageFile: 'jaket-kulit.jpg',
      description: 'Foto barangmu dan masukkan ke Lemari Digital. Satu menit per barang.',
      fallbackIcon: Icons.checkroom_outlined,
    ),
    (
      tab: '2 · Pilih',
      imageFile: 'heels-chrome.jpg',
      description: 'Saat lama tak dipakai, sistem memberi pengingat: jual, donasi, atau simpan.',
      fallbackIcon: Icons.notifications_active_outlined,
    ),
    (
      tab: '3 · Salurkan',
      imageFile: 'tas-kulit.jpg',
      description: 'Salurkan ke pembeli baru atau lembaga mitra yang benar-benar membutuhkan.',
      fallbackIcon: Icons.volunteer_activism_outlined,
    ),
  ];

  static const List<_NeedPreview> _fallbackNeeds = [
    (
      itemName: 'Jaket hangat anak',
      lembagaName: 'Panti Asuhan Harapan',
      fulfilled: 4,
      target: 10,
    ),
    (
      itemName: 'Sepatu sekolah layak pakai',
      lembagaName: 'Rumah Singgah Pelita',
      fulfilled: 7,
      target: 12,
    ),
    (
      itemName: 'Tas kanvas & buku tulis',
      lembagaName: 'Yayasan Tunas Bangsa',
      fulfilled: 5,
      target: 8,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadLiveNeeds();
  }

  Future<void> _loadLiveNeeds() async {
    try {
      final request = context.read<CookieRequest>();
      final list = await DonationApi(request).fetchKebutuhanAktif();
      if (!mounted || list.isEmpty) return;
      setState(() {
        _needs = [
          for (final k in list.take(4))
            (
              itemName: k.namaBarang,
              lembagaName: k.namaLembaga,
              fulfilled: k.terpenuhi,
              target: k.jumlah,
            ),
        ];
      });
    } catch (_) {
      // Tetap gunakan data contoh bila offline atau belum terhubung server.
    }
  }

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

  void _scrollToFaq() {
    final ctx = _faqKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    }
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
    final auth = context.watch<AuthProvider>();
    final user = auth.isLoggedIn ? auth.user : null;

    return Scaffold(
      backgroundColor: AppColors.paper,
      drawer: _AppDrawer(
        user: user,
        onOpenMarketplace: _openMarketplace,
        onOpenProfile: _openProfile,
        onOpenImpact: _openImpact,
        onOpenLemari: _openLemari,
        onOpenDonation: _openDonation,
        onOpenLeaderboard: _openLeaderboard,
        onOpenFaq: _scrollToFaq,
        onOpenLogin: _openLogin,
        onOpenRegister: _openRegister,
        onLogout: _logout,
      ),
      body: RefreshIndicator(
        color: AppColors.maroon,
        onRefresh: _loadLiveNeeds,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _EditorialHero(
                user: user,
                onOpenMarketplace: _openMarketplace,
                onOpenLemari: user != null ? _openLemari : _openRegister,
                onOpenLeaderboard: _openLeaderboard,
                onOpenProfile: _openProfile,
                onOpenLogin: _openLogin,
              ),
              const _EditorialStatement(),
              _EditorialPhases(
                phases: _phases,
                selectedIndex: _selectedPhase,
                onSelect: (index) => setState(() => _selectedPhase = index),
              ),
              _NewInSection(onOpenMarketplace: _openMarketplace),
              _LemariDarkBand(
                onOpenLemari: user != null ? _openLemari : _openRegister,
              ),
              _ImpactSection(
                onOpenImpact: _openImpact,
                onOpenLeaderboard: _openLeaderboard,
              ),
              _NeedsSection(needs: _needs, onOpenDonation: _openDonation),
              _FaqSection(key: _faqKey),
              EditorialFooter(
                headlineEyebrow: 'Kabar barang baru & tantangan bulanan',
                ctaLabel: user != null ? 'Atur di profil' : 'Daftar',
                onCtaPressed: user != null ? _openProfile : _openRegister,
                groups: [
                  EditorialFooterGroup(
                    title: 'Produk',
                    links: [
                      (label: 'Marketplace', onTap: _openMarketplace),
                      (label: 'Lemari Digital', onTap: _openLemari),
                      (label: 'Dampak', onTap: _openImpact),
                    ],
                  ),
                  EditorialFooterGroup(
                    title: 'Komunitas',
                    links: [
                      (label: 'Donasi', onTap: _openDonation),
                      (label: 'Papan peringkat', onTap: _openLeaderboard),
                    ],
                  ),
                  EditorialFooterGroup(
                    title: 'Bantuan',
                    links: [
                      (label: 'FAQ', onTap: _scrollToFaq),
                      if (user == null)
                        (
                          label: 'Jadi lembaga mitra',
                          onTap: () => _openRegister(initialRole: 'LEMBAGA'),
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditorialHero extends StatelessWidget {
  final AuthUser? user;
  final VoidCallback onOpenMarketplace;
  final VoidCallback onOpenLemari;
  final VoidCallback onOpenLeaderboard;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenLogin;

  const _EditorialHero({
    required this.user,
    required this.onOpenMarketplace,
    required this.onOpenLemari,
    required this.onOpenLeaderboard,
    required this.onOpenProfile,
    required this.onOpenLogin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 500),
      color: AppColors.night,
      child: Stack(
        children: [
          // Foto latar penuh (sama dengan .hero di umum.css) + fallback pendar marun gelap.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.65, -0.6),
                  radius: 1.3,
                  colors: [
                    EditorialPalette.maroonGlow.withValues(alpha: 0.7),
                    AppColors.night,
                  ],
                ),
              ),
              child: const EditorialStaticImage(
                'blus-putih.jpg',
                fit: BoxFit.cover,
                alignment: Alignment(0, -0.35),
              ),
            ),
          ),
          // Vignette gelap atas & bawah agar teks tetap kontras tinggi.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.28, 0.56, 1.0],
                  colors: [
                    const Color(0xFF140C0A).withValues(alpha: 0.66),
                    const Color(0xFF140C0A).withValues(alpha: 0.16),
                    const Color(0xFF140C0A).withValues(alpha: 0.34),
                    const Color(0xFF140C0A).withValues(alpha: 0.86),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header editorial melayang di atas hero (selaras .landing-header only-mobile).
                  Row(
                    children: [
                      const SayanginBrandLogo(onDark: true, height: 28),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Papan Peringkat',
                        onPressed: onOpenLeaderboard,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 36,
                          height: 36,
                        ),
                        style: IconButton.styleFrom(
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: const Icon(
                          Icons.leaderboard_outlined,
                          size: 21,
                          color: EditorialPalette.onDark,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (user != null)
                        EditorialHeaderAccountButton(
                          onDark: true,
                          rightPadding: 0,
                          onTap: onOpenProfile,
                        )
                      else
                        TextButton(
                          onPressed: onOpenLogin,
                          style: TextButton.styleFrom(
                            foregroundColor: EditorialPalette.onDark,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            minimumSize: const Size(0, 36),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            'Masuk',
                            style:
                                editorialSans(
                                  size: 14,
                                  fontWeight: FontWeight.w500,
                                  color: EditorialPalette.onDark,
                                ).copyWith(
                                  decoration: TextDecoration.underline,
                                  decorationColor: EditorialPalette.onDark,
                                ),
                          ),
                        ),
                      const SizedBox(width: 8),
                      Builder(
                        builder: (ctx) => IconButton(
                          tooltip: 'Buka menu',
                          onPressed: () => Scaffold.of(ctx).openDrawer(),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 36,
                            height: 36,
                          ),
                          style: IconButton.styleFrom(
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: const Icon(
                            Icons.menu,
                            size: 22,
                            color: EditorialPalette.onDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 150),
                  if (user != null) ...[
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.34),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Text(
                          'Halo, ${user!.displayName}',
                          style: editorialMono(
                            size: 10.5,
                            color: EditorialPalette.onDark,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: ChromeText(
                        'Sayangin',
                        chromeStyle: ChromeStyle.heroWordmark,
                        style: editorialSerif(
                          size: 72,
                          height: 0.92,
                          letterSpacing: -1.8,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: Text.rich(
                      TextSpan(
                        style: editorialSans(
                          size: 19,
                          color: EditorialPalette.onDark,
                          height: 1.3,
                        ),
                        children: [
                          const TextSpan(text: 'Barang lama, '),
                          TextSpan(
                            text: 'disayang',
                            style: editorialSerif(
                              size: 24,
                              fontStyle: FontStyle.italic,
                              color: EditorialPalette.onDark,
                              height: 1.1,
                            ),
                          ),
                          const TextSpan(text: ' lagi.'),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 22),
                  EditorialPrimaryPill(
                    label: 'Jelajahi marketplace',
                    height: 48,
                    expand: true,
                    onPressed: onOpenMarketplace,
                  ),
                  const SizedBox(height: 10),
                  EditorialGhostDarkPill(
                    label: 'Mulai dari lemari',
                    height: 48,
                    expand: true,
                    onPressed: onOpenLemari,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditorialStatement extends StatelessWidget {
  const _EditorialStatement();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 48, 24, 36),
      child: Column(
        children: [
          const EditorialEyebrow('Cerita kami', textAlign: TextAlign.center),
          const SizedBox(height: 14),
          Text.rich(
            TextSpan(
              style: editorialSerif(
                size: 40,
                height: 0.98,
                letterSpacing: -0.9,
                color: AppColors.ink,
              ),
              children: [
                const TextSpan(text: 'SETIAP BARANG\n'),
                TextSpan(
                  text: 'punya jalan',
                  style: editorialSerif(
                    size: 42,
                    fontStyle: FontStyle.italic,
                    color: AppColors.maroon,
                    height: 0.98,
                    letterSpacing: -0.6,
                  ),
                ),
                const TextSpan(text: '\nPULANG'),
              ],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Text(
              'Dipakai orang lain, diteruskan ke yang membutuhkan, atau disimpan dengan alasan.',
              textAlign: TextAlign.center,
              style: editorialSans(
                size: 14.5,
                color: AppColors.inkSoft,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditorialPhases extends StatelessWidget {
  final List<
    ({String tab, String imageFile, String description, IconData fallbackIcon})
  >
  phases;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  const _EditorialPhases({
    required this.phases,
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final current = phases[selectedIndex];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 42),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (var i = 0; i < phases.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: i == selectedIndex
                      ? EditorialDarkPill(
                          label: phases[i].tab,
                          height: 38,
                          expand: true,
                          onPressed: () => onSelect(i),
                        )
                      : EditorialOutlinePill(
                          label: phases[i].tab,
                          height: 38,
                          expand: true,
                          onPressed: () => onSelect(i),
                        ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          AspectRatio(
            aspectRatio: 4 / 3,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: Container(
                color: EditorialPalette.photoBg,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  child: SizedBox.expand(
                    key: ValueKey(current.imageFile),
                    child: EditorialStaticImage(
                      current.imageFile,
                      fit: BoxFit.cover,
                      fallback: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              current.fallbackIcon,
                              size: 40,
                              color: AppColors.maroon,
                            ),
                            const SizedBox(height: 8),
                            EditorialEyebrow(current.tab),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(
              current.description,
              key: ValueKey(current.description),
              style: editorialSans(size: 15, color: AppColors.ink, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _NewInSection extends StatelessWidget {
  final VoidCallback onOpenMarketplace;

  const _NewInSection({required this.onOpenMarketplace});

  static const List<({String name, String price, String imageFile})> _tiles = [
    (name: 'Blus organza', price: 'Rp145.000', imageFile: 'blus-organza.jpg'),
    (name: 'Rok tulle', price: 'Rp165.000', imageFile: 'rok-tulle.jpg'),
    (
      name: 'Sweter bintang',
      price: 'Rp185.000',
      imageFile: 'sweter-bintang-cut.png',
    ),
    (name: 'Tas mesh', price: 'Rp120.000', imageFile: 'tas-mesh.jpg'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.only(top: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text.rich(
                  TextSpan(
                    style: editorialSerif(
                      size: 34,
                      color: AppColors.ink,
                      height: 1.0,
                    ),
                    children: [
                      const TextSpan(text: 'Baru '),
                      TextSpan(
                        text: 'masuk',
                        style: editorialSerif(
                          size: 36,
                          fontStyle: FontStyle.italic,
                          color: AppColors.maroon,
                          height: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: onOpenMarketplace,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      'Lihat semua',
                      style: editorialSans(size: 13.5, color: AppColors.inkSoft)
                          .copyWith(
                            decoration: TextDecoration.underline,
                            decorationColor: AppColors.border,
                          ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Grid 2x2 bergaris tipis (sama dengan .tiles di umum.css).
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: AppColors.border),
                bottom: BorderSide(color: AppColors.border),
              ),
            ),
            child: Column(
              children: [
                _TileRow(
                  left: _tiles[0],
                  right: _tiles[1],
                  onTap: onOpenMarketplace,
                ),
                const Divider(height: 1, color: AppColors.border),
                _TileRow(
                  left: _tiles[2],
                  right: _tiles[3],
                  onTap: onOpenMarketplace,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TileRow extends StatelessWidget {
  final ({String name, String price, String imageFile}) left;
  final ({String name, String price, String imageFile}) right;
  final VoidCallback onTap;

  const _TileRow({
    required this.left,
    required this.right,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _ProductTile(item: left, onTap: onTap),
          ),
          const VerticalDivider(width: 1, color: AppColors.border),
          Expanded(
            child: _ProductTile(item: right, onTap: onTap),
          ),
        ],
      ),
    );
  }
}

class _ProductTile extends StatelessWidget {
  final ({String name, String price, String imageFile}) item;
  final VoidCallback onTap;

  const _ProductTile({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Container(
                color: EditorialPalette.photoBg,
                padding: const EdgeInsets.all(6),
                child: EditorialStaticImage(
                  item.imageFile,
                  fit: BoxFit.contain,
                  fallback: const Center(
                    child: Icon(
                      Icons.shopping_bag_outlined,
                      size: 28,
                      color: AppColors.inkMuted,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              item.name.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: editorialMono(
                size: 11,
                color: AppColors.ink,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              item.price,
              style: editorialMono(
                size: 11,
                color: AppColors.inkMuted,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LemariDarkBand extends StatelessWidget {
  final VoidCallback onOpenLemari;

  const _LemariDarkBand({required this.onOpenLemari});

  @override
  Widget build(BuildContext context) {
    return DarkGlowContainer(
      padding: const EdgeInsets.fromLTRB(20, 48, 20, 48),
      child: Column(
        children: [
          const EditorialEyebrow(
            'Lemari Digital',
            onDark: true,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text.rich(
            TextSpan(
              style: editorialSerif(
                size: 40,
                height: 0.96,
                letterSpacing: -0.8,
                color: EditorialPalette.onDark,
              ),
              children: [
                const TextSpan(text: 'DIINGATKAN\n'),
                TextSpan(
                  text: 'sebelum',
                  style: editorialSerif(
                    size: 42,
                    fontStyle: FontStyle.italic,
                    color: const Color(0xFFE7C7C0),
                    height: 0.96,
                  ),
                ),
                const TextSpan(text: '\nTERLUPAKAN'),
              ],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Container(
            height: 220,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              gradient: RadialGradient(
                center: const Alignment(0, 0),
                radius: 0.95,
                colors: [
                  EditorialPalette.maroonGlow.withValues(alpha: 0.32),
                  Colors.black.withValues(alpha: 0.25),
                ],
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  left: 16,
                  top: 12,
                  bottom: 24,
                  width: 155,
                  child: const EditorialStaticImage(
                    'jaket-track-zaitun-cut.png',
                    fit: BoxFit.contain,
                    fallback: Center(
                      child: Icon(
                        Icons.checkroom_outlined,
                        size: 46,
                        color: EditorialPalette.onDarkMuted,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 16,
                  top: 24,
                  bottom: 10,
                  width: 150,
                  child: const EditorialStaticImage(
                    'jeans-lukis-cut.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: Text(
              'Saat barang lama tak dipakai, kami tanya: jual, donasi, atau simpan?',
              textAlign: TextAlign.center,
              style: editorialSans(
                size: 14.5,
                color: EditorialPalette.onDarkMuted,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 20),
          EditorialGhostDarkPill(
            label: 'Buka lemari',
            height: 44,
            onPressed: onOpenLemari,
          ),
        ],
      ),
    );
  }
}

class _ImpactSection extends StatelessWidget {
  final VoidCallback onOpenImpact;
  final VoidCallback onOpenLeaderboard;

  const _ImpactSection({
    required this.onOpenImpact,
    required this.onOpenLeaderboard,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 48, 20, 44),
      child: Column(
        children: [
          const EditorialEyebrow('Dampak bersama', textAlign: TextAlign.center),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: ChromeText(
                        '1.240',
                        chromeStyle: ChromeStyle.impactNumber,
                        style: editorialSerif(
                          size: 64,
                          height: 0.95,
                          letterSpacing: -1.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'barang terselamatkan',
                      textAlign: TextAlign.center,
                      style: editorialSans(
                        size: 13.5,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 1,
                height: 64,
                color: EditorialPalette.impactDivider,
              ),
              Expanded(
                child: Column(
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: ChromeText(
                        '480',
                        chromeStyle: ChromeStyle.impactNumber,
                        style: editorialSerif(
                          size: 64,
                          height: 0.95,
                          letterSpacing: -1.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'donasi tersalurkan',
                      textAlign: TextAlign.center,
                      style: editorialSans(
                        size: 13.5,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              EditorialOutlinePill(
                label: 'Lihat dampak →',
                height: 42,
                onPressed: onOpenImpact,
              ),
              EditorialOutlinePill(
                label: 'Papan peringkat',
                height: 42,
                onPressed: onOpenLeaderboard,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NeedsSection extends StatelessWidget {
  final List<_NeedPreview> needs;
  final VoidCallback onOpenDonation;

  const _NeedsSection({required this.needs, required this.onOpenDonation});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 42, 20, 42),
      child: Column(
        children: [
          Text(
            'KEBUTUHAN',
            textAlign: TextAlign.center,
            style: editorialSerif(
              size: 40,
              letterSpacing: -0.8,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Lembaga mitra memasang barang yang benar-benar mereka butuhkan.',
            textAlign: TextAlign.center,
            style: editorialSans(size: 14, color: AppColors.inkSoft),
          ),
          const SizedBox(height: 24),
          for (var i = 0; i < needs.length; i++)
            InkWell(
              onTap: onOpenDonation,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  border: Border(
                    top: i == 0
                        ? const BorderSide(color: AppColors.border)
                        : BorderSide.none,
                    bottom: const BorderSide(color: AppColors.border),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            needs[i].itemName,
                            style: editorialSerif(
                              size: 24,
                              color: i == 1 ? AppColors.maroon : AppColors.ink,
                              height: 1.08,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            needs[i].lembagaName,
                            style: editorialSans(
                              size: 13,
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${needs[i].fulfilled} / ${needs[i].target}',
                      style: editorialMono(
                        size: 11.5,
                        color: AppColors.inkMuted,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '↗',
                      style: editorialSans(size: 17, color: AppColors.ink),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 22),
          EditorialOutlinePill(
            label: 'Lihat semua',
            height: 42,
            onPressed: onOpenDonation,
          ),
        ],
      ),
    );
  }
}

class _FaqSection extends StatelessWidget {
  const _FaqSection({super.key});

  static const List<({String q, String a})> _items = [
    (
      q: 'Bagaimana kondisi barang dijamin?',
      a: 'Penjual wajib memilih kondisi dan menambahkan foto cacat. Kalau barang tidak sesuai, ajukan masalah dari halaman Lacak pesanan.',
    ),
    (
      q: 'Apakah donasi benar-benar sampai?',
      a: 'Lembaga mitra mengonfirmasi setiap barang yang diterima, dan statusnya bisa kamu lacak.',
    ),
    (
      q: 'Bagaimana lembaga bisa bergabung?',
      a: 'Daftar sebagai lembaga mitra dan unggah akta atau surat izin. Tim kami memverifikasi dalam 2 hari kerja.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 42, 20, 46),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pertanyaan umum',
            style: editorialSerif(size: 34, color: AppColors.ink),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.border),
          for (var i = 0; i < _items.length; i++) ...[
            Theme(
              data: Theme.of(context).copyWith(
                dividerColor: Colors.transparent,
                splashColor: AppColors.grey100,
              ),
              child: ExpansionTile(
                initiallyExpanded: i == 0,
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 14),
                iconColor: AppColors.ink,
                collapsedIconColor: AppColors.inkMuted,
                title: Text(
                  _items[i].q,
                  style: editorialSans(
                    size: 15,
                    fontWeight: FontWeight.w500,
                    color: AppColors.ink,
                  ),
                ),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _items[i].a,
                      style: editorialSans(
                        size: 14,
                        color: AppColors.inkSoft,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
          ],
        ],
      ),
    );
  }
}

class _AppDrawer extends StatelessWidget {
  final AuthUser? user;
  final VoidCallback onOpenMarketplace;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenImpact;
  final VoidCallback onOpenLemari;
  final VoidCallback onOpenDonation;
  final VoidCallback onOpenLeaderboard;
  final VoidCallback onOpenFaq;
  final VoidCallback onOpenLogin;
  final void Function({String initialRole}) onOpenRegister;
  final VoidCallback onLogout;

  const _AppDrawer({
    required this.user,
    required this.onOpenMarketplace,
    required this.onOpenProfile,
    required this.onOpenImpact,
    required this.onOpenLemari,
    required this.onOpenDonation,
    required this.onOpenLeaderboard,
    required this.onOpenFaq,
    required this.onOpenLogin,
    required this.onOpenRegister,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: AppColors.paper,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Row(
              children: [
                const SayanginBrandLogo(onDark: false, height: 26),
                const Spacer(),
                IconButton(
                  tooltip: 'Tutup menu',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, size: 20, color: AppColors.ink),
                ),
              ],
            ),
            if (user != null) ...[
              const SizedBox(height: 6),
              InkWell(
                onTap: () {
                  Navigator.pop(context);
                  onOpenProfile();
                },
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.maroon,
                        foregroundColor: Colors.white,
                        child: Text(
                          user!.initials,
                          style: editorialSans(
                            size: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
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
                              style: editorialSans(
                                size: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                            Text(
                              user!.email.isNotEmpty
                                  ? user!.email
                                  : '@${user!.username}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: editorialSans(
                                size: 12,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right,
                        size: 18,
                        color: AppColors.inkMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            const EditorialEyebrow('Menu'),
            const SizedBox(height: 8),
            EditorialMenuRow(
              number: '01',
              title: 'Marketplace',
              subtitle: 'Belanja barang preloved',
              showTopBorder: true,
              onTap: () {
                Navigator.pop(context);
                onOpenMarketplace();
              },
            ),
            EditorialMenuRow(
              number: '02',
              title: 'Lemari Digital',
              subtitle: 'Catat & rawat isi lemarimu',
              onTap: () {
                Navigator.pop(context);
                onOpenLemari();
              },
            ),
            EditorialMenuRow(
              number: '03',
              title: 'Donasi',
              subtitle: 'Salurkan ke lembaga yang butuh',
              onTap: () {
                Navigator.pop(context);
                onOpenDonation();
              },
            ),
            EditorialMenuRow(
              number: '04',
              title: 'Dampak',
              subtitle: 'Lihat jejak barangmu',
              onTap: () {
                Navigator.pop(context);
                onOpenImpact();
              },
            ),
            EditorialMenuRow(
              number: '05',
              title: 'Papan Peringkat',
              subtitle: '10 besar kontributor dampak',
              onTap: () {
                Navigator.pop(context);
                onOpenLeaderboard();
              },
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    onOpenFaq();
                  },
                  child: Text(
                    'Pertanyaan umum',
                    style: editorialSans(size: 13.5, color: AppColors.inkSoft),
                  ),
                ),
                if (user == null)
                  InkWell(
                    onTap: () {
                      Navigator.pop(context);
                      onOpenRegister(initialRole: 'LEMBAGA');
                    },
                    child: Text(
                      'Jadi lembaga mitra',
                      style: editorialSans(
                        size: 13.5,
                        color: AppColors.maroon,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            if (user != null) ...[
              EditorialPrimaryPill(
                label: 'Akun saya',
                height: 46,
                expand: true,
                onPressed: () {
                  Navigator.pop(context);
                  onOpenProfile();
                },
              ),
              const SizedBox(height: 10),
              EditorialOutlinePill(
                label: 'Keluar',
                height: 46,
                expand: true,
                onPressed: () {
                  Navigator.pop(context);
                  onLogout();
                },
              ),
            ] else ...[
              EditorialPrimaryPill(
                label: 'Mulai sekarang',
                height: 46,
                expand: true,
                onPressed: () {
                  Navigator.pop(context);
                  onOpenRegister();
                },
              ),
              const SizedBox(height: 10),
              EditorialOutlinePill(
                label: 'Masuk',
                height: 46,
                expand: true,
                onPressed: () {
                  Navigator.pop(context);
                  onOpenLogin();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
