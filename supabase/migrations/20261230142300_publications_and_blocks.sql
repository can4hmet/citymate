-- First publication boundary: the Mersin hospital pilot. There are no seed
-- records. Only an editorial import may supply source and rights evidence.
create table citymate_private.places (
  id uuid primary key default gen_random_uuid(),
  city text not null check (city = 'mersin'),
  category text not null check (category = 'hospitals'),
  name text not null check (length(btrim(name)) between 1 and 160),
  address text not null check (length(btrim(address)) between 1 and 400),
  latitude double precision not null check (latitude between 35.8 and 37.5),
  longitude double precision not null check (longitude between 32 and 35.5),
  source_reference text not null check (btrim(source_reference) <> ''),
  source_updated_at timestamptz not null,
  verified_at timestamptz,
  coordinates_verified_at timestamptz,
  publication_rights text,
  published_at timestamptz,
  valid_until timestamptz,
  check (published_at is null or (
    verified_at is not null and verified_at between source_updated_at and published_at
    and coordinates_verified_at is not null
    and coordinates_verified_at between source_updated_at and published_at
    and nullif(btrim(publication_rights), '') is not null
    and valid_until is not null and valid_until > published_at
  ))
);
create index places_by_city on citymate_private.places (city, name, id)
  where published_at is not null;

-- The author explicitly supplies a public label with the moderated review.
-- Private profile names and contact details are never joined or copied.
create table citymate_private.place_reviews (
  id uuid primary key default gen_random_uuid(),
  place_id uuid not null references citymate_private.places (id) on delete cascade,
  author_id uuid not null references auth.users (id) on delete cascade,
  author_label text not null check (length(btrim(author_label)) between 1 and 80),
  body text not null check (length(btrim(body)) between 1 and 2000),
  published_at timestamptz
);
create index reviews_by_place on citymate_private.place_reviews (place_id, published_at desc, id);
create index reviews_by_author on citymate_private.place_reviews (author_id);

create table citymate_private.account_blocks (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users (id) on delete cascade,
  target_place uuid references citymate_private.places (id) on delete cascade,
  target_user uuid references auth.users (id) on delete cascade,
  source_review uuid references citymate_private.place_reviews (id) on delete set null,
  created_at timestamptz not null default now(),
  check (num_nonnulls(target_place, target_user) = 1 and target_user is distinct from owner_id),
  check (source_review is null or target_user is not null),
  unique (owner_id, target_place),
  unique (owner_id, target_user)
);
create index blocks_by_owner on citymate_private.account_blocks (owner_id, created_at desc, id);
create index blocks_by_place on citymate_private.account_blocks (target_place);
create index blocks_by_user on citymate_private.account_blocks (target_user);
create index blocks_by_review on citymate_private.account_blocks (source_review);

-- No raw client reads, even of the IDs behind an authorized result.
alter table citymate_private.places enable row level security;
alter table citymate_private.place_reviews enable row level security;
alter table citymate_private.account_blocks enable row level security;
create policy no_direct_access on citymate_private.places for all using (false);
create policy no_direct_access on citymate_private.place_reviews for all using (false);
create policy no_direct_access on citymate_private.account_blocks for all using (false);
revoke all on citymate_private.places, citymate_private.place_reviews,
  citymate_private.account_blocks from public, anon, authenticated, service_role;

-- The same predicates govern initial reads, search and resolution of a block.
create view citymate_private.live_places with (security_invoker = true) as
  select id, city, name, address, latitude, longitude
  from citymate_private.places
  where published_at <= statement_timestamp() and valid_until > statement_timestamp();

create view citymate_private.visible_places with (security_invoker = true) as
  select p.* from citymate_private.live_places p
  where not exists (
    select 1 from citymate_private.account_blocks b
    where b.owner_id = (select auth.uid()) and b.target_place = p.id
  );

