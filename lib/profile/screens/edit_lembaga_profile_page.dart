// Halaman Lengkapi / Ubah Profil Lembaga Mitra (/api/lembaga/profile/).
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_provider.dart';
import '../../shared/app_colors.dart';
import '../../shared/editorial_header.dart';
import '../models.dart';
import '../profile_api.dart';

class EditLembagaProfilePage extends StatefulWidget {
  final LembagaProfileData data;
  final ProfileApi? api;

  const EditLembagaProfilePage({super.key, required this.data, this.api});

  @override
  State<EditLembagaProfilePage> createState() => _EditLembagaProfilePageState();
}

class _EditLembagaProfilePageState extends State<EditLembagaProfilePage> {
  final _formKey = GlobalKey<FormState>();

  InstitutionData? get _inst => widget.data.institution;
  bool get _isOnboarding => !widget.data.isComplete;

  late final _nameController = TextEditingController(text: _inst?.name ?? '');
  late String _institutionType =
      institutionTypeOptions.containsKey(_inst?.institutionType)
      ? _inst!.institutionType
      : 'PANTI_ASUHAN';
  late final _addressController = TextEditingController(
    text: _inst?.address ?? '',
  );
  late final _cityController = TextEditingController(text: _inst?.city ?? '');
  late final _picController = TextEditingController(
    text: _inst?.personInCharge ?? '',
  );
  late final _phoneController = TextEditingController(
    text: _inst?.contactPhone ?? '',
  );
  late final _emailController = TextEditingController(
    text: widget.data.user.email,
  );
  late final _descriptionController = TextEditingController(
    text: _inst?.description ?? '',
  );
  late final _beneficiariesController = TextEditingController(
    text: _inst?.beneficiariesCount?.toString() ?? '',
  );
  late final _foundedYearController = TextEditingController(
    text: _inst?.foundedYear?.toString() ?? '',
  );
  late final _legalDocController = TextEditingController(
    text: _inst?.legalDocumentName ?? '',
  );

  static final _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  bool _saving = false;
  String? _formError;
  Map<String, dynamic> _fieldErrors = {};

