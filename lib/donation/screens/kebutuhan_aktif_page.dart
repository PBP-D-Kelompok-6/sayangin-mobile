import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_provider.dart';
import '../../impact/widgets.dart' show ErrorView;
import '../../shared/app_colors.dart';
import '../donation_api.dart';
import '../models.dart';
import '../widgets.dart';
import 'donasiku_page.dart';
import 'pilih_barang_lemari_page.dart';

class KebutuhanAktifPage extends StatefulWidget {
  final List<LemariBarangItem> lemariItems;
  final bool showDrawer;

  const KebutuhanAktifPage({
    super.key,
    this.lemariItems = const [],
    this.showDrawer = false,
  });

  @override
  State<KebutuhanAktifPage> createState() => _KebutuhanAktifPageState();
}

class _KebutuhanAktifPageState extends State<KebutuhanAktifPage> {
  String _sortBy = 'tenggat'; // 'tenggat' | 'progres' | 'terbaru'
  late Future<List<Kebutuhan>> _future;
  Future<List<LemariBarangItem>>? _lemariFuture;
  bool _openingDonate = false;

  static const List<MapEntry<String, String>> _sortChips = [
    MapEntry('tenggat', 'Tenggat terdekat'),
    MapEntry('progres', 'Paling sedikit terpenuhi'),
    MapEntry('terbaru', 'Terbaru'),
  ];

  @override
  void initState() {
    super.initState();
    _load();

    if (widget.lemariItems.isEmpty && context.read<AuthProvider>().isPersonal) {
      _prefetchLemari();
    }
  }

  void _prefetchLemari() {
    final future = DonationApi(context.read<CookieRequest>())
        .fetchBarangLemariSaya();
    _lemariFuture = future;
    future.catchError((_) {
      // Jangan simpan Future gagal di cache agar percobaan berikutnya bisa retry.
      if (identical(_lemariFuture, future)) {
        _lemariFuture = null;
      }
      return <LemariBarangItem>[];
    });
  }

  void _load() {
    _future = DonationApi(context.read<CookieRequest>()).fetchKebutuhanAktif();
  }

  void _reload() => setState(_load);

  List<Kebutuhan> _sorted(List<Kebutuhan> items) {
    final copy = [...items];
    copy.sort((a, b) {
      if (_sortBy == 'progres') {
        final cmp = a.persen.compareTo(b.persen);
        return cmp != 0 ? cmp : a.id.compareTo(b.id);
      }
      if (_sortBy == 'terbaru') {
        return b.dibuat.compareTo(a.dibuat);
      }
      // tenggat terdekat (null ditaruh paling belakang)
      final da = a.tenggat ?? DateTime(9999);
      final db = b.tenggat ?? DateTime(9999);
      final cmp = da.compareTo(db);
      return cmp != 0 ? cmp : a.id.compareTo(b.id);
    });
    return copy;
  }

  Future<void> _onDonateTap(Kebutuhan item) async {
    if (_openingDonate) return;
    final ok = await ensureLoggedInForDonation(
      context,
      reason: 'Masuk ke akun personal terlebih dahulu untuk menawarkan barang donasi.',
    );
    if (!ok || !mounted) return;

    final auth = context.read<AuthProvider>();
    if (!auth.isPersonal) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Menawarkan barang donasi hanya tersedia untuk akun Personal. Akun Lembaga Mitra mengelola kebutuhan dan tawaran masuk.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    _openingDonate = true;
    final api = DonationApi(context.read<CookieRequest>());
    List<LemariBarangItem> items;

    try {
      if (widget.lemariItems.isNotEmpty) {
        items = widget.lemariItems;
      } else {
        final future = _lemariFuture ?? api.fetchBarangLemariSaya();
        _lemariFuture = future;
        items = await future;
      }
    } on DonationApiException catch (e) {
      _lemariFuture = null;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    } catch (_) {
      _lemariFuture = null;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal memuat barang dari lemarimu. Coba lagi.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    } finally {
      _openingDonate = false;
    }

    if (!mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            PilihBarangLemariPage(kebutuhan: item, lemariItems: items),
      ),
    );
    // Segarkan cache lemari pada klik berikutnya (barang mungkin sudah ditawarkan/ditambah).
    _lemariFuture = null;
  }

  Future<void> _onOpenDonasiku() async {
    final ok = await ensureLoggedInForDonation(
      context,
      reason: 'Masuk dengan akun personal terlebih dahulu untuk melihat riwayat donasimu.',
    );
    if (!ok || !mounted) return;

    final auth = context.read<AuthProvider>();
    if (!auth.isPersonal) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Halaman Donasiku khusus untuk akun Personal. Lihat tawaran dan riwayat lembaga di menu Donasi Mitra.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const DonasikuPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final showDrawer = widget.showDrawer && !Navigator.canPop(context);
    return Scaffold(
      backgroundColor: AppColors.paper,
      drawer: showDrawer ? const DonationDrawer() : null,
      appBar: AppBar(
        backgroundColor: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        iconTheme: const IconThemeData(color: AppColors.ink),
        title: const Text(
          'Donasikan',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        actions: const [DonationHeaderAvatar()],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
      ),
      body: FutureBuilder<List<Kebutuhan>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.maroon),
            );
          }
          if (snapshot.hasError) {
            return ErrorView(
              error: donationErrorMessage(
                snapshot.error!,
                fallback: 'Gagal memuat daftar kebutuhan aktif. Periksa koneksi internetmu lalu coba lagi.',
              ),
              onRetry: _reload,
            );
          }

          final items = _sorted(snapshot.data ?? []);

          return RefreshIndicator(
            color: AppColors.maroon,
            onRefresh: () async {
              _reload();
              try {
                await _future;
              } catch (_) {}
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                const DonationEyebrow('DONASI TEPAT SASARAN'),
                const SizedBox(height: 4),
                DonationSerifTitle(
                  normalText: '${items.length} kebutuhan ',
                  italicAccent: 'aktif',
                ),
                const SizedBox(height: 14),

                // Chip pengurutan
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _sortChips.map((chip) {
                    final active = _sortBy == chip.key;
                    return ChoiceChip(
                      label: Text(chip.value),
                      selected: active,
                      showCheckmark: false,
                      labelStyle: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w400,
                        color: active ? Colors.white : AppColors.ink,
                      ),
                      backgroundColor: Colors.white,
                      selectedColor: AppColors.ink,
                      side: BorderSide(
                        color: active
                            ? AppColors.ink
                            : AppColors.ink.withValues(alpha: 0.18),
                      ),
                      shape: const StadiumBorder(),
                      onSelected: (_) => setState(() => _sortBy = chip.key),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 14),

                if (items.isEmpty)
                  const DonationEmptyView(
                    icon: Icons.volunteer_activism_outlined,
                    title: 'Belum ada kebutuhan aktif',
                    subtitle: 'Saat ini belum ada lembaga yang menayangkan kebutuhan barang.',
                  )
                else
                  ...items.map(
                    (item) => KebutuhanCard(
                      item: item,
                      actionLabel: 'Donasikan barang',
                      onAction: () => _onDonateTap(item),
                    ),
                  ),

                const SizedBox(height: 12),

                // Kartu Status Donasiku
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 20,
                  ),
                  decoration: BoxDecoration(
                    color: DonationPalette.cardPanel,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Sudah pernah berdonasi?',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Lihat status tawaranmu: menunggu, diterima, ditolak, atau barang sudah sampai.',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.inkSoft,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 14),
                      DonationOutlinePillButton(
                        label: 'Lihat donasiku',
                        expand: true,
                        onPressed: _onOpenDonasiku,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
