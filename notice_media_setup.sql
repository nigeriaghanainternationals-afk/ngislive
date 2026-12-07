-- NGIS: pictures / voice notes / videos / PDFs in parent notifications. Run ONCE in Supabase > SQL Editor
-- (after notifications_setup.sql and v10_setup.sql). Safe to run again.

alter table public.announcements    add column if not exists attachment_url  text;
alter table public.announcements    add column if not exists attachment_type text;   -- image | audio | video | document
alter table public.announcements    add column if not exists attachment_name text;
alter table public.notification_log add column if not exists attachment_url  text;
alter table public.notification_log add column if not exists attachment_type text;

-- Public bucket: parents open the link without logging in. Each file sits in a random 32-character
-- folder, so a link cannot be guessed. Limit 20 MB per file.
insert into storage.buckets (id, name, public, file_size_limit)
values ('notice-media', 'notice-media', true, 20971520)
on conflict (id) do update set public = true, file_size_limit = 20971520;

drop policy if exists "nm_upload" on storage.objects;
create policy "nm_upload" on storage.objects
  for insert to anon, authenticated
  with check (bucket_id = 'notice-media');

notify pgrst, 'reload schema';
