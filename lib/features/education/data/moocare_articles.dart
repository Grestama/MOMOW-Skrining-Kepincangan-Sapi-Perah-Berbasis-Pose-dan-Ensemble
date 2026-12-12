import 'package:flutter/material.dart';

import '../../../core/theme/momow_colors.dart';

/// Offline educational article for Screen 12 (MooCare Education).
/// Content intentionally avoids prescribing veterinary drugs or unverified claims.
class MooCareArticle {
  const MooCareArticle({
    required this.id,
    required this.title,
    required this.summary,
    required this.accentColor,
    required this.icon,
    required this.readTimeLabel,
    required this.sections,
    required this.practicalTips,
  });

  final String id;
  final String title;
  final String summary;
  final Color accentColor;
  final IconData icon;
  final String readTimeLabel;
  final List<String> sections;
  final List<String> practicalTips;
}

const List<MooCareArticle> mooCareArticles = [
  MooCareArticle(
    id: 'tanda-kepincangan',
    title: 'Mengenali Tanda Kepincangan Sejak Dini',
    summary:
        'Amati langkah, posisi punggung, dan kecepatan berjalan sapi saat keluar dari kandang.',
    accentColor: MomowColors.sunnyYellowSoft,
    icon: Icons.visibility_rounded,
    readTimeLabel: '2 menit baca',
    sections: [
      'Sapi yang sehat melangkah dengan mantap, punggung terlihat rata saat berjalan, dan berat badan terbagi seimbang pada keempat kakinya.',
      'Ketika kaki mulai terasa nyeri, sapi sering melangkah lebih pendek, berjalan lebih lambat dari biasanya, atau terlihat menunduk dan mengayunkan kepala lebih dalam untuk mengurangi beban.',
      'Melengkungnya garis punggung saat berjalan maupun berdiri dapat menjadi petunjuk awal bahwa sapi sedang merasa tidak nyaman pada bagian kaki atau kukunya.',
    ],
    practicalTips: [
      'Amati sapi dari arah samping di permukaan lantai yang rata dan tidak licin.',
      'Catat perubahan cara berjalan sejak hari pertama terlihat berbeda.',
      'Gunakan skrining MOMOW secara berkala agar perubahan langkah lebih mudah terpantau.',
    ],
  ),
  MooCareArticle(
    id: 'kesehatan-kuku',
    title: 'Menjaga Kesehatan Kuku Sapi Perah',
    summary:
        'Kuku yang terawat baik membantu sapi berdiri nyaman, makan lahap, dan produktif.',
    accentColor: MomowColors.freshLimeSoft,
    icon: Icons.spa_rounded,
    readTimeLabel: '2 menit baca',
    sections: [
      'Kuku sapi tumbuh terus-menerus. Apabila kuku tumbuh terlalu panjang atau tidak rata, beban tubuh sapi akan bergeser ke bagian tumit atau sendi.',
      'Kuku yang terendam kotoran dan genangan air terlalu lama juga lebih mudah menjadi lunak serta rentan mengalami luka.',
      'Pemeriksaan bentuk kuku secara rutin membantu peternak merencanakan pemotongan kuku tepat waktu bersama tenaga terlatih.',
    ],
    practicalTips: [
      'Periksa bagian bawah dan celah kuku bila sapi tampak sering mengangkat kaki.',
      'Jadwalkan perawatan dan pemotongan kuku secara rutin oleh tenaga terampil.',
      'Pastikan jalur jalan sapi bebas dari batu tajam, paku, atau kawat.',
    ],
  ),
  MooCareArticle(
    id: 'kebersihan-kandang',
    title: 'Merawat Kebersihan Kandang Sehari-hari',
    summary:
        'Kandang yang kering dan bersih mengurangi risiko iritasi kulit serta gangguan kuku.',
    accentColor: MomowColors.skyBlueSoft,
    icon: Icons.cleaning_services_rounded,
    readTimeLabel: '2 menit baca',
    sections: [
      'Lantai yang penuh kotoran basah membuat kuku dan kulit di sekitar pergelangan kaki terus lembap sepanjang hari.',
      'Membersihkan kotoran secara teratur menjaga area istirahat tetap kering sehingga sapi lebih nyaman berbaring dan beristirahat.',
      'Sirkulasi udara yang baik di dalam kandang juga membantu lantai lebih cepat kering setelah dibersihkan.',
    ],
    practicalTips: [
      'Bersihkan kotoran dan genangan air di jalur jalan sapi minimal dua kali sehari.',
      'Pastikan saluran pembuangan kandang tidak tersumbat.',
      'Sediakan alas tidur yang kering dan empuk agar sapi tidak terlalu lama berdiri.',
    ],
  ),
  MooCareArticle(
    id: 'lantai-aman',
    title: 'Memilih Lantai Kandang yang Aman',
    summary:
        'Permukaan lantai yang tidak licin menjaga pijakan sapi tetap mantap setiap saat.',
    accentColor: MomowColors.softPeachSoft,
    icon: Icons.grid_view_rounded,
    readTimeLabel: '2 menit baca',
    sections: [
      'Lantai beton yang terlalu halus mudah membuat sapi terpeleset, terutama saat basah. Sebaliknya, lantai yang terlalu kasar dapat mengikis telapak kuku terlalu cepat.',
      'Pola alur dangkal pada beton atau penggunaan karpet karet khusus ternak di area berdiri lama membantu memberi cengkeraman yang lebih aman.',
      'Perhatikan sudut belokan dan area dekat tempat minum agar tidak licin atau berlubang.',
    ],
    practicalTips: [
      'Tambahkan karpet karet atau permukaan bertekstur aman di area perah dan makan.',
      'Perbaiki segera lantai yang retak tajam atau berlubang.',
      'Hindari memaksa sapi berjalan terburu-buru di permukaan basah.',
    ],
  ),
  MooCareArticle(
    id: 'hubungi-dokter',
    title: 'Kapan Harus Menghubungi Dokter Hewan',
    summary:
        'Ketahui tanda yang perlu segera diperiksa oleh dokter hewan atau petugas kesehatan ternak.',
    accentColor: MomowColors.lavenderSoft,
    icon: Icons.medical_services_rounded,
    readTimeLabel: '2 menit baca',
    sections: [
      'Skrining awal seperti MOMOW membantu memberi peringatan dini, namun pemeriksaan langsung oleh dokter hewan atau mantri ternak tetap diperlukan untuk memastikan penyebabnya.',
      'Jangan menunda meminta bantuan petugas apabila sapi enggan menapak sama sekali, tampak kesakitan saat berdiri, atau nafsu makannya menurun drastis.',
      'Hindari memberikan obat-obatan atau tindakan pemotongan jaringan sendiri tanpa arahan tenaga kesehatan hewan yang berwenang.',
    ],
    practicalTips: [
      'Hubungi dokter hewan jika terlihat bengkak, luka terbuka, atau bau menyengat di kuku.',
      'Segera konsultasi bila kondisi tidak membaik setelah istirahat di tempat kering.',
      'Tunjukkan catatan riwayat MOMOW agar petugas mudah memantau perkembangan sapi.',
    ],
  ),
];
