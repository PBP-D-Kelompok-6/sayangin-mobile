// Halaman utama Modul Dampak (/dampak/api/dashboard/): poin, angka, peringkat,
// langkah berikutnya, tantangan, dan lencana sesuai desain Figma (05 · Dampak Sosial).
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_provider.dart';
import '../impact_api.dart';
import '../models.dart';
import '../widgets.dart';
import 'challenge_form_page.dart';
import 'challenge_list_page.dart';
import 'leaderboard_page.dart';

const ColorFilter _grayscaleFilter = ColorFilter.matrix(<double>[
  0.2126,
  0.7152,
  0.0722,
  0,
  0,
  0.2126,
  0.7152,
  0.0722,
  0,
  0,
  0.2126,
  0.7152,
  0.0722,
  0,
  0,
  0,
  0,
  0,
  1,
  0,
]);

class ImpactDashboardPage extends StatefulWidget {
  /// Callback dari aplikasi utama untuk membuka halaman login saat modul digabung.
  final VoidCallback? onLoginRequested;

  const ImpactDashboardPage({super.key, this.onLoginRequested});

  @override
  State<ImpactDashboardPage> createState() => _ImpactDashboardPageState();
}

class _ImpactDashboardPageState extends State<ImpactDashboardPage> {
  String _period = 'bulan';
  Future<Dashboard>? _future;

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

  void _load() {
    _future = ImpactApi(context.read<CookieRequest>()).dashboard(_period);
  }

  void _reload() => setState(_load);

