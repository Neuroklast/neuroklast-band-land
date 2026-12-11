-- Run after schema.sql on a disposable database. No profile changes persist.
BEGIN;

INSERT INTO public.members (id, name, role, bio, photo_url, active)
VALUES
  ('0f25025c-dab0-4809-8d16-1130dd781001', 'Former hidden fixture', 'Live', 'Retained biography', 'https://example.test/member.jpg', false),
  ('0f25025c-dab0-4809-8d16-1130dd781002', 'Former public fixture', 'Vocals', 'Public biography', null, true);
UPDATE public.members SET membership_status = 'former'
WHERE id IN ('0f25025c-dab0-4809-8d16-1130dd781001', '0f25025c-dab0-4809-8d16-1130dd781002');

DO $status_test$
BEGIN
  IF NOT EXISTS (
    SELECT FROM public.members WHERE id = '0f25025c-dab0-4809-8d16-1130dd781001'
      AND active = false AND membership_status = 'former'
      AND bio = 'Retained biography' AND photo_url = 'https://example.test/member.jpg'
  ) THEN
    RAISE EXCEPTION 'A membership transition must retain publication and profile data';
  END IF;
  BEGIN
    UPDATE public.members SET membership_status = 'invisible'
    WHERE id = '0f25025c-dab0-4809-8d16-1130dd781001';
    RAISE EXCEPTION 'Invalid member status was accepted';
  EXCEPTION WHEN check_violation THEN
    NULL;
  END;
END
$status_test$;

SET LOCAL ROLE anon;
DO $visibility_test$
BEGIN
  IF EXISTS (SELECT FROM public.members WHERE id = '0f25025c-dab0-4809-8d16-1130dd781001')
     OR NOT EXISTS (SELECT FROM public.members WHERE id = '0f25025c-dab0-4809-8d16-1130dd781002'
                     AND membership_status = 'former') THEN
    RAISE EXCEPTION 'Former membership must not override website visibility';
  END IF;
END
$visibility_test$;
ROLLBACK;
