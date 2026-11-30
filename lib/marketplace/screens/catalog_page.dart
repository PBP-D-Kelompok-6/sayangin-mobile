// Katalog barang preloved: cari, filter (kategori, kondisi, ukuran, harga), urutkan, lalu buka detail
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../marketplace_api.dart';
import '../models.dart';
import '../widgets.dart';
import 'cart_page.dart';
import 'orders_page.dart';
import 'product_detail_page.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key});

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  late final MarketplaceApi _api;
  late Future<Catalog> _catalog;
  String _query = '';
  String _category = '';
  Set<String> _conditions = {};
  Set<String> _sizes = {};
  String _min = '';
  String _max = '';
  String _sort = 'terbaru';
  List<Choice> _categories = []; // disimpan supaya chip tidak hilang saat memuat ulang
  List<Choice> _conditionChoices = [];

  static const _sizeChoices = ['XS', 'S', 'M', 'L', 'XL', 'XXL', 'All size'];
  static const _sorts = {'terbaru': 'Terbaru', 'termurah': 'Termurah', 'termahal': 'Termahal'};

  int get _filterCount => _conditions.length + _sizes.length + (_min.isEmpty ? 0 : 1) + (_max.isEmpty ? 0 : 1);

  @override
  void initState() {
    super.initState();
    _api = MarketplaceApi(context.read<CookieRequest>());
    _catalog = _load();
  }

  Future<Catalog> _load() async {
    final catalog = await _api.catalog(
        q: _query, category: _category, conditions: _conditions, sizes: _sizes, min: _min, max: _max, sort: _sort);
    if (mounted) {
      setState(() {
        _categories = catalog.categories;
        _conditionChoices = catalog.conditions;
      });
    }
    return catalog;
  }

  void _reload() => setState(() => _catalog = _load());

  Future<void> _openFilter() async {
    final applied = await showModalBottomSheet<_Filter>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FilterSheet(
        conditions: _conditionChoices,
        sizes: _sizeChoices,
        initial: _Filter(_conditions, _sizes, _min, _max),
      ),
    );
    if (applied == null) return;
    _conditions = applied.conditions;
    _sizes = applied.sizes;
    _min = applied.min;
    _max = applied.max;
    _reload();
  }

  void _open(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Marketplace'),
        actions: [
          IconButton(
            tooltip: 'Pesananku',
            icon: const Icon(Icons.receipt_long_outlined),
            onPressed: () => _open(const OrdersPage()),
          ),
          IconButton(
            tooltip: 'Keranjang',
            icon: const Icon(Icons.shopping_bag_outlined),
            onPressed: () => _open(const CartPage()),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Cari blazer, tas, sepatu…',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onSubmitted: (value) {
                _query = value.trim();
                _reload();
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                FilledButton.tonalIcon(
                  onPressed: _openFilter,
                  icon: const Icon(Icons.tune, size: 18),
                  label: Text(_filterCount == 0 ? 'Filter' : 'Filter · $_filterCount'),
                ),
                const Spacer(),
                PopupMenuButton<String>(
                  tooltip: 'Urutkan',
                  initialValue: _sort,
                  onSelected: (value) {
                    _sort = value;
                    _reload();
                  },
                  itemBuilder: (_) => [
                    for (final e in _sorts.entries) PopupMenuItem(value: e.key, child: Text(e.value)),
                  ],
                  child: Row(children: [const Icon(Icons.sort, size: 18), const SizedBox(width: 4), Text(_sorts[_sort]!)]),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: [
                for (final choice in [Choice.all, ..._categories])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(choice.label),
                      selected: _category == choice.value,
                      onSelected: (_) {
                        _category = choice.value;
                        _reload();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: AsyncView<Catalog>(
              future: _catalog,
              onRetry: _reload,
              builder: (catalog) {
                if (catalog.products.isEmpty) {
                  return const Center(child: Text('Belum ada barang yang cocok.'));
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    _reload();
                    await _catalog;
                  },
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 220,
                      childAspectRatio: 0.66,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: catalog.products.length,
                    itemBuilder: (_, i) {
                      final product = catalog.products[i];
                      return ProductCard(
                        product: product,
                        onTap: () => _open(ProductDetailPage(productId: product.id)),
                      );
                    },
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

class _Filter {
  final Set<String> conditions;
  final Set<String> sizes;
  final String min;
  final String max;

  const _Filter(this.conditions, this.sizes, this.min, this.max);
}

// Lembar filter dari bawah (desain C2): kondisi, ukuran, dan rentang harga
class _FilterSheet extends StatefulWidget {
  final List<Choice> conditions;
  final List<String> sizes;
  final _Filter initial;

  const _FilterSheet({required this.conditions, required this.sizes, required this.initial});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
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

  void _toggle(Set<String> set, String value) => setState(() => set.contains(value) ? set.remove(value) : set.add(value));

  Widget _title(String text) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
      );

  Widget _price(TextEditingController c, String hint) => Expanded(
        child: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(hintText: hint, prefixText: 'Rp', border: const OutlineInputBorder(), isDense: true),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Filter', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
            _title('Kondisi'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final c in widget.conditions)
                FilterChip(
                  label: Text(c.label),
                  selected: _conditions.contains(c.value),
                  onSelected: (_) => _toggle(_conditions, c.value),
                ),
            ]),
            _title('Ukuran'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final s in widget.sizes)
                FilterChip(label: Text(s), selected: _sizes.contains(s), onSelected: (_) => _toggle(_sizes, s)),
            ]),
            _title('Harga'),
            Row(children: [_price(_min, 'Min'), const SizedBox(width: 12), _price(_max, 'Maks')]),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, const _Filter({}, {}, '', '')),
                    child: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(
                        context, _Filter(_conditions, _sizes, _min.text.trim(), _max.text.trim())),
                    child: const Text('Tampilkan'),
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
