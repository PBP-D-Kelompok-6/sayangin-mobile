// Detail satu barang (/lemari/api/barang/<id>/), sesuai desain Figma "App · B3 Detail barang lemari":
// foto, data barang, pengingat, lalu "Mau diapakan barang ini?" (Jual / Donasikan / Simpan).
// Sama dengan halaman detail di web (lemari/templates/lemari/detail_barang.html).
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../lemari_api.dart';
import '../models.dart';
import '../style.dart';
import '../widgets.dart';
import 'lemari_form_page.dart';
import 'lemari_sell_page.dart';

class LemariDetailPage extends StatefulWidget {
  final WardrobeItem item;
  final LemariSummary options; // untuk form ubah

  const LemariDetailPage({
    super.key,
    required this.item,
    required this.options,
  });

  @override
  State<LemariDetailPage> createState() => _LemariDetailPageState();
}

class _LemariDetailPageState extends State<LemariDetailPage> {
  late WardrobeItem _item = widget.item;
  bool _busy = false;

  LemariApi get _api => LemariApi(context.read<CookieRequest>());

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _edit() async {
    final saved = await Navigator.push<WardrobeItem>(
      context,
      MaterialPageRoute(
        builder: (_) => LemariFormPage(options: widget.options, item: _item),
      ),
    );
    if (saved != null && mounted) setState(() => _item = saved);
  }

  // Jual di Marketplace, atau ubah iklan kalau barang masih tayang
  Future<void> _sell() async {
    final result = await Navigator.push<SellResult>(
      context,
      MaterialPageRoute(builder: (_) => LemariSellPage(item: _item)),
    );
    if (result != null && mounted) setState(() => _item = result.item);
  }

  Future<void> _donate() async {
    await openDonasi(context, _item);
    if (!mounted) return;
    try {
      final latest = await _api.item(_item.id);
      if (mounted) setState(() => _item = latest);
    } catch (_) {
      // Abaikan bila offline; data detail tetap tampil.
    }
  }