create view citymate_private.visible_reviews with (security_invoker = true) as
  select r.* from citymate_private.place_reviews r
  join citymate_private.visible_places p on p.id = r.place_id
  where r.published_at <= statement_timestamp() and not exists (
    select 1 from citymate_private.account_blocks b
    where b.owner_id = (select auth.uid()) and b.target_user = r.author_id
  );
revoke all on citymate_private.live_places, citymate_private.visible_places,
  citymate_private.visible_reviews from public, anon, authenticated, service_role;

-- A revoked, low-assurance or unregistered session never falls back to guest.
create function citymate_private.publication_reader(p_guest boolean, p_offset integer)
returns uuid
language plpgsql stable security invoker
set search_path = ''
as $$
declare
  caller uuid := auth.uid();
begin
  if p_offset is null or p_offset not between 0 and 10000 then
    raise exception 'Invalid page offset' using errcode = '22023';
  end if;
  if p_guest and caller is null and current_setting('role') = 'anon' then
    return null;
  end if;
  if caller is null or public.registration_consent_status(citymate_private.registration_version())
     is distinct from 'accepted' then
    raise exception 'Active account required' using errcode = '42501';
  end if;
  return caller;
end;
$$;
revoke all on function citymate_private.publication_reader(boolean, integer)
  from public, anon, authenticated, service_role;

-- Keep matching consistent with foldTurkish in the app. Only the search
-- key is normalized. The public name keeps its original spelling.
create function citymate_private.publication_search_key(p_text text)
returns text language sql immutable strict security invoker set search_path = ''
return btrim(regexp_replace(lower(translate(
  p_text, 'İIıŞşĞğÜüÖöÇçÂâÎîÛû', 'iiissgguuooccaaiiuu'
)), '[[:space:]]+', ' ', 'g'));
revoke all on function citymate_private.publication_search_key(text)
  from public, anon, authenticated, service_role;

create function citymate_private.list_city_places(p_city text, p_offset integer, p_query text)
returns table (place_id uuid, name text, address text, latitude double precision, longitude double precision)
language plpgsql stable security definer
set search_path = ''
as $$
begin
  perform citymate_private.publication_reader(true, p_offset);
  if p_query is null or length(p_query) > 100 then
    raise exception 'Invalid search term' using errcode = '22023';
  end if;
  return query
    select p.id, p.name, p.address, p.latitude, p.longitude
    from citymate_private.visible_places p
    where p.city = lower(p_city) and strpos(
      citymate_private.publication_search_key(p.name),
      citymate_private.publication_search_key(p_query)
    ) > 0
    order by p.name, p.id limit 20 offset p_offset;
end;
$$;

create function citymate_private.list_place_reviews(p_place_id uuid, p_offset integer)
returns table (review_id uuid, author_label text, body text, can_block boolean)
language plpgsql stable security definer
set search_path = ''
as $$
declare
  caller uuid := citymate_private.publication_reader(true, p_offset);
begin
  return query
    select r.id, r.author_label, r.body, caller is not null and r.author_id <> caller
    from citymate_private.visible_reviews r
    where r.place_id = p_place_id
    order by r.published_at desc, r.id limit 20 offset p_offset;
end;
$$;

create function citymate_private.list_own_blocks(p_offset integer)
returns table (block_id uuid, kind text, label text)
language plpgsql stable security definer
set search_path = ''
as $$
declare
  caller uuid := citymate_private.publication_reader(false, p_offset);
begin
  -- A withdrawn record can still be unblocked, without exposing old content.
  return query
    select b.id, case when b.target_place is not null then 'place' else 'user' end,
      case when b.target_place is not null then coalesce(p.name, 'İşletme')
           when rp.id is not null then r.author_label else 'Kullanıcı' end
    from citymate_private.account_blocks b
    left join citymate_private.live_places p on p.id = b.target_place
    left join citymate_private.place_reviews r on r.id = b.source_review
      and r.author_id = b.target_user and r.published_at <= statement_timestamp()
    left join citymate_private.live_places rp on rp.id = r.place_id
    where b.owner_id = caller
    order by b.created_at desc, b.id limit 20 offset p_offset;
