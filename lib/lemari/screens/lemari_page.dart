// Halaman utama Lemari Digital (/lemari/api/ringkasan/ + /lemari/api/barang/), sesuai desain Figma
// "App · B2 Lemari Digital": pengingat barang lama, tab Semua/Dijual/Didonasikan, dan grid barang.
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_provider.dart';
import '../../auth/screens/login_page.dart';
import '../../impact/widgets.dart' show ErrorView;
import '../../shared/api_config.dart';
import '../../shared/editorial_header.dart';
import '../lemari_api.dart';
import '../models.dart';
import '../style.dart';
import '../widgets.dart';
import 'lemari_detail_page.dart';
import 'lemari_form_page.dart';
import 'lemari_sell_page.dart';

class LemariPage extends StatefulWidget {
  final VoidCallback? onLoginRequested;

  const LemariPage({super.key, this.onLoginRequested});

  @override
  State<LemariPage> createState() => _LemariPageState();
}

class _LemariPageState extends State<LemariPage> {
  static const _sortLabels = {
    'listed': 'Terbaru dicatat',
    'usage': 'Paling lama tidak dipakai',
    'category': 'Kategori',
  };

  String _tab = ''; // "" = semua
  String _sort = 'listed';
  Future<(LemariSummary, List<WardrobeItem>)>? _future;
  int? _loadedAuthVersion;
  final Set<int> _keepingIds = {};

  LemariApi get _api => LemariApi(context.read<CookieRequest>());

  AuthProvider? _maybeAuth(BuildContext context, {bool listen = false}) {
    try {
      return Provider.of<AuthProvider>(context, listen: listen);
    } on ProviderNotFoundException {
      return null;
    }
  }

  Map<String, dynamic>? _sessionUser(CookieRequest request) {
    final nested = request.jsonData['user'];
    if (nested is Map<String, dynamic>) return nested;
    if (nested is Map) return Map<String, dynamic>.from(nested);
    return null;
  }

  bool _isLembagaAccount(CookieRequest request, AuthProvider? auth) {
    if (auth?.isLembaga == true) return true;
    final role = (_sessionUser(request)?['role'] ?? request.jsonData['role'])
        ?.toString()
        .toUpperCase();
    return role == 'LEMBAGA';
  }

  bool _isGuest(CookieRequest request, AuthProvider? auth) {
    if (auth != null) return !auth.isLoggedIn && !request.loggedIn;
    return !request.loggedIn;
  }

