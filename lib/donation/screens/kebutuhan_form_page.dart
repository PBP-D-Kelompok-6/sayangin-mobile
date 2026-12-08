import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../shared/app_colors.dart';
import '../donation_api.dart';
import '../models.dart';
import '../widgets.dart';

class KebutuhanFormPage extends StatefulWidget {
  final Kebutuhan? kebutuhan; // null = buat baru, non-null = ubah

  const KebutuhanFormPage({super.key, this.kebutuhan});

  @override
  State<KebutuhanFormPage> createState() => _KebutuhanFormPageState();
}

class _KebutuhanFormPageState extends State<KebutuhanFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaCtrl;
  late final TextEditingController _fotoCtrl;
  late final TextEditingController _ceritaCtrl;

  late String _kategori;
  late int _jumlah;
  late Set<String> _ukuranTerpilih;
  late String _kondisiMin;
  DateTime? _tenggat;

  bool _showPreview = false;
  bool _submitting = false;
  String? _submittingStatus;
  String? _errorMsg;

  bool get _isEdit => widget.kebutuhan != null;

  @override
  void initState() {
    super.initState();
    final k = widget.kebutuhan;
    _namaCtrl = TextEditingController(text: k?.namaBarang ?? '');
    _fotoCtrl = TextEditingController(text: k?.fotoUrl ?? '');
    _ceritaCtrl = TextEditingController(text: k?.cerita ?? '');
    _kategori = kategoriChoices.containsKey(k?.kategori)
        ? k!.kategori
        : 'atasan';
    _jumlah = (k?.jumlah ?? 10).clamp(1, 99999);
    _ukuranTerpilih = {...(k?.ukuranList ?? const <String>[])};
    _kondisiMin = kondisiMinChoices.containsKey(k?.kondisiMin)
        ? k!.kondisiMin
        : 'terawat';
    _tenggat = k?.tenggat;
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _fotoCtrl.dispose();
    _ceritaCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTenggat() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: (_tenggat != null && !_tenggat!.isBefore(today))
          ? _tenggat!
          : today.add(const Duration(days: 14)),
      firstDate: today,
      lastDate: today.add(const Duration(days: 365 * 2)),
    );
    if (!mounted) return;
    if (picked != null) {
      setState(() => _tenggat = picked);
    }
  }

  Future<void> _submit(String targetStatus) async {
    if (!_formKey.currentState!.validate()) {
      setState(
        () => _errorMsg =
            'Periksa kembali kolom yang masih kosong atau tidak valid.',
      );
      return;
    }

    setState(() {
      _submitting = true;
      _submittingStatus = targetStatus;
      _errorMsg = null;
    });

    final payload = <String, dynamic>{
      'nama_barang': _namaCtrl.text.trim(),
      'kategori': _kategori,
      'jumlah': _jumlah,
      'ukuran': _ukuranTerpilih.join(','),
      'kondisi_min': _kondisiMin,
      'tenggat': _tenggat != null
          ? DateFormat('yyyy-MM-dd').format(_tenggat!)
          : null,
      'foto_url': _fotoCtrl.text.trim(),
      'cerita': _ceritaCtrl.text.trim(),
      'status': targetStatus,
    };

    try {
      final api = DonationApi(context.read<CookieRequest>());
      if (_isEdit) {
        await api.updateKebutuhan(widget.kebutuhan!.id, payload);
      } else {
        await api.createKebutuhan(payload);
      }
      if (!mounted) return;
      final banner = targetStatus == 'draft'
          ? 'Draf kebutuhan disimpan.'
          : 'Kebutuhan ditayangkan.';
      Navigator.pop(context, banner);
    } on DonationApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMsg = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _errorMsg = donationErrorMessage(
          e,
          fallback: 'Gagal menyimpan kebutuhan. Periksa koneksi internetmu lalu coba lagi.',
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
          _submittingStatus = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final minJumlah = _isEdit
        ? (widget.kebutuhan!.terpenuhi > 0 ? widget.kebutuhan!.terpenuhi : 1)
        : 1;

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        backgroundColor: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back, color: AppColors.ink),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Text(
          _isEdit ? 'Ubah kebutuhan' : 'Kebutuhan baru',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _submitting
                ? null
                : () => setState(() => _showPreview = !_showPreview),
            child: Text(
              _showPreview ? 'Tutup pratinjau' : 'Pratinjau',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.maroon,
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
      ),
      body: Form(
        key: _formKey,
        // Bukan ListView: semua field tetap mounted agar validasi tidak hilang saat di-scroll.
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_errorMsg != null) ...[
                DonationBanner(
                  message: _errorMsg!,
                  isError: true,
                  onDismiss: () => setState(() => _errorMsg = null),
                ),
                const SizedBox(height: 14),
              ],

              if (_showPreview) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: DonationPalette.cardPanel,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const DonationEyebrow('PRATINJAU TAMPILAN DONATUR'),
                      const SizedBox(height: 6),
                      Text(
                        '$_jumlah ${_namaCtrl.text.trim().isEmpty ? 'nama barang' : _namaCtrl.text.trim()}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${kategoriChoices[_kategori]} · ${kondisiMinChoices[_kondisiMin]}'
                        '${_ukuranTerpilih.isNotEmpty ? ' · ${_ukuranTerpilih.join(', ')}' : ''}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.inkSoft,
                        ),
                      ),
                      if (_ceritaCtrl.text.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          '"${_ceritaCtrl.text.trim()}"',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      DonationProgressBar(
                        percent: _isEdit ? widget.kebutuhan!.persen : 0,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${_isEdit ? widget.kebutuhan!.terpenuhi : 0} / $_jumlah terpenuhi',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
              ],

              // Nama Barang
              const Text(
                'Barang yang dibutuhkan',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _namaCtrl,
                decoration: _inputDecoration('Contoh: Seragam SD putih merah'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Nama barang wajib diisi.'
                    : null,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),

              // Kategori & Jumlah
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Kategori',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          initialValue: kategoriChoices.containsKey(_kategori)
                              ? _kategori
                              : 'atasan',
                          decoration: _inputDecoration(null),
                          items: kategoriChoices.entries
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e.key,
                                  child: Text(e.value),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _kategori = v);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Jumlah',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove, size: 18),
                              onPressed: !_submitting && _jumlah > minJumlah
                                  ? () => setState(() => _jumlah--)
                                  : null,
                            ),
                            Text(
                              '$_jumlah',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.add, size: 18),
                              onPressed: _submitting
                                  ? null
                                  : () => setState(() => _jumlah++),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Multi-select Ukuran
              const Text(
                'Ukuran yang dibutuhkan (opsional)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: ukuranChoices.map((u) {
                  final selected = _ukuranTerpilih.contains(u);
                  return FilterChip(
                    label: Text(u),
                    selected: selected,
                    showCheckmark: false,
                    labelStyle: TextStyle(
                      fontSize: 12.5,
                      color: selected ? Colors.white : AppColors.ink,
                    ),
                    backgroundColor: Colors.white,
                    selectedColor: AppColors.ink,
                    side: BorderSide(
                      color: AppColors.ink.withValues(alpha: 0.18),
                    ),
                    shape: const StadiumBorder(),
                    onSelected: _submitting
                        ? null
                        : (val) {
                            setState(() {
                              if (val) {
                                _ukuranTerpilih.add(u);
                              } else {
                                _ukuranTerpilih.remove(u);
                              }
                            });
                          },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Kondisi Minimal
              const Text(
                'Kondisi minimal',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Row(
                children: kondisiMinChoices.entries.map((e) {
                  final active = _kondisiMin == e.key;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: e.key == 'seperti_baru' ? 8 : 0,
                      ),
                      child: ChoiceChip(
                        label: Center(child: Text(e.value)),
                        selected: active,
                        showCheckmark: false,
                        labelStyle: TextStyle(
                          fontSize: 13,
                          fontWeight: active
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: active ? Colors.white : AppColors.ink,
                        ),
                        backgroundColor: Colors.white,
                        selectedColor: AppColors.maroon,
                        shape: const StadiumBorder(),
                        onSelected: _submitting
                            ? null
                            : (_) => setState(() => _kondisiMin = e.key),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Tenggat
              const Text(
                'Tenggat (opsional)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: _submitting ? null : _pickTenggat,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _tenggat != null
                              ? formatFullDate(_tenggat!)
                              : 'Pilih tanggal tenggat',
                          style: TextStyle(
                            fontSize: 14,
                            color: _tenggat != null
                                ? AppColors.ink
                                : AppColors.inkMuted,
                          ),
                        ),
                      ),
                      if (_tenggat != null)
                        GestureDetector(
                          onTap: _submitting
                              ? null
                              : () => setState(() => _tenggat = null),
                          child: const Icon(
                            Icons.clear,
                            size: 18,
                            color: AppColors.inkMuted,
                          ),
                        )
                      else
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 18,
                          color: AppColors.inkMuted,
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // URL Foto
              const Text(
                'URL Foto (opsional)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _fotoCtrl,
                keyboardType: TextInputType.url,
                decoration: _inputDecoration('https://...'),
                validator: (v) {
                  final raw = (v ?? '').trim();
                  if (raw.isEmpty) return null;
                  final uri = Uri.tryParse(raw);
                  if (uri == null ||
                      !(uri.scheme == 'http' || uri.scheme == 'https') ||
                      uri.host.isEmpty) {
                    return 'Masukkan URL foto yang valid (diawali http:// atau https://).';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Cerita Singkat
              const Text(
                'Cerita singkat untuk donatur (opsional)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _ceritaCtrl,
                maxLines: 3,
                decoration: _inputDecoration(
                  'Ceritakan siapa yang akan terbantu oleh donasi ini.',
                ),
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: DonationOutlinePillButton(
                  label: _submitting && _submittingStatus == 'draft'
                      ? 'Menyimpan...'
                      : 'Simpan draf',
                  height: 46,
                  onPressed: _submitting ? null : () => _submit('draft'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DonationPillButton(
                  label: 'Tayangkan',
                  height: 46,
                  expand: true,
                  isLoading: _submitting && _submittingStatus == 'aktif',
                  onPressed: _submitting ? null : () => _submit('aktif'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String? hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 13.5, color: AppColors.inkMuted),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.maroon),
      ),
    );
  }
}
