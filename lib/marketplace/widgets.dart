// Widget kecil dan gaya visual yang dipakai bersama oleh halaman-halaman Modul Marketplace.
// Gaya mengikuti desain Figma bagian Mobile dan static/css/tokens.css di web:
// Instrument Serif untuk judul, Inter Tight untuk teks, tombol dan chip berbentuk kapsul.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../auth/screens/login_page.dart';
import '../shared/app_colors.dart';
import 'marketplace_api.dart';
import 'models.dart';

class MarketColors {
  static const ink = AppColors.ink;
  static const inkSoft = AppColors.inkSoft;
  static const inkMuted = AppColors.inkMuted;
  static const maroon = AppColors.maroon;
  static const night = AppColors.night;
  static const paper = AppColors.paper;
  static const grey100 = AppColors.grey100;
  static const border = AppColors.border;
  static const borderStrong = Color(0x401A1210);
}

TextStyle serif(
  double size, {
  bool italic = false,
  Color color = MarketColors.ink,
}) => GoogleFonts.instrumentSerif(
  fontSize: size,
  height: 1.1,
  fontStyle: italic ? FontStyle.italic : FontStyle.normal,
  color: color,
);

TextStyle sans(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = MarketColors.ink,
}) => GoogleFonts.interTight(fontSize: size, fontWeight: weight, color: color);

// Label kecil huruf kapital, mis. "PILIHAN PEKAN INI"
TextStyle mono(double size, {Color color = MarketColors.inkMuted}) =>
    GoogleFonts.ibmPlexMono(fontSize: size, letterSpacing: 1.6, color: color);

// Judul seperti di web: "Market" + "place" miring marun, "Barang" + "pilihanmu"
class MarketTitle extends StatelessWidget {
  final String text;
  final String accent;
  final double size;
  final bool space;

  const MarketTitle(
    this.text,
    this.accent, {
    super.key,
    this.size = 26,
    this.space = true,
  });

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: space && accent.isNotEmpty ? '$text ' : text,
            style: serif(size),
          ),
          TextSpan(
            text: accent,
            style: serif(size, italic: true, color: MarketColors.maroon),
          ),
        ],
      ),
    );
  }
}

// Tema khusus halaman Marketplace, supaya modul lain tidak ikut berubah
ThemeData marketTheme(BuildContext context) {
  final base = Theme.of(context);
  bool selected(Set<WidgetState> s) => s.contains(WidgetState.selected);
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
  const pill = StadiumBorder();
  return base.copyWith(
    scaffoldBackgroundColor: MarketColors.paper,
    colorScheme: base.colorScheme.copyWith(
      primary: MarketColors.ink,
      onPrimary: Colors.white,
      surface: MarketColors.paper,
      surfaceTint: Colors.transparent,
      error: MarketColors.maroon,
    ),
    textTheme: base.textTheme.apply(
      fontFamily: GoogleFonts.interTight().fontFamily,
      bodyColor: MarketColors.ink,
      displayColor: MarketColors.ink,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: MarketColors.paper,
      foregroundColor: MarketColors.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: sans(16, weight: FontWeight.w600),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: MarketColors.ink,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 48),
        shape: pill,
        textStyle: sans(15, weight: FontWeight.w500),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: MarketColors.ink,
        backgroundColor: Colors.white,
        minimumSize: const Size(0, 40),
        shape: pill,
        side: const BorderSide(color: MarketColors.borderStrong),
        textStyle: sans(14, weight: FontWeight.w500),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: MarketColors.ink),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(
        side: BorderSide(color: MarketColors.borderStrong),
      ),
      showCheckmark: false,
      color: WidgetStateProperty.resolveWith(
        (s) => selected(s) ? MarketColors.ink : Colors.white,
      ),
      labelStyle: WidgetStateTextStyle.resolveWith(
        (s) => sans(14, color: selected(s) ? Colors.white : MarketColors.ink),
      ),
      side: const BorderSide(color: MarketColors.borderStrong),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.all(MarketColors.ink),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => selected(s) ? MarketColors.ink : null,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: MarketColors.ink,
    ),
    dividerTheme: const DividerThemeData(color: MarketColors.border),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: MarketColors.paper,
      surfaceTintColor: Colors.transparent,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      hintStyle: sans(15, color: MarketColors.inkMuted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: border(MarketColors.borderStrong),
      enabledBorder: border(MarketColors.borderStrong),
      focusedBorder: border(MarketColors.ink, 1.4),
      errorBorder: border(MarketColors.maroon),
      focusedErrorBorder: border(MarketColors.maroon, 1.4),
    ),
  );
}

