// Form tambah/ubah tantangan; validasi & tampilan sesuai Figma (04 · Tambah & ubah tantangan).
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../impact_api.dart';
import '../models.dart';
import '../widgets.dart';

class ChallengeFormPage extends StatefulWidget {
  final Challenge? challenge; // null = tambah, ada isinya = ubah

  const ChallengeFormPage({super.key, this.challenge});

  @override
  State<ChallengeFormPage> createState() => _ChallengeFormPageState();
}

class _ChallengeFormPageState extends State<ChallengeFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.challenge?.title);
  late final _target = TextEditingController(
    text: '${widget.challenge?.target ?? 3}',
  );
  late String? _kind = widget.challenge?.kind;
  late DateTime _start =
      widget.challenge?.startDate ?? DateUtils.dateOnly(DateTime.now());
  late DateTime _end =
      widget.challenge?.endDate ?? _start.add(const Duration(days: 7));
  Map<String, dynamic> _serverErrors = {};
  bool _saving = false;

  bool get _isEdit => widget.challenge != null;

  @override
  void dispose() {
    _title.dispose();
    _target.dispose();
    super.dispose();
  }

  String? _serverError(String field) {
    final errors = _serverErrors[field];
    if (errors is List && errors.isNotEmpty) return errors.first.toString();
    if (errors is String && errors.isNotEmpty) return errors;
    return null;
  }

  InputDecoration _fieldDecoration({
    String? hintText,
    String? errorText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      errorText: errorText,
      errorMaxLines: 3,
      filled: true,
      fillColor: ImpactColors.white,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: ImpactColors.inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: ImpactColors.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: ImpactColors.ink, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: ImpactColors.maroon, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: ImpactColors.maroon, width: 1.5),
      ),
    );
  }

  Future<void> _pickDate(bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? _start : _end,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _start = picked;
      } else {
        _end = picked;
      }
    });
  }

  String _isoDate(DateTime date) => date.toIso8601String().substring(0, 10);

  Future<void> _submit() async {
    setState(() => _serverErrors = {});
    if (!_formKey.currentState!.validate()) return;
    final data = {
      'title': _title.text.trim(),
      'kind': _kind,
      'target': int.parse(_target.text.trim()),
      'start_date': _isoDate(_start),
      'end_date': _isoDate(_end),
    };
    final api = ImpactApi(context.read<CookieRequest>());
    setState(() => _saving = true);
    try {
      if (_isEdit) {
        await api.updateChallenge(widget.challenge!.id, data);
      } else {
        await api.createChallenge(data);
      }
      if (!mounted) return;
      showImpactToast(
        context,
        _isEdit ? 'Perubahan tantangan disimpan.' : 'Tantangan disimpan.',
      );
      Navigator.pop(context, true);
    } on ImpactApiException catch (e) {
      if (!mounted) return;
      setState(() => _serverErrors = e.fieldErrors);
      showImpactToast(context, e.message);
    } catch (_) {
      if (mounted) {
        showImpactToast(
          context,
          'Gagal menyimpan tantangan. Periksa koneksi lalu coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final endError = _end.isBefore(_start)
        ? 'Tanggal selesai tidak boleh sebelum tanggal mulai.'
        : _serverError('end_date');

    return Theme(
      data: impactTheme(context),
      child: Scaffold(
        appBar: buildImpactAppBar(
          context,
          title: _isEdit ? 'Ubah' : 'Tambah',
          accent: 'tantangan',
          titleSize: 28,
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              ImpactBreadcrumb(
                parent: 'Tantangan pribadi',
                current: _isEdit ? 'Ubah' : 'Tambah',
              ),
              const SizedBox(height: 14),
              ImpactHeading(
                leading: _isEdit ? 'Ubah ' : 'Tambah ',
                emphasis: 'tantangan',
              ),
              const SizedBox(height: 16),
              ImpactCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _FieldLabel('Judul tantangan'),
                    TextFormField(
                      controller: _title,
                      maxLength: 120,
                      decoration: _fieldDecoration(
                        hintText: 'mis. Jual 3 barang minggu ini',
                        errorText: _serverError('title'),
                      ),
                      validator: (value) =>
                          (value == null || value.trim().isEmpty)
                          ? 'Judul wajib diisi.'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    const _FieldLabel('Jenis aksi'),
                    DropdownButtonFormField<String>(
                      initialValue: challengeKinds.containsKey(_kind)
                          ? _kind
                          : null,
                      isExpanded: true,
                      hint: const Text('-----------'),
                      decoration: _fieldDecoration(
                        errorText: _serverError('kind'),
                      ),
                      items: [
                        for (final entry in challengeKinds.entries)
                          DropdownMenuItem(
                            value: entry.key,
                            child: Text(
                              entry.value,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) => setState(() => _kind = value),
                      validator: (value) => (value == null || value.isEmpty)
                          ? 'Pilih jenis aksi.'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    const _FieldLabel('Target (jumlah)'),
                    TextFormField(
                      controller: _target,
                      keyboardType: TextInputType.number,
                      decoration: _fieldDecoration(
                        errorText: _serverError('target'),
                      ),
                      validator: (value) {
                        final number = int.tryParse((value ?? '').trim());
                        if (number == null) return 'Isi dengan angka.';
                        if (number < 1) return 'Target minimal 1.';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _FieldLabel('Mulai'),
                              _DateField(
                                date: _start,
                                decoration: _fieldDecoration(
                                  errorText: _serverError('start_date'),
                                  suffixIcon: const Icon(
                                    Icons.calendar_today_outlined,
                                    size: 18,
                                  ),
                                ),
                                onTap: () => _pickDate(true),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _FieldLabel('Selesai'),
                              _DateField(
                                date: _end,
                                decoration: _fieldDecoration(
                                  errorText: endError,
                                  suffixIcon: const Icon(
                                    Icons.calendar_today_outlined,
                                    size: 18,
                                  ),
                                ),
                                onTap: () => _pickDate(false),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    SilverPillButton(
                      label: 'Simpan',
                      onPressed: _saving || _end.isBefore(_start)
                          ? null
                          : _submit,
                      expand: true,
                      loading: _saving,
                      height: 48,
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.pop(context, false),
                        style: impactOutlinePillStyle(height: 46),
                        child: const Text('Batal'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: ImpactColors.ink,
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  final DateTime date;
  final InputDecoration decoration;
  final VoidCallback onTap;

  const _DateField({
    required this.date,
    required this.decoration,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: InputDecorator(
        decoration: decoration,
        child: Text(
          formatDate(date),
          style: const TextStyle(fontSize: 14, color: ImpactColors.ink),
        ),
      ),
    );
  }
}
