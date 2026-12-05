// Model data Profil Personal & Lembaga Mitra dari endpoint DRF:
// - GET /api/profile/ (main/api.py -> api_profile_data)
// - GET /api/lembaga/profile/ (main/api.py -> api_lembaga_profile)
import '../auth/models.dart';

// Pilihan ukuran & kategori standar selaras dengan profil.html dan sayangin/pilihan.py.
const List<String> profileSizeOptions = ['XS', 'S', 'M', 'L', 'XL', 'XXL'];

const List<String> profileCategoryOptions = [
  'Atasan',
  'Luaran',
  'Bawahan',
  'Sepatu',
  'Tas',
  'Aksesori',
  'Buku',
];

// Pilihan jenis lembaga sesuai InstitutionProfile.InstitutionType di main/models.py.
const Map<String, String> institutionTypeOptions = {
  'PANTI_ASUHAN': 'Panti Asuhan',
  'PANTI_WERDHA': 'Panti Werdha',
  'SEKOLAH': 'Sekolah',
  'KOMUNITAS': 'Komunitas',
  'YAYASAN': 'Yayasan',
  'LAINNYA': 'Lainnya',
};

// Pilihan label alamat sesuai UserProfile.ADDRESS_LABEL_CHOICES di main/models.py.
const Map<String, String> addressLabelOptions = {
  'RUMAH': 'Rumah',
  'KOS': 'Kos',
  'APARTEMEN': 'Apartemen',
  'KANTOR': 'Kantor',
};

class RajaOngkirDestination {
  final String destinationId;
  final String rajaongkirCityId;
  final String label;
  final String subdistrict;
  final String district;
  final String city;
  final String province;
  final String postalCode;
  final String source;

  const RajaOngkirDestination({
    required this.destinationId,
    required this.rajaongkirCityId,
    required this.label,
    required this.subdistrict,
    required this.district,
    required this.city,
    required this.province,
    required this.postalCode,
    required this.source,
  });

  factory RajaOngkirDestination.fromJson(Map<String, dynamic> json) =>
      RajaOngkirDestination(
        destinationId: (json['destination_id'] ?? '').toString(),
        rajaongkirCityId: (json['rajaongkir_city_id'] ?? '').toString(),
        label: (json['label'] ?? json['city'] ?? '').toString(),
        subdistrict: (json['subdistrict'] ?? '').toString(),
        district: (json['district'] ?? '').toString(),
        city: (json['city'] ?? '').toString(),
        province: (json['province'] ?? '').toString(),
        postalCode: (json['postal_code'] ?? '').toString(),
        source: (json['source'] ?? 'local').toString(),
      );
}

class DestinationSearchResult {
  final String source;
  final List<RajaOngkirDestination> results;

  const DestinationSearchResult({
    required this.source,
    required this.results,
  });

  factory DestinationSearchResult.fromJson(Map<String, dynamic> json) {
    final raw = json['results'];
    final items = raw is List
        ? [
            for (final row in raw)
              if (row is Map)
                RajaOngkirDestination.fromJson(Map<String, dynamic>.from(row)),
          ]
        : const <RajaOngkirDestination>[];
    return DestinationSearchResult(
      source: (json['source'] ?? 'local').toString(),
      results: items,
    );
  }
}

class UpdatedPersonalUser {
  final String username;
  final String email;
  final String firstName;
  final String fullName;
  final String phoneNumber;

  const UpdatedPersonalUser({
    required this.username,
    required this.email,
    required this.firstName,
    required this.fullName,
    required this.phoneNumber,
  });

  factory UpdatedPersonalUser.fromJson(Map<String, dynamic> json) =>
      UpdatedPersonalUser(
        username: (json['username'] ?? '').toString(),
        email: (json['email'] ?? '').toString(),
        firstName: (json['first_name'] ?? '').toString(),
        fullName: (json['full_name'] ?? '').toString(),
        phoneNumber: (json['phone_number'] ?? '').toString(),
      );
}

class ProfileImpactSummary {
  final int points;
  final int earnedBadges;
  final int totalBadges;
  final int wardrobeCount;

  const ProfileImpactSummary({
    required this.points,
    required this.earnedBadges,
    required this.totalBadges,
    required this.wardrobeCount,
  });