// Rute ke halaman Marketplace; halaman (dan lembar bawahnya) memakai marketTheme
// Nama rute = nama kelas halaman, supaya bisa kembali ke katalog dengan popToCatalog
Route<T> marketRoute<T>(Widget page) => MaterialPageRoute<T>(
  settings: RouteSettings(name: '${page.runtimeType}'),
  builder: (context) => Theme(data: marketTheme(context), child: page),
);

void popToCatalog(BuildContext context) => Navigator.popUntil(
  context,
  (r) => r.settings.name == 'CatalogPage' || r.isFirst,
);

final _rupiah = NumberFormat.currency(
  locale: 'id',
  symbol: 'Rp',
  decimalDigits: 0,
);

String rupiah(int value) => _rupiah.format(value);

// Tampilkan pesan error aksi yang ramah pengguna; jika belum login, sertakan tombol Masuk.
void showMarketError(
  BuildContext context,
  Object error, {
  String fallback =
      'Terjadi kesalahan koneksi. Periksa internetmu lalu coba lagi.',
  VoidCallback? onLoggedIn,
}) {
  final isApi = error is MarketplaceApiException;
  final message = isApi ? error.message : fallback;
  final needsLogin = isApi && error.requiresLogin;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      action: needsLogin
          ? SnackBarAction(
              label: 'Masuk',
              onPressed: () async {
                if (!context.mounted) return;
                final loggedIn = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginPage()),
                );
                if (loggedIn == true && context.mounted) onLoggedIn?.call();
              },
            )
          : null,
    ),
  );
}

// Tampilan FutureBuilder yang seragam: loading, error + tombol coba lagi / masuk, lalu isi
class AsyncView<T> extends StatelessWidget {
  final Future<T> future;
  final Widget Function(T data) builder;
  final VoidCallback onRetry;

  const AsyncView({
    super.key,
    required this.future,
    required this.builder,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          final error = snapshot.error;
          final isApi = error is MarketplaceApiException;
          final needsLogin = isApi && error.requiresLogin;
          final message = isApi
              ? error.message
              : 'Gagal memuat data. Periksa koneksi internetmu lalu coba lagi.';
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(message, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  if (needsLogin) ...[
                    PillButton(
                      'Masuk',
                      onPressed: () async {
                        final loggedIn = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(builder: (_) => const LoginPage()),
                        );
                        if (loggedIn == true && context.mounted) onRetry();
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
                  OutlinedButton(
                    onPressed: onRetry,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          );
        }
        return builder(snapshot.data as T);
      },
    );
  }
}

// Sama seperti AsyncView, tetapi sebagai sliver di dalam CustomScrollView
class AsyncSliver<T> extends StatelessWidget {
  final Future<T> future;
  final Widget Function(T data) builder;
  final VoidCallback onRetry;

  const AsyncSliver({
    super.key,
    required this.future,
    required this.builder,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            !snapshot.hasError) {
          return builder(snapshot.data as T);
        }
        return SliverFillRemaining(
          hasScrollBody: false,
          child: AsyncView<T>(
            future: future,
            builder: (_) => const SizedBox(),
            onRetry: onRetry,
          ),
        );
      },
    );
  }
}

class ProductPhoto extends StatelessWidget {
  final String url;
  final double? size;

  const ProductPhoto(this.url, {super.key, this.size});

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(
        width: size,
        height: size,
        color: MarketColors.grey100,
        child: const Icon(
          Icons.image_not_supported_outlined,
          color: MarketColors.inkMuted,
        ),
      ),
    );
  }
}

