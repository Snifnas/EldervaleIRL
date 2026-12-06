-- PA1 candidate: private album, separate from progression. Apply only after disposable-user tests.
begin;
create table public.photo_album (
  owner_id uuid not null references auth.users(id) on delete cascade,
  id uuid not null default gen_random_uuid(),
  quest_key text not null check (quest_key ~ '^[a-z0-9]+(-[a-z0-9]+)*$' and char_length(quest_key)<=120),
  digest text not null check (digest ~ '^[a-f0-9]{64}$'),
  title text not null default '' check (char_length(title)<=120),
  caption text not null default '' check (char_length(caption)<=2000),
  photographed_on date,
  favourite boolean not null default false,
  frame_slot smallint check (frame_slot between 1 and 4),
  created_at timestamptz not null default now(),
  revision integer not null default 1 check (revision>0),
  primary key(owner_id,id),
  unique(owner_id,quest_key,digest),
  unique(owner_id,frame_slot)
);
alter table public.photo_album enable row level security;
revoke all on public.photo_album from public,anon,authenticated;
grant select,delete on public.photo_album to authenticated;
grant insert (owner_id,id,quest_key,digest,title,caption,photographed_on,favourite) on public.photo_album to authenticated;
grant update (title,caption,photographed_on,favourite,frame_slot,revision) on public.photo_album to authenticated;
create policy photo_read on public.photo_album for select to authenticated using ((select auth.uid())=owner_id);
create policy photo_add on public.photo_album for insert to authenticated with check ((select auth.uid())=owner_id);
create policy photo_edit on public.photo_album for update to authenticated using ((select auth.uid())=owner_id) with check ((select auth.uid())=owner_id);
create policy photo_remove on public.photo_album for delete to authenticated using ((select auth.uid())=owner_id);
create function public.photo_album_revision_guard() returns trigger language plpgsql security invoker set search_path='' as $$
begin
  if new.revision<>old.revision+1 then raise exception 'Photo revision mismatch' using errcode='40001'; end if;
  return new;
end; $$;
revoke all on function public.photo_album_revision_guard() from public,anon,authenticated;
create trigger photo_album_revision_guard before update on public.photo_album for each row execute function public.photo_album_revision_guard();
create index photo_album_recent on public.photo_album(owner_id,created_at desc,id);
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('quest-photos','quest-photos',false,4194304,array['image/jpeg']);
-- Immutable, independently named objects: owner/id/full.jpg and owner/id/thumb.jpg.
-- No public URLs, no upsert, no access to another owner folder.
create policy photo_objects_read on storage.objects for select to authenticated using (
 bucket_id='quest-photos' and (storage.foldername(name))[1]=(select auth.uid())::text
);
create policy photo_objects_add on storage.objects for insert to authenticated with check (
 bucket_id='quest-photos' and (storage.foldername(name))[1]=(select auth.uid())::text
 and cardinality(storage.foldername(name))=2
 and (storage.foldername(name))[2] ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
 and storage.filename(name) in ('full.jpg','thumb.jpg')
);
create policy photo_objects_remove on storage.objects for delete to authenticated using (
 bucket_id='quest-photos' and (storage.foldername(name))[1]=(select auth.uid())::text
);
commit;
