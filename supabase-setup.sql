create table if not exists public.shared_tracker_members (
  email text primary key check (email = lower(email))
);

alter table public.shared_tracker_members enable row level security;
revoke all on public.shared_tracker_members from anon, authenticated;

create or replace function public.is_shared_tracker_member()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.shared_tracker_members
    where email = lower(auth.jwt() ->> 'email')
  );
$$;

revoke all on function public.is_shared_tracker_member() from public;
grant execute on function public.is_shared_tracker_member() to authenticated;

create table if not exists public.shared_tracker (
  id integer primary key check (id = 1),
  data jsonb not null,
  revision bigint not null default 1,
  updated_at timestamptz not null default now()
);

alter table public.shared_tracker enable row level security;

drop policy if exists "Anyone can read the shared tracker" on public.shared_tracker;
create policy "Anyone can read the shared tracker"
  on public.shared_tracker for select
  to anon, authenticated
  using (true);

drop policy if exists "Members can create the shared tracker" on public.shared_tracker;
create policy "Members can create the shared tracker"
  on public.shared_tracker for insert
  to authenticated
  with check (public.is_shared_tracker_member());

drop policy if exists "Members can update the shared tracker" on public.shared_tracker;
create policy "Members can update the shared tracker"
  on public.shared_tracker for update
  to authenticated
  using (public.is_shared_tracker_member())
  with check (public.is_shared_tracker_member());

grant select on public.shared_tracker to anon, authenticated;
grant insert, update on public.shared_tracker to authenticated;

create or replace function public.save_shared_tracker(p_data jsonb, p_expected_revision bigint)
returns bigint
language plpgsql
security invoker
set search_path = ''
as $$
declare
  current_revision bigint;
begin
  if not public.is_shared_tracker_member() then
    raise insufficient_privilege using message = 'You are not allowed to edit this tracker.';
  end if;

  select revision
    into current_revision
    from public.shared_tracker
    where id = 1
    for update;

  if not found then
    if p_expected_revision <> 0 then
      raise serialization_failure using message = 'Tracker changed. Reload before saving.';
    end if;

    insert into public.shared_tracker (id, data, revision)
    values (1, p_data, 1);
    return 1;
  end if;

  if current_revision <> p_expected_revision then
    raise serialization_failure using message = 'Tracker changed. Reload before saving.';
  end if;

  update public.shared_tracker
    set data = p_data,
        revision = current_revision + 1,
        updated_at = now()
    where id = 1;

  return current_revision + 1;
end;
$$;

revoke all on function public.save_shared_tracker(jsonb, bigint) from public;
grant execute on function public.save_shared_tracker(jsonb, bigint) to authenticated;

do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'shared_tracker'
  ) then
    alter publication supabase_realtime add table public.shared_tracker;
  end if;
end;
$$;
