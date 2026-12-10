-- Private original EPUB, one matching edition per authenticated account.
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('oracle-books','oracle-books',false,25165824,array['application/epub+zip']);
create policy oracle_book_read on storage.objects for select to authenticated
using (bucket_id='oracle-books' and name=(select auth.uid())::text || '/penguin-9780141966977.epub');
create policy oracle_book_upload on storage.objects for insert to authenticated
with check (bucket_id='oracle-books' and name=(select auth.uid())::text || '/penguin-9780141966977.epub');
create policy oracle_book_replace on storage.objects for update to authenticated
using (bucket_id='oracle-books' and name=(select auth.uid())::text || '/penguin-9780141966977.epub')
with check (bucket_id='oracle-books' and name=(select auth.uid())::text || '/penguin-9780141966977.epub');
