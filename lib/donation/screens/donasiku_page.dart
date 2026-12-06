import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:sayangin_mobile/impact/screens/impact_dashboard_page.dart';
import 'package:sayangin_mobile/impact/widgets.dart';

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
    final confirmed = await showDonationConfirmDialog(
      context: context,
      title: 'Batalkan tawaran donasi ini?',
      message: 'Tawaran "${item.jumlah} ${item.namaBarang}" ke ${item.namaLembaga} akan dibatalkan.',
      cancelLabel: 'Batal',
      confirmLabel: 'OK',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    try {
      await DonationApi(context.read<CookieRequest>()).batalkanPenawaran(item.id);
      if (!mounted) return;
      setState(() {
        _bannerMessage = 'Tawaran donasi berhasil dibatalkan.';
        _bannerError = false;
        _load();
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
        _bannerMessage = 'Gagal membatalkan tawaran: $e';
        _bannerError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ImpactColors.paper,
      appBar: AppBar(
        backgroundColor: ImpactColors.paper,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        iconTheme: const IconThemeData(color: ImpactColors.ink),
        title: const Text(
          'Donasiku',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: ImpactColors.ink),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: ImpactColors.border),
        ),
      ),
      body: RefreshIndicator(
        color: ImpactColors.maroon,
        onRefresh: () async => _reload(),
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
            const DonationSerifTitle(normalText: 'Donasi ', italicAccent: 'kamu'),
            const SizedBox(height: 14),

            // Filter Status Horizontal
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
                        color: active ? Colors.white : ImpactColors.ink,
                      ),
                      backgroundColor: Colors.white,
                      selectedColor: ImpactColors.ink,
                      side: BorderSide(
                        color: active ? ImpactColors.ink : ImpactColors.ink.withValues(alpha: 0.18),
                      ),
                      shape: const StadiumBorder(),
                      onSelected: (_) => setState(() => _selectedStatus = chip.key),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 14),

            // Kartu tautan ke Dashboard Dampak
            InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ImpactDashboardPage()),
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
                    Icon(Icons.auto_awesome_outlined, size: 20, color: ImpactColors.maroon),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          style: TextStyle(fontSize: 13, color: ImpactColors.inkSoft, height: 1.35),
                          children: [
                            TextSpan(text: 'Lihat total donasi dan poin kontribusimu di '),
                            TextSpan(
                              text: 'Dashboard Dampak',
                              style: TextStyle(fontWeight: FontWeight.w700, color: ImpactColors.ink),
                            ),
                            TextSpan(text: '.'),
                          ],
                        ),
                      ),
                    ),
                    Icon(Icons.chevron_right, size: 18, color: ImpactColors.inkMuted),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Daftar Tawaran Donasi
            FutureBuilder<List<Penawaran>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator(color: ImpactColors.maroon)),
                  );
                }
                if (snapshot.hasError) {
                  return ErrorView(error: snapshot.error!, onRetry: _reload);
                }

                final all = snapshot.data ?? [];
                if (all.isEmpty) {
                  return DonationEmptyView(
                    icon: Icons.volunteer_activism_outlined,
                    title: 'Kamu belum mengirim tawaran donasi',
                    subtitle: 'Mulai berdonasi dengan memilih kebutuhan aktif dari lembaga mitra.',
                    actionLabel: 'Lihat kebutuhan aktif',
                    onAction: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const KebutuhanAktifPage()),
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
                        style: TextStyle(fontSize: 13.5, color: ImpactColors.inkMuted),
                      ),
                    ),
                  );
                }

                return Column(
                  children: filtered.map((item) => _buildHistoryItem(item)).toList(),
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
        border: Border(top: BorderSide(color: ImpactColors.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: item.fotoUrl.isNotEmpty
                ? Image.network(
                    item.fotoUrl,
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _placeholderThumb(),
                  )
                : _placeholderThumb(),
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
                              color: ImpactColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'ke ${item.namaLembaga} · ${formatFullDate(item.dibuat)}',
                            style: const TextStyle(fontSize: 12.5, color: ImpactColors.inkMuted),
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
                      color: ImpactColors.inkSoft,
                    ),
                  ),
                ],
                if (item.status == 'menunggu') ...[
                  const SizedBox(height: 10),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: DonationPalette.dangerRed,
                      side: BorderSide(color: DonationPalette.dangerRed.withValues(alpha: 0.35)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => _confirmBatalkan(item),
                    child: const Text('Batalkan', style: TextStyle(fontSize: 12.5)),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholderThumb() {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: ImpactColors.grey100,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(Icons.inventory_2_outlined, size: 22, color: ImpactColors.inkMuted),
    );
  }

  (Color, Color) _statusColors(String status) {
    switch (status) {
      case 'selesai':
        return (DonationPalette.successBg, DonationPalette.successGreen);
      case 'diterima':
        return (DonationPalette.softRose, ImpactColors.maroon);
      case 'ditolak':
        return (DonationPalette.dangerBg, DonationPalette.dangerRed);
      default: // menunggu
        return (ImpactColors.grey100, ImpactColors.inkSoft);
    }
  }
}