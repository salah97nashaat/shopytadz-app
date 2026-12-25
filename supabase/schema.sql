-- ============================================================================
-- ShopyTadz — Zero-Cost Serverless Schema (Supabase Free Tier)
-- Currency: Syrian Pound (SYP / ل.س) | Audience: Syria (14 Governorates)
-- Run this entire script inside Supabase Dashboard -> SQL Editor -> New Query
-- ============================================================================

create extension if not exists "pgcrypto";

-- 1. PROFILES (linked to auth.users)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  phone text unique not null,
  governorate text not null default 'دمشق',
  role text not null default 'user' check (role in ('user', 'admin')),
  created_at timestamptz not null default now()
);

-- 2. LISTINGS (6 categories, SYP only, compressed photos)
create table if not exists public.listings (
  id uuid primary key default gen_random_uuid(),
  seller_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  description text not null,
  category text not null check (
    category in ('real_estate', 'cars', 'electronics', 'machinery', 'tutors', 'jobs')
  ),
  price_syp bigint not null default 0 check (price_syp >= 0),
  negotiable boolean not null default false,
  governorate text not null,
  neighborhood text not null default '',
  condition text not null default '',
  specs jsonb not null default '{}'::jsonb,
  image_urls text[] not null default '{}',
  show_phone boolean not null default true,
  status text not null default 'active' check (status in ('active', 'sold', 'hidden')),
  is_featured boolean not null default false,
  featured_until timestamptz,
  views_count int not null default 0,
  created_at timestamptz not null default now()
);

create index if not exists idx_listings_category on public.listings(category);
create index if not exists idx_listings_governorate on public.listings(governorate);
create index if not exists idx_listings_status_created on public.listings(status, created_at desc);
create index if not exists idx_listings_seller on public.listings(seller_id);

-- 3. FAVORITES
create table if not exists public.favorites (
  user_id uuid not null references public.profiles(id) on delete cascade,
  listing_id uuid not null references public.listings(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, listing_id)
);

-- 4. CONVERSATIONS (in-app chat threads)
create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid references public.listings(id) on delete set null,
  listing_title text not null default '',
  buyer_id uuid not null references public.profiles(id) on delete cascade,
  seller_id uuid not null references public.profiles(id) on delete cascade,
  last_message text not null default '',
  last_message_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  unique (listing_id, buyer_id, seller_id)
);

create index if not exists idx_conversations_buyer on public.conversations(buyer_id, last_message_at desc);
create index if not exists idx_conversations_seller on public.conversations(seller_id, last_message_at desc);

-- 5. MESSAGES (text-only for ultra-low DB footprint — <15 MB per 100k messages)
create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  body text not null check (char_length(body) between 1 and 1000),
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists idx_messages_conv_created on public.messages(conversation_id, created_at asc);

-- 6. REPORTS (Apple Guideline 1.2 — User Generated Content moderation)
create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles(id) on delete cascade,
  listing_id uuid references public.listings(id) on delete cascade,
  reported_user_id uuid references public.profiles(id) on delete cascade,
  reason text not null,
  details text not null default '',
  status text not null default 'pending' check (status in ('pending', 'resolved', 'dismissed')),
  created_at timestamptz not null default now()
);

-- 7. BLOCKED USERS (Apple Guideline 1.2 — User blocking)
create table if not exists public.blocked_users (
  blocker_id uuid not null references public.profiles(id) on delete cascade,
  blocked_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id)
);

-- 8. BANNERS (Admin-managed promotional banners with optional auto-expiry)
create table if not exists public.banners (
  id uuid primary key default gen_random_uuid(),
  title text not null default '',
  image_url text not null,
  action_url text not null default '',
  is_active boolean not null default true,
  expires_at timestamptz,
  sort_order int not null default 0,
  created_at timestamptz not null default now()
);

-- 9. APP SETTINGS (Dynamic support WhatsApp & app configuration)
create table if not exists public.app_settings (
  key text primary key,
  value text not null,
  updated_at timestamptz not null default now()
);

insert into public.app_settings (key, value)
values ('support_whatsapp', '+963999189637')
on conflict (key) do nothing;

