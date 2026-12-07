// Jualanku (Figma 06 Mobile): barang yang kujual, pesanan masuk, tambah/ubah/hapus barang
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../marketplace_api.dart';
import '../models.dart';
import '../widgets.dart';
import 'orders_page.dart';
import 'product_detail_page.dart';

class JualankuPage extends StatefulWidget {
  const JualankuPage({super.key});

  @override
  State<JualankuPage> createState() => _JualankuPageState();
}

class _JualankuPageState extends State<JualankuPage> {
  late final MarketplaceApi _api;
  late Future<SellerDashboard> _data;

  @override
  void initState() {
    super.initState();
    _api = MarketplaceApi(context.read<CookieRequest>());
    _data = _api.myProducts();
  }

  void _reload() => setState(() => _data = _api.myProducts());

  Future<void> _open(Widget page) async {
    await Navigator.push(context, marketRoute(page));
    _reload(); // barang / status pesanan bisa berubah di halaman itu
  }

  Future<void> _delete(Product p) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await confirmDelete(context, p)) return;
    try {
      await _api.deleteProduct(p.id);
      messenger.showSnackBar(SnackBar(content: Text('${p.name} dihapus dari marketplace.')));
      _reload();
    } on MarketplaceApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Widget _section(String text, String accent) => Padding(
        padding: const EdgeInsets.only(top: 28, bottom: 4),
        child: MarketTitle(text, accent, size: 24),
      );

  Widget _productRow(Product p, List<Widget> actions) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          ClipRRect(borderRadius: BorderRadius.circular(12), child: ProductPhoto(p.photo, size: 60)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: sans(14, weight: FontWeight.w600)),
              Text('${p.priceLabel} · ${p.conditionLabel} · ${p.city}',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: sans(12, color: MarketColors.inkMuted)),
            ]),
          ),
          ...actions,
        ]),
      );

  Widget _orderRow(Order o) => InkWell(
        onTap: () => _open(OrderDetailPage(orderId: o.id)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [
            ClipRRect(
                borderRadius: BorderRadius.circular(12), child: ProductPhoto(o.items.firstOrNull?.photo ?? '', size: 60)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('#${o.code}', style: mono(11, color: MarketColors.ink)),
                Text('${o.items.length} barang untuk @${o.buyer}', style: sans(14, weight: FontWeight.w600)),
                Text(rupiah(o.total), style: sans(12, color: MarketColors.inkMuted)),
              ]),
            ),
            StatusPill(o.statusShort),
          ]),
        ),
      );

  Widget _smallPill(String label, VoidCallback onTap, {bool danger = false}) => Padding(
        padding: const EdgeInsets.only(left: 6),
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 32),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            foregroundColor: danger ? MarketColors.maroon : MarketColors.ink,
            side: BorderSide(color: danger ? MarketColors.maroon : MarketColors.borderStrong),
            textStyle: sans(12, weight: FontWeight.w600),
          ),
          child: Text(label),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const MarketTitle('Barang', 'jualanku', size: 24),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: PillButton('+ Jual barang', height: 36, onPressed: () => _open(const ProductFormPage())),
          ),
        ],
      ),
      body: AsyncView<SellerDashboard>(
        future: _data,
        onRetry: _reload,
        builder: (d) {
          if (d.available.isEmpty && d.drafts.isEmpty && d.sold.isEmpty && d.toHandle.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const MarketTitle('Belum ada barang', 'dijual', size: 28),
                  const SizedBox(height: 8),
                  Text('Pasang barang preloved-mu supaya ada yang memakainya lagi.',
                      textAlign: TextAlign.center, style: sans(14, color: MarketColors.inkMuted)),
                  const SizedBox(height: 20),
                  PillButton('+ Jual barang pertama', onPressed: () => _open(const ProductFormPage())),
                ]),
              ),
            );
          }
          final counts = d.saleCounts.where((c) => c.$2 > 0);
          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _data;
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              children: [
                if (counts.isNotEmpty)
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final (label, n) in counts)
                      Chip(label: Text('$label $n', style: chipLabel(false))),
                  ]),
                if (d.toHandle.isNotEmpty) ...[
                  _section('Perlu', 'diproses'),
                  Text('Perbarui status supaya pembeli tahu.', style: sans(13, color: MarketColors.inkMuted)),
                  for (final o in d.toHandle) _orderRow(o),
                ],
                if (d.drafts.isNotEmpty) ...[
                  _section('Draf', 'tersimpan'),
                  for (final p in d.drafts)
                    _productRow(p, [
                      _smallPill('Lanjutkan', () => _open(ProductFormPage(product: p))),
                      _smallPill('Hapus', () => _delete(p), danger: true),
                    ]),
                ],
                if (d.available.isNotEmpty) ...[
                  _section('Sedang', 'dijual'),
                  for (final p in d.available)
                    _productRow(p, [
                      _smallPill('Edit', () => _open(ProductFormPage(product: p))),
                      _smallPill('Hapus', () => _delete(p), danger: true),
                    ]),
                ],
                if (d.sold.isNotEmpty) ...[
                  _section('Sudah', 'terjual'),
                  for (final p in d.sold) _productRow(p, [const StatusPill('Terjual')]),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

// Konfirmasi hapus barang (Figma 06 · Hapus), dipakai Jualanku dan detail barang sendiri
Future<bool> confirmDelete(BuildContext context, Product p) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: MarketColors.paper,
        title: Text('Hapus ${p.name}?', style: serif(24)),
        content: Text('Barang dihapus dari marketplace. Tindakan ini tidak bisa dibatalkan.', style: sans(14)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: MarketColors.maroon, minimumSize: const Size(0, 40)),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    ) ??
    false;

