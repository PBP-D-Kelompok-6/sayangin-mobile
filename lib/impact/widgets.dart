// Komponen dan token visual bersama Modul Dampak.
// Warna, bentuk tombol pil, dan gaya editorial mengikuti tokens.css & Figma (05 · Dampak Sosial).
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../auth/auth_provider.dart';
import '../profile/screens/profile_page.dart';
import '../shared/app_colors.dart';
import 'impact_api.dart';
import 'models.dart';

export '../shared/app_colors.dart';

class ImpactColors {
  static const ink = AppColors.ink;
  static const inkSoft = AppColors.inkSoft;
  static const inkMuted = AppColors.inkMuted;
  static const maroon = AppColors.maroon;
  static const maroonGlow = Color(0xFF7A1E2A);
  static const maroonSoft = Color(0xFFF3C9CF);
  static const night = AppColors.night;
  static const paper = AppColors.paper;
  static const white = Color(0xFFFFFFFF);
  static const grey50 = Color(0xFFF6F5F3);
  static const grey100 = AppColors.grey100;
  static const grey150 = Color(0xFFEFEDEB);
  static const grey200 = Color(0xFFD9D5D2);
  static const border = AppColors.border;
  static const borderStrong = Color(0x401A1210);
  static const inputBorder = Color(0x2E1A1210);

  static const silverGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.3, 0.62, 0.85, 1.0],
    colors: [
      Color(0xFFFFFFFF),
      Color(0xFFF3F4F5),
      Color(0xFFE4E6E8),
      Color(0xFFD9DBDE),
      Color(0xFFEEEFF1),
    ],
  );
}

const _monthsId = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String formatDate(DateTime date) =>
    '${date.day} ${_monthsId[date.month - 1]} ${date.year}';

String formatDateRange(DateTime start, DateTime end) {
  if (start.year == end.year) {
    return '${start.day} ${_monthsId[start.month - 1]} – ${formatDate(end)}';
  }
  return '${formatDate(start)} – ${formatDate(end)}';
}

TextStyle impactSerif({
  double fontSize = 24,
  FontWeight fontWeight = FontWeight.w400,
  FontStyle fontStyle = FontStyle.normal,
  Color color = ImpactColors.ink,
  double height = 1.12,
}) {
  return GoogleFonts.instrumentSerif(
    fontSize: fontSize,
    fontWeight: fontWeight,
    fontStyle: fontStyle,
    color: color,
    height: height,
  );
}

TextStyle impactMono({
  double fontSize = 12,
  FontWeight fontWeight = FontWeight.w500,
  Color color = ImpactColors.inkMuted,
  double letterSpacing = 0.2,
}) {
  return GoogleFonts.ibmPlexMono(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    letterSpacing: letterSpacing,
  );
}

/// Tema khusus halaman Modul Dampak: memakai Inter Tight untuk body/UI
/// sesuai tokens.css di web & desain Figma, tanpa mengubah modul lain.
ThemeData impactTheme(BuildContext context) {
  final base = Theme.of(context);
  return base.copyWith(
    scaffoldBackgroundColor: ImpactColors.paper,
    textTheme: base.textTheme.apply(
      fontFamily: GoogleFonts.interTight().fontFamily,
      bodyColor: ImpactColors.ink,
      displayColor: ImpactColors.ink,
    ),
  );
}

class ImpactEyebrow extends StatelessWidget {
  final String text;
  final Color color;

  const ImpactEyebrow(
    this.text, {
    super.key,
    this.color = ImpactColors.inkMuted,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: GoogleFonts.ibmPlexMono(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.4,
        color: color,
      ),
    );
  }
}

/// Judul editorial dengan bagian akhir miring berwarna maroon (seperti "Dampak kecil, nyata.").
class ImpactHeading extends StatelessWidget {
  final String leading;
  final String emphasis;
  final String trailing;
  final double fontSize;
  final Color color;
  final Color emphasisColor;

  const ImpactHeading({
    super.key,
    required this.leading,
    this.emphasis = '',
    this.trailing = '',
    this.fontSize = 28,
    this.color = ImpactColors.ink,
    this.emphasisColor = ImpactColors.maroon,
  });

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: impactSerif(fontSize: fontSize, color: color),
        children: [
          TextSpan(text: leading),
          if (emphasis.isNotEmpty)
            TextSpan(
              text: emphasis,
              style: impactSerif(
                fontSize: fontSize,
                fontStyle: FontStyle.italic,
                color: emphasisColor,
              ),
            ),
          if (trailing.isNotEmpty) TextSpan(text: trailing),
        ],
      ),
    );
  }
}

class ImpactBreadcrumb extends StatelessWidget {
  final String parent;
  final String current;
  final VoidCallback? onParentTap;

  const ImpactBreadcrumb({
    super.key,
    required this.parent,
    required this.current,
    this.onParentTap,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      children: [
        GestureDetector(
          onTap: onParentTap ?? () => Navigator.maybePop(context),
          child: Text(
            parent,
            style: const TextStyle(
              fontSize: 13,
              color: ImpactColors.inkMuted,
              decoration: TextDecoration.underline,
              decorationColor: ImpactColors.inkMuted,
            ),
          ),
        ),
        const Text(
          '/',
          style: TextStyle(fontSize: 13, color: ImpactColors.inkMuted),
        ),
        Text(
          current,
          style: const TextStyle(fontSize: 13, color: ImpactColors.ink),
        ),
      ],
    );
  }
}

