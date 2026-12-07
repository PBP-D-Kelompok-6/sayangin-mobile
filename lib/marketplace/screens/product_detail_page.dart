// Detail satu barang (Figma 02 Mobile): galeri, info, penjual, barang serupa, lalu keranjang / beli
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../shared/api_config.dart';
import '../marketplace_api.dart';
import '../models.dart';
import '../widgets.dart';
import 'cart_page.dart';
import 'catalog_page.dart';
import 'checkout_page.dart';
import 'seller_page.dart';

class ProductDetailPage extends StatefulWidget {
  final int productId;

  const ProductDetailPage({super.key, required this.productId});

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  late final MarketplaceApi _api;
  late Future<Product> _product;
  Future<List<Product>>? _similar;
  bool _busy = false;
  int _photo = 0;

  @override
  void initState() {
    super.initState();
    _api = MarketplaceApi(context.read<CookieRequest>());
    _product = _loadProduct();
  }

  Future<Product> _loadProduct() async {
    final product = await _api.product(widget.productId);
    // Barang serupa: kategori sama, tanpa barang ini
    _similar ??= _api
        .catalog(category: product.category)
        .then(
          (c) => c.products.where((p) => p.id != product.id).take(6).toList(),
        );
    return product;
  }

  Future<void> _open(Widget page) async {
    await Navigator.push(context, marketRoute(page));
    if (mounted) {
      setState(
        () => _product = _loadProduct(),
      ); // status keranjang / barang bisa berubah
    }
  }

  Future<bool> _addToCart() async {
    setState(() => _busy = true);
    try {
      await _api.addToCart(widget.productId);
      if (mounted) {
        setState(
          () => _product = _loadProduct(),
        ); // tombol jadi "Di keranjang · lihat"
      }
      return true;
    } catch (e) {
      if (mounted) {
        showMarketError(
          context,
          e,
          onLoggedIn: () => setState(() => _product = _loadProduct()),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // Beli sekarang = masukkan ke keranjang (kalau belum), lalu langsung checkout
  Future<void> _buyNow(Product product) async {
    if (!product.inCart && !await _addToCart()) return;
    if (mounted) _open(const CheckoutPage());
  }

  void _share() {
    Clipboard.setData(
      ClipboardData(text: '$baseUrl/marketplace/barang/${widget.productId}/'),
    );
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Tautan barang disalin.')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AsyncView<Product>(
        future: _product,
        onRetry: () => setState(() => _product = _loadProduct()),
        builder: (product) => Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _gallery(product),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                    child: _info(product),
                  ),
                  _similarList(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
            _bottomBar(product),
          ],
        ),
      ),
    );
  }

