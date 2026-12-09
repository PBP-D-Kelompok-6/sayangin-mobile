// Halaman Ubah / Atur Kata Sandi (/api/security/password/) untuk akun Personal & Lembaga.
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_provider.dart';
import '../../shared/app_colors.dart';
import '../../shared/editorial_header.dart';
import '../profile_api.dart';

class ChangePasswordPage extends StatefulWidget {
  final bool hasUsablePassword;
  final ProfileApi? api;

  const ChangePasswordPage({
    super.key,
    required this.hasUsablePassword,
    this.api,
  });

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _oldController = TextEditingController();
  final _new1Controller = TextEditingController();
  final _new2Controller = TextEditingController();

  bool _obscureOld = true;
  bool _obscureNew1 = true;
  bool _obscureNew2 = true;
  bool _saving = false;
  String? _formError;
  Map<String, dynamic> _fieldErrors = {};

  ProfileApi get _api =>
      widget.api ?? ProfileApi(context.read<CookieRequest>());

  @override
  void dispose() {
    _oldController.dispose();
    _new1Controller.dispose();
    _new2Controller.dispose();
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

    setState(() => _saving = true);
    try {
      final message = await _api.changePassword(
        oldPassword: widget.hasUsablePassword ? _oldController.text : '',
        newPassword1: _new1Controller.text,
        newPassword2: _new2Controller.text,
      );
      if (!mounted) return;

      context.read<AuthProvider>().updateUserSummary(hasUsablePassword: true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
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
    String? helperText,
    String? errorText,
    required bool obscure,
    required VoidCallback onToggle,
  }) {
    return InputDecoration(
      labelText: label,
      helperText: helperText,
      errorText: errorText,
      errorMaxLines: 3,
      filled: true,
      fillColor: Colors.white,
      suffixIcon: IconButton(
        tooltip: obscure ? 'Tampilkan' : 'Sembunyikan',
        onPressed: onToggle,
        icon: Icon(
          obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          color: AppColors.inkMuted,
        ),
      ),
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
    final titlePrefix = widget.hasUsablePassword ? 'Ubah' : 'Atur';

    return Scaffold(
      appBar: buildEditorialAppBar(
        title: titlePrefix,
        accent: 'Kata Sandi',
        titleSize: 28,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      widget.hasUsablePassword
                          ? 'Gunakan minimal 8 karakter agar akunmu tetap aman. Sesi loginmu akan tetap aktif setelah kata sandi diubah.'
                          : 'Akunmu belum memiliki kata sandi. Atur kata sandi minimal 8 karakter agar kamu bisa masuk langsung dengan email atau username.',
                      style: text.bodyMedium?.copyWith(
                        color: AppColors.inkSoft,
                        height: 1.45,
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
                    if (widget.hasUsablePassword) ...[
                      TextFormField(
                        controller: _oldController,
                        enabled: !_saving,
                        obscureText: _obscureOld,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.password],
                        decoration: _inputDecoration(
                          label: 'Kata sandi saat ini',
                          errorText: _serverFieldError('old_password'),
                          obscure: _obscureOld,
                          onToggle: () =>
                              setState(() => _obscureOld = !_obscureOld),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Masukkan kata sandi saat ini.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                    ],
                    TextFormField(
                      controller: _new1Controller,
                      enabled: !_saving,
                      obscureText: _obscureNew1,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newPassword],
                      decoration: _inputDecoration(
                        label: 'Kata sandi baru',
                        helperText: 'Minimal 8 karakter',
                        errorText: _serverFieldError('new_password1'),
                        obscure: _obscureNew1,
                        onToggle: () =>
                            setState(() => _obscureNew1 = !_obscureNew1),
                      ),
                      validator: (value) {
                        if (value == null || value.length < 8) {
                          return 'Kata sandi baru minimal 8 karakter.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _new2Controller,
                      enabled: !_saving,
                      obscureText: _obscureNew2,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.newPassword],
                      onFieldSubmitted: (_) => _saving ? null : _submit(),
                      decoration: _inputDecoration(
                        label: 'Ulangi kata sandi baru',
                        errorText: _serverFieldError('new_password2'),
                        obscure: _obscureNew2,
                        onToggle: () =>
                            setState(() => _obscureNew2 = !_obscureNew2),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Konfirmasi kata sandi baru wajib diisi.';
                        }
                        if (value != _new1Controller.text) {
                          return 'Konfirmasi kata sandi baru belum cocok.';
                        }
                        return null;
                      },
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
                              'Simpan kata sandi',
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
