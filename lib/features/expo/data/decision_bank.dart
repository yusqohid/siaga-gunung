import 'exhibit_models.dart';

/// Bank "Keputusan Petugas" — satu pertanyaan tiap kenaikan level.
///
/// Isi disusun dari materi edukasi yang sudah ada di aplikasi
/// (`lib/features/education/data/education_data.dart`, topik ed-01..ed-05)
/// dengan sumber resmi PVMBG / BNPB. Tidak ada klaim baru di luar materi itu.
class DecisionBank {
  DecisionBank._();

  static const DecisionQuestion level2 = DecisionQuestion(
    prompt: 'Status naik ke Level II — WASPADA.\nApa tindakan yang tepat?',
    options: [
      'Tetap mendaki seperti biasa karena belum ada letusan',
      'Jauhi kawah mengikuti radius aman PVMBG, siapkan masker & tas siaga',
      'Menunggu bunyi sirene dulu sebelum bersiap apa pun',
      'Mendekat ke kawah untuk memastikan kondisinya',
    ],
    correctIndex: 1,
    explanation:
        'Level II (Waspada) berarti aktivitas seismik dan visual meningkat di atas kondisi dasar. '
        'Potensi bahaya masih di sekitar kawah dan puncak, jadi tetap di luar radius aman PVMBG '
        'dan mulai siapkan perlengkapan darurat.',
    sourceLabel: 'PVMBG / BNPB · Modul Edukasi SiagaGunung',
  );

  static const DecisionQuestion level3 = DecisionQuestion(
    prompt:
        'Status naik ke Level III — SIAGA.\nApa yang harus dilakukan sekarang?',
    options: [
      'Tunggu sampai Level IV baru bersiap evakuasi',
      'Bersiap evakuasi, kenali jalur aman, dan jauhi alur sungai berhulu kawah',
      'Mengungsi ke lembah sungai karena ada air untuk bertahan',
      'Tetap beraktivitas di dalam radius baru karena belum ada awan panas',
    ],
    correctIndex: 1,
    explanation:
        'Level III (Siaga) menandai peningkatan intensif: radius bahaya diperluas dan persiapan '
        'evakuasi dimulai. Awan panas dan lahar bergerak menyusuri lembah sungai, jadi menjauhi '
        'alur sungai yang berhulu di kawah sama pentingnya dengan menjauhi puncak.',
    sourceLabel: 'PVMBG / BNPB · Modul Edukasi SiagaGunung',
  );

  static const DecisionQuestion level4 = DecisionQuestion(
    prompt: 'Status naik ke Level IV — AWAS.\nApa tindakan pertama?',
    options: [
      'Menunggu kepastian dari media sosial sebelum bergerak',
      'Segera evakuasi mengikuti arahan resmi; dahulukan kelompok rentan',
      'Mencari titik pandang aman untuk melihat erupsi',
      'Tetap di rumah karena belum terdengar letusan',
    ],
    correctIndex: 1,
    explanation:
        'Level IV (Awas) berarti letusan eksplosif utama sedang atau akan segera berlangsung. '
        'Kawasan Rawan Bencana wajib disterilkan dan instruksi evakuasi resmi harus segera '
        'dipatuhi — dahulukan anak, lansia, ibu hamil, dan penyandang disabilitas.',
    sourceLabel: 'PVMBG / BNPB · Modul Edukasi SiagaGunung',
  );

  /// Pertanyaan untuk kenaikan ke [level] (hanya 2, 3, 4).
  static DecisionQuestion forLevel(int level) {
    switch (level) {
      case 2:
        return level2;
      case 3:
        return level3;
      case 4:
        return level4;
      default:
        throw ArgumentError('Tidak ada keputusan untuk level $level');
    }
  }

  static const List<DecisionQuestion> all = [level2, level3, level4];
}
