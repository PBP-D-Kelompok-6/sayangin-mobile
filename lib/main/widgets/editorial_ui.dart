// Komponen UI editorial bersama untuk Beranda Personal & Lembaga Mitra.
// Selaras dengan tokens.css, components.css, umum.css, menu.html, dan footer.html di web Sayangin.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../shared/api_config.dart';
import '../../shared/app_colors.dart';

/// Palet tambahan khusus tampilan editorial (mengikuti tokens.css).
class EditorialPalette {
  static const photoBg = Color(0xFFF3F1EF);
  static const borderStrong = Color(0x401A1210);
  static const maroonGlow = Color(0xFF7A1E2A);
  static const nightFooter = Color(0xFF1E1411);
  static const onDark = Color(0xFFF4EEEB);
  static const onDarkMuted = Color(0xFFCFC3BE);
  static const impactDivider = Color(0xFFB9A49C);
}

TextStyle editorialSerif({
  double size = 28,
  FontStyle fontStyle = FontStyle.normal,
  Color color = AppColors.ink,
  double height = 1.08,
  double letterSpacing = -0.3,
  FontWeight fontWeight = FontWeight.w400,
}) {
  return GoogleFonts.instrumentSerif(
    fontSize: size,
    fontStyle: fontStyle,
    fontWeight: fontWeight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

TextStyle editorialSans({
  double size = 14,
  FontWeight fontWeight = FontWeight.w400,
  Color color = AppColors.ink,
  double height = 1.45,
  double letterSpacing = 0,
}) {
  return GoogleFonts.interTight(
    fontSize: size,
    fontWeight: fontWeight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

TextStyle editorialMono({
  double size = 11,
  Color color = AppColors.inkMuted,
  double letterSpacing = 1.4,
  FontWeight fontWeight = FontWeight.w400,
  double height = 1.35,
}) {
  return GoogleFonts.ibmPlexMono(
    fontSize: size,
    fontWeight: fontWeight,
    color: color,
    letterSpacing: letterSpacing,
    height: height,
  );
}

class EditorialEyebrow extends StatelessWidget {
  final String text;
  final bool onDark;
  final TextAlign? textAlign;

  const EditorialEyebrow(
    this.text, {
    super.key,
    this.onDark = false,
    this.textAlign,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      textAlign: textAlign,
      style: editorialMono(
        size: 11,
        letterSpacing: 1.54,
        color: onDark ? EditorialPalette.onDarkMuted : AppColors.inkMuted,
      ),
    );
  }
}

enum ChromeStyle { heroWordmark, impactNumber, footerWordmark }

class ChromeText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final ChromeStyle chromeStyle;
  final TextAlign textAlign;

  const ChromeText(
    this.text, {
    super.key,
    required this.style,
    required this.chromeStyle,
    this.textAlign = TextAlign.center,
  });

  LinearGradient get _gradient {
    switch (chromeStyle) {
      case ChromeStyle.heroWordmark:
        return const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          stops: [0.0, 0.22, 0.45, 0.62, 0.84, 1.0],
          colors: [
            Color(0xFFF4EFEC),
            Color(0xFFA8998F),
            Color(0xFFFFFFFF),
            Color(0xFF9A8A84),
            Color(0xFFE8E0DC),
            Color(0xFFBBA9A2),
          ],
        );
      case ChromeStyle.impactNumber:
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.0, 0.18, 0.34, 0.50, 0.66, 0.82, 1.0],
          colors: [
            Color(0xFF2A1512),
            Color(0xFF6B1420),
            Color(0xFFD9C6BE),
            Color(0xFF7A2A33),
            Color(0xFF2B1A16),
            Color(0xFFA88A82),
            Color(0xFF3A201B),
          ],
        );
      case ChromeStyle.footerWordmark:
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.45, 1.0],
          colors: [Color(0xFFF4EFEC), Color(0xFFA8998F), Color(0xFF4A2E28)],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => _gradient.createShader(
        Rect.fromLTWH(0, 0, bounds.width, bounds.height),
      ),
      child: Text(
        text,
        textAlign: textAlign,
        style: style.copyWith(color: Colors.white),
      ),
    );
  }
}

/// Tombol pil perak metalik (.btn--primary di components.css).
class EditorialPrimaryPill extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final double height;
  final bool expand;

  const EditorialPrimaryPill({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 48,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    final child = Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      child: Ink(
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.0, 0.16, 0.52, 0.88, 1.0],
            colors: [
              Color(0xFFFFFFFF),
              Color(0xFFF3F4F5),
              Color(0xFFE4E6E8),
              Color(0xFFD9DBDE),
              Color(0xFFEEEFF1),
            ],
          ),
          border: Border.all(color: const Color(0x24000000)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1F000000),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Center(
              widthFactor: expand ? null : 1,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: editorialSans(
                  size: height >= 46 ? 15 : 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: child) : child;
  }
}