end;
$$;

create function citymate_private.block_place(p_place_id uuid)
returns boolean
language plpgsql security definer
set search_path = ''
as $$
declare
  caller uuid := citymate_private.publication_reader(false, 0);
begin
  insert into citymate_private.account_blocks (owner_id, target_place)
    select caller, p.id from citymate_private.visible_places p where p.id = p_place_id
  on conflict (owner_id, target_place) do nothing;
  return found;
end;
$$;

create function citymate_private.block_review_author(p_review_id uuid)
returns boolean
language plpgsql security definer
set search_path = ''
as $$
declare
  caller uuid := citymate_private.publication_reader(false, 0);
begin
  insert into citymate_private.account_blocks (owner_id, target_user, source_review)
    select caller, r.author_id, r.id from citymate_private.visible_reviews r
    where r.id = p_review_id and r.author_id <> caller
  on conflict (owner_id, target_user) do nothing;
  return found;
end;
$$;

create function citymate_private.remove_own_block(p_block_id uuid)
returns boolean
language plpgsql security definer
set search_path = ''
as $$
declare
  caller uuid := citymate_private.publication_reader(false, 0);
begin
  delete from citymate_private.account_blocks where id = p_block_id and owner_id = caller;
  return found;
end;
$$;

-- Pre-bound SQL bodies reference private functions without giving guests
-- USAGE on the entire private schema. Only these RPCs appear in the Data API.
create function public.list_city_places(p_city text, p_offset integer, p_query text default '')
returns table (place_id uuid, name text, address text, latitude double precision, longitude double precision)
language sql stable security invoker set search_path = ''
begin atomic
  select * from citymate_private.list_city_places(p_city, p_offset, p_query);
end;

create function public.list_place_reviews(p_place_id uuid, p_offset integer)
returns table (review_id uuid, author_label text, body text, can_block boolean)
language sql stable security invoker set search_path = ''
begin atomic
  select * from citymate_private.list_place_reviews(p_place_id, p_offset);
end;

create function public.list_own_blocks(p_offset integer)
returns table (block_id uuid, kind text, label text)
language sql stable security invoker set search_path = ''
begin atomic
  select * from citymate_private.list_own_blocks(p_offset);
end;

create function public.block_place(p_place_id uuid)
returns boolean language sql security invoker set search_path = ''
return citymate_private.block_place(p_place_id);

create function public.block_review_author(p_review_id uuid)
returns boolean language sql security invoker set search_path = ''
return citymate_private.block_review_author(p_review_id);

create function public.remove_own_block(p_block_id uuid)
returns boolean language sql security invoker set search_path = ''
return citymate_private.remove_own_block(p_block_id);

revoke all on function
  citymate_private.list_city_places(text, integer, text), public.list_city_places(text, integer, text),
  citymate_private.list_place_reviews(uuid, integer), public.list_place_reviews(uuid, integer),
  citymate_private.list_own_blocks(integer), public.list_own_blocks(integer),
  citymate_private.block_place(uuid), public.block_place(uuid),
  citymate_private.block_review_author(uuid), public.block_review_author(uuid),
  citymate_private.remove_own_block(uuid), public.remove_own_block(uuid)
  from public, anon, authenticated, service_role;
grant execute on function
  citymate_private.list_city_places(text, integer, text), public.list_city_places(text, integer, text),
  citymate_private.list_place_reviews(uuid, integer), public.list_place_reviews(uuid, integer)
  to anon, authenticated;
grant execute on function
  citymate_private.list_own_blocks(integer), public.list_own_blocks(integer),
  citymate_private.block_place(uuid), public.block_place(uuid),
  citymate_private.block_review_author(uuid), public.block_review_author(uuid),
  citymate_private.remove_own_block(uuid), public.remove_own_block(uuid)
  to authenticated;
