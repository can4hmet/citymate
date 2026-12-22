-- One private thumbnail shares the profile's owner, consent gate and
-- ON DELETE CASCADE. NULL means no photo. Each pixel is exactly one
-- Base64 quartet (three RGB bytes), so no padding or file decoder is needed.
alter table public.profiles
  add column avatar_rgb text
  constraint profiles_avatar_rgb_valid check (
    octet_length(avatar_rgb) = 168 * 168 * 4
    and avatar_rgb collate "C" !~ '[^A-Za-z0-9+/]'
  );

grant update (avatar_rgb) on public.profiles to authenticated;
