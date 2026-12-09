// Halaman Beranda khusus akun Lembaga Mitra (sayangin MITRA).
// Selaras dengan desain editorial web (templates/index.html, menu.html, footer.html) untuk peran LEMBAGA:
// fokus ke pengelolaan donasi & profil lembaga, tanpa fitur khusus Personal.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_provider.dart';
import '../../auth/models.dart';
import '../../donation/screens/kebutuhan_form_page.dart';
import '../../donation/screens/kelola_kebutuhan_page.dart';
import '../../donation/screens/lembaga_dashboard_page.dart';
import '../../donation/screens/riwayat_donasi_page.dart';
import '../../donation/screens/tawaran_masuk_page.dart';
import '../../profile/screens/profile_page.dart';
import '../../shared/app_colors.dart';
import '../../shared/editorial_header.dart';
import '../widgets/editorial_ui.dart';

class LembagaHomePage extends StatefulWidget {
  final VoidCallback? onNavigateToProfile;
  final VoidCallback? onNavigateToDonation;

  const LembagaHomePage({
    super.key,
    this.onNavigateToProfile,
    this.onNavigateToDonation,
  });

  @override
  State<LembagaHomePage> createState() => _LembagaHomePageState();
}

class _LembagaHomePageState extends State<LembagaHomePage> {
  int _selectedStep = 0;

  static const List<
    ({
      String tab,
      String title,
      String description,
      String imageFile,
      IconData fallbackIcon,
    })
  >
  _steps = [
    (
      tab: '1 · Profil',
      title: 'Lengkapi data & legalitas lembaga',
      description: 'Isi nama, alamat, penanggung jawab, dan dokumen legalitas agar admin dapat memverifikasi lembaga.',
      imageFile: 'kemeja-linen.jpg',
      fallbackIcon: Icons.verified_user_outlined,
    ),
    (
      tab: '2 · Kebutuhan',
      title: 'Publikasikan daftar kebutuhan barang',
      description: 'Cantumkan kategori dan jumlah barang yang sedang dibutuhkan supaya donatur menyalurkan barang yang tepat.',
      imageFile: 'jaket-kulit.jpg',
      fallbackIcon: Icons.checklist_outlined,
    ),
    (
      tab: '3 · Terima',
      title: 'Tinjau tawaran & konfirmasi penerimaan',
      description: 'Terima tawaran donasi dari lemari donatur dan perbarui status saat barang sudah sampai di lembaga.',
      imageFile: 'tas-kulit.jpg',
      fallbackIcon: Icons.volunteer_activism_outlined,
    ),
  ];

