import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:sayangin_mobile/impact/widgets.dart';

import '../donation_api.dart';
import '../models.dart';
import '../widgets.dart';
import 'kebutuhan_form_page.dart';
import 'lembaga_dashboard_page.dart';

class KelolaKebutuhanPage extends StatefulWidget {
  const KelolaKebutuhanPage({super.key});

  @override
  State<KelolaKebutuhanPage> createState() => _KelolaKebutuhanPageState();
}

class _KelolaKebutuhanPageState extends State<KelolaKebutuhanPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _statusFilter = ''; // '', 'draft', 'aktif', 'selesai'
  String? _bannerMessage;
  bool _bannerError = false;
  late Future<List<Kebutuhan>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _load() {
    _future = DonationApi(context.read<CookieRequest>()).fetchKebutuhanSaya();
  }

  void _reload([String? msg]) {
    setState(() {
      if (msg != null) {
        _bannerMessage = msg;
        _bannerError = false;
      }
      _load();
    });
  }

  Future<void> _openForm([Kebutuhan? item]) async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => KebutuhanFormPage(kebutuhan: item)),
    );
    if (!mounted) return;
    _reload(result);
  }

  Future<void> _confirmDelete(Kebutuhan item) async {
    final ok = await showDonationConfirmDialog(
      context: context,
      title: 'Hapus kebutuhan "${item.namaBarang}"?',
      message: 'Data kebutuhan yang dihapus tidak dapat dikembalikan.',
      cancelLabel: 'Batal',
      confirmLabel: 'OK',
      isDestructive: true,
    );
    if (!ok || !mounted) return;

    try {
      await DonationApi(context.read<CookieRequest>()).deleteKebutuhan(item.id);
      if (!mounted) return;
      _reload('Kebutuhan "${item.namaBarang}" telah dihapus.');
    } on DonationApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _bannerMessage = e.message;
        _bannerError = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _bannerMessage = 'Gagal menghapus kebutuhan: $e';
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
          'Kebutuhan',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: ImpactColors.ink),
        ),
        actions: [
          TextButton(
            onPressed: () => _openForm(),
            child: const Text(
              '+ Baru',
              style: TextStyle(fontWeight: FontWeight.w700, color: ImpactColors.maroon),
            ),
          ),
        ],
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

            const DonationEyebrow('MITRA · KEBUTUHAN'),
            const SizedBox(height: 4),
            const DonationSerifTitle(normalText: 'Kelola ', italicAccent: 'kebutuhan'),
            const SizedBox(height: 14),

            Align(
              alignment: Alignment.centerLeft,
              child: DonationPillButton(
                label: '+ Buat kebutuhan',
                onPressed: () => _openForm(),
              ),
            ),
            const SizedBox(height: 14),

            // Search + Dropdown Filter Status
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Cari kebutuhan...',
                      hintStyle: const TextStyle(fontSize: 13.5, color: ImpactColors.inkMuted),
                      prefixIcon: const Icon(Icons.search, size: 18, color: ImpactColors.inkMuted),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: ImpactColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: ImpactColors.border),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    initialValue: _statusFilter,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: ImpactColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: ImpactColors.border),
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(value: '', child: Text('Semua', style: TextStyle(fontSize: 13))),
                      DropdownMenuItem(value: 'draft', child: Text('Draf', style: TextStyle(fontSize: 13))),
                      DropdownMenuItem(value: 'aktif', child: Text('Aktif', style: TextStyle(fontSize: 13))),
                      DropdownMenuItem(value: 'selesai', child: Text('Terpenuhi', style: TextStyle(fontSize: 13))),
                    ],
                    onChanged: (v) => setState(() => _statusFilter = v ?? ''),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            FutureBuilder<List<Kebutuhan>>(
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

                final q = _searchCtrl.text.trim().toLowerCase();
                final list = (snapshot.data ?? []).where((k) {
                  if (_statusFilter.isNotEmpty && k.status != _statusFilter) return false;
                  if (q.isNotEmpty && !k.namaBarang.toLowerCase().contains(q)) return false;
                  return true;
                }).toList();

                if (list.isEmpty) {
                  return DonationEmptyView(
                    icon: Icons.inventory_2_outlined,
                    title: 'Belum ada kebutuhan',
                    subtitle: 'Buat kebutuhan barang pertamamu agar donatur dapat berdonasi.',
                    actionLabel: '+ Buat kebutuhan',
                    onAction: () => _openForm(),
                  );
                }

                return Column(
                  children: list.map((item) => _buildNeedRow(item)).toList(),
                );
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: const LembagaBottomNav(currentIndex: 1),
    );
  }

  Widget _buildNeedRow(Kebutuhan item) {
    final isDraft = item.status == 'draft';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: ImpactColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.namaBarang,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: ImpactColors.ink,
                  ),
                ),
              ),
              DonationBadge(
                text: item.statusLabel,
                backgroundColor: isDraft ? ImpactColors.grey100 : DonationPalette.softRose,
                textColor: isDraft ? ImpactColors.inkSoft : ImpactColors.maroon,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${item.kategoriLabel} · ${item.terpenuhi}/${item.jumlah} terpenuhi'
            '${item.tenggat != null ? ' · tenggat ${formatShortDate(item.tenggat!)}' : ''}',
            style: const TextStyle(fontSize: 12.5, color: ImpactColors.inkMuted),
          ),
          const SizedBox(height: 10),
          DonationProgressBar(percent: item.persen),
          const SizedBox(height: 10),
          Row(
            children: [
              DonationOutlinePillButton(
                label: 'Ubah',
                height: 34,
                onPressed: () => _openForm(item),
              ),
              const SizedBox(width: 8),
              DonationOutlinePillButton(
                label: 'Hapus',
                height: 34,
                textColor: DonationPalette.dangerRed,
                onPressed: () => _confirmDelete(item),
              ),
            ],
          ),
        ],
      ),
    );
  }
}