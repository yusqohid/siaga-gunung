import 'dart:convert';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siaga_gunung/features/expo/data/exhibit_assets.dart';
import 'package:siaga_gunung/features/expo/data/exhibit_models.dart';
import 'package:siaga_gunung/features/expo/providers/expo_providers.dart';
import 'package:siaga_gunung/features/expo/screens/expo_attract_screen.dart';
import 'package:siaga_gunung/features/expo/screens/expo_leaderboard_screen.dart';
import 'package:siaga_gunung/features/expo/screens/expo_result_screen.dart';
import 'package:siaga_gunung/features/expo/screens/expo_shake_screen.dart';
import 'package:siaga_gunung/features/expo/screens/expo_volcano_pick_screen.dart';
import 'package:siaga_gunung/features/volcano/data/models/volcano_model.dart';

GoRouter _router({String initial = '/expo/attract'}) {
  return GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('HOME')),
      ),
      GoRoute(
        path: '/expo/attract',
        builder: (_, _) => const ExpoAttractScreen(),
      ),
      GoRoute(
        path: '/expo/pilih',
        builder: (_, _) => const ExpoVolcanoPickScreen(),
      ),
      GoRoute(
        path: '/expo/goncang/:id',
        builder: (_, state) =>
            ExpoShakeScreen(volcanoId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/expo/hasil', builder: (_, _) => const ExpoResultScreen()),
      GoRoute(
        path: '/expo/papan',
        builder: (_, _) => const ExpoLeaderboardScreen(),
      ),
    ],
  );
}

Widget _app({
  required ExpoBundle bundle,
  String initial = '/expo/attract',
  ExpoRunResult? result,
}) {
  final router = _router(initial: initial);
  return ProviderScope(
    overrides: [
      expoBundleProvider.overrideWith((ref) => bundle),
      if (result != null) expoRunResultProvider.overrideWith((ref) => result),
    ],
    child: MaterialApp.router(routerConfig: router),
  );
}

