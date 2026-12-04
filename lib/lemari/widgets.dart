// Widget kecil yang dipakai bersama oleh halaman-halaman Lemari Digital
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../impact/widgets.dart';
import 'lemari_api.dart';
import 'models.dart';

const _months = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September',
  'Oktober', 'November', 'Desember'];

// "2025-08" -> "Agustus 2025" (sama dengan halaman detail di web); format lain ditampilkan apa adanya
String monthLabel(String value) {
  final match = RegExp(r'^(\d{4})-(\d{2})$').firstMatch(value);
  if (match == null) return value;
  final month = int.parse(match.group(2)!);
  if (month < 1 || month > 12) return value;
  return '${_months[month - 1]} ${match.group(1)}';
}

// Foto barang dari server (perlu cookie login), atau ikon gantungan kalau belum ada foto
class LemariPhoto extends StatelessWidget {
  final String? url;
  final double iconSize;

  const LemariPhoto(this.url, {super.key, this.iconSize = 24});

  @override
  Widget build(BuildContext context) {
    if (url == null) return PhotoPlaceholder(iconSize: iconSize);
    return FutureBuilder(
      future: LemariApi(context.read<CookieRequest>()).photoBytes(url!),
      builder: (context, snapshot) {
        if (snapshot.hasData) return Image.memory(snapshot.data!, fit: BoxFit.cover, gaplessPlayback: true);
        if (snapshot.hasError) return PhotoPlaceholder(iconSize: iconSize);
        return const ColoredBox(color: ImpactColors.grey100);
      },
    );
  }
}

class PhotoPlaceholder extends StatelessWidget {
  final double iconSize;

  const PhotoPlaceholder({super.key, this.iconSize = 24});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: ImpactColors.grey100,
      child: Center(child: Icon(Icons.checkroom_outlined, color: ImpactColors.inkMuted, size: iconSize)),
    );
  }
}

// "Dijual", "Terjual", "Didonasikan", ... (dari status di API)
class StatusChip extends StatelessWidget {
  final ItemStatus status;

  const StatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final sold = status.kind == 'dijual';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: sold ? ImpactColors.grey100 : const Color(0xFFF6E9EA),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: sold ? ImpactColors.ink : ImpactColors.maroon,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