// Form jual / ubah barang (Figma 06 · Jual barang, Ubah barang). Aturan isian sama dengan ProductForm di web.
class ProductFormPage extends StatefulWidget {
  final Product? product; // null = barang baru

  const ProductFormPage({super.key, this.product});

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  static const _maxPhotos = 4; // sama dengan MAX_PHOTOS di web

  late final MarketplaceApi _api;
  late final Future<SellerDashboard> _choices; // kategori, kondisi, ukuran dari server
  late final _name = TextEditingController(text: widget.product?.name);
  late final _note = TextEditingController(text: widget.product?.conditionNote);
  late final _price = TextEditingController(text: widget.product == null ? '' : '${widget.product!.price}');
  late final _weight = TextEditingController(text: widget.product?.weightGrams?.toString());
  late final _city = TextEditingController(text: widget.product?.city);
  late String _category = widget.product?.category ?? '';
  late String _size = widget.product?.size ?? '';
  late String _condition = widget.product?.condition ?? '';
  final List<PickedPhoto> _photos = [];
  Map<String, List<String>> _errors = {};
  bool _busy = false;

  bool get _editing => widget.product != null;
  bool get _editingLive => _editing && !widget.product!.isDraft;

  @override
  void initState() {
    super.initState();
    _api = MarketplaceApi(context.read<CookieRequest>());
    _choices = _api.myProducts().then((d) {
      // barang baru: kota asal sama dengan barang terakhir, seperti di web
      final last = [...d.available, ...d.drafts, ...d.sold].firstOrNull;
      if (_city.text.isEmpty && last != null) _city.text = last.city;
      return d;
    });
  }

