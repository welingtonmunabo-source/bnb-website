create table if not exists public.units (
  id text primary key,
  name text not null,
  location text not null,
  nightly numeric not null default 0,
  monthly numeric not null default 0,
  image text not null default '',
  images jsonb not null default '[]'::jsonb,
  sort_order integer not null default 0,
  updated_at timestamptz not null default now()
);

create index if not exists units_sort_order_id_idx
  on public.units (sort_order, id);

alter table public.units enable row level security;

grant select on public.units to anon, authenticated;
grant insert, update, delete on public.units to authenticated;

drop policy if exists "Anyone can view Cozyra units" on public.units;
create policy "Anyone can view Cozyra units"
  on public.units for select
  to anon, authenticated
  using (true);

drop policy if exists "Cozyra admin can insert units" on public.units;
create policy "Cozyra admin can insert units"
  on public.units for insert
  to authenticated
  with check ((auth.jwt() ->> 'email') = 'cozyrahome@gmail.com');

drop policy if exists "Cozyra admin can update units" on public.units;
create policy "Cozyra admin can update units"
  on public.units for update
  to authenticated
  using ((auth.jwt() ->> 'email') = 'cozyrahome@gmail.com')
  with check ((auth.jwt() ->> 'email') = 'cozyrahome@gmail.com');

drop policy if exists "Cozyra admin can delete units" on public.units;
create policy "Cozyra admin can delete units"
  on public.units for delete
  to authenticated
  using ((auth.jwt() ->> 'email') = 'cozyrahome@gmail.com');

insert into storage.buckets (id, name, public)
values ('cozyra-photos', 'cozyra-photos', true)
on conflict (id) do update set public = excluded.public;

drop policy if exists "Anyone can view Cozyra photos" on storage.objects;
create policy "Anyone can view Cozyra photos"
  on storage.objects for select
  to anon, authenticated
  using (bucket_id = 'cozyra-photos');

drop policy if exists "Cozyra admin can upload photos" on storage.objects;
create policy "Cozyra admin can upload photos"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'cozyra-photos'
    and (auth.jwt() ->> 'email') = 'cozyrahome@gmail.com'
  );

drop policy if exists "Cozyra admin can update photos" on storage.objects;
create policy "Cozyra admin can update photos"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'cozyra-photos'
    and (auth.jwt() ->> 'email') = 'cozyrahome@gmail.com'
  )
  with check (
    bucket_id = 'cozyra-photos'
    and (auth.jwt() ->> 'email') = 'cozyrahome@gmail.com'
  );

drop policy if exists "Cozyra admin can delete photos" on storage.objects;
create policy "Cozyra admin can delete photos"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'cozyra-photos'
    and (auth.jwt() ->> 'email') = 'cozyrahome@gmail.com'
  );

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
    and not exists (
      select 1
      from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = 'units'
    )
  then
    execute 'alter publication supabase_realtime add table public.units';
  end if;
end
$$;

notify pgrst, 'reload schema';