  Future<void> _toggleReminder() async {
    setState(() => _busy = true);
    try {
      final updated = await _api.toggleReminder(_item.id);
      if (!mounted) return;
      setState(() => _item = updated);
      _showMessage(
        updated.reminderEnabled
            ? 'Pengingat untuk ${updated.name} dinyalakan lagi.'
            : '${updated.name} tidak akan diingatkan lagi.',
      );
    } catch (error) {
      if (mounted) {
        _showMessage(
          lemariErrorMessage(
            error,
            fallback: 'Gagal mengubah pengaturan pengingat. Coba lagi.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text('Hapus barang ini dari lemarimu?', style: sans(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: LemariColors.maroon),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await _api.deleteItem(_item.id, photoUrl: _item.photoUrl);
      if (!mounted) return;
      _showMessage('${_item.name} dihapus dari lemarimu.');
      Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        _showMessage(
          lemariErrorMessage(
            error,
            fallback: 'Gagal menghapus barang. Coba lagi.',
          ),
        );
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    String orDash(String value) => value.isEmpty ? '—' : value;
    final info = [
      ('Ukuran', orDash(item.size)),
      ('Warna', orDash(item.color)),
      ('Dibeli', orDash(monthLabel(item.purchasedAt))),
      ('Terakhir dipakai', item.lastUsed),
      ('Masuk lemari', monthYear(item.createdAt)),
    ];
    return Theme(
      data: lemariTheme(context),
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 64,
          title: const Text('Detail barang'),
          actions: [
            TextButton(
              onPressed: _busy ? null : _edit,
              child: Text(
                'Ubah',
                style: sans(
                  15,
                  color: LemariColors.ink,
                ).copyWith(decoration: TextDecoration.underline),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12, left: 4),
              child: IconButton(
                tooltip: 'Hapus barang',
                onPressed: _busy ? null : _delete,
                style: IconButton.styleFrom(
                  shape: const CircleBorder(
                    side: BorderSide(color: Color(0x806B1420)),
                  ),
                ),
                icon: const Icon(
                  Icons.close,
                  size: 18,
                  color: LemariColors.maroon,
                ),
              ),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          children: [
            PhotoTile(
              item.photoUrl,
              aspectRatio: 1.03,
              radius: 16,
              iconSize: 64,
            ),
            const SizedBox(height: 20),
            Eyebrow(item.categoryLabel),
            const SizedBox(height: 8),
            Text(item.name, style: serif(34)),
            const SizedBox(height: 16),
            _InfoGrid(info),
            if (item.notes.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'Catatan: ',
                      style: sans(14, weight: FontWeight.w600),
                    ),
                    TextSpan(
                      text: item.notes,
                      style: sans(14, color: LemariColors.soft),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            if (item.status == null) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: PillButton(
                  item.reminderEnabled
                      ? 'Simpan dari pengingat'
                      : 'Aktifkan pengingat',
                  style: PillStyle.outline,
                  height: 38,
                  onPressed: _busy ? null : _toggleReminder,
                ),
              ),
              const SizedBox(height: 36),
              const SerifTitle('Mau diapakan', 'barang ini?', size: 28),
              const SizedBox(height: 16),
              _ActionCard(
                icon: Icons.north_east,
                title: 'Jual',
                text: 'Pasang di Marketplace. Foto dan data barang ini langsung terisi.',
                link: 'Atur jualan →',
                onTap: _busy ? null : _sell,
              ),
              _ActionCard(
                icon: Icons.favorite,
                title: 'Donasikan',
                text: 'Kirim ke lembaga yang sedang membutuhkannya.',
                link: 'Pilih lembaga →',
                highlighted: true,
                onTap: _busy ? null : _donate,
              ),
              _ActionCard(
                icon: Icons.home_outlined,
                title: 'Simpan',
                text: 'Barang tetap berada di lemarimu.',
                link: 'Simpan di lemari →',
                onTap: () => Navigator.pop(context),
              ),
            ] else
              _StatusBox(
                status: item.status!,
                onEditListing: _busy ? null : _sell,
              ),
          ],
        ),
      ),
    );
  }
}

// Data barang dua kolom dengan garis di atas tiap isian
class _InfoGrid extends StatelessWidget {
  final List<(String, String)> rows;

  const _InfoGrid(this.rows);

  @override
  Widget build(BuildContext context) {
    Widget cell((String, String) row) => Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: LemariColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(row.$1, style: sans(13, color: LemariColors.muted)),
          const SizedBox(height: 6),
          Text(row.$2, style: sans(15, weight: FontWeight.w600)),
        ],
      ),
    );
    return Column(
      children: [
        for (var i = 0; i < rows.length; i += 2)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: cell(rows[i])),
              const SizedBox(width: 16),
              Expanded(
                child: i + 1 < rows.length
                    ? cell(rows[i + 1])
                    : const SizedBox(),
              ),
            ],
          ),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final String link;
  final bool highlighted;
  final VoidCallback? onTap;

  const _ActionCard({
    required this.icon,
    required this.title,
    required this.text,
    required this.link,
    required this.onTap,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: LemariColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: highlighted
                ? LemariColors.maroon
                : LemariColors.borderStrong,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: LemariColors.tile,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 16, color: LemariColors.ink),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: serif(24)),
                      const SizedBox(height: 6),
                      Text(
                        text,
                        style: sans(14, color: LemariColors.soft, height: 1.5),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        link,
                        style: sans(
                          14,
                          weight: FontWeight.w600,
                          color: highlighted
                              ? LemariColors.maroon
                              : LemariColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Barang yang sudah dijual/didonasikan: kotak status ("Dijual · Ubah iklan →")
class _StatusBox extends StatelessWidget {
  final ItemStatus status;
  final VoidCallback? onEditListing;

  const _StatusBox({required this.status, required this.onEditListing});

  @override
  Widget build(BuildContext context) {
    final listed =
        status.kind == 'dijual' &&
        status.label == 'Dijual'; // tayang, belum terjual
    final note = switch ((status.kind, status.label)) {
      ('dijual', 'Dijual') => null,
      ('dijual', _) => 'Barang ini sudah terjual lewat Marketplace.',
      _ => 'Lihat perkembangan donasinya di menu Donasi.',
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: LemariColors.tile,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(status.label, style: sans(15, weight: FontWeight.w700)),
          const SizedBox(height: 6),
          if (listed)
            InkWell(
              onTap: onEditListing,
              child: Text(
                'Ubah iklan di Marketplace →',
                style: sans(
                  14,
                  color: LemariColors.ink,
                ).copyWith(decoration: TextDecoration.underline),
              ),
            )
          else
            Text(note!, style: sans(14, color: LemariColors.soft)),
        ],
      ),
    );
  }
}