  Widget _gallery(Product product) {
    final top = MediaQuery.of(context).padding.top;
    return Stack(
      children: [
        Container(
          color: Colors.white,
          child: AspectRatio(
            aspectRatio: 1,
            child: PageView(
              onPageChanged: (i) => setState(() => _photo = i),
              children: [for (final url in product.photos) ProductPhoto(url)],
            ),
          ),
        ),
        Positioned(
          top: top + 8,
          left: 12,
          child: CircleIcon(
            Icons.arrow_back,
            tooltip: 'Kembali',
            onTap: () => Navigator.maybePop(context),
          ),
        ),
        Positioned(
          top: top + 8,
          right: 12,
          child: CircleIcon(
            Icons.ios_share,
            tooltip: 'Salin tautan',
            onTap: _share,
          ),
        ),
        if (product.photos.length > 1)
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < product.photos.length; i++)
                  Container(
                    width: i == _photo ? 18 : 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: i == _photo
                          ? MarketColors.ink
                          : MarketColors.borderStrong,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _info(Product product) {
    final grey = BoxDecoration(
      color: MarketColors.grey100,
      borderRadius: BorderRadius.circular(14),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(product.name, style: serif(30)),
        const SizedBox(height: 6),
        Text(product.priceLabel, style: sans(22, weight: FontWeight.w700)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: const ShapeDecoration(
            color: MarketColors.grey100,
            shape: StadiumBorder(),
          ),
          child: Text(
            'Kondisi: ${product.conditionLabel}',
            style: sans(13, weight: FontWeight.w500),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Text('Ukuran ', style: sans(14, color: MarketColors.inkMuted)),
            Text(
              product.size.isEmpty ? '-' : product.size,
              style: sans(14, weight: FontWeight.w600),
            ),
            const Spacer(),
            if (product.weightGrams != null) ...[
              Text('Berat ', style: sans(14, color: MarketColors.inkMuted)),
              Text(
                '${product.weightGrams} g',
                style: sans(14, weight: FontWeight.w600),
              ),
            ],
          ],
        ),
        if (product.usedDuration.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            'Dipakai ${product.usedDuration}',
            style: sans(14, color: MarketColors.inkMuted),
          ),
        ],
        const SizedBox(height: 16),
        // Ongkir pasti baru dihitung di checkout dari kota tujuan; ini estimasi kurir yang tersedia
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: grey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ONGKIR KE ALAMATMU', style: mono(10)),
              const SizedBox(height: 6),
              Text(
                'Reguler 2–4 hari · Kilat 1 hari',
                style: sans(14, weight: FontWeight.w600),
              ),
              Text(
                'Dikirim dari ${product.city}; ongkir dihitung saat checkout',
                style: sans(13, color: MarketColors.inkMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: MarketColors.ink,
              child: Text(
                product.seller.isEmpty ? '?' : product.seller[0].toUpperCase(),
                style: sans(16, weight: FontWeight.w600, color: Colors.white),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '@${product.seller}',
                    style: sans(15, weight: FontWeight.w600),
                  ),
                  Text(
                    product.city,
                    style: sans(13, color: MarketColors.inkMuted),
                  ),
                ],
              ),
            ),
            PillButton(
              'Barang lain',
              style: PillStyle.outline,
              height: 36,
              onPressed: () => _open(CatalogPage(seller: product.seller)),
            ),
          ],
        ),
        if (product.description.isNotEmpty) ...[
          const Eyebrow('Deskripsi'),
          Text(product.description, style: sans(14).copyWith(height: 1.5)),
        ],
        if (product.conditionNote.isNotEmpty) ...[
          const Eyebrow('Catatan kondisi'),
          Text(product.conditionNote, style: sans(14).copyWith(height: 1.5)),
        ],
      ],
    );
  }

  Widget _similarList() => FutureBuilder<List<Product>>(
    future: _similar,
    builder: (_, snap) {
      final items = snap.data ?? [];
      if (items.isEmpty) return const SizedBox();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 28, 16, 12),
            child: MarketTitle('Barang', 'serupa', size: 24),
          ),
          SizedBox(
            height: 230,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, i) => SizedBox(
                width: 140,
                child: ProductCard(
                  product: items[i],
                  onTap: () => Navigator.push(
                    context,
                    marketRoute(ProductDetailPage(productId: items[i].id)),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );

  Widget _bottomBar(Product product) => Container(
    decoration: const BoxDecoration(
      color: MarketColors.paper,
      border: Border(top: BorderSide(color: MarketColors.border)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: product.isMine
            ? _ownerButtons(product)
            : Row(
                children: [
                  Expanded(
                    child: PillButton(
                      product.inCart
                          ? 'Di keranjang · lihat'
                          : 'Tambah ke keranjang',
                      onPressed: _busy
                          ? null
                          : (product.inCart
                                ? () => _open(const CartPage())
                                : _addToCart),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PillButton(
                      'Beli sekarang',
                      style: PillStyle.outline,
                      onPressed: _busy ? null : () => _buyNow(product),
                    ),
                  ),
                ],
              ),
      ),
    ),
  );

  // Barang sendiri (Figma 06 · Detail barang milik sendiri): ubah atau hapus, bukan beli
  Widget _ownerButtons(Product product) => Row(
    children: [
      Expanded(
        child: PillButton(
          'Edit barang',
          onPressed: () async {
            await Navigator.push(
              context,
              marketRoute(ProductFormPage(product: product)),
            );
            if (mounted) setState(() => _product = _loadProduct());
          },
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: PillButton(
          'Hapus',
          style: PillStyle.outline,
          onPressed: () async {
            if (!await confirmDelete(context, product) || !mounted) return;
            try {
              await _api.deleteProduct(product.id);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${product.name} dihapus dari marketplace.'),
                ),
              );
              Navigator.of(context).pop();
            } catch (e) {
              if (mounted) showMarketError(context, e);
            }
          },
        ),
      ),
    ],
  );
}
