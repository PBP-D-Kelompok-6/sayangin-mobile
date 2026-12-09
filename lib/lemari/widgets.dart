// Widget kecil yang dipakai bersama oleh halaman-halaman Lemari Digital
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../donation/models.dart';
import '../donation/screens/kebutuhan_cocok_page.dart';
import 'lemari_api.dart';
import 'models.dart';
import 'style.dart';

const _months = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

// "2025-08" -> "Agustus 2025" (sama dengan halaman detail di web); format lain ditampilkan apa adanya
String monthLabel(String value) {
  final match = RegExp(r'^(\d{4})-(\d{2})$').firstMatch(value);
  if (match == null) return value;
  final month = int.parse(match.group(2)!);
  if (month < 1 || month > 12) return value;
  return '${_months[month - 1]} ${match.group(1)}';
}

// Tanggal -> "Desember 2026" (untuk "Masuk lemari")
String monthYear(DateTime date) {
  final local = date.toLocal();
  return '${_months[local.month - 1]} ${local.year}';
}

// Label pendek pilihan "terakhir dipakai" seperti di form web: "3–6 bulan lalu" -> "3–6 bulan"
String shortLastUsed(String value) =>
    const {
      'Kurang dari 1 bulan': '< 1 bulan',
      '1–3 bulan lalu': '1–3 bulan',
      '3–6 bulan lalu': '3–6 bulan',
      'Lebih dari 6 bulan': '> 6 bulan',
    }[value] ??
    value;

// Tombol "Donasi"/"Donasikan" -> halaman kebutuhan cocok milik modul Donasi (Zaki).
// Di web: /donasi/?lemari_id=..&nama=..&kategori=..&ukuran=..&kondisi=terawat&foto=..
Future<void> openDonasi(BuildContext context, WardrobeItem item) async {
  final barang = LemariBarangItem(
    lemariId: '${item.id}',
    namaBarang: item.name,
    kategori: item.category,
    ukuran: item.size,
    kondisi: 'terawat',
    fotoUrl: item.photoUrl ?? '',
  );
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) =>
          KebutuhanCocokPage(lemariItems: [barang], selectedItem: barang),
    ),
  );
}

// Foto dari galeri -> PickedPhoto siap diunggah.
// Server mengecek ekstensi file; di web nama file bisa tanpa ekstensi, jadi diambil dari mimeType.
Future<PickedPhoto> pickedPhotoFrom(XFile file) async {
  const extensions = {
    'image/png': 'png',
    'image/webp': 'webp',
    'image/gif': 'gif',
    'image/jpeg': 'jpg',
  };
  final ext = file.name.contains('.')
      ? file.name.split('.').last.toLowerCase()
      : '';
  final name = const ['jpg', 'jpeg', 'png', 'webp', 'gif'].contains(ext)
      ? file.name
      : 'foto.${extensions[file.mimeType] ?? 'jpg'}';
  return PickedPhoto(await file.readAsBytes(), name);
}

// Foto barang dari server (perlu cookie login), atau ikon gantungan kalau belum ada foto
class LemariPhoto extends StatelessWidget {
  final String? url;
  final double iconSize;
  final BoxFit fit;

  const LemariPhoto(
    this.url, {
    super.key,
    this.iconSize = 24,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    if (url == null) return PhotoPlaceholder(iconSize: iconSize);
    return FutureBuilder(
      future: LemariApi(context.read<CookieRequest>()).photoBytes(url!),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return Image.memory(snapshot.data!, fit: fit, gaplessPlayback: true);
        }
        if (snapshot.hasError) return PhotoPlaceholder(iconSize: iconSize);
        return const ColoredBox(color: LemariColors.tile);
      },
    );
  }
}

// Ubin foto seperti di desain: latar abu, foto utuh di tengah, sudut membulat
class PhotoTile extends StatelessWidget {
  final String? url;
  final double aspectRatio;
  final double radius;
  final double iconSize;

  const PhotoTile(
    this.url, {
    super.key,
    this.aspectRatio = 0.88,
    this.radius = 14,
    this.iconSize = 32,
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: ColoredBox(
          color: LemariColors.tile,
          child: LemariPhoto(url, iconSize: iconSize, fit: BoxFit.contain),
        ),
      ),
    );
  }
}

class PhotoPlaceholder extends StatelessWidget {
  final double iconSize;

  const PhotoPlaceholder({super.key, this.iconSize = 24});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: LemariColors.tile,
      child: Center(
        child: Icon(
          Icons.checkroom_outlined,
          color: LemariColors.muted,
          size: iconSize,
        ),
      ),
    );
  }
}

// "Dijual", "Terjual", "Didonasikan", ... (dari status di API); kapsul merah marun seperti di desain
class StatusChip extends StatelessWidget {
  final ItemStatus status;

  const StatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: LemariColors.maroon,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.label,
        style: sans(13, weight: FontWeight.w500, color: Colors.white),
      ),
    );
  }
}
