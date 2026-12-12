-- Security Center, additive and service-role only. Do not retain IP addresses, raw user agents or message bodies here.
CREATE TABLE IF NOT EXISTS public.contact_security_events (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  contact_request_id uuid REFERENCES public.plugin_contact_requests(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  expires_at timestamptz NOT NULL DEFAULT (now() + interval '30 days'),
  event_type text NOT NULL CHECK (event_type IN (
    'submitted','honeypot','invalid','rate_limited','blocked_sender',
    'blocked_content','blocked_sales','blocked_turnstile','delivery_failed'
  )),
  risk_score smallint NOT NULL DEFAULT 0 CHECK (risk_score BETWEEN 0 AND 100),
  risk_signals text[] NOT NULL DEFAULT '{}'::text[],
  network_state text NOT NULL DEFAULT 'unknown'
    CHECK (network_state IN ('unknown','none','vpn','proxy','tor','relay','hosting')),
  ip_source_key text CHECK (ip_source_key IS NULL OR ip_source_key ~ '^[0-9a-f]{64}$'),
  device_key text CHECK (device_key IS NULL OR device_key ~ '^[0-9a-f]{64}$'),
  country_code text CHECK (country_code IS NULL OR country_code ~ '^[A-Z]{2}$'),
  asn integer CHECK (asn IS NULL OR asn > 0),
  browser_family text NOT NULL DEFAULT 'unknown'
    CHECK (browser_family IN ('unknown','chrome','firefox','safari','edge','other','automated')),
  review_state text NOT NULL DEFAULT 'new'
    CHECK (review_state IN ('new','reviewed','dismissed')),
  reviewed_at timestamptz
);
CREATE INDEX IF NOT EXISTS contact_security_events_recent_idx
  ON public.contact_security_events (created_at DESC, id DESC);
CREATE INDEX IF NOT EXISTS contact_security_events_risk_idx
  ON public.contact_security_events (risk_score DESC, created_at DESC);
CREATE INDEX IF NOT EXISTS contact_security_events_source_idx
  ON public.contact_security_events (ip_source_key, created_at DESC)
  WHERE ip_source_key IS NOT NULL;
CREATE INDEX IF NOT EXISTS contact_security_events_expiry_idx
  ON public.contact_security_events (expires_at);
ALTER TABLE public.contact_security_events ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.contact_security_events FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.contact_security_events TO service_role;

CREATE TABLE IF NOT EXISTS public.contact_security_audit (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  event_id uuid NOT NULL,
  actor_id uuid NOT NULL,
  oauth_client_id text,
  action text NOT NULL CHECK (action IN ('reviewed','dismissed')),
  reason text NOT NULL CHECK (length(reason) BETWEEN 5 AND 500),
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS contact_security_audit_recent_idx
  ON public.contact_security_audit (created_at DESC);
ALTER TABLE public.contact_security_audit ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.contact_security_audit FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT ON TABLE public.contact_security_audit TO service_role;

-- Atomic state transition and audit. Only a verified admin server session may invoke it
-- through the service-role client. No RLS bypass within this SECURITY INVOKER function.
CREATE OR REPLACE FUNCTION public.review_contact_security_event(
  p_event_id uuid, p_action text, p_reason text, p_actor uuid, p_client text DEFAULT NULL
) RETURNS boolean
LANGUAGE plpgsql SECURITY INVOKER SET search_path = ''
AS $$
BEGIN
  IF p_action NOT IN ('reviewed','dismissed')
      OR p_reason IS NULL OR length(btrim(p_reason)) NOT BETWEEN 5 AND 500
      OR p_actor IS NULL THEN
    RAISE EXCEPTION 'Invalid security review';
  END IF;
  UPDATE public.contact_security_events
     SET review_state = p_action, reviewed_at = now()
   WHERE id = p_event_id AND review_state = 'new';
  IF NOT FOUND THEN
    RETURN false;
  END IF;
  INSERT INTO public.contact_security_audit(event_id,actor_id,oauth_client_id,action,reason)
    VALUES(p_event_id,p_actor,left(p_client,200),p_action,btrim(p_reason));
  RETURN true;
END;
$$;
REVOKE ALL ON FUNCTION public.review_contact_security_event(uuid,text,text,uuid,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.review_contact_security_event(uuid,text,text,uuid,text) TO service_role;
