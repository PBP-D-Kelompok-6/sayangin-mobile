import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:sayangin_mobile/impact/widgets.dart';

import '../../shared/api_config.dart';
import '../models.dart';
import 'kebutuhan_aktif_page.dart';
import 'lembaga_dashboard_page.dart';

/// Entry point Modul Donasi.
/// Mendeteksi peran akun (/api/auth/me/):
/// - Lembaga Mitra -> LembagaDashboardPage
/// - Donatur / Tamu -> KebutuhanAktifPage
class DonationPage extends StatefulWidget {
  final List<LemariBarangItem> lemariItems;

  const DonationPage({super.key, this.lemariItems = const []});

  @override
  State<DonationPage> createState() => _DonationPageState();
}

class _DonationPageState extends State<DonationPage> {
  late Future<bool> _isLembagaFuture;

  @override
  void initState() {
    super.initState();
    _isLembagaFuture = _checkIsLembaga();
  }

  Future<bool> _checkIsLembaga() async {
    final request = context.read<CookieRequest>();
    if (!request.loggedIn) return false;
    try {
      final me = await request.get('$baseUrl/api/auth/me/');
      if (me is Map) {
        final role = (me['role'] ?? me['profile']?['role'] ?? '').toString().toUpperCase();
        if (role == 'LEMBAGA' || me['institution_profile'] != null || me['is_lembaga'] == true) {
          return true;
        }
      }
    } catch (_) {
      // Jika gagal mengecek sesi, fallback ke tampilan publik donatur
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _isLembagaFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: ImpactColors.paper,
            body: Center(child: CircularProgressIndicator(color: ImpactColors.maroon)),
          );
        }
        if (snapshot.data == true) {
          return const LembagaDashboardPage();
        }
        return KebutuhanAktifPage(lemariItems: widget.lemariItems);
      },
    );
  }
}