import 'package:flutter/material.dart' as material;

export 'package:flutter/material.dart' hide Text;

String translateAppText(String text, String languageCode) {
  if (languageCode != 'en') return text;
  return _englishTranslations[text] ?? _translateDynamicText(text);
}

String appLanguageCode(material.BuildContext context) =>
    AppLanguageScope.languageCodeOf(context);

String _translateDynamicText(String text) {
  if (text.startsWith('Belum yakin (')) {
    return text.replaceFirst('Belum yakin (', 'Uncertain (');
  }
  if (text.startsWith('Pengenalan belum tersimpan: ')) {
    return 'Onboarding was not saved: ${text.substring('Pengenalan belum tersimpan: '.length)}';
  }
  if (text.startsWith('Semua ') &&
      text.endsWith(' lencana terbuka! Pencapaian luar biasa!')) {
    final count = text.substring('Semua '.length, text.indexOf(' lencana'));
    return 'All $count badges unlocked! An amazing achievement!';
  }
  if (text.startsWith('Streak latihan, huruf dicoba')) {
    return 'Practice streak, letters tried, and 5 badges';
  }
  if (text.startsWith('Huruf J dan Z memakai gerakan')) {
    return 'Letters J and Z use movement, so they are not scored by the static image model.';
  }
  if (text.startsWith('Bentuk tangan huruf ')) {
    return text.replaceFirst('Bentuk tangan huruf ', 'Hand shape for letter ');
  }
  if (text.startsWith('Huruf ') && text.endsWith(' · membutuhkan gerakan')) {
    return text
        .replaceFirst('Huruf ', 'Letter ')
        .replaceFirst(' · membutuhkan gerakan', ' · requires movement');
  }
  if (text.startsWith('Berikutnya: ')) {
    return text.replaceFirst('Berikutnya: ', 'Next: ');
  }
  if (text.startsWith('Target berikutnya: ')) {
    final title = text.substring('Target berikutnya: '.length);
    return 'Next goal: ${translateAppText(title, 'en')}';
  }
  if (text.startsWith('Kemajuan alfabet: ')) {
    return text
        .replaceFirst('Kemajuan alfabet: ', 'Alphabet progress: ')
        .replaceAll(' huruf · ', ' letters · ')
        .replaceAll(' selesai', ' complete');
  }
  if (text.startsWith('Sesi latihan aktif · ')) {
    final match = RegExp(r'^Sesi latihan aktif · (\d+) item$').firstMatch(text);
    if (match != null) {
      final count = int.parse(match[1]!);
      return 'Active practice session · $count ${count == 1 ? 'item' : 'items'}';
    }
    return text.replaceFirst(
      'Sesi latihan aktif · ',
      'Active practice session · ',
    );
  }
  final newLettersMatch = RegExp(r'^(\d+) huruf baru dipelajari$')
      .firstMatch(text);
  if (newLettersMatch != null) {
    final count = int.parse(newLettersMatch[1]!);
    return '$count new ${count == 1 ? 'letter' : 'letters'} learned';
  }
  final historyItemMatch = RegExp(
    r'^(Latihan bebas|Foto kamera|Upload gambar|Deteksi sebelumnya) · (.+)$',
  ).firstMatch(text);
  if (historyItemMatch != null) {
    final source = _englishTranslations[historyItemMatch[1]!];
    if (source != null) {
      return '$source · ${historyItemMatch[2]}';
    }
  }
  if (text.startsWith('Kuasai seluruh 24 huruf · sisa ')) {
    return text
        .replaceFirst(
          'Kuasai seluruh 24 huruf · sisa ',
          'Master all 24 letters · ',
        )
        .replaceFirst(' huruf!', ' letters left!');
  }
  if (text.startsWith('Lihat semua · ')) {
    return text.replaceFirst('Lihat semua · ', 'View all · ');
  }
  if (text.startsWith('Keyakinan model: ')) {
    return text.replaceFirst('Keyakinan model: ', 'Model confidence: ');
  }
  if (text.startsWith('Rata-rata keyakinan huruf: ')) {
    return text.replaceFirst(
      'Rata-rata keyakinan huruf: ',
      'Average letter confidence: ',
    );
  }
  if (text.startsWith('Lanjut Latihan · Huruf ')) {
    return text.replaceFirst(
      'Lanjut Latihan · Huruf ',
      'Continue Practice · Letters ',
    );
  }
  if (text.startsWith('Huruf ') && text.endsWith(' dipelajari')) {
    final letters = text.substring(
      'Huruf '.length,
      text.length - ' dipelajari'.length,
    );
    return '${letters.length == 1 ? 'Letter' : 'Letters'} $letters learned';
  }
  final badgeCountMatch = RegExp(r'^(\d+) dari (\d+) lencana diraih$')
      .firstMatch(text);
  if (badgeCountMatch != null) {
    return '${badgeCountMatch[1]} of ${badgeCountMatch[2]} badges earned';
  }
  final badgeSessionProgressMatch = RegExp(r'^(\d+) / (\d+) sesi selesai$')
      .firstMatch(text);
  if (badgeSessionProgressMatch != null) {
    return '${badgeSessionProgressMatch[1]} / ${badgeSessionProgressMatch[2]} sessions complete';
  }
  final badgeLetterProgressMatch = RegExp(r'^(\d+) / (\d+) huruf · sisa (\d+)$')
      .firstMatch(text);
  if (badgeLetterProgressMatch != null) {
    return '${badgeLetterProgressMatch[1]} / ${badgeLetterProgressMatch[2]} letters · ${badgeLetterProgressMatch[3]} left';
  }
  final badgeStreakProgressMatch = RegExp(
    r'^(\d+) / (\d+) huruf · (\d+) / (\d+) hari$',
  ).firstMatch(text);
  if (badgeStreakProgressMatch != null) {
    return '${badgeStreakProgressMatch[1]} / ${badgeStreakProgressMatch[2]} letters · ${badgeStreakProgressMatch[3]} / ${badgeStreakProgressMatch[4]} days';
  }
  if (text == 'Sesi pertama selesai') return 'First session complete';
  final badgeAchievementMatch = RegExp(r'^Pencapaian (\d+) huruf tercapai$')
      .firstMatch(text);
  if (badgeAchievementMatch != null) {
    return '${badgeAchievementMatch[1]}-letter milestone reached';
  }
  if (text == 'Seluruh 24 huruf dikuasai') {
    return 'All 24 letters mastered';
  }
  if (text == 'Semua huruf + streak 7 hari tercapai') {
    return 'All letters + 7-day streak achieved';
  }
  if (text.startsWith('Hapus hasil "') && text.contains('" pada ')) {
    return text
        .replaceFirst('Hapus hasil "', 'Delete result "')
        .replaceFirst('" pada ', '" from ');
  }
  final streakMatch = RegExp(r'^Streak (\d+) Hari$').firstMatch(text);
  if (streakMatch != null) return '${streakMatch[1]}-day streak';
  final streakCongratsMatch = RegExp(r'^Streak (\d+) hari\. Keren!$')
      .firstMatch(text);
  if (streakCongratsMatch != null) {
    return '${streakCongratsMatch[1]}-day streak. Great job!';
  }
  final sessionXpMatch = RegExp(r'^(\d+) XP · (\d+) sesi$').firstMatch(text);
  if (sessionXpMatch != null) {
    return '${sessionXpMatch[1]} XP · ${sessionXpMatch[2]} sessions';
  }
  final imageNumberMatch = RegExp(r'^Gambar (\d+)$').firstMatch(text);
  if (imageNumberMatch != null) return 'Image ${imageNumberMatch[1]}';
  final progressTotalMatch = RegExp(
    r'^Total (\d+) XP · Target harianmu tercapai\.$',
  ).firstMatch(text);
  if (progressTotalMatch != null) {
    return 'Total ${progressTotalMatch[1]} XP · Daily goal achieved.';
  }
  if (text.startsWith('LIVE STREAM DETEKSI ISYARAT')) {
    return 'LIVE SIGN DETECTION STREAM';
  }
  if (text.startsWith('LIVE STREAM UJI HURUF ')) {
    return text.replaceFirst('LIVE STREAM UJI HURUF ', 'LIVE LETTER TEST ');
  }
  if (text.startsWith('MODE UJI: HURUF ')) {
    return text.replaceFirst('MODE UJI: HURUF ', 'TEST MODE: LETTER ');
  }
  if (text == 'MODE: LATIHAN BEBAS') return 'MODE: FREE PRACTICE';
  final learnedMatch = RegExp(r'^(\d+) dari (\d+) huruf dipelajari$')
      .firstMatch(text);
  if (learnedMatch != null) {
    return '${learnedMatch[1]} of ${learnedMatch[2]} letters learned';
  }
  final badgeProgressMatch = RegExp(
    r'^(\d+) diraih · (\d+) petualangan menanti$',
  ).firstMatch(text);
  if (badgeProgressMatch != null) {
    return '${badgeProgressMatch[1]} earned · ${badgeProgressMatch[2]} adventures await';
  }
  if (text.endsWith(' XP didapatkan!')) {
    return text.replaceFirst(' didapatkan!', ' earned!');
  }
  if (text.startsWith('Tidak dapat membuka gambar: ')) {
    return 'Unable to open image: ${text.substring('Tidak dapat membuka gambar: '.length)}';
  }
  if (text.startsWith('Gagal memproses: ')) {
    final reason = text.substring('Gagal memproses: '.length);
    return 'Processing failed: ${_englishTranslations[reason] ?? reason}';
  }
  final processingImage = RegExp(r'^Memproses gambar (\d+)\.\.\.$')
      .firstMatch(text);
  if (processingImage != null) {
    return 'Processing image ${processingImage[1]}...';
  }
  if (text.startsWith('Huruf ')) {
    return text.replaceFirst('Huruf ', 'Letter ');
  }
  if (text.startsWith('Target: Huruf ')) {
    return text.replaceFirst('Target: Huruf ', 'Target: Letter ');
  }
  return text;
}