  void _openProfile() {
    if (widget.onNavigateToProfile != null) {
      widget.onNavigateToProfile!();
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ProfilePage()),
      );
    }
  }

  void _openDonationDashboard() {
    if (widget.onNavigateToDonation != null) {
      widget.onNavigateToDonation!();
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LembagaDashboardPage()),
      );
    }
  }

  Future<void> _openCreateNeed() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const KebutuhanFormPage()),
    );
    if (!mounted || result == null || result.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result), behavior: SnackBarBehavior.floating),
    );
  }

  void _openKelolaKebutuhan() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const KelolaKebutuhanPage()),
    );
  }

  void _openTawaranMasuk() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TawaranMasukPage()),
    );
  }

  void _openRiwayatDonasi() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RiwayatDonasiPage()),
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
    final auth = context.watch<AuthProvider>();
    final user = auth.user;

    return Scaffold(
      backgroundColor: AppColors.paper,
      drawer: _LembagaDrawer(
        user: user,
        onOpenProfile: _openProfile,
        onOpenDashboard: _openDonationDashboard,
        onOpenNeeds: _openKelolaKebutuhan,
        onOpenOffers: _openTawaranMasuk,
        onOpenHistory: _openRiwayatDonasi,
        onLogout: _logout,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _MitraEditorialHero(
              user: user,
              onOpenDashboard: _openDonationDashboard,
              onOpenCreateNeed: _openCreateNeed,
              onOpenProfile: _openProfile,
            ),
            if (user != null && !user.onboardingComplete)
              _OnboardingReminderBanner(onOpenProfile: _openProfile),
            _MitraMenuSection(
              needsOnboarding: user != null && !user.onboardingComplete,
              onOpenProfile: _openProfile,
              onOpenDashboard: _openDonationDashboard,
              onOpenNeeds: _openKelolaKebutuhan,
              onOpenOffers: _openTawaranMasuk,
              onOpenHistory: _openRiwayatDonasi,
            ),
            _MitraFlowSection(
              steps: _steps,
              selectedIndex: _selectedStep,
              onSelect: (index) => setState(() => _selectedStep = index),
            ),
            EditorialFooter(
              groups: [
                EditorialFooterGroup(
                  title: 'Donasi',
                  links: [
                    (label: 'Dashboard', onTap: _openDonationDashboard),
                    (label: 'Kebutuhan', onTap: _openKelolaKebutuhan),
                    (label: 'Tawaran', onTap: _openTawaranMasuk),
                    (label: 'Riwayat', onTap: _openRiwayatDonasi),
                  ],
                ),
                EditorialFooterGroup(
                  title: 'Lembaga',
                  links: [
                    (label: 'Data lembaga', onTap: _openProfile),
                    (label: '+ Buat kebutuhan', onTap: _openCreateNeed),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MitraEditorialHero extends StatelessWidget {
  final AuthUser? user;
  final VoidCallback onOpenDashboard;
  final VoidCallback onOpenCreateNeed;
  final VoidCallback onOpenProfile;

  const _MitraEditorialHero({
    required this.user,
    required this.onOpenDashboard,
    required this.onOpenCreateNeed,
    required this.onOpenProfile,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 450),
      color: AppColors.night,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.7, -0.65),
                  radius: 1.3,
                  colors: [
                    EditorialPalette.maroonGlow.withValues(alpha: 0.72),
                    AppColors.night,
                  ],
                ),
              ),
              child: const EditorialStaticImage(
                'blus-putih.jpg',
                fit: BoxFit.cover,
                alignment: Alignment(0, -0.3),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.25, 0.55, 1.0],
                  colors: [
                    const Color(0xFF140C0A).withValues(alpha: 0.72),
                    const Color(0xFF140C0A).withValues(alpha: 0.28),
                    const Color(0xFF140C0A).withValues(alpha: 0.56),
                    const Color(0xFF140C0A).withValues(alpha: 0.90),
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
                  Row(
                    children: [
                      const SayanginBrandLogo(onDark: true, height: 28),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.34),
                          ),
                        ),
                        child: Text(
                          'MITRA',
                          style: editorialMono(
                            size: 9.5,
                            color: EditorialPalette.onDark,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (user != null) ...[
                        EditorialHeaderAccountButton(
                          onDark: true,
                          rightPadding: 0,
                          onTap: onOpenProfile,
                        ),
                        const SizedBox(width: 8),
                      ],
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
                  const SizedBox(height: 56),
                  if (user != null) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.32),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Text(
                          'Halo, ${user!.displayName} · Lembaga Mitra',
                          style: editorialMono(
                            size: 10,
                            color: EditorialPalette.onDark,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  const EditorialEyebrow('PORTAL LEMBAGA MITRA', onDark: true),
                  const SizedBox(height: 10),
                  Text.rich(
                    TextSpan(
                      style: editorialSerif(
                        size: 46,
                        height: 0.98,
                        letterSpacing: -1.0,
                        color: EditorialPalette.onDark,
                      ),
                      children: [
                        const TextSpan(text: 'Kelola donasi\n'),
                        TextSpan(
                          text: 'tepat sasaran.',
                          style: editorialSerif(
                            size: 48,
                            fontStyle: FontStyle.italic,
                            color: const Color(0xFFEBD2CC),
                            height: 0.98,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Publikasikan daftar kebutuhan barang secara spesifik dan pantau kiriman donasi yang masuk untuk penerima manfaat.',
                    style: editorialSans(
                      size: 14.5,
                      color: EditorialPalette.onDarkMuted,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 22),
                  EditorialPrimaryPill(
                    label: 'Dashboard donasi',
                    height: 48,
                    expand: true,
                    onPressed: onOpenDashboard,
                  ),
                  const SizedBox(height: 10),
                  EditorialGhostDarkPill(
                    label: '+ Buat kebutuhan',
                    height: 48,
                    expand: true,
                    onPressed: onOpenCreateNeed,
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

class _OnboardingReminderBanner extends StatelessWidget {
  final VoidCallback onOpenProfile;

  const _OnboardingReminderBanner({required this.onOpenProfile});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: const BoxDecoration(
        color: Color(0xFFFFF8EB),
        border: Border(bottom: BorderSide(color: Color(0xFFE5CE9E))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.info_outline,
                size: 16,
                color: Color(0xFF8A5A00),
              ),
              const SizedBox(width: 8),
              Text(
                'PROFIL BELUM LENGKAP',
                style: editorialMono(
                  size: 10.5,
                  color: const Color(0xFF8A5A00),
                  letterSpacing: 1.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Lengkapi nama, alamat, dan dokumen legalitas lembaga untuk mulai mempublikasikan kebutuhan donasi.',
            style: editorialSans(
              size: 13.5,
              color: const Color(0xFF5D3D00),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          EditorialDarkPill(
            label: 'Lengkapi Profil',
            height: 38,
            onPressed: onOpenProfile,
          ),
        ],
      ),
    );
  }
}

class _MitraMenuSection extends StatelessWidget {
  final bool needsOnboarding;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenDashboard;
  final VoidCallback onOpenNeeds;
  final VoidCallback onOpenOffers;
  final VoidCallback onOpenHistory;

  const _MitraMenuSection({
    required this.needsOnboarding,
    required this.onOpenProfile,
    required this.onOpenDashboard,
    required this.onOpenNeeds,
    required this.onOpenOffers,
    required this.onOpenHistory,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 36, 20, 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const EditorialEyebrow('Menu Mitra'),
          const SizedBox(height: 8),
          Text.rich(
            TextSpan(
              style: editorialSerif(size: 34, color: AppColors.ink),
              children: [
                const TextSpan(text: 'Ruang '),
                TextSpan(
                  text: 'kelola',
                  style: editorialSerif(
                    size: 36,
                    fontStyle: FontStyle.italic,
                    color: AppColors.maroon,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          EditorialMenuRow(
            number: '01',
            title: 'Profil & Data Lembaga',
            subtitle:
                'Data lembaga, status verifikasi, dokumen legalitas, & akun',
            showTopBorder: true,
            accentTitle: needsOnboarding,
            onTap: onOpenProfile,
          ),
          EditorialMenuRow(
            number: '02',
            title: 'Dashboard Donasi',
            subtitle: 'Pantau ringkasan & aktivitas donasi masuk',
            onTap: onOpenDashboard,
          ),
          EditorialMenuRow(
            number: '03',
            title: 'Kelola Kebutuhan',
            subtitle: 'Buat & perbarui daftar kebutuhan barang lembaga',
            onTap: onOpenNeeds,
          ),
          EditorialMenuRow(
            number: '04',
            title: 'Tawaran Masuk',
            subtitle: 'Tinjau dan terima kiriman barang dari donatur',
            onTap: onOpenOffers,
          ),
          EditorialMenuRow(
            number: '05',
            title: 'Riwayat Donasi',
            subtitle: 'Daftar barang donasi yang telah diterima',
            onTap: onOpenHistory,
          ),
        ],
      ),
    );
  }
}

class _MitraFlowSection extends StatelessWidget {
  final List<
    ({
      String tab,
      String title,
      String description,
      String imageFile,
      IconData fallbackIcon,
    })
  >
  steps;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  const _MitraFlowSection({
    required this.steps,
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final step = steps[selectedIndex];
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 38, 20, 44),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const EditorialEyebrow('Cara kerja mitra'),
          const SizedBox(height: 8),
          Text.rich(
            TextSpan(
              style: editorialSerif(size: 34, color: AppColors.ink),
              children: [
                const TextSpan(text: 'Alur '),
                TextSpan(
                  text: 'donasi',
                  style: editorialSerif(
                    size: 36,
                    fontStyle: FontStyle.italic,
                    color: AppColors.maroon,
                  ),
                ),
                const TextSpan(text: ' lembaga'),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: i == selectedIndex
                      ? EditorialDarkPill(
                          label: steps[i].tab,
                          height: 38,
                          expand: true,
                          onPressed: () => onSelect(i),
                        )
                      : EditorialOutlinePill(
                          label: steps[i].tab,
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
                    key: ValueKey(step.imageFile),
                    child: EditorialStaticImage(
                      step.imageFile,
                      fit: BoxFit.cover,
                      fallback: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              step.fallbackIcon,
                              size: 40,
                              color: AppColors.maroon,
                            ),
                            const SizedBox(height: 8),
                            EditorialEyebrow(step.tab),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            step.title,
            style: editorialSerif(size: 26, color: AppColors.ink),
          ),
          const SizedBox(height: 6),
          Text(
            step.description,
            style: editorialSans(
              size: 14.5,
              color: AppColors.inkSoft,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _LembagaDrawer extends StatelessWidget {
  final AuthUser? user;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenDashboard;
  final VoidCallback onOpenNeeds;
  final VoidCallback onOpenOffers;
  final VoidCallback onOpenHistory;
  final VoidCallback onLogout;

  const _LembagaDrawer({
    required this.user,
    required this.onOpenProfile,
    required this.onOpenDashboard,
    required this.onOpenNeeds,
    required this.onOpenOffers,
    required this.onOpenHistory,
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
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.grey100,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    'MITRA',
                    style: editorialMono(
                      size: 9.5,
                      color: AppColors.maroon,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Tutup menu',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, size: 20, color: AppColors.ink),
                ),
              ],
            ),
            if (user != null) ...[
              const SizedBox(height: 8),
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
            const EditorialEyebrow('Menu Mitra'),
            const SizedBox(height: 8),
            EditorialMenuRow(
              number: '01',
              title: 'Dashboard Donasi',
              subtitle: 'Pantau ringkasan & aktivitas donasi',
              showTopBorder: true,
              onTap: () {
                Navigator.pop(context);
                onOpenDashboard();
              },
            ),
            EditorialMenuRow(
              number: '02',
              title: 'Kelola Kebutuhan',
              subtitle: 'Buat & perbarui daftar kebutuhan barang',
              onTap: () {
                Navigator.pop(context);
                onOpenNeeds();
              },
            ),
            EditorialMenuRow(
              number: '03',
              title: 'Tawaran Masuk',
              subtitle: 'Tinjau dan terima kiriman donatur',
              onTap: () {
                Navigator.pop(context);
                onOpenOffers();
              },
            ),
            EditorialMenuRow(
              number: '04',
              title: 'Riwayat Donasi',
              subtitle: 'Daftar barang donasi yang telah diterima',
              onTap: () {
                Navigator.pop(context);
                onOpenHistory();
              },
            ),
            EditorialMenuRow(
              number: '05',
              title: 'Data Lembaga',
              subtitle: 'Profil, dokumen legalitas, & pengaturan akun',
              onTap: () {
                Navigator.pop(context);
                onOpenProfile();
              },
            ),
            const SizedBox(height: 22),
            EditorialPrimaryPill(
              label: 'Dashboard donasi',
              height: 46,
              expand: true,
              onPressed: () {
                Navigator.pop(context);
                onOpenDashboard();
              },
            ),
            const SizedBox(height: 10),
            EditorialOutlinePill(
              label: 'Profil lembaga',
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
          ],
        ),
      ),
    );
  }
}
