// Gaya visual Lemari Digital sesuai desain Figma ("03 · Lemari Digital — Daffa", bagian Mobile App)
// dan static/css/tokens.css di web: Instrument Serif (judul), Inter Tight (teks), IBM Plex Mono (label kecil).
// Tema ini hanya dipakai halaman-halaman Lemari, supaya modul lain tidak ikut berubah.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class LemariColors {
  static const ink = Color(0xFF1A1210); // text/ink
  static const soft = Color(0xFF4A3F3B); // text/soft
  static const muted = Color(0xFF6E625E); // text/muted
  static const maroon = Color(0xFF6B1420); // accent/maroon
  static const page = Color(0xFFFAFAF8); // bg/page
  static const surface = Colors.white; // bg/surface
  static const tile = Color(0xFFF1F0EE); // latar foto barang
  static const borderStrong = Color(0x401A1210); // border/strong
  static const border = Color(0x1F1A1210);
  static const dashed = Color(0x666B1420); // garis putus-putus kotak foto
  static const night = Color(0xFF120B09);
}

// Judul serif, mis. "Lemari" + kata miring merah marun "kamu"
TextStyle serif(
  double size, {
  bool italic = false,
  Color color = LemariColors.ink,
}) => GoogleFonts.instrumentSerif(
  fontSize: size,
  height: 1.1,
  fontStyle: italic ? FontStyle.italic : FontStyle.normal,
  color: color,
);

// Label kecil huruf kapital, mis. "LEMARI DIGITAL · 6 BARANG"
TextStyle mono(double size, {Color color = LemariColors.muted}) =>
    GoogleFonts.ibmPlexMono(
      fontSize: size,
      letterSpacing: 1.6,
      color: color,
      height: 1.5,
    );

TextStyle sans(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = LemariColors.ink,
  double? height,
}) => GoogleFonts.interTight(
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: height,
);

// Tema khusus halaman Lemari (dibungkus di tiap halaman dengan Theme(...))
ThemeData lemariTheme(BuildContext context) {
  final base = Theme.of(context);
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
  return base.copyWith(
    scaffoldBackgroundColor: LemariColors.page,
    // GoogleFonts.interTight() juga memuat font-nya; nama family-nya dipakai untuk semua teks di halaman Lemari
    textTheme: base.textTheme.apply(
      fontFamily: GoogleFonts.interTight().fontFamily,
      bodyColor: LemariColors.ink,
      displayColor: LemariColors.ink,
    ),
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: LemariColors.page,
      surfaceTintColor: Colors.transparent,
      foregroundColor: LemariColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: sans(16, weight: FontWeight.w600),
      shape: const Border(bottom: BorderSide(color: LemariColors.border)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: LemariColors.surface,
      hoverColor: const Color(0x05000000),
      hintStyle: sans(15, color: LemariColors.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: border(LemariColors.borderStrong),
      enabledBorder: border(LemariColors.borderStrong),
      focusedBorder: border(LemariColors.ink, 1.4),
      errorBorder: border(LemariColors.maroon),
      focusedErrorBorder: border(LemariColors.maroon, 1.4),
      errorStyle: sans(12, color: LemariColors.maroon),
    ),
    colorScheme: base.colorScheme.copyWith(
      error: LemariColors.maroon,
      primary: LemariColors.ink,
    ),
  );
}

// "Lemari kamu", "Tambah barang", "Jual barang ini": kata terakhir miring merah marun
class SerifTitle extends StatelessWidget {
  final String text;
  final String accent;
  final double size;

  const SerifTitle(this.text, this.accent, {super.key, this.size = 30});

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '$text ', style: serif(size)),
          TextSpan(
            text: accent,
            style: serif(size, italic: true, color: LemariColors.maroon),
          ),
        ],
      ),
    );
  }
}

class Eyebrow extends StatelessWidget {
  final String text;

  const Eyebrow(this.text, {super.key});

  @override
  Widget build(BuildContext context) =>
      Text(text.toUpperCase(), style: mono(11));
}

// Label isian: "Nama barang (wajib)"
class FieldLabel extends StatelessWidget {
  final String text;
  final bool required;