  @override
  void dispose() {
    for (final c in [_name, _note, _price, _weight, _city]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _addPhotos() async {
    final files = await ImagePicker().pickMultiImage(maxWidth: 1600, imageQuality: 85, limit: _maxPhotos);
    final picked = [for (final f in files) PickedPhoto(await f.readAsBytes(), f.name)];
    if (mounted) setState(() => _photos.addAll(picked.take(_maxPhotos - _photos.length)));
  }

  Future<void> _save({required bool draft}) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final saved = await _api.saveProduct({
        'name': _name.text.trim(),
        'category': _category,
        'size': _size,
        'condition': _condition,
        'condition_note': _note.text.trim(),
        'price': _price.text.trim(),
        'weight_grams': _weight.text.trim(),
        'city': _city.text.trim(),
        if (draft) 'action': 'draft',
      }, _photos, id: widget.product?.id);
      if (!mounted) return;
      if (draft || _editingLive) {
        messenger.showSnackBar(SnackBar(content: Text(draft ? 'Draf ${saved.name} disimpan.' : 'Perubahan disimpan.')));
        Navigator.pop(context, true);
      } else {
        Navigator.pushReplacement(context, marketRoute(ProductPublishedPage(product: saved)));
      }
    } on MarketplaceApiException catch (e) {
      setState(() => _errors = e.fieldErrors);
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _error(String field) => _errors[field]?.join(' ');

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 6),
        child: Text(text, style: sans(13, weight: FontWeight.w600)),
      );

