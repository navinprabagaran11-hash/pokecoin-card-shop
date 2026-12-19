-- PokéCoin Card Shop: online database setup for Supabase.
-- Paste all of this into Supabase → SQL Editor → New query, then press Run. Safe to run again.
-- Accounts are a trainer name + password (hashed with bcrypt). The tables are locked: the game can only
-- reach them through the functions below, and each function checks the player's secret token.

create extension if not exists pgcrypto with schema extensions;

create table if not exists public.pc_players (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  name_key text not null unique,
  pass text not null,
  token text not null unique,
  save text,
  saved_at bigint not null default 0,
  stats jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.pc_feed (
  id bigserial primary key,
  player uuid not null references public.pc_players(id) on delete cascade,
  name text not null,
  card text not null,
  label text,
  value int not null default 0,
  at timestamptz not null default now()
);

create table if not exists public.pc_trades (
  id bigserial primary key,
  from_id uuid not null references public.pc_players(id) on delete cascade,
  to_id uuid not null references public.pc_players(id) on delete cascade,
  give jsonb not null,
  want jsonb not null,
  status text not null default 'pending',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.pc_players enable row level security;
alter table public.pc_feed enable row level security;
alter table public.pc_trades enable row level security;
revoke all on public.pc_players, public.pc_feed, public.pc_trades from anon, authenticated;

create or replace function public.pc_signup(p_name text, p_pass text) returns json
language plpgsql security definer set search_path = public, extensions as $$
declare k text := lower(trim(p_name)); t text; r public.pc_players;
begin
  if length(trim(p_name)) < 2 or length(trim(p_name)) > 20 then raise exception 'Trainer names must be 2 to 20 characters.'; end if;
  if trim(p_name) !~ '^[A-Za-z0-9 _.-]+$' then raise exception 'Use only letters, numbers, spaces, dots, dashes and underscores.'; end if;
  if length(p_pass) < 4 then raise exception 'Passwords must be at least 4 characters.'; end if;
  if exists (select 1 from public.pc_players where name_key = k) then raise exception 'That trainer name is taken. Try another.'; end if;
  t := encode(gen_random_bytes(24), 'hex');
  insert into public.pc_players(name, name_key, pass, token) values (trim(p_name), k, crypt(p_pass, gen_salt('bf')), t) returning * into r;
  return json_build_object('id', r.id, 'name', r.name, 'token', t);
end $$;

create or replace function public.pc_login(p_name text, p_pass text) returns json
language plpgsql security definer set search_path = public, extensions as $$
declare r public.pc_players;
begin
  select * into r from public.pc_players where name_key = lower(trim(p_name));
  if r.id is null or r.pass <> crypt(p_pass, r.pass) then raise exception 'Wrong trainer name or password.'; end if;
  return json_build_object('id', r.id, 'name', r.name, 'token', r.token, 'save', r.save, 'saved_at', r.saved_at);
end $$;

create or replace function public.pc_load(p_token text) returns json
language plpgsql security definer set search_path = public as $$
declare r public.pc_players;
begin
  select * into r from public.pc_players where token = p_token;
  if r.id is null then raise exception 'Session expired. Please log in again.'; end if;
  return json_build_object('id', r.id, 'name', r.name, 'save', r.save, 'saved_at', r.saved_at);
end $$;

create or replace function public.pc_save(p_token text, p_save text, p_saved_at bigint, p_stats jsonb) returns bigint
language plpgsql security definer set search_path = public as $$
begin
  if length(p_save) > 3000000 then raise exception 'Save is too large.'; end if;
  update public.pc_players set save = p_save, saved_at = p_saved_at, stats = coalesce(p_stats, '{}'::jsonb), updated_at = now() where token = p_token;
  if not found then raise exception 'Session expired. Please log in again.'; end if;
  return p_saved_at;
end $$;

create or replace function public.pc_board() returns setof json
language sql security definer set search_path = public as $$
  select json_build_object('id', id, 'name', name, 'stats', stats, 'updated_at', updated_at)
  from public.pc_players order by updated_at desc limit 200;
$$;

create or replace function public.pc_post(p_token text, p_card text, p_label text, p_value int) returns void
language plpgsql security definer set search_path = public as $$
declare r public.pc_players;
begin
  select * into r from public.pc_players where token = p_token;
  if r.id is null then return; end if;
  if (select count(*) from public.pc_feed where player = r.id and at > now() - interval '1 minute') >= 5 then return; end if;
  insert into public.pc_feed(player, name, card, label, value) values (r.id, r.name, left(p_card, 40), left(p_label, 40), p_value);
  delete from public.pc_feed where id in (select id from public.pc_feed order by at desc offset 300);
end $$;

create or replace function public.pc_feed() returns setof json
language sql security definer set search_path = public as $$
  select json_build_object('name', name, 'card', card, 'label', label, 'value', value, 'at', at)
  from public.pc_feed order by at desc limit 40;
$$;

create or replace function public.pc_trade_send(p_token text, p_to uuid, p_give jsonb, p_want jsonb) returns bigint
language plpgsql security definer set search_path = public as $$
declare r public.pc_players; nid bigint;
begin
  select * into r from public.pc_players where token = p_token;
  if r.id is null then raise exception 'Session expired. Please log in again.'; end if;
  if p_to = r.id then raise exception 'You can’t trade with yourself.'; end if;
  if not exists (select 1 from public.pc_players where id = p_to) then raise exception 'That player doesn’t exist.'; end if;
  if (select count(*) from public.pc_trades where from_id = r.id and status = 'pending') >= 10 then raise exception 'You already have 10 open offers. Cancel one first.'; end if;
  insert into public.pc_trades(from_id, to_id, give, want) values (r.id, p_to, p_give, p_want) returning id into nid;
  return nid;
end $$;

create or replace function public.pc_trades(p_token text) returns setof json
language plpgsql security definer set search_path = public as $$
declare r public.pc_players;
begin
  select * into r from public.pc_players where token = p_token;
  if r.id is null then raise exception 'Session expired. Please log in again.'; end if;
  return query select json_build_object('id', t.id, 'from_id', t.from_id, 'to_id', t.to_id, 'from_name', f.name, 'to_name', o.name,
      'give', t.give, 'want', t.want, 'status', t.status, 'created_at', t.created_at)
    from public.pc_trades t join public.pc_players f on f.id = t.from_id join public.pc_players o on o.id = t.to_id
    where t.from_id = r.id or t.to_id = r.id order by t.created_at desc limit 60;
end $$;

-- Allowed moves: the receiver accepts or declines a pending offer; the sender cancels a pending one,
-- marks an accepted one done once collected, or closes a declined one once refunded.
create or replace function public.pc_trade_set(p_token text, p_id bigint, p_status text) returns boolean
language plpgsql security definer set search_path = public as $$
declare r public.pc_players;
begin
  select * into r from public.pc_players where token = p_token;
  if r.id is null then raise exception 'Session expired. Please log in again.'; end if;
  update public.pc_trades set status = p_status, updated_at = now()
   where id = p_id and (
     (p_status in ('accepted', 'declined') and to_id = r.id and status = 'pending') or
     (p_status = 'cancelled' and from_id = r.id and status = 'pending') or
     (p_status = 'done' and from_id = r.id and status = 'accepted') or
     (p_status = 'closed' and from_id = r.id and status = 'declined'));
  return found;
end $$;

revoke all on function public.pc_signup(text, text), public.pc_login(text, text), public.pc_load(text), public.pc_save(text, text, bigint, jsonb),
  public.pc_board(), public.pc_post(text, text, text, int), public.pc_feed(), public.pc_trade_send(text, uuid, jsonb, jsonb),
  public.pc_trades(text), public.pc_trade_set(text, bigint, text) from public;
grant execute on function public.pc_signup(text, text), public.pc_login(text, text), public.pc_load(text), public.pc_save(text, text, bigint, jsonb),
  public.pc_board(), public.pc_post(text, text, text, int), public.pc_feed(), public.pc_trade_send(text, uuid, jsonb, jsonb),
  public.pc_trades(text), public.pc_trade_set(text, bigint, text) to anon, authenticated;
