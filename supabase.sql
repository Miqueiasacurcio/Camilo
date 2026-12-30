create table if not exists public.companies (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name text not null check (length(trim(name)) between 1 and 100),
  is_default boolean not null default false,
  unique (id, owner_id)
);

create table if not exists public.employees (
  id text primary key,
  owner_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name text not null check (length(trim(name)) between 1 and 100),
  rate numeric(12, 2) not null check (rate > 0),
  pix_key text,
  pix_key_type text check (pix_key_type in ('cpf', 'cnpj', 'email', 'phone', 'random')),
  unique (id, owner_id),
  check ((pix_key is null and pix_key_type is null) or (pix_key is not null and pix_key_type is not null))
);

create table if not exists public.attendances (
  id text primary key,
  owner_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  employee_id text not null,
  date date not null,
  rate numeric(12, 2) not null check (rate > 0),
  shift text,
  allocation text,
  unique (owner_id, employee_id, date),
  foreign key (employee_id, owner_id) references public.employees (id, owner_id) on delete cascade,
  constraint attendances_shift_valid check (shift is null or shift in ('manha', 'tarde', 'noite')),
  constraint attendances_allocation_valid check (allocation is null or allocation in ('viagem', 'carreta', 'dobra', 'real_moto'))
);
alter table public.attendances add column if not exists shift text;
alter table public.attendances add column if not exists allocation text;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'attendances_shift_valid'
      and conrelid = 'public.attendances'::regclass
  ) then
    alter table public.attendances
      add constraint attendances_shift_valid
      check (shift is null or shift in ('manha', 'tarde', 'noite'));
  end if;
  if not exists (
    select 1 from pg_constraint
    where conname = 'attendances_allocation_valid'
      and conrelid = 'public.attendances'::regclass
  ) then
    alter table public.attendances
      add constraint attendances_allocation_valid
      check (allocation is null or allocation in ('viagem', 'carreta', 'dobra', 'real_moto'));
  end if;
end;
$$;

create table if not exists public.advances (
  id text primary key,
  owner_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  employee_id text not null,
  date date not null,
  amount numeric(12, 2) not null check (amount > 0),
  note text not null default '',
  foreign key (employee_id, owner_id) references public.employees (id, owner_id) on delete cascade
);

create table if not exists public.weekly_payments (
  id text primary key,
  owner_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  employee_id text not null,
  period_start date not null,
  period_end date not null,
  amount numeric(12, 2) not null check (amount > 0),
  paid_at timestamptz not null,
  unique (owner_id, employee_id, period_start, period_end),
  check (period_end >= period_start),
  foreign key (employee_id, owner_id) references public.employees (id, owner_id) on delete cascade
);

create table if not exists public.activity_log (
  id text primary key,
  owner_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  event_type text not null check (event_type in (
    'payment_marked', 'payment_undone',
    'attendance_added', 'attendance_deleted',
    'advance_added', 'advance_deleted', 'employee_deleted'
  )),
  entity_type text not null check (entity_type in ('payment', 'attendance', 'advance', 'employee')),
  entity_id text not null,
  employee_id text,
  event_at timestamptz not null default now(),
  details jsonb not null default '{}'::jsonb
);
create index if not exists activity_log_owner_time_idx on public.activity_log (owner_id, event_at desc);

alter table public.employees add column if not exists company_id uuid;
alter table public.attendances add column if not exists company_id uuid;
alter table public.advances add column if not exists company_id uuid;
alter table public.weekly_payments add column if not exists company_id uuid;
alter table public.activity_log add column if not exists company_id uuid;

insert into public.companies (owner_id, name, is_default)
select u.id, 'CAMILO', true
from auth.users u
where not exists (
  select 1 from public.companies c where c.owner_id = u.id and c.is_default
);

update public.companies
set name = 'CAMILO'
where is_default and lower(name) = 'empresa x';

insert into public.companies (owner_id, name, is_default)
select u.id, 'SUALOG', false
from auth.users u
where not exists (
  select 1 from public.companies c where c.owner_id = u.id and lower(c.name) = 'sualog'
);

update public.employees e set company_id = c.id
from public.companies c
where e.company_id is null and c.owner_id = e.owner_id and c.is_default;
update public.attendances a set company_id = c.id
from public.companies c
where a.company_id is null and c.owner_id = a.owner_id and c.is_default;
update public.advances a set company_id = c.id
from public.companies c
where a.company_id is null and c.owner_id = a.owner_id and c.is_default;
update public.weekly_payments p set company_id = c.id
from public.companies c
where p.company_id is null and c.owner_id = p.owner_id and c.is_default;
update public.activity_log l set company_id = c.id
from public.companies c
where l.company_id is null and c.owner_id = l.owner_id and c.is_default;