  Widget _photoTiles() {
    final existing = _photos.isEmpty && _editing ? [widget.product!.photo] : <String>[];
    Widget tile(Widget child) => Container(
          width: 76,
          height: 76,
          margin: const EdgeInsets.only(right: 8),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: MarketColors.borderStrong),
          ),
          child: child,
        );
    return SizedBox(
      height: 76,
      child: ListView(scrollDirection: Axis.horizontal, children: [
        if (_photos.length < _maxPhotos)
          InkWell(
            onTap: _addPhotos,
            child: tile(Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.add_a_photo_outlined, size: 20),
              Text('Tambah foto', style: sans(10)),
            ])),
          ),
        for (final url in existing) tile(ProductPhoto(url)),
        for (var i = 0; i < _photos.length; i++)
          tile(Stack(fit: StackFit.expand, children: [
            Image.memory(_photos[i].bytes, fit: BoxFit.cover),
            Positioned(
              top: 2,
              right: 2,
              child: GestureDetector(
                onTap: () => setState(() => _photos.removeAt(i)),
                child: const CircleAvatar(
                    radius: 10, backgroundColor: Colors.white, child: Icon(Icons.close, size: 14, color: MarketColors.ink)),
              ),
            ),
          ])),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final badFields = _errors.length;
    return Scaffold(
      appBar: AppBar(
        title: _editingLive ? const MarketTitle('Ubah', 'barang', size: 24) : const MarketTitle('Jual', 'barang', size: 24),
      ),
      body: AsyncView<SellerDashboard>(
        future: _choices,
        onRetry: () => Navigator.pop(context),
        builder: (d) => Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                if (badFields > 0)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0x14731A24),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: MarketColors.maroon),
                    ),
                    child: Text('$badFields kolom perlu diperbaiki sebelum barang tayang.',
                        style: sans(13, weight: FontWeight.w600, color: MarketColors.maroon)),
                  ),
                _label('Foto (maks. $_maxPhotos)'),
                Text(_editing ? 'Foto baru menggantikan semua foto lama.' : 'Foto pertama jadi sampul.',
                    style: sans(12, color: MarketColors.inkMuted)),
                const SizedBox(height: 8),
                _photoTiles(),
                if (_error('photos') != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(_error('photos')!, style: sans(12, color: MarketColors.maroon)),
                  ),
                _label('Judul'),
                TextField(
                  controller: _name,
                  decoration: InputDecoration(hintText: 'Contoh: Blazer wol abu, ukuran M', errorText: _error('name')),
                ),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    flex: 3,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _label('Kategori'),
                      DropdownButtonFormField<String>(
                        initialValue: _category.isEmpty ? null : _category,
                        hint: const Text('Pilih kategori'),
                        isExpanded: true,
                        decoration: InputDecoration(errorText: _error('category')),
                        items: [for (final c in d.categories) DropdownMenuItem(value: c.value, child: Text(c.label))],
                        onChanged: (v) => setState(() => _category = v ?? ''),
                      ),
                    ]),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _label('Ukuran'),
                      DropdownButtonFormField<String>(
                        initialValue: _size,
                        isExpanded: true,
                        items: [
                          const DropdownMenuItem(value: '', child: Text('Pilih')),
                          for (final s in {if (_size.isNotEmpty) _size, ...d.sizes})
                            DropdownMenuItem(value: s, child: Text(s)),
                        ],
                        onChanged: (v) => setState(() => _size = v ?? ''),
                      ),
                    ]),
                  ),
                ]),
                _label('Kondisi'),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final c in d.conditions)
                    ChoiceChip(
                      label: Text(c.label, style: chipLabel(_condition == c.value)),
                      selected: _condition == c.value,
                      onSelected: (_) => setState(() => _condition = c.value),
                    ),
                ]),
                if (_error('condition') != null)
                  Text(_error('condition')!, style: sans(12, color: MarketColors.maroon)),
                _label('Catatan kondisi'),
                TextField(
                  controller: _note,
                  maxLines: 2,
                  decoration: InputDecoration(
                      hintText: 'Contoh: kancing kedua sedikit longgar', errorText: _error('condition_note')),
                ),
                _label('Harga'),
                TextField(
                  controller: _price,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(prefixText: 'Rp ', hintText: 'Minimal 1.000', errorText: _error('price')),
                ),
                _label('Berat (gram)'),
                TextField(
                  controller: _weight,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                      hintText: 'Contoh: 800',
                      helperText: 'Dipakai untuk menghitung ongkir',
                      errorText: _error('weight_grams')),
                ),
                _label('Dikirim dari'),
                TextField(
                  controller: _city,
                  decoration: InputDecoration(hintText: 'Contoh: Jakarta Selatan', errorText: _error('city')),
                ),
              ],
            ),
          ),
          Container(
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: MarketColors.border))),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _editingLive
                    ? SizedBox(
                        width: double.infinity,
                        child: PillButton(_busy ? 'Menyimpan…' : 'Simpan perubahan',
                            onPressed: _busy ? null : () => _save(draft: false)),
                      )
                    : Row(children: [
                        Expanded(
                          child: PillButton('Simpan draf',
                              style: PillStyle.outline, onPressed: _busy ? null : () => _save(draft: true)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: PillButton(_busy ? 'Menyimpan…' : 'Jual sekarang',
                              onPressed: _busy ? null : () => _save(draft: false)),
                        ),
                      ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

// Setelah barang tayang (Figma 06 · Berhasil dipasang)
class ProductPublishedPage extends StatelessWidget {
  final Product product;

  const ProductPublishedPage({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    Widget row(String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            SizedBox(width: 90, child: Text(label, style: sans(13, color: MarketColors.inkMuted))),
            Expanded(child: Text(value, style: sans(14, weight: FontWeight.w500))),
          ]),
        );
    return Scaffold(
      appBar: AppBar(title: const MarketTitle('Berhasil', 'dipasang', size: 24)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(aspectRatio: 1, child: ProductPhoto(product.photo)),
          ),
          const SizedBox(height: 20),
          Text('BERHASIL DIPASANG', style: mono(11)),
          const SizedBox(height: 6),
          const MarketTitle('Barangmu sudah', 'masuk Marketplace', size: 28),
          const SizedBox(height: 8),
          Text('Pembeli sudah bisa menemukannya di katalog.', style: sans(14, color: MarketColors.inkMuted)),
          const SizedBox(height: 16),
          row('Judul', product.name),
          row('Harga', product.priceLabel),
          row('Kondisi', product.conditionLabel),
          row('Kategori', product.categoryLabel),
          const SizedBox(height: 24),
          PillButton(
            'Lihat di marketplace',
            onPressed: () => Navigator.pushReplacement(context, marketRoute(ProductDetailPage(productId: product.id))),
          ),
          const SizedBox(height: 10),
          PillButton('Ke Jualanku', style: PillStyle.outline, onPressed: () => Navigator.pop(context)),
        ],
      ),
    );
  }
}
