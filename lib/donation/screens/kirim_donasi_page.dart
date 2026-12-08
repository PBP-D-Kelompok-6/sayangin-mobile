import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../shared/app_colors.dart';
import '../donation_api.dart';
import '../models.dart';
import '../widgets.dart';
import 'donasiku_page.dart';

class KirimDonasiPage extends StatefulWidget {
  final Kebutuhan kebutuhan;
  final LemariBarangItem? lemariItem;

  const KirimDonasiPage({super.key, required this.kebutuhan, this.lemariItem});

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
      text:
          widget.lemariItem?.ukuran ??
          (widget.kebutuhan.ukuranList.isNotEmpty
              ? widget.kebutuhan.ukuranList.first
              : ''),
    );
    final candidateKondisi =
        widget.lemariItem?.kondisi ?? widget.kebutuhan.kondisiMin;
    _kondisi = kondisiChoices.containsKey(candidateKondisi)
        ? candidateKondisi
        : 'terawat';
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
    final lastDate =
        widget.kebutuhan.tenggat ?? today.add(const Duration(days: 365));
    final initial = _tanggalRencana.isAfter(lastDate)
        ? lastDate
        : _tanggalRencana;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(today) ? today : initial,
      firstDate: today,
      lastDate: lastDate.isBefore(today) ? today : lastDate,
    );
    if (!mounted) return;
    if (picked != null) {
      setState(() => _tanggalRencana = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_konfirmasiLayak) {
      setState(
        () =>
            _errorMsg = 'Centang konfirmasi kelayakan barang terlebih dahulu.',
      );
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
      if (!mounted) return;
      setState(() => _errorMsg = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _errorMsg = donationErrorMessage(
          e,
          fallback: 'Gagal mengirim tawaran. Periksa koneksi internetmu lalu coba lagi.',
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxJumlah = widget.kebutuhan.sisa > 0 ? widget.kebutuhan.sisa : 99;

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        backgroundColor: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        iconTheme: const IconThemeData(color: AppColors.ink),
        title: const Text(
          'Kirim donasi',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        actions: const [DonationHeaderAvatar()],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
      ),
      body: Form(
        key: _formKey,
        // Bukan ListView: semua field tetap mounted agar validasi tidak hilang saat di-scroll.
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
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
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Butuh ${widget.kebutuhan.namaBarang} · ${widget.kebutuhan.terpenuhi}/${widget.kebutuhan.jumlah}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              const Text(
                'Nama barang',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _namaBarangCtrl,
                readOnly: widget.lemariItem != null,
                decoration: _inputDecoration('Contoh: Sweter krem'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Nama barang wajib diisi.'
                    : null,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 14),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Ukuran',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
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
                              onPressed: !_submitting && _jumlah > 1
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
                              onPressed: !_submitting && _jumlah < maxJumlah
                                  ? () => setState(() => _jumlah++)
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),

              const Text(
                'Cara pengiriman',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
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

              const Text(
                'Rencana tanggal',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: _submitting ? null : _pickDate,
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
                          formatFullDate(_tanggalRencana),
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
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

              const Text(
                'Perkiraan jam',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: jamChoices.containsKey(_jam) ? _jam : 'pagi',
                decoration: _inputDecoration(null),
                items: jamChoices.entries
                    .map(
                      (e) =>
                          DropdownMenuItem(value: e.key, child: Text(e.value)),
                    )
                    .toList(),
                onChanged: _submitting
                    ? null
                    : (v) {
                        if (v != null) setState(() => _jam = v);
                      },
              ),
              const SizedBox(height: 16),

              const Text(
                'Pesan untuk lembaga (opsional)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _pesanCtrl,
                maxLines: 3,
                decoration: _inputDecoration(
                  'Contoh: kancing kedua sedikit longgar, sudah dicuci.',
                ),
              ),
              const SizedBox(height: 14),

              CheckboxListTile(
                value: _konfirmasiLayak,
                onChanged: _submitting
                    ? null
                    : (v) => setState(() => _konfirmasiLayak = v ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: AppColors.maroon,
                title: const Text(
                  'Barang dalam kondisi layak pakai, bersih, dan sesuai dengan kebutuhan lembaga.',
                  style: TextStyle(fontSize: 13, color: AppColors.ink),
                ),
              ),
            ],
          ),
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
      onTap: _submitting ? null : () => setState(() => _metode = value),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: active
              ? DonationPalette.softRose.withValues(alpha: 0.4)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? AppColors.maroon : AppColors.border,
            width: active ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              active
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: active ? AppColors.maroon : AppColors.inkMuted,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.inkMuted,
                    ),
                  ),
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
