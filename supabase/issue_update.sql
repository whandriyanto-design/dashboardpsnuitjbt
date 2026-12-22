-- =====================================================================
--  TABEL ISSUE UPDATE — Dashboard Monitoring PSN UIT JBT
-- =====================================================================
--  Jalankan SEKALI di Supabase: SQL Editor → New query → tempel → Run
--  (setelah supabase/setup_auth.sql, karena memakai fungsi public.app_role()).
--
--  - Setiap baris = satu update issue untuk satu proyek.
--  - Kolom "psn" harus SAMA PERSIS dengan nama proyek di view
--    rekap_psn_nonpsn (termasuk spasi di akhir, jika ada).
--  - Issue terakhir = baris dengan "tanggal" paling baru.
--  - Hanya role admin (admin@pln.co.id) yang bisa membaca & menulis.
--    Viewer dan tamu (anon) tidak bisa melihat tabel ini sama sekali.
--  Aman dijalankan berulang kali.
-- =====================================================================

create table if not exists public.issue_update (
  id          bigint generated always as identity primary key,
  psn         text        not null,
  issue       text        not null,
  tanggal     timestamptz not null default now(),
  dibuat_oleh text                 default (auth.jwt() ->> 'email')
);

create index if not exists issue_update_psn_tanggal_idx
  on public.issue_update (psn, tanggal desc);

alter table public.issue_update enable row level security;

revoke all on public.issue_update from anon;
grant select, insert, update, delete on public.issue_update to authenticated;

drop policy if exists issue_update_admin_only on public.issue_update;
create policy issue_update_admin_only on public.issue_update
  for all to authenticated
  using (public.app_role() = 'admin')
  with check (public.app_role() = 'admin');

-- ---------------------------------------------------------------------
-- Contoh menambah issue langsung dari SQL Editor:
--
--   insert into public.issue_update (psn, issue, dibuat_oleh)
--   values ('TOL PEJAGAN PEMALANG', 'Menunggu jadwal padam dari UP2B.', 'admin@pln.co.id');
--
-- Atau lewat Table Editor → issue_update → Insert row
-- (isi psn dan issue; tanggal terisi otomatis).
--
-- Daftar nama proyek yang valid:
--   select psn from public.rekap_psn_nonpsn order by psn;
-- ---------------------------------------------------------------------