-- ============================================================================
-- HELPER FUNCTIONS
-- ============================================================================

create or replace function public.is_admin()
returns boolean
language sql
security definer
stable
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin'
  );
$$;

create or replace function public.increment_listing_views(p_listing_id uuid)
returns void
language plpgsql
security definer
as $$
begin
  update public.listings
  set views_count = views_count + 1
  where id = p_listing_id;
end;
$$;

-- Mandatory for Apple App Store Guideline 5.1.1(v): In-app account deletion
create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;
  delete from auth.users where id = v_uid;
end;
$$;

-- Change user phone number atomically (updates both profiles.phone and auth.users email)
create or replace function public.change_my_phone(p_new_phone text)
returns text
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_uid uuid := auth.uid();
  v_digits text;
  v_new_email text;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if p_new_phone !~ '^\+9639[0-9]{8}$' then
    raise exception 'INVALID_PHONE';
  end if;

  if exists (
    select 1 from public.profiles
    where phone = p_new_phone and id <> v_uid
  ) then
    raise exception 'PHONE_ALREADY_USED';
  end if;

  v_digits := regexp_replace(p_new_phone, '[^0-9]', '', 'g');
  v_new_email := v_digits || '@shopytadz.app';

  update auth.users
  set email = v_new_email,
      email_confirmed_at = coalesce(email_confirmed_at, now()),
      raw_user_meta_data = coalesce(raw_user_meta_data, '{}'::jsonb) || jsonb_build_object('phone', p_new_phone),
      updated_at = now()
  where id = v_uid;

  update public.profiles
  set phone = p_new_phone
  where id = v_uid;

  return p_new_phone;
end;
$$;

-- Auto-update conversation last_message when a new message is sent
create or replace function public.handle_new_message()
returns trigger
language plpgsql
security definer
as $$
begin
  update public.conversations
  set last_message = left(new.body, 140),
      last_message_at = new.created_at
  where id = new.conversation_id;
  return new;
end;
$$;

drop trigger if exists trg_on_new_message on public.messages;
create trigger trg_on_new_message
after insert on public.messages
for each row execute function public.handle_new_message();

-- ============================================================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================================================

alter table public.profiles enable row level security;
alter table public.listings enable row level security;
alter table public.favorites enable row level security;
alter table public.conversations enable row level security;
alter table public.messages enable row level security;
alter table public.reports enable row level security;
alter table public.blocked_users enable row level security;
alter table public.banners enable row level security;
alter table public.app_settings enable row level security;

-- Profiles policies
drop policy if exists "profiles_select_all" on public.profiles;
create policy "profiles_select_all" on public.profiles
  for select using (true);

drop policy if exists "profiles_insert_own" on public.profiles;
create policy "profiles_insert_own" on public.profiles
  for insert with check (auth.uid() = id);

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own" on public.profiles
  for update using (auth.uid() = id or public.is_admin());

-- Listings policies
drop policy if exists "listings_select_public" on public.listings;
create policy "listings_select_public" on public.listings
  for select using (
    status in ('active', 'sold')
    or seller_id = auth.uid()
    or public.is_admin()
  );

drop policy if exists "listings_insert_auth" on public.listings;
create policy "listings_insert_auth" on public.listings
  for insert with check (auth.uid() = seller_id);

drop policy if exists "listings_update_own_or_admin" on public.listings;
create policy "listings_update_own_or_admin" on public.listings
  for update using (auth.uid() = seller_id or public.is_admin());

drop policy if exists "listings_delete_own_or_admin" on public.listings;
create policy "listings_delete_own_or_admin" on public.listings
  for delete using (auth.uid() = seller_id or public.is_admin());

-- Favorites policies
drop policy if exists "favorites_own_all" on public.favorites;
create policy "favorites_own_all" on public.favorites
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Conversations policies
drop policy if exists "conversations_participants_select" on public.conversations;
create policy "conversations_participants_select" on public.conversations
  for select using (auth.uid() = buyer_id or auth.uid() = seller_id);

drop policy if exists "conversations_participants_insert" on public.conversations;
create policy "conversations_participants_insert" on public.conversations
  for insert with check (auth.uid() = buyer_id);

