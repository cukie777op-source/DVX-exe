-- DVX.exe database setup and migration script
-- Safe to run more than once in the Supabase SQL Editor.
create extension if not exists pgcrypto;

-- Core catalog and account tables
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  avatar_url text,
  role text not null default 'user' check (role in ('user','admin')),
  created_at timestamptz not null default now()
);
alter table public.profiles add column if not exists avatar_url text;
alter table public.profiles add column if not exists banner_url text;

create table if not exists public.apps (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  category text not null check (category in ('apps','games','sites')),
  short_description text,
  description text,
  developer text,
  image_url text,
  latest_version text,
  file_size text,
  download_url text,
  compatibility text,
  tags text[] not null default '{}',
  published boolean not null default false,
  download_count bigint not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.apps add column if not exists featured boolean not null default false;

create table if not exists public.versions (
  id uuid primary key default gen_random_uuid(),
  app_id uuid not null references public.apps(id) on delete cascade,
  version text not null,
  published_at timestamptz not null default now(),
  file_size text,
  changelog text,
  download_url text,
  is_latest boolean not null default false,
  unique (app_id, version)
);
alter table public.versions add column if not exists download_count bigint not null default 0;

alter table public.versions add column if not exists file_name text;
alter table public.versions add column if not exists file_type text;
alter table public.versions add column if not exists storage_path text;

create table if not exists public.downloads (
  id uuid primary key default gen_random_uuid(),
  app_id uuid not null references public.apps(id) on delete cascade,
  version_id uuid references public.versions(id) on delete set null,
  user_id uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);
alter table public.downloads add column if not exists user_id uuid references auth.users(id) on delete set null;

create table if not exists public.images (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  category text not null default 'general',
  storage_path text not null unique,
  public_url text,
  width integer,
  height integer,
  file_size bigint,
  created_at timestamptz not null default now()
);

alter table public.images add column if not exists folder text not null default 'general';

create table if not exists public.banners (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  subtitle text,
  image_url text,
  target_url text,
  active boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.site_announcements (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  body text,
  kind text not null default 'info' check (kind in ('info','success','warning')),
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  app_id uuid references public.apps(id) on delete cascade,
  version_id uuid references public.versions(id) on delete set null,
  title text not null,
  body text,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.site_settings (
  key text primary key,
  value jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

create table if not exists public.favorites (
  user_id uuid not null references auth.users(id) on delete cascade,
  app_id uuid not null references public.apps(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, app_id)
);

-- Backfill version totals for rows created before per-version metrics existed.
update public.versions v
set download_count = (select count(*) from public.downloads d where d.version_id = v.id)
where v.download_count = 0;

-- Helpful indexes for the catalog, account history and latest-version lookups.
create index if not exists apps_published_created_idx on public.apps (published, created_at desc);
create index if not exists versions_app_published_idx on public.versions (app_id, published_at desc);
create index if not exists downloads_user_created_idx on public.downloads (user_id, created_at desc);
create index if not exists downloads_app_created_idx on public.downloads (app_id, created_at desc);
create index if not exists favorites_user_created_idx on public.favorites (user_id, created_at desc);
create index if not exists banners_active_created_idx on public.banners (active, created_at desc);
create index if not exists announcements_active_created_idx on public.site_announcements (active, created_at desc);
create index if not exists notifications_user_created_idx on public.notifications (user_id, created_at desc);

-- Repair any old data with zero or multiple "latest" flags before enforcing one per app.
with ranked_versions as (
  select id,
         row_number() over (
           partition by app_id
           order by is_latest desc, published_at desc, id
         ) as position
  from public.versions
)
update public.versions v
set is_latest = (ranked_versions.position = 1)
from ranked_versions
where ranked_versions.id = v.id
  and v.is_latest is distinct from (ranked_versions.position = 1);

create unique index if not exists versions_one_latest_per_app_idx
on public.versions (app_id)
where is_latest = true;

-- Admin check is SECURITY DEFINER so policies on other tables can safely use it.
create or replace function public.is_dvx_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin'
  );
$$;

create or replace function public.handle_new_dvx_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, display_name)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'name', split_part(coalesce(new.email,''),'@',1))
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_dvx_user_created on auth.users;
create trigger on_dvx_user_created
after insert on auth.users
for each row execute procedure public.handle_new_dvx_user();

create or replace function public.count_dvx_download()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.apps
  set download_count = download_count + 1
  where id = new.app_id;
  if new.version_id is not null then
    update public.versions
    set download_count = download_count + 1
    where id = new.version_id and app_id = new.app_id;
  end if;
  return new;
end;
$$;

drop trigger if exists on_dvx_download_created on public.downloads;
create trigger on_dvx_download_created
after insert on public.downloads
for each row execute procedure public.count_dvx_download();

-- Keep the catalog's version label aligned with the version marked as latest.
create or replace function public.sync_dvx_latest_version()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  target_app uuid;
  latest_row public.versions%rowtype;
begin
  target_app := case when tg_op = 'DELETE' then old.app_id else new.app_id end;
  if tg_op <> 'DELETE' and new.is_latest then
    update public.versions
    set is_latest = false
    where app_id = new.app_id and id <> new.id and is_latest = true;
  end if;
  select * into latest_row
  from public.versions
  where app_id = target_app
  order by is_latest desc, published_at desc
  limit 1;
  update public.apps
  set latest_version = latest_row.version,
      file_size = coalesce(latest_row.file_size, public.apps.file_size),
      updated_at = now()
  where id = target_app;
  if tg_op = 'DELETE' then return old; end if;
  return new;
end;
$$;

drop trigger if exists on_dvx_version_changed on public.versions;
drop trigger if exists on_dvx_version_inserted on public.versions;
drop trigger if exists on_dvx_version_flag_changed on public.versions;
drop trigger if exists on_dvx_version_deleted on public.versions;
create trigger on_dvx_version_inserted
after insert on public.versions
for each row execute procedure public.sync_dvx_latest_version();
create trigger on_dvx_version_flag_changed
after update of is_latest, app_id on public.versions
for each row execute procedure public.sync_dvx_latest_version();
create trigger on_dvx_version_deleted
after delete on public.versions
for each row execute procedure public.sync_dvx_latest_version();


-- Notify users who favorited an app when a new version becomes the latest.
create or replace function public.notify_dvx_favorite_version()
returns trigger
language plpgsql
security definer
set search_path = public
as $dvx_notify$
begin
  if tg_op = 'INSERT' then
    if new.is_latest then
      insert into public.notifications (user_id, app_id, version_id, title, body)
      select f.user_id, new.app_id, new.id, 'Nova versão disponível',
             a.name || ' recebeu a versão ' || new.version || '.'
      from public.favorites f
      join public.apps a on a.id = f.app_id
      where f.app_id = new.app_id
        and a.published;
    end if;
  elsif tg_op = 'UPDATE' then
    if new.is_latest and not old.is_latest then
      insert into public.notifications (user_id, app_id, version_id, title, body)
      select f.user_id, new.app_id, new.id, 'Nova versão disponível',
             a.name || ' recebeu a versão ' || new.version || '.'
      from public.favorites f
      join public.apps a on a.id = f.app_id
      where f.app_id = new.app_id
        and a.published;
    end if;
  end if;
  return new;
end;
$dvx_notify$;

drop trigger if exists on_dvx_favorite_version_published on public.versions;
create trigger on_dvx_favorite_version_published
after insert or update of is_latest on public.versions
for each row execute procedure public.notify_dvx_favorite_version();

-- Row Level Security
alter table public.profiles enable row level security;
alter table public.apps enable row level security;
alter table public.versions enable row level security;
alter table public.downloads enable row level security;
alter table public.images enable row level security;
alter table public.banners enable row level security;
alter table public.site_announcements enable row level security;
alter table public.site_settings enable row level security;
alter table public.favorites enable row level security;
alter table public.notifications enable row level security;

-- Profiles: users can read and edit only their own public profile fields.
-- Role changes remain an owner-controlled operation in the SQL Editor.
drop policy if exists "profile owner or admin read" on public.profiles;
drop policy if exists "profile owner read" on public.profiles;
create policy "profile owner read"
on public.profiles for select to authenticated
using (id = (select auth.uid()));

drop policy if exists "admins manage profiles" on public.profiles;
create policy "admins manage profiles"
on public.profiles for all to authenticated
using (public.is_dvx_admin())
with check (public.is_dvx_admin());

drop policy if exists "users update own profile" on public.profiles;
create policy "users update own profile"
on public.profiles for update to authenticated
using (id = (select auth.uid()))
with check (id = (select auth.uid()));

-- Explicit grants prevent ordinary accounts from changing the role column.
grant usage on schema public to anon, authenticated;
grant select on public.profiles to authenticated;
revoke update on public.profiles from anon, authenticated;
grant update (display_name, avatar_url, banner_url) on public.profiles to authenticated;

-- Catalog
drop policy if exists "published apps readable" on public.apps;
create policy "published apps readable"
on public.apps for select to anon, authenticated
using (published or public.is_dvx_admin());

drop policy if exists "admins manage apps" on public.apps;
create policy "admins manage apps"
on public.apps for all to authenticated
using (public.is_dvx_admin())
with check (public.is_dvx_admin());

drop policy if exists "published versions readable" on public.versions;
create policy "published versions readable"
on public.versions for select to anon, authenticated
using (
  exists (select 1 from public.apps a where a.id = app_id and a.published)
  or public.is_dvx_admin()
);

drop policy if exists "admins manage versions" on public.versions;
create policy "admins manage versions"
on public.versions for all to authenticated
using (public.is_dvx_admin())
with check (public.is_dvx_admin());

-- Download analytics: anonymous downloads have a NULL user_id; signed-in users
-- can only record their own id and read only their own history (admins can read all).
drop policy if exists "record published downloads" on public.downloads;
create policy "record published downloads"
on public.downloads for insert to anon, authenticated
with check (
  exists (select 1 from public.apps a where a.id = downloads.app_id and a.published)
  and (
    downloads.version_id is null
    or exists (
      select 1 from public.versions v
      where v.id = downloads.version_id
        and v.app_id = downloads.app_id
    )
  )
  and (
    (auth.uid() is null and user_id is null)
    or user_id = (select auth.uid())
  )
);

drop policy if exists "admins read downloads" on public.downloads;
drop policy if exists "users read own downloads" on public.downloads;
create policy "users read own downloads"
on public.downloads for select to authenticated
using (user_id = (select auth.uid()) or public.is_dvx_admin());

-- Media
drop policy if exists "admins manage images" on public.images;
create policy "admins manage images"
on public.images for all to authenticated
using (public.is_dvx_admin())
with check (public.is_dvx_admin());

-- Homepage banners
drop policy if exists "active banners readable" on public.banners;
create policy "active banners readable"
on public.banners for select to anon, authenticated
using (active or public.is_dvx_admin());

drop policy if exists "admins manage banners" on public.banners;
create policy "admins manage banners"
on public.banners for all to authenticated
using (public.is_dvx_admin())
with check (public.is_dvx_admin());

-- Homepage announcements
drop policy if exists "active announcements readable" on public.site_announcements;
create policy "active announcements readable"
on public.site_announcements for select to anon, authenticated
using (active or public.is_dvx_admin());

drop policy if exists "admins manage announcements" on public.site_announcements;
create policy "admins manage announcements"
on public.site_announcements for all to authenticated
using (public.is_dvx_admin())
with check (public.is_dvx_admin());

-- Settings and personal favorites
drop policy if exists "settings readable" on public.site_settings;
drop policy if exists "public branding readable" on public.site_settings;
create policy "public branding readable"
on public.site_settings for select to anon, authenticated
using (key = 'branding');

drop policy if exists "admins manage settings" on public.site_settings;
create policy "admins manage settings"
on public.site_settings for all to authenticated
using (public.is_dvx_admin())
with check (public.is_dvx_admin());

drop policy if exists "users manage own favorites" on public.favorites;
create policy "users manage own favorites"
on public.favorites for all to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));

