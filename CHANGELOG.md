# CHANGELOG

## Gate 1 — Fondasi

**Jadi** — Aplikasi Cake & Dessert Catalog berbasis Flutter sudah memiliki alur utama Home → Katalog → Detail Produk → Pesan via WhatsApp. Aplikasi juga memiliki halaman Promo serta alur Login Admin → Admin Panel. Data produk dan promo masih menggunakan data lokal sementara. Navigasi antarhalaman dapat berjalan tanpa crash dan tampilan sudah diuji pada ponsel portrait, landscape, serta jendela lebar.

**Macet** — Selama pengembangan, Android Emulator sempat gagal startup dan tidak terdeteksi oleh Flutter. Proses build juga sempat gagal setelah penambahan `url_launcher` karena masalah Kotlin incremental cache. Selain itu, pengujian menggunakan emulator tablet tidak dilanjutkan karena keterbatasan storage dan resource perangkat, sehingga pengujian layar lebar dilakukan melalui jendela Chrome. Kendala emulator dan build berhasil ditangani dengan membersihkan cache, melakukan clean build, serta menjalankan ulang emulator.

**Keputusan** — Struktur project dipisahkan menjadi `models`, `data`, `screens`, `widgets`, dan `theme` agar tampilan tidak bercampur dengan model dan sumber data. Struktur ini dipilih supaya pengembangan pada Gate 2 lebih mudah ketika data lokal mulai diganti dengan REST API dan penyimpanan lokal. Alternatif menempatkan seluruh kode di `main.dart` tidak digunakan karena akan membuat kode lebih sulit dikelola ketika fitur bertambah.

**AI** — Saya menggunakan AI untuk membantu menyusun struktur awal project, memperbaiki beberapa bagian kode Flutter, merapikan tampilan responsif, serta membantu ketika terjadi error pada emulator, Gradle, dan testing. Salah satu prompt yang saya gunakan adalah: "oke yuk lanjutin untuk gate 1 ini". Setelah menerima hasilnya, saya menyesuaikan sendiri alur aplikasi, tampilan MILKY Bakery, data produk, login admin, dan navigasi agar sesuai dengan konsep aplikasi dan kebutuhan Gate 1. Saya juga menjalankan serta mengecek kembali hasil implementasinya di emulator untuk memastikan fitur berjalan dan kode yang digunakan dapat saya pahami.

**Tanggapan Peer Review:** Saran untuk memusatkan fungsi format harga saya terima dan sudah diperbaiki dengan memindahkan fungsi format harga ke `lib/utils/price_formatter.dart` agar dapat digunakan bersama oleh beberapa screen.

