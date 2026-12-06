import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:sayangin_mobile/impact/widgets.dart';

import '../donation_api.dart';
import '../models.dart';
import '../widgets.dart';
import 'donasiku_page.dart';

class KirimDonasiPage extends StatefulWidget {
  final Kebutuhan kebutuhan;
  final LemariBarangItem? lemariItem;

  const KirimDonasiPage({
    super.key,
    required this.kebutuhan,
    this.lemariItem,
  });

  @override
  State<KirimDonasiPage> createState() => _KirimDonasiPageState();
}

class _KirimDonasiPageState extends State<KirimDonasiPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaBarangCtrl;
  late final TextEditingController _ukuranCtrl;
  final TextEditingController _pesanCtrl = TextEditingController();

  String _kondisi = 'terawat';
  int _jumlah = 1;
  String _metode = 'antar';
  DateTime _tanggalRencana = DateTime.now().add(const Duration(days: 1));
  String _jam = 'pagi';
  bool _konfirmasiLayak = false;
  bool _submitting = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _namaBarangCtrl = TextEditingController(
      text: widget.lemariItem?.namaBarang ?? widget.kebutuhan.namaBarang,
    );
    _ukuranCtrl = TextEditingController(
      text: widget.lemariItem?.ukuran ??
          (widget.kebutuhan.ukuranList.isNotEmpty ? widget.kebutuhan.ukuranList.first : ''),
    );
    if (widget.lemariItem != null) {
      _kondisi = widget.lemariItem!.kondisi;
    } else {
      _kondisi = widget.kebutuhan.kondisiMin;
    }
  }

  @override
  void dispose() {
    _namaBarangCtrl.dispose();
    _ukuranCtrl.dispose();
    _pesanCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastDate = widget.kebutuhan.tenggat ?? today.add(const Duration(days: 365));
    final initial = _tanggalRencana.isAfter(lastDate) ? lastDate : _tanggalRencana;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(today) ? today : initial,
      firstDate: today,
      lastDate: lastDate.isBefore(today) ? today : lastDate,
    );
    if (picked != null) {
      setState(() => _tanggalRencana = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_konfirmasiLayak) {
      setState(() => _errorMsg = 'Centang konfirmasi kelayakan barang terlebih dahulu.');
      return;
    }

    setState(() {
      _submitting = true;
      _errorMsg = null;
    });

    try {
      final api = DonationApi(context.read<CookieRequest>());
      await api.createPenawaran({
        'kebutuhan': widget.kebutuhan.id,
        'lemari_id': widget.lemariItem?.lemariId ?? '',
        'nama_barang': _namaBarangCtrl.text.trim(),
        'ukuran': _ukuranCtrl.text.trim(),
        'kondisi': _kondisi,
        'jumlah': _jumlah,
        'foto_url': widget.lemariItem?.fotoUrl ?? '',
        'metode': _metode,
        'tanggal_rencana': DateFormat('yyyy-MM-dd').format(_tanggalRencana),
        'jam': _jam,
        'pesan': _pesanCtrl.text.trim(),
      });

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const DonasikuPage(
            bannerMessage: 'Tawaran donasi berhasil dikirim ke lembaga!',
          ),
        ),
      );
    } on DonationApiException catch (e) {
      setState(() => _errorMsg = e.message);
    } catch (e) {
      setState(() => _errorMsg = 'Gagal mengirim tawaran: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxJumlah = widget.kebutuhan.sisa > 0 ? widget.kebutuhan.sisa : 99;

    return Scaffold(
      backgroundColor: ImpactColors.paper,
      appBar: AppBar(
        backgroundColor: ImpactColors.paper,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.close, color: ImpactColors.ink),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Kirim donasi',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: ImpactColors.ink),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: ImpactColors.border),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            if (_errorMsg != null) ...[
              DonationBanner(
                message: _errorMsg!,
                isError: true,
                onDismiss: () => setState(() => _errorMsg = null),
              ),
              const SizedBox(height: 14),
            ],

            // Ringkasan Barang & Lembaga Tujuan
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: DonationPalette.cardPanel,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_namaBarangCtrl.text.isEmpty ? 'Barang donasi' : _namaBarangCtrl.text} → ${widget.kebutuhan.namaLembaga}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: ImpactColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Butuh ${widget.kebutuhan.namaBarang} · ${widget.kebutuhan.terpenuhi}/${widget.kebutuhan.jumlah}',
                    style: const TextStyle(fontSize: 12.5, color: ImpactColors.inkSoft),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Nama Barang (editable jika tidak dari lemari)
            const Text('Nama barang', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextFormField(
              controller: _namaBarangCtrl,
              readOnly: widget.lemariItem != null,
              decoration: _inputDecoration('Contoh: Sweter krem'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama barang wajib diisi.' : null,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 14),

            // Ukuran & Jumlah
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Ukuran', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _ukuranCtrl,
                        readOnly: widget.lemariItem != null,
                        decoration: _inputDecoration('M / L / 8 th'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Jumlah', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: ImpactColors.border),
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove, size: 18),
                            onPressed: _jumlah > 1 ? () => setState(() => _jumlah--) : null,
                          ),
                          Text('$_jumlah', style: const TextStyle(fontWeight: FontWeight.w700)),
                          IconButton(
                            icon: const Icon(Icons.add, size: 18),
                            onPressed: _jumlah < maxJumlah ? () => setState(() => _jumlah++) : null,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Cara Pengiriman
            const Text('Cara pengiriman', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _buildRadioCard(
              value: 'antar',
              title: 'Antar sendiri',
              subtitle: 'Antar langsung ke ${widget.kebutuhan.namaLembaga}',
            ),
            const SizedBox(height: 8),
            _buildRadioCard(
              value: 'kurir',
              title: 'Pakai kurir',
              subtitle: 'Ongkir dibayar donatur',
            ),
            const SizedBox(height: 18),

            // Rencana Tanggal
            const Text('Rencana tanggal', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: ImpactColors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        formatFullDate(_tanggalRencana),
                        style: const TextStyle(fontSize: 14, color: ImpactColors.ink),
                      ),
                    ),
                    const Icon(Icons.calendar_today_outlined, size: 18, color: ImpactColors.inkMuted),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Perkiraan Jam
            const Text('Perkiraan jam', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: _jam,
              decoration: _inputDecoration(null),
              items: jamChoices.entries
                  .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _jam = v);
              },
            ),
            const SizedBox(height: 16),

            // Pesan untuk Lembaga
            const Text('Pesan untuk lembaga (opsional)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextFormField(
              controller: _pesanCtrl,
              maxLines: 3,
              decoration: _inputDecoration('Contoh: kancing kedua sedikit longgar, sudah dicuci.'),
            ),
            const SizedBox(height: 14),

            // Konfirmasi Kelayakan
            CheckboxListTile(
              value: _konfirmasiLayak,
              onChanged: (v) => setState(() => _konfirmasiLayak = v ?? false),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: ImpactColors.maroon,
              title: const Text(
                'Saya memastikan barang dalam kondisi layak pakai, bersih, dan sesuai kebutuhan lembaga.',
                style: TextStyle(fontSize: 13, color: ImpactColors.ink),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: DonationPillButton(
            label: 'Kirim tawaran',
            height: 48,
            expand: true,
            isLoading: _submitting,
            onPressed: _submit,
          ),
        ),
      ),
    );
  }

  Widget _buildRadioCard({
    required String value,
    required String title,
    required String subtitle,
  }) {
    final active = _metode == value;
    return InkWell(
      onTap: () => setState(() => _metode = value),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: active ? DonationPalette.softRose.withValues(alpha: 0.4) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? ImpactColors.maroon : ImpactColors.border,
            width: active ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              active ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: active ? ImpactColors.maroon : ImpactColors.inkMuted,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  Text(subtitle, style: const TextStyle(fontSize: 12.5, color: ImpactColors.inkMuted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String? hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 13.5, color: ImpactColors.inkMuted),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: ImpactColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: ImpactColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: ImpactColors.maroon),
      ),
    );
  }
}