  void _openLogin() {
    if (widget.onLoginRequested != null) {
      widget.onLoginRequested!();
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  void _load() {
    final api = _api;
    _future = (api.summary(), api.items(sort: _sort, tab: _tab)).wait;
  }

  void _reload() => setState(_load);

  // buka halaman lain, lalu muat ulang daftar saat kembali (barang mungkin berubah)
  Future<void> _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (!mounted) return;
    final request = context.read<CookieRequest>();
    final auth = _maybeAuth(context);
    if (!_isLembagaAccount(request, auth) && !_isGuest(request, auth)) {
      _reload();
    }
  }

  // "Simpan" di kartu pengingat: barang tetap di lemari dan tidak diingatkan lagi (sama dengan web)
  Future<void> _keep(WardrobeItem item) async {
    if (_keepingIds.contains(item.id)) return;
    setState(() => _keepingIds.add(item.id));
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _api.toggleReminder(item.id);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${item.name} disimpan di lemari. Pengingatnya dimatikan.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      _reload();
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            lemariErrorMessage(
              error,
              fallback: 'Gagal mematikan pengingat. Coba lagi.',
            ),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _keepingIds.remove(item.id));
      } else {
        _keepingIds.remove(item.id);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.read<CookieRequest>();
    final auth = _maybeAuth(context, listen: true);
    final isLembaga = _isLembagaAccount(request, auth);
    final isGuest = !isLembaga && _isGuest(request, auth);

    if (isLembaga) {
      _future = null;
      _loadedAuthVersion = null;
      return Theme(
        data: lemariTheme(context),
        child: Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: Navigator.canPop(context),
            toolbarHeight: 64,
            titleSpacing: 16,
            title: const SerifTitle('Lemari', 'kamu', size: 30),
            actions: const [EditorialHeaderAccountButton()],
          ),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.checkroom_outlined,
                      size: 48,
                      color: LemariColors.maroon,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Khusus Akun Personal',
                      style: serif(24),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Lemari Digital hanya tersedia untuk akun Personal. Akun Lembaga Mitra berfokus pada pengelolaan kebutuhan dan penerimaan donasi.',
                      textAlign: TextAlign.center,
                      style: sans(14, color: LemariColors.soft, height: 1.5),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (isGuest) {
      _future = null;
      _loadedAuthVersion = null;
      return Theme(
        data: lemariTheme(context),
        child: Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: Navigator.canPop(context),
            toolbarHeight: 64,
            titleSpacing: 16,
            title: const SerifTitle('Lemari', 'kamu', size: 30),
            actions: const [EditorialHeaderAccountButton()],
          ),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.checkroom_outlined,
                      size: 48,
                      color: LemariColors.maroon,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Masuk untuk membuka lemarimu',
                      style: serif(26),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Catat isi lemarimu, dapatkan pengingat barang lama, lalu jual atau donasikan langsung dari akun personalmu.',
                      textAlign: TextAlign.center,
                      style: sans(14, color: LemariColors.soft, height: 1.5),
                    ),
                    const SizedBox(height: 20),
                    PillButton('Masuk', onPressed: _openLogin, height: 46),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final currentAuthVersion = auth?.authVersion;
    if (_future == null || _loadedAuthVersion != currentAuthVersion) {
      _loadedAuthVersion = currentAuthVersion;
      _load();
    }

    return Theme(
      data: lemariTheme(context),
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: Navigator.canPop(context),
          toolbarHeight: 64,
          titleSpacing: 16,
          title: const SerifTitle('Lemari', 'kamu', size: 30),
          actions: [
            PopupMenuButton<String>(
              tooltip: 'Urutkan',
              icon: const Icon(Icons.sort, size: 22),
              initialValue: _sort,
              onSelected: (sort) {
                _sort = sort;
                _reload();
              },
              itemBuilder: (_) => [
                for (final entry in _sortLabels.entries)
                  PopupMenuItem(value: entry.key, child: Text(entry.value)),
              ],
            ),
            const SizedBox(width: 4),
            const EditorialHeaderAccountButton(),
          ],
        ),
        body: FutureBuilder<(LemariSummary, List<WardrobeItem>)>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              final error = snapshot.error is ParallelWaitError
                  ? (snapshot.error as ParallelWaitError).errors.$1 ??
                        (snapshot.error as ParallelWaitError).errors.$2
                  : snapshot.error;
              return ErrorView(
                error: lemariErrorMessage(
                  error!,
                  fallback: 'Gagal memuat isi lemari. Periksa koneksi internetmu lalu coba lagi.',
                ),
                onRetry: _reload,
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final (summary, items) = snapshot.data!;
            void add() => _open(LemariFormPage(options: summary));
            void detail(WardrobeItem item) =>
                _open(LemariDetailPage(item: item, options: summary));
            if (summary.total == 0) return _EmptyLemari(onAdd: add);
            return RefreshIndicator(
              onRefresh: () async {
                _reload();
                await _future;
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Eyebrow(
                          'Lemari digital · ${summary.total} barang',
                        ),
                      ),
                      const SizedBox(width: 12),
                      PillButton('+ Tambah barang', onPressed: add, height: 40),
                    ],
                  ),
                  if (_tab.isEmpty && summary.reminders.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    _ReminderCarousel(
                      key: ValueKey(
                        summary.reminders.map((item) => item.id).join(','),
                      ),
                      items: summary.reminders,
                      keepingIds: _keepingIds,
                      onOpen: detail,
                      onSell: (item) => _open(LemariSellPage(item: item)),
                      onDonate: (item) async {
                        await openDonasi(context, item);
                        if (mounted) _reload();
                      },
                      onKeep: _keep,
                    ),
                  ],
                  const SizedBox(height: 24),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final (value, label) in [
                          ('', 'Semua (${summary.total})'),
                          ('dijual', 'Dijual (${summary.sold})'),
                          ('didonasikan', 'Didonasikan (${summary.donated})'),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: PillButton(
                              label,
                              height: 38,
                              style: _tab == value
                                  ? PillStyle.dark
                                  : PillStyle.outline,
                              onPressed: () {
                                _tab = value;
                                _reload();
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (_tab.isNotEmpty && items.isEmpty)
                    _EmptyTabState(
                      tab: _tab,
                      onShowAll: () {
                        _tab = '';
                        _reload();
                      },
                    )
                  else
                    _ItemGrid(items: items, onTap: detail, onAdd: add),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

// Kartu gelap "Pengingat · 1 dari 5": barang yang lama tidak dipakai, dengan pilihan Jual / Donasi / Simpan
class _ReminderCarousel extends StatefulWidget {
  final List<WardrobeItem> items;
  final Set<int> keepingIds;
  final ValueChanged<WardrobeItem> onOpen;
  final ValueChanged<WardrobeItem> onSell;
  final ValueChanged<WardrobeItem> onDonate;
  final ValueChanged<WardrobeItem> onKeep;

  const _ReminderCarousel({
    super.key,
    required this.items,
    required this.keepingIds,
    required this.onOpen,
    required this.onSell,
    required this.onDonate,
    required this.onKeep,
  });

  @override
  State<_ReminderCarousel> createState() => _ReminderCarouselState();
}

class _ReminderCarouselState extends State<_ReminderCarousel> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final count = widget.items.length;
    return Container(
      height: 304,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: LemariColors.night,
        gradient: const RadialGradient(
          center: Alignment(0.95, -0.9),
          radius: 1.3,
          colors: [Color(0xFF5A121C), LemariColors.night],
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Expanded(
            child: PageView.builder(
              itemCount: count,
              onPageChanged: (page) => setState(() => _page = page),
              itemBuilder: (context, index) {
                final item = widget.items[index];
                final title = item.lastUsed == 'Lupa'
                    ? '${item.name} sudah lama belum dipakai'
                    : '${item.name} belum dipakai ${item.lastUsed.toLowerCase()}';
                return Padding(
                  padding: const EdgeInsets.fromLTRB(14, 18, 14, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: SizedBox(
                                width: 56,
                                height: 56,
                                child: ColoredBox(
                                  color: Colors.white,
                                  child: LemariPhoto(
                                    item.photoUrl,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'PENGINGAT · ${index + 1} DARI $count',
                                    style: mono(
                                      10,
                                      color: const Color(0xB3FFFFFF),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    title,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: serif(22, color: Colors.white),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Kami akan mengingatkanmu untuk menentukan langkah berikutnya.',
                                    style: sans(
                                      14,
                                      color: const Color(0xD9FFFFFF),
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => widget.onOpen(item),
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0x80FFFFFF),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.arrow_forward,
                                  size: 18,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          PillButton(
                            'Jual',
                            height: 38,
                            onPressed: () => widget.onSell(item),
                          ),
                          const SizedBox(width: 8),
                          PillButton(
                            'Donasi',
                            height: 38,
                            style: PillStyle.outlineOnDark,
                            onPressed: () => widget.onDonate(item),
                          ),
                          const SizedBox(width: 8),
                          PillButton(
                            'Simpan',
                            height: 38,
                            style: PillStyle.outlineOnDark,
                            loading: widget.keepingIds.contains(item.id),
                            onPressed: widget.keepingIds.contains(item.id)
                                ? null
                                : () => widget.onKeep(item),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < count && i < 8; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _page ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _page
                          ? Colors.white
                          : const Color(0x66FFFFFF),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Grid 2 kolom: foto, nama, "Kategori · terakhir dipakai", status; ubin "+ Tambah barang" di akhir
class _ItemGrid extends StatelessWidget {
  final List<WardrobeItem> items;
  final ValueChanged<WardrobeItem> onTap;
  final VoidCallback onAdd;

  const _ItemGrid({
    required this.items,
    required this.onTap,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final cells = <Widget>[
      for (final item in items) _ItemCell(item: item, onTap: () => onTap(item)),
      _AddTile(onTap: onAdd),
    ];
    return Column(
      children: [
        for (var i = 0; i < cells.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: cells[i]),
                const SizedBox(width: 12),
                Expanded(
                  child: i + 1 < cells.length ? cells[i + 1] : const SizedBox(),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ItemCell extends StatelessWidget {
  final WardrobeItem item;
  final VoidCallback onTap;

  const _ItemCell({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PhotoTile(item.photoUrl),
          const SizedBox(height: 10),
          Text(
            item.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: sans(15, weight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            '${item.categoryLabel} · ${item.lastUsed}',
            style: sans(13, color: LemariColors.muted, height: 1.4),
          ),
          if (item.status != null) ...[
            const SizedBox(height: 8),
            StatusChip(item.status!),
          ],
        ],
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  final VoidCallback onTap;

  const _AddTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 0.88,
      child: DashedBox(
        color: LemariColors.borderStrong,
        radius: 14,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Center(
            child: Text(
              '+ Tambah barang',
              style: sans(15, color: LemariColors.soft),
            ),
          ),
        ),
      ),
    );
  }
}

// "State kosong": ilustrasi dari web (static/img), ajakan menambah barang pertama
class _EmptyLemari extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyLemari({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    Widget art(String file, double width) => Image.network(
      '$baseUrl/static/img/$file',
      width: width,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => SizedBox(width: width),
    );
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 120,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  art('sweter-krem-cut.png', 116),
                  art('tas-tote-metalik-cut.png', 72),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: 'Lemarimu masih ', style: serif(34)),
                  TextSpan(
                    text: 'kosong',
                    style: serif(34, italic: true, color: LemariColors.maroon),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Catat satu barang dulu. Barang yang lama tidak dipakai akan kami ingatkan.',
              textAlign: TextAlign.center,
              style: sans(15, color: LemariColors.soft, height: 1.5),
            ),
            const SizedBox(height: 20),
            PillButton(
              '+ Tambah barang pertama',
              onPressed: onAdd,
              expand: true,
              height: 50,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyTabState extends StatelessWidget {
  final String tab;
  final VoidCallback onShowAll;

  const _EmptyTabState({required this.tab, required this.onShowAll});

  @override
  Widget build(BuildContext context) {
    final isSold = tab == 'dijual';
    final title = isSold
        ? 'Belum ada barang yang dijual'
        : 'Belum ada barang yang didonasikan';
    final subtitle = isSold
        ? 'Pilih barang di tab Semua untuk menayangkannya ke Marketplace.'
        : 'Pilih barang di tab Semua untuk menyalurkannya lewat Donasi.';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: LemariColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: LemariColors.border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.checkroom_outlined,
            size: 36,
            color: LemariColors.muted,
          ),
          const SizedBox(height: 10),
          Text(title, textAlign: TextAlign.center, style: serif(22)),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: sans(14, color: LemariColors.soft, height: 1.5),
          ),
          const SizedBox(height: 16),
          PillButton(
            'Lihat semua barang',
            style: PillStyle.outline,
            height: 40,
            onPressed: onShowAll,
          ),
        ],
      ),
    );
  }
}
