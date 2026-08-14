-- =====================================================================
--  NOVAREA — PETITE CAISSE USINE  ·  Schéma Supabase (Postgres)
--  À exécuter UNE FOIS dans : Supabase → SQL Editor → New query → Run
-- =====================================================================

-- ---------- Extensions ----------
create extension if not exists "pgcrypto";   -- pour gen_random_uuid()

-- =====================================================================
--  PROFILS (rôle des utilisateurs, lié à l'authentification Supabase)
-- =====================================================================
create table if not exists public.profiles (
  id     uuid primary key references auth.users(id) on delete cascade,
  email  text,
  nom    text,
  role   text not null default 'caissier' check (role in ('admin','caissier')),
  created_at timestamptz default now()
);

-- Création automatique du profil à chaque nouvel utilisateur d'auth
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles(id, email, nom, role)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data->>'nom', split_part(new.email,'@',1)),
    coalesce(new.raw_user_meta_data->>'role', 'caissier')
  )
  on conflict (id) do nothing;
  return new;
end; $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Helper : l'utilisateur courant est-il administrateur ?
create or replace function public.is_admin()
returns boolean language sql security definer stable set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin');
$$;

-- =====================================================================
--  CATEGORIES
-- =====================================================================
create table if not exists public.categories (
  id     text primary key,
  nom    text not null,
  actif  boolean not null default true,
  created_at timestamptz default now()
);

-- =====================================================================
--  OPERATIONS (brouillard de caisse)
-- =====================================================================
create table if not exists public.operations (
  id                   text primary key,
  num                  integer,
  type                 text not null check (type in ('entree','sortie')),
  montant              numeric not null,
  categorie_nom        text,
  date_decaissement    date,
  date_facture         date,
  num_facture          text,
  beneficiaire         text,
  description          text,
  motif_sans_facture   text,
  commentaire          text,
  kilometrage          numeric,
  a_piece              boolean default false,
  piece_name           text,
  piece_path           text,
  statut_justificatif  text,
  saisi_par            text,
  created_at           timestamptz default now(),
  updated_at           timestamptz,
  updated_by           text
);
create index if not exists operations_num_idx  on public.operations(num);
create index if not exists operations_date_idx on public.operations(date_decaissement);

-- =====================================================================
--  PERIODES (clôture mensuelle)
-- =====================================================================
create table if not exists public.periods (
  mois       text primary key,        -- format 'AAAA-MM'
  cloturee   boolean not null default false
);

-- =====================================================================
--  PARAMETRES (une seule ligne, id = 1)
-- =====================================================================
create table if not exists public.settings (
  id            integer primary key default 1 check (id = 1),
  solde_initial numeric not null default 0,
  responsable   text,
  devise        text default 'FCFA',
  fuel_price    numeric default 750,
  logo          text
);
insert into public.settings(id, solde_initial, responsable, devise)
values (1, 0, 'Ashraf AMADOU', 'FCFA')
on conflict (id) do nothing;

-- =====================================================================
--  ROW LEVEL SECURITY
-- =====================================================================
alter table public.profiles   enable row level security;
alter table public.categories enable row level security;
alter table public.operations enable row level security;
alter table public.periods    enable row level security;
alter table public.settings   enable row level security;

-- PROFILES : chacun peut lire les profils (pour afficher noms/rôles) ; MAJ de son propre profil ; admin gère tout
drop policy if exists profiles_select on public.profiles;
create policy profiles_select on public.profiles for select to authenticated using (true);
drop policy if exists profiles_update_self on public.profiles;
create policy profiles_update_self on public.profiles for update to authenticated using (id = auth.uid() or public.is_admin());

-- CATEGORIES : lecture + ajout + modif pour tout utilisateur connecté ; suppression réservée à l'admin
drop policy if exists cat_select on public.categories;
create policy cat_select on public.categories for select to authenticated using (true);
drop policy if exists cat_insert on public.categories;
create policy cat_insert on public.categories for insert to authenticated with check (true);
drop policy if exists cat_update on public.categories;
create policy cat_update on public.categories for update to authenticated using (true);
drop policy if exists cat_delete on public.categories;
create policy cat_delete on public.categories for delete to authenticated using (public.is_admin());

-- OPERATIONS : lecture + ajout + modif pour tout utilisateur connecté ; suppression réservée à l'admin
drop policy if exists op_select on public.operations;
create policy op_select on public.operations for select to authenticated using (true);
drop policy if exists op_insert on public.operations;
create policy op_insert on public.operations for insert to authenticated with check (true);
drop policy if exists op_update on public.operations;
create policy op_update on public.operations for update to authenticated using (true);
drop policy if exists op_delete on public.operations;
create policy op_delete on public.operations for delete to authenticated using (public.is_admin());

-- PERIODES : lecture + ajout + modif (clôture) pour tout connecté ; suppression admin
drop policy if exists per_select on public.periods;
create policy per_select on public.periods for select to authenticated using (true);
drop policy if exists per_insert on public.periods;
create policy per_insert on public.periods for insert to authenticated with check (true);
drop policy if exists per_update on public.periods;
create policy per_update on public.periods for update to authenticated using (true);
drop policy if exists per_delete on public.periods;
create policy per_delete on public.periods for delete to authenticated using (public.is_admin());

-- PARAMETRES : lecture pour tous ; modification réservée à l'admin
drop policy if exists set_select on public.settings;
create policy set_select on public.settings for select to authenticated using (true);
drop policy if exists set_update on public.settings;
create policy set_update on public.settings for update to authenticated using (public.is_admin());

-- =====================================================================
--  REALTIME  (diffusion des changements en direct)
-- =====================================================================
do $$
begin
  begin alter publication supabase_realtime add table public.operations; exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.categories; exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.periods;    exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.settings;   exception when duplicate_object then null; end;
end $$;

-- =====================================================================
--  STORAGE  (pièces justificatives : photos / PDF, privé)
-- =====================================================================
insert into storage.buckets (id, name, public)
values ('pieces', 'pieces', false)
on conflict (id) do nothing;

drop policy if exists pieces_read on storage.objects;
create policy pieces_read   on storage.objects for select to authenticated using (bucket_id = 'pieces');
drop policy if exists pieces_write on storage.objects;
create policy pieces_write  on storage.objects for insert to authenticated with check (bucket_id = 'pieces');
drop policy if exists pieces_update on storage.objects;
create policy pieces_update on storage.objects for update to authenticated using (bucket_id = 'pieces');
drop policy if exists pieces_delete on storage.objects;
create policy pieces_delete on storage.objects for delete to authenticated using (bucket_id = 'pieces' and public.is_admin());

-- =====================================================================
--  FIN.  Après exécution :
--   1) Authentication → Users → Add user (email + mot de passe) pour
--      chaque personne (caissier / admin).
--   2) Pour désigner l'administrateur, exécuter :
--        update public.profiles set role='admin' where email='VOTRE_EMAIL';
-- =====================================================================
