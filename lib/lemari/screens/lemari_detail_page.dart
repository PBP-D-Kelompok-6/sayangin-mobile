// Detail satu barang (/lemari/api/barang/<id>/): foto, data barang, status, pengingat, ubah, dan hapus.
// Sama dengan halaman detail di web (lemari/templates/lemari/detail_barang.html).
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../impact/widgets.dart';
import '../lemari_api.dart';
import '../models.dart';
import '../widgets.dart';
import 'lemari_form_page.dart';

class LemariDetailPage extends StatefulWidget {
  final WardrobeItem item;
  final LemariSummary options; // untuk form ubah

  const LemariDetailPage({super.key, required this.item, required this.options});

  @override
  State<LemariDetailPage> createState() => _LemariDetailPageState();
}

class _LemariDetailPageState extends State<LemariDetailPage> {
  late WardrobeItem _item = widget.item;
  bool _busy = false;

  LemariApi get _api => LemariApi(context.read<CookieRequest>());

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
  }

  Future<void> _edit() async {
    final saved = await Navigator.push<WardrobeItem>(
      context,
      MaterialPageRoute(builder: (_) => LemariFormPage(options: widget.options, item: _item)),
    );
    if (saved != null && mounted) setState(() => _item = saved);
  }

  Future<void> _toggleReminder() async {
    setState(() => _busy = true);
    try {
      final updated = await _api.toggleReminder(_item.id);
      if (mounted) setState(() => _item = updated);
    } catch (error) {
      if (mounted) _showMessage('$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus barang?'),
        content: Text('${_item.name} akan dihapus dari lemarimu. Tindakan ini tidak bisa dibatalkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: ImpactColors.maroon),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await _api.deleteItem(_item.id);
      if (!mounted) return;
      _showMessage('${_item.name} dihapus dari lemarimu.');
      Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        _showMessage('$error');
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final item = _item;
    final rows = [
      ('Kategori', item.categoryLabel),
      if (item.size.isNotEmpty) ('Ukuran', item.size),
      if (item.color.isNotEmpty) ('Warna', item.color),
      if (item.purchasedAt.isNotEmpty) ('Dibeli', monthLabel(item.purchasedAt)),
      ('Terakhir dipakai', item.lastUsed),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail barang'),
        actions: [
          IconButton(tooltip: 'Ubah', onPressed: _busy ? null : _edit, icon: const Icon(Icons.edit_outlined)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(aspectRatio: 1, child: LemariPhoto(item.photoUrl, iconSize: 64)),
          ),
          const SizedBox(height: 16),
          Text(item.name, style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: ImpactColors.ink)),
          if (item.status != null) ...[
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerLeft, child: StatusChip(item.status!)),
          ],
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: ImpactColors.border),
            ),
            child: Column(
              children: [
                for (final (index, row) in rows.indexed) ...[
                  if (index > 0) const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        Expanded(child: Text(row.$1, style: text.bodyMedium?.copyWith(color: ImpactColors.inkMuted))),
                        Flexible(
                          child: Text(row.$2,
                              textAlign: TextAlign.right,
                              style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600, color: ImpactColors.ink)),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (item.notes.isNotEmpty) ...[
            SectionTitle('Catatan'),
            Text(item.notes, style: text.bodyMedium?.copyWith(color: ImpactColors.inkSoft)),
          ],
          const SizedBox(height: 16),
          // Pengingat hanya untuk barang yang masih di lemari (sama dengan web)
          if (item.status == null)
            SwitchListTile(
              value: item.reminderEnabled,
              onChanged: _busy ? null : (_) => _toggleReminder(),
              title: const Text('Ingatkan saya'),
              subtitle: const Text('Kami tanya: jual, donasi, atau simpan, saat barang lama tak dipakai.'),
              contentPadding: EdgeInsets.zero,
            )
          else
            Text(
              item.status!.kind == 'dijual'
                  ? 'Barang ini sudah ditayangkan di Marketplace, jadi tidak diingatkan lagi.'
                  : 'Barang ini sudah ditawarkan ke lembaga, jadi tidak diingatkan lagi.',
              style: text.bodySmall?.copyWith(color: ImpactColors.inkMuted),
            ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _delete,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ImpactColors.maroon,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Hapus'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy ? null : _edit,
                  style: FilledButton.styleFrom(
                    backgroundColor: ImpactColors.ink,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Ubah'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