ExpoRunResult _fakeResult() {
  final question = DecisionQuestion(
    prompt: 'uji',
    options: const ['A', 'B', 'C', 'D'],
    correctIndex: 1,
    explanation: 'uji',
    sourceLabel: 'uji',
  );
  return ExpoRunResult(
    volcano: const StageVolcano(
      id: 'merapi',
      name: 'Merapi',
      location: 'DIY',
      province: 'DIY & Jateng',
      elevationMeters: 2968,
      center: LatLng(0, 0),
      realLevel: ActivityLevel.levelIII,
    ),
    answers: [
      DecisionAnswer(
        level: 2,
        question: question,
        chosenIndex: 1,
        correct: true,
      ),
      DecisionAnswer(
        level: 3,
        question: question,
        chosenIndex: 0,
        correct: false,
      ),
      DecisionAnswer(
        level: 4,
        question: question,
        chosenIndex: 1,
        correct: true,
      ),
    ],
    shakeSeconds: 14.2,
    score: 1227,
    title: 'Ahli Siaga',
    finishedAt: DateTime(2026, 12, 16, 9, 30),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ExpoBundle bundle;

  setUpAll(() async {
    bundle = await loadExpoBundle();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('attract tampil lalu klik membuka pilih gunung', (tester) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app(bundle: bundle));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    expect(find.text('GUNCANG GUNUNG!'), findsOneWidget);
    expect(find.textContaining('KLIK DI MANA SAJA'), findsOneWidget);
    expect(find.textContaining('PANTAUAN GUNUNG API HARI INI'), findsOneWidget);

    await tester.tap(find.textContaining('KLIK DI MANA SAJA'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    expect(find.text('PILIH GUNUNGMU'), findsOneWidget);
    expect(find.text('Merapi'), findsOneWidget);
    expect(find.text('Semeru'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('pilih gunung membuka layar goncang dengan HUD level I', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app(bundle: bundle, initial: '/expo/pilih'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    await tester.tap(find.text('Merapi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump(const Duration(milliseconds: 60));

    expect(find.textContaining('LEVEL I — NORMAL'), findsOneWidget);
    expect(find.textContaining('GERAKKAN MOUSE KIRI-KANAN'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('menggoncang mouse menaikkan meter lalu memunculkan keputusan', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _app(bundle: bundle, initial: '/expo/goncang/merapi'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    await tester.pump(const Duration(milliseconds: 40));

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: const Offset(700, 380));
    addTearDown(gesture.removePointer);
    await tester.pump(const Duration(milliseconds: 16));

    // Goncang bolak-balik sampai melewati ambang Level II (25%).
    for (var i = 0; i < 30; i++) {
      await gesture.moveBy(const Offset(260, 0));
      await tester.pump(const Duration(milliseconds: 16));
      await gesture.moveBy(const Offset(-260, 0));
      await tester.pump(const Duration(milliseconds: 16));
      if (find.textContaining('KEPUTUSAN PETUGAS').evaluate().isNotEmpty) {
        break;
      }
    }

    expect(find.textContaining('KEPUTUSAN PETUGAS'), findsOneWidget);
    expect(find.textContaining('LEVEL II'), findsWidgets);

    // Jawab benar.
    await tester.tap(find.textContaining('Jauhi kawah mengikuti radius aman'));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.textContaining('BENAR!'), findsOneWidget);

    // Lanjut goncang → overlay tertutup.
    await tester.tap(find.text('LANJUT GONCANG'));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.textContaining('KEPUTUSAN PETUGAS'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('layar hasil menyimpan inisial ke papan rekor', (tester) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _app(bundle: bundle, initial: '/expo/hasil', result: _fakeResult()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    expect(find.text('1227'), findsOneWidget);
    expect(find.text('AHLI SIAGA'), findsOneWidget);

    await tester.tap(find.text('X'));
    await tester.pump();
    await tester.tap(find.text('Y'));
    await tester.pump();
    await tester.tap(find.text('Z'));
    await tester.pump();

    await tester.tap(find.text('SIMPAN & LIHAT PAPAN REKOR'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.text('PAPAN REKOR BOOTH'), findsOneWidget);
    expect(find.text('XYZ'), findsOneWidget);
    expect(find.text('1227 poin'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('papan rekor kosong menampilkan ajakan bermain', (tester) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app(bundle: bundle, initial: '/expo/papan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    expect(find.text('PAPAN REKOR BOOTH'), findsOneWidget);
    expect(find.text('Belum ada skor di booth ini.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('idle di layar pilih 90 dtk kembali ke layar attract', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app(bundle: bundle, initial: '/expo/pilih'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('PILIH GUNUNGMU'), findsOneWidget);

    await tester.pump(const Duration(seconds: 91));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }

    expect(find.text('GUNCANG GUNUNG!'), findsOneWidget);
    expect(find.text('PILIH GUNUNGMU'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('idle di layar hasil 30 dtk otomatis simpan & buka papan rekor', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _app(bundle: bundle, initial: '/expo/hasil', result: _fakeResult()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    await tester.pump(const Duration(seconds: 31));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.text('PAPAN REKOR BOOTH'), findsOneWidget);
    expect(find.text('PEM'), findsOneWidget); // default dipakai jika kosong
    expect(find.text('1227 poin'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('papan rekor idle 20 dtk kembali ke attract', (tester) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app(bundle: bundle, initial: '/expo/papan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('PAPAN REKOR BOOTH'), findsOneWidget);

    await tester.pump(const Duration(seconds: 21));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    expect(find.text('GUNCANG GUNUNG!'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'sesi baru selalu mulai bersih dari 0% (tidak bocor antar sesi)',
    (tester) async {
      tester.view.physicalSize = const Size(1366, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_app(bundle: bundle, initial: '/expo/pilih'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      await tester.tap(find.text('Merapi'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      await tester.pump(const Duration(milliseconds: 40));

      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: const Offset(700, 380));
      addTearDown(gesture.removePointer);
      for (var i = 0; i < 4; i++) {
        await gesture.moveBy(const Offset(260, 0));
        await tester.pump(const Duration(milliseconds: 16));
        await gesture.moveBy(const Offset(-260, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(find.textContaining('AKTIVITAS SEISMIK 0%'), findsNothing);

      // Batalkan ke layar pilih lalu mulai sesi baru.
      await tester.tap(find.byIcon(Icons.close_rounded));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }
      await tester.tap(find.text('Semeru').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      await tester.pump(const Duration(milliseconds: 40));

      expect(find.textContaining('LEVEL I — NORMAL'), findsOneWidget);
      expect(find.textContaining('0%'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('fallback keyboard (spasi) menaikkan meter sampai keputusan', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _app(bundle: bundle, initial: '/expo/goncang/merapi'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    await tester.pump(const Duration(milliseconds: 40));

    for (var i = 0; i < 60; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump(const Duration(milliseconds: 16));
      if (find.textContaining('KEPUTUSAN PETUGAS').evaluate().isNotEmpty) {
        break;
      }
    }

    expect(find.textContaining('KEPUTUSAN PETUGAS'), findsOneWidget);
    expect(find.textContaining('LEVEL II'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'mobile 390x844: attract rapi dan tombol Beranda membuka beranda',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_app(bundle: bundle));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      expect(find.text('GUNCANG GUNUNG!'), findsOneWidget);
      expect(find.textContaining('KLIK DI MANA SAJA'), findsOneWidget);
      expect(find.text('Beranda'), findsOneWidget);

      await tester.tap(find.text('Beranda'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.text('HOME'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'mobile 390x844: pilih gunung tampil tanpa overflow dan bisa dibuka',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_app(bundle: bundle, initial: '/expo/pilih'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      expect(find.text('PILIH GUNUNGMU'), findsOneWidget);
      expect(find.text('Merapi'), findsOneWidget);

      await tester.tap(find.text('Merapi'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pump(const Duration(milliseconds: 60));

      expect(find.textContaining('LEVEL I — NORMAL'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('mobile 390x844: layar goncang + keputusan + umpan balik rapi', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _app(bundle: bundle, initial: '/expo/goncang/merapi'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    await tester.pump(const Duration(milliseconds: 40));

    expect(find.textContaining('LEVEL I — NORMAL'), findsOneWidget);

    for (var i = 0; i < 40; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump(const Duration(milliseconds: 16));
      if (find.textContaining('KEPUTUSAN PETUGAS').evaluate().isNotEmpty) {
        break;
      }
    }
    expect(find.textContaining('KEPUTUSAN PETUGAS'), findsOneWidget);

    await tester.tap(find.textContaining('Jauhi kawah mengikuti radius aman'));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.textContaining('BENAR!'), findsOneWidget);

    await tester.tap(find.text('LANJUT GONCANG'));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.textContaining('KEPUTUSAN PETUGAS'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('mobile 390x844: hasil, inisial, dan papan rekor rapi', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _app(bundle: bundle, initial: '/expo/hasil', result: _fakeResult()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    expect(find.text('1227'), findsOneWidget);
    expect(find.text('X'), findsOneWidget);

    for (final letter in ['X', 'Y', 'Z']) {
      await tester.ensureVisible(find.text(letter));
      await tester.pump();
      await tester.tap(find.text(letter));
      await tester.pump();
    }
    await tester.ensureVisible(find.text('SIMPAN & LIHAT PAPAN REKOR'));
    await tester.pump();
    await tester.tap(find.text('SIMPAN & LIHAT PAPAN REKOR'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.text('PAPAN REKOR BOOTH'), findsOneWidget);
    expect(find.text('XYZ'), findsOneWidget);
    expect(find.text('1227 poin'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('mobile 390x844: papan rekor berisi 8 entri tampil rapi', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final entries = [
      for (var i = 0; i < 8; i++)
        {
          'initials': 'P$i',
          'score': 1400 - i * 100,
          'shake_seconds': 10.0 + i,
          'volcano': 'Merapi',
          'at': DateTime(
            2026,
            12,
            16,
            10,
          ).add(Duration(minutes: i)).toIso8601String(),
        },
    ];
    SharedPreferences.setMockInitialValues({
      'siaga_gunung_expo_leaderboard': jsonEncode(entries),
    });

    await tester.pumpWidget(_app(bundle: bundle, initial: '/expo/papan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.text('PAPAN REKOR BOOTH'), findsOneWidget);
    expect(find.text('P0'), findsOneWidget);
    expect(find.text('1400 poin'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