  factory ProfileImpactSummary.fromJson(Map<String, dynamic> json) =>
      ProfileImpactSummary(
        points: (json['points'] as num?)?.toInt() ?? 0,
        earnedBadges: (json['earned_badges'] as num?)?.toInt() ?? 0,
        totalBadges: (json['total_badges'] as num?)?.toInt() ?? 0,
        wardrobeCount: (json['wardrobe_count'] as num?)?.toInt() ?? 0,
      );
}

class UserPreferences {
  final List<String> sizes;
  final List<String> categories;
  final bool reminderEnabled;
  final bool emailNewsEnabled;

  const UserPreferences({
    required this.sizes,
    required this.categories,
    required this.reminderEnabled,
    required this.emailNewsEnabled,
  });

  factory UserPreferences.fromJson(Map<String, dynamic> json) {
    List<String> parseStringList(dynamic raw) {
      if (raw is List) {
        return raw
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }
      return const [];
    }

    return UserPreferences(
      sizes: parseStringList(json['sizes']),
      categories: parseStringList(json['categories']),
      reminderEnabled: (json['reminder_enabled'] ?? json['reminder']) == true,
      emailNewsEnabled:
          (json['email_news_enabled'] ?? json['email_newsletter']) == true,
    );
  }
}

class UserAddress {
  final int id;
  final String label;
  final String labelDisplay;
  final String recipientName;
  final String phoneNumber;
  final String address;
  final String subdistrict;
  final String district;
  final String city;
  final String province;
  final String postalCode;
  final String rajaongkirCityId;
  final String rajaongkirDestinationId;
  final bool isPrimary;
  final String formattedAddress;

  const UserAddress({
    required this.id,
    required this.label,
    required this.labelDisplay,
    required this.recipientName,
    required this.phoneNumber,
    required this.address,
    required this.subdistrict,
    required this.district,
    required this.city,
    required this.province,
    required this.postalCode,
    required this.rajaongkirCityId,
    required this.rajaongkirDestinationId,
    required this.isPrimary,
    required this.formattedAddress,
  });

  factory UserAddress.fromJson(Map<String, dynamic> json) => UserAddress(
    id: (json['id'] as num?)?.toInt() ?? 0,
    label: (json['label'] ?? 'RUMAH').toString(),
    labelDisplay: (json['label_display'] ?? json['label'] ?? 'Rumah')
        .toString(),
    recipientName: (json['recipient_name'] ?? '').toString(),
    phoneNumber: (json['phone_number'] ?? '').toString(),
    address: (json['address'] ?? '').toString(),
    subdistrict: (json['subdistrict'] ?? '').toString(),
    district: (json['district'] ?? '').toString(),
    city: (json['city'] ?? '').toString(),
    province: (json['province'] ?? '').toString(),
    postalCode: (json['postal_code'] ?? '').toString(),
    rajaongkirCityId: (json['rajaongkir_city_id'] ?? '').toString(),
    rajaongkirDestinationId: (json['rajaongkir_destination_id'] ?? '')
        .toString(),
    isPrimary: json['is_primary'] == true,
    formattedAddress: (json['formatted_address'] ?? '').toString(),
  );
}

class PersonalProfileData {
  final AuthUser user;
  final ProfileImpactSummary impact;
  final UserPreferences preferences;
  final List<UserAddress> addresses;
  final UserAddress? primaryAddress;

  const PersonalProfileData({
    required this.user,
    required this.impact,
    required this.preferences,
    required this.addresses,
    this.primaryAddress,
  });

  factory PersonalProfileData.fromJson(Map<String, dynamic> json) {
    final rawAddresses = json['addresses'];
    final addresses = rawAddresses is List
        ? [
            for (final item in rawAddresses)
              if (item is Map)
                UserAddress.fromJson(Map<String, dynamic>.from(item)),
          ]
        : const <UserAddress>[];

    final rawPrimary = json['primary_address'];
    return PersonalProfileData(
      user: AuthUser.fromJson(Map<String, dynamic>.from(json['user'] as Map)),
      impact: ProfileImpactSummary.fromJson(
        json['impact'] is Map
            ? Map<String, dynamic>.from(json['impact'] as Map)
            : const {},
      ),
      preferences: UserPreferences.fromJson(
        json['preferences'] is Map
            ? Map<String, dynamic>.from(json['preferences'] as Map)
            : const {},
      ),
      addresses: addresses,
      primaryAddress: rawPrimary is Map
          ? UserAddress.fromJson(Map<String, dynamic>.from(rawPrimary))
          : null,
    );
  }
}

