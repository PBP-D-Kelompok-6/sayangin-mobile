// Daftar tantangan milik user (/dampak/api/tantangan/), dengan filter dropdown,
// tombol Ubah/Hapus pada kartu, dialog konfirmasi hapus, dan empty state sesuai Figma.
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../impact_api.dart';
import '../models.dart';
import '../widgets.dart';
import 'challenge_form_page.dart';

const Map<String, String> _statusOptions = {
  '': 'Semua status',
  'berjalan': 'Masih berjalan',
  'berakhir': 'Sudah berakhir',
};

class ChallengeListPage extends StatefulWidget {
  const ChallengeListPage({super.key});

  @override
  State<ChallengeListPage> createState() => _ChallengeListPageState();
}

class _ChallengeListPageState extends State<ChallengeListPage> {
  String _kind = '';
  String _status = '';
  bool _deleting = false;
  late Future<List<Challenge>> _future;

  ImpactApi get _api => ImpactApi(context.read<CookieRequest>());

  bool get _hasFilter => _kind.isNotEmpty || _status.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = _api.challenges(kind: _kind, status: _status);
  }

  void _reload() => setState(_load);

  void _clearFilter() {
    _kind = '';
    _status = '';
    _reload();
  }

  Future<void> _openForm([Challenge? challenge]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ChallengeFormPage(challenge: challenge),
      ),
    );
    if (changed == true && mounted) _reload();
  }

  Future<void> _delete(Challenge challenge) async {
    if (_deleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _DeleteChallengeDialog(title: challenge.title),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await _api.deleteChallenge(challenge.id);
      if (!mounted) return;
      showImpactToast(context, 'Tantangan dihapus.');
      _reload();
    } on ImpactApiException catch (e) {
      if (mounted) showImpactToast(context, e.message);
    } catch (_) {
      if (mounted) {
        showImpactToast(
          context,
          'Gagal menghapus tantangan. Periksa koneksi lalu coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: impactTheme(context),
      child: Scaffold(
        appBar: buildImpactAppBar(
          context,
          title: 'Tantangan',
          accent: 'pribadi',
          titleSize: 28,
        ),
        body: FutureBuilder<List<Challenge>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ImpactErrorView(error: snapshot.error!, onRetry: _reload);
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final rows = snapshot.data!;
            final showFilters = rows.isNotEmpty || _hasFilter;

            return RefreshIndicator(
              onRefresh: () async {
                _reload();
                await _future;
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  const ImpactBreadcrumb(
                    parent: 'Dampak',
                    current: 'Tantangan pribadi',
                  ),
                  const SizedBox(height: 14),
                  const ImpactEyebrow('Buat targetmu sendiri'),
                  const SizedBox(height: 4),
                  const ImpactHeading(
                    leading: 'Tantangan ',
                    emphasis: 'pribadi',
                  ),
                  const SizedBox(height: 16),
                  SilverPillButton(
                    label: '+ Tambah tantangan',
                    onPressed: () => _openForm(),
                    expand: true,
                    height: 48,
                  ),
                  if (showFilters) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _FilterPillDropdown(
                            value: _kind,
                            items: {'': 'Semua jenis', ...challengeKinds},
                            onChanged: (value) {
                              _kind = value;
                              _reload();
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _FilterPillDropdown(
                            value: _status,
                            items: _statusOptions,
                            onChanged: (value) {
                              _status = value;
                              _reload();
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (rows.isEmpty)
                    _EmptyChallengesCard(
                      hasFilter: _hasFilter,
                      kindLabel: challengeKinds[_kind],
                      status: _status,
                      onClearFilter: _clearFilter,
                      onCreate: () => _openForm(),
                    )
                  else
                    for (final challenge in rows)
                      ChallengeCard(
                        challenge: challenge,
                        onTap: () => _openForm(challenge),
                        onEdit: () => _openForm(challenge),
                        onDelete: _deleting ? null : () => _delete(challenge),
                      ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _FilterPillDropdown extends StatelessWidget {
  final String value;
  final Map<String, String> items;
  final ValueChanged<String> onChanged;

  const _FilterPillDropdown({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final active = value.isNotEmpty;
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: active ? ImpactColors.ink : ImpactColors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: active ? ImpactColors.ink : ImpactColors.inputBorder,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          dropdownColor: ImpactColors.white,
          iconEnabledColor: active ? ImpactColors.white : ImpactColors.ink,
          selectedItemBuilder: (_) => [
            for (final label in items.values)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: active ? ImpactColors.white : ImpactColors.ink,
                  ),
                ),
              ),
          ],
          items: [
            for (final entry in items.entries)
              DropdownMenuItem(
                value: entry.key,
                child: Text(
                  entry.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: ImpactColors.ink),
                ),
              ),
          ],
          onChanged: (next) {
            if (next != null) onChanged(next);
          },
        ),
      ),
    );
  }
}

class _EmptyChallengesCard extends StatelessWidget {
  final bool hasFilter;
  final String? kindLabel;
  final String status;
  final VoidCallback onClearFilter;
  final VoidCallback onCreate;

  const _EmptyChallengesCard({
    required this.hasFilter,
    required this.kindLabel,
    required this.status,
    required this.onClearFilter,
    required this.onCreate,
  });

  String _emptyFilterMessage() {
    final parts = <String>[];
    if (kindLabel != null) parts.add(kindLabel!.toLowerCase());
    if (status == 'berjalan') {
      parts.add('yang masih berjalan');
    } else if (status == 'berakhir') {
      parts.add('yang sudah berakhir');
    }
    if (parts.isEmpty) {
      return 'Tidak ada tantangan yang cocok. Coba ubah jenis atau status.';
    }
    return 'Belum ada tantangan ${parts.join(' ')}. Coba ubah jenis atau status.';
  }

  @override
  Widget build(BuildContext context) {
    return ImpactDashedCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: ImpactColors.grey100,
            ),
            child: Icon(
              hasFilter ? Icons.search : Icons.track_changes_outlined,
              color: ImpactColors.maroon,
              size: 26,
            ),
          ),
          const SizedBox(height: 12),
          hasFilter
              ? const ImpactHeading(
                  leading: 'Tidak ada yang ',
                  emphasis: 'cocok',
                  fontSize: 22,
                )
              : const ImpactHeading(
                  leading: 'Belum ada ',
                  emphasis: 'tantangan',
                  fontSize: 22,
                ),
          const SizedBox(height: 8),
          Text(
            hasFilter ? _emptyFilterMessage() : 'Buat target kecil, misalnya jual 3 barang minggu ini. Progresnya dihitung otomatis dari aksimu.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: ImpactColors.inkSoft,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          if (hasFilter)
            OutlinedButton(
              onPressed: onClearFilter,
              style: impactOutlinePillStyle(height: 40),
              child: const Text('Hapus filter'),
            )
          else
            SilverPillButton(
              label: '+ Buat tantangan pertama',
              onPressed: onCreate,
              height: 42,
            ),
        ],
      ),
    );
  }
}

class _DeleteChallengeDialog extends StatelessWidget {
  final String title;

  const _DeleteChallengeDialog({required this.title});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: ImpactColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ImpactEyebrow('Hapus tantangan'),
            const SizedBox(height: 6),
            const ImpactHeading(
              leading: 'Hapus ',
              emphasis: 'tantangan',
              trailing: ' ini?',
              fontSize: 24,
            ),
            const SizedBox(height: 10),
            Text(
              '“$title” akan dihapus permanen. Aksi yang sudah kamu lakukan tetap tercatat dan poinmu tidak berkurang.',
              style: const TextStyle(
                fontSize: 14,
                color: ImpactColors.inkSoft,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  style: impactOutlinePillStyle(height: 40),
                  child: const Text('Batal'),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: impactDarkPillStyle(height: 40),
                  child: const Text('Ya, hapus'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
