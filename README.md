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

## Login & hak akses

Aplikasi selalu membuka halaman login terlebih dahulu. Otentikasi memakai **Supabase Auth**,
role disimpan di `app_metadata.role` user Supabase.

| Role | Username | Password | Hak akses |
|---|---|---|---|
| Admin | `admin@pln.co.id` | `admin123` | Lihat dashboard, tombol *Muat ulang data*, *Unduh CSV*; di database boleh baca + tulis |
| Viewer | `viewer@pln.co.id` | `viewer123` | Lihat dashboard saja (read-only) |

## Setup Supabase (sekali saja)

1. Buka project Supabase → **SQL Editor** → *New query*.
2. Tempel isi `supabase/setup_auth.sql`, lalu **Run**.
3. Skrip membuat kedua akun, lalu mengunci tabel `summary_kpi`, `rekap_per_upt`,
   `rekap_psn_nonpsn` sehingga hanya user yang sudah login (admin/viewer) yang bisa membaca data;
   akses tanpa login (anon) dicabut.

Ganti password default setelah aplikasi dipakai (Supabase → Authentication → Users).