class ImpactAvatar extends StatelessWidget {
  final double size;
  final String? initials;

  const ImpactAvatar({super.key, this.size = 34, this.initials});

  @override
  Widget build(BuildContext context) {
    final text = initials?.trim() ?? '';
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: text.isNotEmpty ? ImpactColors.maroon : null,
        gradient: text.isNotEmpty
            ? null
            : const SweepGradient(
                colors: [
                  Color(0xFF3A221C),
                  Color(0xFFD8C6BF),
                  Color(0xFF7A1E2A),
                  Color(0xFFF4ECE8),
                  Color(0xFF4E2E26),
                  Color(0xFFB7A39B),
                  Color(0xFF3A221C),
                ],
              ),
      ),
      child: text.isNotEmpty
          ? Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: ImpactColors.white,
              ),
            )
          : null,
    );
  }
}

PreferredSizeWidget buildImpactAppBar(
  BuildContext context, {
  required String title,
  bool showAvatar = true,
}) {
  AuthProvider? auth;
  try {
    auth = Provider.of<AuthProvider>(context, listen: false);
  } on ProviderNotFoundException {
    auth = null;
  }
  final user = auth?.isLoggedIn == true ? auth?.user : null;

  return AppBar(
    backgroundColor: ImpactColors.paper,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    titleSpacing: 16,
    shape: const Border(bottom: BorderSide(color: ImpactColors.border)),
    title: Text(title, style: impactSerif(fontSize: 26)),
    actions: [
      if (showAvatar)
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: user != null
              ? IconButton(
                  tooltip: 'Lihat Profil',
                  padding: EdgeInsets.zero,
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ProfilePage()),
                    );
                  },
                  icon: ImpactAvatar(initials: user.initials),
                )
              : const Padding(
                  padding: EdgeInsets.only(right: 4),
                  child: ImpactAvatar(),
                ),
        ),
    ],
  );
}

class ImpactCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Gradient? gradient;
  final BorderSide? borderSide;
  final double radius;

  const ImpactCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = ImpactColors.white,
    this.gradient,
    this.borderSide,
    this.radius = 14,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? color : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
        border: Border.fromBorderSide(
          borderSide ?? const BorderSide(color: ImpactColors.border),
        ),
      ),
      child: child,
    );
  }
}

class ImpactDashedCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color color;
  final Color strokeColor;

  const ImpactDashedCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = 12,
    this.color = ImpactColors.white,
    this.strokeColor = ImpactColors.borderStrong,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedBorderPainter(radius: radius, color: strokeColor),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: child,
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final double radius;
  final Color color;

  const _DashedBorderPainter({required this.radius, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );

    const dashWidth = 5.0;
    const dashSpace = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dashWidth)
            .clamp(0.0, metric.length)
            .toDouble();
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.color != color;
}

class ImpactProgressBar extends StatelessWidget {
  final double value;
  final Color color;
  final Color backgroundColor;

  const ImpactProgressBar({
    super.key,
    required this.value,
    this.color = ImpactColors.maroon,
    this.backgroundColor = ImpactColors.grey100,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: 6,
        color: color,
        backgroundColor: backgroundColor,
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  final String text;
  final bool active;

  const StatusPill(this.text, {super.key, this.active = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: active ? ImpactColors.ink : ImpactColors.grey100,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: active ? ImpactColors.white : ImpactColors.inkSoft,
        ),
      ),
    );
  }
}

class SilverPillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool expand;
  final bool loading;
  final double height;

  const SilverPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.expand = false,
    this.loading = false,
    this.height = 44,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(999),
          child: Ink(
            width: expand ? double.infinity : null,
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              gradient: ImpactColors.silverGradient,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0x24000000)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Center(
              widthFactor: expand ? null : 1,
              child: loading
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: ImpactColors.ink,
                      ),
                    )
                  : Text(
                      label,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: ImpactColors.ink,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

ButtonStyle impactOutlinePillStyle({
  Color foreground = ImpactColors.ink,
  Color border = ImpactColors.borderStrong,
  double height = 38,
}) {
  return OutlinedButton.styleFrom(
    foregroundColor: foreground,
    side: BorderSide(color: border),
    shape: const StadiumBorder(),
    minimumSize: Size(0, height),
    padding: const EdgeInsets.symmetric(horizontal: 16),
    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
  );
}

ButtonStyle impactDarkPillStyle({double height = 42}) {
  return FilledButton.styleFrom(
    backgroundColor: ImpactColors.ink,
    foregroundColor: ImpactColors.white,
    shape: const StadiumBorder(),
    minimumSize: Size(0, height),
    padding: const EdgeInsets.symmetric(horizontal: 18),
    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
  );
}

// Pilihan periode "Bulan ini" / "Sepanjang waktu"; dipakai dashboard & peringkat.
class PeriodToggle extends StatelessWidget {
  final String period;
  final ValueChanged<String> onChanged;

  const PeriodToggle({
    super.key,
    required this.period,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _PeriodChip(
          label: 'Bulan ini',
          selected: period == 'bulan',
          onTap: () => onChanged('bulan'),
        ),
        _PeriodChip(
          label: 'Sepanjang waktu',
          selected: period == 'semua',
          onTap: () => onChanged('semua'),
        ),
      ],
    );
  }
}

