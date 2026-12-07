// Jual barang lemari di Marketplace (GET/POST /lemari/api/barang/<id>/jual/), sesuai desain Figma
// "App · Lemari · jual barang ini" (+ error dan "Barang tayang"). Isian & aturan sama dengan /lemari/jual/ di web;
// barang yang sudah tayang cukup diubah iklannya.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../impact/widgets.dart' show ErrorView;
import '../lemari_api.dart';
import '../models.dart';
import '../style.dart';
import '../widgets.dart';

const _maxPhotos = 4; // sama dengan Marketplace

class LemariSellPage extends StatefulWidget {
  final WardrobeItem item;

  const LemariSellPage({super.key, required this.item});

  @override
  State<LemariSellPage> createState() => _LemariSellPageState();
}

class _LemariSellPageState extends State<LemariSellPage> {
  late Future<SellForm> _future;

  LemariApi get _api => LemariApi(context.read<CookieRequest>());

  @override
  void initState() {
    super.initState();
    _future = _api.sellForm(widget.item.id);
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: lemariTheme(context),
      child: FutureBuilder<SellForm>(
        future: _future,
        builder: (context, snapshot) {
          final form = snapshot.data;
          if (form != null && form.blocked == null) {
            return _SellForm(item: widget.item, form: form);
          }
          return Scaffold(
            appBar: AppBar(
              toolbarHeight: 64,
              titleSpacing: 0,
              title: const SerifTitle('Jual barang', 'ini', size: 30),
            ),
            body: snapshot.hasError
                ? ErrorView(
                    error: lemariErrorMessage(
                      snapshot.error!,
                      fallback: 'Gagal memuat formulir jual. Periksa koneksi internetmu lalu coba lagi.',
                    ),
                    onRetry: () =>
                        setState(() => _future = _api.sellForm(widget.item.id)),
                  )
                : form == null
                ? const Center(child: CircularProgressIndicator())
                : _Blocked(form.blocked!),
          );
        },
      ),
    );
  }
}

class _Blocked extends StatelessWidget {
  final String message;