const _englishTranslations = <String, String>{
  '24 huruf statis • Deteksi di perangkat':
      '24 static letters • On-device detection',
  'Ambil foto': 'Take photo',
  'Ambil ulang': 'Retake',
  'Ambil ulang foto dengan seluruh jari terlihat, lalu pilih foto barunya.':
      'Retake the photo with all fingers visible, then select the new photo.',
  'Ambil ulang dengan tangan lebih jelas dan pencahayaan cukup.':
      'Retake with your hand clearer and with enough lighting.',
  'Area Tangan Terlihat Jelas & Tidak Terpotong':
      'Keep Your Hand Clear and Fully in Frame',
  'Agar model AI dapat mendeteksi tangan dengan akurat':
      'For accurate hand detection by the AI model',
  'Akurasi yang diberikan belum tentu 100% benar pada setiap kondisi pencahayaan atau sudut pengambilan.': 'Results may not be 100% accurate under every lighting condition or camera angle.',
  'Pastikan untuk selalu melakukan cek manual di halaman Kamus Isyarat jika hasil deteksi terasa meragukan atau tidak sesuai.': 'Always manually verify results in the Sign Dictionary if a detection seems uncertain or incorrect.',
  'Jadikan hasil deteksi sebagai sarana latihan dan evaluasi, bukan tolok ukur mutlak.': 'Use detection results for practice and evaluation, not as an absolute measure.',
  'Banyak gambar': 'Multiple images',
  'Beralih ke tema gelap': 'Switch to dark theme',
  'Beralih ke tema terang': 'Switch to light theme',
  'Berbagai mode latihan dan pembelajaran yang tersedia':
      'Explore the available practice and learning modes',
  'Gunakan kamera secara langsung untuk melatih pose tangan dengan evaluasi instan berbasis kecerdasan buatan (AI).': 'Use your camera to practice hand poses with instant AI-powered feedback.',
  'Peragakan gerakan huruf secara bebas tanpa batas waktu. Sistem akan mengenali dan merangkai huruf demi huruf yang berhasil diperagakan secara berkelanjutan.': 'Practice letter gestures freely with no time limit. The system recognizes and continuously strings together each letter you sign.',
  'Pilih satu huruf target yang ingin diuji melalui menu dropdown (misal: Huruf A). Sistem memvalidasi apakah bentuk tangan Anda sudah sesuai dengan target tersebut.': 'Choose a target letter from the dropdown (for example, letter A). The system checks whether your hand shape matches the target.',
  'Deteksi mencakup 24 huruf alfabet statis. J dan Z memerlukan pengenalan gerakan tangan.': 'Detection supports 24 static alphabet letters. J and Z require hand movement recognition.',
  'Ambil foto pose tangan dengan tombol rana, lalu ketuk Deteksi. Aplikasi menampilkan huruf jika prediksi crop sepakat.': 'Take a photo of your hand pose, then tap Detect. The app shows a letter when the image crops agree on the prediction.',
  'Unggah foto tangan dari galeri perangkat Anda. Mendukung upload satu gambar maupun banyak gambar sekaligus (batch) untuk evaluasi cepat.': 'Upload hand photos from your device gallery. You can upload one or multiple images at once for quick evaluation.',
  'Setiap kali Anda selesai melakukan deteksi (baik melalui video, foto, maupun upload), hasilnya akan otomatis tersimpan ke halaman Riwayat Deteksi. Anda dapat membuka kembali rekaman latihan, melihat tanggal, sumber deteksi, dan skor keyakinan kapan saja.': 'Each detection result—whether from video, a photo, or an upload—is automatically saved to Detection History. Revisit practice recordings and view the date, source, and confidence score anytime.',
  'Menampilkan contoh visual bentuk dan posisi jari tangan untuk seluruh huruf dari A sampai Z. Dilengkapi petunjuk deskriptif cara membentuk setiap huruf sebagai referensi belajar Anda.': 'View hand shape and finger-position examples for every letter from A to Z, with descriptive instructions for forming each letter.',
  'Aplikasi mencatat secara lokal berapa kali Anda mencoba dan huruf apa saja yang telah dipelajari. Dapatkan lencana prestasi sesuai tingkat penguasaan Anda:': 'The app locally tracks your attempts and the letters you have learned. Earn achievement badges as you progress:',
  'Didapat setelah menyelesaikan sesi latihan/deteksi pertama kali.':
      'Earned after completing your first practice or detection session.',
  'Didapat saat sudah mencoba dan mempelajari minimal 5 huruf berbeda.':
      'Earned after practicing and learning at least 5 different letters.',
  'Didapat saat sudah mencoba dan mempelajari minimal 15 huruf alfabet.':
      'Earned after practicing and learning at least 15 letters.',
  'Didapat saat sudah melatih seluruh 24 huruf alfabet yang didukung.':
      'Earned after practicing all 24 supported letters.',
  'Didapat jika berhasil menguasai seluruh huruf sekaligus mencapai streak 7 hari latihan berturut-turut.':
      'Earned by mastering every letter and practicing for 7 consecutive days.',
  'Gunakan aplikasi di ruangan dengan penerangan yang baik dan merata. Hindari kondisi remang-remang atau backlight (sumber cahaya kuat berada tepat di belakang Anda).': 'Use the app in a well-lit room with even lighting. Avoid dim conditions or backlighting from a strong light source behind you.',
  'Posisikan seluruh telapak tangan dan kelima jari berada utuh di dalam bingkai layar kamera. Jangan sampai bagian jari terpotong tepi layar atau tertutup lengan baju dan aksesoris.': 'Keep your entire palm and all five fingers inside the camera frame. Do not let fingers go out of frame or be covered by sleeves or accessories.',
  'Pilih latar belakang yang polos atau minim distraksi. Hindari background ramai seperti orang berlalu-lalang atau pola dinding yang rumit agar titik-titik tangan (hand landmarks) terdeteksi optimal.': 'Choose a plain, uncluttered background. Avoid busy scenes or complex wall patterns so hand landmarks can be detected accurately.',
  'LatihIsyarat dirancang untuk membantu Anda mempelajari abjad bahasa isyarat (American Sign Language / ASL fingerspelling) melalui teknologi Computer Vision secara praktis langsung dari perangkat Anda.': 'LatihIsyarat helps you learn sign language fingerspelling (American Sign Language / ASL) with practical computer vision technology right on your device.',
  'Buka Kamus': 'Open Dictionary',
  'Beranda': 'Home',
  'Bagus': 'Good',
  'Baru diraih!': 'Just earned!',
  'Batal': 'Cancel',
  'Bebas  •  Target huruf': 'Free practice • Letter target',
  'Belajar Bahasa Isyarat\nMandiri & Interaktif':
      'Learn Sign Language\nIndependently & Interactively',
  'Belajar isyarat, bangun koneksi.': 'Learn signs, build connections.',
  'Belum ada hasil yang cukup yakin': 'No confident results yet',
  'Belum ada riwayat deteksi': 'No detection history yet',
  'Belum ada sesi latihan. Mulai sekarang untuk meraih XP!':
      'No practice sessions yet. Start now to earn XP!',
  'Belum yakin': 'Uncertain',
  'CARI TANGAN': 'SEARCHING FOR HAND',
  'Catatan gestur dinamis': 'Dynamic gesture notes',
  'Ganti bahasa': 'Change language',
  'Ganti foto': 'Replace photo',
  'Coba lagi': 'Try again',
  'Deteksi dengan Video (Kamera Real-Time)':
      'Video Detection (Real-Time Camera)',
  'Deteksi dari Foto (Mode Foto)': 'Photo Detection (Photo Mode)',
  'Deteksi dari Upload Gambar': 'Detection from Uploaded Images',
  'Fitur-Fitur Utama': 'Main Features',
  'Ganti kamera': 'Switch camera',
  'Kembali': 'Back',
  'Latar Belakang Sederhana & Tidak Ramai':
      'Use a Simple, Uncluttered Background',
  'Lihat Riwayat': 'View History',
  'Luar Biasa': 'Excellent',
  'Mustahil': 'Impossible',
  'Mustahil (Tingkat Tertinggi)': 'Impossible (Highest Level)',
  'Mode Latihan Bebas': 'Free Practice Mode',
  'Mode Uji per Huruf': 'Test One Letter at a Time',
  'Pencahayaan yang Terang & Cukup': 'Use Bright, Sufficient Lighting',
  'Riwayat Deteksi': 'Detection History',
  'Riwayat Deteksi Otomatis': 'Automatic Detection History',
  'Sempurna': 'Perfect',
  'Sistem Gamifikasi & Koleksi Lencana':
      'Gamification System & Badge Collection',
  'Terus Belajar': 'Keep Learning',
  'Tips & Rekomendasi Penggunaan': 'Tips & Recommendations',
  'Tutup': 'Close',
  '24 Abjad Didukung (Tanpa J & Z)': '24 Letters Supported (Excluding J & Z)',
  'Kamus Isyarat Lengkap (A–Z)': 'Complete Sign Dictionary (A–Z)',
  'Mulai Berlatih Sekarang': 'Start Practicing Now',
  'Lihat semua': 'View all',
  'Temukan gerakan baru': 'Discover new signs',
  'Lihat deteksi sebelumnya': 'View previous detections',
  'Latihan bebas': 'Free Practice',
  'Sumber Media': 'Media Source',
  'Waktu Deteksi': 'Detection Time',
  'Model Deteksi': 'Detection Model',
  'Rata-rata keyakinan huruf': 'Average letter confidence',
  'Keyakinan model': 'Model confidence',
  'DETAIL DETEKSI': 'DETECTION DETAILS',
  'Detail Lencana': 'Badge Details',
  'Detail Pencapaian': 'Achievement Details',
  'Deteksi': 'Detection',
  'Deteksi dari upload': 'Detect from upload',
  'Deteksi diterima': 'Detection accepted',
  'Deteksi Kamera': 'Camera Detection',
  'Diraih': 'Earned',
  'Diraih · Baru': 'Earned · New',
  'Diraih hari ini': 'Earned today',
  'File rekaman': 'Recording file',
  'File gambar tidak ditemukan.': 'Image file not found.',
  'Fitur deteksi, 24 huruf, dan tips akurasi':
      'Detection features, 24 letters, and accuracy tips',
  'Foto': 'Photo',
  'Foto tidak dapat dibuka.': 'The photo could not be opened.',
  'Foto tidak tersedia di perangkat ini.':
      'Photos are unavailable on this device.',
  'GERAKAN': 'GESTURE',
  'Gunakan kamera untuk mengenali gerakan':
      'Use your camera to recognize gestures',
  'Gunakan Model Terpilih': 'Use Selected Model',
  'Gunakan satu tangan dengan seluruh jari terlihat dan latar belakang sederhana.':
      'Use one hand with all fingers visible against a simple background.',
  'Hapus': 'Delete',
  'Hapus riwayat?': 'Delete history?',
  'Hapus semua riwayat?': 'Delete all history?',
  'HASIL DETEKSI': 'DETECTION RESULTS',
  'Hasil foto ditampilkan.': 'Photo results are shown here.',
  'Hasil foto tersimpan di riwayat.': 'Photo results are saved in history.',
  'Hasil yang disimpan akan muncul di sini.': 'Saved results will appear here.',
  'JPG, PNG, dan format gambar yang didukung':
      'JPG, PNG, and other supported image formats',
  'Jauhkan tangan dari wajah dan badan. Tampilkan semua jari dengan cahaya merata.': 'Keep your hand away from your face and body. Show all fingers in even lighting.',
  'Kamera belum siap.': 'Camera is not ready.',
  'Kamera dinonaktifkan untuk pengujian.': 'Camera is disabled for testing.',
  'Kamera': 'Camera',
  'Kamus': 'Dictionary',
  'Kamu sudah latihan hari ini. Pertahankan streak besok!':
      'You practiced today. Keep your streak going tomorrow!',
  'Kamus Isyarat': 'Sign Dictionary',
  'KAMUS ISYARAT ASL': 'ASL SIGN DICTIONARY',
  'PANDUAN ASL': 'ASL GUIDE',
  'Huruf statis': 'Static letter',
  'Kepalkan tangan, ibu jari di sisi luar.':
      'Make a fist with your thumb on the outside.',
  'Empat jari lurus rapat, ibu jari menutup telapak.': 'Hold four fingers straight and together, with your thumb across your palm.',
  'Lengkungkan semua jari seperti bentuk huruf C.':
      'Curve all your fingers into the shape of the letter C.',
  'Telunjuk ke atas, ujung jari lain bertemu ibu jari.': 'Point your index finger up and bring the other fingertips to your thumb.',
  'Tekuk semua jari ke telapak, ibu jari di depannya.':
      'Curl all your fingers into your palm, with your thumb in front.',
  'Telunjuk dan ibu jari membentuk lingkaran; tiga jari ke atas.': 'Make a circle with your index finger and thumb; point the other three fingers up.',
  'Telunjuk dan ibu jari mengarah ke samping, jari lain ditekuk.': 'Point your index finger and thumb sideways, with the other fingers curled.',
  'Telunjuk dan jari tengah rapat mengarah ke samping.':
      'Point your index and middle fingers sideways, held together.',
  'Kelingking ke atas, jari lainnya mengepal.':
      'Point your little finger up and curl the other fingers into a fist.',
  'Mulai dari bentuk I lalu gerakkan kelingking membentuk J.':
      'Start with the I handshape, then move your little finger to trace a J.',
  'Telunjuk dan jari tengah terbuka; ibu jari di antaranya.':
      'Spread your index and middle fingers, with your thumb between them.',
  'Telunjuk ke atas dan ibu jari ke samping membentuk L.':
      'Point your index finger up and thumb sideways to form an L.',
  'Ibu jari terselip di bawah tiga jari yang ditekuk.':
      'Tuck your thumb under three curled fingers.',
  'Ibu jari terselip di bawah dua jari yang ditekuk.':
      'Tuck your thumb under two curled fingers.',
  'Semua ujung jari bertemu ibu jari membentuk O.':
      'Bring all your fingertips to your thumb to form an O.',
  'Bentuk K diputar hingga mengarah ke bawah.':
      'Rotate the K handshape so it points downward.',
  'Bentuk G diputar hingga mengarah ke bawah.':
      'Rotate the G handshape so it points downward.',
  'Telunjuk dan jari tengah ke atas lalu disilangkan.':
      'Point your index and middle fingers up and cross them.',
  'Kepalkan tangan, ibu jari melintang di depan jari.':
      'Make a fist with your thumb crossing in front of your fingers.',
  'Kepalkan tangan, ibu jari keluar di antara telunjuk dan jari tengah.':
      'Make a fist with your thumb between your index and middle fingers.',
  'Telunjuk dan jari tengah lurus serta rapat.':
      'Hold your index and middle fingers straight and together.',
  'Telunjuk dan jari tengah lurus serta terbuka.':
      'Hold your index and middle fingers straight and apart.',
  'Telunjuk, tengah, dan manis lurus serta terbuka.':
      'Hold your index, middle, and ring fingers straight and apart.',
  'Telunjuk ditekuk seperti kait, jari lain mengepal.':
      'Curl your index finger like a hook and make a fist with the others.',
  'Ibu jari dan kelingking terbuka, tiga jari lain ditekuk.':
      'Extend your thumb and little finger while curling the other three.',
  'Gunakan telunjuk untuk menggambar bentuk Z di udara.':
      'Use your index finger to trace a Z in the air.',
  'Foto kamera': 'Camera photo',
  'Deteksi sebelumnya': 'Previous detection',
  'Pelajari 5 huruf alfabet.': 'Learn 5 letters of the alphabet.',
  'Pelajari 15 huruf alfabet.': 'Learn 15 letters of the alphabet.',
  'Kuasai seluruh 24 huruf alfabet.': 'Master all 24 letters of the alphabet.',
  'Kuasai seluruh 24 huruf + streak 7 hari.':
      'Master all 24 letters and maintain a 7-day streak.',
  'Kamu telah mempelajari 5 huruf alfabet. Selangkah lebih dekat untuk berkomunikasi dengan lancar.': 'You have learned 5 letters of the alphabet. You are one step closer to communicating fluently.',
  'Kamu telah mempelajari 15 huruf alfabet. Itu 15 cara baru untuk terhubung.': 'You have learned 15 letters of the alphabet. That is 15 new ways to connect.',
  'Kamu telah mempelajari seluruh 24 huruf alfabet. Dedikasi dan penguasaan sejati!': 'You have learned all 24 letters of the alphabet. That is true dedication and mastery!',
  'Kamu telah menguasai seluruh 24 huruf dan mempertahankan streak 7 hari. Sungguh pencapaian legendaris!': 'You have mastered all 24 letters and maintained a 7-day streak. What a legendary achievement!',
  'Kenali kawan belajarmu. Setiap lencana merayakan satu langkah maju.':
      'Meet your learning companion. Every badge celebrates a step forward.',
  'Keyakinan model adalah skor prediksi, bukan jaminan hasil pasti benar.':
      'Model confidence is a prediction score, not a guarantee of correctness.',
  'Lanjut': 'Continue',
  'Lanjut latihan': 'Continue practicing',
  'Latihan kecil. Pencapaian besar.': 'Small practice. Big achievements.',
  'LENCANA BARU DIRAIH': 'NEW BADGE EARNED',
  'LENCANA BERIKUTNYA': 'NEXT BADGE',
  'Lencana Pencapaian': 'Achievement Badges',
  'Lencana Saya': 'My Badges',
  'LENCANA TERBUKA': 'UNLOCKED BADGES',
  'LENCANA TERKUNCI': 'LOCKED BADGES',
  'Lewati': 'Skip',
  'Lihat detail lencana': 'View badge details',
  'Lihat lencana barumu': 'View your new badge',
  'Lihat lencana saya': 'View my badges',
  'Lihat progres belajar': 'View learning progress',
  'Lihat seberapa jauh kamu berkembang!': 'See how far you have come!',
  'Mau mulai dari mana?': 'Where would you like to start?',
  'Memeriksa saran kata via AI...': 'Checking word suggestions with AI...',
  'Memproses gambar...': 'Processing image...',
  'Memproses foto...': 'Processing photo...',
  'Memproses...': 'Processing...',
  'Mengambil foto...': 'Taking photo...',
  'Menyiapkan deteksi...': 'Preparing detection...',
  'Menyimpan hasil...': 'Saving results...',
  'Semua deteksi': 'All detections',
  'Upload gambar': 'Uploaded image',
  'Minta Izin Kamera Lagi': 'Request Camera Permission Again',
  'MODEL AI': 'AI MODEL',
  'Model AI dibangun menggunakan algoritma visi komputer yang memberikan estimasi berdasarkan kecocokan pola tangan. Oleh karena itu:': 'The AI model uses computer vision to estimate results by matching hand patterns. Therefore:',
  'Model Bisa Saja Salah Mendeteksi': 'The Model May Misidentify Signs',
  'Model saat ini tidak mengenali huruf ini.':
      'The current model does not recognize this letter.',
  'Mulai Belajar': 'Start Learning',
  'Mulai bicara\ndengan tangan.': 'Start speaking\nwith your hands.',
  'Mulai Latihan Bebas': 'Start Free Practice',
  'Mulai latihan hari ini untuk membangun streak!':
      'Start practicing today to build a streak!',
  'Paham': 'Got it',
  'Panduan Penggunaan': 'User Guide',
  'Pelajari cara belajar & memaksimalkan deteksi':
      'Learn how to practice and get the most from detection',
  'Pencapaian Baru Anda': 'Your New Achievement',
  'PENGENALAN': 'INTRODUCTION',
  'PENTING: DISCLAIMER AKURASI': 'IMPORTANT: ACCURACY DISCLAIMER',
  'Periksa foto, lalu tekan Deteksi. Ambil ulang jika tangan kurang jelas.':
      'Review the photo, then tap Detect. Retake if your hand is unclear.',
  'Perjalanan Alfabetmu': 'Your Alphabet Journey',
  'Perlu foto lebih jelas': 'A clearer photo is needed',
  'Pilih banyak gambar': 'Select multiple images',
  'Pilih foto tangan dari galeri untuk mulai mendeteksi.':
      'Choose hand photos from your gallery to start detecting.',
  'Pilih foto tangan untuk menguji deteksi abjad isyarat. Pastikan posisi jari jelas dan pencahayaan cukup.': 'Choose a hand photo to test sign alphabet detection. Make sure the fingers are clear and lighting is sufficient.',
  'Pilih gambar tangan': 'Choose a hand image',
  'Pilih huruf untuk melihat cara membentuk ejaan jari ASL secara presisi.':
      'Choose a letter to see how to form it precisely in ASL fingerspelling.',
  'Pilih Model AI': 'Choose AI Model',
  'Pilih model yang digunakan untuk deteksi isyarat.':
      'Choose the model used for sign detection.',
  'Posisikan tangan di sini': 'Position your hand here',
  'Prediksi crop berbeda': 'Crops predict differently',
  'Prediksi crop sepakat': 'Crops agree on the prediction',
  'Prediksi belum cukup kuat': 'Prediction confidence is too low',
  'Tangan tidak terdeteksi. Gunakan foto dengan seluruh jari terlihat.':
      'No hand detected. Use a photo with all fingers visible.',
  'Progres Belajar': 'Learning Progress',
  'Progres Belajar & Lencana': 'Learning Progress & Badges',
  'PROGRES LATIHAN': 'PRACTICE PROGRESS',
  'Riwayat': 'History',
  'Riwayat belum dapat dibaca. Coba muat ulang.':
      'History could not be loaded. Try refreshing.',
  'Riwayat gagal dihapus. Coba lagi.': 'Could not delete history. Try again.',
  'Riwayat telah dihapus': 'History deleted',
  'Rumus Sign Language': 'Sign Language Guide',
  'Santai saja. Setiap latihan kecil sangat berarti.':
      'Take your time. Every bit of practice matters.',
  'Saran kata AI (ketuk untuk memilih):':
      'AI word suggestions (tap to select):',
  'Satu gambar': 'Single image',
  'Satu isyarat, satu langkah lebih dekat.': 'One sign, one step closer.',
  'Selesai / Simpan Sesi Latihan': 'Finish / Save Practice Session',
  'Selesai Latihan Huruf': 'Finish Letter Practice',
  'Semua riwayat telah dihapus': 'All history deleted',
  'Belum ada huruf yang terdeteksi pada sesi ini.':
      'No letters were detected in this session.',
  'Belum ada huruf yang terdeteksi.': 'No letters detected yet.',
  '0 XP didapatkan': '0 XP earned',
  'Sesi latihan huruf selesai': 'Letter practice session complete',
  'Sesi Selesai': 'Session Complete',
  'Sesi Terakhir': 'Last Session',
  'Selesaikan sesi latihan pertamamu.': 'Complete your first practice session.',
  'SETIAP GERAKAN PUNYA ARTI': 'EVERY MOVEMENT HAS MEANING',
  'SIAP': 'READY',
  'Simpan hasil': 'Save results',
  'Syarat Membuka Lencana': 'Badge Requirements',
  'Tanda Kecil. Hasil Besar.': 'Small Signs. Big Results.',
  'TANGAN TERDETEKSI': 'HAND DETECTED',
  'Tantangan Menanti!\nTerus Berlatih.':
      'A Challenge Awaits!\nKeep Practicing.',
  'TENTANG APLIKASI': 'ABOUT THE APP',
  'Terdeteksi': 'Detected',
  'Terkunci': 'Locked',
  'Tips hasil akurat': 'Tips for accurate results',
  'Uji Gambar': 'Test Image',
  'Unggah foto tangan dari galeri': 'Upload a hand photo from your gallery',
  'Upload': 'Upload',
  'Upload Foto Isyarat': 'Upload Sign Photo',
  'URUTAN HASIL TANPA SPASI': 'RESULT SEQUENCE WITHOUT SPACES',
  'Video': 'Video',
  'Belajar isyarat, selangkah demi selangkah':
      'Learn sign language, one step at a time',
  'Kenali metode SVM dan HOG': 'Learn about SVM and HOG',
  'Gunakan mode yang paling nyaman': 'Choose the mode that works best for you',
  'Cek hasil dan terus berlatih': 'Review results and keep practicing',
};

