-- Fokus-Tresor: Rangliste und Freunde. Im Supabase SQL-Editor ausfuehren.
create table if not exists public.fokus_players (
  id uuid primary key default gen_random_uuid(),
  secret_hash text not null,
  name text not null default 'Spieler',
  code text not null unique,
  xp int not null default 0,
  streak int not null default 0,
  minutes int not null default 0,
  updated_at timestamptz not null default now()
);
create table if not exists public.fokus_friends (
  a uuid not null references public.fokus_players(id) on delete cascade,
  b uuid not null references public.fokus_players(id) on delete cascade,
  primary key (a, b)
);
alter table public.fokus_players enable row level security;
alter table public.fokus_friends enable row level security;
-- Keine Policies: Zugriff nur ueber die Funktionen unten (security definer).

create or replace function public.fokus_hash(s text) returns text language sql immutable
as $$ select encode(sha256(convert_to(s, 'utf8')), 'hex') $$;

create or replace function public.fokus_register(p_name text) returns json
language plpgsql security definer set search_path = public as $$
declare v_secret text := gen_random_uuid()::text; v_code text; v_id uuid;
begin
  loop
    v_code := upper(substr(md5(random()::text || clock_timestamp()::text), 1, 6));
    exit when not exists (select 1 from fokus_players where code = v_code);
  end loop;
  insert into fokus_players(secret_hash, name, code)
  values (fokus_hash(v_secret), left(coalesce(nullif(trim(p_name), ''), 'Spieler'), 20), v_code)
  returning id into v_id;
  return json_build_object('id', v_id, 'secret', v_secret, 'code', v_code);
end $$;

create or replace function public.fokus_submit(p_id uuid, p_secret text, p_name text, p_xp int, p_streak int, p_minutes int) returns json
language plpgsql security definer set search_path = public as $$
declare r fokus_players;
begin
  select * into r from fokus_players where id = p_id and secret_hash = fokus_hash(p_secret);
  if not found then return json_build_object('ok', false); end if;
  update fokus_players set
    name = left(coalesce(nullif(trim(p_name), ''), name), 20),
    xp = greatest(0, least(p_xp, r.xp + 3000)),
    streak = greatest(0, least(p_streak, 3650)),
    minutes = greatest(0, least(p_minutes, r.minutes + 1000)),
    updated_at = now()
  where id = p_id;
  return json_build_object('ok', true);
end $$;

create or replace function public.fokus_leaderboard(p_id uuid default null, p_limit int default 50) returns json
language sql security definer set search_path = public as $$
  select coalesce(json_agg(t order by t.rank), '[]'::json) from (
    select row_number() over (order by xp desc, updated_at asc) as rank, name, xp, streak, code,
           coalesce(id = p_id, false) as me
    from fokus_players
    where xp > 0 or id = p_id
    order by xp desc, updated_at asc
    limit least(greatest(p_limit, 1), 100)
  ) t
$$;

create or replace function public.fokus_my_rank(p_id uuid) returns int
language sql security definer set search_path = public as $$
  select (select count(*) + 1 from fokus_players o where o.xp > p.xp)::int from fokus_players p where p.id = p_id
$$;

create or replace function public.fokus_friends(p_id uuid, p_secret text) returns json
language plpgsql security definer set search_path = public as $$
begin
  if not exists (select 1 from fokus_players where id = p_id and secret_hash = fokus_hash(p_secret)) then
    return '[]'::json;
  end if;
  return (select coalesce(json_agg(t order by t.rank), '[]'::json) from (
    select row_number() over (order by xp desc, updated_at asc) as rank, name, xp, streak, code, (id = p_id) as me
    from fokus_players
    where id = p_id or id in (select b from fokus_friends where a = p_id)
  ) t);
end $$;

create or replace function public.fokus_add_friend(p_id uuid, p_secret text, p_code text) returns text
language plpgsql security definer set search_path = public as $$
declare f uuid;
begin
  if not exists (select 1 from fokus_players where id = p_id and secret_hash = fokus_hash(p_secret)) then return 'auth'; end if;
  select id into f from fokus_players where code = upper(trim(p_code));
  if f is null then return 'not_found'; end if;
  if f = p_id then return 'self'; end if;
  insert into fokus_friends(a, b) values (p_id, f), (f, p_id) on conflict do nothing;
  return 'ok';
end $$;

revoke all on function public.fokus_hash(text) from public, anon, authenticated;
revoke all on function public.fokus_register(text), public.fokus_submit(uuid,text,text,int,int,int),
  public.fokus_leaderboard(uuid,int), public.fokus_my_rank(uuid), public.fokus_friends(uuid,text),
  public.fokus_add_friend(uuid,text,text) from public;
grant execute on function public.fokus_register(text), public.fokus_submit(uuid,text,text,int,int,int),
  public.fokus_leaderboard(uuid,int), public.fokus_my_rank(uuid), public.fokus_friends(uuid,text),
  public.fokus_add_friend(uuid,text,text) to anon, authenticated;
