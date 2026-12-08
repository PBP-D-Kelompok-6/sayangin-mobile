import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import 'package:sayangin_mobile/impact/impact_api.dart';
import 'package:sayangin_mobile/impact/models.dart';
import 'package:sayangin_mobile/impact/screens/challenge_form_page.dart';
import 'package:sayangin_mobile/impact/screens/challenge_list_page.dart';
import 'package:sayangin_mobile/impact/screens/impact_dashboard_page.dart';
import 'package:sayangin_mobile/impact/screens/leaderboard_page.dart';

class _FakeCookieRequest extends CookieRequest {
  final Future<dynamic> Function(String url) onGet;

  _FakeCookieRequest({
    bool isLoggedIn = false,
    Map<String, dynamic>? userData,
    required this.onGet,
  }) {
    loggedIn = isLoggedIn;
    if (userData != null) jsonData = userData;
  }

  @override
  Future<dynamic> get(String url) => onGet(url);
}

class _FakeHttpClient extends http.BaseClient {
  final Future<http.Response> Function(http.BaseRequest request) handler;

  _FakeHttpClient(this.handler);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final res = await handler(request);
    return http.StreamedResponse(
      Stream<List<int>>.fromIterable([res.bodyBytes]),
      res.statusCode,
      headers: res.headers,
      request: request,
    );
  }
}

Widget _wrapWithCookie(CookieRequest request, Widget child) {
  return Provider<CookieRequest>.value(
    value: request,
    child: MaterialApp(home: child),
  );
}

