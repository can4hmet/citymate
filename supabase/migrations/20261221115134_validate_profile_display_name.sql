-- Only new names are validated. Reading a legacy profile or updating an
-- unrelated column must not rewrite its name or require a data backfill.
create function citymate_private.validate_profile_display_name()
returns trigger
language plpgsql security invoker
set search_path = ''
as $$
declare
  -- Dart String.trim(): Unicode White_Space and the byte order mark.
  whitespace constant text := U&'\0009\000a\000b\000c\000d\0020\0085\00a0\1680'
    || U&'\2000\2001\2002\2003\2004\2005\2006\2007\2008\2009\200a\2028\2029\202f\205f\3000\feff';
  -- C0/C1 controls, line separators and bidi controls. Postgres text excludes NUL.
  forbidden constant text := U&'[\0001-\001f\007f-\009f\061c\200e\200f\2028-\202e\2066-\2069]';
  -- Require some content beyond whitespace, Unicode Default_Ignorable_Code_Point
  -- and the blank braille cell. Keep joiners and variation selectors in names.
  content_pattern constant text := '[^' || whitespace
    || U&'\00ad\034f\115f\1160\17b4\17b5\180b-\180f\200b-\200f\202a-\202e\2060-\206f'
    || U&'\2800\3164\fe00-\fe0f\ffa0\fff0-\fff8\+01bca0-\+01bca3\+01d173-\+01d17a\+0e0000-\+0e0fff]';
begin
  new.display_name := btrim(new.display_name, whitespace);
  if new.display_name is null
     or char_length(new.display_name) not between 2 and 60
     or new.display_name collate "C" ~ forbidden
     or new.display_name collate "C" !~ content_pattern then
    -- handle_new_user already supplies an email/phone fallback for absent
    -- metadata. Unusable provider names must not block account creation.
    if tg_op = 'INSERT' then
      new.display_name := 'Kullanıcı';
    else
      raise exception 'Invalid display name' using errcode = '23514';
    end if;
  end if;
  return new;
end;
$$;

revoke execute on function citymate_private.validate_profile_display_name()
  from public, anon, authenticated;

create trigger profiles_validate_display_name
  before insert or update of display_name on public.profiles
  for each row execute function citymate_private.validate_profile_display_name();
