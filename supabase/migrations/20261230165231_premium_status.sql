-- The account view reads the same entitlement as notification delivery.
-- Keep the clock parameter private and make both boundaries explicit.
create function citymate_private.premium_phase(
  p_start timestamptz, p_end timestamptz, p_revoked timestamptz, p_at timestamptz
)
returns text language sql immutable security invoker set search_path = ''
return case
  when p_revoked is not null then 'revoked'
  when p_start is null or p_end is null then 'free'
  when p_at < p_start then 'scheduled'
  when p_at >= p_end then 'expired'
  else 'active'
end;

revoke execute on function citymate_private.premium_phase(
  timestamptz, timestamptz, timestamptz, timestamptz
) from public, anon, authenticated, service_role;

create function citymate_private.get_premium_status()
returns jsonb
language plpgsql stable security definer
set search_path = ''
set timezone = 'UTC'
as $$
declare
  caller uuid := auth.uid();
  checked timestamptz := statement_timestamp();
  entitlement record;
begin
  -- This also enforces live session ownership and both MFA assurances.
  if caller is null or public.registration_consent_status(citymate_private.registration_version())
     is distinct from 'accepted' then
    raise exception 'Active account required' using errcode = '42501';
  end if;

  select starts_at, expires_at, revoked_at into entitlement
  from citymate_private.premium_entitlements where user_id = caller;

  return jsonb_build_object(
    'status', citymate_private.premium_phase(
      entitlement.starts_at, entitlement.expires_at, entitlement.revoked_at, checked
    ),
    'checked_at', checked,
    'starts_at', entitlement.starts_at,
    'expires_at', entitlement.expires_at,
    'revoked_at', entitlement.revoked_at
  );
end;
$$;

create function public.get_premium_status()
returns jsonb language sql stable security invoker set search_path = ''
return citymate_private.get_premium_status();

revoke execute on function citymate_private.get_premium_status(), public.get_premium_status()
  from public, anon, service_role;
grant execute on function citymate_private.get_premium_status(), public.get_premium_status()
  to authenticated;

-- Preserve the original paging and field allowlists. The account summary
-- belongs on the first page only, using the very same statement snapshot.
create or replace function public.export_own_data(p_offset integer)
returns jsonb language sql stable security invoker set search_path = ''
return citymate_private.export_own_data(p_offset) ||
       case when p_offset = 0
            then jsonb_build_object(
              'premium_status', citymate_private.get_premium_status(),
              'notification_preferences', public.get_notification_preferences()
            )
            else '{}'::jsonb end;
