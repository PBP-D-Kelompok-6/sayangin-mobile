// Checkout satu layar: alamat -> kurir per penjual -> metode bayar -> Bayar (desain C5)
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

  int? _addressId; // alamat tersimpan yang dipilih; null = isi alamat baru
  final Map<int, String> _couriers = {}; // id penjual -> 'reguler' / 'kilat'
  String? _payment;
  bool _paying = false;
  String _pricedCity = ''; // kota yang dipakai untuk ongkir yang sedang tampil (alamat baru)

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
    _checkout = _api.checkout(addressId: addressId).then((c) {
      _addressId = c.address?.id;
      return c;
    });
  }

  // Alamat baru: hitung ulang ongkir ke kota yang diketik
  void _repriceForCity() {
    final city = _city.text.trim();
    if (city.isEmpty || city == _pricedCity) return;
    setState(() {
      _pricedCity = city;
      _checkout = _api.checkout(city: city);
    });
  }

  int _shipping(Checkout c) => c.groups.fold(0, (sum, g) {
        final chosen = g.couriers.where((o) => o.value == _couriers[g.sellerId]);
        return sum + (chosen.isEmpty ? 0 : chosen.first.cost);
      });

  Future<void> _pay(Checkout c) async {
    final messenger = ScaffoldMessenger.of(context);
    if (_addressId == null && !_formKey.currentState!.validate()) return;
    if (_addressId == null && _city.text.trim() != _pricedCity) {
      // ongkir bisa berubah mengikuti kota; tampilkan total yang benar dulu sebelum bayar
      _repriceForCity();
      messenger.showSnackBar(const SnackBar(content: Text('Ongkir disesuaikan dengan kotamu. Cek total, lalu tekan Bayar lagi.')));
      return;
    }
    if (c.groups.any((g) => _couriers[g.sellerId] == null)) {
      messenger.showSnackBar(const SnackBar(content: Text('Pilih kurir untuk setiap penjual dulu.')));
      return;
    }
    if (_payment == null) {
      messenger.showSnackBar(const SnackBar(content: Text('Pilih metode pembayaran.')));
      return;
    }
    setState(() => _paying = true);
    try {
      await _api.pay({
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
      messenger.showSnackBar(const SnackBar(content: Text('Pembayaran diterima. Terima kasih sudah memilih preloved!')));
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const OrdersPage()));
    } on MarketplaceApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: AsyncView<Checkout>(
        future: _checkout,
        onRetry: () => setState(() => _load(_addressId)),
        builder: (c) {
          final shipping = _shipping(c);
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _section('Dikirim ke'),
                    ..._addressPicker(c),
                    for (final g in c.groups) ..._sellerGroup(g),
                    _section('Metode pembayaran'),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final p in c.payments)
                          ChoiceChip(
                            label: Text(p.label),
                            selected: _payment == p.value,
                            onSelected: (_) => setState(() => _payment = p.value),
                          ),
                      ],
                    ),
                    _section('Rincian biaya'),
                    _costRow('Subtotal (${c.groups.fold(0, (n, g) => n + g.items.length)} barang)', rupiah(c.subtotal)),
                    _costRow('Ongkir', rupiah(shipping)),
                  ],
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('TOTAL', style: TextStyle(fontSize: 12, color: MarketColors.inkMuted)),
                            Text(rupiah(c.subtotal + shipping),
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                      FilledButton(
                        onPressed: _paying ? null : () => _pay(c),
                        child: Text(_paying ? 'Memproses...' : 'Bayar'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _addressPicker(Checkout c) {
    return [
      for (final a in c.addresses)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(_addressId == a.id ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: MarketColors.maroon),
          title: Text('${a.recipient} · ${a.labelDisplay}'),
          subtitle: Text('${a.address}, ${a.city}${a.phone.isEmpty ? '' : '\n${a.phone}'}'),
          onTap: () => setState(() {
            _pricedCity = ''; // ongkir sekarang mengikuti alamat tersimpan ini
            _load(a.id);
          }),
        ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(_addressId == null ? Icons.radio_button_checked : Icons.radio_button_unchecked,
            color: MarketColors.maroon),
        title: const Text('Alamat baru'),
        onTap: () => setState(() => _addressId = null),
      ),
      if (_addressId == null)
        Form(
          key: _formKey,
          child: Column(
            children: [
              _field(_recipient, 'Nama penerima'),
              _field(_phone, 'Nomor HP', keyboard: TextInputType.phone),
              _field(_address, 'Alamat lengkap'),
              Focus(
                onFocusChange: (hasFocus) {
                  if (!hasFocus) _repriceForCity();
                },
                child: _field(_city, 'Kota', onSubmitted: (_) => _repriceForCity()),
              ),
            ],
          ),
        ),
    ];
  }

  List<Widget> _sellerGroup(CheckoutGroup g) {
    return [
      _section('Dari @${g.seller}'),
      for (final p in g.items)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: ClipRRect(borderRadius: BorderRadius.circular(8), child: ProductPhoto(p.photo, size: 48)),
          title: Text(p.name),
          trailing: Text(p.priceLabel, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      const Text('Kurir', style: TextStyle(fontWeight: FontWeight.w600)),
      for (final o in g.couriers)
        ListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          leading: Icon(_couriers[g.sellerId] == o.value ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: MarketColors.maroon),
          title: Text(o.label),
          trailing: Text(rupiah(o.cost)),
          onTap: () => setState(() => _couriers[g.sellerId] = o.value),
        ),
    ];
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
      );

  Widget _costRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [Expanded(child: Text(label)), Text(value)]),
      );

  Widget _field(TextEditingController c, String label,
          {TextInputType? keyboard, ValueChanged<String>? onSubmitted}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: c,
          keyboardType: keyboard,
          onFieldSubmitted: onSubmitted,
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
          validator: (v) => (v == null || v.trim().isEmpty) ? '$label wajib diisi' : null,
        ),
      );
}
