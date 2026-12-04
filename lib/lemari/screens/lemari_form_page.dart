// Form tambah / ubah barang Lemari (POST /lemari/api/barang/, PATCH /lemari/api/barang/<id>/).
// Isian & batas karakter sama dengan form web (lemari/templates/lemari/tambah_barang.html).
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../impact/widgets.dart';
import '../lemari_api.dart';
import '../models.dart';
import '../widgets.dart';

class LemariFormPage extends StatefulWidget {
  final LemariSummary options; // pilihan kategori, ukuran, dan "terakhir dipakai" dari server
  final WardrobeItem? item; // null = tambah barang baru

  const LemariFormPage({super.key, required this.options, this.item});

  @override
  State<LemariFormPage> createState() => _LemariFormPageState();
}

class _LemariFormPageState extends State<LemariFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.item?.name);
  late final _color = TextEditingController(text: widget.item?.color);
  late final _notes = TextEditingController(text: widget.item?.notes);
  late String? _category = widget.item?.category;
  late String _size = widget.item?.size ?? '';
  late String? _lastUsed = widget.item?.lastUsed;
  late String _purchasedAt = widget.item?.purchasedAt ?? '';
  PickedPhoto? _photo;
  bool _saving = false;
  String? _photoError; // foto wajib untuk barang baru (sama dengan web)
  LemariApiException? _error; // error dari server (per field atau umum)

  bool get _isEdit => widget.item != null;

  @override
  void dispose() {
    _name.dispose();
    _color.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() {
      _photo = PickedPhoto(bytes, _photoName(file));
      _photoError = null;
    });
  }

  // Server mengecek ekstensi file; di web nama file bisa tanpa ekstensi, jadi diambil dari mimeType
  static String _photoName(XFile file) {
    const extensions = {'image/png': 'png', 'image/webp': 'webp', 'image/gif': 'gif', 'image/jpeg': 'jpg'};
    final ext = file.name.contains('.') ? file.name.split('.').last.toLowerCase() : '';
    if (const ['jpg', 'jpeg', 'png', 'webp', 'gif'].contains(ext)) return file.name;
    return 'foto.${extensions[file.mimeType] ?? 'jpg'}';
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
    if (picked != null) {
      setState(() => _purchasedAt = '${picked.year}-${picked.month.toString().padLeft(2, '0')}');
    }
  }

  Future<void> _save() async {
    setState(() {
      _error = null;
      _photoError = !_isEdit && _photo == null ? 'Tambahkan foto barang.' : null;
    });
    final valid = _formKey.currentState!.validate();
    if (!valid || _photoError != null) return;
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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_isEdit ? '${saved.name} berhasil diubah.' : '${saved.name} berhasil ditambahkan ke lemarimu.'),
        behavior: SnackBarBehavior.floating,
      ));
      Navigator.pop(context, saved);
    } on LemariApiException catch (error) {
      setState(() => _error = error);
    } catch (error) {
      setState(() => _error = LemariApiException('Tidak bisa menyimpan: $error'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final sizes = [
      if (_size.isNotEmpty && !widget.options.sizes.contains(_size)) _size,
      ...widget.options.sizes,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Ubah barang' : 'Tambah barang')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _PhotoField(
              photo: _photo,
              existingUrl: widget.item?.photoUrl,
              error: _photoError ?? _error?.fieldError('photo'),
              onTap: _saving ? null : _pickPhoto,
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _name,
              maxLength: 160,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Nama barang *',
                hintText: 'Contoh: Jaket denim biru',
                border: const OutlineInputBorder(),
                errorText: _error?.fieldError('name'),
              ),
              validator: (value) => (value ?? '').trim().isEmpty ? 'Isi nama barang.' : null,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: InputDecoration(
                labelText: 'Kategori *',
                border: const OutlineInputBorder(),
                errorText: _error?.fieldError('category'),
              ),
              items: [
                for (final entry in widget.options.categories.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged: (value) => setState(() => _category = value),
              validator: (value) => value == null ? 'Pilih kategori.' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _size,
              decoration: const InputDecoration(labelText: 'Ukuran', border: OutlineInputBorder()),
              items: [
                const DropdownMenuItem(value: '', child: Text('Tidak ada / tidak tahu')),
                for (final size in sizes) DropdownMenuItem(value: size, child: Text(size)),
              ],
              onChanged: (value) => setState(() => _size = value ?? ''),
            ),
            const SizedBox(height: 16),
            FormField<String>(
              initialValue: _lastUsed,
              validator: (_) => _lastUsed == null ? 'Pilih kapan terakhir dipakai.' : null,
              builder: (field) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Terakhir dipakai *', style: text.titleSmall),
                  const SizedBox(height: 2),
                  Text('Kira-kira saja.', style: text.bodySmall?.copyWith(color: ImpactColors.inkMuted)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final option in widget.options.lastUsedOptions)
                        ChoiceChip(
                          label: Text(option),
                          selected: _lastUsed == option,
                          onSelected: (_) {
                            setState(() => _lastUsed = option);
                            field.didChange(option);
                          },
                        ),
                    ],
                  ),
                  if (field.errorText != null || _error?.fieldError('last_used') != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(field.errorText ?? _error!.fieldError('last_used')!,
                          style: text.bodySmall?.copyWith(color: Theme.of(context).colorScheme.error)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _color,
              maxLength: 80,
              decoration: InputDecoration(
                labelText: 'Warna',
                hintText: 'Contoh: abu tua',
                border: const OutlineInputBorder(),
                errorText: _error?.fieldError('color'),
              ),
            ),
            const SizedBox(height: 8),
            InputDecorator(
              decoration: InputDecoration(
                labelText: 'Kapan dibeli',
                border: const OutlineInputBorder(),
                errorText: _error?.fieldError('purchased_at'),
                suffixIcon: _purchasedAt.isEmpty
                    ? const Icon(Icons.calendar_month_outlined)
                    : IconButton(
                        tooltip: 'Kosongkan',
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _purchasedAt = ''),
                      ),
              ),
              child: InkWell(
                onTap: _pickMonth,
                child: Text(_purchasedAt.isEmpty ? 'Pilih bulan & tahun' : monthLabel(_purchasedAt),
                    style: _purchasedAt.isEmpty ? const TextStyle(color: ImpactColors.inkMuted) : null),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notes,
              maxLength: 2000,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Catatan',
                hintText: 'Contoh: kancing kedua sedikit longgar',
                border: const OutlineInputBorder(),
                errorText: _error?.fieldError('notes'),
              ),
            ),
            if (_error != null && _error!.fieldErrors.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!.message, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: ImpactColors.ink,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(_isEdit ? 'Simpan perubahan' : 'Simpan ke lemari'),
            ),
          ],
        ),
      ),
    );
  }
}

// Kotak foto: pratinjau foto baru, foto lama dari server, atau ajakan menambah foto
class _PhotoField extends StatelessWidget {
  final PickedPhoto? photo;
  final String? existingUrl;
  final String? error;
  final VoidCallback? onTap;

  const _PhotoField({required this.photo, required this.existingUrl, required this.error, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photo != null || existingUrl != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 220,
            decoration: BoxDecoration(
              color: ImpactColors.grey100,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: error != null ? Theme.of(context).colorScheme.error : ImpactColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (photo != null)
                  Image.memory(photo!.bytes, fit: BoxFit.cover)
                else if (existingUrl != null)
                  LemariPhoto(existingUrl, iconSize: 48)
                else
                  const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_a_photo_outlined, size: 36, color: ImpactColors.inkMuted),
                      SizedBox(height: 8),
                      Text('+ Foto barang *', style: TextStyle(color: ImpactColors.inkSoft)),
                    ],
                  ),
                if (hasPhoto)
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: FilledButton.tonalIcon(
                      onPressed: onTap,
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: const Text('Ganti foto'),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(error!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.error)),
          ),
      ],
    );
  }
}