class _PeriodChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PeriodChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? ImpactColors.ink : ImpactColors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? ImpactColors.ink : ImpactColors.inputBorder,
          ),
        ),
        child: Center(
          widthFactor: 1,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: selected ? ImpactColors.white : ImpactColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;

  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

// Kartu tantangan versi daftar dengan tombol Ubah & Hapus langsung (sesuai Figma).
class ChallengeCard extends StatelessWidget {
  final Challenge challenge;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final Widget? trailing;

  const ChallengeCard({
    super.key,
    required this.challenge,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final finished = challenge.remaining == 0;
    final statusLabel = !challenge.isRunning
        ? 'Berakhir'
        : (finished ? 'Selesai' : 'Berjalan');
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: ImpactCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StatusPill(
                    statusLabel,
                    active: challenge.isRunning && !finished,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      challenge.kindLabel,
                      style: impactMono(
                        fontSize: 12,
                        color: ImpactColors.inkMuted,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ?trailing,
                ],
              ),
              const SizedBox(height: 10),
              Text(challenge.title, style: impactSerif(fontSize: 22)),
              const SizedBox(height: 10),
              ImpactProgressBar(value: challenge.percent / 100),
              const SizedBox(height: 8),
              Text(
                '${challenge.done} / ${challenge.target} · ${formatDateRange(challenge.startDate, challenge.endDate)}',
                style: const TextStyle(
                  fontSize: 13,
                  color: ImpactColors.inkSoft,
                ),
              ),
              if (onEdit != null || onDelete != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (onEdit != null)
                      OutlinedButton(
                        onPressed: onEdit,
                        style: impactOutlinePillStyle(height: 36),
                        child: const Text('Ubah'),
                      ),
                    if (onEdit != null && onDelete != null)
                      const SizedBox(width: 8),
                    if (onDelete != null)
                      OutlinedButton(
                        onPressed: onDelete,
                        style: impactOutlinePillStyle(
                          foreground: ImpactColors.maroon,
                          border: const Color(0x596B1420),
                          height: 36,
                        ),
                        child: const Text('Hapus'),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// Baris papan peringkat; baris milik sendiri diberi latar & tulisan "(kamu)".
class LeaderTile extends StatelessWidget {
  final LeaderRow row;
  final bool isMeOverride;

  const LeaderTile(this.row, {super.key, this.isMeOverride = false});

  @override
  Widget build(BuildContext context) {
    final isMe = row.isMe || isMeOverride;
    final isFirst = row.rank == 1;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: isMe ? ImpactColors.grey50 : null,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isFirst ? ImpactColors.maroon : ImpactColors.grey100,
            ),
            child: Center(
              child: Text(
                '${row.rank}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isFirst ? ImpactColors.white : ImpactColors.ink,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isMe ? '@${row.username} (kamu)' : '@${row.username}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: isMe ? FontWeight.w600 : FontWeight.w400,
                color: ImpactColors.ink,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${row.points} poin',
            style: impactMono(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: ImpactColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

void showImpactToast(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: ImpactColors.night,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      content: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0x26FFFFFF),
            ),
            child: const Icon(Icons.check, size: 15, color: ImpactColors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFFF4EEEB),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => messenger.hideCurrentSnackBar(),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFF4EEEB),
              side: const BorderSide(color: Color(0x59FFFFFF)),
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              minimumSize: const Size(0, 30),
            ),
            child: const Text('Tutup', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    ),
  );
}

// Tampilan error netral yang dipakai lintas modul (Profil, Alamat, dll.).
class ErrorView extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;
  final Widget? action;

  const ErrorView({
    super.key,
    required this.error,
    required this.onRetry,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 48,
              color: ImpactColors.inkMuted,
            ),
            const SizedBox(height: 12),
            Text('$error', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
            if (action != null) ...[const SizedBox(height: 8), action!],
          ],
        ),
      ),
    );
  }
}

// Tampilan error khusus Modul Dampak (kartu Figma + pesan ramah untuk error non-API).
class ImpactErrorView extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;
  final Widget? action;

  const ImpactErrorView({
    super.key,
    required this.error,
    required this.onRetry,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final message = error is ImpactApiException
        ? (error as ImpactApiException).message
        : 'Gagal memuat data. Periksa koneksi internetmu lalu coba lagi.';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ImpactCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                size: 42,
                color: ImpactColors.maroon,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: ImpactColors.inkSoft),
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: onRetry,
                style: impactOutlinePillStyle(),
                child: const Text('Coba lagi'),
              ),
              if (action != null) ...[const SizedBox(height: 10), action!],
            ],
          ),
        ),
      ),
    );
  }
}
