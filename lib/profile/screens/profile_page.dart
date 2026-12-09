// Halaman Lihat Profil (/api/profile/ untuk Personal & /api/lembaga/profile/ untuk Lembaga Mitra).
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_provider.dart';
import '../../auth/screens/login_page.dart';
import '../../auth/screens/register_page.dart';
import '../../impact/widgets.dart' show ErrorView, SectionTitle;
import '../../shared/app_colors.dart';
import '../../shared/editorial_header.dart';
import '../models.dart';
import '../profile_api.dart';
import 'address_form_page.dart';
import 'address_list_page.dart';
import 'change_password_page.dart';
import 'delete_account_page.dart';
import 'edit_lembaga_profile_page.dart';
import 'edit_preferences_page.dart';
import 'edit_profile_page.dart';

class ProfilePage extends StatefulWidget {
  final ProfileApi? api;

  const ProfilePage({super.key, this.api});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Future<ProfileOverview>? _future;
  int? _loadedAuthVersion;

  ProfileApi get _api =>
      widget.api ?? ProfileApi(context.read<CookieRequest>());

  void _ensureLoaded(AuthProvider auth) {
    if (!auth.isLoggedIn || auth.user == null) {
      _future = null;
      _loadedAuthVersion = null;
      return;
    }
    if (_future == null || _loadedAuthVersion != auth.authVersion) {
      _loadedAuthVersion = auth.authVersion;
      _future = _api.fetchProfile(auth.user!);
    }
  }

  void _reload() {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn || auth.user == null) return;
    setState(() {
      _loadedAuthVersion = auth.authVersion;
      _future = _api.fetchProfile(auth.user!);
    });
  }

  Future<void> _openLogin() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  Future<void> _openRegister() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RegisterPage()),
    );
  }

  Future<void> _openEditProfile(PersonalProfileData data) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfilePage(user: data.user, api: widget.api),
      ),
    );
    if (changed == true && mounted) _reload();
  }

  Future<void> _openEditPreferences(UserPreferences preferences) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            EditPreferencesPage(preferences: preferences, api: widget.api),
      ),
    );
    if (changed == true && mounted) _reload();
  }

  Future<void> _openEditLembaga(LembagaProfileData data) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditLembagaProfilePage(data: data, api: widget.api),
      ),
    );
    if (changed == true && mounted) _reload();
  }

  Future<void> _openManageAddresses(PersonalProfileData data) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddressListPage(user: data.user, api: widget.api),
      ),
    );
    if (mounted) _reload();
  }

  Future<void> _openAddAddress(PersonalProfileData data) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddressFormPage(
          user: data.user,
          defaultPrimary: data.addresses.isEmpty,
          api: widget.api,
        ),
      ),
    );
    if (changed == true && mounted) _reload();
  }

  Future<void> _openChangePassword(bool hasUsablePassword) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ChangePasswordPage(
          hasUsablePassword: hasUsablePassword,
          api: widget.api,
        ),
      ),
    );
    if (changed == true && mounted) _reload();
  }

  Future<void> _openDeleteAccount({
    required bool hasUsablePassword,
    required bool isLembaga,
  }) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DeleteAccountPage(
          hasUsablePassword: hasUsablePassword,
          isLembaga: isLembaga,
          api: widget.api,
        ),
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Kamu perlu masuk kembali untuk mengakses profil, lemari, dan dampakmu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.maroon),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Kamu sudah keluar dari akun.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    _ensureLoaded(auth);

    return Scaffold(
      appBar: buildEditorialAppBar(
        title: 'Profil',
        accent: auth.isLembaga ? 'lembaga' : 'kamu',
        actions: [
          if (auth.isLoggedIn)
            IconButton(
              tooltip: 'Muat ulang',
              onPressed: _reload,
              icon: const Icon(Icons.refresh),
            ),
          const EditorialHeaderAccountButton(navigateToProfile: false),
        ],
      ),
      body: !auth.isLoggedIn || auth.user == null
          ? _GuestProfileView(
              onOpenLogin: _openLogin,
              onOpenRegister: _openRegister,
            )
          : FutureBuilder<ProfileOverview>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorView(error: snapshot.error!, onRetry: _reload);
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final overview = snapshot.data!;
                final hasUsablePassword = overview.isLembaga
                    ? overview.lembaga!.user.hasUsablePassword
                    : overview.personal!.user.hasUsablePassword;
                return RefreshIndicator(
                  onRefresh: () async {
                    _reload();
                    if (_future != null) await _future;
                  },
                  child: overview.isLembaga
                      ? _LembagaProfileBody(
                          data: overview.lembaga!,
                          hasUsablePassword: hasUsablePassword,
                          onEditLembaga: () =>
                              _openEditLembaga(overview.lembaga!),
                          onChangePassword: () =>
                              _openChangePassword(hasUsablePassword),
                          onDeleteAccount: () => _openDeleteAccount(
                            hasUsablePassword: hasUsablePassword,
                            isLembaga: true,
                          ),
                          onLogout: _confirmLogout,
                        )
                      : _PersonalProfileBody(
                          data: overview.personal!,
                          hasUsablePassword: hasUsablePassword,
                          onEditProfile: () =>
                              _openEditProfile(overview.personal!),
                          onEditPreferences: () => _openEditPreferences(
                            overview.personal!.preferences,
                          ),
                          onManageAddresses: () =>
                              _openManageAddresses(overview.personal!),
                          onAddAddress: () =>
                              _openAddAddress(overview.personal!),
                          onChangePassword: () =>
                              _openChangePassword(hasUsablePassword),
                          onDeleteAccount: () => _openDeleteAccount(
                            hasUsablePassword: hasUsablePassword,
                            isLembaga: false,
                          ),
                          onLogout: _confirmLogout,
                        ),
                );
              },
            ),
    );
  }
}

