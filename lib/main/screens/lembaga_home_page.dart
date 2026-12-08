// Halaman Beranda khusus akun Lembaga Mitra (sayangin MITRA).
// Selaras dengan templates/index.html & templates/menu.html untuk peran LEMBAGA:
// fokus ke pengelolaan donasi & profil lembaga, tanpa Dampak / Marketplace / Lemari Digital.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_provider.dart';
import '../../auth/models.dart';
import '../../donation/screens/kebutuhan_form_page.dart';
import '../../donation/screens/kelola_kebutuhan_page.dart';
import '../../donation/screens/lembaga_dashboard_page.dart';
import '../../donation/screens/riwayat_donasi_page.dart';
import '../../donation/screens/tawaran_masuk_page.dart';
import '../../impact/widgets.dart' show SectionTitle;
import '../../profile/screens/profile_page.dart';
import '../../shared/app_colors.dart';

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
    ({String tab, String title, String description, IconData icon})
  >
  _steps = [
    (
      tab: '1 · Profil',
      title: 'Lengkapi data & legalitas lembaga',
      description: 'Isi nama, alamat, penanggung jawab, dan dokumen legalitas agar admin dapat memverifikasi lembaga.',
      icon: Icons.verified_user_outlined,
    ),
    (
      tab: '2 · Kebutuhan',
      title: 'Publikasikan daftar kebutuhan barang',
      description: 'Cantumkan kategori dan jumlah barang yang sedang dibutuhkan supaya donatur menyalurkan barang yang tepat.',
      icon: Icons.checklist_outlined,
    ),
    (
      tab: '3 · Terima',
      title: 'Tinjau tawaran & konfirmasi penerimaan',
      description: 'Terima tawaran donasi dari lemari donatur dan perbarui status saat barang sudah sampai di lembaga.',
      icon: Icons.volunteer_activism_outlined,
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
    final text = Theme.of(context).textTheme;
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final step = _steps[_selectedStep];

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
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.grey100,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                'MITRA',
                style: text.labelSmall?.copyWith(
                  color: AppColors.maroon,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (user != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                tooltip: 'Profil Lembaga',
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
            ),
        ],
      ),
      drawer: _LembagaDrawer(
        user: user,
        onOpenProfile: _openProfile,
        onOpenDashboard: _openDonationDashboard,
        onOpenNeeds: _openKelolaKebutuhan,
        onOpenOffers: _openTawaranMasuk,
        onOpenHistory: _openRiwayatDonasi,
        onLogout: _logout,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (user != null && !user.onboardingComplete) ...[
            _OnboardingReminderBanner(onOpenProfile: _openProfile),
            const SizedBox(height: 16),
          ],
          _MitraHeroBanner(
            user: user,
            onOpenProfile: _openProfile,
            onOpenNeeds: _openCreateNeed,
          ),
          const SectionTitle('Menu Mitra'),
          _MitraMenuList(
            onOpenProfile: _openProfile,
            onOpenDashboard: _openDonationDashboard,
            onOpenNeeds: _openKelolaKebutuhan,
            onOpenOffers: _openTawaranMasuk,
            onOpenHistory: _openRiwayatDonasi,
          ),
          const SectionTitle('Alur donasi lembaga (3 langkah)'),
          SegmentedButton<int>(
            segments: [
              for (var i = 0; i < _steps.length; i++)
                ButtonSegment<int>(value: i, label: Text(_steps[i].tab)),
            ],
            selected: {_selectedStep},
            showSelectedIcon: false,
            onSelectionChanged: (selected) =>
                setState(() => _selectedStep = selected.first),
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
                  child: Icon(step.icon, color: AppColors.maroon, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        step.title,
                        style: text.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        step.description,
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
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEBD2A0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline,
                size: 20,
                color: Color(0xFF8A5A00),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Profil lembaga belum lengkap. Lengkapi nama dan alamat lembaga untuk mulai mempublikasikan kebutuhan donasi.',
                  style: text.bodySmall?.copyWith(
                    color: const Color(0xFF6B4600),
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: onOpenProfile,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.ink,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
              ),
              child: const Text('Lengkapi Profil'),
            ),
          ),
        ],
      ),
    );
  }
}

class _MitraHeroBanner extends StatelessWidget {
  final AuthUser? user;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenNeeds;

