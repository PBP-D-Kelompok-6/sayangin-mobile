// Halaman Hapus Akun Permanen (/api/security/delete-account/) untuk akun Personal & Lembaga.
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_provider.dart';
import '../../shared/app_colors.dart';
import '../../shared/editorial_header.dart';
import '../profile_api.dart';

class DeleteAccountPage extends StatefulWidget {
  final bool hasUsablePassword;
  final bool isLembaga;
  final ProfileApi? api;

  const DeleteAccountPage({
    super.key,
    required this.hasUsablePassword,
    required this.isLembaga,
    this.api,
  });

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmTextController = TextEditingController();

  bool _obscurePassword = true;
  bool _deleting = false;
  String? _formError;

  ProfileApi get _api =>
      widget.api ?? ProfileApi(context.read<CookieRequest>());

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmTextController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _formError = null);
    if (!_formKey.currentState!.validate()) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus akun permanen?'),
        content: Text(
          widget.isLembaga
              ? 'Akun lembaga beserta profil dan daftar kebutuhan akan dihapus permanen dan tidak bisa dikembalikan.'
              : 'Seluruh data profil, alamat tersimpan, dan lemari digitalmu akan dihapus permanen dan tidak bisa dikembalikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.maroon),
            child: const Text('Ya, hapus permanen'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      await _api.deleteAccount(
        password: widget.hasUsablePassword ? _passwordController.text : '',
        confirmText: widget.hasUsablePassword
            ? ''
            : _confirmTextController.text.trim().toUpperCase(),
      );
      if (!mounted) return;

      await context.read<AuthProvider>().clearSessionLocally();
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Akun Anda telah dihapus permanen.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on ProfileApiException catch (e) {
      if (!mounted) return;
      setState(() => _formError = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _formError =
            'Tidak dapat terhubung ke server. Periksa koneksi internetmu.${kDebugMode ? '\n($e)' : ''}';
      });
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: buildEditorialAppBar(
        title: 'Hapus',
        accent: widget.isLembaga ? 'akun lembaga' : 'akun',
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
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFDECEC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFF3B5B5)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: AppColors.maroon,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Tindakan ini bersifat permanen',
                                  style: text.titleSmall?.copyWith(
                                    color: AppColors.maroon,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  widget.isLembaga
                                      ? 'Data profil lembaga, dokumen legalitas, dan akses akun mitra tidak dapat dipulihkan setelah dihapus.'
                                      : 'Data profil, alamat pengiriman, preferensi, dan isi lemari digitalmu tidak dapat dipulihkan setelah akun dihapus.',
                                  style: text.bodySmall?.copyWith(
                                    color: AppColors.inkSoft,
                                    height: 1.45,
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
                    if (widget.hasUsablePassword)
                      TextFormField(
                        controller: _passwordController,
                        enabled: !_deleting,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        onFieldSubmitted: (_) => _deleting ? null : _submit(),
                        decoration: InputDecoration(
                          labelText: 'Masukkan kata sandi untuk konfirmasi',
                          filled: true,
                          fillColor: Colors.white,
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword
                                ? 'Tampilkan'
                                : 'Sembunyikan',
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: AppColors.inkMuted,
                            ),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.maroon,
                              width: 1.5,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Masukkan kata sandi Anda untuk mengonfirmasi penghapusan akun.';
                          }
                          return null;
                        },
                      )
                    else
                      TextFormField(
                        controller: _confirmTextController,
                        enabled: !_deleting,
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _deleting ? null : _submit(),
                        decoration: InputDecoration(
                          labelText: 'Ketik HAPUS untuk konfirmasi',
                          hintText: 'HAPUS',
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.maroon,
                              width: 1.5,
                            ),
                          ),
                        ),
                        validator: (value) {
                          final trimmed = (value ?? '').trim().toUpperCase();
                          if (trimmed.isEmpty) {
                            return 'Ketik HAPUS untuk mengonfirmasi penghapusan akun.';
                          }
                          if (trimmed != 'HAPUS') {
                            return 'Teks konfirmasi tidak cocok. Ketik HAPUS dengan benar.';
                          }
                          return null;
                        },
                      ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _deleting ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.maroon,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: _deleting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.delete_forever_outlined, size: 20),
                      label: Text(
                        widget.isLembaga
                            ? 'Hapus akun lembaga'
                            : 'Hapus akun permanen',
                        style: const TextStyle(fontWeight: FontWeight.w600),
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