  ProfileApi get _api =>
      widget.api ?? ProfileApi(context.read<CookieRequest>());

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _picController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _descriptionController.dispose();
    _beneficiariesController.dispose();
    _foundedYearController.dispose();
    _legalDocController.dispose();
    super.dispose();
  }

  String? _serverFieldError(String field) {
    final value = _fieldErrors[field];
    if (value is List && value.isNotEmpty) return value.first.toString();
    if (value is String && value.isNotEmpty) return value;
    return null;
  }

  Future<void> _submit() async {
    setState(() {
      _formError = null;
      _fieldErrors = {};
    });
    if (!_formKey.currentState!.validate()) return;

    final beneficiariesText = _beneficiariesController.text.trim();
    final foundedYearText = _foundedYearController.text.trim();
    final beneficiariesCount = beneficiariesText.isEmpty
        ? null
        : int.tryParse(beneficiariesText);
    final foundedYear = foundedYearText.isEmpty
        ? null
        : int.tryParse(foundedYearText);

    setState(() => _saving = true);
    try {
      await _api.saveLembagaProfile(
        name: _nameController.text.trim(),
        institutionType: _institutionType,
        address: _addressController.text.trim(),
        city: _cityController.text.trim(),
        personInCharge: _picController.text.trim(),
        contactPhone: _phoneController.text.trim(),
        email: _emailController.text.trim(),
        description: _descriptionController.text.trim(),
        beneficiariesCount: beneficiariesCount,
        foundedYear: foundedYear,
        legalDocumentName: _legalDocController.text.trim(),
      );
      if (!mounted) return;

      final trimmedEmail = _emailController.text.trim();
      context.read<AuthProvider>().updateUserSummary(
        email: trimmedEmail.isNotEmpty ? trimmedEmail : null,
        onboardingComplete: true,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil lembaga berhasil disimpan.'),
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
        title: _isOnboarding ? 'Lengkapi' : 'Ubah',
        accent: 'profil lembaga',
        titleSize: 26,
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
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.grey100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.volunteer_activism_outlined,
                            color: AppColors.maroon,
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '@${widget.data.user.username} · Lembaga Mitra',
                                  style: text.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Data ini digunakan untuk memastikan donasi tepat sasaran dan proses verifikasi mitra.',
                                  style: text.bodySmall?.copyWith(
                                    color: AppColors.inkSoft,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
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
                    TextFormField(
                      controller: _nameController,
                      enabled: !_saving,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration(
                        label: 'Nama lembaga',
                        hint: 'mis. Panti Asuhan Harapan',
                        errorText: _serverFieldError('name'),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nama lembaga wajib diisi.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _institutionType,
                      decoration: _inputDecoration(
                        label: 'Jenis lembaga',
                        errorText: _serverFieldError('institution_type'),
                      ),
                      items: [
                        for (final entry in institutionTypeOptions.entries)
                          DropdownMenuItem(
                            value: entry.key,
                            child: Text(entry.value),
                          ),
                      ],
                      onChanged: _saving
                          ? null
                          : (value) {
                              if (value != null) {
                                setState(() => _institutionType = value);
                              }
                            },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _addressController,
                      enabled: !_saving,
                      maxLines: 2,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration(
                        label: 'Alamat lembaga',
                        hint: 'Jalan, nomor, kelurahan/kecamatan',
                        errorText: _serverFieldError('address'),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Alamat lembaga wajib diisi.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _cityController,
                      enabled: !_saving,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration(
                        label: 'Kota / Kabupaten',
                        hint: 'mis. Depok, Jakarta Selatan, Bandung',
                        errorText: _serverFieldError('city'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _picController,
                      enabled: !_saving,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration(
                        label: 'Penanggung jawab',
                        hint: 'Nama pengurus atau koordinator',
                        errorText: _serverFieldError('person_in_charge'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _phoneController,
                      enabled: !_saving,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration(
                        label: 'Nomor kontak',
                        hint: '08123456789',
                        errorText: _serverFieldError('contact_phone'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _emailController,
                      enabled: !_saving,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration(
                        label: 'Email akun lembaga',
                        hint: 'kontak@lembaga.org',
                        errorText: _serverFieldError('email'),
                      ),
                      validator: (value) {
                        final trimmed = (value ?? '').trim();
                        if (trimmed.isNotEmpty &&
                            !_emailRegex.hasMatch(trimmed)) {
                          return 'Masukkan alamat email yang valid.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _descriptionController,
                      enabled: !_saving,
                      maxLines: 3,
                      textInputAction: TextInputAction.newline,
                      decoration: _inputDecoration(
                        label: 'Deskripsi lembaga (opsional)',
                        hint: 'Ceritakan kegiatan atau fokus layanan lembaga',
                        errorText: _serverFieldError('description'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _beneficiariesController,
                            enabled: !_saving,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.next,
                            decoration: _inputDecoration(
                              label: 'Penerima manfaat',
                              hint: 'mis. 35',
                              errorText: _serverFieldError(
                                'beneficiaries_count',
                              ),
                            ),
                            validator: (value) {
                              final trimmed = (value ?? '').trim();
                              if (trimmed.isEmpty) return null;
                              final parsed = int.tryParse(trimmed);
                              if (parsed == null || parsed < 0) {
                                return 'Isi angka ≥ 0.';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _foundedYearController,
                            enabled: !_saving,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.next,
                            decoration: _inputDecoration(
                              label: 'Tahun berdiri',
                              hint: 'mis. 2015',
                              errorText: _serverFieldError('founded_year'),
                            ),
                            validator: (value) {
                              final trimmed = (value ?? '').trim();
                              if (trimmed.isEmpty) return null;
                              final parsed = int.tryParse(trimmed);
                              if (parsed == null ||
                                  parsed < 1800 ||
                                  parsed > DateTime.now().year) {
                                return 'Tahun tidak valid.';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _legalDocController,
                      enabled: !_saving,
                      textInputAction: TextInputAction.done,
                      decoration: _inputDecoration(
                        label: 'Nama dokumen legalitas (opsional)',
                        hint: 'mis. akta-pendirian.pdf',
                        helperText: 'Dokumen hanya dilihat admin untuk verifikasi, tidak ditampilkan ke publik.',
                        errorText: _serverFieldError('legal_document_name'),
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
                          : const Text(
                              'Simpan profil lembaga',
                              style: TextStyle(fontWeight: FontWeight.w600),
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
