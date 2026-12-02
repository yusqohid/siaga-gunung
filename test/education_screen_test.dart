import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siaga_gunung/core/theme/app_theme.dart';
import 'package:siaga_gunung/features/education/data/education_data.dart';
import 'package:siaga_gunung/features/education/data/education_models.dart';
import 'package:siaga_gunung/features/education/providers/education_providers.dart';
import 'package:siaga_gunung/features/education/screens/education_screen.dart';
import 'package:siaga_gunung/features/education/screens/lesson_screen.dart';
import 'package:siaga_gunung/features/education/widgets/lesson_step_card.dart';
import 'package:siaga_gunung/features/education/widgets/topic_glyph.dart';

import 'package:go_router/go_router.dart';

Widget _wrap(Widget child) {
  return ProviderScope(
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      home: child,
    ),
  );
}

/// Wraps the lesson route in a real GoRouter so back-navigation is exercised
/// the same way the app does it.
Widget _wrapWithRouter(String initialLocation) {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/education',
        builder: (context, state) => const EducationScreen(),
      ),
      GoRoute(
        path: '/education/:topicId',
        builder: (context, state) =>
            LessonScreen(topicId: state.pathParameters['topicId']!),
      ),
    ],
  );

  return ProviderScope(
    child: MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: router,
    ),
  );
}