class _GuestProfileView extends StatelessWidget {
  final VoidCallback onOpenLogin;
  final VoidCallback onOpenRegister;

  const _GuestProfileView({
    required this.onOpenLogin,
    required this.onOpenRegister,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: AppColors.grey100,
                child: const Icon(
                  Icons.person_outline,
                  size: 34,
                  color: AppColors.inkMuted,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Belum masuk ke akun',
                style: text.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Masuk atau daftar untuk melihat profil, alamat pengiriman, preferensi, dan ringkasan dampakmu.',
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(
                  color: AppColors.inkSoft,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: onOpenLogin,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Masuk'),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onOpenRegister,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Daftar akun baru'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PersonalProfileBody extends StatelessWidget {
  final PersonalProfileData data;
  final bool hasUsablePassword;
  final VoidCallback onEditProfile;
  final VoidCallback onEditPreferences;
  final VoidCallback onManageAddresses;
  final VoidCallback onAddAddress;
  final VoidCallback onChangePassword;
  final VoidCallback onDeleteAccount;
  final VoidCallback onLogout;

  const _PersonalProfileBody({
    required this.data,
    required this.hasUsablePassword,
    required this.onEditProfile,
    required this.onEditPreferences,
    required this.onManageAddresses,
    required this.onAddAddress,
    required this.onChangePassword,
    required this.onDeleteAccount,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final user = data.user;
    final prefs = data.preferences;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        _ProfileHeaderCard(
          initials: user.initials,
          title: user.displayName,
          subtitle: '@${user.username} · Akun Personal',
          stats: [
            (value: '${data.impact.points}', label: 'Poin dampak'),
            (
              value: '${data.impact.earnedBadges}/${data.impact.totalBadges}',
              label: 'Lencana',
            ),
            (value: '${data.impact.wardrobeCount}', label: 'Barang lemari'),
          ],
        ),
        SectionTitle(
          'Data diri',
          trailing: TextButton(
            onPressed: onEditProfile,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.maroon,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Ubah',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        _InfoCard(
          rows: [
            _InfoRow(
              label: 'Nama lengkap',
              value: _orPlaceholder(user.fullName, 'Belum diisi'),
            ),
            _InfoRow(label: 'Username', value: '@${user.username}'),
            _InfoRow(
              label: 'Email',
              value: _orPlaceholder(user.email, 'Belum diisi'),
            ),
            _InfoRow(
              label: 'Nomor HP',
              value: _orPlaceholder(user.phoneNumber, 'Belum diisi'),
            ),
          ],
        ),
        SectionTitle(
          'Alamat pengiriman (${data.addresses.length})',
          trailing: TextButton(
            onPressed: onManageAddresses,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.maroon,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Kelola',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        if (data.addresses.isEmpty)
          const _EmptyBox(text: 'Belum ada alamat pengiriman yang tersimpan.')
        else
          for (final addr in data.addresses) _AddressCard(address: addr),
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onAddAddress,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.maroon,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            ),
            icon: const Icon(Icons.add, size: 18),
            label: const Text(
              'Tambah alamat',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        SectionTitle(
          'Preferensi',
          trailing: TextButton(
            onPressed: onEditPreferences,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.maroon,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Ubah',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        _PreferencesCard(preferences: prefs),
        const SectionTitle('Keamanan akun'),
        _SecurityCard(
          hasUsablePassword: hasUsablePassword,
          isLembaga: false,
          onChangePassword: onChangePassword,
          onDeleteAccount: onDeleteAccount,
        ),
        const SizedBox(height: 24),
        _LogoutButton(onLogout: onLogout),
      ],
    );
  }
}

class _LembagaProfileBody extends StatelessWidget {
  final LembagaProfileData data;
  final bool hasUsablePassword;
  final VoidCallback onEditLembaga;
  final VoidCallback onChangePassword;
  final VoidCallback onDeleteAccount;
  final VoidCallback onLogout;

  const _LembagaProfileBody({
    required this.data,
    required this.hasUsablePassword,
    required this.onEditLembaga,
    required this.onChangePassword,
    required this.onDeleteAccount,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final inst = data.institution;
    final user = data.user;
    final displayTitle = (inst != null && inst.name.trim().isNotEmpty)
        ? inst.name.trim()
        : user.displayName;
    final typeLabel = inst?.institutionTypeDisplay ?? 'Lembaga Mitra';
    final verifiedLabel = (inst?.isVerified == true)
        ? 'Terverifikasi'
        : 'Menunggu verifikasi';

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        _ProfileHeaderCard(
          initials: _initialsFrom(displayTitle),
          title: displayTitle,
          subtitle: '@${user.username} · $typeLabel',
          badgeText: verifiedLabel,
          badgePositive: inst?.isVerified == true,
          stats: [
            (value: '${data.stats.kebutuhanAktif}', label: 'Kebutuhan aktif'),
            (value: '${data.stats.tawaranMenunggu}', label: 'Menunggu'),
            (value: '${data.stats.donasiSelesai}', label: 'Donasi selesai'),
          ],
        ),
        if (!data.isComplete) ...[
          const SizedBox(height: 16),
          Container(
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
                        'Profil lembaga belum dilengkapi. Lengkapi nama dan alamat lembaga agar tampil di direktori mitra.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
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
                    onPressed: onEditLembaga,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.ink,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                    ),
                    child: const Text('Lengkapi sekarang'),
                  ),
                ),
              ],
            ),
          ),
        ],
        SectionTitle(
          'Data lembaga',
          trailing: TextButton(
            onPressed: onEditLembaga,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.maroon,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              inst == null ? 'Lengkapi' : 'Ubah',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        if (inst == null)
          const _EmptyBox(text: 'Data profil lembaga belum diisi.')
        else
          _InfoCard(
            rows: [
              _InfoRow(
                label: 'Nama lembaga',
                value: _orPlaceholder(inst.name, 'Belum diisi'),
              ),
              _InfoRow(
                label: 'Jenis lembaga',
                value: _orPlaceholder(
                  inst.institutionTypeDisplay,
                  'Belum diisi',
                ),
              ),
              _InfoRow(
                label: 'Alamat',
                value: _orPlaceholder(inst.address, 'Belum diisi'),
              ),
              _InfoRow(
                label: 'Kota',
                value: _orPlaceholder(inst.city, 'Belum diisi'),
              ),
              _InfoRow(
                label: 'Penanggung jawab',
                value: _orPlaceholder(inst.personInCharge, 'Belum diisi'),
              ),
              _InfoRow(
                label: 'Nomor kontak',
                value: _orPlaceholder(inst.contactPhone, 'Belum diisi'),
              ),
              if (inst.description.trim().isNotEmpty)
                _InfoRow(label: 'Deskripsi', value: inst.description.trim()),
              if (inst.beneficiariesCount != null)
                _InfoRow(
                  label: 'Penerima manfaat',
                  value: '${inst.beneficiariesCount} orang',
                ),
              if (inst.foundedYear != null)
                _InfoRow(label: 'Tahun berdiri', value: '${inst.foundedYear}'),
              _InfoRow(
                label: 'Dokumen legalitas',
                value: _orPlaceholder(inst.legalDocumentName, 'Belum diunggah'),
              ),
            ],
          ),
        const SectionTitle('Akun mitra'),
        _InfoCard(
          rows: [
            _InfoRow(label: 'Username', value: '@${user.username}'),
            _InfoRow(
              label: 'Email',
              value: _orPlaceholder(user.email, 'Belum diisi'),
            ),
            _InfoRow(label: 'Status verifikasi', value: verifiedLabel),
            _InfoRow(
              label: 'Akun Google',
              value: user.googleConnected
                  ? (user.googleEmail.isNotEmpty
                        ? 'Terhubung (${user.googleEmail})'
                        : 'Terhubung')
                  : 'Belum terhubung',
            ),
          ],
        ),
        const SectionTitle('Keamanan akun'),
        _SecurityCard(
          hasUsablePassword: hasUsablePassword,
          isLembaga: true,
          onChangePassword: onChangePassword,
          onDeleteAccount: onDeleteAccount,
        ),
        const SizedBox(height: 24),
        _LogoutButton(onLogout: onLogout),
      ],
    );
  }
}

class _SecurityCard extends StatelessWidget {
  final bool hasUsablePassword;
  final bool isLembaga;
  final VoidCallback onChangePassword;
  final VoidCallback onDeleteAccount;

  const _SecurityCard({
    required this.hasUsablePassword,
    required this.isLembaga,
    required this.onChangePassword,
    required this.onDeleteAccount,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.lock_outline, color: AppColors.ink),
            title: Text(
              hasUsablePassword ? 'Ubah kata sandi' : 'Atur kata sandi',
              style: text.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            subtitle: Text(
              hasUsablePassword
                  ? 'Perbarui kata sandi akunmu secara berkala'
                  : 'Belum diatur (masuk lewat Google)',
              style: text.bodySmall?.copyWith(color: AppColors.inkMuted),
            ),
            trailing: const Icon(
              Icons.chevron_right,
              color: AppColors.inkMuted,
            ),
            onTap: onChangePassword,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: AppColors.maroon),
            title: Text(
              isLembaga ? 'Hapus akun lembaga' : 'Hapus akun',
              style: text.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.maroon,
              ),
            ),
            subtitle: Text(
              'Hapus akun beserta seluruh data secara permanen',
              style: text.bodySmall?.copyWith(color: AppColors.inkMuted),
            ),
            trailing: const Icon(Icons.chevron_right, color: AppColors.maroon),
            onTap: onDeleteAccount,
          ),
        ],
      ),
    );
  }
}

