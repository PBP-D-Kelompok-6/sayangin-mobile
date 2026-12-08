// Checkout 3 langkah (Figma 04 Mobile): alamat -> pengiriman per penjual -> pembayaran, lalu "Pesanan berhasil"
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../marketplace_api.dart';
import '../models.dart';
import '../widgets.dart';
import 'orders_page.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  late final MarketplaceApi _api;
  late Future<Checkout> _checkout;

  final _formKey = GlobalKey<FormState>();
  final _recipient = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _city = TextEditingController();

  int _step = 0; // 0 alamat, 1 pengiriman, 2 pembayaran
  int? _addressId; // alamat tersimpan yang dipilih; null = isi alamat baru
  final Map<int, String> _couriers = {}; // id penjual -> 'reguler' / 'kilat'
  String? _payment;
  bool _busy = false;
  String _pricedCity =
      ''; // kota yang dipakai untuk ongkir yang sedang tampil (alamat baru)

  static const _steps = [
    ('Alamat', 'pengiriman'),
    ('Pilih', 'pengiriman'),
    ('Metode', 'pembayaran'),
  ];
  static const _next = [
    'Lanjut ke pengiriman',
    'Lanjut bayar',
    'Bayar sekarang',
  ];

  @override
  void initState() {
    super.initState();
    _api = MarketplaceApi(context.read<CookieRequest>());
    _load();
  }

  @override
  void dispose() {
    for (final c in [_recipient, _phone, _address, _city]) {
      c.dispose();
    }
    super.dispose();
  }

  // Ongkir bisa berbeda per alamat, jadi pilihan dimuat ulang saat alamat diganti
  void _load([int? addressId]) {
    _addressId = addressId;
    _checkout = _api.checkout(addressId: addressId).then((c) {
      _addressId = c.address?.id;
      return c;
    });
  }

  int _shipping(Checkout c) => c.groups.fold(0, (sum, g) {
    final chosen = g.couriers.where((o) => o.value == _couriers[g.sellerId]);
    return sum + (chosen.isEmpty ? 0 : chosen.first.cost);
  });

  void _say(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _continue(Checkout c) async {
    if (_step == 0) {
      if (_addressId == null) {
        if (!_formKey.currentState!.validate()) return;
        final city = _city.text.trim();
        if (city != _pricedCity) {
          // alamat baru: hitung ulang ongkir ke kota yang diketik sebelum memilih kurir
          setState(() => _busy = true);
          try {
            final updated = await _api.checkout(city: city);
            if (!mounted) return;
            setState(() {
              _pricedCity = city;
              _couriers.clear();
              _checkout = Future.value(updated);
              _step = 1;
            });
          } catch (e) {
            if (mounted) {
              showMarketError(
                context,
                e,
                fallback:
                    'Gagal menghitung ongkir. Periksa koneksi lalu coba lagi.',
              );
            }
          } finally {
            if (mounted) setState(() => _busy = false);
          }
          return;
        }
      }
      setState(() => _step = 1);
    } else if (_step == 1) {
      if (c.groups.any((g) => _couriers[g.sellerId] == null)) {
        return _say('Pilih kurir untuk setiap penjual dulu.');
      }
      setState(() => _step = 2);
    } else {
      if (_payment == null) return _say('Pilih metode pembayaran.');
      await _pay();
    }
  }

  Future<void> _pay() async {
    setState(() => _busy = true);
    try {
      final ids = await _api.pay({
        if (_addressId != null)
          'address_id': '$_addressId'
        else ...{
          'recipient': _recipient.text.trim(),
          'phone': _phone.text.trim(),
          'address': _address.text.trim(),
          'city': _city.text.trim(),
        },
        for (final e in _couriers.entries) 'courier_${e.key}': e.value,
        'payment': _payment!,
      });
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        marketRoute(OrderSuccessPage(orderIds: ids)),
      );
    } catch (e) {
      if (mounted) showMarketError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (title, accent) = _steps[_step];
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          setState(() => _step--); // tombol kembali = langkah sebelumnya
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const MarketTitle('Check', 'out', size: 22, space: false),
        ),
        body: AsyncView<Checkout>(
          future: _checkout,
          onRetry: () => setState(() => _load(_addressId)),
          builder: (c) {
            final shipping = _shipping(c);
            return Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    children: [
                      Text('LANGKAH ${_step + 1}/3', style: mono(11)),
                      const SizedBox(height: 6),
                      MarketTitle(title, accent, size: 30),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value: (_step + 1) / 3,
                          minHeight: 3,
                          backgroundColor: MarketColors.border,
                        ),
                      ),
                      if (_step == 0) ..._addressStep(c),
                      if (_step == 1) ..._shippingStep(c),
                      if (_step == 2) ..._paymentStep(c, shipping),
                    ],
                  ),
                ),
                _totalBar(c, shipping),
              ],
            );
          },
        ),
      ),
    );
  }

  // Bar gelap di bawah: TOTAL + tombol langkah berikutnya
  Widget _totalBar(Checkout c, int shipping) => Container(
    color: MarketColors.ink,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 16, 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('TOTAL', style: mono(10, color: Colors.white60)),
                  Text(
                    rupiah(c.subtotal + shipping),
                    style: serif(26, color: Colors.white),
                  ),
                ],
              ),
            ),
            PillButton(
              _busy ? 'Memproses…' : _next[_step],
              style: PillStyle.light,
              onPressed: _busy ? null : () => _continue(c),
            ),
          ],
        ),
      ),
    ),
  );

  // Kartu pilihan bergaris; garis hitam tebal saat terpilih
  Widget _option({
    required bool selected,
    required String title,
    String subtitle = '',
    String trailing = '',
    required VoidCallback onTap,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? MarketColors.ink : MarketColors.borderStrong,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              size: 20,
              color: MarketColors.ink,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: sans(15, weight: FontWeight.w600)),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: sans(
                        13,
                        color: MarketColors.inkMuted,
                      ).copyWith(height: 1.4),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing.isNotEmpty)
              Text(trailing, style: sans(14, weight: FontWeight.w600)),
          ],
        ),
      ),
    ),
  );

  List<Widget> _addressStep(Checkout c) => [
    const Eyebrow('Dikirim ke'),
    for (final a in c.addresses)
      _option(
        selected: _addressId == a.id,
        title: '${a.recipient} · ${a.labelDisplay}',
        subtitle:
            '${a.address}, ${a.city}${a.phone.isEmpty ? '' : '\n${a.phone}'}',
        onTap: () => setState(() {
          _pricedCity = ''; // ongkir sekarang mengikuti alamat tersimpan ini
          _couriers.clear();
          _load(a.id);
        }),
      ),
    _option(
      selected: _addressId == null,
      title: 'Alamat baru',
      subtitle: 'Isi nama, nomor HP, alamat, dan kota',
      onTap: () => setState(() {
        if (_addressId != null) {
          _addressId = null;
          _pricedCity = '';
          _couriers.clear();
        }
      }),
    ),
    if (_addressId == null)
      Form(
        key: _formKey,
        child: Column(
          children: [
            _field(_recipient, 'Nama penerima'),
            _field(_phone, 'Nomor HP', keyboard: TextInputType.phone),
            _field(_address, 'Alamat lengkap'),
            _field(_city, 'Kota'),
          ],
        ),
      ),
  ];

  String get _addressSummary {
    if (_addressId == null) {
      return '${_recipient.text} · ${_phone.text}\n${_address.text}, ${_city.text}';
    }
    return '';
  }

  Widget _addressCard(Checkout c) {
    final saved = c.addresses.where((a) => a.id == _addressId);
    final text = saved.isEmpty
        ? _addressSummary
        : '${saved.first.recipient} · ${saved.first.phone}\n${saved.first.address}, ${saved.first.city}';
    return Text(text, style: sans(14).copyWith(height: 1.45));
  }

  List<Widget> _shippingStep(Checkout c) => [
    Eyebrow('Dikirim ke', onEdit: () => setState(() => _step = 0)),
    _addressCard(c),
    for (final g in c.groups) ...[
      Eyebrow('Dari @${g.seller} · ${g.items.length} barang'),
      for (final p in g.items)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: ProductPhoto(p.photo, size: 48),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  p.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: sans(14),
                ),
              ),
              Text(p.priceLabel, style: sans(14, weight: FontWeight.w600)),
            ],
          ),
        ),
      for (final o in g.couriers)
        _option(
          selected: _couriers[g.sellerId] == o.value,
          title: o.label,
          trailing: rupiah(o.cost),
          onTap: () => setState(() => _couriers[g.sellerId] = o.value),
        ),
    ],
  ];

  List<Widget> _paymentStep(Checkout c, int shipping) {
    final itemCount = c.groups.fold(0, (n, g) => n + g.items.length);
    return [
      Eyebrow('Dikirim ke', onEdit: () => setState(() => _step = 0)),
      _addressCard(c),
      Eyebrow('Pengiriman', onEdit: () => setState(() => _step = 1)),
      for (final g in c.groups)
        Text(
          '@${g.seller} · ${g.couriers.firstWhere((o) => o.value == _couriers[g.sellerId]).label}',
          style: sans(14).copyWith(height: 1.45),
        ),
      const Eyebrow('Bayar dengan'),
      for (final p in c.payments)
        _option(
          selected: _payment == p.value,
          title: p.label,
          onTap: () => setState(() => _payment = p.value),
        ),
      const Eyebrow('Rincian biaya'),
      _costRow('Subtotal ($itemCount barang)', rupiah(c.subtotal)),
      _costRow('Ongkir', rupiah(shipping)),
      const Divider(height: 20),
      _costRow('Total', rupiah(c.subtotal + shipping), bold: true),
    ];
  }

  Widget _costRow(String label, String value, {bool bold = false}) {
    final style = sans(14, weight: bold ? FontWeight.w700 : FontWeight.w400);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label, {
    TextInputType? keyboard,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: c,
      keyboardType: keyboard,
      decoration: InputDecoration(labelText: label),
      validator: (v) =>
          (v == null || v.trim().isEmpty) ? '$label wajib diisi' : null,
    ),
  );
}

