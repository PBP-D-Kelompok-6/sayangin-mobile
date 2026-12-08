import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../auth/auth_provider.dart';
import '../auth/screens/login_page.dart';
import '../impact/screens/impact_dashboard_page.dart';
import '../profile/screens/profile_page.dart';
import '../shared/app_colors.dart';
import 'models.dart';
import 'screens/donation_page.dart';

class DonationPalette {
  static const softRose = Color(0xFFF0E5E3);
  static const warmNeutral = Color(0xFFEFECE9);
  static const cardPanel = Color(0xFFF2F1EF);
  static const offersPanel = Color(0xFFF2F0ED);
  static const progressEnd = Color(0xFFC9A59C);
  static const dialogBlue = Color(0xFF1A73E8);
  static const successGreen = Color(0xFF1E6B43);
  static const successBg = Color(0xFFE8F4ED);
  static const dangerRed = Color(0xFFB3261E);
  static const dangerBg = Color(0xFFFCECEC);
}

final DateFormat _shortDateFormat = DateFormat('d MMM');
final DateFormat _fullDateFormat = DateFormat('d MMM yyyy');

String formatShortDate(DateTime date) => _shortDateFormat.format(date);
String formatFullDate(DateTime date) => _fullDateFormat.format(date);

/// Memastikan pengguna sudah login sebelum menjalankan aksi Donatur/Lembaga.
/// Jika masih tamu, tampilkan dialog ajakan login ke LoginPage.
Future<bool> ensureLoggedInForDonation(
  BuildContext context, {
  String? reason,
}) async {
  final auth = context.read<AuthProvider>();
  if (auth.isLoggedIn) return true;

  final goLogin = await showDonationConfirmDialog(
    context: context,
    title: 'Masuk terlebih dahulu',
    message: reason ?? 'Kamu perlu masuk ke akun personal untuk mengirim atau melihat tawaran donasi.',
    cancelLabel: 'Nanti',
    confirmLabel: 'Masuk',
  );
  if (goLogin && context.mounted) {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }
  return context.mounted && context.read<AuthProvider>().isLoggedIn;
}

/// Tombol Masuk (tamu) atau avatar akun dengan menu profil & keluar di kanan atas header.
class DonationHeaderAvatar extends StatelessWidget {
  const DonationHeaderAvatar({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.isLoggedIn ? auth.user : null;

    if (user == null) {
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const LoginPage()),
          ),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.maroon,
            textStyle: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: const Text('Masuk'),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(right: 16),
      child: PopupMenuButton<String>(
        tooltip: 'Akun',
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onSelected: (value) async {
          if (value == 'profile') {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfilePage()),
            );
          } else if (value == 'logout') {
            await context.read<AuthProvider>().logout();
            if (context.mounted) {
              Navigator.of(context).popUntil((route) => route.isFirst);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Kamu sudah keluar dari akun.'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          }
        },
        itemBuilder: (_) => [
          PopupMenuItem<String>(
            enabled: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  user.displayName,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  user.roleLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          const PopupMenuDivider(),
          const PopupMenuItem<String>(
            value: 'profile',
            child: Row(
              children: [
                Icon(Icons.person_outline, size: 18, color: AppColors.ink),
                SizedBox(width: 8),
                Text(
                  'Lihat Profil',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
          const PopupMenuItem<String>(
            value: 'logout',
            child: Row(
              children: [
                Icon(Icons.logout, size: 18, color: DonationPalette.dangerRed),
                SizedBox(width: 8),
                Text(
                  'Keluar',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: DonationPalette.dangerRed,
                  ),
                ),
              ],
            ),
          ),
        ],
        child: CircleAvatar(
          radius: 16,
          backgroundColor: AppColors.maroon,
          foregroundColor: Colors.white,
          child: Text(
            user.initials,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

/// Eyebrow monospace huruf kapital
class DonationEyebrow extends StatelessWidget {
  final String text;

  const DonationEyebrow(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontFamily: 'monospace',
        fontSize: 11,
        fontWeight: FontWeight.w400,
        letterSpacing: 1.54,
        color: AppColors.inkMuted,
      ),
    );
  }
}

/// Judul halaman bergaya Serif dengan bagian aksen miring berwarna maroon.
class DonationSerifTitle extends StatelessWidget {
  final String normalText;
  final String? italicAccent;
  final double fontSize;

  const DonationSerifTitle({
    super.key,
    required this.normalText,
    this.italicAccent,
    this.fontSize = 32,
  });

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontFamily: 'Georgia',
          fontSize: fontSize,
          height: 1.15,
          color: AppColors.ink,
        ),
        children: [
          TextSpan(text: normalText),
          if (italicAccent != null && italicAccent!.isNotEmpty)
            TextSpan(
              text: italicAccent,
              style: const TextStyle(
                fontStyle: FontStyle.italic,
                color: AppColors.maroon,
              ),
            ),
        ],
      ),
    );
  }
}

/// Tombol pil bergaya metallic gradient
class DonationPillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final bool expand;
  final bool isLoading;

  const DonationPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 38,
    this.expand = false,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;

    final buttonChild = Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.black.withValues(alpha: 0.14)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: enabled
              ? const [
                  Color(0xFFFFFFFF),
                  Color(0xFFF3F4F5),
                  Color(0xFFE4E6E8),
                  Color(0xFFD9DBDE),
                  Color(0xFFEEEFF1),
                ]
              : const [Color(0xFFF5F5F5), Color(0xFFEAEAEA)],
        ),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (isLoading)
            const SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.ink,
              ),
            )
          else if (icon != null) ...[
            Icon(icon, size: 16, color: AppColors.ink),
            const SizedBox(width: 6),
          ],
          if (!isLoading)
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: enabled ? AppColors.ink : AppColors.inkMuted,
              ),
            ),
        ],
      ),
    );

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: enabled ? onPressed : null,
        child: buttonChild,
      ),
    );
  }
}

