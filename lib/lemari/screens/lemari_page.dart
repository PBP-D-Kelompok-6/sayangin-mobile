// Halaman utama Lemari Digital (/lemari/api/ringkasan/ + /lemari/api/barang/):
// ringkasan isi lemari, pengingat barang lama, dan daftar barang dengan tab & urutan seperti di web.
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../impact/widgets.dart';
import '../lemari_api.dart';
import '../models.dart';
import '../widgets.dart';
import 'lemari_detail_page.dart';
import 'lemari_form_page.dart';

class LemariPage extends StatefulWidget {
  const LemariPage({super.key});

  @override
  State<LemariPage> createState() => _LemariPageState();
}

class _LemariPageState extends State<LemariPage> {
  static const _sortLabels = {
    'listed': 'Terbaru dicatat',
    'usage': 'Paling lama tidak dipakai',
    'category': 'Kategori',
  };

  String _tab = ''; // "" = semua
  String _sort = 'listed';
  late Future<(LemariSummary, List<WardrobeItem>)> _future;
  LemariSummary? _summary; // pilihan form (kategori, ukuran, ...) dari pemuatan terakhir

  LemariApi get _api => LemariApi(context.read<CookieRequest>());

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final api = _api;
    _future = (api.summary(), api.items(sort: _sort, tab: _tab)).wait;
  }

  void _reload() => setState(_load);

  // buka halaman lain, lalu muat ulang daftar saat kembali (barang mungkin berubah)
  Future<void> _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) _reload();
  }

  Future<void> _toggleReminder(WardrobeItem item) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final updated = await _api.toggleReminder(item.id);
      messenger.showSnackBar(SnackBar(
        content: Text(updated.reminderEnabled
            ? 'Pengingat untuk ${item.name} dinyalakan.'
            : 'Pengingat untuk ${item.name} dimatikan.'),
        behavior: SnackBarBehavior.floating,
      ));
      _reload();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('$error'), behavior: SnackBarBehavior.floating));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lemari Digital'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Urutkan',
            icon: const Icon(Icons.sort),
            initialValue: _sort,
            onSelected: (sort) {
              _sort = sort;
              _reload();
            },
            itemBuilder: (_) => [
              for (final entry in _sortLabels.entries) PopupMenuItem(value: entry.key, child: Text(entry.value)),
            ],
          ),
        ],
      ),
      floatingActionButton: FutureBuilder(
        future: _future,
        builder: (context, snapshot) => snapshot.hasData && snapshot.data!.$1.total > 0
            ? FloatingActionButton.extended(
                onPressed: () => _open(LemariFormPage(options: snapshot.data!.$1)),
                backgroundColor: ImpactColors.ink,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add),
                label: const Text('Tambah barang'),
              )
            : const SizedBox.shrink(),
      ),
      body: FutureBuilder<(LemariSummary, List<WardrobeItem>)>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            final error = snapshot.error is ParallelWaitError
                ? (snapshot.error as ParallelWaitError).errors.$1 ?? (snapshot.error as ParallelWaitError).errors.$2
                : snapshot.error;
            // tamu & akun lembaga tidak punya lemari (sama seperti web)
            return ErrorView(
              error: context.read<CookieRequest>().loggedIn
                  ? error!
                  : 'Masuk dengan akun personal untuk melihat lemarimu.',
              onRetry: _reload,
            );
          }
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final (summary, items) = snapshot.data!;
          _summary = summary;
          if (summary.total == 0) {
            return _EmptyLemari(onAdd: () => _open(LemariFormPage(options: summary)));
          }
          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _future;
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96), // ruang untuk tombol Tambah barang
              children: [
                _SummaryRow(summary),
                if (_tab.isEmpty && summary.reminders.isNotEmpty) ...[
                  SectionTitle('Sudah lama tidak dipakai'),
                  _ReminderCard(
                    summary.reminders,
                    onOpen: (item) => _open(LemariDetailPage(item: item, options: summary)),
                  ),
                ],
                const SizedBox(height: 20),
                Center(
                  child: SegmentedButton<String>(
                    segments: [
                      ButtonSegment(value: '', label: Text('Semua (${summary.total})')),
                      ButtonSegment(value: 'dijual', label: Text('Dijual (${summary.sold})')),
                      ButtonSegment(value: 'didonasikan', label: Text('Donasi (${summary.donated})')),
                    ],
                    selected: {_tab},
                    showSelectedIcon: false,
                    onSelectionChanged: (selected) {
                      _tab = selected.first;
                      _reload();
                    },
                  ),
                ),
                SectionTitle('Isi lemari · ${_sortLabels[_sort]}'),
                if (items.isEmpty) const Text('Belum ada barang di tab ini.'),
                for (final item in items)
                  _ItemCard(
                    item: item,
                    onTap: () => _open(LemariDetailPage(item: item, options: _summary!)),
                    onToggleReminder: item.status == null ? () => _toggleReminder(item) : null,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final LemariSummary summary;

  const _SummaryRow(this.summary);

  @override
  Widget build(BuildContext context) {
    Widget tile(String label, int value) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            decoration: BoxDecoration(color: ImpactColors.grey100, borderRadius: BorderRadius.circular(12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$value',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800, color: ImpactColors.ink)),
                Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: ImpactColors.inkSoft)),
              ],
            ),
          ),
        );
    return Row(
      children: [
        tile('Barang', summary.total),
        const SizedBox(width: 8),
        tile('Dijual', summary.sold),
        const SizedBox(width: 8),
        tile('Didonasikan', summary.donated),
      ],
    );
  }
}