// Setelah bayar (Figma 04 · Berhasil)
class OrderSuccessPage extends StatelessWidget {
  final List<int> orderIds; // satu pesanan per penjual

  const OrderSuccessPage({super.key, required this.orderIds});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(
                child: CircleAvatar(
                  radius: 36,
                  backgroundColor: MarketColors.ink,
                  child: Icon(Icons.check, color: Colors.white, size: 36),
                ),
              ),
              const SizedBox(height: 24),
              const Center(child: MarketTitle('Pesanan', 'berhasil', size: 36)),
              const SizedBox(height: 10),
              Text(
                orderIds.length > 1
                    ? 'Pembayaran diterima. Barangmu dibagi jadi ${orderIds.length} pesanan, satu per penjual.'
                    : 'Pembayaran diterima. Terima kasih sudah memilih preloved!',
                textAlign: TextAlign.center,
                style: sans(
                  15,
                  color: MarketColors.inkMuted,
                ).copyWith(height: 1.5),
              ),
              const SizedBox(height: 32),
              PillButton(
                'Lihat pesanan',
                onPressed: () => Navigator.pushReplacement(
                  context,
                  marketRoute(
                    orderIds.length == 1
                        ? OrderDetailPage(orderId: orderIds.first)
                        : const OrdersPage(),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              PillButton(
                'Belanja lagi',
                style: PillStyle.outline,
                onPressed: () => popToCatalog(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
