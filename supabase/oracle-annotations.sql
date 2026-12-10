-- Per-aphorism private notes; empty body is a deletion tombstone.
create table public.oracle_annotations (
 owner_id uuid not null references auth.users(id) on delete cascade,
 aphorism_id text not null check (aphorism_id ~ '^oracle-(00[1-9]|0[1-9][0-9]|[12][0-9][0-9]|300)$'),
 body text not null check (char_length(body) <= 2000),
 edited_at timestamptz not null,
 primary key (owner_id, aphorism_id)
);
alter table public.oracle_annotations enable row level security;
revoke all on public.oracle_annotations from public, anon, authenticated;
grant select,insert,update on public.oracle_annotations to authenticated;
create policy oracle_annotations_select on public.oracle_annotations for select to authenticated using (owner_id=(select auth.uid()));
create policy oracle_annotations_insert on public.oracle_annotations for insert to authenticated with check (owner_id=(select auth.uid()));
create policy oracle_annotations_update on public.oracle_annotations for update to authenticated using (owner_id=(select auth.uid())) with check (owner_id=(select auth.uid()));
create function public.save_oracle_annotation(p_id text,p_body text,p_edited_at timestamptz)
returns void language sql security invoker set search_path = '' as $$
 insert into public.oracle_annotations(owner_id,aphorism_id,body,edited_at)
 values ((select auth.uid()),p_id,p_body,p_edited_at)
 on conflict (owner_id,aphorism_id) do update
 set body=excluded.body,edited_at=excluded.edited_at
 where excluded.edited_at > oracle_annotations.edited_at;
$$;
revoke all on function public.save_oracle_annotation(text,text,timestamptz) from public, anon;
grant execute on function public.save_oracle_annotation(text,text,timestamptz) to authenticated;
