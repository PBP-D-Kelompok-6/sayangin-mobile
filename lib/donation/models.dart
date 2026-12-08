const Map<String, String> kategoriChoices = {
  'atasan': 'Atasan',
  'luaran': 'Luaran',
  'bawahan': 'Bawahan',
  'sepatu': 'Sepatu',
  'tas': 'Tas',
  'aksesori': 'Aksesori',
  'buku': 'Buku',
  'mainan': 'Mainan',
  'rumah': 'Rumah & dekor',
  'lainnya': 'Lainnya',
};

const Map<String, String> kondisiChoices = {
  'seperti_baru': 'Seperti baru',
  'terawat': 'Bekas, terawat',
  'cacat': 'Ada cacat',
};

const Map<String, String> kondisiMinChoices = {
  'seperti_baru': 'Seperti baru',
  'terawat': 'Bekas, terawat',
};

const List<String> ukuranBaju = ['XS', 'S', 'M', 'L', 'XL', 'XXL', 'All size'];
const List<String> ukuranAnak = ['6 th', '8 th', '10 th', '12 th'];
final List<String> ukuranSepatu = [for (var n = 36; n <= 45; n++) '$n'];
final List<String> ukuranChoices = [...ukuranBaju, ...ukuranAnak, ...ukuranSepatu];

const Map<String, String> metodeChoices = {
  'antar': 'Antar sendiri',
  'kurir': 'Pakai kurir',
};

const Map<String, String> jamChoices = {
  'pagi': 'Pagi (09–12)',
  'siang': 'Siang (12–15)',
  'sore': 'Sore (15–16)',
};

const Map<String, int> rankKondisi = {
  'seperti_baru': 3,
  'terawat': 2,
  'cacat': 1,
};

class Kebutuhan {
  final int id;
  final String namaLembaga;
  final String namaBarang;
  final String kategori;
  final int jumlah;
  final int terpenuhi;
  final int sisa;
  final int persen;
  final String ukuran;
  final List<String> ukuranList;
  final String kondisiMin;
  final DateTime? tenggat;
  final String fotoUrl;
  final String cerita;
  final String status; // 'draft', 'aktif', 'selesai'
  final bool kedaluwarsa;
  final int jumlahTawaranMenunggu;
  final DateTime dibuat;
  final DateTime diubah;

  Kebutuhan({
    required this.id,
    required this.namaLembaga,
    required this.namaBarang,
    required this.kategori,
    required this.jumlah,
    required this.terpenuhi,
    required this.sisa,
    required this.persen,
    required this.ukuran,
    required this.ukuranList,
    required this.kondisiMin,
    required this.tenggat,
    required this.fotoUrl,
    required this.cerita,
    required this.status,
    required this.kedaluwarsa,
    required this.jumlahTawaranMenunggu,
    required this.dibuat,
    required this.diubah,
  });

  String get kategoriLabel => kategoriChoices[kategori] ?? kategori;
  String get kondisiMinLabel => kondisiMinChoices[kondisiMin] ?? kondisiMin;
  String get ukuranLabel => ukuranList.join(', ');

  String get statusLabel {
    switch (status) {
      case 'draft':
        return 'Draf';
      case 'aktif':
        return 'Aktif';
      case 'selesai':
        return 'Terpenuhi';
      default:
        return status;
    }
  }

  bool cocokDengan({
    String? kategoriBarang,
    String? ukuranBarang,
    String? kondisiBarang,
  }) {
    if (kategoriBarang != null && kategoriBarang.isNotEmpty && kategoriBarang != kategori) {
      return false;
    }
    if (kondisiBarang != null && kondisiBarang.isNotEmpty) {
      final rankBarang = rankKondisi[kondisiBarang] ?? 0;
      final rankMin = rankKondisi[kondisiMin] ?? 0;
      if (rankBarang < rankMin) return false;
    }
    if (ukuranBarang != null &&
        ukuranBarang.isNotEmpty &&
        ukuranBarang != 'All size' &&
        ukuranList.isNotEmpty &&
        !ukuranList.contains(ukuranBarang)) {
      return false;
    }
    return true;
  }

  factory Kebutuhan.fromJson(Map<String, dynamic> json) => Kebutuhan(
        id: json['id'],
        namaLembaga: json['nama_lembaga'] ?? '',
        namaBarang: json['nama_barang'] ?? '',
        kategori: json['kategori'] ?? 'lainnya',
        jumlah: json['jumlah'] ?? 1,
        terpenuhi: json['terpenuhi'] ?? 0,
        sisa: json['sisa'] ?? 0,
        persen: json['persen'] ?? 0,
        ukuran: json['ukuran'] ?? '',
        ukuranList: List<String>.from(json['ukuran_list'] ?? const []),
        kondisiMin: json['kondisi_min'] ?? 'terawat',
        tenggat: json['tenggat'] != null && json['tenggat'].toString().isNotEmpty
            ? DateTime.parse(json['tenggat'])
            : null,
        fotoUrl: json['foto_url'] ?? '',
        cerita: json['cerita'] ?? '',
        status: json['status'] ?? 'aktif',
        kedaluwarsa: json['kedaluwarsa'] ?? false,
        jumlahTawaranMenunggu: json['jumlah_tawaran_menunggu'] ?? 0,
        dibuat: DateTime.parse(json['dibuat']),
        diubah: DateTime.parse(json['diubah']),
      );
}

