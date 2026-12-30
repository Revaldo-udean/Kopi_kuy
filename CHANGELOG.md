# Changelog - DAYATHREE Frontend

## 2026-12-30 - Stok Checker dan permintaan stok Rider

Frontend: `6532b52` | Backend pendamping: `c91b816`

### Fitur baru

- **03 - Saldo gerobak (`6405a47`).** Rider bisa melihat sisa stok
  dari lokasi gerobak yang ditugaskan, langsung di form permintaan.
  Jumlah yang ditahan tidak dihitung sebagai stok tersedia.
- **04 - Salin pesanan kemarin (`db1f283`).** Untuk pesanan besok,
  Rider bisa menyalin pesanan TOMORROW terbaru yang tidak ditolak,
  dibuat kemarin menurut WIB, dan sesuai Rider serta gerobaknya.
  Kalau jumlah diedit saat riwayat dimuat, hasil salinan tidak
  menimpa edit tersebut. Tanggal contoh di banner dihapus.
- **05 - Titik antar (`8dc44a9`).** Refill dan pesanan besok
  mewajibkan titik antar. Form merapikan spasi, menolak isian kosong
  atau lebih dari 200 karakter, dan tidak lagi menampilkan lokasi demo
  sebagai pengganti lokasi yang tidak tersedia di pelacakan.

### Perbaikan

- **01B - Stok gudang Checker (`4446aac`).** Saldo mengikuti gudang
  yang ditugaskan. Input stok memeriksa lokasi, saldo, dan sesi.
  Progres penyimpanan dicatat agar permintaan yang belum terkonfirmasi
  bisa dilanjutkan tanpa mengirim ulang seluruh antrean. Pengiriman
  ganda saat proses simpan berlangsung diblokir.
- **02 - Status refill (`cb89d1c`).** Konfirmasi penerimaan Rider
  tidak lagi dianggap sebagai penyelesaian akhir. Aplikasi menunggu
  Checker menyelesaikan refill sebelum melaporkan stok selesai diproses.
- **06 - Cek sebelum kirim (`25370b6`).** Form memeriksa ulang akun,
  penugasan, gerobak, dan lokasi stok sebelum mengirim permintaan.
- **07 - Draft saat refresh (`efe0cd4`).** Refresh stok tidak boleh
  memindahkan draft ke penugasan baru. Jika penugasan berubah, Rider
  harus membuka form baru. Penyalinan riwayat yang masih berjalan
  dibatalkan bila versi stok berubah.
- **08B - Pengiriman draft (`6532b52`).** Form mengirim tiga ID dari
  penugasan awal, memeriksa perubahan form selama verifikasi, dan
  menjelaskan bahwa pesanan tidak tersimpan jika server mengembalikan
  HTTP 409 RIDER_ASSIGNMENT_CHANGED.

### Kompatibilitas

Gunakan dengan backend `c91b816`. Untuk REFILL dan TOMORROW, frontend
mengirim `expectedAssignmentId`, `expectedCartId`, dan
`expectedLocationId`. ID lokasi stok berbeda dari titik antar yang
diketik Rider. Backend lama menolak field tambahan ini.

### Verifikasi dan batasan

- Sepuluh pengujian guard stok Checker lulus pada PATCH 01B.
  Belum ada hasil pengulangan seluruh suite setelah PATCH 08B.
- Uji stok masuk Checker mencatat tepat satu mutasi Ice Chocolate:
  stok fisik 140 menjadi 141, stok ditahan tetap 0.
- Analyzer file Rider pada PATCH 08B hanya melaporkan satu info
  deprecation Material yang sudah ada. UI web dilaporkan tampil normal.
- Salin pesanan kemarin hanya mencari dalam 100 entri riwayat dan
  dapat mencakup revisi Checker. Titik antar masih berupa teks bebas.
- QA berikutnya: ubah penugasan saat draft terbuka dan saat pengiriman;
  pastikan pesanan tidak masuk ke gerobak baru. Verifikasi juga alur
  REFILL sampai Checker menyelesaikannya dan pesanan TOMORROW.