class InstitutionData {
  final int id;
  final String name;
  final String institutionType;
  final String institutionTypeDisplay;
  final String description;
  final String address;
  final String city;
  final String personInCharge;
  final String contactPhone;
  final String legalDocumentName;
  final int? beneficiariesCount;
  final int? foundedYear;
  final bool isVerified;
  final bool isComplete;

  const InstitutionData({
    required this.id,
    required this.name,
    required this.institutionType,
    required this.institutionTypeDisplay,
    required this.description,
    required this.address,
    required this.city,
    required this.personInCharge,
    required this.contactPhone,
    required this.legalDocumentName,
    this.beneficiariesCount,
    this.foundedYear,
    required this.isVerified,
    required this.isComplete,
  });

  factory InstitutionData.fromJson(Map<String, dynamic> json) =>
      InstitutionData(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: (json['name'] ?? '').toString(),
        institutionType: (json['institution_type'] ?? '').toString(),
        institutionTypeDisplay:
            (json['institution_type_display'] ??
                    json['institution_type'] ??
                    'Lembaga Mitra')
                .toString(),
        description: (json['description'] ?? '').toString(),
        address: (json['address'] ?? '').toString(),
        city: (json['city'] ?? '').toString(),
        personInCharge: (json['person_in_charge'] ?? '').toString(),
        contactPhone: (json['contact_phone'] ?? '').toString(),
        legalDocumentName: (json['legal_document_name'] ?? '').toString(),
        beneficiariesCount: (json['beneficiaries_count'] as num?)?.toInt(),
        foundedYear: (json['founded_year'] as num?)?.toInt(),
        isVerified: json['is_verified'] == true,
        isComplete: json['is_complete'] == true,
      );
}

class InstitutionStats {
  final int kebutuhanAktif;
  final int tawaranMenunggu;
  final int donasiSelesai;

  const InstitutionStats({
    required this.kebutuhanAktif,
    required this.tawaranMenunggu,
    required this.donasiSelesai,
  });

  factory InstitutionStats.fromJson(Map<String, dynamic> json) =>
      InstitutionStats(
        kebutuhanAktif: (json['kebutuhan_aktif'] as num?)?.toInt() ?? 0,
        tawaranMenunggu: (json['tawaran_menunggu'] as num?)?.toInt() ?? 0,
        donasiSelesai: (json['donasi_selesai'] as num?)?.toInt() ?? 0,
      );
}

class LembagaProfileData {
  final bool exists;
  final bool isComplete;
  final AuthUser user;
  final InstitutionData? institution;
  final InstitutionStats stats;

  const LembagaProfileData({
    required this.exists,
    required this.isComplete,
    required this.user,
    this.institution,
    required this.stats,
  });

  factory LembagaProfileData.fromJson(Map<String, dynamic> json) {
    final rawInst = json['institution'];
    return LembagaProfileData(
      exists: json['exists'] == true,
      isComplete: json['is_complete'] == true,
      user: AuthUser.fromJson(Map<String, dynamic>.from(json['user'] as Map)),
      institution: rawInst is Map
          ? InstitutionData.fromJson(Map<String, dynamic>.from(rawInst))
          : null,
      stats: InstitutionStats.fromJson(
        json['stats'] is Map
            ? Map<String, dynamic>.from(json['stats'] as Map)
            : const {},
      ),
    );
  }
}

class ProfileOverview {
  final PersonalProfileData? personal;
  final LembagaProfileData? lembaga;

  const ProfileOverview.personal(PersonalProfileData data)
    : personal = data,
      lembaga = null;

  const ProfileOverview.lembaga(LembagaProfileData data)
    : personal = null,
      lembaga = data;

  bool get isLembaga => lembaga != null;
}
