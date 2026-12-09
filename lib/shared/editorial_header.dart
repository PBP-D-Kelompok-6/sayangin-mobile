// Header (AppBar) editorial & tombol lingkaran akun bersama seluruh modul Sayangin.
// Mengikuti gaya Lemari & Marketplace (Instrument Serif + aksen italic marun,
// tinggi 64px, latar paper #FAFAF8, garis bawah tipis, dan lingkaran akun seragam).
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../auth/auth_provider.dart';
import '../auth/screens/login_page.dart';
import '../profile/screens/profile_page.dart';
import 'app_colors.dart';

/// Judul AppBar editorial: teks utama dalam Instrument Serif (#1A1210),
/// diikuti aksen miring marun (#6B1420), otomatis mengecil di layar sempit.
class EditorialHeaderTitle extends StatelessWidget {
  final String text;
  final String accent;
  final double size;
  final bool space;

  const EditorialHeaderTitle(
    this.text, {
    super.key,
    this.accent = '',
    this.size = 30,
    this.space = true,
  });

  @override
  Widget build(BuildContext context) {
    final baseStyle = GoogleFonts.instrumentSerif(
      fontSize: size,
      height: 1.1,
      color: AppColors.ink,
    );

    if (accent.isEmpty) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(text, style: baseStyle),
      );
    }

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: space ? '$text ' : text, style: baseStyle),
            TextSpan(
              text: accent,
              style: baseStyle.copyWith(
                fontStyle: FontStyle.italic,
                color: AppColors.maroon,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lingkaran avatar akun standar Sayangin (diameter 32px dengan cincin tipis).
/// Dipakai seragam di Beranda, Lemari, Marketplace, Donasi, Dampak, dan Profil.
class EditorialAccountAvatar extends StatelessWidget {
  final String? initials;
  final bool onDark;

  const EditorialAccountAvatar({super.key, this.initials, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    final text = initials?.trim() ?? '';
    if (text.isEmpty) {
      return Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: onDark
              ? Colors.white.withValues(alpha: 0.14)
              : AppColors.grey100,
          border: Border.all(
            color: onDark
                ? Colors.white.withValues(alpha: 0.45)
                : AppColors.border,
          ),
        ),
        child: Icon(
          Icons.person_outline,
          size: 17,
          color: onDark ? const Color(0xFFF4EEEB) : AppColors.inkSoft,
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: onDark
              ? Colors.white.withValues(alpha: 0.55)
              : AppColors.border,
        ),
      ),
      child: CircleAvatar(
        radius: 13,
        backgroundColor: AppColors.maroon,
        foregroundColor: Colors.white,
        child: Text(
          text,
          style: GoogleFonts.interTight(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

/// Tombol lingkaran akun untuk pojok kanan atas setiap AppBar.
/// Otomatis menampilkan inisial pengguna (buka Profil) atau ikon tamu (buka Masuk).
class EditorialHeaderAccountButton extends StatelessWidget {
  final bool onDark;
  final bool navigateToProfile;
  final double rightPadding;
  final VoidCallback? onTap;

  const EditorialHeaderAccountButton({
    super.key,
    this.onDark = false,
    this.navigateToProfile = true,
    this.rightPadding = 14,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    AuthProvider? auth;
    try {
      auth = Provider.of<AuthProvider>(context, listen: true);
    } on ProviderNotFoundException {
      auth = null;
    }
    final user = auth?.isLoggedIn == true ? auth?.user : null;

    final VoidCallback? handler =
        onTap ??
        (user != null
            ? (navigateToProfile
                  ? () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ProfilePage()),
                      );
                    }
                  : null)
            : () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginPage()),
                );
              });

    final button = Tooltip(
      message: user != null ? 'Lihat Profil' : 'Masuk',
      child: InkWell(
        onTap: handler,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 36,
          height: 36,
          child: Center(
            child: EditorialAccountAvatar(
              initials: user?.initials,
              onDark: onDark,
            ),
          ),
        ),
      ),
    );

    if (rightPadding <= 0) return button;
    return Padding(
      padding: EdgeInsets.only(right: rightPadding),
      child: button,
    );
  }
}

/// AppBar standar editorial Sayangin yang selaras dengan Lemari & Marketplace.
PreferredSizeWidget buildEditorialAppBar({
  String title = '',
  String accent = '',
  double titleSize = 30,
  bool space = true,
  Widget? titleWidget,
  Widget? leading,
  bool automaticallyImplyLeading = true,
  List<Widget>? actions,
  PreferredSizeWidget? bottom,
}) {
  return AppBar(
    automaticallyImplyLeading: automaticallyImplyLeading,
    leading: leading,
    toolbarHeight: 64,
    titleSpacing: 16,
    centerTitle: false,
    backgroundColor: AppColors.paper,
    surfaceTintColor: Colors.transparent,
    foregroundColor: AppColors.ink,
    iconTheme: const IconThemeData(color: AppColors.ink),
    elevation: 0,
    scrolledUnderElevation: 0,
    shape: bottom == null
        ? const Border(bottom: BorderSide(color: AppColors.border))
        : null,
    title:
        titleWidget ??
        EditorialHeaderTitle(
          title,
          accent: accent,
          size: titleSize,
          space: space,
        ),
    actions: actions,
    bottom: bottom,
  );
}