/// Tombol pil outline untuk aksi sekunder
class DonationOutlinePillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final bool expand;
  final Color? textColor;

  const DonationOutlinePillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 44,
    this.expand = false,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final color = textColor ?? AppColors.ink;
    return SizedBox(
      width: expand ? double.infinity : null,
      height: height,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          side: BorderSide(color: AppColors.ink.withValues(alpha: 0.25)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18),
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Progress bar tipis 4px dengan gradasi maroon
class DonationProgressBar extends StatelessWidget {
  final int percent;

  const DonationProgressBar({super.key, required this.percent});

  @override
  Widget build(BuildContext context) {
    final clamped = (percent.clamp(0, 100)) / 100.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Container(
        height: 4,
        width: double.infinity,
        color: AppColors.ink.withValues(alpha: 0.10),
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: clamped,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              gradient: const LinearGradient(
                colors: [AppColors.maroon, DonationPalette.progressEnd],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Badge kecil untuk status atau label MITRA.
class DonationBadge extends StatelessWidget {
  final String text;
  final Color backgroundColor;
  final Color textColor;

  const DonationBadge({
    super.key,
    required this.text,
    this.backgroundColor = AppColors.grey100,
    this.textColor = AppColors.inkSoft,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: textColor,
        ),
      ),
    );
  }
}

/// Banner notifikasi di atas halaman
class DonationBanner extends StatelessWidget {
  final String message;
  final bool isError;
  final VoidCallback? onDismiss;

  const DonationBanner({
    super.key,
    required this.message,
    this.isError = false,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isError ? DonationPalette.dangerBg : DonationPalette.cardPanel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isError
              ? DonationPalette.dangerRed.withValues(alpha: 0.25)
              : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            size: 18,
            color: isError ? DonationPalette.dangerRed : AppColors.maroon,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: isError ? DonationPalette.dangerRed : AppColors.ink,
              ),
            ),
          ),
          if (onDismiss != null)
            GestureDetector(
              onTap: onDismiss,
              child: const Icon(
                Icons.close,
                size: 16,
                color: AppColors.inkMuted,
              ),
            ),
        ],
      ),
    );
  }
}

/// Dialog konfirmasi modal
Future<bool> showDonationConfirmDialog({
  required BuildContext context,
  required String title,
  String? message,
  String cancelLabel = 'Batal',
  String confirmLabel = 'OK',
  bool isDestructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.32),
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
      ),
      content: message != null
          ? Text(
              message,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.inkSoft,
                height: 1.4,
              ),
            )
          : null,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(
            cancelLabel,
            style: const TextStyle(
              color: AppColors.inkMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(
            confirmLabel,
            style: TextStyle(
              color: isDestructive
                  ? DonationPalette.dangerRed
                  : DonationPalette.dialogBlue,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Kartu item kebutuhan donasi
class KebutuhanCard extends StatelessWidget {
  final Kebutuhan item;
  final String actionLabel;
  final VoidCallback onAction;

  const KebutuhanCard({
    super.key,
    required this.item,
    this.actionLabel = 'Donasikan barang',
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final descParts = <String>[
      'Butuh: ${item.namaBarang}',
      if (item.ukuranLabel.isNotEmpty) 'ukuran ${item.ukuranLabel}',
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.namaLembaga,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            descParts.join(', '),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: AppColors.ink,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          DonationProgressBar(percent: item.persen),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${item.terpenuhi} / ${item.jumlah} terpenuhi'
                  '${item.tenggat != null ? ' · tenggat ${formatShortDate(item.tenggat!)}' : ''}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.inkSoft,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              DonationPillButton(
                label: actionLabel,
                height: 36,
                onPressed: onAction,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Tampilan state kosong yang konsisten di seluruh halaman donasi.
class DonationEmptyView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const DonationEmptyView({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: const BoxDecoration(
                color: AppColors.grey100,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 44, color: AppColors.maroon),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.inkMuted,
                height: 1.4,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              DonationPillButton(label: actionLabel!, onPressed: onAction),
            ],
          ],
        ),
      ),
    );
  }
}

/// Drawer navigasi bersama Modul Donasi & Modul lain (hanya dipakai saat standalone root).
class DonationDrawer extends StatelessWidget {
  const DonationDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Drawer(
      backgroundColor: AppColors.paper,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: AppColors.maroon),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'Sayangin Mobile',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Bantu sesama, jaga bumi',
                  style: TextStyle(fontSize: 13, color: Colors.white70),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(
              Icons.volunteer_activism,
              color: AppColors.maroon,
            ),
            title: const Text(
              'Donasi',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.maroon,
              ),
            ),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const DonationPage()),
              );
            },
          ),
          if (!auth.isLembaga) ...[
            const Divider(color: AppColors.border),
            ListTile(
              leading: const Icon(Icons.eco_outlined, color: AppColors.inkSoft),
              title: const Text(
                'Modul Dampak',
                style: TextStyle(color: AppColors.ink),
              ),
              subtitle: const Text(
                'Poin, tantangan & peringkat',
                style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ImpactDashboardPage(),
                  ),
                );
              },
            ),
          ],
          if (auth.isLoggedIn) ...[
            const Divider(color: AppColors.border),
            ListTile(
              leading: const Icon(Icons.person_outline, color: AppColors.ink),
              title: const Text(
                'Profil',
                style: TextStyle(color: AppColors.ink),
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfilePage()),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