  Future<void> _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (!mounted) return;
    final request = context.read<CookieRequest>();
    final auth = _maybeAuth(context);
    if (!_isLembagaAccount(request, auth) && !_isGuest(request, auth)) {
      _reload();
    }
  }

  String? _resolveUsername(Dashboard data) {
    final authUsername = _maybeAuth(context)?.user?.username;
    if (authUsername != null && authUsername.trim().isNotEmpty) {
      return authUsername.trim();
    }
    final request = context.read<CookieRequest>();
    final fromSession =
        _sessionUser(request)?['username'] ?? request.jsonData['username'];
    if (fromSession is String && fromSession.trim().isNotEmpty) {
      return fromSession.trim();
    }
    return data.myRank?.username;
  }

  @override
  Widget build(BuildContext context) {
    final request = context.read<CookieRequest>();
    final auth = _maybeAuth(context, listen: true);
    if (_isLembagaAccount(request, auth)) {
      _future = null;
      return Theme(
        data: impactTheme(context),
        child: Scaffold(
          appBar: buildImpactAppBar(
            context,
            title: 'Dampak',
            accent: 'kamu',
            showAvatar: false,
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
                      Icons.volunteer_activism_outlined,
                      size: 48,
                      color: ImpactColors.maroon,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Khusus Akun Personal',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: ImpactColors.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Dasbor Dampak hanya tersedia untuk akun Personal. Akun Lembaga Mitra berfokus pada pengelolaan kebutuhan dan penerimaan donasi.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: ImpactColors.inkSoft, height: 1.45),
                    ),
                    const SizedBox(height: 18),
                    OutlinedButton(
                      onPressed: () =>
                          _open(LeaderboardPage(initialPeriod: _period)),
                      style: impactOutlinePillStyle(),
                      child: const Text('Lihat papan peringkat'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    if (_isGuest(request, auth)) {
      _future = null; // setelah login, dashboard dimuat ulang
      return LeaderboardPage(onLoginRequested: widget.onLoginRequested);
    }
    if (_future == null) _load();
    return Theme(
      data: impactTheme(context),
      child: Scaffold(
        appBar: buildImpactAppBar(context, title: 'Dampak', accent: 'kamu'),
        body: FutureBuilder<Dashboard>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ImpactErrorView(
                error: snapshot.error!,
                onRetry: _reload,
                action: TextButton(
                  onPressed: () =>
                      _open(LeaderboardPage(initialPeriod: _period)),
                  child: const Text(
                    'Lihat papan peringkat',
                    style: TextStyle(color: ImpactColors.maroon),
                  ),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final data = snapshot.data!;
            final username = _resolveUsername(data);
            return RefreshIndicator(
              onRefresh: () async {
                _reload();
                await _future;
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  ImpactEyebrow(
                    username != null ? 'Dampak · @$username' : 'Dampak',
                  ),
                  const SizedBox(height: 4),
                  const ImpactHeading(
                    leading: 'Dampak kecil, ',
                    emphasis: 'nyata',
                    trailing: '.',
                  ),
                  const SizedBox(height: 14),
                  PeriodToggle(
                    period: _period,
                    onChanged: (period) {
                      _period = period;
                      _reload();
                    },
                  ),
                  const SizedBox(height: 16),
                  _PointsCard(data),
                  const SizedBox(height: 12),
                  _StatsGrid(data.stats),
                  const SizedBox(height: 16),
                  _LeaderboardPreviewCard(
                    data: data,
                    onSeeAll: () => _open(
                      LeaderboardPage(
                        initialPeriod: _period,
                        onLoginRequested: widget.onLoginRequested,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _NextStepCard(
                    nextStep: data.nextStep,
                    onOpenChallenges: () => _open(const ChallengeListPage()),
                  ),
                  const SizedBox(height: 16),
                  _ChallengesCard(
                    data: data,
                    onSeeAll: () => _open(const ChallengeListPage()),
                    onAdd: () => _open(const ChallengeFormPage()),
                  ),
                  const SizedBox(height: 16),
                  _BadgesCard(data: data),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PointsCard extends StatelessWidget {
  final Dashboard data;

  const _PointsCard(this.data);

  @override
  Widget build(BuildContext context) {
    return ImpactCard(
      gradient: ImpactColors.silverGradient,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ImpactEyebrow(
            data.period == 'semua' ? 'Total poin dampak' : 'Poin dampak',
          ),
          const SizedBox(height: 8),
          Text('${data.points}', style: impactSerif(fontSize: 44)),
          if (data.myRank != null) ...[
            const SizedBox(height: 4),
            Text(
              'Peringkat #${data.myRank!.rank}',
              style: const TextStyle(fontSize: 13, color: ImpactColors.inkSoft),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final List<Stat> stats;

  const _StatsGrid(this.stats);

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.12,
      children: [
        for (final stat in stats)
          ImpactCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ImpactEyebrow(stat.label),
                Text('${stat.value}', style: impactSerif(fontSize: 34)),
                Text(
                  '+${stat.points} poin / aksi',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: impactMono(fontSize: 11, color: ImpactColors.inkMuted),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _LeaderboardPreviewCard extends StatelessWidget {
  final Dashboard data;
  final VoidCallback onSeeAll;

  const _LeaderboardPreviewCard({required this.data, required this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    final preview = data.leaderboard.take(3).toList();
    final myUsername = data.myRank?.username;
    return ImpactCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: ImpactHeading(
                  leading: 'Papan ',
                  emphasis: 'peringkat',
                  fontSize: 22,
                ),
              ),
              if (data.myRank != null)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    'Kamu #${data.myRank!.rank}',
                    style: impactMono(
                      fontSize: 12,
                      color: ImpactColors.inkMuted,
                    ),
                  ),
                ),
              GestureDetector(
                onTap: onSeeAll,
                child: const Text(
                  'Lihat semua →',
                  style: TextStyle(
                    fontSize: 13,
                    color: ImpactColors.ink,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (preview.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Belum ada yang mengumpulkan poin pada periode ini.',
                style: TextStyle(color: ImpactColors.inkSoft),
              ),
            )
          else ...[
            for (var i = 0; i < preview.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: ImpactColors.border),
              LeaderTile(
                preview[i],
                isMeOverride:
                    myUsername != null && preview[i].username == myUsername,
              ),
            ],
            if (data.myRank != null && data.myRank!.rank > preview.length) ...[
              const Divider(height: 16, color: ImpactColors.border),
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
        ],
      ),
    );
  }
}

class _NextStepCard extends StatelessWidget {
  final Challenge? nextStep;
  final VoidCallback onOpenChallenges;

  const _NextStepCard({required this.nextStep, required this.onOpenChallenges});

  @override
  Widget build(BuildContext context) {
    return ImpactCard(
      color: ImpactColors.maroon,
      borderSide: const BorderSide(color: ImpactColors.maroon),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ImpactEyebrow('Langkah berikutnya', color: Color(0xBFFFFFFF)),
          const SizedBox(height: 8),
          if (nextStep != null) ...[
            ImpactHeading(
              leading: 'Tinggal ${nextStep!.remaining} lagi untuk ',
              emphasis: nextStep!.title,
              fontSize: 22,
              color: ImpactColors.white,
              emphasisColor: ImpactColors.maroonSoft,
            ),
            const SizedBox(height: 12),
            ImpactProgressBar(
              value: nextStep!.percent / 100,
              color: ImpactColors.white,
              backgroundColor: const Color(0x40FFFFFF),
            ),
          ] else ...[
            const ImpactHeading(
              leading: 'Buat tantangan ',
              emphasis: 'pribadi',
              trailing: ' pertamamu',
              fontSize: 22,
              color: ImpactColors.white,
              emphasisColor: ImpactColors.maroonSoft,
            ),
            const SizedBox(height: 6),
            const Text(
              'Pilih target, progresnya dihitung otomatis dari aksimu.',
              style: TextStyle(fontSize: 13, color: Color(0xCCFFFFFF)),
            ),
          ],
          const SizedBox(height: 14),
          SilverPillButton(
            label: 'Lihat tantanganku →',
            onPressed: onOpenChallenges,
            height: 40,
          ),
        ],
      ),
    );
  }
}

class _ChallengesCard extends StatelessWidget {
  final Dashboard data;
  final VoidCallback onSeeAll;
  final VoidCallback onAdd;

  const _ChallengesCard({
    required this.data,
    required this.onSeeAll,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return ImpactCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              const ImpactHeading(
                leading: 'Tantangan ',
                emphasis: 'kamu',
                fontSize: 22,
              ),
              GestureDetector(
                onTap: onSeeAll,
                child: Text(
                  'Lihat semua (${data.challengeTotal}) →',
                  style: const TextStyle(
                    fontSize: 13,
                    color: ImpactColors.ink,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
              OutlinedButton(
                onPressed: onAdd,
                style: impactOutlinePillStyle(height: 34),
                child: const Text('+ Tambah'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (data.challenges.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ImpactColors.grey100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Belum ada tantangan yang sedang berjalan. Ketuk "+ Tambah" untuk membuat target baru.',
                style: TextStyle(fontSize: 13, color: ImpactColors.inkSoft),
              ),
            )
          else
            for (var i = 0; i < data.challenges.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              _DashboardChallengeMiniCard(
                challenge: data.challenges[i],
                onTap: onSeeAll,
              ),
            ],
        ],
      ),
    );
  }
}

class _DashboardChallengeMiniCard extends StatelessWidget {
  final Challenge challenge;
  final VoidCallback onTap;

  const _DashboardChallengeMiniCard({
    required this.challenge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final finished = challenge.remaining == 0;
    final statusLabel = !challenge.isRunning
        ? 'Berakhir'
        : (finished ? 'Selesai' : 'Berjalan');
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ImpactDashedCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusPill(
                  statusLabel,
                  active: challenge.isRunning && !finished,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    challenge.kindLabel,
                    style: impactMono(
                      fontSize: 11,
                      color: ImpactColors.inkMuted,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              challenge.title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: ImpactColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            ImpactProgressBar(value: challenge.percent / 100),
            const SizedBox(height: 6),
            Text(
              '${challenge.done} / ${challenge.target} · sampai ${formatDate(challenge.endDate)}',
              style: const TextStyle(fontSize: 12, color: ImpactColors.inkSoft),
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgesCard extends StatelessWidget {
  final Dashboard data;

  const _BadgesCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return ImpactCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: ImpactHeading(
                  leading: 'Lencana ',
                  emphasis: 'kamu',
                  fontSize: 22,
                ),
              ),
              Text(
                '${data.earnedCount} / ${data.badges.length} diraih',
                style: impactMono(fontSize: 12, color: ImpactColors.inkMuted),
              ),
            ],
          ),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.78,
            children: [for (final badge in data.badges) _BadgeTile(badge)],
          ),
        ],
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  final ImpactBadge badge;

  const _BadgeTile(this.badge);

  @override
  Widget build(BuildContext context) {
    final image = ClipOval(
      child: Image.network(
        badge.image,
        width: 60,
        height: 60,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          width: 60,
          height: 60,
          color: ImpactColors.grey100,
          child: const Icon(
            Icons.emoji_events_outlined,
            color: ImpactColors.inkMuted,
          ),
        ),
      ),
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Opacity(
          opacity: badge.earned ? 1 : 0.4,
          child: badge.earned
              ? image
              : ColorFiltered(colorFilter: _grayscaleFilter, child: image),
        ),
        const SizedBox(height: 10),
        Text(
          badge.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: ImpactColors.ink,
          ),
        ),
        const SizedBox(height: 2),
        Expanded(
          child: Text(
            badge.rule,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: ImpactColors.inkSoft,
              height: 1.25,
            ),
          ),
        ),
        const SizedBox(height: 6),
        if (badge.earned)
          const StatusPill('Diraih')
        else
          ImpactProgressBar(value: badge.percent / 100),
      ],
    );

    if (badge.earned) {
      return ImpactCard(
        color: ImpactColors.grey50,
        radius: 12,
        padding: const EdgeInsets.all(12),
        child: content,
      );
    }
    return ImpactDashedCard(
      radius: 12,
      padding: const EdgeInsets.all(12),
      child: content,
    );
  }
}
