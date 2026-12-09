# Kopi Jurnal - Mobile App (Flutter & Firebase)

Aplikasi mobile modern, bersih, dan profesional untuk manajemen jaringan gerobak kopi dan sistem POS (Point of Sale) operasional lapangan.

---

## Fitur Utama

### 1. Autentikasi Berbasis Peran (Role-Based Authentication)
- **Login Admin / Pemilik Usaha**: Mengontrol keseluruhan operasional, menu, stok gudang, gerobak, dan laporan penjualan.
- **Login Penjual / Barista Gerobak**: Operasional langsung melayani pesanan, kasir POS, ubah status ketersediaan menu, cek stok gerobak, dan minta tambahan stok.

### 2. Fitur Admin (Pemilik Usaha)
- **Dashboard Penjualan**: KPI omzet harian, transaksi, monitoring status seluruh gerobak, dan menu terlaris.
- **Kelola Menu & Harga**: Tambah, ubah, hapus menu, atur harga jual, HPP, serta persentase profit margin.
- **Kelola Penjual & Gerobak**: Manajemen barista dan penugasan armada gerobak.
- **Monitoring & Distribusi Stok**: Stok gudang pusat, transfer stok ke gerobak, serta persetujuan permintaan refill.
- **Laporan Penjualan**: Filter rentang tanggal, filter gerobak, perbandingan QRIS vs Tunai, dan riwayat transaksi.

### 3. Fitur Penjual (Operasional Lapangan)
- **Dashboard Gerobak**: Info gerobak, status online, omzet hari ini, dan peringatan stok menipis.
- **Mesin Kasir POS**:
  - Filter kategori & pencarian cepat nama menu.
  - Kustomisasi level gula (*Normal, Less Sugar, No Sugar*) & level es (*Normal, Less Ice, Panas*).
  - Floating cart & drawer checkout.
  - Pilihan metode bayar **QRIS** & **Tunai**
  - Auto potong stok gerobak dan cek struk.
- **Katalog & Ketersediaan Menu**: Switch toggle instan menu Tersedia / Habis khusus untuk gerobaknya.
- **Kelola Stok Gerobak**: Monitoring stok cup/menu dan fitur "Minta Stok" (Refill Request ke Gudang).
- **Riwayat Transaksi**: Riwayat struk pesanan hari ini.

---

## 🚀 Cara Menjalankan Aplikasi

1. **Jalankan di Android / iOS Emulator**:
   ```bash
   flutter run
   ```

2. **Jalankan di Chrome**:
   ```bash
   flutter run -d chrome
   ```