class _ProfileHeaderCard extends StatelessWidget {
  final String initials;
  final String title;
  final String subtitle;
  final String? badgeText;
  final bool badgePositive;
  final List<({String value, String label})> stats;

  const _ProfileHeaderCard({
    required this.initials,
    required this.title,
    required this.subtitle,
    this.badgeText,
    this.badgePositive = false,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(20),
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
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.maroon,
                foregroundColor: Colors.white,
                child: Text(
                  initials,
                  style: text.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleLarge?.copyWith(
                        color: const Color(0xFFF4EEEB),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: text.bodySmall?.copyWith(
                        color: const Color(0xFFCFC3BE),
                      ),
                    ),
                    if (badgeText != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: badgePositive
                              ? const Color(0x334CAF50)
                              : const Color(0x26F4EEEB),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          badgeText!,
                          style: text.labelSmall?.copyWith(
                            color: const Color(0xFFF4EEEB),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (stats.isNotEmpty) ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              decoration: BoxDecoration(
                color: const Color(0x1AF4EEEB),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < stats.length; i++) ...[
                    if (i > 0)
                      Container(
                        width: 1,
                        height: 28,
                        color: const Color(0x2EF4EEEB),
                      ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            stats[i].value,
                            style: text.titleMedium?.copyWith(
                              color: const Color(0xFFF4EEEB),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            stats[i].label,
                            textAlign: TextAlign.center,
                            style: text.labelSmall?.copyWith(
                              color: const Color(0xFFCFC3BE),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});
}

class _InfoCard extends StatelessWidget {
  final List<_InfoRow> rows;

  const _InfoCard({required this.rows});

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
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 124,
                    child: Text(
                      rows[i].label,
                      style: text.bodySmall?.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      rows[i].value,
                      style: text.bodyMedium?.copyWith(
                        color:
                            rows[i].value == 'Belum diisi' ||
                                rows[i].value == 'Belum diunggah'
                            ? AppColors.inkMuted
                            : AppColors.ink,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  final UserAddress address;

  const _AddressCard({required this.address});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final displayAddr = address.formattedAddress.trim().isNotEmpty
        ? address.formattedAddress.trim()
        : [
            address.address,
            address.city,
            address.postalCode,
          ].where((p) => p.trim().isNotEmpty).join(', ');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: address.isPrimary ? AppColors.maroon : AppColors.border,
          width: address.isPrimary ? 1.3 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.grey100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  address.labelDisplay,
                  style: text.labelSmall?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (address.isPrimary) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.maroon,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Utama',
                    style: text.labelSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (address.recipientName.trim().isNotEmpty ||
              address.phoneNumber.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              [
                address.recipientName.trim(),
                address.phoneNumber.trim(),
              ].where((p) => p.isNotEmpty).join(' · '),
              style: text.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            displayAddr,
            style: text.bodySmall?.copyWith(
              color: AppColors.inkSoft,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _PreferencesCard extends StatelessWidget {
  final UserPreferences preferences;

  const _PreferencesCard({required this.preferences});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ChipPreferenceRow(label: 'Ukuran pakaian', items: preferences.sizes),
          const Divider(height: 24),
          _ChipPreferenceRow(
            label: 'Kategori favorit',
            items: preferences.categories,
          ),
          const Divider(height: 24),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Pengingat lemari',
                  style: text.bodySmall?.copyWith(color: AppColors.inkMuted),
                ),
              ),
              _StatusPill(active: preferences.reminderEnabled),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Newsletter email',
                  style: text.bodySmall?.copyWith(color: AppColors.inkMuted),
                ),
              ),
              _StatusPill(active: preferences.emailNewsEnabled),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChipPreferenceRow extends StatelessWidget {
  final String label;
  final List<String> items;

  const _ChipPreferenceRow({required this.label, required this.items});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.bodySmall?.copyWith(color: AppColors.inkMuted)),
        const SizedBox(height: 8),
        if (items.isEmpty)
          Text(
            'Belum diatur',
            style: text.bodyMedium?.copyWith(color: AppColors.inkMuted),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in items)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.grey100,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    item,
                    style: text.labelMedium?.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  final bool active;

  const _StatusPill({required this.active});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: active ? const Color(0xFFEAF6EC) : AppColors.grey100,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        active ? 'Aktif' : 'Nonaktif',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: active ? const Color(0xFF1F6B33) : AppColors.inkMuted,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyBox extends StatelessWidget {
  final String text;

  const _EmptyBox({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.grey100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: AppColors.inkSoft),
      ),
    );
  }
}

class _LogoutButton extends StatelessWidget {
  final VoidCallback onLogout;

  const _LogoutButton({required this.onLogout});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onLogout,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.maroon,
          side: const BorderSide(color: AppColors.maroon),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: const Icon(Icons.logout, size: 18),
        label: const Text(
          'Keluar dari akun',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

String _orPlaceholder(String value, String placeholder) {
  final trimmed = value.trim();
  return trimmed.isEmpty ? placeholder : trimmed;
}

String _initialsFrom(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'S';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
}
