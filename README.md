# Boss Laundry

Aplikasi desktop manajemen laundry berbasis Java Swing dengan database PostgreSQL (Supabase).

Fitur: login multi-role (admin, owner, kasir), master cabang, master layanan, master pelanggan, master user, transaksi laundry, cetak struk PDF, dan laporan.

## Kebutuhan

- JDK 17 atau lebih baru
- Maven 3.x (sudah termasuk di NetBeans)
- Database PostgreSQL: akun [Supabase](https://supabase.com) atau PostgreSQL lokal
- Koneksi internet saat build pertama (untuk download dependency)

## 1. Siapkan database

File `boss_laundry.sql` berisi struktur tabel dan data user awal. Jalankan di database yang masih kosong.

**Supabase**

1. Buat project baru di Supabase.
2. Buka menu **SQL Editor**, klik **New query**.
3. Salin seluruh isi `boss_laundry.sql`, lalu klik **Run**.

**PostgreSQL lokal**

```bash
createdb boss_laundry
psql -d boss_laundry -f boss_laundry.sql
```

## 2. Atur koneksi database

Salin file contoh konfigurasi:

```bash
cp db.properties.example db.properties
```

Lalu isi `db.properties` sesuai database yang dipakai.

Contoh untuk Supabase (lihat di **Project Settings > Database > Connection string > Session pooler**):

```properties
db.host=aws-0-<region>.pooler.supabase.com
db.port=5432
db.database=postgres
db.user=postgres.<project-ref>
db.password=password_database_anda
db.sslmode=require
```

Contoh untuk PostgreSQL lokal:

```properties
db.host=localhost
db.port=5432
db.database=boss_laundry
db.user=postgres
db.password=password_postgres_anda
db.sslmode=disable
```

Aplikasi mencari file konfigurasi di folder tempat aplikasi dijalankan, jadi letakkan `db.properties` di folder utama project. Selain `db.properties`, file `.env` dengan isi yang sama juga dibaca.

## 3. Jalankan aplikasi

**Lewat NetBeans**

1. **File > Open Project**, pilih folder `BossLaundry`.
2. Klik kanan project, pilih **Clean and Build**.
3. Klik **Run Project** (F6).

**Lewat terminal**

```bash
mvn clean package
java -jar target/BossLaundry-1.0-SNAPSHOT.jar
```

Jalankan perintah `java -jar` dari folder utama project supaya `db.properties` terbaca.

## Akun default

| Role  | Username | Password |
|-------|----------|----------|
| Admin | admin    | admin123 |
| Owner | owner    | owner123 |
| Kasir | kasir    | kasir123 |

Akun owner dan kasir terdaftar di cabang Cibinong.

## Struktur folder

```
BossLaundry/
├── boss_laundry.sql          # struktur database + data user awal
├── db.properties.example     # contoh konfigurasi koneksi
├── pom.xml                   # konfigurasi Maven
└── src/main/
    ├── java/
    │   ├── com/mycompany/bosslaundry/BossLaundry.java   # main class
    │   ├── form/      # halaman aplikasi (login, dashboard, master, transaksi, laporan)
    │   ├── koneksi/   # koneksi database dan session login
    │   ├── service/   # logika transaksi, cetak struk, export laporan
    │   └── ui/        # komponen dan tema tampilan
    └── resources/
        ├── image/     # logo dan tanda tangan
        └── report/    # template laporan
```

Struk hasil cetak disimpan di folder `struk/` yang dibuat otomatis saat aplikasi mencetak struk pertama.
