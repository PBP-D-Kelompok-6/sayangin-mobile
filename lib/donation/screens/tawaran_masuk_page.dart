import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../impact/widgets.dart' show ErrorView;
import '../../shared/app_colors.dart';
import '../donation_api.dart';
import '../models.dart';
import '../widgets.dart';

class TawaranMasukPage extends StatefulWidget {
  final bool embedded;
  final int refreshVersion;
  final VoidCallback? onDataChanged;

  const TawaranMasukPage({
    super.key,
    this.embedded = false,
    this.refreshVersion = 0,
    this.onDataChanged,
  });

  @override
  State<TawaranMasukPage> createState() => _TawaranMasukPageState();
}

class _TawaranMasukPageState extends State<TawaranMasukPage> {
  String? _bannerMessage;
  bool _bannerError = false;
  late Future<List<Penawaran>> _future;
  final Set<int> _busyIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant TawaranMasukPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshVersion != widget.refreshVersion) {
      setState(_load);
    }
  }

  void _load() {
    _future = DonationApi(context.read<CookieRequest>()).fetchPenawaran();
  }

  void _reload([String? msg]) {
    setState(() {
      if (msg != null) {
        _bannerMessage = msg;
        _bannerError = false;
      }
      _load();
    });
    widget.onDataChanged?.call();
  }

  Future<void> _terima(Penawaran item) async {
    if (_busyIds.contains(item.id)) return;
    setState(() => _busyIds.add(item.id));
    try {
      await DonationApi(context.read<CookieRequest>()).terimaPenawaran(item.id);
      if (!mounted) return;
      _reload(
        'Tawaran diterima. Menunggu pengiriman barang dari @${item.donaturUsername}.',
      );
    } on DonationApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _bannerMessage = e.message;
        _bannerError = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _bannerMessage = 'Gagal menerima tawaran. Periksa koneksi internetmu lalu coba lagi.';
        _bannerError = true;
      });
    } finally {
      if (mounted) {
        setState(() => _busyIds.remove(item.id));
      } else {
        _busyIds.remove(item.id);
      }
    }
  }

  Future<void> _tolak(Penawaran item) async {
    if (_busyIds.contains(item.id)) return;
    final ok = await showDonationConfirmDialog(
      context: context,
      title: 'Tolak tawaran ini?',
      message:
          'Tawaran "${item.jumlah} ${item.namaBarang}" dari @${item.donaturUsername} akan ditolak.',
      cancelLabel: 'Batal',
      confirmLabel: 'OK',
      isDestructive: true,
    );
    if (!ok || !mounted) return;

    setState(() => _busyIds.add(item.id));
    try {
      await DonationApi(context.read<CookieRequest>()).tolakPenawaran(item.id);
      if (!mounted) return;
      _reload('Tawaran dari @${item.donaturUsername} telah ditolak.');
    } on DonationApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _bannerMessage = e.message;
        _bannerError = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _bannerMessage =
            'Gagal menolak tawaran. Periksa koneksi internetmu lalu coba lagi.';
        _bannerError = true;
      });
    } finally {
      if (mounted) {
        setState(() => _busyIds.remove(item.id));
      } else {
        _busyIds.remove(item.id);
      }
    }
  }

  Future<void> _tandaiDiterima(Penawaran item) async {
    if (_busyIds.contains(item.id)) return;
    final ok = await showDonationConfirmDialog(
      context: context,
      title: 'Barang sudah diterima secara fisik?',
      message: 'Status donasi akan dipindahkan ke riwayat selesai dan progres kebutuhan akan bertambah.',
      cancelLabel: 'Batal',
      confirmLabel: 'OK',
    );
    if (!ok || !mounted) return;

    setState(() => _busyIds.add(item.id));
    try {
      await DonationApi(context.read<CookieRequest>())
          .selesaikanPenawaran(item.id);
      if (!mounted) return;
      _reload('Barang "${item.namaBarang}" ditandai sudah diterima!');
    } on DonationApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _bannerMessage = e.message;
        _bannerError = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _bannerMessage = 'Gagal menandai penerimaan barang. Periksa koneksi internetmu lalu coba lagi.';
        _bannerError = true;
      });
    } finally {
      if (mounted) {
        setState(() => _busyIds.remove(item.id));
      } else {
        _busyIds.remove(item.id);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = FutureBuilder<List<Penawaran>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.maroon),
          );
        }
        if (snapshot.hasError) {
          return ErrorView(
            error: donationErrorMessage(
              snapshot.error!,
              fallback: 'Gagal memuat tawaran masuk. Periksa koneksi internetmu lalu coba lagi.',
            ),
            onRetry: _reload,
          );
        }

        final all = snapshot.data ?? [];
        final aktif = all
            .where((p) => p.status == 'menunggu' || p.status == 'diterima')
            .toList();

        return RefreshIndicator(
          color: AppColors.maroon,
          onRefresh: () async {
            _reload();
            try {
              await _future;
            } catch (_) {}
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              if (_bannerMessage != null) ...[
                DonationBanner(
                  message: _bannerMessage!,
                  isError: _bannerError,
                  onDismiss: () => setState(() => _bannerMessage = null),
                ),
                const SizedBox(height: 14),
              ],
              if (aktif.isEmpty)
                const DonationEmptyView(
                  icon: Icons.inbox_outlined,
                  title: 'Belum ada tawaran masuk',
                  subtitle: 'Tawaran barang dari donatur akan muncul di sini untuk kamu tinjau.',
                )
              else ...[
                const DonationEyebrow('MITRA · DONASI'),
                const SizedBox(height: 4),
                const DonationSerifTitle(
                  normalText: 'Tawaran ',
                  italicAccent: 'masuk',
                ),
                const SizedBox(height: 12),
                ...aktif.map((item) => _buildOfferCard(item)),
              ],
            ],
          ),
        );
      },
    );

    if (widget.embedded) return body;

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        backgroundColor: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        iconTheme: const IconThemeData(color: AppColors.ink),
        title: const Text(
          'Tawaran masuk',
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
      body: body,
    );
  }

  Widget _buildOfferCard(Penawaran item) {
    final isWaitingItem = item.status == 'diterima';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${item.jumlah} ${item.namaBarang}${item.ukuran.isNotEmpty ? ', ukuran ${item.ukuran}' : ''}',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'dari @${item.donaturUsername} · ${item.kondisiLabel.toLowerCase()} · ${item.metodeLabel}',
            style: const TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
          ),
          if (item.pesan.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '"${item.pesan}"',
              style: const TextStyle(
                fontSize: 13,
                fontStyle: FontStyle.italic,
                color: AppColors.inkSoft,
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (!isWaitingItem)
            Row(
              children: [
                DonationOutlinePillButton(
                  label: 'Tolak',
                  height: 36,
                  textColor: DonationPalette.dangerRed,
                  onPressed: _busyIds.contains(item.id)
                      ? null
                      : () => _tolak(item),
                ),
                const SizedBox(width: 10),
                DonationPillButton(
                  label: 'Terima',
                  height: 36,
                  isLoading: _busyIds.contains(item.id),
                  onPressed: _busyIds.contains(item.id)
                      ? null
                      : () => _terima(item),
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Menunggu barang${item.tanggalRencana != null ? ' · ${formatShortDate(item.tanggalRencana!)}' : ''}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.maroon,
                    ),
                  ),
                ),
                DonationPillButton(
                  label: 'Tandai diterima',
                  height: 36,
                  isLoading: _busyIds.contains(item.id),
                  onPressed: _busyIds.contains(item.id)
                      ? null
                      : () => _tandaiDiterima(item),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
