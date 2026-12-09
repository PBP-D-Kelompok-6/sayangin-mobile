// Katalog barang preloved (Figma 01 Mobile): cari, filter, urutkan, lalu buka detail
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../shared/editorial_header.dart';
import '../marketplace_api.dart';
import '../models.dart';
import '../widgets.dart';
import 'cart_page.dart';
import 'orders_page.dart';
import 'product_detail_page.dart';
import 'seller_page.dart';

class CatalogPage extends StatefulWidget {
  final String
  seller; // diisi dari "Barang lain" di detail: hanya barang penjual ini

  const CatalogPage({super.key, this.seller = ''});

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  late final MarketplaceApi _api;
  late Future<Catalog> _catalog;
  Future<Catalog>? _suggestions; // "Mungkin cocok juga" saat hasil kosong
  final _search = TextEditingController();
  final _scroll = ScrollController();
  String _query = '';
  String _category = '';
  Set<String> _conditions = {};
  Set<String> _sizes = {};
  String _min = '';
  String _max = '';
  String _sort = 'terbaru';
  List<Choice> _categories = [];
  List<Choice> _conditionChoices = [];
  int? _resultCount;
  int _cartCount = 0;
  String _bannerPhoto = '';

  static const _sizeChoices = ['XS', 'S', 'M', 'L', 'XL', 'XXL', 'All size'];
  static const _sorts = {
    'terbaru': 'Terbaru',
    'termurah': 'Termurah',
    'termahal': 'Termahal',
  };

  int get _filterCount =>
      (_category.isEmpty ? 0 : 1) +
      _conditions.length +
      _sizes.length +
      (_min.isEmpty ? 0 : 1) +
      (_max.isEmpty ? 0 : 1);

  bool get _searching => _query.isNotEmpty || _filterCount > 0;

  @override
  void initState() {
    super.initState();
    _api = MarketplaceApi(context.read<CookieRequest>());
    _catalog = _load();
    _refreshCartCount();
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<Catalog> _load() async {
    final catalog = await _api.catalog(
      q: _query,
      category: _category,
      conditions: _conditions,
      sizes: _sizes,
      min: _min,
      max: _max,
      sort: _sort,
      seller: widget.seller,
    );
    if (mounted) {
      setState(() {
        _categories = catalog.categories;
        _conditionChoices = catalog.conditions;
        _resultCount = catalog.products.length;
        if (!_searching && catalog.products.isNotEmpty) {
          _bannerPhoto = catalog.products.first.photo;
        }
      });
    }
    return catalog;
  }

  void _reload() => setState(() {
    _resultCount = null;
    _catalog = _load();
  });

  // Angka di ikon keranjang; kalau belum login cukup tidak tampil
  Future<void> _refreshCartCount() async {
    try {
      final cart = await _api.cart();
      if (mounted) setState(() => _cartCount = cart.count);
    } on Exception {
      // belum login / offline: badge disembunyikan
    }
  }

  void _clearFilters() {
    _category = '';
    _conditions = {};
    _sizes = {};
    _min = '';
    _max = '';
    _reload();
  }

  void _searchFor(String text) {
    _search.text = text;
    _query = text.trim();
    _reload();
  }

  Future<void> _openFilter() async {
    final applied = await showModalBottomSheet<_Filter>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FilterSheet(
        categories: _categories,
        conditions: _conditionChoices,
        sizes: _sizeChoices,
        initial: _Filter(_category, _conditions, _sizes, _min, _max),
      ),
    );
    if (applied == null) return;
    _category = applied.category;
    _conditions = applied.conditions;
    _sizes = applied.sizes;
    _min = applied.min;
    _max = applied.max;
    _reload();
  }

  Future<void> _open(Widget page) async {
    await Navigator.push(context, marketRoute(page));
    if (!mounted) return;
    _reload(); // katalog bisa berubah (barang terjual/dihapus/baru dipasang)
    _refreshCartCount(); // isi keranjang bisa berubah di halaman lain
  }

