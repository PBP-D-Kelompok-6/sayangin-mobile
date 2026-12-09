// Form Tambah / Ubah Alamat Pengiriman dengan pencarian wilayah RajaOngkir.
// Selaras dengan modal #modal-alamat di templates/profil.html & /api/addresses/...
import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../auth/models.dart';
import '../../shared/app_colors.dart';
import '../../shared/editorial_header.dart';
import '../models.dart';
import '../profile_api.dart';

class AddressFormPage extends StatefulWidget {
  final UserAddress? address; // null = tambah, non-null = ubah
  final AuthUser? user;
  final bool defaultPrimary;
  final ProfileApi? api;

  const AddressFormPage({
    super.key,
    this.address,
    this.user,
    this.defaultPrimary = false,
    this.api,
  });

  @override
  State<AddressFormPage> createState() => _AddressFormPageState();
}

class _AddressFormPageState extends State<AddressFormPage> {
  final _formKey = GlobalKey<FormState>();

  bool get _isEdit => widget.address != null;

  late String _label = addressLabelOptions.containsKey(widget.address?.label)
      ? widget.address!.label
      : 'RUMAH';
  late final _recipientController = TextEditingController(
    text: widget.address?.recipientName ?? widget.user?.displayName ?? '',
  );
  late final _phoneController = TextEditingController(
    text: widget.address?.phoneNumber ?? widget.user?.phoneNumber ?? '',
  );
  late final _addressController = TextEditingController(
    text: widget.address?.address ?? '',
  );
  late final _cityController = TextEditingController(
    text: widget.address?.city ?? '',
  );
  late final _postalController = TextEditingController(
    text: widget.address?.postalCode ?? '',
  );
  final _lookupController = TextEditingController();

  late String _province = widget.address?.province ?? '';
  late String _district = widget.address?.district ?? '';
  late String _subdistrict = widget.address?.subdistrict ?? '';
  late String _destinationId = widget.address?.rajaongkirDestinationId ?? '';
  late bool _isPrimary = widget.address?.isPrimary ?? widget.defaultPrimary;

  String? _selectedDestinationLabel;
  Timer? _debounce;
  bool _searching = false;
  String _lookupStatus =
      'Ketik nama kecamatan, kota, atau kode pos 5 digit untuk mengisi otomatis.';
  List<RajaOngkirDestination> _suggestions = const [];

  bool _saving = false;
  String? _formError;
  Map<String, dynamic> _fieldErrors = {};

  ProfileApi get _api =>
      widget.api ?? ProfileApi(context.read<CookieRequest>());

  @override
  void initState() {
    super.initState();
    final existing = widget.address;
    if (existing != null &&
        (existing.district.isNotEmpty ||
            existing.province.isNotEmpty ||
            existing.rajaongkirDestinationId.isNotEmpty)) {
      final parts = [
        existing.subdistrict,
        existing.district,
        existing.city,
        existing.province,
      ].where((p) => p.trim().isNotEmpty).join(', ');
      if (parts.isNotEmpty) {
        _selectedDestinationLabel = existing.postalCode.isNotEmpty
            ? '$parts (${existing.postalCode})'
            : parts;
      }
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _recipientController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _postalController.dispose();
    _lookupController.dispose();
    super.dispose();
  }

  String? _serverFieldError(String field) {
    final value = _fieldErrors[field];
    if (value is List && value.isNotEmpty) return value.first.toString();
    if (value is String && value.isNotEmpty) return value;
    return null;
  }

  void _onLookupChanged(String query) {
    _debounce?.cancel();
    final trimmed = query.trim();
    if (trimmed.length < 2) {
      setState(() {
        _searching = false;
        _suggestions = const [];
        _lookupStatus =
            'Ketik minimal 2 karakter (mis. Beji, Depok, atau 16424).';
      });
      return;
    }

    setState(() {
      _searching = true;
      _lookupStatus = 'Mencari wilayah "$trimmed"...';
    });

    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => _runSearch(trimmed),
    );
  }

