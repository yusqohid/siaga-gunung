import 'education_models.dart';

class EducationData {
  static const List<EducationTopic> topics = [
    EducationTopic(
      id: 'ed-01',
      title: 'Memahami 4 Tingkatan Aktivitas Gunung Api',
      category: 'Tingkat Aktivitas',
      summary:
          'Penjelasan resmi makna Level I (Normal) hingga Level IV (Awas) menurut standar PVMBG.',
      readTimeMinutes: '4 mnt',
      officialSource: 'Badan Geologi / PVMBG Kementerian ESDM',
      glyph: TopicGlyph.levels,
      steps: [
        LessonStep(
          kind: StepKind.hook,
          body: 'Status gunung bukan ramalan. Ini batas amanmu.',
        ),
        LessonStep(
          kind: StepKind.point,
          title: 'Empat tingkat, satu tujuan',
          body:
              'PVMBG memakai empat tingkat aktivitas. Naiknya tingkat berarti batas aman bergeser lebih jauh dari kawah.',
        ),
        LessonStep(
          kind: StepKind.reveal,
          title: 'Ketuk tiap tingkat untuk melihat maknanya',
          body: 'Dari kondisi dasar sampai kawasan wajib steril.',
          reveals: [
            RevealItem(
              label: 'Level I — Normal',
              value:
                  'Fluktuasi aktivitas tidak menunjukkan peningkatan signifikan. Kondisi dasar, namun tetap dilarang mendekati bibir kawah aktif.',
            ),
            RevealItem(
              label: 'Level II — Waspada',
              value:
                  'Peningkatan aktivitas seismik dan visual di atas level dasar. Potensi bahaya masih terlokalisir di sekitar kawah dan puncak.',
            ),
            RevealItem(
              label: 'Level III — Siaga',
              value:
                  'Peningkatan sangat nyata secara visual dan seismik. Tekanan gas dan migrasi magma berpotensi memicu erupsi besar. Radius bahaya diperluas dan persiapan evakuasi dimulai.',
            ),
            RevealItem(
              label: 'Level IV — Awas',
              value:
                  'Letusan eksplosif utama sedang berlangsung atau akan segera terjadi dalam hitungan jam. Kawasan Rawan Bencana wajib segera disterilkan.',
            ),
          ],
        ),
        LessonStep(
          kind: StepKind.point,
          title: 'Warna adalah kode baca cepat',
          body:
              'I hijau, II kuning, III jingga, IV merah. Warna membantu membaca status dari jauh, tetapi keputusan tetap mengikuti rekomendasi radius resmi.',
        ),
        LessonStep(
          kind: StepKind.warn,
          body:
              'Jangan pernah mendekati bibir kawah aktif, bahkan saat status Level I. Status rendah bukan izin masuk.',
        ),
      ],
      quiz: [
        QuizQuestion(
          question:
              'Level berapa yang menandakan letusan eksplosif utama sedang berlangsung atau segera terjadi?',
          options: [
            'Level I — Normal',
            'Level II — Waspada',
            'Level III — Siaga',
            'Level IV — Awas',
          ],
          correctIndex: 3,
          explanation:
              'Level IV adalah tingkat tertinggi. Kawasan Rawan Bencana wajib segera disterilkan dan instruksi evakuasi mutlak dipatuhi.',
        ),
        QuizQuestion(
          question: 'Warna resmi untuk Level II (Waspada) adalah…',
          options: ['Hijau', 'Kuning', 'Jingga', 'Merah'],
          correctIndex: 1,
          explanation:
              'Level I hijau, Level II kuning, Level III jingga, dan Level IV merah.',
        ),
        QuizQuestion(
          question:
              'Pada level berapa radius bahaya mulai diperluas dan persiapan evakuasi dimulai?',
          options: ['Level I', 'Level II', 'Level III', 'Level IV'],
          correctIndex: 2,
          explanation:
              'Level III (Siaga) menandai peningkatan intensif. Radius bahaya diperluas dan persiapan evakuasi mulai dilakukan.',
        ),
      ],
    ),
    EducationTopic(
      id: 'ed-02',
      title: 'Mengenal Ragam Bahaya Erupsi Gunung Api',
      category: 'Kesiapsiagaan',
      summary:
          'Memahami ancaman Awan Panas Guguran (APG), lahar hujan, jatuhan abu vulkanik, dan gas beracun.',
      readTimeMinutes: '5 mnt',
      officialSource: 'BNPB & PVMBG Pedoman Mitigasi Bencana',
      glyph: TopicGlyph.hazards,
      steps: [
        LessonStep(
          kind: StepKind.hook,
          body: 'Yang paling mematikan bukan lava. Tapi yang tak terlihat.',
        ),
        LessonStep(
          kind: StepKind.point,
          title: 'Bahaya primer dan sekunder',
          body:
              'Erupsi mendatangkan bahaya langsung dari kawah, lalu bahaya susulan yang bertahan berbulan-bulan setelahnya.',
        ),
        LessonStep(
          kind: StepKind.reveal,
          title: 'Empat bahaya utama erupsi',
          body: 'Kenali bentuknya sebelum menghadapinya.',
          reveals: [
            RevealItem(
              label: 'Awan Panas Guguran',
              value:
                  'Campuran batuan pijar, gas panas, dan abu bersuhu 200–800°C yang meluncur lembah sungai dengan kecepatan di atas 100 km/jam.',
            ),
            RevealItem(
              label: 'Lahar hujan',
              value:
                  'Timbunan pasir dan batu di lereng yang terdorong air hujan lebat ke hilir. Merusak jembatan, tanggul, dan permukiman bantaran sungai.',
            ),
            RevealItem(
              label: 'Hujan abu vulkanik',
              value:
                  'Menyebar puluhan hingga ratusan kilometer terbawa angin. Mengganggu pernapasan, merusak pertanian, dan membebani atap bangunan.',
            ),
            RevealItem(
              label: 'Gas beracun',
              value:
                  'CO, CO2, SO2, dan H2S yang keluar dari solfatara maupun fumarol, kadang tanpa bau yang mencolok.',
            ),
          ],
        ),
        LessonStep(
          kind: StepKind.point,
          title: 'Wilayah bahaya mengikuti alur',
          body:
              'Awan panas dan lahar bergerak menyusuri lembah. Menjauhi alur sungai yang berhulu di kawah sama pentingnya dengan menjauhi puncak.',
        ),
        LessonStep(
          kind: StepKind.warn,
          body:
              'APG bergerak di atas 100 km/jam. Tidak ada manusia yang mampu bertahan di jalur langsungnya.',
        ),
      ],
      quiz: [
        QuizQuestion(
          question:
              'Bahaya erupsi yang meluncur menyusuri lembah sungai dengan kecepatan di atas 100 km/jam adalah…',
          options: [
            'Lahar hujan',
            'Awan Panas Guguran',
            'Hujan abu vulkanik',
            'Gas beracun',
          ],
          correctIndex: 1,
          explanation:
              'APG adalah campuran batuan pijar, gas panas, dan abu yang meluncur di atas 100 km/jam. Tidak ada yang mampu bertahan di jalur langsungnya.',
        ),
        QuizQuestion(
          question: 'Suhu Awan Panas Guguran berada pada kisaran…',
          options: ['20–80°C', '100–200°C', '200–800°C', '1000–1500°C'],
          correctIndex: 2,
          explanation:
              'APG bertemperatur 200–800°C, jauh di atas suhu yang bisa ditahan tubuh manusia.',
        ),
        QuizQuestion(
          question:
              'Bahaya sekunder yang dipicu hujan lebat di lereng gunung api adalah…',
          options: [
            'Lahar hujan',
            'Awan panas guguran',
            'Gas vulkanik',
            'Jatuhan abu',
          ],
          correctIndex: 0,
          explanation:
              'Material pasir dan batu terdorong air hujan ke hilir, merusak jembatan, tanggul, dan permukiman bantaran sungai.',
        ),
      ],
    ),
    EducationTopic(
      id: 'ed-03',
      title: 'Protokol Menghadapi Hujan Abu & Gas Vulkanik',
      category: 'Protokol Abu',
      summary:
          'Langkah melindungi diri dari partikel silika tajam dan menjaga pasokan air bersih keluarga.',
      readTimeMinutes: '4 mnt',
      officialSource: 'Kementerian Kesehatan RI & PVMBG',
      glyph: TopicGlyph.ash,
      steps: [
        LessonStep(
          kind: StepKind.hook,
          body: 'Abu vulkanik bukan abu biasa. Ini pecahan kaca mikroskopis.',
        ),
        LessonStep(
          kind: StepKind.point,
          title: 'Bergerigi dan runcing',
          body:
              'Partikelnya adalah pecahan silika dan batuan mikroskopis. Saat terhirup atau menggores mata, luka kecil itulah yang menimbulkan iritasi.',
        ),
        LessonStep(
          kind: StepKind.action,
          title: 'Lakukan berurutan saat abu turun',
          body: 'Empat langkah yang menentukan.',
          actions: [
            'Lindungi napas dengan masker N95 atau KN95. Jika darurat, masker bedah atau kain yang dibasahi sedikit air.',
            'Lindungi mata dengan kacamata pelindung. Hindari lensa kontak selama hujan abu.',
            'Tutup rapat tandon, bak mandi, dan sumur terbuka agar air bersih tidak tercemar.',
            'Tutup ventilasi, jendela, dan celah pintu dengan kain lembap saat berada di dalam ruangan.',
          ],
        ),
        LessonStep(
          kind: StepKind.point,
          title: 'Jangan ucek mata',
          body:
              'Abu bersifat abrasif. Mengucek hanya menambah goresan. Bilas dengan air bersih mengalir bila mata kemasukan partikel.',
        ),
        LessonStep(
          kind: StepKind.warn,
          body:
              'Air yang tercemar abu vulkanik tidak boleh diminum sebelum disaring dan diuji.',
        ),
      ],
      quiz: [
        QuizQuestion(
          question: 'Masker yang disarankan saat hujan abu vulkanik adalah…',
          options: [
            'N95 atau KN95',
            'Masker kain biasa',
            'Masker bedah',
            'Masker scuba',
          ],
          correctIndex: 0,
          explanation:
              'Masker berpartikel tinggi menyaring silika tajam. Jika darurat, gunakan masker bedah atau kain yang dibasahi sedikit air.',
        ),
        QuizQuestion(
          question: 'Yang harus dihindari saat hujan abu adalah…',
          options: [
            'Memakai kacamata pelindung',
            'Memakai lensa kontak',
            'Menutup tandon air',
            'Menutup ventilasi ruangan',
          ],
          correctIndex: 1,
          explanation:
              'Abu bersifat abrasif dan dapat menggores kornea. Hindari lensa kontak selama hujan abu.',
        ),
        QuizQuestion(
          question: 'Air yang tercemar abu vulkanik sebaiknya…',
          options: [
            'Langsung diminum',
            'Didiamkan lalu diminum',
            'Disaring dan diuji sebelum diminum',
            'Hanya dipakai mandi',
          ],
          correctIndex: 2,
          explanation:
              'Air tercemar abu tidak boleh diminum sebelum disaring dan diuji.',
        ),
      ],
    ),
    EducationTopic(
      id: 'ed-04',
      title: 'Persiapan Sebelum Kejadian (Prabencana)',
      category: 'Panduan Evakuasi',
      summary:
          'Kesiapsiagaan mandiri keluarga, identifikasi titik kumpul, dan pengenalan rute aman.',
      readTimeMinutes: '5 mnt',
      officialSource: 'BNPB Buku Saku Tanggap Tangkas Tangguh Menghadapi Bencana',
      glyph: TopicGlyph.prep,
      steps: [
        LessonStep(
          kind: StepKind.hook,
          body: 'Pertanyaan pertama: rumahmu ada di KRB berapa?',
        ),
        LessonStep(
          kind: StepKind.point,
          title: 'Kenali Kawasan Rawan Bencana',
          body:
              'Pahami posisi rumah atau tempat kerja terhadap peta rekomendasi resmi PVMBG. Warga di KRB III harus siap evakuasi paling pertama saat status naik ke Level III atau IV.',
        ),
        LessonStep(
          kind: StepKind.action,
          title: 'Tiga persiapan yang bisa dilakukan sekarang',
          body: 'Tanpa menunggu status gunung berubah.',
          actions: [
            'Tentukan titik kumpul keluarga dan ketahui lokasi Tempat Evakuasi Akhir serta posko siaga desa terdekat.',
            'Pelajari jalur evakuasi resmi dari BPBD dan hindari rute yang memotong alur sungai aktif berhulu di kawah.',
            'Siapkan Tas Siaga Bencana berisi perlengkapan bertahan 72 jam dan letakkan di dekat pintu keluar utama.',
          ],
        ),
        LessonStep(
          kind: StepKind.point,
          title: 'Sepakati rencana komunikasi',
          body:
              'Tentukan siapa menghubungi siapa dan di mana bertemu bila anggota keluarga terpisah saat evakuasi.',
        ),
        LessonStep(
          kind: StepKind.warn,
          body:
              'Jangan merencanakan jalur evakuasi yang memotong alur sungai aktif yang berhulu di kawah.',
        ),
      ],
      quiz: [
        QuizQuestion(
          question:
              'Warga di KRB III harus siap evakuasi paling pertama saat status naik ke…',
          options: [
            'Level I',
            'Level II',
            'Level III atau IV',
            'Level IV saja',
          ],
          correctIndex: 2,
          explanation:
              'KRB III paling dekat dengan sumber bahaya, sehingga evakuasi disiapkan sejak status mencapai Level III.',
        ),
        QuizQuestion(
          question: 'Lokasi berkumpul akhir saat evakuasi disebut…',
          options: [
            'Posko siaga desa',
            'Tempat Evakuasi Akhir',
            'Kawasan Rawan Bencana',
            'Titik kumpul kawah',
          ],
          correctIndex: 1,
          explanation:
              'Kenali lokasi Tempat Evakuasi Akhir (TEA) dan posko siaga desa terdekat sebelum krisis terjadi.',
        ),
        QuizQuestion(
          question: 'Jalur evakuasi yang harus dihindari adalah yang…',
          options: [
            'Memotong alur sungai aktif berhulu di kawah',
            'Ditandai BPBD',
            'Melewati titik kumpul',
            'Berada jauh dari puncak',
          ],
          correctIndex: 0,
          explanation:
              'Alur sungai berhulu kawah adalah jalur lahar dan awan panas. Rute yang memotongnya berbahaya.',
        ),
      ],
    ),
    EducationTopic(
      id: 'ed-05',
      title: 'Tindakan Saat Terjadi Erupsi & Hujan Abu',
      category: 'Panduan Evakuasi',
      summary: 'Instruksi kritis ketika sirene atau instruksi evakuasi otoritas berbunyi.',
      readTimeMinutes: '4 mnt',
      officialSource: 'BNPB & Badan Geologi ESDM',
      glyph: TopicGlyph.during,
      steps: [
        LessonStep(
          kind: StepKind.hook,
          body: 'Sirene berbunyi. Harta bukan prioritas.',
        ),
        LessonStep(
          kind: StepKind.point,
          title: 'Instruksi otoritas bukan saran',
          body:
              'Saat status dinaikkan atau letusan eksplosif terjadi, keputusan sudah diambil untukmu. Yang tersisa adalah bergerak.',
        ),
        LessonStep(
          kind: StepKind.action,
          title: 'Lakukan saat erupsi terjadi',
          body: 'Berurutan, tanpa menunda.',
          actions: [
            'Tinggalkan zona bahaya sesuai radius resmi. Dampingi lansia, anak-anak, dan kelompok rentan lebih dulu.',
            'Jauhi dan jangan berlindung di dekat lembah atau jurang sungai tempat lahar dan awan panas melintas.',
            'Jika mengemudi dalam hujan abu, nyalakan lampu utama, kurangi kecepatan, dan jaga jarak karena jalan licin dan pandangan terbatas.',
            'Sebelum meninggalkan rumah, putuskan saklar utama listrik dan lepas regulator tabung gas.',
          ],
        ),
        LessonStep(
          kind: StepKind.point,
          title: 'Pantau kanal resmi',
          body:
              'Ikuti radio komunitas, BPBD setempat, atau aplikasi MAGMA dan SiagaGunung untuk informasi resmi terbaru.',
        ),
        LessonStep(
          kind: StepKind.warn,
          body:
              'Jangan menunda kepindahan demi menjaga harta benda. Nyawa adalah prioritas mutlak.',
        ),
      ],
      quiz: [
        QuizQuestion(
          question: 'Saat instruksi evakuasi keluar, yang harus didampingi lebih dulu…',
          options: [
            'Barang berharga',
            'Hewan ternak',
            'Lansia, anak-anak, dan kelompok rentan',
            'Kendaraan pribadi',
          ],
          correctIndex: 2,
          explanation:
              'Kelompok rentan butuh bantuan bergerak lebih lama, sehingga didampingi lebih dulu.',
        ),
        QuizQuestion(
          question: 'Saat hujan abu, perlengkapan kendaraan yang wajib dinyalakan…',
          options: [
            'Lampu hazard saja',
            'Lampu utama',
            'Klakson',
            'Radio',
          ],
          correctIndex: 1,
          explanation:
              'Nyalakan lampu utama, kurangi kecepatan, dan jaga jarak karena jalan licin serta pandangan terbatas.',
        ),
        QuizQuestion(
          question: 'Sebelum meninggalkan rumah saat evakuasi, lakukan…',
          options: [
            'Mematikan saklar utama listrik dan melepas regulator gas',
            'Mengunci semua jendela saja',
            'Menyalakan lampu teras',
            'Membiarkan air mengalir',
          ],
          correctIndex: 0,
          explanation:
              'Memutus listrik dan gas mencegah kebakaran susulan ketika rumah ditinggal.',
        ),
      ],
    ),
    EducationTopic(
      id: 'ed-06',
      title: 'Tindakan Pascaerupsi (Setelah Kejadian)',
      category: 'Kesiapsiagaan',
      summary:
          'Langkah aman kembali ke hunian, bahaya lahar susulan, dan pembersihan endapan abu.',
      readTimeMinutes: '4 mnt',
      officialSource: 'BNPB & BPBD',
      glyph: TopicGlyph.after,
      steps: [
        LessonStep(
          kind: StepKind.hook,
          body: 'Erupsi mereda bukan berarti selesai.',
        ),
        LessonStep(
          kind: StepKind.point,
          title: 'Energi masih tersimpan',
          body:
              'Zona kawah bisa masih menyimpan energi untuk letusan sekunder atau erupsi freatik susulan setelah letusan utama berhenti.',
        ),
        LessonStep(
          kind: StepKind.action,
          title: 'Tiga langkah setelah erupsi mereda',
          body: 'Urutannya penting.',
          actions: [
            'Tunggu pengumuman resmi BPBD sebelum kembali ke rumah. Jangan mendahului otoritas.',
            'Bersihkan tumpukan abu di atap sebelum hujan turun, dengan pelindung diri dan hati-hati saat berada di ketinggian.',
            'Waspadai lahar hujan di sepanjang bantaran sungai, karena ancamannya dapat bertahan berbulan-bulan selama musim penghujan.',
          ],
        ),
        LessonStep(
          kind: StepKind.point,
          title: 'Abu bukan sampah biasa',
          body:
              'Gunakan selalu sepatu bot dan sarung tangan saat membersihkan puing maupun endapan abu.',
        ),
        LessonStep(
          kind: StepKind.warn,
          body:
              'Abu kering saat terkena hujan massanya berlipat ganda dan dapat merobohkan struktur atap.',
        ),
      ],
      quiz: [
        QuizQuestion(
          question: 'Kapan waktu aman untuk kembali ke rumah setelah erupsi?',
          options: [
            'Saat abu mulai berkurang',
            'Sehari setelah letusan berhenti',
            'Saat cuaca cerah',
            'Setelah otoritas menyatakan aman',
          ],
          correctIndex: 3,
          explanation:
              'Zona kawah bisa masih menyimpan energi untuk letusan susulan. Tunggu pengumuman resmi BPBD.',
        ),
        QuizQuestion(
          question: 'Mengapa abu di atap harus dibersihkan sebelum hujan?',
          options: [
            'Karena massa abu berlipat ganda saat basah',
            'Agar warna atap tidak berubah',
            'Agar air hujan tetap bersih',
            'Karena abu merusak talang',
          ],
          correctIndex: 0,
          explanation:
              'Abu basah jauh lebih berat dan dapat merobohkan struktur atap.',
        ),
        QuizQuestion(
          question: 'Ancaman yang masih bertahan berbulan-bulan pascaerupsi…',
          options: [
            'Gas beracun dari kawah',
            'Jatuhan bom vulkanik',
            'Awan panas guguran',
            'Lahar hujan di bantaran sungai',
          ],
          correctIndex: 3,
          explanation:
              'Selama musim penghujan, lahar hujan masih bisa turun meski erupsi puncak sudah mereda.',
        ),
      ],
    ),
    EducationTopic(
      id: 'ed-07',
      title: 'Panduan Tas Siaga Bencana (TSB) 72 Jam',
      category: 'Kesiapsiagaan',
      summary:
          'Daftar perlengkapan mandiri wajib untuk bertahan hidup minimal 3 hari di pengungsian.',
      readTimeMinutes: '3 mnt',
      officialSource: 'BNPB Pedoman Tas Siaga Bencana Mandiri',
      glyph: TopicGlyph.bag,
      steps: [
        LessonStep(
          kind: StepKind.hook,
          body: '72 jam pertama adalah yang paling menentukan.',
        ),
        LessonStep(
          kind: StepKind.point,
          title: 'Kenapa 72 jam?',
          body:
              'Bantuan logistik terkoordinasi penuh biasanya belum tiba. Tas Siaga Bencana menutup celah itu untuk kebutuhan pokok keluargamu.',
        ),
        LessonStep(
          kind: StepKind.reveal,
          title: 'Enam isi wajib tas siaga',
          body: 'Ransel kedap air, siap bawa, di dekat pintu keluar.',
          reveals: [
            RevealItem(
              label: 'Dokumen berharga',
              value:
                  'Salinan KTP, Kartu Keluarga, akta lahir, surat tanah, dan buku tabungan dalam wadah plastik ziplock kedap air.',
            ),
            RevealItem(
              label: 'P3K & obat khusus',
              value:
                  'Perban, antiseptik, obat diare, pereda nyeri, serta obat resep penyakit kronis seperti diabetes dan hipertensi.',
            ),
            RevealItem(
              label: 'Air & pangan darurat',
              value:
                  'Minimal 1,5 liter air per orang per hari, biskuit berkalori tinggi, dan makanan kaleng berpembuka praktis.',
            ),
            RevealItem(
              label: 'Komunikasi & penerangan',
              value:
                  'Senter tahan air, baterai cadangan, peluit darurat, dan powerbank berkapasitas besar yang terisi penuh.',
            ),
            RevealItem(
              label: 'Pakaian siaga',
              value:
                  'Baju ganti, jas hujan, jaket hangat, dan selimut darurat foil untuk tiga hari.',
            ),
            RevealItem(
              label: 'Sanitasi',
              value: 'Sabun cair, tisu basah, pembalut wanita, dan kantong sampah plastik.',
            ),
          ],
        ),
        LessonStep(
          kind: StepKind.point,
          title: 'Satu tas untuk satu orang',
          body:
              'Setiap anggota keluarga memiliki ransel kedap air sendiri. Simpan di lokasi yang mudah diraih saat gelap atau saat panik.',
        ),
        LessonStep(
          kind: StepKind.warn,
          body:
              'Air yang tercemar abu vulkanik tidak boleh diminum sebelum disaring dan diuji, termasuk cadangan di dalam tas.',
        ),
      ],
      quiz: [
        QuizQuestion(
          question: 'Tas Siaga Bencana dirancang untuk kebutuhan berapa hari?',
          options: ['72 jam', '24 jam', '48 jam', '7 hari'],
          correctIndex: 0,
          explanation:
              'TSB menutup kebutuhan pokok sebelum bantuan logistik terkoordinasi penuh, yaitu 72 jam pertama.',
        ),
        QuizQuestion(
          question: 'Kebutuhan air minum minimal per orang per hari adalah…',
          options: ['0,5 liter', '1 liter', '1,5 liter', '3 liter'],
          correctIndex: 2,
          explanation:
              'Perkirakan minimal 1,5 liter air per orang per hari untuk mencegah dehidrasi.',
        ),
        QuizQuestion(
          question: 'Dokumen penting sebaiknya disimpan dalam…',
          options: [
            'Kantong kertas',
            'Plastik ziplock kedap air',
            'Dompet kulit',
            'Kotak kayu',
          ],
          correctIndex: 1,
          explanation:
              'Dokumen harus tetap kering dan utuh, sehingga disimpan dalam wadah plastik kedap air.',
        ),
      ],
    ),
  ];

  static EducationTopic? byId(String id) {
    for (final topic in topics) {
      if (topic.id == id) return topic;
    }
    return null;
  }
}