create unique index if not exists companies_one_default_per_owner
  on public.companies (owner_id) where is_default;
create unique index if not exists companies_owner_name_unique
  on public.companies (owner_id, lower(name));

alter table public.employees alter column company_id set not null;
alter table public.attendances alter column company_id set not null;
alter table public.advances alter column company_id set not null;
alter table public.weekly_payments alter column company_id set not null;
alter table public.activity_log alter column company_id set not null;

alter table public.attendances drop constraint if exists attendances_employee_id_owner_id_fkey;
alter table public.attendances drop constraint if exists attendances_owner_id_employee_id_date_key;
alter table public.attendances drop constraint if exists attendances_company_owner_fkey;
alter table public.attendances drop constraint if exists attendances_employee_company_owner_fkey;
alter table public.attendances drop constraint if exists attendances_company_employee_date_key;
alter table public.advances drop constraint if exists advances_employee_id_owner_id_fkey;
alter table public.advances drop constraint if exists advances_company_owner_fkey;
alter table public.advances drop constraint if exists advances_employee_company_owner_fkey;
alter table public.weekly_payments drop constraint if exists weekly_payments_employee_id_owner_id_fkey;
alter table public.weekly_payments drop constraint if exists weekly_payments_owner_id_employee_id_period_start_period_end_key;
alter table public.weekly_payments drop constraint if exists weekly_payments_company_owner_fkey;
alter table public.weekly_payments drop constraint if exists weekly_payments_employee_company_owner_fkey;
alter table public.weekly_payments drop constraint if exists weekly_payments_company_employee_period_key;
alter table public.activity_log drop constraint if exists activity_log_company_owner_fkey;
alter table public.employees drop constraint if exists employees_company_owner_fkey;
alter table public.employees drop constraint if exists employees_id_company_owner_key;

alter table public.employees add constraint employees_company_owner_fkey
  foreign key (company_id, owner_id) references public.companies (id, owner_id) on delete cascade;
alter table public.employees add constraint employees_id_company_owner_key
  unique (id, company_id, owner_id);

alter table public.attendances add constraint attendances_company_owner_fkey
  foreign key (company_id, owner_id) references public.companies (id, owner_id) on delete cascade;
alter table public.attendances add constraint attendances_employee_company_owner_fkey
  foreign key (employee_id, company_id, owner_id)
  references public.employees (id, company_id, owner_id) on delete cascade;
alter table public.attendances add constraint attendances_company_employee_date_key
  unique (company_id, employee_id, date);

alter table public.advances add constraint advances_company_owner_fkey
  foreign key (company_id, owner_id) references public.companies (id, owner_id) on delete cascade;
alter table public.advances add constraint advances_employee_company_owner_fkey
  foreign key (employee_id, company_id, owner_id)
  references public.employees (id, company_id, owner_id) on delete cascade;

alter table public.weekly_payments add constraint weekly_payments_company_owner_fkey
  foreign key (company_id, owner_id) references public.companies (id, owner_id) on delete cascade;
alter table public.weekly_payments add constraint weekly_payments_employee_company_owner_fkey
  foreign key (employee_id, company_id, owner_id)
  references public.employees (id, company_id, owner_id) on delete cascade;
alter table public.weekly_payments add constraint weekly_payments_company_employee_period_key
  unique (company_id, employee_id, period_start, period_end);

alter table public.activity_log add constraint activity_log_company_owner_fkey
  foreign key (company_id, owner_id) references public.companies (id, owner_id) on delete cascade;

alter table public.companies enable row level security;
alter table public.employees enable row level security;
alter table public.attendances enable row level security;
alter table public.advances enable row level security;
alter table public.weekly_payments enable row level security;
alter table public.activity_log enable row level security;

drop policy if exists "Employees are private to their owner" on public.employees;
drop policy if exists "Companies are private to their owner" on public.companies;
create policy "Companies are private to their owner" on public.companies
  for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

create policy "Employees are private to their owner" on public.employees
  for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

drop policy if exists "Attendances are private to their owner" on public.attendances;
create policy "Attendances are private to their owner" on public.attendances
  for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

drop policy if exists "Advances are private to their owner" on public.advances;
create policy "Advances are private to their owner" on public.advances
  for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