  const FieldLabel(this.text, {super.key, this.required = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: text,
              style: sans(14, weight: FontWeight.w600),
            ),
            if (required)
              TextSpan(
                text: ' (wajib)',
                style: sans(
                  14,
                  weight: FontWeight.w600,
                  color: LemariColors.muted,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class FieldHint extends StatelessWidget {
  final String text;
  final Color color;

  const FieldHint(this.text, {super.key, this.color = LemariColors.soft});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Text(text, style: sans(12, color: color)),
  );
}

enum PillStyle { glossy, outline, dark, outlineOnDark }

// Tombol kapsul seperti di desain: glossy (utama), outline, dark (terpilih), outlineOnDark (di kartu gelap)
class PillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final PillStyle style;
  final bool expand;
  final bool loading;
  final double height;

  const PillButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.style = PillStyle.glossy,
    this.expand = false,
    this.loading = false,
    this.height = 48,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null || loading;
    final (
      Color? fill,
      Gradient? gradient,
      Color border,
      Color textColor,
      List<BoxShadow> shadow,
    ) = switch (style) {
      PillStyle.glossy => (
        null,
        const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFFFF), Color(0xFFE4E4E2)],
        ),
        const Color(0x261A1210),
        LemariColors.ink,
        const [
          BoxShadow(
            color: Color(0x1F1A1210),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      PillStyle.outline => (
        LemariColors.surface,
        null,
        LemariColors.borderStrong,
        LemariColors.ink,
        const <BoxShadow>[],
      ),
      PillStyle.dark => (
        LemariColors.ink,
        null,
        LemariColors.ink,
        Colors.white,
        const <BoxShadow>[],
      ),
      PillStyle.outlineOnDark => (
        Colors.transparent,
        null,
        const Color(0x80FFFFFF),
        Colors.white,
        const <BoxShadow>[],
      ),
    };
    final child = loading
        ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: textColor),
          )
        // satu baris; di layar sempit labelnya mengecil, tidak turun ke baris kedua
        : FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: sans(15, weight: FontWeight.w500, color: textColor),
            ),
          );
    return Opacity(
      opacity: disabled && !loading ? 0.5 : 1,
      child: Container(
        height: height,
        width: expand ? double.infinity : null,
        decoration: BoxDecoration(
          color: fill,
          gradient: gradient,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: border),
          boxShadow: shadow,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: disabled ? null : onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Center(widthFactor: 1, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

// Pilihan bertumpuk selebar layar (Terakhir dipakai, Kondisi); yang terpilih berwarna gelap
class OptionPills extends StatelessWidget {
  final List<(String value, String label)> options;
  final String? selected;
  final ValueChanged<String> onSelected;

  const OptionPills({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (value, label) in options)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: value == selected
                  ? LemariColors.ink
                  : LemariColors.surface,
              shape: StadiumBorder(
                side: BorderSide(
                  color: value == selected
                      ? LemariColors.ink
                      : LemariColors.borderStrong,
                ),
              ),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => onSelected(value),
                child: SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        label,
                        style: sans(
                          15,
                          color: value == selected
                              ? Colors.white
                              : LemariColors.ink,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// Kotak bergaris putus-putus (kotak foto, ubin "+ Tambah barang")
class DashedBox extends StatelessWidget {
  final Widget child;
  final Color color;
  final double radius;

  const DashedBox({
    super.key,
    required this.child,
    this.color = LemariColors.dashed,
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _DashedPainter(color, radius), child: child);
}

class _DashedPainter extends CustomPainter {
  final Color color;
  final double radius;

  _DashedPainter(this.color, this.radius);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(radius),
        ).deflate(0.5),
      );
    for (final metric in path.computeMetrics()) {
      for (double d = 0; d < metric.length; d += 7) {
        canvas.drawPath(metric.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedPainter old) =>
      old.color != color || old.radius != radius;
}

// Kartu banner di atas form: error (marun) atau berhasil
class FormBanner extends StatelessWidget {
  final String text;
  final bool error;

  const FormBanner(this.text, {super.key, this.error = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: error ? const Color(0xFFF6E9EA) : LemariColors.tile,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: error ? LemariColors.maroon : LemariColors.border,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            error ? Icons.error : Icons.check_circle,
            size: 20,
            color: error ? LemariColors.maroon : LemariColors.ink,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: sans(
                14,
                color: error ? LemariColors.maroon : LemariColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Bar bawah tetap (tombol simpan/tayangkan)
class BottomActionBar extends StatelessWidget {
  final List<Widget> children;

  const BottomActionBar({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: LemariColors.page,
        border: Border(top: BorderSide(color: LemariColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: SafeArea(top: false, child: Row(children: children)),
    );
  }
}

// "120000" -> "Rp120.000"
String rupiah(int value) {
  final digits = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return 'Rp$buffer';
}