  Future<void> _runSearch(String query) async {
    try {
      final res = await _api.searchDestinations(query, limit: 12);
      if (!mounted || _lookupController.text.trim() != query) return;
      final sourceLabel = res.source == 'rajaongkir'
          ? 'RajaOngkir'
          : 'Katalog wilayah';
      setState(() {
        _searching = false;
        _suggestions = res.results;
        _lookupStatus = res.results.isEmpty
            ? 'Tidak ada daerah yang cocok untuk "$query". Kamu tetap bisa mengisi kota secara manual.'
            : 'Menampilkan ${res.results.length} hasil ($sourceLabel). Pilih salah satu:';
      });
    } catch (_) {
      if (!mounted || _lookupController.text.trim() != query) return;
      setState(() {
        _searching = false;
        _suggestions = const [];
        _lookupStatus = 'Gagal mencari wilayah. Kamu tetap bisa mengisi kota & kode pos secara manual.';
      });
    }
  }

  void _selectDestination(RajaOngkirDestination dest) {
    setState(() {
      _cityController.text = dest.city;
      if (dest.postalCode.isNotEmpty) {
        _postalController.text = dest.postalCode;
      }
      _province = dest.province;
      _district = dest.district;
      _subdistrict = dest.subdistrict;
      _destinationId = dest.destinationId;
      _selectedDestinationLabel = dest.label;
      _suggestions = const [];
      _lookupController.clear();
      _lookupStatus =
          'Wilayah dipilih. Kamu bisa mencari lagi jika ingin mengganti.';
    });
  }

  void _onCityManuallyEdited(String value) {
    if (_selectedDestinationLabel == null) return;
    setState(() {
      _selectedDestinationLabel = null;
      _province = '';
      _district = '';
      _subdistrict = '';
      _destinationId = '';
    });
  }

