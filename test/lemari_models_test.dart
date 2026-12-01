import 'package:flutter_test/flutter_test.dart';
import 'package:sayangin_mobile/lemari/models.dart';

// Memastikan JSON dari /lemari/api/... (lemari/api.py di repo web) bisa dibaca model Lemari.
// Bentuk JSON di sini disalin dari respons asli API.
const itemJson = {
  'id': 1, 'name': 'Kemeja linen', 'category': 'atasan', 'category_label': 'Atasan', 'size': 'M',
  'last_used': '3–6 bulan lalu', 'color': 'Putih', 'purchased_at': '', 'notes': '',
  'reminder_enabled': true, 'photo_url': null, 'status': null, 'created_at': '2026-12-01T16:37:05.734337Z',
};

void main() {
  test('WardrobeItem.fromJson', () {
    final item = WardrobeItem.fromJson(itemJson);
    expect(item.categoryLabel, 'Atasan');
    expect(item.reminderEnabled, true);
    expect(item.photoUrl, isNull);
    expect(item.status, isNull);
    expect(item.createdAt.toUtc().year, 2026);
  });

  test('WardrobeItem.fromJson dengan status dan foto', () {
    final item = WardrobeItem.fromJson({
      ...itemJson,
      'photo_url': 'http://testserver/lemari/foto/1/',
      'status': {'jenis': 'dijual', 'label': 'Terjual'},
    });
    expect(item.photoUrl, 'http://testserver/lemari/foto/1/');
    expect(item.status!.kind, 'dijual');
    expect(item.status!.label, 'Terjual');
  });

  test('LemariSummary.fromJson', () {
    final summary = LemariSummary.fromJson({
      'total': 1,
      'dijual': 0,
      'didonasikan': 0,
      'reminders': [itemJson],
      'pilihan': {
        'kategori': [
          {'value': 'atasan', 'label': 'Atasan'},
          {'value': 'luaran', 'label': 'Luaran'},
        ],
        'terakhir_dipakai': ['Kurang dari 1 bulan', '1–3 bulan lalu', '3–6 bulan lalu', 'Lebih dari 6 bulan', 'Lupa'],
      },
    });
    expect(summary.total, 1);
    expect(summary.reminders.single.name, 'Kemeja linen');
    expect(summary.categories['luaran'], 'Luaran');
    expect(summary.lastUsedOptions.last, 'Lupa');
  });
}
