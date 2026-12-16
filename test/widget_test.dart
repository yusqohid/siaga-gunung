import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:siaga_gunung/core/router/app_router.dart';
import 'package:siaga_gunung/main.dart';
import 'package:siaga_gunung/core/constants/api_constants.dart';
import 'package:siaga_gunung/core/utils/date_formatter.dart';
import 'package:siaga_gunung/features/volcano/data/models/volcano_model.dart';
import 'package:siaga_gunung/features/volcano/providers/volcano_providers.dart';
import 'package:siaga_gunung/features/volcano/providers/status_alert_provider.dart';
import 'package:siaga_gunung/features/map/data/volcano_coordinates.dart';
import 'package:siaga_gunung/features/map/services/location_service.dart';
import 'package:siaga_gunung/features/education/data/education_data.dart';
import 'package:siaga_gunung/features/education/data/education_models.dart';
import 'package:siaga_gunung/features/education/providers/education_providers.dart';
import 'package:siaga_gunung/features/checklist/data/checklist_data.dart';
import 'package:siaga_gunung/shared/widgets/nav_icon.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siaga_gunung/features/volcano/data/repositories/volcano_repository.dart';

void main() {
  setUpAll(() async {
    // Inisialisasi locale id agar DateFormat berjalan tanpa error
    await initializeDateFormatting('id', null);
  });

  testWidgets('SiagaGunungApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          volcanoListProvider.overrideWith(
            (ref) => VolcanoListNotifier(_HomeVolcanoRepository()),
          ),
        ],
        child: const SiagaGunungApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify home header is rendered
    expect(find.text('Gunung Api'), findsOneWidget);
    expect(find.text('Pantauan hari ini,'), findsOneWidget);

    // Verify bottom navigation: selected item shows its label, others are icons
    expect(find.text('BERANDA'), findsOneWidget);
    expect(find.byType(NavGlyphIcon), findsNWidgets(5));
    expect(find.byTooltip('Peta'), findsOneWidget);
    expect(find.byTooltip('Gunung'), findsOneWidget);
    expect(find.byTooltip('Edukasi'), findsOneWidget);
    expect(find.byTooltip('Menu Beranda'), findsOneWidget);
    expect(find.byTooltip('Mode Gelap'), findsNothing);
    await tester.tap(find.byTooltip('Menu Beranda'));
    await tester.pumpAndSettle();
    expect(find.text('Mode Gelap'), findsOneWidget);
    expect(find.text('Segarkan Data'), findsOneWidget);
    expect(find.text('Tentang Aplikasi'), findsOneWidget);
    await tester.tap(find.text('Segarkan Data'));
    await tester.pumpAndSettle();
    expect(find.text('Data PVMBG diperbarui.'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 4));
    await tester.tap(find.byTooltip('Menu Beranda'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mode Gelap'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Menu Beranda'), findsOneWidget);
    await tester.tap(find.byTooltip('Menu Beranda'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tentang Aplikasi'));
    await tester.pumpAndSettle();
    expect(find.text('Tentang & Sumber Data'), findsOneWidget);
  });
  testWidgets('desktop shell shows rail and routes all destinations', (tester) async {
    appRouter.go('/');
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          volcanoListProvider.overrideWith(
            (ref) => VolcanoListNotifier(_HomeVolcanoRepository()),
          ),
        ],
        child: const SiagaGunungApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Peta'), findsOneWidget);
    expect(find.text('Gunung'), findsOneWidget);
    expect(find.text('Edukasi'), findsOneWidget);
    expect(find.text('Checklist'), findsOneWidget);
    expect(find.text('Guncang!'), findsOneWidget);
    expect(find.text('BERANDA'), findsNothing);

    for (final destination in ['Peta', 'Gunung', 'Edukasi', 'Checklist', 'Beranda']) {
      await tester.tap(find.text(destination));
      await tester.pumpAndSettle();
      expect(find.text(destination), findsOneWidget);
    }
  });

  testWidgets('mobile shell keeps bottom navigation without desktop rail', (tester) async {
    appRouter.go('/');
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          volcanoListProvider.overrideWith(
            (ref) => VolcanoListNotifier(_HomeVolcanoRepository()),
          ),
        ],
        child: const SiagaGunungApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavGlyphIcon), findsNWidgets(5));
    expect(find.byTooltip('Menu Beranda'), findsOneWidget);
  });


  test('ActivityLevel enum sorting, labels, and unknown level rejection test', () {
    expect(ActivityLevel.levelIV.label, 'Awas');
    expect(ActivityLevel.levelIII.label, 'Siaga');
    expect(ActivityLevel.levelII.label, 'Waspada');
    expect(ActivityLevel.levelI.label, 'Normal');

    expect(ActivityLevel.levelIV.sortOrder, 0);
    expect(ActivityLevel.levelIII.sortOrder, 1);
    expect(ActivityLevel.levelII.sortOrder, 2);
    expect(ActivityLevel.levelI.sortOrder, 3);

    // PRD §9.3: Unknown activity level must NOT silently map to Normal
    expect(() => ActivityLevel.fromString('UNKNOWN_LEVEL'), throwsA(isA<FormatException>()));
    expect(() => ActivityLevel.fromString(null), throwsA(isA<FormatException>()));
  });

  test('DateFormatter formatting test (WIB & Locale ID verification)', () {
    final utcTime = DateTime.utc(2026, 10, 25, 5, 0); // 05:00 UTC = 12:00 WIB
    final formatted = DateFormatter.formatDateTime(utcTime);

    // Must not crash, must contain formatted Indonesian month and WIB
    expect(formatted, contains('Okt'));
    expect(formatted, contains('2026'));
    expect(formatted, contains('12:00'));
    expect(formatted, contains('WIB'));

    expect(DateFormatter.formatRelativeTime(DateTime.now()), 'Baru saja');
    expect(DateFormatter.formatRelativeTime(null), 'Tidak tersedia');
  });

  test('VolcanoDetail model parsing includes imageUrl & otherDescription', () {
    final json = {
      'id': 'merapi',
      'name': 'Merapi',
      'activity_level': 'III',
      'level_label': 'Siaga',
      'location': 'DIY',
      'source_url': 'https://magma.esdm.go.id/report/1',
      'report_period': 'periode 00:00-24:00 WIB',
      'report_time_available': true,
      'author': 'Yulianto',
      'image_url': 'https://magma.esdm.go.id/img/merapi.jpg',
      'visual_observation': 'Asap kawah putih',
      'climatology': 'Cerah',
      'seismic_observation': '64 kali guguran',
      'recommendation': 'Radius 5 km aman',
      'other_description': 'Kondisi kubah stabil',
      'fetched_at': '2026-10-25T05:00:00Z',
    };

    final detail = VolcanoDetail.fromJson(json);
    expect(detail.id, 'merapi');
    expect(detail.imageUrl, 'https://magma.esdm.go.id/img/merapi.jpg');
    expect(detail.otherDescription, 'Kondisi kubah stabil');
    expect(detail.activityLevel, ActivityLevel.levelIII);
  });

  test('ApiConstants defaultBaseUrl returns valid non-empty URL', () {
    expect(ApiConstants.defaultBaseUrl, isNotEmpty);
    expect(ApiConstants.defaultBaseUrl, startsWith('http'));
  });

  test('EducationData minimum required topics test', () {
    expect(EducationData.topics.length, greaterThanOrEqualTo(5));
    final topicIds = EducationData.topics.map((t) => t.id).toSet();
    expect(topicIds.contains('ed-01'), true);
    expect(topicIds.contains('ed-02'), true);
    expect(topicIds.contains('ed-03'), true);
    expect(topicIds.contains('ed-07'), true);
  });

  test('Education lesson structure stays micro-sized', () {
    for (final topic in EducationData.topics) {
      expect(topic.steps.length, greaterThanOrEqualTo(4), reason: topic.id);
      expect(topic.steps.first.kind, StepKind.hook, reason: topic.id);
      expect(topic.officialSource, isNotEmpty, reason: topic.id);

      for (final step in topic.steps) {
        expect(step.body.length, lessThanOrEqualTo(320), reason: topic.id);
        expect(step.body.trim(), isNotEmpty, reason: topic.id);
        if (step.kind == StepKind.reveal) {
          expect(step.reveals.length, greaterThanOrEqualTo(2), reason: topic.id);
        }
        if (step.kind == StepKind.action) {
          expect(step.actions.length, greaterThanOrEqualTo(2), reason: topic.id);
        }
      }
    }
  });

  test('Education quiz structure is valid for every topic', () {
    for (final topic in EducationData.topics) {
      expect(topic.quiz.length, 3, reason: topic.id);

      for (final question in topic.quiz) {
        final reason = '${topic.id}: ${question.question}';
        expect(question.options.length, 4, reason: reason);
        expect(question.correctIndex, inInclusiveRange(0, 3), reason: reason);
        expect(question.explanation.trim(), isNotEmpty, reason: reason);
        expect(question.correctOption, question.options[question.correctIndex],
            reason: reason);
        expect(
          question.options.toSet().length,
          question.options.length,
          reason: 'opsi duplikat — $reason',
        );
      }

      final answers = topic.quiz.map((q) => q.correctIndex).toSet();
      expect(answers.length, greaterThan(1),
          reason: '${topic.id}: jawaban benar tidak boleh selalu sama');
    }
  });

  test('EducationProgressNotifier marks completion idempotently', () async {
    SharedPreferences.setMockInitialValues({});
    final notifier = EducationProgressNotifier();
    await Future<void>.delayed(Duration.zero);

    expect(notifier.state.completed, 0);
    expect(notifier.state.nextTopic?.id, 'ed-01');

    await notifier.markCompleted('ed-01');
    await notifier.markCompleted('ed-01');
    expect(notifier.state.completedTopicIds, {'ed-01'});
    expect(notifier.state.completed, 1);
    expect(notifier.state.nextTopic?.id, 'ed-02');

    await notifier.reset();
    expect(notifier.state.completed, 0);
  });

  test('EducationProgressNotifier keeps the best quiz score', () async {
    SharedPreferences.setMockInitialValues({});
    final notifier = EducationProgressNotifier();
    await Future<void>.delayed(Duration.zero);

    expect(notifier.state.bestScore('ed-01'), isNull);

    await notifier.saveQuizScore('ed-01', 3);
    expect(notifier.state.bestScore('ed-01'), 3);

    await notifier.saveQuizScore('ed-01', 1);
    expect(notifier.state.bestScore('ed-01'), 3,
        reason: 'skor lebih rendah tidak boleh menurunkan rekor');

    await notifier.saveQuizScore('ed-02', 2);
    expect(notifier.state.bestScore('ed-01'), 3);
    expect(notifier.state.bestScore('ed-02'), 2);

    await notifier.reset();
    expect(notifier.state.bestScore('ed-01'), isNull);
  });

  test('EducationProgress restores completion and scores from storage', () async {
    SharedPreferences.setMockInitialValues({
      'siaga_gunung_education_progress':
          '{"completed":["ed-01","ed-99"],"scores":{"ed-01":2,"ed-98":3}}',
    });

    final notifier = EducationProgressNotifier();
    await Future<void>.delayed(Duration.zero);

    expect(notifier.state.completedTopicIds, {'ed-01'},
        reason: 'id tidak dikenal harus diabaikan');
    expect(notifier.state.bestScore('ed-01'), 2);
    expect(notifier.state.bestScore('ed-98'), isNull);
  });

  test('ChecklistData default items test', () {
    expect(ChecklistData.defaultItems.length, greaterThanOrEqualTo(9));
    final categories = ChecklistData.defaultItems.map((i) => i.category).toSet();
    expect(categories.contains('Dokumen Penting'), true);
    expect(categories.contains('Pelindung Diri'), true);
    expect(categories.contains('Logistik'), true);
  });

  test('VolcanoRegion mapping and region getter test', () {
    expect(VolcanoRegion.fromLocation('Lampung'), VolcanoRegion.sumatera);
    expect(VolcanoRegion.fromLocation('Sumatera Barat'), VolcanoRegion.sumatera);
    expect(VolcanoRegion.fromLocation('Aceh'), VolcanoRegion.sumatera);
    expect(VolcanoRegion.fromLocation('Jawa Timur'), VolcanoRegion.jawa);
    expect(VolcanoRegion.fromLocation('Daerah Istimewa Yogyakarta dan Jawa Tengah'), VolcanoRegion.jawa);
    expect(VolcanoRegion.fromLocation('Nusa Tenggara Timur'), VolcanoRegion.baliNusaTenggara);
    expect(VolcanoRegion.fromLocation('Bali'), VolcanoRegion.baliNusaTenggara);
    expect(VolcanoRegion.fromLocation('Sulawesi Utara'), VolcanoRegion.sulawesi);
    expect(VolcanoRegion.fromLocation('Maluku Utara'), VolcanoRegion.maluku);
    expect(VolcanoRegion.fromLocation(null), VolcanoRegion.all);

    final summary = VolcanoSummary(
      id: 'merapi',
      name: 'Merapi',
      activityLevel: ActivityLevel.levelIII,
      levelLabel: 'Siaga',
      location: 'Jawa Tengah',
      fetchedAt: DateTime.now(),
    );
    expect(summary.region, VolcanoRegion.jawa);
  });

  test('FavoriteVolcanoesNotifier toggle and persistence logic test', () async {
    final notifier = FavoriteVolcanoesNotifier();
    expect(notifier.isFavorite('merapi'), false);

    await notifier.toggleFavorite('merapi');
    expect(notifier.isFavorite('merapi'), true);
    expect(notifier.state.contains('merapi'), true);

    await notifier.toggleFavorite('merapi');
    expect(notifier.isFavorite('merapi'), false);
    expect(notifier.state.contains('merapi'), false);
  });

  test('VolcanoCoordinatesData coverage and fallback test', () {
    expect(VolcanoCoordinatesData.allCoordinates.length, 69);

    for (final entry in VolcanoCoordinatesData.allCoordinates.entries) {
      final coord = entry.value;
      // Coordinates must fall within Indonesia geographic bounding box
      expect(coord.latitude, inInclusiveRange(-12.0, 7.0));
      expect(coord.longitude, inInclusiveRange(94.0, 142.0));
    }

    // Direct match
    final merapi = VolcanoCoordinatesData.getCoordinate('Merapi');
    expect(merapi.latitude, closeTo(-7.54, 0.05));
    expect(merapi.longitude, closeTo(110.446, 0.05));

    // Fallback match for unknown volcano
    final unknown = VolcanoCoordinatesData.getCoordinate('Gunung Misterius', location: 'Jawa Timur');
    expect(unknown.name, 'Gunung Misterius');
    expect(unknown.latitude, closeTo(-7.5, 2.0));
  });

  test('StatusAlert escalation detection test', () {
    final alertEscalated = StatusAlert(
      volcanoId: 'merapi',
      volcanoName: 'Merapi',
      previousLevel: ActivityLevel.levelII,
      currentLevel: ActivityLevel.levelIII,
      detectedAt: DateTime.now(),
    );
    expect(alertEscalated.isEscalated, true);

    final alertDeescalated = StatusAlert(
      volcanoId: 'merapi',
      volcanoName: 'Merapi',
      previousLevel: ActivityLevel.levelIII,
      currentLevel: ActivityLevel.levelII,
      detectedAt: DateTime.now(),
    );
    expect(alertDeescalated.isEscalated, false);
  });

  test('NearbyVolcano distance formatting test', () {
    final v = VolcanoSummary(
      id: 'merapi',
      name: 'Merapi',
      activityLevel: ActivityLevel.levelIII,
      levelLabel: 'Siaga',
      fetchedAt: DateTime.now(),
    );
    final coord = VolcanoCoordinatesData.getCoordinate('Merapi');

    final nearbyShort = NearbyVolcano(volcano: v, coordinate: coord, distanceKm: 0.65);
    expect(nearbyShort.formattedDistance, '650 m');

    final nearbyLong = NearbyVolcano(volcano: v, coordinate: coord, distanceKm: 24.84);
    expect(nearbyLong.formattedDistance, '24.8 km');
  });
}

class _HomeVolcanoRepository extends VolcanoRepository {
  @override
  Future<VolcanoListResponse> getVolcanoList({
    ActivityLevel? level,
    String? search,
    bool forceRefresh = false,
  }) async {
    final now = DateTime.utc(2026, 12, 2);
    final volcanoes = [
      for (var i = 0; i < 3; i++)
        VolcanoSummary(
          id: 'volcano-$i',
          name: 'Gunung $i',
          activityLevel: ActivityLevel.levelI,
          levelLabel: 'Normal',
          location: 'Jawa',
          fetchedAt: now,
        ),
    ];
    return VolcanoListResponse(
      volcanoes: volcanoes,
      totalCount: volcanoes.length,
      byLevel: const {'IV': 0, 'III': 0, 'II': 0, 'I': 3},
      fetchedAt: now,
      isStale: false,
      sourceDisclaimer: '',
    );
  }
}

