create table if not exists public.keepalive_check (
  id integer primary key
);

insert into public.keepalive_check (id)
values (1)
on conflict (id) do nothing;

alter table public.keepalive_check enable row level security;

grant select on public.keepalive_check to anon;

drop policy if exists "Allow anonymous keepalive check" on public.keepalive_check;
create policy "Allow anonymous keepalive check"
  on public.keepalive_check
  for select
  to anon
  using (true);