class Penawaran {
  final int id;
  final int? kebutuhanId;
  final String kebutuhanNama;
  final int lembagaId;
  final String namaLembaga;
  final int donaturId;
  final String donaturUsername;
  final String lemariId;
  final String namaBarang;
  final String ukuran;
  final String kondisi;
  final int jumlah;
  final String fotoUrl;
  final String metode; // 'antar', 'kurir'
  final DateTime? tanggalRencana;
  final String jam; // 'pagi', 'siang', 'sore'
  final String pesan;
  final String status; // 'menunggu', 'diterima', 'ditolak', 'selesai'
  final DateTime dibuat;
  final DateTime? diputuskanPada;
  final DateTime? diterimaPada;

  Penawaran({
    required this.id,
    required this.kebutuhanId,
    required this.kebutuhanNama,
    required this.lembagaId,
    required this.namaLembaga,
    required this.donaturId,
    required this.donaturUsername,
    required this.lemariId,
    required this.namaBarang,
    required this.ukuran,
    required this.kondisi,
    required this.jumlah,
    required this.fotoUrl,
    required this.metode,
    required this.tanggalRencana,
    required this.jam,
    required this.pesan,
    required this.status,
    required this.dibuat,
    required this.diputuskanPada,
    required this.diterimaPada,
  });

  String get kondisiLabel => kondisiChoices[kondisi] ?? kondisi;
  String get metodeLabel => metodeChoices[metode] ?? metode;
  String get jamLabel => jamChoices[jam] ?? jam;

  String get statusLabel {
    switch (status) {
      case 'menunggu':
        return 'Menunggu keputusan';
      case 'diterima':
        return 'Diterima, menunggu barang';
      case 'ditolak':
        return 'Ditolak';
      case 'selesai':
        return 'Barang diterima';
      default:
        return status;
    }
  }

  factory Penawaran.fromJson(Map<String, dynamic> json) => Penawaran(
        id: json['id'],
        kebutuhanId: json['kebutuhan'],
        kebutuhanNama: json['kebutuhan_nama'] ?? '',
        lembagaId: json['lembaga'],
        namaLembaga: json['nama_lembaga'] ?? '',
        donaturId: json['donatur'],
        donaturUsername: json['donatur_username'] ?? '',
        lemariId: json['lemari_id'] ?? '',
        namaBarang: json['nama_barang'] ?? '',
        ukuran: json['ukuran'] ?? '',
        kondisi: json['kondisi'] ?? 'terawat',
        jumlah: json['jumlah'] ?? 1,
        fotoUrl: json['foto_url'] ?? '',
        metode: json['metode'] ?? 'antar',
        tanggalRencana: json['tanggal_rencana'] != null && json['tanggal_rencana'].toString().isNotEmpty
            ? DateTime.parse(json['tanggal_rencana'])
            : null,
        jam: json['jam'] ?? 'pagi',
        pesan: json['pesan'] ?? '',
        status: json['status'] ?? 'menunggu',
        dibuat: DateTime.parse(json['dibuat']),
        diputuskanPada: json['diputuskan_pada'] != null ? DateTime.parse(json['diputuskan_pada']) : null,
        diterimaPada: json['diterima_pada'] != null ? DateTime.parse(json['diterima_pada']) : null,
      );
}

class LembagaDashboard {
  final int jumlahMenunggu;
  final int kebutuhanAktif;
  final int diterimaBulanIni;

  LembagaDashboard({
    required this.jumlahMenunggu,
    required this.kebutuhanAktif,
    required this.diterimaBulanIni,
  });

  factory LembagaDashboard.fromJson(Map<String, dynamic> json) => LembagaDashboard(
        jumlahMenunggu: json['jumlah_menunggu'] ?? 0,
        kebutuhanAktif: json['kebutuhan_aktif'] ?? 0,
        diterimaBulanIni: json['diterima_bulan_ini'] ?? 0,
      );
}

class LemariBarangItem {
  final String lemariId;
  final String namaBarang;
  final String kategori;
  final String ukuran;
  final String kondisi;
  final String fotoUrl;

  const LemariBarangItem({
    required this.lemariId,
    required this.namaBarang,
    required this.kategori,
    required this.ukuran,
    this.kondisi = 'terawat',
    this.fotoUrl = '',
  });

  factory LemariBarangItem.fromJson(Map<String, dynamic> json) {
    return LemariBarangItem(
      lemariId: (json['id'] ?? json['lemari_id'] ?? '').toString(),
      // WardrobeItemSerializer di web memakai name/category/size.
      namaBarang: (json['name'] ?? json['nama_barang'] ?? json['nama'] ?? '').toString(),
      kategori: (json['category'] ?? json['kategori'] ?? '').toString(),
      ukuran: (json['size'] ?? json['ukuran'] ?? '').toString(),
      // Model lemari belum menyimpan kondisi; halaman web donasi memakai "terawat".
      kondisi: (json['condition'] ?? json['kondisi'] ?? 'terawat').toString(),
      fotoUrl: (json['photo_url'] ?? json['foto_url'] ?? json['foto'] ?? '').toString(),
    );
  }

  String get kategoriLabel => kategoriChoices[kategori] ?? kategori;
  String get kondisiLabel => kondisiChoices[kondisi] ?? kondisi;
}