// Pengingat: barang yang pengingatnya aktif dan belum dijual/didonasikan
class _ReminderCard extends StatelessWidget {
  final List<WardrobeItem> items;
  final ValueChanged<WardrobeItem> onOpen;

  const _ReminderCard(this.items, {required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ImpactColors.maroon, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.notifications_active_outlined, color: ImpactColors.maroon, size: 20),
              SizedBox(width: 8),
              Expanded(child: Text('Jual, donasikan, atau simpan?', style: TextStyle(fontWeight: FontWeight.w700))),
            ],
          ),
          const SizedBox(height: 4),
          for (final item in items.take(3))
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              onTap: () => onOpen(item),
              title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text('Terakhir dipakai: ${item.lastUsed}'),
              trailing: const Icon(Icons.chevron_right, color: ImpactColors.inkMuted),
            ),
          if (items.length > 3)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('dan ${items.length - 3} barang lainnya',
                  style: const TextStyle(color: ImpactColors.inkMuted)),
            ),
        ],
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  final WardrobeItem item;
  final VoidCallback onTap;
  final VoidCallback? onToggleReminder; // null kalau barang sudah dijual/didonasikan

  const _ItemCard({required this.item, required this.onTap, this.onToggleReminder});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final details = [item.categoryLabel, if (item.size.isNotEmpty) item.size, if (item.color.isNotEmpty) item.color];
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: ImpactColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(width: 64, height: 64, child: LemariPhoto(item.photoUrl)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: ImpactColors.ink)),
                    const SizedBox(height: 2),
                    Text(details.join(' · '), style: text.bodySmall?.copyWith(color: ImpactColors.inkSoft)),
                    const SizedBox(height: 2),
                    Text('Terakhir dipakai: ${item.lastUsed}',
                        style: text.bodySmall?.copyWith(color: ImpactColors.inkMuted)),
                    if (item.status != null) ...[
                      const SizedBox(height: 6),
                      StatusChip(item.status!),
                    ],
                  ],
                ),
              ),
              if (onToggleReminder != null)
                IconButton(
                  tooltip: item.reminderEnabled ? 'Matikan pengingat' : 'Nyalakan pengingat',
                  onPressed: onToggleReminder,
                  icon: Icon(
                    item.reminderEnabled ? Icons.notifications_active : Icons.notifications_off_outlined,
                    color: item.reminderEnabled ? ImpactColors.maroon : ImpactColors.inkMuted,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyLemari extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyLemari({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.checkroom_outlined, size: 48, color: ImpactColors.inkMuted),
            const SizedBox(height: 12),
            const Text('Lemarimu masih kosong', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 4),
            const Text('Foto barangmu dan masukkan ke Lemari Digital. Satu menit per barang.',
                textAlign: TextAlign.center, style: TextStyle(color: ImpactColors.inkSoft)),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAdd,
              style: FilledButton.styleFrom(backgroundColor: ImpactColors.ink),
              icon: const Icon(Icons.add),
              label: const Text('Tambah barang pertama'),
            ),
          ],
        ),
      ),
    );
  }
}