  const _Blocked(this.message);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.info_outline, size: 40, color: LemariColors.muted),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: sans(15, color: LemariColors.soft),
            ),
            const SizedBox(height: 20),
            PillButton(
              'Kembali',
              style: PillStyle.outline,
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _SellForm extends StatefulWidget {
  final WardrobeItem item;
  final SellForm form;

  const _SellForm({required this.item, required this.form});

  @override
  State<_SellForm> createState() => _SellFormState();
}

class _SellFormState extends State<_SellForm> {
  final _formKey = GlobalKey<FormState>();
  final _scroll = ScrollController();
  late final Map<String, dynamic> _initial = widget.form.values;
  late final _title = TextEditingController(text: '${_initial['title'] ?? ''}');
  late final _notes = TextEditingController(
    text: '${_initial['condition_notes'] ?? ''}',
  );
  late final _price = TextEditingController(text: '${_initial['price'] ?? ''}');
  late final _weight = TextEditingController(
    text: '${_initial['weight'] ?? ''}',
  );
  late final _shippedFrom = TextEditingController(
    text: '${_initial['shipped_from'] ?? ''}',
  );
  late String? _category = _known(
    _initial['category'],
    widget.form.categories.keys,
  );
  late String? _size = _known(_initial['size'], widget.form.sizes);
  late String? _condition = _known(
    _initial['condition'],
    widget.form.conditions.keys,
  );
  final List<PickedPhoto> _photos = [];
  bool _saving = false;
  bool _submitted = false;
  String? _banner;
  LemariApiException? _error;

  bool get _isEdit => widget.form.listingId != null;

  // nilai awal dipakai hanya kalau ada di daftar pilihan (mis. ukuran lama yang tidak standar dikosongkan)
  static String? _known(dynamic value, Iterable<String> options) =>
      options.contains(value) ? value as String : null;

  @override
  void dispose() {
    for (final controller in [_title, _notes, _price, _weight, _shippedFrom]) {
      controller.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _addPhotos() async {
    try {
      final remaining = _maxPhotos - _photos.length;
      if (remaining <= 0) return;
      final List<XFile> files;
      if (remaining == 1) {
        final file = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          maxWidth: 1600,
          imageQuality: 85,
        );
        files = file == null ? const [] : [file];
      } else {
        files = await ImagePicker().pickMultiImage(
          maxWidth: 1600,
          imageQuality: 85,
          limit: remaining,
        );
      }
      if (files.isEmpty) return;
      final picked = [for (final file in files) await pickedPhotoFrom(file)];
      if (!mounted) return;
      setState(() => _photos.addAll(picked.take(_maxPhotos - _photos.length)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Tidak bisa membuka galeri foto. Periksa izin akses foto lalu coba lagi.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _toTop() {
    if (_scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _submit() async {
    setState(() {
      _submitted = true;
      _error = null;
      _banner = null;
    });
    if (!_formKey.currentState!.validate() || _condition == null) {
      setState(
        () => _banner =
            'Lengkapi judul, kategori, ukuran, kondisi, harga, dan berat.',
      );
      _toTop();
      return;
    }
    setState(() => _saving = true);
    try {
      final result = await LemariApi(context.read<CookieRequest>())
          .sell(widget.item.id, {
            'title': _title.text.trim(),
            'category': _category!,
            'size': _size!,
            'condition': _condition!,
            'condition_notes': _notes.text.trim(),
            'price': _price.text.trim(),
            'weight': _weight.text.trim(),
            'shipped_from': _shippedFrom.text.trim(),
          }, photos: _photos);
      if (!mounted) return;
      // Ganti halaman form dengan "Barang tayang"; hasilnya tetap sampai ke halaman detail
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => LemariSellSuccessPage(
            result: result,
            title: _title.text.trim(),
            price: int.tryParse(_price.text.trim()) ?? 0,
            condition: widget.form.conditions[_condition] ?? '',
            category: widget.form.categories[_category] ?? '',
            photo: _photos.isEmpty ? null : _photos.first,
          ),
        ),
        result: result,
      );
    } on LemariApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _banner = error.message;
      });
      _toTop();
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _banner = lemariErrorMessage(
          error,
          fallback: 'Tidak bisa menayangkan barang. Periksa koneksi internetmu lalu coba lagi.',
        ),
      );
      _toTop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final digitsOnly = [FilteringTextInputFormatter.digitsOnly];
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        titleSpacing: 0,
        title: SerifTitle(
          _isEdit ? 'Ubah iklan' : 'Jual barang',
          _isEdit ? 'barang' : 'ini',
          size: 30,
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        children: [
          Expanded(
            child: PillButton(
              _isEdit ? 'Simpan perubahan iklan' : 'Tayangkan',
              expand: true,
              height: 50,
              loading: _saving,
              onPressed: _saving ? null : _submit,
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        // Bukan ListView: semua isian harus tetap dibangun supaya validasi & pesan error-nya tidak hilang
        child: SingleChildScrollView(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_banner != null) ...[
                FormBanner(_banner!),
                const SizedBox(height: 16),
              ],
              // Foto utama: foto baru pertama, atau foto barang di lemari
              AspectRatio(
                aspectRatio: 0.72,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: ColoredBox(
                    color: LemariColors.surface,
                    child: _photos.isNotEmpty
                        ? Image.memory(_photos.first.bytes, fit: BoxFit.contain)
                        : LemariPhoto(
                            widget.item.photoUrl,
                            iconSize: 64,
                            fit: BoxFit.contain,
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _PhotoRow(
                photos: _photos,
                onAdd: _saving || _photos.length >= _maxPhotos
                    ? null
                    : _addPhotos,
                onRemove: _saving
                    ? null
                    : (photo) => setState(() => _photos.remove(photo)),
              ),
              FieldHint(
                _error?.fieldError('photos') ??
                    'Tambahkan foto bagian yang cacat, kalau ada. Maksimal $_maxPhotos foto.'
                        '${_photos.isEmpty ? (_isEdit ? ' Tanpa foto baru, foto iklan lama tetap dipakai.' : ' Tanpa foto baru, foto barang di lemari yang dipakai.') : ''}',
                color: _error?.fieldError('photos') != null
                    ? LemariColors.maroon
                    : LemariColors.soft,
              ),
              const SizedBox(height: 20),
              const FieldLabel('Judul', required: true),
              TextFormField(
                controller: _title,
                maxLength: 160,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Contoh: Blazer wol abu, ukuran M',
                  counterText: '',
                  errorText: _error?.fieldError('title'),
                ),
                validator: (value) =>
                    (value ?? '').trim().isEmpty ? 'Isi judul barang.' : null,
              ),
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const FieldLabel('Kategori', required: true),
                        DropdownButtonFormField<String>(
                          initialValue: _category,
                          isExpanded: true,
                          hint: const Text('Pilih'),
                          decoration: InputDecoration(
                            errorText: _error?.fieldError('category'),
                          ),
                          items: [
                            for (final entry in widget.form.categories.entries)
                              DropdownMenuItem(
                                value: entry.key,
                                child: Text(entry.value),
                              ),
                          ],
                          onChanged: (value) =>
                              setState(() => _category = value),
                          validator: (value) =>
                              value == null ? 'Pilih kategori.' : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const FieldLabel('Ukuran', required: true),
                        DropdownButtonFormField<String>(
                          initialValue: _size,
                          isExpanded: true,
                          hint: const Text('Pilih'),
                          decoration: InputDecoration(
                            errorText: _error?.fieldError('size'),
                          ),
                          items: [
                            for (final size in widget.form.sizes)
                              DropdownMenuItem(value: size, child: Text(size)),
                          ],
                          onChanged: (value) => setState(() => _size = value),
                          validator: (value) =>
                              value == null ? 'Pilih ukuran.' : null,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const FieldLabel('Kondisi', required: true),
              OptionPills(
                options: [
                  for (final entry in widget.form.conditions.entries)
                    (entry.key, entry.value),
                ],
                selected: _condition,
                onSelected: (value) => setState(() => _condition = value),
              ),
              if ((_submitted && _condition == null) ||
                  _error?.fieldError('condition') != null)
                FieldHint(
                  _error?.fieldError('condition') ?? 'Pilih kondisi supaya pembeli tahu apa yang mereka dapat.',
                  color: LemariColors.maroon,
                ),
              const SizedBox(height: 20),
              const FieldLabel('Catatan kondisi'),
              TextFormField(
                controller: _notes,
                maxLength: 2000,
                minLines: 3,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Contoh: ada noda kecil di lengan',
                  counterText: '',
                  errorText: _error?.fieldError('condition_notes'),
                ),
              ),
              const SizedBox(height: 20),
              const FieldLabel('Harga', required: true),
              TextFormField(
                controller: _price,
                keyboardType: TextInputType.number,
                inputFormatters: digitsOnly,
                onChanged: (_) =>
                    setState(() {}), // "Rp " baru muncul setelah ada angka
                decoration: InputDecoration(
                  hintText: 'Rp 0',
                  prefixText: _price.text.isEmpty ? null : 'Rp ',
                  errorText: _error?.fieldError('price'),
                ),
                validator: (value) => (int.tryParse(value ?? '') ?? 0) < 1000
                    ? 'Isi harga minimal Rp1.000.'
                    : null,
              ),
              const SizedBox(height: 20),
              const FieldLabel('Berat (gram)', required: true),
              TextFormField(
                controller: _weight,
                keyboardType: TextInputType.number,
                inputFormatters: digitsOnly,
                decoration: InputDecoration(
                  hintText: '800',
                  errorText: _error?.fieldError('weight'),
                ),
                validator: (value) => (int.tryParse(value ?? '') ?? 0) <= 0
                    ? 'Isi berat barang.'
                    : null,
              ),
              const FieldHint('Dipakai untuk menghitung ongkir'),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Divider(color: LemariColors.border),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Dikirim dari',
                          style: sans(14, color: LemariColors.soft),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _shippedFrom,
                          maxLength: 120,
                          decoration: InputDecoration(
                            hintText: 'Contoh: Rumah · Depok',
                            counterText: '',
                            errorText: _error?.fieldError('shipped_from'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  SizedBox(
                    width: 64,
                    child: Text(
                      'Ongkir dihitung nanti',
                      style: sans(13, color: LemariColors.muted, height: 1.5),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Foto tambahan: thumbnail foto baru + ubin "+ Foto" bergaris putus-putus
class _PhotoRow extends StatelessWidget {
  final List<PickedPhoto> photos;
  final VoidCallback? onAdd;
  final ValueChanged<PickedPhoto>? onRemove;

  const _PhotoRow({
    required this.photos,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 96,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final photo in photos) ...[
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 96,
                    height: 96,
                    child: ColoredBox(
                      color: LemariColors.tile,
                      child: Image.memory(photo.bytes, fit: BoxFit.cover),
                    ),
                  ),
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: InkWell(
                    onTap: onRemove == null ? null : () => onRemove!(photo),
                    customBorder: const CircleBorder(),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        size: 14,
                        color: LemariColors.ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
          ],
          if (photos.length < _maxPhotos)
            SizedBox(
              width: 96,
              child: DashedBox(
                radius: 12,
                child: InkWell(
                  onTap: onAdd,
                  borderRadius: BorderRadius.circular(12),
                  child: Center(
                    child: Text(
                      '+ Foto',
                      style: sans(15, color: LemariColors.soft),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// "Barang tayang": konfirmasi sesudah barang ditayangkan di Marketplace (jual_sukses.html di web)
class LemariSellSuccessPage extends StatelessWidget {
  final SellResult result;
  final String title;
  final int price;
  final String condition;
  final String category;
  final PickedPhoto?
  photo; // foto baru pertama; kalau tidak ada, foto barang di lemari

  const LemariSellSuccessPage({
    super.key,
    required this.result,
    required this.title,
    required this.price,
    required this.condition,
    required this.category,
    this.photo,
  });

  @override
  Widget build(BuildContext context) {
    final rows = [
      ('Harga', rupiah(price)),
      ('Kondisi', condition),
      ('Tampil di', 'Marketplace · $category'),
    ];
    return Theme(
      data: lemariTheme(context),
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 64,
          automaticallyImplyLeading: false,
          title: const Text('Barang tayang'),
          actions: [
            IconButton(
              tooltip: 'Tutup',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
          children: [
            AspectRatio(
              aspectRatio: 1.1,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: ColoredBox(
                  color: LemariColors.tile,
                  child: photo != null
                      ? Image.memory(photo!.bytes, fit: BoxFit.contain)
                      : LemariPhoto(
                          result.item.photoUrl,
                          iconSize: 64,
                          fit: BoxFit.contain,
                        ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: LemariColors.ink,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: Colors.white, size: 20),
              ),
            ),
            const SizedBox(height: 16),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '$title sudah ', style: serif(34)),
                  TextSpan(
                    text: 'tayang',
                    style: serif(34, italic: true, color: LemariColors.maroon),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Barangmu sudah tampil di Marketplace dan Jualanku. '
              'Kamu dapat +10 poin dampak setelah barang ini terjual.',
              style: sans(15, color: LemariColors.soft, height: 1.5),
            ),
            const SizedBox(height: 16),
            for (final (label, value) in rows)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: LemariColors.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: sans(14, color: LemariColors.muted),
                      ),
                    ),
                    Text(value, style: sans(14, weight: FontWeight.w600)),
                  ],
                ),
              ),
            const SizedBox(height: 20),
            PillButton(
              'Kembali ke barang',
              expand: true,
              height: 50,
              onPressed: () => Navigator.pop(context),
            ),
            const SizedBox(height: 12),
            PillButton(
              'Ubah iklan',
              style: PillStyle.outline,
              expand: true,
              height: 50,
              onPressed: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => LemariSellPage(item: result.item),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