/// Tombol pil gelap (.btn--dark di components.css).
class EditorialDarkPill extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final double height;
  final bool expand;

  const EditorialDarkPill({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 40,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    final child = Material(
      color: AppColors.ink,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onPressed,
        child: SizedBox(
          height: height,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Center(
              widthFactor: expand ? null : 1,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: editorialSans(
                  size: height >= 46 ? 15 : 13.5,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: child) : child;
  }
}

/// Tombol pil outline (.btn--outline di components.css).
class EditorialOutlinePill extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final double height;
  final bool expand;

  const EditorialOutlinePill({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 40,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    final child = Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      child: Ink(
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: EditorialPalette.borderStrong),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Center(
              widthFactor: expand ? null : 1,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: editorialSans(
                  size: height >= 46 ? 15 : 13.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: child) : child;
  }
}

/// Tombol pil ghost di atas latar gelap (.hero__ghost / .btn--on-dark).
class EditorialGhostDarkPill extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final double height;
  final bool expand;

  const EditorialGhostDarkPill({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 48,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    final child = Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      child: Ink(
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0x66FFFFFF)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Center(
              widthFactor: expand ? null : 1,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: editorialSans(
                  size: height >= 46 ? 15 : 14,
                  fontWeight: FontWeight.w500,
                  color: EditorialPalette.onDark,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: child) : child;
  }
}

/// Panel gelap dengan pendar marun & cokelat (.band / .dark-panel di umum.css).
class DarkGlowContainer extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color baseColor;

  const DarkGlowContainer({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 44),
    this.baseColor = AppColors.night,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: baseColor,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.7, -0.7),
                  radius: 1.15,
                  colors: [
                    EditorialPalette.maroonGlow.withValues(alpha: 0.52),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.75, 0.75),
                  radius: 1.15,
                  colors: [
                    const Color(0xFF4E2E26).withValues(alpha: 0.65),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// Logo resmi Sayangin dari asset lokal (`sayangin-logo-terang.png` di latar
/// gelap, `sayangin-logo-gelap.png` di latar terang).
class SayanginBrandLogo extends StatelessWidget {
  final bool onDark;
  final double height;

  const SayanginBrandLogo({super.key, this.onDark = true, this.height = 28});

  @override
  Widget build(BuildContext context) {
    final assetPath = onDark
        ? 'assets/images/sayangin-logo-terang.png'
        : 'assets/images/sayangin-logo-gelap.png';
    return Image.asset(
      assetPath,
      height: height,
      fit: BoxFit.contain,
      semanticLabel: 'sayangin',
      errorBuilder: (context, error, stackTrace) => Text(
        'sayangin',
        style: editorialSerif(
          size: height * 0.85,
          color: onDark ? EditorialPalette.onDark : AppColors.ink,
          letterSpacing: -0.2,
        ),
      ),
    );
  }
}

/// Memuat gambar statis dari server web Sayangin (`$baseUrl/static/img/<file>`)
/// dengan fallback bersih bila offline atau saat widget test.
class EditorialStaticImage extends StatelessWidget {
  final String fileName;
  final BoxFit fit;
  final Alignment alignment;
  final Widget? fallback;

  const EditorialStaticImage(
    this.fileName, {
    super.key,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    return Image.network(
      '$baseUrl/static/img/$fileName',
      fit: fit,
      alignment: alignment,
      errorBuilder: (context, error, stackTrace) {
        return fallback ?? const SizedBox.shrink();
      },
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded || frame != null) return child;
        return fallback ?? const SizedBox.shrink();
      },
    );
  }
}

/// Baris menu bernomor editorial (.menu__row di menu.html & umum.css).
class EditorialMenuRow extends StatelessWidget {
  final String number;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool showTopBorder;
  final bool accentTitle;

  const EditorialMenuRow({
    super.key,
    required this.number,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.showTopBorder = false,
    this.accentTitle = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          border: Border(
            top: showTopBorder
                ? const BorderSide(color: AppColors.border)
                : BorderSide.none,
            bottom: const BorderSide(color: AppColors.border),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 30,
              child: Text(
                number,
                style: editorialMono(size: 11, color: AppColors.inkMuted),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: editorialSerif(
                      size: 26,
                      color: accentTitle ? AppColors.maroon : AppColors.ink,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: editorialSans(
                      size: 13,
                      color: AppColors.inkMuted,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '→',
              style: editorialSans(size: 18, color: AppColors.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kelompok tautan di footer editorial (.site-footer).
class EditorialFooterGroup {
  final String title;
  final List<({String label, VoidCallback onTap})> links;

  const EditorialFooterGroup({required this.title, required this.links});
}

/// Footer gelap dengan wordmark chrome Sayangin (templates/includes/footer.html).
class EditorialFooter extends StatelessWidget {
  final String? headlineEyebrow;
  final String? ctaLabel;
  final VoidCallback? onCtaPressed;
  final List<EditorialFooterGroup> groups;

  const EditorialFooter({
    super.key,
    this.headlineEyebrow,
    this.ctaLabel,
    this.onCtaPressed,
    required this.groups,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: EditorialPalette.nightFooter,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.75, 0.9),
                  radius: 1.2,
                  colors: [
                    EditorialPalette.maroonGlow.withValues(alpha: 0.42),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 36, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (headlineEyebrow != null &&
                    ctaLabel != null &&
                    onCtaPressed != null) ...[
                  EditorialEyebrow(headlineEyebrow!, onDark: true),
                  const SizedBox(height: 12),
                  EditorialPrimaryPill(
                    label: ctaLabel!,
                    height: 42,
                    onPressed: onCtaPressed!,
                  ),
                  const SizedBox(height: 28),
                ],
                Wrap(
                  spacing: 32,
                  runSpacing: 22,
                  children: [
                    for (final group in groups)
                      SizedBox(
                        width: 136,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            EditorialEyebrow(group.title, onDark: true),
                            const SizedBox(height: 10),
                            for (final link in group.links)
                              InkWell(
                                onTap: link.onTap,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 5,
                                  ),
                                  child: Text(
                                    link.label,
                                    style: editorialSans(
                                      size: 13.5,
                                      color: EditorialPalette.onDarkMuted,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 28),
                const Divider(color: Color(0x1FFFFFFF), height: 1),
                const SizedBox(height: 14),
                Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: ChromeText(
                      'Sayangin',
                      chromeStyle: ChromeStyle.footerWordmark,
                      style: editorialSerif(
                        size: 92,
                        height: 0.9,
                        letterSpacing: -2.2,
                      ),
                    ),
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
