// Pesanan saya + Lacak pesanan (Figma 04 Mobile · Pesanan & Lacak)
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../marketplace_api.dart';
import '../models.dart';
import '../widgets.dart';

// "7 Des 2026" tanpa perlu memuat data locale intl
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];
String _date(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  late final MarketplaceApi _api;
  late Future<List<Order>> _orders;
  String _status = ''; // filter dari chip status; kosong = semua

  @override
  void initState() {
    super.initState();
    _api = MarketplaceApi(context.read<CookieRequest>());
    _orders = _api.orders();
  }

  Widget _row(Order order) => InkWell(
    onTap: () async {
      await Navigator.push(
        context,
        marketRoute(OrderDetailPage(orderId: order.id)),
      );
      if (mounted) {
        setState(
          () => _orders = _api.orders(),
        ); // status pesanan bisa berubah di halaman detail
      }
    },
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ProductPhoto(order.items.firstOrNull?.photo ?? '', size: 64),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '#${order.code}',
                  style: mono(11, color: MarketColors.ink),
                ),
                const SizedBox(height: 2),
                Text(
                  '${order.items.length} barang dari @${order.seller}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: sans(14, weight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_date(order.createdAt)} · ${rupiah(order.total)}',
                  style: sans(13, color: MarketColors.inkMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusPill(order.statusShort),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const MarketTitle('Pesanan', 'saya', size: 24)),
      body: AsyncView<List<Order>>(
        future: _orders,
        onRetry: () => setState(() => _orders = _api.orders()),
        builder: (orders) {
          if (orders.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const MarketTitle('Belum ada', 'pesanan', size: 28),
                    const SizedBox(height: 8),
                    Text(
                      'Pesanan yang sudah dibayar akan muncul di sini.',
                      textAlign: TextAlign.center,
                      style: sans(14, color: MarketColors.inkMuted),
                    ),
                    const SizedBox(height: 20),
                    PillButton(
                      'Mulai belanja preloved',
                      onPressed: () => popToCatalog(context),
                    ),
                  ],
                ),
              ),
            );
          }
          // Chip jumlah per status, mis. "Dikirim 2"; tekan untuk menyaring
          final counts = {
            for (final s in Order.shortLabels.keys)
              s: orders.where((o) => o.status == s).length,
          };
          final shown = _status.isEmpty
              ? orders
              : orders.where((o) => o.status == _status).toList();
          return RefreshIndicator(
            onRefresh: () async {
              setState(() => _orders = _api.orders());
              await _orders;
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final e in counts.entries)
                        if (e.value > 0)
                          Padding(
                            padding: const EdgeInsets.only(right: 8, top: 6),
                            child: ChoiceChip(
                              label: Text(
                                '${Order.shortLabels[e.key]} ${e.value}',
                                style: chipLabel(_status == e.key),
                              ),
                              selected: _status == e.key,
                              onSelected: (_) => setState(
                                () => _status = _status == e.key ? '' : e.key,
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
                for (final order in shown) ...[
                  _row(order),
                  const Divider(height: 1),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class OrderDetailPage extends StatefulWidget {
  final int orderId;

  const OrderDetailPage({super.key, required this.orderId});

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  late final MarketplaceApi _api;
  late Future<Order> _order;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _api = MarketplaceApi(context.read<CookieRequest>());
    _order = _api.order(widget.orderId);
  }

  // Penjual: "Tandai dikemas/dikirim/tiba"; pembeli: "Pesanan diterima"
  Future<void> _act(String action) async {
    setState(() => _busy = true);
    try {
      final updated = await _api.orderAction(widget.orderId, action);
      if (mounted) setState(() => _order = Future.value(updated));
    } catch (e) {
      if (mounted) showMarketError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // Satu baris timeline: lingkaran centang + garis ke langkah berikutnya
  Widget _step(OrderStep step, bool last) {
    final active = step.done || step.now;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: step.done ? MarketColors.ink : Colors.white,
                  border: Border.all(
                    color: active
                        ? MarketColors.ink
                        : MarketColors.borderStrong,
                    width: 1.6,
                  ),
                ),
                child: step.done
                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                    : null,
              ),
              if (!last)
                Expanded(
                  child: Container(
                    width: 1.6,
                    color: step.done
                        ? MarketColors.ink
                        : MarketColors.borderStrong,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.label,
                    style: sans(
                      15,
                      weight: step.now ? FontWeight.w700 : FontWeight.w500,
                      color: active ? MarketColors.ink : MarketColors.inkMuted,
                    ),
                  ),
                  if (step.meta.isNotEmpty)
                    Text(
                      step.meta,
                      style: sans(13, color: MarketColors.inkMuted),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    final style = sans(14, weight: bold ? FontWeight.w700 : FontWeight.w400);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Pesanan saya / ',
                style: sans(14, color: MarketColors.inkMuted),
              ),
              TextSpan(
                text: 'Lacak',
                style: sans(14, weight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
      body: AsyncView<Order>(
        future: _order,
        onRetry: () => setState(() => _order = _api.order(widget.orderId)),
        builder: (order) {
          final (title, accent) =
              Order.titles[order.status] ?? (order.statusLabel, '');
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              Text('LACAK PESANAN · #${order.code}', style: mono(11)),
              const SizedBox(height: 8),
              MarketTitle(title, accent, size: 32),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      [
                        if (order.eta.isNotEmpty) 'Perkiraan tiba ${order.eta}',
                        order.isSeller
                            ? 'untuk @${order.buyer}'
                            : 'dari @${order.seller}',
                      ].join(' · '),
                      style: sans(13, color: MarketColors.inkMuted),
                    ),
                  ),
                  StatusPill(order.statusShort),
                ],
              ),
              const SizedBox(height: 24),
              for (var i = 0; i < order.steps.length; i++)
                _step(order.steps[i], i == order.steps.length - 1),
              if (order.trackingNumber.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
                  decoration: BoxDecoration(
                    color: MarketColors.grey100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Resi JNE: ${order.trackingNumber}',
                          style: sans(14, weight: FontWeight.w500),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: order.trackingNumber),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Nomor resi disalin.'),
                            ),
                          );
                        },
                        child: Text(
                          'Salin',
                          style: sans(13, weight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: MarketColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final item in order.items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: ProductPhoto(item.photo, size: 52),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.name,
                                style: sans(14, weight: FontWeight.w500),
                              ),
                            ),
                            Text(
                              rupiah(item.price),
                              style: sans(14, weight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    const Divider(height: 16),
                    _row(
                      'Ongkir · ${order.courierLabel}',
                      rupiah(order.shippingCost),
                    ),
                    _row(
                      'Total dibayar · ${order.paymentLabel}',
                      rupiah(order.total),
                      bold: true,
                    ),
                    const Eyebrow('Dikirim ke'),
                    Text(
                      '${order.recipient}${order.phone.isEmpty ? '' : ' · ${order.phone}'}\n${order.address}, ${order.city}',
                      style: sans(14).copyWith(height: 1.45),
                    ),
                  ],
                ),
              ),
              if (order.nextAction case (final action, final label)) ...[
                const SizedBox(height: 20),
                PillButton(
                  _busy ? 'Menyimpan…' : label,
                  onPressed: _busy ? null : () => _act(action),
                ),
                const SizedBox(height: 8),
                Text(
                  order.isSeller
                      ? 'Kamu penjual pesanan ini. Perbarui status supaya pembeli tahu.'
                      : 'Sudah sampai dan sesuai? Tandai diterima supaya pesanan selesai.',
                  style: sans(12, color: MarketColors.inkMuted),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