  String _label(List<Choice> choices, String value) => choices
      .firstWhere((c) => c.value == value, orElse: () => Choice(value, value))
      .label;

  // Chip filter aktif, masing-masing bisa dihapus dengan ×
  List<(String, VoidCallback)> get _activeFilters => [
    if (_category.isNotEmpty)
      (_label(_categories, _category), () => _category = ''),
    for (final c in _conditions)
      (
        _label(_conditionChoices, c),
        () => _conditions = {..._conditions}..remove(c),
      ),
    for (final s in _sizes)
      ('Ukuran $s', () => _sizes = {..._sizes}..remove(s)),
    if (_min.isNotEmpty) ('Min Rp$_min', () => _min = ''),
    if (_max.isNotEmpty) ('Maks Rp$_max', () => _max = ''),
  ];

  void _scrollToCollection() {
    if (!_scroll.hasClients) return;
    final target = 166.0.clamp(0.0, _scroll.position.maxScrollExtent);
    _scroll.animateTo(
      target,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  // Banner gelap "Avant-garde, tapi preloved" dengan foto barang terbaru
  Widget _banner() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        height: 150,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [MarketColors.night, Color(0xFF3A1016)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: InkWell(
          onTap: _scrollToCollection,
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'PILIHAN PEKAN INI',
                        style: mono(10, color: Colors.white70),
                      ),
                      const SizedBox(height: 8),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: 'Avant-garde, ',
                              style: serif(24, color: Colors.white),
                            ),
                            TextSpan(
                              text: 'tapi preloved',
                              style: serif(
                                24,
                                italic: true,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Lihat koleksi →',
                        style: sans(13, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
              if (_bannerPhoto.isNotEmpty)
                SizedBox(
                  width: 120,
                  height: double.infinity,
                  child: ProductPhoto(_bannerPhoto),
                ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _header() {
    final filters = _activeFilters;
    final title = _searching
        ? MarketTitle(
            _resultCount == null ? '…' : '$_resultCount',
            'hasil',
            size: 28,
          )
        : widget.seller.isNotEmpty
        ? MarketTitle('Dari', '@${widget.seller}', size: 28)
        : const MarketTitle('Baru', 'masuk', size: 28);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!_searching && widget.seller.isEmpty) _banner(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
          child: Row(
            children: [
              Expanded(child: title),
              PillButton(
                _filterCount == 0 ? 'Filter' : 'Filter · $_filterCount',
                icon: Icons.tune,
                height: 40,
                style: _filterCount == 0 ? PillStyle.outline : PillStyle.dark,
                onPressed: _openFilter,
              ),
              const SizedBox(width: 8),
              PopupMenuButton<String>(
                tooltip: 'Urutkan',
                initialValue: _sort,
                onSelected: (value) {
                  _sort = value;
                  _reload();
                },
                itemBuilder: (_) => [
                  for (final e in _sorts.entries)
                    PopupMenuItem(value: e.key, child: Text(e.value)),
                ],
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: const ShapeDecoration(
                    color: Colors.white,
                    shape: StadiumBorder(
                      side: BorderSide(color: MarketColors.borderStrong),
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(
                        _sorts[_sort]!,
                        style: sans(14, weight: FontWeight.w500),
                      ),
                      const Icon(Icons.expand_more, size: 18),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (filters.isNotEmpty)
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              children: [
                for (final (label, remove) in filters)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InputChip(
                      label: Text(label, style: chipLabel(true)),
                      selected: true,
                      deleteIcon: const Icon(
                        Icons.close,
                        size: 16,
                        color: Colors.white,
                      ),
                      onDeleted: () {
                        remove();
                        _reload();
                      },
                      onPressed: _openFilter,
                    ),
                  ),
                TextButton(
                  onPressed: _clearFilters,
                  child: Text(
                    'Hapus semua',
                    style: sans(
                      13,
                      weight: FontWeight.w600,
                    ).copyWith(decoration: TextDecoration.underline),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  SliverPadding _grid(List<Product> products) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
    sliver: SliverGrid.builder(
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 220,
        childAspectRatio: 0.62,
        crossAxisSpacing: 12,
        mainAxisSpacing: 20,
      ),
      itemCount: products.length,
      itemBuilder: (_, i) => ProductCard(
        product: products[i],
        onTap: () => _open(ProductDetailPage(productId: products[i].id)),
      ),
    ),
  );

  // Saat dimuat: kerangka kartu abu-abu, seperti di Figma
  List<Widget> _loading() => [
    SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Text(
          'Memuat barang terbaru…',
          style: sans(13, color: MarketColors.inkMuted),
        ),
      ),
    ),
    SliverPadding(
      padding: const EdgeInsets.all(16),
      sliver: SliverGrid.builder(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 220,
          childAspectRatio: 0.62,
          crossAxisSpacing: 12,
          mainAxisSpacing: 20,
        ),
        itemCount: 4,
        itemBuilder: (_, _) => const SkeletonCard(),
      ),
    ),
  ];

  // Hasil kosong: saran kata lain + barang lain yang mungkin cocok
  List<Widget> _empty() {
    _suggestions ??= _api.catalog();
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 28, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const MarketTitle('Belum ada versi', 'preloved-nya', size: 26),
              const SizedBox(height: 8),
              Text(
                'Coba kategori lain:',
                style: sans(14, color: MarketColors.inkMuted),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in _categories.take(5))
                    ActionChip(
                      label: Text(c.label, style: chipLabel(false)),
                      onPressed: () {
                        _search.clear();
                        _query = '';
                        _category = c.value;
                        _conditions = {};
                        _sizes = {};
                        _min = '';
                        _max = '';
                        _reload();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 28),
              const MarketTitle('Mungkin', 'cocok juga', size: 24),
            ],
          ),
        ),
      ),
      FutureBuilder<Catalog>(
        future: _suggestions,
        builder: (_, snap) => snap.hasData
            ? _grid(snap.data!.products.take(4).toList())
            : const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        titleSpacing: 16,
        shape: const Border(bottom: BorderSide(color: MarketColors.border)),
        // Mengecil (bukan terpotong "Marketpla…") di layar HP sempit
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: widget.seller.isEmpty
              ? const MarketTitle('Market', 'place', size: 30, space: false)
              : MarketTitle('Barang', '@${widget.seller}', size: 26),
        ),
        actions: [
          // Seperti header Figma: pil "Jualanku" untuk penjual
          OutlinedButton(
            onPressed: () => _open(const JualankuPage()),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 32),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text('Jualanku', style: sans(12, weight: FontWeight.w600)),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Pesanan saya',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 36, height: 36),
            style: IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: const Icon(Icons.receipt_long_outlined, size: 21),
            onPressed: () => _open(const OrdersPage()),
          ),
          const SizedBox(width: 2),
          IconButton(
            tooltip: 'Keranjang',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 36, height: 36),
            style: IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () => _open(const CartPage()),
            icon: Badge(
              isLabelVisible: _cartCount > 0,
              backgroundColor: MarketColors.maroon,
              label: Text('$_cartCount'),
              child: const Icon(Icons.shopping_bag_outlined, size: 21),
            ),
          ),
          const SizedBox(width: 4),
          const EditorialHeaderAccountButton(),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _search,
              builder: (_, value, _) => TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Cari barang preloved',
                  prefixIcon: const Icon(Icons.search, color: MarketColors.ink),
                  suffixIcon: value.text.isNotEmpty || _query.isNotEmpty
                      ? IconButton(
                          tooltip: 'Hapus pencarian',
                          icon: const Icon(
                            Icons.close,
                            size: 18,
                            color: MarketColors.inkMuted,
                          ),
                          onPressed: () {
                            _search.clear();
                            if (_query.isNotEmpty) _searchFor('');
                          },
                        )
                      : null,
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(
                      color: MarketColors.borderStrong,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(
                      color: MarketColors.borderStrong,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(
                      color: MarketColors.ink,
                      width: 1.4,
                    ),
                  ),
                ),
                onSubmitted: _searchFor,
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                _reload();
                await _catalog;
              },
              child: FutureBuilder<Catalog>(
                future: _catalog,
                builder: (context, snap) {
                  final done = snap.connectionState == ConnectionState.done;
                  return CustomScrollView(
                    controller: _scroll,
                    slivers: [
                      SliverToBoxAdapter(child: _header()),
                      if (!done)
                        ..._loading()
                      else if (snap.hasError)
                        AsyncSliver<Catalog>(
                          future: _catalog,
                          onRetry: _reload,
                          builder: (_) => const SliverToBoxAdapter(),
                        )
                      else if (snap.data!.products.isEmpty)
                        ..._empty()
                      else
                        _grid(snap.data!.products),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Filter {
  final String category;
  final Set<String> conditions;
  final Set<String> sizes;
  final String min;
  final String max;

  const _Filter(this.category, this.conditions, this.sizes, this.min, this.max);
}

// Lembar filter dari bawah (Figma 01 · Filter): kategori, kondisi, ukuran, rentang harga
class _FilterSheet extends StatefulWidget {
  final List<Choice> categories;
  final List<Choice> conditions;
  final List<String> sizes;
  final _Filter initial;

  const _FilterSheet({
    required this.categories,
    required this.conditions,
    required this.sizes,
    required this.initial,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String _category = widget.initial.category;
  late final Set<String> _conditions = {...widget.initial.conditions};
  late final Set<String> _sizes = {...widget.initial.sizes};
  late final _min = TextEditingController(text: widget.initial.min);
  late final _max = TextEditingController(text: widget.initial.max);

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  void _toggle(Set<String> set, String value) =>
      setState(() => set.contains(value) ? set.remove(value) : set.add(value));

  Widget _price(TextEditingController c, String hint) => Expanded(
    child: TextField(
      controller: c,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        hintText: hint,
        prefixText: 'Rp',
        isDense: true,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const MarketTitle('Saring', 'barang'),
            const Eyebrow('Kategori'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in [Choice.all, ...widget.categories])
                  ChoiceChip(
                    label: Text(
                      c.label,
                      style: chipLabel(_category == c.value),
                    ),
                    selected: _category == c.value,
                    onSelected: (_) => setState(() => _category = c.value),
                  ),
              ],
            ),
            const Eyebrow('Kondisi'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in widget.conditions)
                  FilterChip(
                    label: Text(
                      c.label,
                      style: chipLabel(_conditions.contains(c.value)),
                    ),
                    selected: _conditions.contains(c.value),
                    onSelected: (_) => _toggle(_conditions, c.value),
                  ),
              ],
            ),
            const Eyebrow('Ukuran'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in widget.sizes)
                  FilterChip(
                    label: Text(s, style: chipLabel(_sizes.contains(s))),
                    selected: _sizes.contains(s),
                    onSelected: (_) => _toggle(_sizes, s),
                  ),
              ],
            ),
            const Eyebrow('Harga'),
            Row(
              children: [
                _price(_min, 'Min'),
                const SizedBox(width: 12),
                _price(_max, 'Maks'),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: PillButton(
                    'Reset',
                    style: PillStyle.outline,
                    onPressed: () => Navigator.pop(
                      context,
                      const _Filter('', {}, {}, '', ''),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PillButton(
                    'Tampilkan',
                    onPressed: () => Navigator.pop(
                      context,
                      _Filter(
                        _category,
                        _conditions,
                        _sizes,
                        _min.text.trim(),
                        _max.text.trim(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
