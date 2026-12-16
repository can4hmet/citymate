-- Keep id and recorded_at server-generated. Revoke the broad grant before
-- allowing only the four fields sent by the marketing switch.
revoke insert on public.user_consents from public, anon, authenticated;
revoke insert (id, user_id, consent_type, granted, document_version, recorded_at)
  on public.user_consents from public, anon, authenticated;
grant insert (user_id, consent_type, granted, document_version)
  on public.user_consents to authenticated;

-- GENERATED ALWAYS AS IDENTITY works without direct sequence access.
revoke all on sequence public.user_consents_id_seq from public, anon, authenticated;

-- Tighten the existing policy in place. The sign-up trigger still records
-- mandatory decisions and the initial marketing choice.
alter policy user_consents_insert_own on public.user_consents
  to authenticated
  with check (
    (select auth.uid()) = user_id
    and consent_type = 'marketing'
    and document_version ~ '[^[:space:]]'
  );

-- Older rows may carry client-supplied timestamps. Use identity order for
-- the latest decision and keep the timestamp index for older app versions.
create index if not exists user_consents_latest_idx
  on public.user_consents (user_id, consent_type, id desc);
