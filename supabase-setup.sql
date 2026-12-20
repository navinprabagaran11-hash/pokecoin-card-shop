-- PokéCoin Card Shop: online saves for Supabase.
-- Paste all of this into Supabase → SQL Editor → New query, then press Run. It's safe to run again.
-- Accounts are a trainer name and a password (stored hashed with bcrypt). No email is collected.
-- The table is locked: the game can only reach it through the functions below,
-- and each one checks the player's secret login token or password.

create schema if not exists extensions;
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

alter table public.pc_players enable row level security;
revoke all on public.pc_players from anon, authenticated;

-- Create an account.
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

-- Log in on any device.
create or replace function public.pc_login(p_name text, p_pass text) returns json
language plpgsql security definer set search_path = public, extensions as $$
declare r public.pc_players;
begin
  select * into r from public.pc_players where name_key = lower(trim(p_name));
  if r.id is null or r.pass <> crypt(p_pass, r.pass) then raise exception 'Wrong trainer name or password.'; end if;
  return json_build_object('id', r.id, 'name', r.name, 'token', r.token, 'save', r.save, 'saved_at', r.saved_at);
end $$;

-- Load the latest save.
create or replace function public.pc_load(p_token text) returns json
language plpgsql security definer set search_path = public as $$
declare r public.pc_players;
begin
  select * into r from public.pc_players where token = p_token;
  if r.id is null then raise exception 'Session expired. Please log in again.'; end if;
  return json_build_object('id', r.id, 'name', r.name, 'save', r.save, 'saved_at', r.saved_at);
end $$;

-- Save progress.
create or replace function public.pc_save(p_token text, p_save text, p_saved_at bigint, p_stats jsonb) returns bigint
language plpgsql security definer set search_path = public as $$
begin
  if length(p_save) > 3000000 then raise exception 'Save is too large.'; end if;
  update public.pc_players set save = p_save, saved_at = p_saved_at, stats = coalesce(p_stats, '{}'::jsonb), updated_at = now() where token = p_token;
  if not found then raise exception 'Session expired. Please log in again.'; end if;
  return p_saved_at;
end $$;

-- Delete an account for good (needs its password).
create or replace function public.pc_delete(p_token text, p_pass text) returns boolean
language plpgsql security definer set search_path = public, extensions as $$
declare r public.pc_players;
begin
  select * into r from public.pc_players where token = p_token;
  if r.id is null then raise exception 'Session expired. Please log in again.'; end if;
  if r.pass <> crypt(p_pass, r.pass) then raise exception 'Wrong password.'; end if;
  delete from public.pc_players where id = r.id;
  return true;
end $$;

revoke all on function public.pc_signup(text, text), public.pc_login(text, text), public.pc_load(text),
  public.pc_save(text, text, bigint, jsonb), public.pc_delete(text, text) from public;
grant execute on function public.pc_signup(text, text), public.pc_login(text, text), public.pc_load(text),
  public.pc_save(text, text, bigint, jsonb), public.pc_delete(text, text) to anon, authenticated;
