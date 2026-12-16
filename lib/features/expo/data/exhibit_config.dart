import 'package:flutter/foundation.dart';

/// Semua konstanta permainan pameran "GUNCANG GUNUNG!" di satu tempat agar
/// mudah disetel saat uji coba kering di booth.
class ExhibitConfig {
  ExhibitConfig._();

  static const String title = 'GUNCANG GUNUNG!';
  static const String tagline =
      'Satu-satunya gunung api yang boleh kamu goncang.';

  /// Lima gunung panggung yang bundel DEM + KRB-nya ikut di-commit.
  static const List<String> stageVolcanoIds = [
    'merapi',
    'semeru',
    'anak-krakatau',
    'rinjani',
    'sinabung',
  ];

  // --- interaksi goncang --------------------------------------------------
  /// Jarak pointer (px) yang menambah 1% meter aktivitas seismik.
  ///
  /// Disetel dari uji coba: goncangan trackpad wajar (~3000-4000 px/dtk)
  /// harus tetap naik, sedangkan mouse cepat (~8000 px/dtk) naik kira-kira
  /// 25-40%/dtk sehingga satu sesi goncang ~4-15 detik.
  static const double pxPerPercent = 220.0;

  /// Peluruhan meter per detik saat pemain berhenti (harus terus menggoncang).
  static const double decayPerSecond = 11.0;

  /// Tambahan meter untuk fallback tombol panah/spasi/klik berulang (px setara).
  /// ~5 tekanan/dtk sudah cukup menahan laju peluruhan.
  static const double keyPressPx = 700.0;

  /// Ambang meter untuk naik ke Level II, III, dan IV.
  static const double level2Threshold = 25.0;
  static const double level3Threshold = 60.0;
  static const double level4Threshold = 100.0;

  /// Jendela jawab keputusan (detik) sebelum dianggap salah.
  static const int decisionWindowSeconds = 10;

  /// Lama umpan balik benar/salah sebelum lanjut otomatis ke goncangan.
  static const Duration decisionFeedbackDuration = Duration(milliseconds: 2600);

  /// Lama layar penutup Level IV sebelum pindah ke layar hasil.
  static const Duration horizonHold = Duration(milliseconds: 4200);

  // --- skor ---------------------------------------------------------------
  static const int pointsPerDecision = 300;
  static const int maxSpeedBonus = 600;
  static const double speedBonusFullSeconds = 35.0;

  static const int masterSiagaThreshold = 1300;
  static const int ahliSiagaThreshold = 1000;
  static const int penjagaSiagaThreshold = 600;

  // --- papan rekor & idle -------------------------------------------------
  static const int leaderboardSize = 8;
  static const int initialsLength = 3;
  static const String defaultInitials = 'PEM';

  /// Lama idle di layar pilih gunung sebelum kembali ke layar tarik perhatian.
  static const Duration pickIdle = Duration(seconds: 90);

  /// Lama idle di layar hasil sebelum otomatis ke papan rekor.
  static const Duration resultIdle = Duration(seconds: 30);

  /// Lama papan rekor tampil sebelum kembali ke layar tarik perhatian.
  static const Duration leaderboardIdle = Duration(seconds: 20);

  // --- operator -----------------------------------------------------------
  static const String defaultOperatorPin = '2468';
  static const Duration operatorHoldDuration = Duration(seconds: 3);

  // --- mode build ---------------------------------------------------------
  /// `--dart-define=EXPO=true`: aplikasi langsung membuka layar pameran.
  static const bool expoBuild = bool.fromEnvironment('EXPO');

  /// `--dart-define=KIOSK=true`: tanpa jalan keluar ke aplikasi utama.
  static const bool kioskBuild = bool.fromEnvironment('KIOSK');

  /// True di browser ponsel (Android/iOS): teks instruksi memakai "geser jari".
  static bool get touchUi =>
      kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
}
