// Form tambah / ubah barang Lemari (POST /lemari/api/barang/, PATCH /lemari/api/barang/<id>/),
// sesuai desain Figma "App · B1 Tambah barang" (+ keadaan error dan sesudah "Simpan & tambah lagi").
// Isian & batas karakter sama dengan form web (lemari/templates/lemari/tambah_barang.html).
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../lemari_api.dart';
import '../models.dart';
import '../style.dart';
import '../widgets.dart';

class LemariFormPage extends StatefulWidget {
  final LemariSummary
  options; // pilihan kategori, ukuran, dan "terakhir dipakai" dari server
  final WardrobeItem? item; // null = tambah barang baru

  const LemariFormPage({super.key, required this.options, this.item});

  @override
  State<LemariFormPage> createState() => _LemariFormPageState();
}

class _LemariFormPageState extends State<LemariFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _scroll = ScrollController();
  late final _name = TextEditingController(text: widget.item?.name);
  late final _color = TextEditingController(text: widget.item?.color);
  late final _notes = TextEditingController(text: widget.item?.notes);
  late String? _category =
      widget.options.categories.containsKey(widget.item?.category)
      ? widget.item?.category
      : null;
  late String _size = widget.item?.size ?? '';
  late String? _lastUsed = widget.item?.lastUsed;
  late String _purchasedAt = widget.item?.purchasedAt ?? '';
  PickedPhoto? _photo;
  bool _saving = false;
  int _resets =
      0; // dropdown dibuat ulang (kosong) setelah "Simpan & tambah lagi"
  bool _submitted =
      false; // tampilkan error isian wajib setelah mencoba menyimpan
  String? _banner; // "Lengkapi ..." atau error umum dari server
  String? _saved; // "Blazer wol abu berhasil ditambahkan ke lemarimu."
  LemariApiException? _error; // error per field dari server

  bool get _isEdit => widget.item != null;

  @override
  void dispose() {
    _name.dispose();
    _color.dispose();
    _notes.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (file == null) return;
      final photo = await pickedPhotoFrom(file);
      if (!mounted) return;
      setState(() => _photo = photo);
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

  Future<void> _pickMonth() async {
    final now = DateTime.now();
    final current = DateTime.tryParse('$_purchasedAt-01');
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(1980),
      lastDate: now,
      initialDatePickerMode: DatePickerMode.year,
      helpText: 'Kapan dibeli? (bulan & tahun)',
    );
    if (!mounted) return;
    if (picked != null) {
      setState(
        () => _purchasedAt =
            '${picked.year}-${picked.month.toString().padLeft(2, '0')}',
      );
    }
  }

  bool get _photoMissing => !_isEdit && _photo == null;

  // addAnother: "Simpan & tambah lagi" -> form dikosongkan, tetap di halaman ini
  Future<void> _save({bool addAnother = false}) async {
    setState(() {
      _submitted = true;
      _error = null;
      _saved = null;
      _banner = null;
    });
    final valid = _formKey.currentState!.validate();
    if (!valid || _photoMissing || _lastUsed == null) {
      setState(
        () => _banner =
            'Lengkapi foto, nama barang, kategori, dan terakhir dipakai.',
      );
      _scrollToTop();
      return;
    }
    setState(() => _saving = true);
    try {
      final saved = await LemariApi(context.read<CookieRequest>()).saveItem(
        {
          'name': _name.text.trim(),
          'category': _category!,
          'size': _size,
          'last_used': _lastUsed!,
          'color': _color.text.trim(),
          'purchased_at': _purchasedAt,
          'notes': _notes.text.trim(),
        },
        id: widget.item?.id,
        photo: _photo,
      );
      if (!mounted) return;
      if (addAnother) {
        _resetForm();
        setState(
          () => _saved = '${saved.name} berhasil ditambahkan ke lemarimu.',
        );
        _scrollToTop();
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit
                ? '${saved.name} berhasil diubah.'
                : '${saved.name} berhasil ditambahkan ke lemarimu.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.pop(context, saved);
    } on LemariApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _banner = error.message;
      });
      _scrollToTop();
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _banner = lemariErrorMessage(
          error,
          fallback: 'Tidak bisa menyimpan barang. Periksa koneksi internetmu lalu coba lagi.',
        ),
      );
      _scrollToTop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _resetForm() {
    _name.clear();
    _color.clear();
    _notes.clear();
    _formKey.currentState?.reset();
    _category = null;
    _size = '';
    _lastUsed = null;
    _purchasedAt = '';
    _photo = null;
    _submitted = false;
    _resets++;
  }

  void _scrollToTop() {
    if (_scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sizes = [
      if (_size.isNotEmpty && !widget.options.sizes.contains(_size)) _size,
      ...widget.options.sizes,
    ];
    return Theme(
      data: lemariTheme(context),
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 64,
          titleSpacing: 0,
          title: SerifTitle(_isEdit ? 'Ubah' : 'Tambah', 'barang', size: 30),
        ),
        bottomNavigationBar: BottomActionBar(
          children: [
            InkWell(
              onTap: _saving ? null : () => Navigator.pop(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Batal',
                  style: sans(14)
                      .copyWith(decoration: TextDecoration.underline),
                ),
              ),
            ),
            const SizedBox(width: 12),
            if (!_isEdit) ...[
              Expanded(
                child: PillButton(
                  'Simpan & tambah lagi',
                  style: PillStyle.outline,
                  onPressed: _saving ? null : () => _save(addAnother: true),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: PillButton(
                _isEdit ? 'Simpan perubahan' : 'Simpan ke lemari',
                loading: _saving,
                onPressed: _saving ? null : _save,
              ),
            ),
          ],
        ),
        body: Form(
          key: _formKey,
          // Bukan ListView: semua isian harus tetap dibangun supaya validasi & pesan error-nya tidak hilang
          child: SingleChildScrollView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Cukup isi detail barang yang ingin kamu simpan.',
                  style: sans(14, color: LemariColors.soft),
                ),
                const SizedBox(height: 16),
                if (_saved != null) ...[
                  FormBanner(_saved!, error: false),
                  const SizedBox(height: 16),
                ],
                if (_banner != null) ...[
                  FormBanner(_banner!),
                  const SizedBox(height: 16),
                ],
                _PhotoSquare(
                  photo: _photo,
                  existingUrl: widget.item?.photoUrl,
                  missing: _submitted && _photoMissing,
                  onTap: _saving ? null : _pickPhoto,
                ),
                FieldHint(
                  _error?.fieldError('photo') ??
                      'Tambahkan foto barang yang jelas.',
                  color: _error?.fieldError('photo') != null
                      ? LemariColors.maroon
                      : LemariColors.soft,
                ),
                const SizedBox(height: 20),
                const FieldLabel('Nama barang', required: true),
                TextFormField(
                  controller: _name,
                  maxLength: 160,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'Contoh: Jaket denim biru',
                    counterText: '',
                    errorText: _error?.fieldError('name'),
                  ),
                  validator: (value) =>
                      (value ?? '').trim().isEmpty ? 'Isi nama barang.' : null,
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
                            key: ValueKey('kategori-$_resets'),
                            initialValue:
                                widget.options.categories.containsKey(_category)
                                ? _category
                                : null,
                            isExpanded: true,
                            hint: const Text('Pilih kategori'),
                            decoration: InputDecoration(
                              errorText: _error?.fieldError('category'),
                            ),
                            items: [
                              for (final entry
                                  in widget.options.categories.entries)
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
                          const FieldLabel('Ukuran'),
                          DropdownButtonFormField<String>(
                            key: ValueKey('ukuran-$_resets'),
                            initialValue: _size.isEmpty ? null : _size,
                            isExpanded: true,
                            hint: const Text('Pilih'),
                            items: [
                              const DropdownMenuItem(
                                value: '',
                                child: Text('—'),
                              ),
                              for (final size in sizes)
                                DropdownMenuItem(
                                  value: size,
                                  child: Text(size),
                                ),
                            ],
                            onChanged: (value) =>
                                setState(() => _size = value ?? ''),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const FieldLabel('Terakhir dipakai', required: true),
                OptionPills(
                  options: [
                    for (final option in widget.options.lastUsedOptions)
                      (option, shortLastUsed(option)),
                  ],
                  selected: _lastUsed,
                  onSelected: (value) => setState(() => _lastUsed = value),
                ),
                if (_submitted && _lastUsed == null)
                  const FieldHint(
                    'Pilih kapan terakhir dipakai.',
                    color: LemariColors.maroon,
                  )
                else
                  FieldHint(
                    _error?.fieldError('last_used') ?? 'Kira-kira saja.',
                    color: _error?.fieldError('last_used') != null
                        ? LemariColors.maroon
                        : LemariColors.soft,
                  ),
                const SizedBox(height: 20),
                const FieldLabel('Warna'),
                TextFormField(
                  controller: _color,
                  maxLength: 80,
                  decoration: InputDecoration(
                    hintText: 'Contoh: abu tua',
                    counterText: '',
                    errorText: _error?.fieldError('color'),
                  ),
                ),
                const SizedBox(height: 20),
                const FieldLabel('Kapan dibeli'),
                InkWell(
                  onTap: _saving ? null : _pickMonth,
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      errorText: _error?.fieldError('purchased_at'),
                      suffixIcon: _purchasedAt.isEmpty
                          ? const Icon(Icons.calendar_month_outlined, size: 20)
                          : IconButton(
                              tooltip: 'Kosongkan',
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: _saving
                                  ? null
                                  : () => setState(() => _purchasedAt = ''),
                            ),
                    ),
                    child: Text(
                      _purchasedAt.isEmpty
                          ? 'Pilih bulan & tahun'
                          : monthLabel(_purchasedAt),
                      style: sans(
                        15,
                        color: _purchasedAt.isEmpty
                            ? LemariColors.muted
                            : LemariColors.ink,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const FieldLabel('Catatan'),
                TextFormField(
                  controller: _notes,
                  maxLength: 2000,
                  minLines: 3,
                  maxLines: 6,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'Contoh: kancing kedua sedikit longgar',
                    counterText: '',
                    errorText: _error?.fieldError('notes'),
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

// Kotak foto persegi bergaris putus-putus merah marun; pratinjau foto baru atau foto lama
class _PhotoSquare extends StatelessWidget {
  final PickedPhoto? photo;
  final String? existingUrl;
  final bool missing;
  final VoidCallback? onTap;

  const _PhotoSquare({
    required this.photo,
    required this.existingUrl,
    required this.missing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photo != null || existingUrl != null;
    return AspectRatio(
      aspectRatio: 1,
      child: DashedBox(
        color: missing ? LemariColors.maroon : LemariColors.dashed,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(1),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (photo != null)
                      ColoredBox(
                        color: LemariColors.tile,
                        child: Image.memory(photo!.bytes, fit: BoxFit.contain),
                      )
                    else if (existingUrl != null)
                      ColoredBox(
                        color: LemariColors.tile,
                        child: LemariPhoto(
                          existingUrl,
                          iconSize: 48,
                          fit: BoxFit.contain,
                        ),
                      )
                    else
                      Center(
                        child: Text(
                          '+ Foto barang',
                          style: sans(15, color: LemariColors.soft),
                        ),
                      ),
                    if (hasPhoto)
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: PillButton(
                          'Ganti foto',
                          height: 36,
                          onPressed: onTap,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
