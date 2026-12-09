// Keranjang (Figma 03 Mobile): barang per penjual, hapus satu per satu, lalu checkout
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../marketplace_api.dart';
import '../models.dart';
import '../widgets.dart';
import 'checkout_page.dart';

class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  late final MarketplaceApi _api;
  late Future<Cart> _cart;

  @override
  void initState() {
    super.initState();
    _api = MarketplaceApi(context.read<CookieRequest>());
    _cart = _api.cart();
  }

  Future<void> _remove(Product product) async {
    try {
      final cart = await _api.removeFromCart(product.id);
      if (!mounted) return;
      setState(() => _cart = Future.value(cart));
    } catch (e) {
      if (mounted) {
        showMarketError(
          context,
          e,
          onLoggedIn: () => setState(() => _cart = _api.cart()),
        );
      }
    }
  }

  Widget _row(Product product) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: ProductPhoto(product.photo, size: 76),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: sans(15, weight: FontWeight.w500),
              ),
              const SizedBox(height: 2),
              Text(
                [
                  product.conditionLabel,
                  if (product.size.isNotEmpty) 'Ukuran ${product.size}',
                ].join(' · '),
                style: sans(13, color: MarketColors.inkMuted),
              ),
              const SizedBox(height: 6),
              Text(
                product.priceLabel,
                style: sans(15, weight: FontWeight.w700),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: () => _remove(product),
          child: Text(
            'Hapus',
            style: sans(13).copyWith(decoration: TextDecoration.underline),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const MarketTitle('Barang', 'pilihanmu', size: 24)),
      body: AsyncView<Cart>(
        future: _cart,
        onRetry: () => setState(() => _cart = _api.cart()),
        builder: (cart) {
          if (cart.groups.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const MarketTitle('Keranjang masih', 'kosong', size: 28),
                    const SizedBox(height: 8),
                    Text(
                      'Barang yang kamu pilih akan muncul di sini.',
                      textAlign: TextAlign.center,
                      style: sans(14, color: MarketColors.inkMuted),
                    ),
                    const SizedBox(height: 20),
                    PillButton(
                      'Jelajahi marketplace',
                      onPressed: () => popToCatalog(context),
                    ),
                  ],
                ),
              ),
            );
          }
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    for (final group in cart.groups) ...[
                      Eyebrow('Dari @${group.seller}'),
                      for (final product in group.items) _row(product),
                      const Divider(),
                    ],
                  ],
                ),
              ),
              Container(
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: MarketColors.border)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'SUBTOTAL · ${cart.count} BARANG',
                                style: mono(10),
                              ),
                              Text(cart.subtotalLabel, style: serif(26)),
                            ],
                          ),
                        ),
                        PillButton(
                          'Checkout',
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              marketRoute(const CheckoutPage()),
                            );
                            if (mounted) {
                              setState(
                                () => _cart = _api.cart(),
                              ); // keranjang kosong setelah bayar
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
