# dashboardpsnuitjbt

Web monitor perkembangan PSN dan Non PSN yang ada di PLN UIT JBT.
Data diadopsi dari link A1 spreadsheet, database menggunakan Supabase (free).

## Struktur

| File | Keterangan |
|---|---|
| `index.html` | Aplikasi tunggal: halaman login → dashboard |
| `gb_background.jpg` | Background animasi halaman login |
| `logo_pln.png` | Logo PLN (login & header dashboard) |
| `supabase/setup_auth.sql` | Skrip SQL untuk akun login, role, dan hak akses (RLS) |
| `supabase/issue_update.sql` | Skrip SQL tabel `issue_update` (kolom Issue Update, khusus admin) |

## Login & hak akses

Aplikasi selalu membuka halaman login terlebih dahulu. Otentikasi memakai **Supabase Auth**,
role disimpan di `app_metadata.role` user Supabase.

| Role | Username | Hak akses |
|---|---|---|
| Admin | `admin@pln.co.id` | Lihat dashboard, tombol *Muat ulang data*, *Unduh CSV*; di database boleh baca + tulis |
| Viewer | `viewer@pln.co.id` | Lihat dashboard saja (read-only) |

Password tidak ditulis di repositori ini karena bersifat publik. Minta ke admin aplikasi.

## Setup Supabase (sekali saja)

1. Buka project Supabase → **SQL Editor** → *New query*.
2. Tempel isi `supabase/setup_auth.sql`, isi password kedua akun di bagian **ISI PASSWORD DI SINI**, lalu **Run**.
   Isi password hanya di SQL Editor, jangan di file ini.
3. Skrip membuat kedua akun, lalu mengunci tabel `summary_kpi`, `rekap_per_upt`,
   `rekap_psn_nonpsn` sehingga hanya user yang sudah login (admin/viewer) yang bisa membaca data;
   akses tanpa login (anon) dicabut.

Mengganti password: isi password baru di skrip yang sama lewat SQL Editor, lalu **Run** lagi. Password yang dibiarkan
kosong tidak mengubah password akun yang sudah ada.

## Kolom Issue Update (khusus admin)

Tabel rekap menampilkan kolom **Issue Update** setelah *Progres Legal*, hanya untuk login admin.
Tiap baris berisi kartu kecil **Issue Terakhir**. Klik kartu untuk membuka pop-up berisi issue terakhir,
riwayat issue, dan form untuk menambah update baru.

Setup (sekali): jalankan `supabase/issue_update.sql` di SQL Editor. Issue juga bisa ditambahkan langsung
di Supabase (Table Editor → `issue_update` → Insert row): isi `psn` (sama persis dengan nama proyek)
dan `issue`; `tanggal` terisi otomatis. Viewer tidak bisa membaca tabel ini (dikunci RLS).
