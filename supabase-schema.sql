-- Nexanor Technologies | Supabase / PostgreSQL schema
-- Run this in the Supabase SQL Editor. It is not a MySQL database script.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  phone text,
  role text not null default 'customer' check (role in ('customer','admin')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.service_catalog (
  id uuid primary key default gen_random_uuid(),
  slug text unique,
  name text not null,
  description text not null default '',
  starting_price_ngn numeric(14,2) not null default 0 check (starting_price_ngn >= 0),
  is_active boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.quote_requests (
  id uuid primary key default gen_random_uuid(),
  reference text not null unique default ('NX-' || upper(substr(replace(gen_random_uuid()::text,'-',''),1,10))),
  customer_id uuid references public.profiles(id) on delete set null,
  customer_name text not null,
  customer_email text not null,
  phone text,
  service_id uuid references public.service_catalog(id) on delete set null,
  service_name text not null,
  budget text,
  timeline text,
  project_details text not null,
  status text not null default 'pending' check (status in ('pending','reviewing','quoted','negotiating','approved','declined','converted')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.quote_messages (
  id uuid primary key default gen_random_uuid(),
  quote_request_id uuid not null references public.quote_requests(id) on delete cascade,
  sender_id uuid references public.profiles(id) on delete set null,
  sender_role text not null check (sender_role in ('customer','admin')),
  proposed_amount_ngn numeric(14,2),
  message text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.projects (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.profiles(id) on delete cascade,
  quote_request_id uuid references public.quote_requests(id) on delete set null,
  project_name text not null,
  description text,
  status text not null default 'not_started' check (status in ('not_started','in_progress','on_hold','completed','cancelled')),
  start_date date,
  target_date date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.invoices (
  id uuid primary key default gen_random_uuid(),
  invoice_number text not null unique,
  customer_id uuid not null references public.profiles(id) on delete cascade,
  quote_request_id uuid references public.quote_requests(id) on delete set null,
  subtotal_ngn numeric(14,2) not null default 0,
  total_ngn numeric(14,2) not null default 0,
  status text not null default 'draft' check (status in ('draft','sent','part_paid','paid','overdue','cancelled')),
  due_date date,
  notes text,
  created_at timestamptz not null default now()
);

create table if not exists public.payments (
  id uuid primary key default gen_random_uuid(),
  invoice_id uuid not null references public.invoices(id) on delete restrict,
  customer_id uuid not null references public.profiles(id) on delete cascade,
  amount_ngn numeric(14,2) not null check (amount_ngn > 0),
  provider text,
  provider_reference text unique,
  status text not null default 'pending' check (status in ('pending','successful','failed','refunded')),
  verified_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  message text not null,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.support_tickets (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.profiles(id) on delete cascade,
  subject text not null,
  status text not null default 'open' check (status in ('open','in_progress','closed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.support_messages (
  id uuid primary key default gen_random_uuid(),
  ticket_id uuid not null references public.support_tickets(id) on delete cascade,
  sender_id uuid references public.profiles(id) on delete set null,
  message text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.contact_messages (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  email text not null,
  subject text,
  message text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.portfolio_projects (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  category text not null,
  summary text,
  description text,
  cover_image_url text,
  visibility text not null default 'draft' check (visibility in ('draft','published')),
  created_at timestamptz not null default now()
);

create table if not exists public.blog_posts (
  id uuid primary key default gen_random_uuid(),
  slug text unique,
  title text not null,
  excerpt text,
  body text not null default '',
  status text not null default 'draft' check (status in ('draft','published')),
  published_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.job_openings (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  department text not null,
  location text not null default 'Remote / Nigeria',
  description text not null,
  status text not null default 'draft' check (status in ('draft','open','closed')),
  created_at timestamptz not null default now()
);

create table if not exists public.job_applications (
  id uuid primary key default gen_random_uuid(),
  job_id uuid references public.job_openings(id) on delete set null,
  applicant_name text not null,
  applicant_email text not null,
  message text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.site_settings (
  setting_key text primary key,
  setting_value jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

create table if not exists public.activity_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.profiles(id) on delete set null,
  action text not null,
  detail jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

-- Automatically create a customer profile when a Supabase Auth user signs up.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, full_name, phone)
  values (new.id, coalesce(new.raw_user_meta_data->>'full_name',''), nullif(new.raw_user_meta_data->>'phone',''))
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

-- Admin helper: SECURITY DEFINER avoids recursive profile RLS checks.
create or replace function public.is_nexanor_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists(select 1 from public.profiles where id = auth.uid() and role = 'admin');
$$;

-- Enable Row Level Security on every application table.
alter table public.profiles enable row level security;
alter table public.service_catalog enable row level security;
alter table public.quote_requests enable row level security;
alter table public.quote_messages enable row level security;
alter table public.projects enable row level security;
alter table public.invoices enable row level security;
alter table public.payments enable row level security;
alter table public.notifications enable row level security;
alter table public.support_tickets enable row level security;
alter table public.support_messages enable row level security;
alter table public.contact_messages enable row level security;
alter table public.portfolio_projects enable row level security;
alter table public.blog_posts enable row level security;
alter table public.job_openings enable row level security;
alter table public.job_applications enable row level security;
alter table public.site_settings enable row level security;
alter table public.activity_logs enable row level security;

-- Profile permissions. Customers cannot promote themselves to admin.
create policy "profiles_read_self_or_admin" on public.profiles for select to authenticated
using (id = auth.uid() or public.is_nexanor_admin());
create policy "profiles_update_self_or_admin" on public.profiles for update to authenticated
using (id = auth.uid() or public.is_nexanor_admin())
with check (id = auth.uid() or public.is_nexanor_admin());
revoke update (role) on public.profiles from authenticated;
grant update (full_name, phone, updated_at) on public.profiles to authenticated;

-- Public can view active services; admins manage catalogue.
create policy "services_public_read_active" on public.service_catalog for select to anon, authenticated
using (is_active = true or public.is_nexanor_admin());
create policy "services_admin_manage" on public.service_catalog for all to authenticated
using (public.is_nexanor_admin()) with check (public.is_nexanor_admin());

-- Quote forms may be submitted without an account. Customers only read their own requests.
create policy "quotes_public_submit" on public.quote_requests for insert to anon, authenticated
with check (status = 'pending' and (customer_id is null or customer_id = auth.uid()));
create policy "quotes_customer_read_own" on public.quote_requests for select to authenticated
using (customer_id = auth.uid() or public.is_nexanor_admin());
create policy "quotes_admin_update" on public.quote_requests for update to authenticated
using (public.is_nexanor_admin()) with check (public.is_nexanor_admin());
create policy "quotes_admin_delete" on public.quote_requests for delete to authenticated
using (public.is_nexanor_admin());

create policy "quote_messages_read_participants" on public.quote_messages for select to authenticated
using (public.is_nexanor_admin() or exists(select 1 from public.quote_requests q where q.id = quote_request_id and q.customer_id = auth.uid()));
create policy "quote_messages_participant_send" on public.quote_messages for insert to authenticated
with check (
  sender_id = auth.uid()
  and (
    (public.is_nexanor_admin() and sender_role = 'admin')
    or
    (not public.is_nexanor_admin() and sender_role = 'customer' and exists(select 1 from public.quote_requests q where q.id = quote_request_id and q.customer_id = auth.uid()))
  )
);

-- Customer-facing records are limited to the owner; administrators can manage all.
create policy "projects_read_owner_admin" on public.projects for select to authenticated using (customer_id = auth.uid() or public.is_nexanor_admin());
create policy "projects_admin_manage" on public.projects for all to authenticated using (public.is_nexanor_admin()) with check (public.is_nexanor_admin());
create policy "invoices_read_owner_admin" on public.invoices for select to authenticated using (customer_id = auth.uid() or public.is_nexanor_admin());
create policy "invoices_admin_manage" on public.invoices for all to authenticated using (public.is_nexanor_admin()) with check (public.is_nexanor_admin());
create policy "payments_read_owner_admin" on public.payments for select to authenticated using (customer_id = auth.uid() or public.is_nexanor_admin());
create policy "payments_admin_manage" on public.payments for all to authenticated using (public.is_nexanor_admin()) with check (public.is_nexanor_admin());
create policy "notifications_read_owner_admin" on public.notifications for select to authenticated using (user_id = auth.uid() or public.is_nexanor_admin());
create policy "notifications_update_owner_admin" on public.notifications for update to authenticated using (user_id = auth.uid() or public.is_nexanor_admin()) with check (user_id = auth.uid() or public.is_nexanor_admin());

create policy "support_tickets_owner_admin_read" on public.support_tickets for select to authenticated using (customer_id = auth.uid() or public.is_nexanor_admin());
create policy "support_tickets_customer_create" on public.support_tickets for insert to authenticated with check (customer_id = auth.uid());
create policy "support_tickets_admin_update" on public.support_tickets for update to authenticated using (public.is_nexanor_admin()) with check (public.is_nexanor_admin());
create policy "support_messages_participants_read" on public.support_messages for select to authenticated using (public.is_nexanor_admin() or exists(select 1 from public.support_tickets t where t.id = ticket_id and t.customer_id = auth.uid()));
create policy "support_messages_customer_send" on public.support_messages for insert to authenticated
with check (sender_id = auth.uid() and exists(select 1 from public.support_tickets t where t.id = ticket_id and t.customer_id = auth.uid()));
create policy "support_messages_admin_send" on public.support_messages for insert to authenticated
with check (sender_id = auth.uid() and public.is_nexanor_admin());

-- Public enquiries can be inserted, but only admins can read/manage them.
create policy "contact_messages_public_insert" on public.contact_messages for insert to anon, authenticated with check (true);
create policy "contact_messages_admin_read" on public.contact_messages for select to authenticated using (public.is_nexanor_admin());
create policy "contact_messages_admin_manage" on public.contact_messages for all to authenticated using (public.is_nexanor_admin()) with check (public.is_nexanor_admin());
create policy "portfolio_public_read_published" on public.portfolio_projects for select to anon, authenticated using (visibility = 'published' or public.is_nexanor_admin());
create policy "portfolio_admin_manage" on public.portfolio_projects for all to authenticated using (public.is_nexanor_admin()) with check (public.is_nexanor_admin());
create policy "blog_public_read_published" on public.blog_posts for select to anon, authenticated using (status = 'published' or public.is_nexanor_admin());
create policy "blog_admin_manage" on public.blog_posts for all to authenticated using (public.is_nexanor_admin()) with check (public.is_nexanor_admin());
create policy "jobs_public_read_open" on public.job_openings for select to anon, authenticated using (status = 'open' or public.is_nexanor_admin());
create policy "jobs_admin_manage" on public.job_openings for all to authenticated using (public.is_nexanor_admin()) with check (public.is_nexanor_admin());
create policy "job_applications_public_insert" on public.job_applications for insert to anon, authenticated with check (true);
create policy "job_applications_admin_read" on public.job_applications for select to authenticated using (public.is_nexanor_admin());
create policy "settings_admin_only" on public.site_settings for all to authenticated using (public.is_nexanor_admin()) with check (public.is_nexanor_admin());
create policy "activity_logs_admin_only" on public.activity_logs for select to authenticated using (public.is_nexanor_admin());
create policy "activity_logs_admin_insert" on public.activity_logs for insert to authenticated with check (public.is_nexanor_admin());

-- Grant only the table operations used by this browser application.
grant usage on schema public to anon, authenticated;
grant select on public.service_catalog, public.portfolio_projects, public.blog_posts, public.job_openings to anon, authenticated;
grant insert on public.quote_requests, public.contact_messages, public.job_applications to anon, authenticated;
grant select on public.profiles to authenticated;
grant update (full_name, phone) on public.profiles to authenticated;
grant select, insert, update, delete on public.service_catalog, public.quote_requests, public.quote_messages, public.projects, public.invoices, public.payments, public.notifications, public.support_tickets, public.support_messages, public.contact_messages, public.portfolio_projects, public.blog_posts, public.job_openings, public.job_applications, public.site_settings, public.activity_logs to authenticated;
grant insert on public.support_tickets, public.support_messages to authenticated;
