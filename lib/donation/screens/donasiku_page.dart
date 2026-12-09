import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../impact/screens/impact_dashboard_page.dart';
import '../../impact/widgets.dart' show ErrorView;
import '../../shared/app_colors.dart';
import '../donation_api.dart';
import '../models.dart';
import '../widgets.dart';
import 'kebutuhan_aktif_page.dart';

class DonasikuPage extends StatefulWidget {
  final String? bannerMessage;

  const DonasikuPage({super.key, this.bannerMessage});

  @override
  State<DonasikuPage> createState() => _DonasikuPageState();
}

class _DonasikuPageState extends State<DonasikuPage> {
  String _selectedStatus = '';
  String? _bannerMessage;
  bool _bannerError = false;
  late Future<List<Penawaran>> _future;
  final Set<int> _cancellingIds = {};
  // Penawaran yang sudah berhasil dibatalkan; disembunyikan dari daftar
  // supaya langsung hilang walaupun server masih mengembalikannya.
  final Set<int> _cancelledIds = {};

  static const List<MapEntry<String, String>> _statusFilters = [
    MapEntry('', 'Semua'),
    MapEntry('menunggu', 'Menunggu keputusan'),
    MapEntry('diterima', 'Diterima, menunggu barang'),
    MapEntry('ditolak', 'Ditolak'),
    MapEntry('selesai', 'Barang diterima'),
  ];

  @override
  void initState() {
    super.initState();
    _bannerMessage = widget.bannerMessage;
    _load();
  }

  void _load() {
    _future = DonationApi(context.read<CookieRequest>()).fetchPenawaran();
  }

  void _reload() => setState(_load);

  Future<void> _confirmBatalkan(Penawaran item) async {
    if (_cancellingIds.contains(item.id)) return;
    final confirmed = await showDonationConfirmDialog(
      context: context,
      title: 'Batalkan tawaran donasi ini?',
      message:
          'Tawaran "${item.jumlah} ${item.namaBarang}" ke ${item.namaLembaga} akan dibatalkan.',
      cancelLabel: 'Batal',
      confirmLabel: 'OK',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _cancellingIds.add(item.id));
    try {
      await DonationApi(context.read<CookieRequest>())
          .batalkanPenawaran(item.id);
      if (!mounted) return;
      setState(() {
        _cancelledIds.add(item.id);
        _bannerMessage = 'Tawaran donasi berhasil dibatalkan.';
        _bannerError = false;
        _load(); // refresh halaman Donasi Kamu
      });
    } on DonationApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _bannerMessage = e.message;
        _bannerError = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _bannerMessage = donationErrorMessage(
          e,
          fallback: 'Gagal membatalkan tawaran. Periksa koneksi internetmu lalu coba lagi.',
        );
        _bannerError = true;
      });
    } finally {
      if (mounted) {
        setState(() => _cancellingIds.remove(item.id));
      } else {
        _cancellingIds.remove(item.id);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        backgroundColor: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        iconTheme: const IconThemeData(color: AppColors.ink),
        title: const Text(
          'Donasiku',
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
      body: RefreshIndicator(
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
            if (_bannerMessage != null) ...[
              DonationBanner(
                message: _bannerMessage!,
                isError: _bannerError,
                onDismiss: () => setState(() => _bannerMessage = null),
              ),
              const SizedBox(height: 14),
            ],

            const DonationEyebrow('RIWAYAT DONASI'),
            const SizedBox(height: 4),
            const DonationSerifTitle(
              normalText: 'Donasi ',
              italicAccent: 'kamu',
            ),
            const SizedBox(height: 14),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _statusFilters.map((chip) {
                  final active = _selectedStatus == chip.key;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(chip.value),
                      selected: active,
                      showCheckmark: false,
                      labelStyle: TextStyle(
                        fontSize: 13,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w400,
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
                      onSelected: (_) =>
                          setState(() => _selectedStatus = chip.key),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 14),

            InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ImpactDashboardPage(),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: DonationPalette.cardPanel,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_outlined,
                      size: 20,
                      color: AppColors.maroon,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.inkSoft,
                            height: 1.35,
                          ),
                          children: [
                            TextSpan(
                              text: 'Lihat total donasi dan poin kontribusimu di ',
                            ),
                            TextSpan(
                              text: 'Dashboard Dampak',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                            TextSpan(text: '.'),
                          ],
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: AppColors.inkMuted,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            FutureBuilder<List<Penawaran>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(
                      child: CircularProgressIndicator(color: AppColors.maroon),
                    ),
                  );
                }
                if (snapshot.hasError) {
                  return ErrorView(
                    error: donationErrorMessage(
                      snapshot.error!,
                      fallback: 'Gagal memuat riwayat donasi. Periksa koneksi internetmu lalu coba lagi.',
                    ),
                    onRetry: _reload,
                  );
                }

                final all = (snapshot.data ?? [])
                    .where((p) => !_cancelledIds.contains(p.id))
                    .toList();
                if (all.isEmpty) {
                  return DonationEmptyView(
                    icon: Icons.volunteer_activism_outlined,
                    title: 'Kamu belum mengirim tawaran donasi',
                    subtitle: 'Mulai berdonasi dengan memilih kebutuhan aktif dari lembaga mitra.',
                    actionLabel: 'Lihat kebutuhan aktif',
                    onAction: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const KebutuhanAktifPage(showDrawer: false),
                        ),
                      );
                    },
                  );
                }

                final filtered = _selectedStatus.isEmpty
                    ? all
                    : all.where((p) => p.status == _selectedStatus).toList();

                if (filtered.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 36),
                    child: Center(
                      child: Text(
                        'Tidak ada donasi dengan status ini.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ),
                  );
                }

                return Column(
                  children: filtered
                      .map((item) => _buildHistoryItem(item))
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryItem(Penawaran item) {
    final badgeColors = _statusColors(item.status);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.grey100,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              size: 22,
              color: AppColors.inkMuted,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.jumlah} ${item.namaBarang}',
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'ke ${item.namaLembaga} · ${formatFullDate(item.dibuat)}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    DonationBadge(
                      text: item.statusLabel,
                      backgroundColor: badgeColors.$1,
                      textColor: badgeColors.$2,
                    ),
                  ],
                ),
                if (item.pesan.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    '"${item.pesan}"',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontStyle: FontStyle.italic,
                      color: AppColors.inkSoft,
                    ),
                  ),
                ],
                if (item.status == 'menunggu') ...[
                  const SizedBox(height: 10),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: DonationPalette.dangerRed,
                      side: BorderSide(
                        color: DonationPalette.dangerRed.withValues(
                          alpha: 0.35,
                        ),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: _cancellingIds.contains(item.id)
                        ? null
                        : () => _confirmBatalkan(item),
                    child: Text(
                      _cancellingIds.contains(item.id)
                          ? 'Membatalkan...'
                          : 'Batalkan',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  (Color, Color) _statusColors(String status) {
    switch (status) {
      case 'selesai':
        return (DonationPalette.successBg, DonationPalette.successGreen);
      case 'diterima':
        return (DonationPalette.softRose, AppColors.maroon);
      case 'ditolak':
        return (DonationPalette.dangerBg, DonationPalette.dangerRed);
      default:
        return (AppColors.grey100, AppColors.inkSoft);
    }
  }
}