**Video Demo:** [YouTube Unlisted](https://youtu.be/lJMOfEwzXjk)

---

## Gate 2 — Data

**Jadi** — Aplikasi Cake & Dessert Catalog sudah terhubung dengan backend Laravel melalui REST API dan database MySQL. Data produk dapat dibaca dari server, ditambahkan, dan dihapus melalui aplikasi Flutter. Sistem autentikasi admin sudah menggunakan register, login, dan token Laravel Sanctum yang disimpan menggunakan `flutter_secure_storage`, sehingga sesi login tetap tersimpan setelah aplikasi ditutup dan dibuka kembali. Aplikasi juga menggunakan SQLite sebagai penyimpanan lokal agar data produk yang sebelumnya sudah dimuat tetap dapat dibaca ketika perangkat offline. Perubahan produk yang dilakukan saat offline disimpan dalam antrean `pending_operations` dan dapat disinkronkan kembali ke server ketika koneksi tersedia.

**Macet** — Selama pengerjaan Gate 2 terdapat beberapa kendala, seperti koneksi Flutter ke Laravel melalui Android Emulator, penyimpanan token yang awalnya belum bertahan setelah aplikasi ditutup, error ADB ketika emulator terdeteksi sebagai `unauthorized`, serta error lifecycle pada dialog tambah produk. Selain itu, pengujian REST API dan skenario offline membutuhkan penyesuaian antara data server, cache SQLite, dan antrean perubahan lokal. Kendala tersebut ditangani dengan menggunakan alamat `10.0.2.2` untuk mengakses server lokal dari emulator, menyesuaikan konfigurasi Android dan secure storage, melakukan restart ADB dan emulator, serta memperbaiki pengelolaan controller pada dialog.

**Keputusan** — Aplikasi menggunakan Laravel REST API dengan MySQL sebagai sumber data server, sedangkan SQLite digunakan sebagai cache lokal. Pola repository digunakan sebagai penghubung antara REST API dan penyimpanan lokal agar screen tidak berinteraksi langsung dengan sumber data. Untuk perubahan saat offline, digunakan tabel `pending_operations` sebagai antrean operasi create dan delete. Ketika koneksi tersedia kembali, operasi tersebut dikirim ke server dan dihapus dari antrean setelah berhasil disinkronkan. Pendekatan ini dipilih karena Gate 2 tidak mewajibkan sinkronisasi dua arah secara penuh, tetapi perubahan yang dilakukan saat offline tidak boleh hilang.

**Strategi Konflik** — Ketika terdapat perubahan lokal yang dibuat saat perangkat offline, perubahan tersebut diprioritaskan untuk tetap disimpan di SQLite dan dicatat dalam `pending_operations`. Selama masih terdapat operasi yang berstatus pending, aplikasi mempertahankan data lokal agar perubahan pengguna tidak tertimpa oleh data server. Setelah koneksi tersedia dan sinkronisasi berhasil, operasi pending dikirim ke REST API, data lokal diperbarui menggunakan hasil dari server, kemudian operasi tersebut dihapus dari antrean. Dengan strategi ini, data server menjadi sumber utama setelah sinkronisasi berhasil, sedangkan perubahan lokal tetap dipertahankan selama belum berhasil dikirim. Gate 2 ini belum menerapkan resolusi konflik dua arah secara penuh karena fokus implementasi adalah memastikan perubahan saat offline tidak hilang.

**AI** — Saya menggunakan AI untuk membantu menyusun integrasi Flutter dengan REST API Laravel, merancang penyimpanan lokal menggunakan SQLite, membuat mekanisme antrean perubahan offline, memperbaiki error autentikasi dan emulator, serta melakukan review kode selama pengujian Gate 2. Salah satu prompt yang saya gunakan adalah: "bantu lanjutkan Gate 2 agar data tetap bisa dibaca saat offline dan perubahan tidak hilang ketika koneksi kembali." Hasil dari AI tidak langsung digunakan tanpa pengecekan. Saya menjalankan `flutter analyze`, menguji fitur satu per satu pada emulator, memeriksa hasil REST API melalui browser, serta melakukan pengujian kondisi offline, sinkronisasi, session expired, validasi server, server tidak tersedia, dan operasi delete untuk memastikan implementasi berjalan sesuai kebutuhan.

**Pengujian Utama Gate 2:**

- Register dan login admin berhasil melalui REST API.
- Token autentikasi tersimpan dan sesi tetap aktif setelah aplikasi ditutup dan dibuka kembali.
- Data produk berhasil dibaca dari Laravel/MySQL.
- Produk yang telah dimuat tetap dapat dibaca ketika perangkat offline.
- Produk dapat dibuat ketika offline dan tersimpan sebagai pending operation.
- Pending operation berhasil disinkronkan ke server setelah koneksi kembali.
- Produk berhasil dihapus melalui REST API dari aplikasi Flutter.
- Session expired menampilkan pesan khusus dan mengarahkan pengguna untuk login kembali.
- Validasi server HTTP 422 menampilkan pesan bahwa data ditolak server.
- Ketika server tidak tersedia, aplikasi tidak crash dan data cache tetap dapat dibaca.
- File `.env` backend tidak masuk repository dan tidak ditemukan secret autentikasi pada source code.

**Video Demo:** [YouTube Unlisted](https://youtu.be/XZf-gwXMX0U)