void _usePhoneSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('hub menampilkan progres, lanjutkan belajar, dan kartu materi',
      (tester) async {
    _usePhoneSurface(tester);
    await tester.pumpWidget(_wrap(const EducationScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Panduan Mitigasi'), findsOneWidget);
    expect(find.text('MATERI\nSELESAI'), findsOneWidget);
    expect(find.text('LANJUTKAN BELAJAR'), findsOneWidget);
    expect(find.text('LANJUT BACA'), findsOneWidget);
    expect(find.text('Semua'), findsOneWidget);
    expect(find.text('Belum selesai'), findsOneWidget);
    expect(find.text('SELESAI'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ikon kartu sejajar dengan judul pada mobile dan web',
      (tester) async {
    for (final surface in [
      (size: const Size(1080, 2340), pixelRatio: 3.0),
      (size: const Size(1568, 562), pixelRatio: 1.0),
    ]) {
      tester.view.physicalSize = surface.size;
      tester.view.devicePixelRatio = surface.pixelRatio;
      await tester.pumpWidget(_wrap(const EducationScreen()));
      await tester.pumpAndSettle();

      final icon = tester.getRect(find.byType(TopicGlyphIcon).first);
      final title =
          tester.getRect(find.text(EducationData.topics.first.title).last);
      expect(title.center.dy, closeTo(icon.center.dy, 0.1));
      expect(icon.center.dy, closeTo(title.center.dy, 0.1));
      expect(tester.takeException(), isNull);
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('filter "Belum selesai" mengosongkan daftar saat semua selesai',
      (tester) async {
    _usePhoneSurface(tester);
    SharedPreferences.setMockInitialValues({
      'siaga_gunung_education_progress': jsonEncode({
        'completed': EducationData.topics.map((t) => t.id).toList(),
      }),
    });

    await tester.pumpWidget(_wrap(const _AllCompletedHost()));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada materi'), findsOneWidget);
    expect(find.text('Semua materi sudah selesai dibaca. Kerja bagus.'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('lesson menampilkan langkah hook dan maju ke langkah berikutnya',
      (tester) async {
    _usePhoneSurface(tester);
    await tester.pumpWidget(_wrap(const LessonScreen(topicId: 'ed-01')));
    await tester.pumpAndSettle();

    final topic = EducationData.byId('ed-01')!;
    expect(find.text(topic.steps.first.body), findsOneWidget);
    expect(find.text('1 / ${topic.steps.length}'), findsOneWidget);
    expect(find.text('LANJUT'), findsOneWidget);

    await tester.tap(find.text('LANJUT'));
    await tester.pumpAndSettle();

    expect(find.text('2 / ${topic.steps.length}'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('lesson and quiz actions stay bounded on desktop', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final topic = EducationData.byId('ed-01')!;
    await tester.pumpWidget(_wrap(const LessonScreen(topicId: 'ed-01')));
    await tester.pumpAndSettle();

    var action = tester.getSize(find.widgetWithText(FilledButton, 'LANJUT'));
    expect(action.width, lessThanOrEqualTo(600));

    await _openQuiz(tester, topic);
    action = tester.getSize(find.widgetWithText(FilledButton, 'LANJUT'));
    expect(action.width, lessThanOrEqualTo(600));
    expect(tester.takeException(), isNull);
  });


  testWidgets('setiap langkah semua topik ter-render tanpa overflow',
      (tester) async {
    _usePhoneSurface(tester);

    for (final topic in EducationData.topics) {
      for (var i = 0; i < topic.steps.length; i++) {
        await tester.pumpWidget(_wrap(const SizedBox.shrink()));
        await tester.pumpWidget(_wrap(_StepHost(step: topic.steps[i])));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '${topic.id} step $i');
      }
    }
  });

  testWidgets('deep link id tidak dikenal menampilkan empty state',
      (tester) async {
    _usePhoneSurface(tester);
    await tester.pumpWidget(_wrap(const LessonScreen(topicId: 'ed-99')));
    await tester.pumpAndSettle();

    expect(find.text('Materi tidak ditemukan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('kuis wajib dijawab sebelum tombol lanjut aktif', (tester) async {
    _usePhoneSurface(tester);
    final topic = EducationData.byId('ed-01')!;

    await tester.pumpWidget(_wrap(const LessonScreen(topicId: 'ed-01')));
    await tester.pumpAndSettle();
    await _openQuiz(tester, topic);

    final primary = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'LANJUT'),
    );
    expect(primary.onPressed, isNull,
        reason: 'tombol harus terkunci sebelum soal dijawab');

    await tester.tap(find.text(topic.quiz.first.options.first));
    await tester.pumpAndSettle();

    final unlocked = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'LANJUT'),
    );
    expect(unlocked.onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('skor sempurna tampil dan tersimpan sebagai rekor', (tester) async {
    _usePhoneSurface(tester);
    final topic = EducationData.byId('ed-02')!;

    await tester.pumpWidget(_wrap(const LessonScreen(topicId: 'ed-02')));
    await tester.pumpAndSettle();
    await _openQuiz(tester, topic);

    for (var i = 0; i < topic.quiz.length; i++) {
      await tester.tap(
        find.text(topic.quiz[i].options[topic.quiz[i].correctIndex]),
      );
      await tester.pumpAndSettle();
      expect(find.text('Tepat.'), findsOneWidget);

      final label =
          i == topic.quiz.length - 1 ? 'LIHAT SKOR' : 'LANJUT';
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    expect(find.text('SKOR SEMPURNA'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('ULANGI KUIS'), findsOneWidget);
    expect(
      find.text('REKOR BARU'),
      findsNothing,
      reason: 'percobaan pertama bukan rekor baru',
    );

    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('siaga_gunung_education_progress');
    expect(raw, isNotNull);
    expect(raw, contains('"ed-02":3'));
    expect(raw, contains('ed-02'));
  });

  testWidgets('jawaban salah menandai opsi benar dan skor lebih rendah',
      (tester) async {
    _usePhoneSurface(tester);
    final topic = EducationData.byId('ed-01')!;

    await tester.pumpWidget(_wrap(const LessonScreen(topicId: 'ed-01')));
    await tester.pumpAndSettle();
    await _openQuiz(tester, topic);

    for (var i = 0; i < topic.quiz.length; i++) {
      final question = topic.quiz[i];
      final wrongIndex = (question.correctIndex + 1) % question.options.length;
      await tester.tap(find.text(question.options[wrongIndex]));
      await tester.pumpAndSettle();

      expect(find.text('Belum tepat.'), findsOneWidget);
      expect(
        find.text('Jawaban benar: ${question.correctOption}'),
        findsOneWidget,
      );

      final label = i == topic.quiz.length - 1 ? 'LIHAT SKOR' : 'LANJUT';
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    expect(find.text('0'), findsOneWidget);
    expect(find.text('SKOR SEMPURNA'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('penjelasan jawaban dapat dijangkau setelah menjawab',
      (tester) async {
    _usePhoneSurface(tester);
    final topic = EducationData.byId('ed-02')!;

    await tester.pumpWidget(_wrap(const LessonScreen(topicId: 'ed-02')));
    await tester.pumpAndSettle();
    await _openQuiz(tester, topic);

    await tester.tap(find.text(topic.quiz.first.correctOption));
    await tester.pumpAndSettle();

    final explanation = find.text(topic.quiz.first.explanation);
    expect(explanation, findsOneWidget);

    final rect = tester.getRect(explanation);
    final screen = tester.getRect(find.byType(LessonScreen));
    expect(
      rect.bottom <= screen.bottom,
      isTrue,
      reason: 'penjelasan harus terlihat tanpa harus scroll manual',
    );
  });

  testWidgets('ulangi kuis dengan skor lebih tinggi menandai rekor baru',
      (tester) async {
    _usePhoneSurface(tester);
    final topic = EducationData.byId('ed-04')!;

    await tester.pumpWidget(_wrap(const LessonScreen(topicId: 'ed-04')));
    await tester.pumpAndSettle();
    await _openQuiz(tester, topic);

    // Putaran pertama: semua salah -> skor 0.
    for (var i = 0; i < topic.quiz.length; i++) {
      final question = topic.quiz[i];
      final wrong = (question.correctIndex + 1) % question.options.length;
      await tester.tap(find.text(question.options[wrong]));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(i == topic.quiz.length - 1 ? 'LIHAT SKOR' : 'LANJUT'),
      );
      await tester.pumpAndSettle();
    }
    expect(find.text('SKOR SEMPURNA'), findsNothing);
    expect(find.text('REKOR BARU'), findsNothing);

    // Putaran kedua: semua benar -> harus muncul rekor baru.
    await tester.tap(find.text('ULANGI KUIS'));
    await tester.pumpAndSettle();

    for (var i = 0; i < topic.quiz.length; i++) {
      await tester.tap(find.text(topic.quiz[i].correctOption));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(i == topic.quiz.length - 1 ? 'LIHAT SKOR' : 'LANJUT'),
      );
      await tester.pumpAndSettle();
    }

    expect(find.text('SKOR SEMPURNA'), findsOneWidget);
    expect(find.text('REKOR BARU'), findsOneWidget);
    expect(find.text('Skor terbaik tersimpan: 0/3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('lewati kuis tetap menandai materi selesai', (tester) async {
    _usePhoneSurface(tester);
    final topic = EducationData.byId('ed-03')!;

    await tester.pumpWidget(_wrapWithRouter('/education/ed-03'));
    await tester.pumpAndSettle();

    for (var i = 0; i < topic.steps.length - 1; i++) {
      await tester.tap(find.text('LANJUT'));
      await tester.pumpAndSettle();
    }

    expect(find.text('COBA KUIS'), findsOneWidget);
    await tester.tap(find.text('SELESAI'));
    await tester.pumpAndSettle();

    expect(find.text('Panduan Mitigasi'), findsOneWidget,
        reason: 'SELESAI harus kembali ke hub edukasi');
    expect(find.text('KUIS'), findsNothing);

    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('siaga_gunung_education_progress') ?? '';
    expect(raw, contains('ed-03'));
    expect(raw, isNot(contains('"ed-03":')),
        reason: 'melewati kuis tidak boleh mencatat skor');
  });
}

Future<void> _openQuiz(WidgetTester tester, EducationTopic topic) async {
  for (var i = 0; i < topic.steps.length - 1; i++) {
    await tester.tap(find.text('LANJUT'));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text('COBA KUIS'));
  await tester.pumpAndSettle();
}

class _AllCompletedHost extends ConsumerStatefulWidget {
  const _AllCompletedHost();

  @override
  ConsumerState<_AllCompletedHost> createState() => _AllCompletedHostState();
}

class _AllCompletedHostState extends ConsumerState<_AllCompletedHost> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(educationFilterProvider.notifier).state =
          kEducationFilterUnfinished;
    });
  }

  @override
  Widget build(BuildContext context) => const EducationScreen();
}

class _StepHost extends StatelessWidget {
  final LessonStep step;

  const _StepHost({required this.step});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: LessonStepCard(step: step),
        ),
      ),
    );
  }
}