drop policy if exists "Weekly payments are private to their owner" on public.weekly_payments;
create policy "Weekly payments are private to their owner" on public.weekly_payments
  for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

drop policy if exists "Activity log is private to its owner" on public.activity_log;
create policy "Activity log is private to its owner" on public.activity_log
  for select to authenticated
  using (owner_id = (select auth.uid()));

drop policy if exists "Activity log entries are private to their owner" on public.activity_log;
create policy "Activity log entries are private to their owner" on public.activity_log
  for insert to authenticated
  with check (owner_id = (select auth.uid()));

grant usage on schema public to authenticated;
grant select, insert on public.companies to authenticated;
grant select, insert, update, delete on public.employees, public.attendances, public.advances, public.weekly_payments to authenticated;
grant select, insert on public.activity_log to authenticated;

drop function if exists public.save_diaria_state(jsonb, jsonb);
drop function if exists public.save_diaria_state(jsonb);
drop function if exists public.save_diaria_state(uuid, jsonb, jsonb);

create or replace function public.save_diaria_state(p_company_id uuid, p_state jsonb, p_audit_events jsonb)
returns void
language plpgsql
security invoker
set search_path = public, pg_temp
as $$
declare
  v_owner uuid := auth.uid();
begin
  if v_owner is null then
    raise exception 'Authentication required';
  end if;
  if not exists (
    select 1 from public.companies c where c.id = p_company_id and c.owner_id = v_owner
  ) then
    raise exception 'Company not found or access denied';
  end if;

  if jsonb_typeof(p_state -> 'employees') is distinct from 'array'
     or jsonb_typeof(p_state -> 'attendances') is distinct from 'array'
     or jsonb_typeof(p_state -> 'advances') is distinct from 'array'
     or jsonb_typeof(p_state -> 'payments') is distinct from 'array' then
    raise exception 'Invalid state format';
  end if;
  if jsonb_typeof(p_audit_events) is distinct from 'array' then
    raise exception 'Invalid audit event format';
  end if;

  delete from public.weekly_payments where owner_id = v_owner and company_id = p_company_id;
  delete from public.advances where owner_id = v_owner and company_id = p_company_id;
  delete from public.attendances where owner_id = v_owner and company_id = p_company_id;
  delete from public.employees where owner_id = v_owner and company_id = p_company_id;

  insert into public.employees (id, owner_id, company_id, name, rate, pix_key, pix_key_type)
  select e.id, v_owner, p_company_id, e.name, e.rate, nullif(e.pix_key, ''), nullif(e.pix_key_type, '')
  from jsonb_to_recordset(p_state -> 'employees') as e(
    id text, name text, rate numeric, pix_key text, pix_key_type text
  );

  insert into public.attendances (id, owner_id, company_id, employee_id, date, rate, shift, allocation)
  select a.id, v_owner, p_company_id, a.employee_id, a.date, a.rate, a.shift, a.allocation
  from jsonb_to_recordset(p_state -> 'attendances') as a(
    id text, employee_id text, date date, rate numeric, shift text, allocation text
  );

  insert into public.advances (id, owner_id, company_id, employee_id, date, amount, note)
  select a.id, v_owner, p_company_id, a.employee_id, a.date, a.amount, coalesce(a.note, '')
  from jsonb_to_recordset(p_state -> 'advances') as a(
    id text, employee_id text, date date, amount numeric, note text
  );

  insert into public.weekly_payments (id, owner_id, company_id, employee_id, period_start, period_end, amount, paid_at)
  select p.id, v_owner, p_company_id, p.employee_id, p.period_start, p.period_end, p.amount, p.paid_at
  from jsonb_to_recordset(p_state -> 'payments') as p(
    id text, employee_id text, period_start date, period_end date, amount numeric, paid_at timestamptz
  );

  insert into public.activity_log (id, owner_id, company_id, event_type, entity_type, entity_id, employee_id, event_at, details)
  select e.id, v_owner, p_company_id, e.event_type, e.entity_type, e.entity_id, e.employee_id, coalesce(e.event_at, now()), coalesce(e.details, '{}'::jsonb)
  from jsonb_to_recordset(p_audit_events) as e(
    id text, event_type text, entity_type text, entity_id text, employee_id text, event_at timestamptz, details jsonb
  )
  on conflict (id) do nothing;
end;
$$;

grant execute on function public.save_diaria_state(uuid, jsonb, jsonb) to authenticated;

notify pgrst, 'reload schema';
