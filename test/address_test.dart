import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:sayangin_mobile/profile/models.dart';
import 'package:sayangin_mobile/profile/profile_api.dart';
import 'package:sayangin_mobile/profile/screens/address_form_page.dart';
import 'package:sayangin_mobile/profile/screens/address_list_page.dart';

class _FakeAddressApi extends ProfileApi {
  List<UserAddress> addresses;
  String? lastFilterLabel;
  String? lastFilterQuery;
  Map<String, dynamic>? lastAdded;
  int? lastSetPrimaryId;
  int? lastDeletedId;

  _FakeAddressApi(super.request, this.addresses);

  @override
  Future<List<UserAddress>> fetchAddresses({
    String label = '',
    String query = '',
  }) async {
    lastFilterLabel = label;
    lastFilterQuery = query;
    return addresses.where((a) {
      if (label.isNotEmpty && a.label != label) return false;
      if (query.isNotEmpty &&
          !a.formattedAddress.toLowerCase().contains(query.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Future<DestinationSearchResult> searchDestinations(
    String query, {
    int limit = 12,
  }) async {
    return const DestinationSearchResult(
      source: 'rajaongkir',
      results: [
        RajaOngkirDestination(
          destinationId: '17549',
          rajaongkirCityId: '115',
          label: 'Beji, Beji, Depok, Jawa Barat (16421)',
          subdistrict: 'Beji',
          district: 'Beji',
          city: 'Depok',
          province: 'Jawa Barat',
          postalCode: '16421',
          source: 'rajaongkir',
        ),
      ],
    );
  }

  @override
  Future<UserAddress> addAddress({
    required String label,
    required String recipientName,
    required String phoneNumber,
    required String address,
    required String city,
    String province = '',
    String district = '',
    String subdistrict = '',
    String rajaongkirDestinationId = '',
    String postalCode = '',
    bool isPrimary = false,
  }) async {
    lastAdded = {
      'label': label,
      'recipient_name': recipientName,
      'phone_number': phoneNumber,
      'address': address,
      'city': city,
      'province': province,
      'district': district,
      'subdistrict': subdistrict,
      'rajaongkir_destination_id': rajaongkirDestinationId,
      'postal_code': postalCode,
      'is_primary': isPrimary,
    };
    return UserAddress(
      id: 99,
      label: label,
      labelDisplay: addressLabelOptions[label] ?? label,
      recipientName: recipientName,
      phoneNumber: phoneNumber,
      address: address,
      subdistrict: subdistrict,
      district: district,
      city: city,
      province: province,
      postalCode: postalCode,
      rajaongkirCityId: '115',
      rajaongkirDestinationId: rajaongkirDestinationId,
      isPrimary: isPrimary,
      formattedAddress: '$address, $city $postalCode',
    );
  }

  @override
  Future<UserAddress> setPrimaryAddress(int addressId) async {
    lastSetPrimaryId = addressId;
    addresses = [
      for (final a in addresses)
        UserAddress(
          id: a.id,
          label: a.label,
          labelDisplay: a.labelDisplay,
          recipientName: a.recipientName,
          phoneNumber: a.phoneNumber,
          address: a.address,
          subdistrict: a.subdistrict,
          district: a.district,
          city: a.city,
          province: a.province,
          postalCode: a.postalCode,
          rajaongkirCityId: a.rajaongkirCityId,
          rajaongkirDestinationId: a.rajaongkirDestinationId,
          isPrimary: a.id == addressId,
          formattedAddress: a.formattedAddress,
        ),
    ];
    return addresses.firstWhere((a) => a.id == addressId);
  }

  @override
  Future<void> deleteAddress(int addressId) async {
    lastDeletedId = addressId;
    addresses = addresses.where((a) => a.id != addressId).toList();
  }
}

final _sampleAddresses = [
  const UserAddress(
    id: 1,
    label: 'RUMAH',
    labelDisplay: 'Rumah',
    recipientName: 'Nadia Rahma',
    phoneNumber: '08123456789',
    address: 'Jl. Margonda No. 1',
    subdistrict: 'Beji',
    district: 'Beji',
    city: 'Depok',
    province: 'Jawa Barat',
    postalCode: '16424',
    rajaongkirCityId: '115',
    rajaongkirDestinationId: '17549',
    isPrimary: true,
    formattedAddress: 'Jl. Margonda No. 1, Beji, Depok 16424',
  ),
  const UserAddress(
    id: 2,
    label: 'KANTOR',
    labelDisplay: 'Kantor',
    recipientName: 'Nadia Rahma',
    phoneNumber: '08123456789',
    address: 'Jl. Sudirman Kav. 10',
    subdistrict: '',
    district: 'Setiabudi',
    city: 'Jakarta Selatan',
    province: 'DKI Jakarta',
    postalCode: '12920',
    rajaongkirCityId: '153',
    rajaongkirDestinationId: '',
    isPrimary: false,
    formattedAddress: 'Jl. Sudirman Kav. 10, Setiabudi, Jakarta Selatan 12920',
  ),
];

void main() {
  test('DestinationSearchResult.fromJson mem-parse hasil RajaOngkir', () {
    final res = DestinationSearchResult.fromJson({
      'status': 'ok',
      'source': 'rajaongkir',
      'results': [
        {
          'destination_id': '17549',
          'rajaongkir_city_id': '115',
          'label': 'Beji, Beji, Depok, Jawa Barat (16421)',
          'subdistrict': 'Beji',
          'district': 'Beji',
          'city': 'Depok',
          'province': 'Jawa Barat',
          'postal_code': '16421',
          'source': 'rajaongkir',
        },
      ],
    });

    expect(res.source, 'rajaongkir');
    expect(res.results, hasLength(1));
    expect(res.results.first.city, 'Depok');
    expect(res.results.first.destinationId, '17549');
  });

  testWidgets('AddressFormPage mencari RajaOngkir dan menyimpan alamat baru', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final request = CookieRequest();
    final api = _FakeAddressApi(request, []);

    await tester.pumpWidget(
      Provider<CookieRequest>.value(
        value: request,
        child: MaterialApp(home: AddressFormPage(api: api)),
      ),
    );

    // Pilih label Kantor & isi alamat
    await tester.tap(find.widgetWithText(ChoiceChip, 'Kantor'));
    await tester.enterText(find.byType(TextFormField).at(0), 'Nadia');
    await tester.enterText(find.byType(TextFormField).at(1), '08123');
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'Jl. Kukusan No. 9',
    );

    // Cari RajaOngkir (debounced 350ms)
    await tester.enterText(find.byType(TextField).at(3), 'Beji');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('Beji, Beji, Depok, Jawa Barat (16421)'), findsOneWidget);
    await tester.tap(find.text('Beji, Beji, Depok, Jawa Barat (16421)'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Simpan alamat'));
    await tester.pumpAndSettle();

    expect(api.lastAdded?['label'], 'KANTOR');
    expect(api.lastAdded?['address'], 'Jl. Kukusan No. 9');
    expect(api.lastAdded?['city'], 'Depok');
    expect(api.lastAdded?['postal_code'], '16421');
    expect(api.lastAdded?['district'], 'Beji');
    expect(api.lastAdded?['rajaongkir_destination_id'], '17549');
  });

  testWidgets('AddressListPage mendukung filter label, set utama, dan hapus', (
    tester,
  ) async {
    final request = CookieRequest();
    final api = _FakeAddressApi(request, List.of(_sampleAddresses));

    await tester.pumpWidget(
      Provider<CookieRequest>.value(
        value: request,
        child: MaterialApp(home: AddressListPage(api: api)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Jl. Margonda No. 1, Beji, Depok 16424'), findsOneWidget);
    expect(
      find.text('Jl. Sudirman Kav. 10, Setiabudi, Jakarta Selatan 12920'),
      findsOneWidget,
    );

    // Filter label Kantor
    await tester.tap(find.widgetWithText(ChoiceChip, 'Kantor'));
    await tester.pumpAndSettle();
    expect(api.lastFilterLabel, 'KANTOR');
    expect(find.text('Jl. Margonda No. 1, Beji, Depok 16424'), findsNothing);
    expect(
      find.text('Jl. Sudirman Kav. 10, Setiabudi, Jakarta Selatan 12920'),
      findsOneWidget,
    );

    // Set utama pada alamat Kantor
    await tester.tap(find.widgetWithText(TextButton, 'Jadikan utama'));
    await tester.pumpAndSettle();
    expect(api.lastSetPrimaryId, 2);

    // Hapus alamat Kantor dengan konfirmasi
    await tester.tap(find.widgetWithText(TextButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus alamat?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Hapus').last);
    await tester.pumpAndSettle();
    expect(api.lastDeletedId, 2);
  });
}
