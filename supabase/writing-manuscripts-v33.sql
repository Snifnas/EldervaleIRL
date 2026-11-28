insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('quest-manuscripts', 'quest-manuscripts', false, 10485760, array['application/pdf']);

create policy manuscript_read on storage.objects for select to authenticated
using (bucket_id = 'quest-manuscripts' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy manuscript_add on storage.objects for insert to authenticated
with check (bucket_id = 'quest-manuscripts' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy manuscript_replace on storage.objects for update to authenticated
using (bucket_id = 'quest-manuscripts' and (storage.foldername(name))[1] = (select auth.uid())::text)
with check (bucket_id = 'quest-manuscripts' and (storage.foldername(name))[1] = (select auth.uid())::text);