  Future<void> _submit() async {
    setState(() {
      _formError = null;
      _fieldErrors = {};
    });
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      if (_isEdit) {
        await _api.editAddress(
          widget.address!.id,
          label: _label,
          recipientName: _recipientController.text.trim(),
          phoneNumber: _phoneController.text.trim(),
          address: _addressController.text.trim(),
          city: _cityController.text.trim(),
          province: _province,
          district: _district,
          subdistrict: _subdistrict,
          rajaongkirDestinationId: _destinationId,
          postalCode: _postalController.text.trim(),
          isPrimary: _isPrimary,
        );
      } else {
        await _api.addAddress(
          label: _label,
          recipientName: _recipientController.text.trim(),
          phoneNumber: _phoneController.text.trim(),
          address: _addressController.text.trim(),
          city: _cityController.text.trim(),
          province: _province,
          district: _district,
          subdistrict: _subdistrict,
          rajaongkirDestinationId: _destinationId,
          postalCode: _postalController.text.trim(),
          isPrimary: _isPrimary,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit
                ? 'Alamat berhasil diperbarui.'
                : 'Alamat baru berhasil ditambahkan.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.pop(context, true);
    } on ProfileApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _formError = e.message;
        _fieldErrors = e.fieldErrors;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _formError =
            'Tidak dapat terhubung ke server. Periksa koneksi internetmu.${kDebugMode ? '\n($e)' : ''}';
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
    String? helperText,
    String? errorText,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helperText,
      helperMaxLines: 2,
      errorText: errorText,
      errorMaxLines: 3,
      filled: true,
      fillColor: Colors.white,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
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
        borderSide: const BorderSide(color: AppColors.maroon, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: buildEditorialAppBar(
        title: _isEdit ? 'Ubah' : 'Tambah',
        accent: 'alamat',
        titleSize: 28,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Kota otomatis dipetakan ke ID wilayah RajaOngkir untuk perhitungan ongkir instan.',
                      style: text.bodySmall?.copyWith(
                        color: AppColors.inkSoft,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_formError != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFDECEC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFF3B5B5)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              color: AppColors.maroon,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _formError!,
                                style: text.bodySmall?.copyWith(
                                  color: AppColors.maroon,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    Text(
                      'Label alamat',
                      style: text.labelLarge?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final entry in addressLabelOptions.entries)
                          ChoiceChip(
                            label: Text(entry.value),
                            selected: _label == entry.key,
                            selectedColor: const Color(0xFFF6E3E6),
                            labelStyle: TextStyle(
                              color: _label == entry.key
                                  ? AppColors.maroon
                                  : AppColors.ink,
                              fontWeight: FontWeight.w600,
                            ),
                            side: BorderSide(
                              color: _label == entry.key
                                  ? AppColors.maroon
                                  : AppColors.border,
                            ),
                            onSelected: _saving
                                ? null
                                : (_) => setState(() => _label = entry.key),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: _recipientController,
                      enabled: !_saving,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration(
                        label: 'Nama penerima',
                        hint: 'Nama penerima paket',
                        errorText: _serverFieldError('recipient_name'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _phoneController,
                      enabled: !_saving,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration(
                        label: 'Nomor HP penerima',
                        hint: '08123456789',
                        errorText: _serverFieldError('phone_number'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _addressController,
                      enabled: !_saving,
                      maxLines: 2,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration(
                        label: 'Alamat lengkap',
                        hint: 'Nama jalan, nomor rumah/unit, RT/RW',
                        errorText: _serverFieldError('address'),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Alamat lengkap wajib diisi.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 18),
                    // Pencarian wilayah RajaOngkir
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.grey100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Cari kecamatan, kota, atau kode pos',
                                  style: text.labelLarge?.copyWith(
                                    color: AppColors.ink,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.maroon,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  'RajaOngkir',
                                  style: text.labelSmall?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _lookupController,
                            enabled: !_saving,
                            onChanged: _onLookupChanged,
                            decoration: _inputDecoration(
                              label: 'Cari wilayah',
                              hint: 'Contoh: Beji, Depok, atau 16424',
                              prefixIcon: const Icon(Icons.search, size: 20),
                              suffixIcon: _searching
                                  ? const Padding(
                                      padding: EdgeInsets.all(12),
                                      child: SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    )
                                  : (_lookupController.text.isNotEmpty
                                        ? IconButton(
                                            tooltip: 'Bersihkan',
                                            onPressed: () {
                                              _lookupController.clear();
                                              _onLookupChanged('');
                                            },
                                            icon: const Icon(
                                              Icons.close,
                                              size: 18,
                                            ),
                                          )
                                        : null),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _lookupStatus,
                            style: text.bodySmall?.copyWith(
                              color: AppColors.inkMuted,
                            ),
                          ),
                          if (_selectedDestinationLabel != null) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAF6EC),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.check_circle_outline,
                                    size: 16,
                                    color: Color(0xFF1F6B33),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      _selectedDestinationLabel!,
                                      style: text.labelSmall?.copyWith(
                                        color: const Color(0xFF1F6B33),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (_suggestions.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Material(
                              color: Colors.white,
                              clipBehavior: Clip.antiAlias,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: const BorderSide(color: AppColors.border),
                              ),
                              child: Column(
                                children: [
                                  for (
                                    var i = 0;
                                    i < _suggestions.length;
                                    i++
                                  ) ...[
                                    if (i > 0) const Divider(height: 1),
                                    ListTile(
                                      dense: true,
                                      leading: const Icon(
                                        Icons.location_on_outlined,
                                        size: 18,
                                        color: AppColors.maroon,
                                      ),
                                      title: Text(
                                        _suggestions[i].label,
                                        style: text.bodySmall?.copyWith(
                                          color: AppColors.ink,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      onTap: () =>
                                          _selectDestination(_suggestions[i]),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextFormField(
                            controller: _cityController,
                            enabled: !_saving,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            onChanged: _onCityManuallyEdited,
                            decoration: _inputDecoration(
                              label: 'Kota / kabupaten',
                              hint: 'mis. Depok',
                              errorText: _serverFieldError('city'),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Kota / kabupaten wajib diisi.';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _postalController,
                            enabled: !_saving,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            decoration: _inputDecoration(
                              label: 'Kode pos',
                              hint: '16424',
                              errorText: _serverFieldError('postal_code'),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Material(
                      color: Colors.white,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      child: SwitchListTile(
                        value: _isPrimary,
                        activeThumbColor: AppColors.maroon,
                        title: Text(
                          'Jadikan alamat utama',
                          style: text.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                        subtitle: Text(
                          'Dipakai sebagai alamat pengiriman utama saat checkout',
                          style: text.bodySmall?.copyWith(
                            color: AppColors.inkMuted,
                          ),
                        ),
                        onChanged: _saving
                            ? null
                            : (value) => setState(() => _isPrimary = value),
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _saving ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.ink,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _isEdit ? 'Simpan perubahan' : 'Simpan alamat',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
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