  const _MitraHeroBanner({
    required this.user,
    required this.onOpenProfile,
    required this.onOpenNeeds,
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
                'Halo, ${user!.displayName} · Lembaga Mitra',
                style: text.labelSmall?.copyWith(
                  color: const Color(0xFFF4EEEB),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            'PORTAL LEMBAGA MITRA',
            style: text.labelSmall?.copyWith(
              color: const Color(0xFFCFC3BE),
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Kelola donasi\ntepat sasaran.',
            style: text.headlineMedium?.copyWith(
              color: const Color(0xFFF4EEEB),
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Publikasikan daftar kebutuhan barang secara spesifik dan pantau kiriman donasi yang masuk untuk penerima manfaat.',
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
              FilledButton.icon(
                onPressed: onOpenProfile,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFF4EEEB),
                  foregroundColor: AppColors.ink,
                ),
                icon: const Icon(Icons.business_outlined, size: 18),
                label: const Text('Profil Lembaga'),
              ),
              OutlinedButton.icon(
                onPressed: onOpenNeeds,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFF4EEEB),
                  side: const BorderSide(color: Color(0x55CFC3BE)),
                ),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Buat Kebutuhan'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MitraMenuList extends StatelessWidget {
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenDashboard;
  final VoidCallback onOpenNeeds;
  final VoidCallback onOpenOffers;
  final VoidCallback onOpenHistory;

  const _MitraMenuList({
    required this.onOpenProfile,
    required this.onOpenDashboard,
    required this.onOpenNeeds,
    required this.onOpenOffers,
    required this.onOpenHistory,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        number: '01',
        title: 'Profil & Data Lembaga',
        subtitle: 'Data lembaga, status verifikasi, dokumen legalitas, & akun',
        icon: Icons.business_outlined,
        highlighted: true,
        onTap: onOpenProfile,
      ),
      (
        number: '02',
        title: 'Dashboard Donasi',
        subtitle: 'Pantau ringkasan & aktivitas donasi masuk',
        icon: Icons.dashboard_outlined,
        highlighted: false,
        onTap: onOpenDashboard,
      ),
      (
        number: '03',
        title: 'Kelola Kebutuhan',
        subtitle: 'Buat & perbarui daftar kebutuhan barang lembaga',
        icon: Icons.checklist_outlined,
        highlighted: false,
        onTap: onOpenNeeds,
      ),
      (
        number: '04',
        title: 'Tawaran Masuk',
        subtitle: 'Tinjau dan terima kiriman barang dari donatur',
        icon: Icons.inbox_outlined,
        highlighted: false,
        onTap: onOpenOffers,
      ),
      (
        number: '05',
        title: 'Riwayat Donasi',
        subtitle: 'Daftar barang donasi yang telah diterima',
        icon: Icons.history_outlined,
        highlighted: false,
        onTap: onOpenHistory,
      ),
    ];

    return Column(
      children: [
        for (final item in items)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: item.highlighted ? AppColors.maroon : AppColors.border,
                width: item.highlighted ? 1.4 : 1,
              ),
            ),
            child: ListTile(
              onTap: item.onTap,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              leading: CircleAvatar(
                backgroundColor: item.highlighted
                    ? AppColors.maroon
                    : AppColors.grey100,
                foregroundColor: item.highlighted
                    ? Colors.white
                    : AppColors.ink,
                child: Icon(item.icon, size: 20),
              ),
              title: Row(
                children: [
                  Text(
                    item.number,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.inkMuted,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.title,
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
                  item.subtitle,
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
                                'Lembaga Mitra',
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
              ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.home_outlined, color: AppColors.ink),
              title: const Text('Beranda Mitra'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(
                Icons.business_outlined,
                color: AppColors.maroon,
              ),
              title: const Text('Profil & Data Lembaga'),
              subtitle: const Text('Kelola profil & verifikasi'),
              onTap: () {
                Navigator.pop(context);
                onOpenProfile();
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(
                Icons.dashboard_outlined,
                color: AppColors.ink,
              ),
              title: const Text('Dashboard Donasi'),
              onTap: () {
                Navigator.pop(context);
                onOpenDashboard();
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.checklist_outlined,
                color: AppColors.ink,
              ),
              title: const Text('Kelola Kebutuhan'),
              onTap: () {
                Navigator.pop(context);
                onOpenNeeds();
              },
            ),
            ListTile(
              leading: const Icon(Icons.inbox_outlined, color: AppColors.ink),
              title: const Text('Tawaran Masuk'),
              onTap: () {
                Navigator.pop(context);
                onOpenOffers();
              },
            ),
            ListTile(
              leading: const Icon(Icons.history_outlined, color: AppColors.ink),
              title: const Text('Riwayat Donasi'),
              onTap: () {
                Navigator.pop(context);
                onOpenHistory();
              },
            ),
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
        ),
      ),
    );
  }
}
