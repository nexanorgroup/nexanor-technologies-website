-- Nexanor Technologies | Enterprise customer workspace migration
-- Run AFTER supabase-schema.sql in the Supabase SQL Editor.
-- Adds project milestones, secure project conversations and private client files.

create table if not exists public.project_milestones (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.projects(id) on delete cascade,
  title text not null,
  description text,
  status text not null default 'upcoming' check (status in ('upcoming','in_progress','completed','blocked')),
  due_date date,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.project_messages (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.projects(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  sender_role text not null check (sender_role in ('customer','admin')),
  message text not null check (char_length(message) between 1 and 4000),
  created_at timestamptz not null default now()
);

create table if not exists public.project_files (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.projects(id) on delete cascade,
  customer_id uuid not null references public.profiles(id) on delete cascade,
  uploader_id uuid not null references public.profiles(id) on delete cascade,
  file_name text not null,
  storage_path text not null unique,
  mime_type text not null default 'application/octet-stream',
  size_bytes bigint not null default 0 check (size_bytes >= 0),
  created_at timestamptz not null default now()
);

alter table public.project_milestones enable row level security;
alter table public.project_messages enable row level security;
alter table public.project_files enable row level security;

-- Customers can see milestones only for their own projects. Admins maintain milestones.
drop policy if exists "project_milestones_customer_read" on public.project_milestones;
create policy "project_milestones_customer_read" on public.project_milestones
for select to authenticated using (
  public.is_nexanor_admin() or exists (
    select 1 from public.projects p where p.id = project_id and p.customer_id = auth.uid()
  )
);
drop policy if exists "project_milestones_admin_manage" on public.project_milestones;
create policy "project_milestones_admin_manage" on public.project_milestones
for all to authenticated using (public.is_nexanor_admin()) with check (public.is_nexanor_admin());

-- Project conversations are visible only to the project owner and Nexanor admins.
drop policy if exists "project_messages_participant_read" on public.project_messages;
create policy "project_messages_participant_read" on public.project_messages
for select to authenticated using (
  public.is_nexanor_admin() or exists (
    select 1 from public.projects p where p.id = project_id and p.customer_id = auth.uid()
  )
);
drop policy if exists "project_messages_participant_send" on public.project_messages;
create policy "project_messages_participant_send" on public.project_messages
for insert to authenticated with check (
  sender_id = auth.uid() and (
    (public.is_nexanor_admin() and sender_role = 'admin') or
    (not public.is_nexanor_admin() and sender_role = 'customer' and exists (
      select 1 from public.projects p where p.id = project_id and p.customer_id = auth.uid()
    ))
  )
);

-- File metadata is private to the project owner and admins.
drop policy if exists "project_files_participant_read" on public.project_files;
create policy "project_files_participant_read" on public.project_files
for select to authenticated using (
  public.is_nexanor_admin() or (customer_id = auth.uid() and exists (
    select 1 from public.projects p where p.id = project_id and p.customer_id = auth.uid()
  ))
);
drop policy if exists "project_files_customer_upload" on public.project_files;
create policy "project_files_customer_upload" on public.project_files
for insert to authenticated with check (
  customer_id = auth.uid() and uploader_id = auth.uid() and exists (
    select 1 from public.projects p where p.id = project_id and p.customer_id = auth.uid()
  )
);
drop policy if exists "project_files_admin_manage" on public.project_files;
create policy "project_files_admin_manage" on public.project_files
for all to authenticated using (public.is_nexanor_admin()) with check (public.is_nexanor_admin());

grant select on public.project_milestones, public.project_messages, public.project_files to authenticated;
grant insert on public.project_messages, public.project_files to authenticated;
grant insert, update, delete on public.project_milestones to authenticated;
grant select, insert, update, delete on public.project_messages, public.project_files to authenticated;

-- Private Storage bucket for customer project documents (not public URLs).
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'nexanor-client-files',
  'nexanor-client-files',
  false,
  20971520,
  array[
    'application/pdf','image/jpeg','image/png','image/webp',
    'application/msword','application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'application/vnd.ms-excel','application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'application/zip','text/plain'
  ]
)
on conflict (id) do update set
  public = false,
  file_size_limit = 20971520,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "client_files_owner_or_admin_read" on storage.objects;
create policy "client_files_owner_or_admin_read" on storage.objects
for select to authenticated using (
  bucket_id = 'nexanor-client-files' and (
    public.is_nexanor_admin() or split_part(name, '/', 1) = auth.uid()::text
  )
);
drop policy if exists "client_files_owner_upload" on storage.objects;
create policy "client_files_owner_upload" on storage.objects
for insert to authenticated with check (
  bucket_id = 'nexanor-client-files' and (public.is_nexanor_admin() or split_part(name, '/', 1) = auth.uid()::text)
);
drop policy if exists "client_files_owner_update" on storage.objects;
drop policy if exists "client_files_admin_update" on storage.objects;
create policy "client_files_admin_update" on storage.objects
for update to authenticated using (bucket_id = 'nexanor-client-files' and public.is_nexanor_admin())
with check (bucket_id = 'nexanor-client-files' and public.is_nexanor_admin());
drop policy if exists "client_files_owner_delete" on storage.objects;
drop policy if exists "client_files_admin_delete" on storage.objects;
create policy "client_files_admin_delete" on storage.objects
for delete to authenticated using (bucket_id = 'nexanor-client-files' and public.is_nexanor_admin());
