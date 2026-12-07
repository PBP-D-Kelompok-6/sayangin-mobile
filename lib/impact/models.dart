// Model data Modul Dampak, dibuat dari JSON API /dampak/api/... (impact/api.py di repo web)

// Jenis aksi tantangan; kodenya sama dengan Challenge.KIND_CHOICES di models.py web
const Map<String, String> challengeKinds = {
  'terjual': 'Barang preloved terjual',
  'dibeli': 'Membeli barang preloved',
  'donasi': 'Donasi diterima lembaga',
  'lemari': 'Barang dicatat di lemari',
};

class Challenge {
  final int id;
  final String title;
  final String kind;
  final String kindLabel;
  final int target;
  final DateTime startDate;
  final DateTime endDate;
  final bool isRunning;
  final int done;
  final int percent;
  final int remaining;

  Challenge({
    required this.id,
    required this.title,
    required this.kind,
    required this.kindLabel,
    required this.target,
    required this.startDate,
    required this.endDate,
    required this.isRunning,
    required this.done,
    required this.percent,
    required this.remaining,
  });

  factory Challenge.fromJson(Map<String, dynamic> json) => Challenge(
    id: (json['id'] as num?)?.toInt() ?? 0,
    title: (json['title'] ?? '').toString(),
    kind: (json['kind'] ?? '').toString(),
    kindLabel: (json['kind_label'] ?? '').toString(),
    target: (json['target'] as num?)?.toInt() ?? 0,
    startDate:
        DateTime.tryParse((json['start_date'] ?? '').toString()) ??
        DateTime.now(),
    endDate:
        DateTime.tryParse((json['end_date'] ?? '').toString()) ??
        DateTime.now(),
    isRunning: json['is_running'] == true,
    done: (json['done'] as num?)?.toInt() ?? 0,
    percent: (json['percent'] as num?)?.toInt() ?? 0,
    remaining: (json['remaining'] as num?)?.toInt() ?? 0,
  );
}

// Kartu angka di dashboard, mis. "Donasi diterima: 3 (+20 poin/aksi)"
class Stat {
  final String key;
  final String label;
  final int value;
  final int points;

  Stat({
    required this.key,
    required this.label,
    required this.value,
    required this.points,
  });

  factory Stat.fromJson(Map<String, dynamic> json) => Stat(
    key: (json['key'] ?? '').toString(),
    label: (json['label'] ?? '').toString(),
    value: (json['value'] as num?)?.toInt() ?? 0,
    points: (json['points'] as num?)?.toInt() ?? 0,
  );
}

class ImpactBadge {
  final String name;
  final String rule;
  final String image; // URL lengkap, langsung dipakai Image.network
  final bool earned;
  final int percent;

  ImpactBadge({
    required this.name,
    required this.rule,
    required this.image,
    required this.earned,
    required this.percent,
  });

  factory ImpactBadge.fromJson(Map<String, dynamic> json) => ImpactBadge(
    name: (json['name'] ?? '').toString(),
    rule: (json['rule'] ?? '').toString(),
    image: (json['image'] ?? '').toString(),
    earned: json['earned'] == true,
    percent: (json['percent'] as num?)?.toInt() ?? 0,
  );
}

// Satu baris papan peringkat; userId & isMe kosong kalau dibuka sebagai tamu
class LeaderRow {
  final int rank;
  final String username;
  final int points;
  final bool isMe;

  LeaderRow({
    required this.rank,
    required this.username,
    required this.points,
    this.isMe = false,
  });

  factory LeaderRow.fromJson(Map<String, dynamic> json) => LeaderRow(
    rank: (json['rank'] as num?)?.toInt() ?? 0,
    username: (json['username'] ?? '').toString(),
    points: (json['points'] as num?)?.toInt() ?? 0,
    isMe: json['is_me'] == true,
  );
}

class Leaderboard {
  final String period;
  final List<LeaderRow> rows;
  final LeaderRow? myRank;
  final List<MapEntry<String, int>>
  pointsInfo; // cara dapat poin, mis. ("Donasi diterima", 20)

  Leaderboard({
    required this.period,
    required this.rows,
    this.myRank,
    required this.pointsInfo,
  });

  factory Leaderboard.fromJson(Map<String, dynamic> json) => Leaderboard(
    period: (json['period'] ?? 'bulan').toString(),
    rows: [
      for (final row
          in json['leaderboard'] is List
              ? json['leaderboard'] as List
              : const [])
        if (row is Map) LeaderRow.fromJson(Map<String, dynamic>.from(row)),
    ],
    myRank: json['my_rank'] is Map
        ? LeaderRow.fromJson(Map<String, dynamic>.from(json['my_rank'] as Map))
        : null,
    pointsInfo: [
      for (final info
          in json['points_info'] is List
              ? json['points_info'] as List
              : const [])
        if (info is Map)
          MapEntry(
            (info['label'] ?? '').toString(),
            (info['points'] as num?)?.toInt() ?? 0,
          ),
    ],
  );
}

class Dashboard {
  final String period;
  final int points;
  final List<Stat> stats;
  final List<ImpactBadge> badges;
  final int earnedCount;
  final List<LeaderRow> leaderboard; // 5 teratas
  final LeaderRow? myRank;
  final Challenge? nextStep;
  final List<Challenge> challenges; // maksimal 4
  final int challengeTotal;

  Dashboard({
    required this.period,
    required this.points,
    required this.stats,
    required this.badges,
    required this.earnedCount,
    required this.leaderboard,
    this.myRank,
    this.nextStep,
    required this.challenges,
    required this.challengeTotal,
  });

  factory Dashboard.fromJson(Map<String, dynamic> json) => Dashboard(
    period: (json['period'] ?? 'bulan').toString(),
    points: (json['points'] as num?)?.toInt() ?? 0,
    stats: [
      for (final stat
          in json['stats'] is List ? json['stats'] as List : const [])
        if (stat is Map) Stat.fromJson(Map<String, dynamic>.from(stat)),
    ],
    badges: [
      for (final badge
          in json['badges'] is List ? json['badges'] as List : const [])
        if (badge is Map)
          ImpactBadge.fromJson(Map<String, dynamic>.from(badge)),
    ],
    earnedCount: (json['earned_count'] as num?)?.toInt() ?? 0,
    leaderboard: [
      for (final row
          in json['leaderboard'] is List
              ? json['leaderboard'] as List
              : const [])
        if (row is Map) LeaderRow.fromJson(Map<String, dynamic>.from(row)),
    ],
    myRank: json['my_rank'] is Map
        ? LeaderRow.fromJson(Map<String, dynamic>.from(json['my_rank'] as Map))
        : null,
    nextStep: json['next_step'] is Map
        ? Challenge.fromJson(
            Map<String, dynamic>.from(json['next_step'] as Map),
          )
        : null,
    challenges: [
      for (final c
          in json['challenges'] is List ? json['challenges'] as List : const [])
        if (c is Map) Challenge.fromJson(Map<String, dynamic>.from(c)),
    ],
    challengeTotal: (json['challenge_total'] as num?)?.toInt() ?? 0,
  );
}
