import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_provider.dart';
import '../../shared/app_colors.dart';
import '../models.dart';
import 'kebutuhan_aktif_page.dart';
import 'lembaga_dashboard_page.dart';

/// Entry point Modul Donasi.
/// Otomatis menyesuaikan tampilan berdasarkan status autentikasi di AuthProvider:
/// - Lembaga Mitra -> LembagaDashboardPage (Dashboard, Kebutuhan, Tawaran, Riwayat)
/// - Donatur / Tamu -> KebutuhanAktifPage
class DonationPage extends StatelessWidget {
  final List<LemariBarangItem> lemariItems;
  final bool embeddedInMainNav;

  const DonationPage({
    super.key,
    this.lemariItems = const [],
    this.embeddedInMainNav = false,
  });

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.initialized && auth.loading) {
      return const Scaffold(
        backgroundColor: AppColors.paper,
        body: Center(child: CircularProgressIndicator(color: AppColors.maroon)),
      );
    }

    if (auth.isLembaga) {
      return LembagaDashboardPage(embeddedInMainNav: embeddedInMainNav);
    }

    return KebutuhanAktifPage(
      lemariItems: lemariItems,
      showDrawer: !embeddedInMainNav,
    );
  }
}