Map<String, dynamic> _sampleDashboardJson({String period = 'bulan'}) => {
  'period': period,
  'points': period == 'semua' ? 84 : 42,
  'stats': [
    {'key': 'terjual', 'label': 'Barang terjual', 'value': 0, 'points': 10},
    {'key': 'dibeli', 'label': 'Beli preloved', 'value': 2, 'points': 5},
    {'key': 'donasi', 'label': 'Donasi diterima', 'value': 1, 'points': 20},
    {'key': 'lemari', 'label': 'Barang di lemari', 'value': 6, 'points': 2},
  ],
  'badges': [
    {
      'name': 'Sayangin Starter',
      'rule': 'Catat 1 barang di lemari',
      'image': 'http://localhost/static/img/lencana-lemari.jpg',
      'earned': true,
      'percent': 100,
    },
    {
      'name': 'Second Life',
      'rule': 'Jual 1 barang preloved',
      'image': 'http://localhost/static/img/lencana-penyelamat.jpg',
      'earned': false,
      'percent': 0,
    },
  ],
  'earned_count': 1,
  'leaderboard': [
    {'rank': 1, 'user_id': 2, 'username': 'ira2', 'points': 120},
    {'rank': 2, 'user_id': 3, 'username': 'zaki2', 'points': 60},
    {'rank': 3, 'user_id': 7, 'username': 'rania', 'points': 42},
  ],
  'my_rank': {'rank': 3, 'user_id': 7, 'username': 'rania', 'points': 42},
  'next_step': {
    'id': 1,
    'title': 'Catat 8 barang di lemari',
    'kind': 'lemari',
    'kind_label': 'Barang dicatat di lemari',
    'target': 8,
    'start_date': '2026-11-20',
    'end_date': '2026-12-10',
    'is_running': true,
    'done': 6,
    'percent': 75,
    'remaining': 2,
  },
  'challenges': [
    {
      'id': 1,
      'title': 'Catat 8 barang di lemari',
      'kind': 'lemari',
      'kind_label': 'Barang dicatat di lemari',
      'target': 8,
      'start_date': '2026-11-20',
      'end_date': '2026-12-10',
      'is_running': true,
      'done': 6,
      'percent': 75,
      'remaining': 2,
    },
  ],
  'challenge_total': 5,
};

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets(
    'Tamu yang membuka Dampak langsung melihat papan peringkat dan ajakan masuk',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var loginTapped = false;
      final requestedUrls = <String>[];
      final req = _FakeCookieRequest(
        isLoggedIn: false,
        onGet: (url) async {
          requestedUrls.add(url);
          return {
            'period': 'bulan',
            'leaderboard': [
              {'rank': 1, 'username': 'r***a', 'points': 20},
            ],
            'my_rank': null,
            'points_info': [
              {'label': 'Donasi diterima', 'points': 20},
            ],
          };
        },
      );

      await tester.pumpWidget(
        _wrapWithCookie(
          req,
          ImpactDashboardPage(onLoginRequested: () => loginTapped = true),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('@r***a'), findsOneWidget);
      expect(find.text('Mau tahu '), findsNothing); // judul dipecah TextSpan
      expect(find.text('Masuk untuk lihat posisimu'), findsOneWidget);
      expect(
        requestedUrls.any((u) => u.contains('/dampak/api/dashboard/')),
        isFalse,
      );

      await tester.tap(find.text('Masuk untuk lihat posisimu'));
      expect(loginTapped, isTrue);
    },
  );

  testWidgets(
    'Akun lembaga dari respons /api/auth/login/ diblokir dan bisa membuka papan peringkat',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final requestedUrls = <String>[];
      final req = _FakeCookieRequest(
        isLoggedIn: true,
        userData: {
          'status': 'ok',
          'user': {'username': 'panti_harapan', 'role': 'LEMBAGA'},
        },
        onGet: (url) async {
          requestedUrls.add(url);
          return {
            'period': 'bulan',
            'leaderboard': [
              {'rank': 1, 'username': 'rania', 'points': 42, 'is_me': false},
            ],
            'my_rank': null,
            'points_info': [
              {'label': 'Donasi diterima', 'points': 20},
            ],
          };
        },
      );

      await tester.pumpWidget(
        _wrapWithCookie(req, const ImpactDashboardPage()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Khusus Akun Personal'), findsOneWidget);
      expect(find.text('Lihat papan peringkat'), findsOneWidget);
      expect(
        requestedUrls.any((u) => u.contains('/dampak/api/dashboard/')),
        isFalse,
      );

      await tester.tap(find.text('Lihat papan peringkat'));
      await tester.pumpAndSettle();

      expect(find.text('@rania'), findsOneWidget);
      expect(find.text('Masuk untuk lihat posisimu'), findsNothing);
      expect(
        requestedUrls.any((u) => u.contains('/dampak/api/dashboard/')),
        isFalse,
      );
    },
  );

  testWidgets(
    'ImpactDashboardPage menampilkan poin, peringkat, tantangan, dan lencana',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final req = _FakeCookieRequest(
        isLoggedIn: true,
        userData: {'username': 'rania'},
        onGet: (url) async {
          final period = url.contains('periode=semua') ? 'semua' : 'bulan';
          return _sampleDashboardJson(period: period);
        },
      );

      await tester.pumpWidget(
        _wrapWithCookie(req, const ImpactDashboardPage()),
      );
      await tester.pumpAndSettle();

      expect(find.text('DAMPAK · @RANIA'), findsOneWidget);
      expect(find.text('42'), findsOneWidget);
      expect(find.text('Kamu #3'), findsOneWidget);
      expect(find.text('@rania (kamu)'), findsOneWidget);

      await tester.tap(find.text('Sepanjang waktu'));
      await tester.pumpAndSettle();
      expect(find.text('84'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Diraih'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Diraih'), findsOneWidget);
      expect(find.text('Sayangin Starter'), findsOneWidget);
    },
  );

  testWidgets(
    'LeaderboardPage menampilkan ajakan login tamu dan tombol pindah periode saat kosong',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var loginTapped = false;
      final req = _FakeCookieRequest(
        isLoggedIn: false,
        onGet: (url) async {
          if (url.contains('periode=semua')) {
            return {
              'period': 'semua',
              'leaderboard': [
                {'rank': 1, 'username': 'r***a', 'points': 20},
              ],
              'my_rank': null,
              'points_info': [
                {'label': 'Donasi diterima', 'points': 20},
              ],
            };
          }
          return {
            'period': 'bulan',
            'leaderboard': [],
            'my_rank': null,
            'points_info': [],
          };
        },
      );

      await tester.pumpWidget(
        _wrapWithCookie(
          req,
          LeaderboardPage(onLoginRequested: () => loginTapped = true),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lihat sepanjang waktu'), findsOneWidget);
      expect(find.text('Masuk untuk lihat posisimu'), findsOneWidget);

      await tester.tap(find.text('Lihat sepanjang waktu'));
      await tester.pumpAndSettle();
      expect(find.text('@r***a'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Masuk untuk lihat posisimu'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Masuk untuk lihat posisimu'));
      expect(loginTapped, isTrue);
    },
  );

  testWidgets(
    'ChallengeListPage menampilkan filter, empty state filter, dan dialog hapus',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final req = _FakeCookieRequest(
        isLoggedIn: true,
        onGet: (url) async {
          if (url.contains('status=berakhir')) return [];
          return [
            {
              'id': 1,
              'title': 'Jual 3 barang minggu ini',
              'kind': 'terjual',
              'kind_label': 'Barang preloved terjual',
              'target': 3,
              'start_date': '2026-11-20',
              'end_date': '2026-12-10',
              'is_running': true,
              'done': 1,
              'percent': 33,
              'remaining': 2,
            },
          ];
        },
      );

      await tester.pumpWidget(_wrapWithCookie(req, const ChallengeListPage()));
      await tester.pumpAndSettle();

      expect(find.text('Jual 3 barang minggu ini'), findsOneWidget);
      expect(find.text('Ubah'), findsOneWidget);
      expect(find.text('Hapus'), findsOneWidget);

      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(find.text('Ya, hapus'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Semua status'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sudah berakhir').last);
      await tester.pumpAndSettle();

      expect(find.text('Hapus filter'), findsOneWidget);
      await tester.tap(find.text('Hapus filter'));
      await tester.pumpAndSettle();
      expect(find.text('Jual 3 barang minggu ini'), findsOneWidget);
    },
  );

  testWidgets(
    'ChallengeFormPage memvalidasi field wajib dan tombol Batal menutup form',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final req = _FakeCookieRequest(isLoggedIn: true, onGet: (_) async => {});
      await tester.pumpWidget(
        _wrapWithCookie(
          req,
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ChallengeFormPage()),
              ),
              child: const Text('Buka form'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Buka form'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Simpan'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Simpan'));
      await tester.pump();
      expect(find.text('Judul wajib diisi.'), findsOneWidget);
      expect(find.text('Pilih jenis aksi.'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Batal'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.text('Buka form'), findsOneWidget);
    },
  );

  test('ImpactApi menangani respons CRUD dan validasi fieldErrors', () async {
    final req = _FakeCookieRequest(isLoggedIn: true, onGet: (_) async => {});
    final client = _FakeHttpClient((request) async {
      if (request.method == 'POST') {
        return http.Response(
          jsonEncode({
            'target': ['Target minimal 1.'],
          }),
          400,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.method == 'PATCH') {
        return http.Response(
          jsonEncode({
            'id': 1,
            'title': 'Target baru',
            'kind': 'donasi',
            'kind_label': 'Donasi diterima lembaga',
            'target': 5,
            'start_date': '2026-11-20',
            'end_date': '2026-12-10',
            'is_running': true,
            'done': 1,
            'percent': 20,
            'remaining': 4,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('', 204);
    });

    final api = ImpactApi(req, client: client);
    await expectLater(
      api.createChallenge({'target': 0}),
      throwsA(
        isA<ImpactApiException>().having(
          (e) => e.fieldErrors['target'],
          'target',
          ['Target minimal 1.'],
        ),
      ),
    );

    final updated = await api.updateChallenge(1, {'target': 5});
    expect(updated, isA<Challenge>());
    expect(updated.target, 5);

    await api.deleteChallenge(1);
  });
}