// Kartu barang di katalog: foto, nama, harga, kondisi, kota
class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;

  const ProductCard({super.key, required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) {
    // Seperti kartu di web: foto di kotak abu membulat, teks di bawahnya tanpa kartu
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: double.infinity,
                color: MarketColors.grey100,
                child: ProductPhoto(product.photo),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            product.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: sans(14),
          ),
          const SizedBox(height: 2),
          Text(product.priceLabel, style: sans(15, weight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(
            '${product.conditionLabel} · ${product.city}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: sans(12, color: MarketColors.inkMuted),
          ),
        ],
      ),
    );
  }
}

// Label chip: putih saat terpilih (latar hitam), hitam saat tidak
TextStyle chipLabel(bool selected) =>
    sans(14, color: selected ? Colors.white : MarketColors.ink);

enum PillStyle { glossy, outline, dark, light }

// Tombol kapsul seperti di Figma: glossy (hitam mengkilap), outline (putih bergaris),
// dark (hitam polos, mis. Filter aktif), light (putih di atas bar gelap)
class PillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final PillStyle style;
  final IconData? icon;
  final double height;

  const PillButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.style = PillStyle.glossy,
    this.icon,
    this.height = 48,
  });

  @override
  Widget build(BuildContext context) {
    final darkBg = style == PillStyle.glossy || style == PillStyle.dark;
    final fg = darkBg ? Colors.white : MarketColors.ink;
    final disabled = onPressed == null;
    return Opacity(
      opacity: disabled ? 0.5 : 1,
      child: Material(
        shape: StadiumBorder(
          side: style == PillStyle.outline
              ? const BorderSide(color: MarketColors.borderStrong)
              : BorderSide.none,
        ),
        color: darkBg ? MarketColors.ink : Colors.white,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: style == PillStyle.glossy
              ? const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF4A3F3B),
                      MarketColors.ink,
                      Color(0xFF0B0706),
                    ],
                    stops: [0, 0.55, 1],
                  ),
                )
              : null,
          child: InkWell(
            onTap: onPressed,
            child: Container(
              height: height,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 16, color: fg),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: sans(14, weight: FontWeight.w600, color: fg),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Pil status gelap kecil, mis. "Dikirim"
class StatusPill extends StatelessWidget {
  final String label;

  const StatusPill(this.label, {super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: const ShapeDecoration(
      color: MarketColors.ink,
      shape: StadiumBorder(),
    ),
    child: Text(
      label,
      style: sans(12, weight: FontWeight.w600, color: Colors.white),
    ),
  );
}

// Label kecil huruf kapital, mis. "DIKIRIM KE" + tautan "Ubah" di kanan
class Eyebrow extends StatelessWidget {
  final String text;
  final VoidCallback? onEdit;

  const Eyebrow(this.text, {super.key, this.onEdit});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 8),
    child: Row(
      children: [
        Expanded(child: Text(text.toUpperCase(), style: mono(11))),
        if (onEdit != null)
          GestureDetector(
            onTap: onEdit,
            child: Text(
              'Ubah',
              style: sans(
                13,
                weight: FontWeight.w600,
              ).copyWith(decoration: TextDecoration.underline),
            ),
          ),
      ],
    ),
  );
}

// Kotak abu-abu pengganti kartu saat katalog dimuat
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    Widget bar(double w) => Container(
      width: w,
      height: 10,
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: MarketColors.grey100,
        borderRadius: BorderRadius.circular(5),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: MarketColors.grey100,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        bar(120),
        bar(70),
        bar(90),
      ],
    );
  }
}

// Tombol bulat putih di atas foto (kembali, bagikan)
class CircleIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;

  const CircleIcon(
    this.icon, {
    super.key,
    required this.onTap,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: const CircleBorder(side: BorderSide(color: MarketColors.border)),
    child: IconButton(
      tooltip: tooltip,
      icon: Icon(icon, size: 20, color: MarketColors.ink),
      onPressed: onTap,
    ),
  );
}
