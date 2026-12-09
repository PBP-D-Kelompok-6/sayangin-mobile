// Halaman Manajemen Alamat Pengiriman (/api/addresses/...).
// Mendukung filter label, pencarian teks, tambah, ubah, hapus, dan set alamat utama.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../auth/models.dart';
import '../../impact/widgets.dart' show ErrorView;
import '../../shared/app_colors.dart';
import '../../shared/editorial_header.dart';
import '../models.dart';
import '../profile_api.dart';
import 'address_form_page.dart';

class AddressListPage extends StatefulWidget {
  final AuthUser? user;
  final ProfileApi? api;

  const AddressListPage({super.key, this.user, this.api});

  @override
  State<AddressListPage> createState() => _AddressListPageState();
}

class _AddressListPageState extends State<AddressListPage> {
  String _selectedLabel = 'ALL';
  final _searchController = TextEditingController();
  Timer? _searchDebounce;
  late Future<List<UserAddress>> _future;
  bool _hasAnyAddress = false;
  bool _busyAction = false;

  ProfileApi get _api =>
      widget.api ?? ProfileApi(context.read<CookieRequest>());

  bool get _hasFilter =>
      _selectedLabel != 'ALL' || _searchController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _load() {
    final hasFilter = _hasFilter;
    _future = _api
        .fetchAddresses(
          label: _selectedLabel == 'ALL' ? '' : _selectedLabel,
          query: _searchController.text.trim(),
        )
        .then((list) {
          if (!hasFilter) {
            _hasAnyAddress = list.isNotEmpty;
          } else if (list.isNotEmpty) {
            _hasAnyAddress = true;
          }
          return list;
        });
  }

  void _reload() => setState(_load);

  void _onSearchChanged(String _) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) _reload();
    });
  }

  Future<void> _openForm([UserAddress? address]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddressFormPage(
          address: address,
          user: widget.user,
          defaultPrimary: address == null && !_hasAnyAddress,
          api: widget.api,
        ),
      ),
    );
    if (changed == true && mounted) _reload();
  }

  Future<void> _setPrimary(UserAddress address) async {
    if (_busyAction) return;
    setState(() => _busyAction = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _api.setPrimaryAddress(address.id);
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Alamat utama berhasil diubah.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      _reload();
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Gagal mengubah alamat utama: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  Future<void> _deleteAddress(UserAddress address) async {
    if (_busyAction) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus alamat?'),
        content: Text(
          'Alamat "${address.labelDisplay} — ${address.formattedAddress}" akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.maroon),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busyAction = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _api.deleteAddress(address.id);
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Alamat berhasil dihapus.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      _reload();
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Gagal menghapus alamat: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filterEntries = <MapEntry<String, String>>[
      const MapEntry('ALL', 'Semua'),
      ...addressLabelOptions.entries,
    ];

    return Scaffold(
      appBar: buildEditorialAppBar(
        title: 'Alamat',
        accent: 'pengiriman',
        titleSize: 28,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: AppColors.ink,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: 'Cari jalan, kota, atau penerima…',
                    isDense: true,
                    filled: true,
                    fillColor: Colors.white,
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            tooltip: 'Bersihkan',
                            onPressed: () {
                              _searchController.clear();
                              _reload();
                            },
                            icon: const Icon(Icons.close, size: 18),
                          )
                        : null,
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
                      borderSide: const BorderSide(
                        color: AppColors.maroon,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final entry in filterEntries) ...[
                        ChoiceChip(
                          label: Text(entry.value),
                          selected: _selectedLabel == entry.key,
                          selectedColor: const Color(0xFFF6E3E6),
                          labelStyle: TextStyle(
                            color: _selectedLabel == entry.key
                                ? AppColors.maroon
                                : AppColors.ink,
                            fontWeight: FontWeight.w600,
                          ),
                          side: BorderSide(
                            color: _selectedLabel == entry.key
                                ? AppColors.maroon
                                : AppColors.border,
                          ),
                          onSelected: (_) {
                            setState(() {
                              _selectedLabel = entry.key;
                              _load();
                            });
                          },
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<UserAddress>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorView(error: snapshot.error!, onRetry: _reload);
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final addresses = snapshot.data!;
                if (addresses.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.location_off_outlined,
                            size: 44,
                            color: AppColors.inkMuted,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _hasFilter
                                ? 'Tidak ada alamat yang cocok dengan filter saat ini.'
                                : 'Belum ada alamat pengiriman tersimpan.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: AppColors.inkSoft),
                          ),
                          const SizedBox(height: 14),
                          if (_hasFilter)
                            OutlinedButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _selectedLabel = 'ALL';
                                  _load();
                                });
                              },
                              child: const Text('Reset filter'),
                            )
                          else
                            FilledButton.icon(
                              onPressed: () => _openForm(),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.ink,
                              ),
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('Tambah alamat'),
                            ),
                        ],
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    _reload();
                    await _future;
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    children: [
                      for (final addr in addresses)
                        _ManagedAddressCard(
                          address: addr,
                          busy: _busyAction,
                          onSetPrimary: () => _setPrimary(addr),
                          onEdit: () => _openForm(addr),
                          onDelete: () => _deleteAddress(addr),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ManagedAddressCard extends StatelessWidget {
  final UserAddress address;
  final bool busy;
  final VoidCallback onSetPrimary;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ManagedAddressCard({
    required this.address,
    required this.busy,
    required this.onSetPrimary,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final displayAddr = address.formattedAddress.trim().isNotEmpty
        ? address.formattedAddress.trim()
        : [
            address.address,
            address.district,
            address.city,
            address.postalCode,
          ].where((p) => p.trim().isNotEmpty).join(', ');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: address.isPrimary ? AppColors.maroon : AppColors.border,
          width: address.isPrimary ? 1.4 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.grey100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  address.labelDisplay,
                  style: text.labelSmall?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (address.isPrimary) ...[
                const SizedBox(width: 8),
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
                    'Utama',
                    style: text.labelSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              if (address.rajaongkirCityId.isNotEmpty) ...[
                const SizedBox(width: 8),
                Text(
                  '#${address.rajaongkirCityId}',
                  style: text.labelSmall?.copyWith(
                    color: AppColors.inkMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ],
          ),
          if (address.recipientName.trim().isNotEmpty ||
              address.phoneNumber.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              [
                address.recipientName.trim(),
                address.phoneNumber.trim(),
              ].where((p) => p.isNotEmpty).join(' · '),
              style: text.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            displayAddr,
            style: text.bodySmall?.copyWith(
              color: AppColors.inkSoft,
              height: 1.4,
            ),
          ),
          const Divider(height: 20),
          Row(
            children: [
              if (!address.isPrimary)
                TextButton(
                  onPressed: busy ? null : onSetPrimary,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Jadikan utama'),
                ),
              const Spacer(),
              TextButton(
                onPressed: busy ? null : onEdit,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.maroon,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Ubah',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              TextButton(
                onPressed: busy ? null : onDelete,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.inkMuted,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Hapus'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