grant execute on function public.is_dvx_admin() to anon, authenticated;


-- Account notifications: users can only read their own updates and mark them read.
drop policy if exists "users read own notifications" on public.notifications;
create policy "users read own notifications"
on public.notifications for select to authenticated
using (user_id = (select auth.uid()));

drop policy if exists "users update own notifications" on public.notifications;
create policy "users update own notifications"
on public.notifications for update to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));

-- API table privileges. RLS remains the authorization boundary.
grant select on public.apps, public.versions, public.banners, public.site_announcements to anon, authenticated;
grant select on public.site_settings to anon, authenticated;
grant insert, update, delete on public.apps, public.versions, public.banners, public.site_announcements, public.site_settings, public.images to authenticated;
grant select on public.images to authenticated;
grant insert on public.downloads to anon, authenticated;
grant select on public.downloads to authenticated;
grant select, insert, update, delete on public.favorites to authenticated;
grant select on public.notifications to authenticated;
revoke update on public.notifications from anon, authenticated;
grant update (read_at) on public.notifications to authenticated;

-- Public image bucket; writes are restricted to administrators by storage RLS.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('dvx-images','dvx-images',true,5242880,array['image/png','image/jpeg','image/webp','image/svg+xml'])
on conflict (id) do update
set public = true,
    file_size_limit = 5242880,
    allowed_mime_types = array['image/png','image/jpeg','image/webp','image/svg+xml'];

