// Papan peringkat (/dampak/api/peringkat/); tamu boleh membuka, nama disamarkan server.
// Menangani tampilan login, tamu, dan state kosong sesuai Figma (02 · Papan peringkat).
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_provider.dart';
import '../../auth/screens/login_page.dart';
import '../impact_api.dart';
import '../models.dart';
import '../widgets.dart';

class LeaderboardPage extends StatefulWidget {
  final String initialPeriod;
  final VoidCallback? onLoginRequested;
  final VoidCallback? onClosetRequested;

  const LeaderboardPage({
    super.key,
    this.initialPeriod = 'bulan',
    this.onLoginRequested,
    this.onClosetRequested,
  });

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage> {
  late String _period = widget.initialPeriod;
  late Future<Leaderboard> _future;
  int? _loadedAuthVersion;

  AuthProvider? _maybeAuth(BuildContext context, {bool listen = false}) {
    try {
      return Provider.of<AuthProvider>(context, listen: listen);
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = ImpactApi(context.read<CookieRequest>()).leaderboard(_period);
  }

  void _reload() => setState(_load);

  void _switchPeriod(String period) {
    _period = period;
    _reload();
  }

  Future<void> _handleGuestLogin() async {
    if (widget.onLoginRequested != null) {
      widget.onLoginRequested!();
      return;
    }
    final loggedIn = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
    if (loggedIn == true && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final auth = _maybeAuth(context, listen: true);
    final request = context.read<CookieRequest>();
    final loggedIn = (auth?.isLoggedIn == true) || request.loggedIn;
    if (auth != null &&
        _loadedAuthVersion != null &&
        _loadedAuthVersion != auth.authVersion) {
      _loadedAuthVersion = auth.authVersion;
      _load();
    } else {
      _loadedAuthVersion ??= auth?.authVersion;
    }
    return Theme(
      data: impactTheme(context),
      child: Scaffold(
        appBar: buildImpactAppBar(
          context,
          title: 'Papan',
          accent: 'peringkat',
          titleSize: 28,
          showAvatar: loggedIn,
        ),
        body: FutureBuilder<Leaderboard>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ImpactErrorView(error: snapshot.error!, onRetry: _reload);
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final data = snapshot.data!;
            final pointsSummary = data.pointsInfo
                .map((e) => '${e.key.toLowerCase()} (+${e.value})')
                .join(', ');

            return RefreshIndicator(
              onRefresh: () async {
                _reload();
                await _future;
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  if (Navigator.canPop(context)) ...[
                    const ImpactBreadcrumb(
                      parent: 'Dampak',
                      current: 'Papan peringkat',
                    ),
                    const SizedBox(height: 14),
                  ],
                  const ImpactEyebrow('Komunitas Sayangin'),
                  const SizedBox(height: 4),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 6,
                    children: [
                      const ImpactHeading(
                        leading: 'Papan ',
                        emphasis: 'peringkat',
                      ),
                      if (data.myRank != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: ImpactColors.maroonSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Kamu #${data.myRank!.rank}',
                            style: impactMono(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: ImpactColors.maroon,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  PeriodToggle(period: _period, onChanged: _switchPeriod),
                  const SizedBox(height: 14),
                  if (data.rows.isNotEmpty) ...[
                    Text(
                      'Poin dari $pointsSummary. Akun lembaga tidak ikut.',
                      style: const TextStyle(
                        fontSize: 13,
                        color: ImpactColors.inkSoft,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  ImpactCard(
                    padding: const EdgeInsets.all(14),
                    child: data.rows.isEmpty
                        ? _EmptyLeaderboard(
                            period: _period,
                            onShowAllTime: _period == 'bulan'
                                ? () => _switchPeriod('semua')
                                : null,
                            onOpenCloset: widget.onClosetRequested,
                          )
                        : Column(
                            children: [
                              for (var i = 0; i < data.rows.length; i++) ...[
                                if (i > 0)
                                  const Divider(
                                    height: 1,
                                    color: ImpactColors.border,
                                  ),
                                LeaderTile(data.rows[i]),
                              ],
                              if (data.myRank != null &&
                                  data.myRank!.rank > data.rows.length) ...[
                                const Divider(
                                  height: 16,
                                  color: ImpactColors.border,
                                ),
                                LeaderTile(
                                  LeaderRow(
                                    rank: data.myRank!.rank,
                                    username: data.myRank!.username,
                                    points: data.myRank!.points,
                                    isMe: true,
                                  ),
                                ),
                              ],
                            ],
                          ),
                  ),
                  if (!loggedIn) ...[
                    if (data.rows.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Nama pengguna disamarkan untuk tamu.',
                        style: TextStyle(
                          fontSize: 13,
                          color: ImpactColors.inkSoft,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    _GuestPromptCard(onLogin: _handleGuestLogin),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _EmptyLeaderboard extends StatelessWidget {
  final String period;
  final VoidCallback? onShowAllTime;
  final VoidCallback? onOpenCloset;

  const _EmptyLeaderboard({
    required this.period,
    this.onShowAllTime,
    this.onOpenCloset,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: ImpactColors.grey100,
            ),
            child: const Icon(
              Icons.emoji_events_outlined,
              color: ImpactColors.maroon,
              size: 26,
            ),
          ),
          const SizedBox(height: 12),
          ImpactHeading(
            leading: 'Belum ada ',
            emphasis: 'peringkat',
            trailing: period == 'bulan' ? ' bulan ini' : ' sepanjang waktu',
            fontSize: 22,
          ),
          const SizedBox(height: 6),
          const Text(
            'Peringkat muncul setelah ada aksi: jual, beli, donasi, atau catat barang di lemari.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: ImpactColors.inkSoft,
              height: 1.45,
            ),
          ),
          if (onOpenCloset != null || onShowAllTime != null) ...[
            const SizedBox(height: 14),
            if (onOpenCloset != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SilverPillButton(
                  label: 'Catat barang di lemari',
                  onPressed: onOpenCloset,
                  expand: true,
                  height: 42,
                ),
              ),
            if (onShowAllTime != null)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onShowAllTime,
                  style: impactOutlinePillStyle(height: 42),
                  child: const Text('Lihat sepanjang waktu'),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _GuestPromptCard extends StatelessWidget {
  final VoidCallback onLogin;

  const _GuestPromptCard({required this.onLogin});

  @override
  Widget build(BuildContext context) {
    return ImpactCard(
      color: ImpactColors.grey50,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ImpactHeading(
            leading: 'Mau tahu ',
            emphasis: 'posisimu',
            trailing: '?',
            fontSize: 22,
          ),
          const SizedBox(height: 6),
          const Text(
            'Masuk untuk melihat nama lengkap, poinmu, dan peringkatmu.',
            style: TextStyle(
              fontSize: 13,
              color: ImpactColors.inkSoft,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: onLogin,
            style: impactDarkPillStyle(height: 44),
            child: const Text('Masuk untuk lihat posisimu'),
          ),
        ],
      ),
    );
  }
}