class Text extends material.Text {
  const Text(
    super.data, {
    super.key,
    super.style,
    super.strutStyle,
    super.textAlign,
    super.textDirection,
    super.locale,
    super.softWrap,
    super.overflow,
    super.textScaler,
    super.maxLines,
    super.semanticsLabel,
    super.selectionColor,
    super.textWidthBasis,
    super.textHeightBehavior,
  });

  @override
  material.Widget build(material.BuildContext context) {
    final languageCode = AppLanguageScope.languageCodeOf(context);
    final translatedText = translateAppText(data ?? '', languageCode);
    final translatedSemanticsLabel = semanticsLabel == null
        ? null
        : translateAppText(semanticsLabel!, languageCode);
    if (translatedText == data && translatedSemanticsLabel == semanticsLabel) {
      return super.build(context);
    }
    return material.Text(
      translatedText,
      style: style,
      strutStyle: strutStyle,
      textAlign: textAlign,
      textDirection: textDirection,
      locale: locale,
      softWrap: softWrap,
      overflow: overflow,
      textScaler: textScaler,
      maxLines: maxLines,
      semanticsLabel: translatedSemanticsLabel,
      selectionColor: selectionColor,
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior,
    ).build(context);
  }
}

class AppLanguageScope extends material.InheritedWidget {
  const AppLanguageScope({
    super.key,
    required this.languageCode,
    required super.child,
  });

  final String languageCode;

  static String languageCodeOf(material.BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<AppLanguageScope>()
          ?.languageCode ??
      'id';

  @override
  bool updateShouldNotify(AppLanguageScope oldWidget) =>
      languageCode != oldWidget.languageCode;
}
