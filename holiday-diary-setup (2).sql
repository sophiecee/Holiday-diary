-- Holiday Diary: tables and security for the shared apps Supabase project.
-- Run once in the SQL editor. Only the people listed in hol_members can see or change anything.

create table if not exists hol_members (
  user_id uuid primary key references auth.users(id) on delete cascade
);

create table if not exists hol_blocks (
  id uuid primary key default gen_random_uuid(),
  day date not null,
  child text not null check (child in ('F','S','A','B')),  -- A/B = Mum/Dad work hours
  start_h numeric(4,1) not null,
  end_h numeric(4,1) not null,
  constraint hol_blocks_times_check check (start_h >= 8.5 and end_h <= 18 and end_h > start_h and start_h * 2 = floor(start_h * 2) and end_h * 2 = floor(end_h * 2)),
  who text not null,
  note text,  -- optional plans/notes on a child's block
  working boolean,  -- work rows only: counts as working time
  updated_by uuid,
  updated_at timestamptz default now()
);
create index if not exists hol_blocks_day on hol_blocks(day);

create table if not exists hol_days (
  day date primary key,
  kind text not null check (kind in ('add','remove')),
  label text,
  updated_by uuid,
  updated_at timestamptz default now()
);

create table if not exists hol_settings (
  key text primary key,
  value jsonb not null,
  updated_by uuid,
  updated_at timestamptz default now()
);

create table if not exists hol_leave (
  day date not null,
  parent text not null,
  booked boolean not null default false,
  extra_h numeric(4,1),  -- on Mondays only: evening/weekend hours that week
  updated_by uuid,
  updated_at timestamptz default now(),
  primary key (day, parent)
);

alter table hol_members enable row level security;
alter table hol_blocks enable row level security;
alter table hol_days enable row level security;
alter table hol_settings enable row level security;
alter table hol_leave enable row level security;

create or replace function hol_is_member() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from hol_members where user_id = auth.uid())
$$;

drop policy if exists hol_members_self on hol_members;
create policy hol_members_self on hol_members for select to authenticated using (user_id = auth.uid());

drop policy if exists hol_blocks_all on hol_blocks;
create policy hol_blocks_all on hol_blocks for all to authenticated using (hol_is_member()) with check (hol_is_member());
drop policy if exists hol_days_all on hol_days;
create policy hol_days_all on hol_days for all to authenticated using (hol_is_member()) with check (hol_is_member());
drop policy if exists hol_settings_all on hol_settings;
create policy hol_settings_all on hol_settings for all to authenticated using (hol_is_member()) with check (hol_is_member());
drop policy if exists hol_leave_all on hol_leave;
create policy hol_leave_all on hol_leave for all to authenticated using (hol_is_member()) with check (hol_is_member());

grant select, insert, update, delete on hol_blocks, hol_days, hol_settings, hol_leave to authenticated;
grant select on hol_members to authenticated;
grant execute on function hol_is_member() to authenticated;

-- Recent changes: the database itself records every block added, changed or removed (kept 60 days).
create table if not exists hol_log (
  id bigint generated always as identity primary key,
  changed_at timestamptz not null default now(),
  changed_by uuid,
  action text not null,
  day date, child text, start_h numeric(4,1), end_h numeric(4,1), who text,
  old_start numeric(4,1), old_end numeric(4,1), old_who text
);
alter table hol_log enable row level security;
revoke all on hol_log from anon, authenticated;
grant select on hol_log to authenticated;
drop policy if exists hol_log_read on hol_log;
create policy hol_log_read on hol_log for select to authenticated using (hol_is_member());

create or replace function hol_log_change() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    insert into hol_log(changed_by, action, day, child, start_h, end_h, who)
    values (auth.uid(), 'added', new.day, new.child, new.start_h, new.end_h, new.who);
  elsif tg_op = 'DELETE' then
    insert into hol_log(changed_by, action, day, child, start_h, end_h, who)
    values (auth.uid(), 'removed', old.day, old.child, old.start_h, old.end_h, old.who);
  elsif (new.day, new.child, new.start_h, new.end_h, new.who, new.note, new.working)
     is distinct from (old.day, old.child, old.start_h, old.end_h, old.who, old.note, old.working) then
    insert into hol_log(changed_by, action, day, child, start_h, end_h, who, old_start, old_end, old_who)
    values (auth.uid(), 'changed', new.day, new.child, new.start_h, new.end_h, new.who, old.start_h, old.end_h, old.who);
  end if;
  delete from hol_log where changed_at < now() - interval '60 days';
  return null;
end $$;
revoke execute on function hol_log_change() from public, anon, authenticated;
drop trigger if exists hol_blocks_log on hol_blocks;
create trigger hol_blocks_log after insert or update or delete on hol_blocks for each row execute function hol_log_change();

-- Add you and E. Put your two exact login emails in (check gmail vs googlemail for E).
insert into hol_members (user_id)
select id from auth.users where email in ('YOUR_EMAIL_HERE', 'E_EMAIL_HERE')
on conflict do nothing;

-- Check: this should list two rows
select u.email from hol_members m join auth.users u on u.id = m.user_id;
select (1)
