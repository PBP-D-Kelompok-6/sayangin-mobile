// Halaman Ubah Preferensi (/api/profile/preferences/) untuk akun Personal.
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../shared/app_colors.dart';
import '../../shared/editorial_header.dart';
import '../models.dart';
import '../profile_api.dart';

class EditPreferencesPage extends StatefulWidget {
  final UserPreferences preferences;
  final ProfileApi? api;

  const EditPreferencesPage({super.key, required this.preferences, this.api});

  @override
  State<EditPreferencesPage> createState() => _EditPreferencesPageState();
}

class _EditPreferencesPageState extends State<EditPreferencesPage> {
  late final Set<String> _selectedSizes = {...widget.preferences.sizes};
  late final Set<String> _selectedCategories = {
    ...widget.preferences.categories,
  };
  late bool _reminderEnabled = widget.preferences.reminderEnabled;
  late bool _emailNewsEnabled = widget.preferences.emailNewsEnabled;

  bool _saving = false;
  String? _formError;

  ProfileApi get _api =>
      widget.api ?? ProfileApi(context.read<CookieRequest>());

  List<String> get _allSizeOptions => [
    ...profileSizeOptions,
    for (final extra in widget.preferences.sizes)
      if (!profileSizeOptions.contains(extra)) extra,
  ];

  List<String> get _allCategoryOptions => [
    ...profileCategoryOptions,
    for (final extra in widget.preferences.categories)
      if (!profileCategoryOptions.contains(extra)) extra,
  ];

  Future<void> _submit() async {
    setState(() {
      _formError = null;
      _saving = true;
    });

    final orderedSizes = [
      for (final size in _allSizeOptions)
        if (_selectedSizes.contains(size)) size,
    ];
    final orderedCategories = [
      for (final category in _allCategoryOptions)
        if (_selectedCategories.contains(category)) category,
    ];

    try {
      await _api.updatePreferences(
        sizes: orderedSizes,
        categories: orderedCategories,
        reminderEnabled: _reminderEnabled,
        emailNewsEnabled: _emailNewsEnabled,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Preferensi berhasil disimpan.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.pop(context, true);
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
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: buildEditorialAppBar(
        title: 'Preferensi',
        accent: 'kamu',
        titleSize: 28,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                  _SectionBox(
                    title: 'Ukuran pakaian',
                    subtitle:
                        'Pilih satu atau lebih ukuran yang sering kamu pakai.',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final size in _allSizeOptions)
                          FilterChip(
                            label: Text(size),
                            selected: _selectedSizes.contains(size),
                            selectedColor: const Color(0xFFF6E3E6),
                            checkmarkColor: AppColors.maroon,
                            labelStyle: TextStyle(
                              color: _selectedSizes.contains(size)
                                  ? AppColors.maroon
                                  : AppColors.ink,
                              fontWeight: FontWeight.w600,
                            ),
                            side: BorderSide(
                              color: _selectedSizes.contains(size)
                                  ? AppColors.maroon
                                  : AppColors.border,
                            ),
                            onSelected: _saving
                                ? null
                                : (selected) => setState(() {
                                    if (selected) {
                                      _selectedSizes.add(size);
                                    } else {
                                      _selectedSizes.remove(size);
                                    }
                                  }),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SectionBox(
                    title: 'Kategori favorit',
                    subtitle: 'Membantu menyesuaikan rekomendasi barang preloved untukmu.',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final category in _allCategoryOptions)
                          FilterChip(
                            label: Text(category),
                            selected: _selectedCategories.contains(category),
                            selectedColor: const Color(0xFFF6E3E6),
                            checkmarkColor: AppColors.maroon,
                            labelStyle: TextStyle(
                              color: _selectedCategories.contains(category)
                                  ? AppColors.maroon
                                  : AppColors.ink,
                              fontWeight: FontWeight.w600,
                            ),
                            side: BorderSide(
                              color: _selectedCategories.contains(category)
                                  ? AppColors.maroon
                                  : AppColors.border,
                            ),
                            onSelected: _saving
                                ? null
                                : (selected) => setState(() {
                                    if (selected) {
                                      _selectedCategories.add(category);
                                    } else {
                                      _selectedCategories.remove(category);
                                    }
                                  }),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Material(
                    color: Colors.white,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        SwitchListTile(
                          value: _reminderEnabled,
                          activeThumbColor: AppColors.maroon,
                          title: Text(
                            'Ingatkan barang yang jarang dipakai',
                            style: text.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                          subtitle: Text(
                            'Setelah 6 bulan tidak dipakai',
                            style: text.bodySmall?.copyWith(
                              color: AppColors.inkMuted,
                            ),
                          ),
                          onChanged: _saving
                              ? null
                              : (value) =>
                                    setState(() => _reminderEnabled = value),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          value: _emailNewsEnabled,
                          activeThumbColor: AppColors.maroon,
                          title: Text(
                            'Kabar barang baru lewat email',
                            style: text.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                          subtitle: Text(
                            'Maksimal satu email per minggu',
                            style: text.bodySmall?.copyWith(
                              color: AppColors.inkMuted,
                            ),
                          ),
                          onChanged: _saving
                              ? null
                              : (value) =>
                                    setState(() => _emailNewsEnabled = value),
                        ),
                      ],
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
                            'Simpan preferensi',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionBox extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const _SectionBox({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: text.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: text.bodySmall?.copyWith(color: AppColors.inkMuted),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