drop policy if exists "public read images" on storage.objects;
create policy "public read images"
on storage.objects for select to anon, authenticated
using (bucket_id = 'dvx-images');

drop policy if exists "admins upload images" on storage.objects;
create policy "admins upload images"
on storage.objects for insert to authenticated
with check (bucket_id = 'dvx-images' and public.is_dvx_admin());

drop policy if exists "admins update images" on storage.objects;
create policy "admins update images"
on storage.objects for update to authenticated
using (bucket_id = 'dvx-images' and public.is_dvx_admin())
with check (bucket_id = 'dvx-images' and public.is_dvx_admin());

drop policy if exists "admins delete images" on storage.objects;
create policy "admins delete images"
on storage.objects for delete to authenticated
using (bucket_id = 'dvx-images' and public.is_dvx_admin());

-- Promote the project owner manually after creating the account:
-- UPDATE public.profiles SET role = 'admin' WHERE id = 'UUID_DA_CONTA_PROPRIETARIA';
-- Never put the service_role key in the frontend or commit it to GitHub.

-- Small distributable files. Larger packages should use an external release URL.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('dvx-files','dvx-files',true,52428800,null)
on conflict (id) do update
set public = true,
    file_size_limit = 52428800,
    allowed_mime_types = null;

drop policy if exists "public read downloadable files" on storage.objects;
create policy "public read downloadable files"
on storage.objects for select to anon, authenticated
using (bucket_id = 'dvx-files');

drop policy if exists "admins upload downloadable files" on storage.objects;
create policy "admins upload downloadable files"
on storage.objects for insert to authenticated
with check (bucket_id = 'dvx-files' and public.is_dvx_admin());

drop policy if exists "admins update downloadable files" on storage.objects;
create policy "admins update downloadable files"
on storage.objects for update to authenticated
using (bucket_id = 'dvx-files' and public.is_dvx_admin())
with check (bucket_id = 'dvx-files' and public.is_dvx_admin());

drop policy if exists "admins delete downloadable files" on storage.objects;
create policy "admins delete downloadable files"
on storage.objects for delete to authenticated
using (bucket_id = 'dvx-files' and public.is_dvx_admin());