drop policy if exists "conversations_participants_update" on public.conversations;
create policy "conversations_participants_update" on public.conversations
  for update using (auth.uid() = buyer_id or auth.uid() = seller_id);

-- Messages policies
drop policy if exists "messages_participants_select" on public.messages;
create policy "messages_participants_select" on public.messages
  for select using (
    exists (
      select 1 from public.conversations c
      where c.id = conversation_id
        and (c.buyer_id = auth.uid() or c.seller_id = auth.uid())
    )
  );

drop policy if exists "messages_participants_insert" on public.messages;
create policy "messages_participants_insert" on public.messages
  for insert with check (
    auth.uid() = sender_id
    and exists (
      select 1 from public.conversations c
      where c.id = conversation_id
        and (c.buyer_id = auth.uid() or c.seller_id = auth.uid())
    )
  );

-- Reports policies
drop policy if exists "reports_insert_auth" on public.reports;
create policy "reports_insert_auth" on public.reports
  for insert with check (auth.uid() = reporter_id);

drop policy if exists "reports_select_own_or_admin" on public.reports;
create policy "reports_select_own_or_admin" on public.reports
  for select using (auth.uid() = reporter_id or public.is_admin());

drop policy if exists "reports_update_admin" on public.reports;
create policy "reports_update_admin" on public.reports
  for update using (public.is_admin());

-- Blocked users policies
drop policy if exists "blocked_own_all" on public.blocked_users;
create policy "blocked_own_all" on public.blocked_users
  for all using (auth.uid() = blocker_id) with check (auth.uid() = blocker_id);

-- Banners policies (public read active, admin full manage)
drop policy if exists "banners_select_public" on public.banners;
create policy "banners_select_public" on public.banners
  for select using (
    (is_active = true and (expires_at is null or expires_at > now()))
    or public.is_admin()
  );

drop policy if exists "banners_admin_all" on public.banners;
create policy "banners_admin_all" on public.banners
  for all using (public.is_admin()) with check (public.is_admin());

-- App settings policies (public read, admin manage)
drop policy if exists "app_settings_select_public" on public.app_settings;
create policy "app_settings_select_public" on public.app_settings
  for select using (true);

drop policy if exists "app_settings_admin_all" on public.app_settings;
create policy "app_settings_admin_all" on public.app_settings
  for all using (public.is_admin()) with check (public.is_admin());

-- ============================================================================
-- STORAGE BUCKET FOR COMPRESSED LISTING IMAGES
-- ============================================================================
insert into storage.buckets (id, name, public)
values ('listing-images', 'listing-images', true)
on conflict (id) do nothing;

drop policy if exists "listing_images_public_read" on storage.objects;
create policy "listing_images_public_read" on storage.objects
  for select using (bucket_id = 'listing-images');

drop policy if exists "listing_images_auth_upload" on storage.objects;
create policy "listing_images_auth_upload" on storage.objects
  for insert with check (
    bucket_id = 'listing-images'
    and auth.role() = 'authenticated'
  );

drop policy if exists "listing_images_owner_delete" on storage.objects;
create policy "listing_images_owner_delete" on storage.objects
  for delete using (
    bucket_id = 'listing-images'
    and auth.uid()::text = (storage.foldername(name))[1]
  );

-- Enable Realtime on messages & conversations
alter publication supabase_realtime add table public.messages;
alter publication supabase_realtime add table public.conversations;

-- Explicit table & RPC grants for anon / authenticated roles
grant usage on schema public to anon, authenticated;
grant select on public.profiles, public.listings, public.banners, public.app_settings to anon, authenticated;
grant select, insert, update, delete on
  public.profiles,
  public.listings,
  public.favorites,
  public.conversations,
  public.messages,
  public.reports,
  public.blocked_users,
  public.banners,
  public.app_settings
to authenticated;
grant execute on function public.increment_listing_views(uuid) to anon, authenticated;
grant execute on function public.delete_my_account() to authenticated;
grant execute on function public.change_my_phone(text) to authenticated;
grant execute on function public.is_admin() to anon, authenticated;
