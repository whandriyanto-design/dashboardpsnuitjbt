-- =====================================================================
--  SETUP OTENTIKASI & OTORISASI — Dashboard Monitoring PSN UIT JBT
-- =====================================================================
--  Jalankan seluruh skrip ini SEKALI di Supabase:
--    Dashboard Supabase → SQL Editor → New query → tempel →
--    isi password di bagian "ISI PASSWORD DI SINI" → Run
--
--  PENTING: isi password HANYA di SQL Editor Supabase. JANGAN menyimpan
--  password di file ini, karena repositori GitHub-nya publik.
--
--  Skrip ini:
--   1. Membuat 2 akun login di Supabase Auth (atau memperbarui jika sudah ada)
--        admin   : admin@pln.co.id   → role 'admin'
--        viewer  : viewer@pln.co.id  → role 'viewer'
--      Role disimpan di app_metadata.role (tidak bisa diubah sendiri oleh user).
--   2. Membuat fungsi public.app_role() untuk membaca role dari JWT.
--   3. Mengunci tabel/view dashboard:
--        - anon (belum login)     : TIDAK bisa membaca data
--        - viewer & admin (login) : bisa membaca (SELECT)
--        - admin                  : juga boleh INSERT / UPDATE / DELETE
--                                   (hanya berlaku bila objeknya TABEL)
--  Skrip aman dijalankan berulang kali. Password yang dibiarkan kosong ('')
--  tidak mengubah password akun yang sudah ada.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. AKUN LOGIN
-- ---------------------------------------------------------------------
create extension if not exists pgcrypto with schema extensions;

create or replace function pg_temp.upsert_dashboard_user(p_email text, p_password text, p_role text)
returns void
language plpgsql
as $$
declare
  v_id uuid;
begin
  select id into v_id from auth.users where lower(email) = lower(p_email) limit 1;

  if v_id is null then
    if coalesce(p_password, '') = '' then
      raise exception 'Password untuk % belum diisi. Isi dulu di bagian ISI PASSWORD DI SINI.', p_email;
    end if;

    v_id := gen_random_uuid();
    insert into auth.users (
      instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
      raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
      confirmation_token, email_change, email_change_token_new, recovery_token
    ) values (
      '00000000-0000-0000-0000-000000000000', v_id, 'authenticated', 'authenticated',
      lower(p_email), extensions.crypt(p_password, extensions.gen_salt('bf')), now(),
      jsonb_build_object('provider', 'email', 'providers', jsonb_build_array('email'), 'role', p_role),
      '{}'::jsonb, now(), now(), '', '', '', ''
    );

    insert into auth.identities (
      id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at
    ) values (
      gen_random_uuid(), v_id, v_id::text,
      jsonb_build_object('sub', v_id::text, 'email', lower(p_email), 'email_verified', true),
      'email', now(), now(), now()
    );
  else
    update auth.users
       set encrypted_password = case when coalesce(p_password, '') = '' then encrypted_password
                                     else extensions.crypt(p_password, extensions.gen_salt('bf')) end,
           email_confirmed_at = coalesce(email_confirmed_at, now()),
           raw_app_meta_data  = coalesce(raw_app_meta_data, '{}'::jsonb) || jsonb_build_object('role', p_role),
           updated_at         = now()
     where id = v_id;
  end if;
end;
$$;

-- >>> ISI PASSWORD DI SINI (di antara tanda kutip kosong), hanya di SQL Editor <<<
select pg_temp.upsert_dashboard_user('admin@pln.co.id',  '', 'admin');
select pg_temp.upsert_dashboard_user('viewer@pln.co.id', '', 'viewer');


-- ---------------------------------------------------------------------
-- 2. FUNGSI ROLE (dibaca dari token JWT user yang login)
-- ---------------------------------------------------------------------
create or replace function public.app_role()
returns text
language sql
stable
as $$
  select coalesce(auth.jwt() -> 'app_metadata' ->> 'role', '')
$$;

grant execute on function public.app_role() to authenticated;


-- ---------------------------------------------------------------------
-- 3. HAK AKSES DATA DASHBOARD
-- ---------------------------------------------------------------------
do $$
declare
  obj  text;
  kind char;
  pol  record;
begin
  foreach obj in array array['summary_kpi', 'rekap_per_upt', 'rekap_psn_nonpsn'] loop
    select c.relkind into kind
      from pg_class c join pg_namespace n on n.oid = c.relnamespace
     where n.nspname = 'public' and c.relname = obj;

    if kind is null then
      raise notice 'Lewati: public.% tidak ditemukan', obj;
      continue;
    end if;

    -- tamu (belum login) tidak boleh membaca apa pun
    execute format('revoke all on public.%I from anon', obj);
    -- user login boleh membaca
    execute format('grant select on public.%I to authenticated', obj);

    if kind in ('r', 'p') then
      -- TABEL: aktifkan Row Level Security
      execute format('alter table public.%I enable row level security', obj);

      -- hapus policy lama yang mengizinkan anon / public membaca
      for pol in
        select policyname from pg_policies
         where schemaname = 'public' and tablename = obj
           and (roles && array['anon'::name, 'public'::name])
      loop
        execute format('drop policy %I on public.%I', pol.policyname, obj);
      end loop;

      execute format('drop policy if exists dashboard_select_viewer_admin on public.%I', obj);
      execute format('drop policy if exists dashboard_write_admin on public.%I', obj);

      execute format($p$
        create policy dashboard_select_viewer_admin on public.%I
          for select to authenticated
          using (public.app_role() in ('admin', 'viewer'))
      $p$, obj);

      execute format('grant insert, update, delete on public.%I to authenticated', obj);
      execute format($p$
        create policy dashboard_write_admin on public.%I
          for all to authenticated
          using (public.app_role() = 'admin')
          with check (public.app_role() = 'admin')
      $p$, obj);

      raise notice 'TABEL public.%: RLS aktif (viewer = baca, admin = baca+tulis)', obj;
    else
      -- VIEW: tidak mendukung RLS; cukup dicabut dari anon
      execute format('revoke insert, update, delete on public.%I from authenticated', obj);
      raise notice 'VIEW public.%: anon dicabut, user login boleh SELECT', obj;
    end if;
  end loop;
end
$$;

-- ---------------------------------------------------------------------
-- Cek hasil:
--   select email, raw_app_meta_data ->> 'role' as role from auth.users
--    where email in ('admin@pln.co.id', 'viewer@pln.co.id');
-- ---------------------------------------------------------------------
