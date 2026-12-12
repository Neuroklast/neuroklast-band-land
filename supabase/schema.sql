-- ============================================================
-- Neuroklast Industrial – Canonical Supabase Schema (idempotent)
-- Run this entire file in the Supabase SQL Editor anytime.
-- Safe on fresh projects AND existing databases (re-runnable).
-- ============================================================

-- ─── profiles (admin auth) ───────────────────────────────────
CREATE TABLE IF NOT EXISTS public.profiles (
  id uuid REFERENCES auth.users ON DELETE CASCADE PRIMARY KEY,
  role text NOT NULL DEFAULT 'user',
  created_at timestamptz DEFAULT now()
);

-- ─── releases ────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.releases (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  type text NOT NULL DEFAULT 'single',
  release_date date,
  description text,
  cover_storage_path text,
  cover_url text,
  streaming_links jsonb DEFAULT '[]',
  tracks jsonb DEFAULT '[]',
  custom_links jsonb DEFAULT '[]',
  artists text[] DEFAULT '{}',
  itunes_id text,
  spotify_id text,
  discogs_id text,
  active boolean DEFAULT true,
  manually_edited boolean NOT NULL DEFAULT false,
  display_order integer DEFAULT 0,
  created_at timestamptz DEFAULT now()
);

-- ─── gigs ────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.gigs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  venue text,
  city text,
  country text,
  event_date timestamptz NOT NULL,
  ticket_url text,
  festival_name text,
  description text,
  bandsintown_id text,
  gig_type text,
  status text DEFAULT 'confirmed',
  sold_out boolean NOT NULL DEFAULT false,
  supporting_artists jsonb DEFAULT '[]',
  event_links jsonb DEFAULT '{}',
  photo_storage_path text,
  photo_url text,
  photo_content_hash text,
  active boolean DEFAULT true,
  created_at timestamptz DEFAULT now()
);

-- ─── gallery ─────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.gallery (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  storage_path text,
  image_url text,
  alt text,
  caption text,
  display_order integer DEFAULT 0,
  active boolean DEFAULT true,
  created_at timestamptz DEFAULT now()
);

-- ─── bio ─────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.bio (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  content text,
  achievements jsonb DEFAULT '[]',
  collabs jsonb DEFAULT '[]',
  updated_at timestamptz DEFAULT now()
);

-- ─── members ─────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.members (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  role text,
  bio text,
  photo_storage_path text,
  photo_url text,
  display_order integer DEFAULT 0,
  active boolean DEFAULT true,
  created_at timestamptz DEFAULT now()
);

-- Additive for projects with an existing members table. Do not change visibility.
ALTER TABLE public.members
  ADD COLUMN IF NOT EXISTS membership_status text NOT NULL DEFAULT 'current'
  CONSTRAINT members_membership_status_check CHECK (membership_status IN ('current', 'former'));

-- ─── social_links ────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.social_links (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  platform text NOT NULL,
  url text NOT NULL,
  label text,
  display_order integer DEFAULT 0,
  active boolean NOT NULL DEFAULT true,
  logo_storage_path text,
  logo_url text
);

ALTER TABLE public.social_links ADD COLUMN IF NOT EXISTS logo_storage_path text;
ALTER TABLE public.social_links ADD COLUMN IF NOT EXISTS logo_url text;

-- ─── partners ────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.partners (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  url text,
  logo_storage_path text,
  logo_url text,
  category text DEFAULT 'partner',
  description text,
  socials jsonb DEFAULT '{}',
  display_order integer DEFAULT 0,
  active boolean DEFAULT true,
  logo_white boolean DEFAULT true,
  created_at timestamptz DEFAULT now()
);

-- ─── site_config (key-value) ─────────────────────────────────
CREATE TABLE IF NOT EXISTS public.site_config (
  key text PRIMARY KEY,
  value jsonb NOT NULL,
  updated_at timestamptz DEFAULT now()
);

-- ─── api_secrets (encrypted integration keys, admin-only) ───
CREATE TABLE IF NOT EXISTS public.api_secrets (
  key text PRIMARY KEY,
  encrypted_value text NOT NULL,
  updated_at timestamptz DEFAULT now()
);

-- ─── music_highlights ────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.music_highlights (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  youtube_url text NOT NULL,
  description text,
  display_order integer NOT NULL DEFAULT 0,
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- ─── merchandise ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.merchandise (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  image_storage_path text,
  image_url text,
  external_url text,
  display_order integer NOT NULL DEFAULT 0,
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- ─── soundpacks ──────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.soundpacks (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  image_storage_path text,
  image_url text,
  external_url text,
  display_order integer NOT NULL DEFAULT 0,
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);


-- NEUROKLAST AUDIO: digital soundpacks / preset packs (private archive assets).
ALTER TABLE public.soundpacks
  ADD COLUMN IF NOT EXISTS description text NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS pack_type text NOT NULL DEFAULT 'sample_pack',
  ADD COLUMN IF NOT EXISTS is_free boolean NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS price_cents integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS archive_key text,
  ADD COLUMN IF NOT EXISTS archive_filename text,
  ADD COLUMN IF NOT EXISTS archive_bytes bigint,
  ADD COLUMN IF NOT EXISTS sample_count integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS format_description text NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS license_notes text NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS updated_at timestamptz NOT NULL DEFAULT now();
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'soundpacks_pack_type_check')
  THEN ALTER TABLE public.soundpacks ADD CONSTRAINT soundpacks_pack_type_check
    CHECK (pack_type IN ('sample_pack','preset_pack')); END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'soundpacks_price_check')
  THEN ALTER TABLE public.soundpacks ADD CONSTRAINT soundpacks_price_check
    CHECK (price_cents BETWEEN 0 AND 100000 AND (NOT is_free OR price_cents=0)); END IF;
END;
$$;
ALTER TABLE public.soundpacks DROP CONSTRAINT IF EXISTS soundpacks_archive_check;
ALTER TABLE public.soundpacks ADD CONSTRAINT soundpacks_archive_check
  CHECK ((archive_key IS NULL AND archive_filename IS NULL AND archive_bytes IS NULL)
    OR (archive_key ~ '^digital-packs/[a-f0-9-]{36}[.]zip$'
      AND archive_filename IS NOT NULL AND length(archive_filename) BETWEEN 5 AND 180
      AND position('/' in archive_filename)=0 AND position(chr(92) in archive_filename)=0
      AND right(lower(archive_filename),4)='.zip' AND archive_bytes > 0));

CREATE TABLE IF NOT EXISTS public.digital_pack_orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  pack_id uuid NOT NULL REFERENCES public.soundpacks(id) ON DELETE RESTRICT,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  email text NOT NULL CHECK (email=lower(email)),
  amount_cents integer NOT NULL CHECK (amount_cents BETWEEN 1 AND 100000),
  currency text NOT NULL DEFAULT 'eur' CHECK (currency='eur'),
  archive_key text NOT NULL,
  archive_filename text NOT NULL,
  stripe_session text UNIQUE,
  payment_intent text UNIQUE,
  status text NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending','paid','refunded','disputed')),
  paid_at timestamptz,
  confirmation_sent_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.digital_pack_orders
  ADD COLUMN IF NOT EXISTS pack_title text,
  ADD COLUMN IF NOT EXISTS terms_snapshot text,
  ADD COLUMN IF NOT EXISTS license_snapshot text,
  ADD COLUMN IF NOT EXISTS terms_version text,
  ADD COLUMN IF NOT EXISTS terms_accepted_at timestamptz,
  ADD COLUMN IF NOT EXISTS email_claimed_at timestamptz,
  ADD COLUMN IF NOT EXISTS email_attempts integer NOT NULL DEFAULT 0;
ALTER TABLE public.digital_pack_orders DROP CONSTRAINT IF EXISTS digital_pack_orders_archive_key_check;
ALTER TABLE public.digital_pack_orders ADD CONSTRAINT digital_pack_orders_archive_key_check
  CHECK (archive_key ~ '^digital-packs/[a-f0-9-]{36}[.]zip$');
CREATE INDEX IF NOT EXISTS digital_pack_orders_user_idx
  ON public.digital_pack_orders (user_id,created_at DESC);
CREATE INDEX IF NOT EXISTS digital_pack_orders_pack_status_idx
  ON public.digital_pack_orders (pack_id,status);
ALTER TABLE public.digital_pack_orders ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.digital_pack_orders FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.digital_pack_orders TO service_role;

-- ─── products (software / plugin cards; section toggle in site_config) ──
CREATE TABLE IF NOT EXISTS public.products (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  description text,
  image_storage_path text,
  image_url text,
  href text,
  price_label text,
  display_order integer NOT NULL DEFAULT 0,
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- ─── media_downloads (press kit / downloadable assets) ───────
CREATE TABLE IF NOT EXISTS public.media_downloads (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  description text,
  category text NOT NULL DEFAULT 'other',
  file_storage_path text,
  file_url text,
  file_mime text,
  file_size_bytes bigint,
  original_filename text,
  display_order integer NOT NULL DEFAULT 0,
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT media_downloads_category_check CHECK (
    category IN ('photo', 'logo', 'document', 'audio', 'other')
  )
);

-- ─── sync_jobs (async catalogue / maintenance workers) ───────
CREATE TABLE IF NOT EXISTS public.sync_jobs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  type text NOT NULL,
  status text NOT NULL DEFAULT 'pending',
  phase text,
  payload jsonb NOT NULL DEFAULT '{}',
  progress jsonb NOT NULL DEFAULT '{"processed":0,"total":null,"synced":0,"updated":0,"skipped":0,"errors":[]}',
  created_by uuid REFERENCES public.profiles(id),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  completed_at timestamptz
);

-- ─── analytics_events (consent-gated client telemetry) ───────
CREATE TABLE IF NOT EXISTS public.analytics_events (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  type text NOT NULL,
  target text,
  meta jsonb,
  heatmap jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS analytics_events_created_at_idx
  ON public.analytics_events (created_at DESC);

CREATE INDEX IF NOT EXISTS analytics_events_type_idx
  ON public.analytics_events (type);

-- ============================================================
-- Column bridges (upgrade legacy DBs safely)
-- ============================================================

-- gallery: title → alt, visible → active
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'gallery' AND column_name = 'title'
  ) AND NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'gallery' AND column_name = 'alt'
  ) THEN
    ALTER TABLE public.gallery RENAME COLUMN title TO alt;
  END IF;

  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'gallery' AND column_name = 'visible'
  ) AND NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'gallery' AND column_name = 'active'
  ) THEN
    ALTER TABLE public.gallery RENAME COLUMN visible TO active;
  END IF;
END;
$$;

ALTER TABLE public.gallery ADD COLUMN IF NOT EXISTS alt text;
ALTER TABLE public.gallery ADD COLUMN IF NOT EXISTS caption text;
ALTER TABLE public.gallery ADD COLUMN IF NOT EXISTS storage_path text;
ALTER TABLE public.gallery ADD COLUMN IF NOT EXISTS image_url text;
ALTER TABLE public.gallery ADD COLUMN IF NOT EXISTS display_order integer DEFAULT 0;
ALTER TABLE public.gallery ADD COLUMN IF NOT EXISTS active boolean DEFAULT true;
ALTER TABLE public.gallery ADD COLUMN IF NOT EXISTS created_at timestamptz DEFAULT now();

-- partners: visible → active
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'partners' AND column_name = 'visible'
  ) AND NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'partners' AND column_name = 'active'
  ) THEN
    ALTER TABLE public.partners RENAME COLUMN visible TO active;
  END IF;
END;
$$;

ALTER TABLE public.partners ADD COLUMN IF NOT EXISTS logo_storage_path text;
ALTER TABLE public.partners ADD COLUMN IF NOT EXISTS active boolean DEFAULT true;
-- partners: logo_hover_white → logo_white (rename misnamed column)
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'partners' AND column_name = 'logo_hover_white'
  ) AND NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'partners' AND column_name = 'logo_white'
  ) THEN
    ALTER TABLE public.partners RENAME COLUMN logo_hover_white TO logo_white;
  END IF;
END;
$$;

ALTER TABLE public.partners ADD COLUMN IF NOT EXISTS logo_white boolean DEFAULT true;
ALTER TABLE public.partners ALTER COLUMN logo_white SET DEFAULT true;
UPDATE public.partners SET logo_white = true WHERE logo_white IS NULL;
-- partners: friend/partner description + socials (from site-config-content import)
ALTER TABLE public.partners ADD COLUMN IF NOT EXISTS description text;
ALTER TABLE public.partners ADD COLUMN IF NOT EXISTS socials jsonb DEFAULT '{}';

-- social_links
ALTER TABLE public.social_links ADD COLUMN IF NOT EXISTS active boolean NOT NULL DEFAULT true;

-- gigs (Bandsintown dedup)
ALTER TABLE public.gigs ADD COLUMN IF NOT EXISTS bandsintown_id text;

-- gigs: extra fields from the site-config-content import
ALTER TABLE public.gigs ADD COLUMN IF NOT EXISTS gig_type text;
ALTER TABLE public.gigs ADD COLUMN IF NOT EXISTS status text DEFAULT 'confirmed';
ALTER TABLE public.gigs ADD COLUMN IF NOT EXISTS sold_out boolean NOT NULL DEFAULT false;
ALTER TABLE public.gigs ADD COLUMN IF NOT EXISTS supporting_artists jsonb DEFAULT '[]';
ALTER TABLE public.gigs ADD COLUMN IF NOT EXISTS event_links jsonb DEFAULT '{}';
ALTER TABLE public.gigs ADD COLUMN IF NOT EXISTS photo_storage_path text;
ALTER TABLE public.gigs ADD COLUMN IF NOT EXISTS photo_url text;
ALTER TABLE public.gigs ADD COLUMN IF NOT EXISTS photo_content_hash text;

-- Normalize legacy one-L spelling to the canonical value used by the public UI.
UPDATE public.gigs SET status = 'cancelled' WHERE status = 'canceled';

CREATE UNIQUE INDEX IF NOT EXISTS gigs_bandsintown_id_unique
  ON public.gigs (bandsintown_id)
  WHERE bandsintown_id IS NOT NULL;

-- releases columns
ALTER TABLE public.releases ADD COLUMN IF NOT EXISTS cover_storage_path text;
ALTER TABLE public.releases ADD COLUMN IF NOT EXISTS tracks jsonb DEFAULT '[]';
ALTER TABLE public.releases ADD COLUMN IF NOT EXISTS custom_links jsonb DEFAULT '[]';
ALTER TABLE public.releases ADD COLUMN IF NOT EXISTS itunes_id text;
ALTER TABLE public.releases ADD COLUMN IF NOT EXISTS spotify_id text;
ALTER TABLE public.releases ADD COLUMN IF NOT EXISTS discogs_id text;
ALTER TABLE public.releases ADD COLUMN IF NOT EXISTS manually_edited boolean NOT NULL DEFAULT false;
ALTER TABLE public.releases ADD COLUMN IF NOT EXISTS artists text[] DEFAULT '{}';
ALTER TABLE public.releases ADD COLUMN IF NOT EXISTS streaming_links jsonb DEFAULT '[]';
ALTER TABLE public.releases ADD COLUMN IF NOT EXISTS display_order integer DEFAULT 0;
ALTER TABLE public.releases ADD COLUMN IF NOT EXISTS active boolean DEFAULT true;
ALTER TABLE public.releases ADD COLUMN IF NOT EXISTS last_enriched_at timestamptz;
ALTER TABLE public.releases ADD COLUMN IF NOT EXISTS tracks_source text;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'releases_itunes_id_key'
      AND conrelid = 'public.releases'::regclass
  ) THEN
    ALTER TABLE public.releases ADD CONSTRAINT releases_itunes_id_key UNIQUE (itunes_id);
  END IF;
END;
$$;

CREATE INDEX IF NOT EXISTS releases_itunes_id_idx
  ON public.releases (itunes_id)
  WHERE itunes_id IS NOT NULL;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'releases_spotify_id_key'
      AND conrelid = 'public.releases'::regclass
  ) THEN
    ALTER TABLE public.releases ADD CONSTRAINT releases_spotify_id_key UNIQUE (spotify_id);
  END IF;
END;
$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'releases_discogs_id_key'
      AND conrelid = 'public.releases'::regclass
  ) THEN
    ALTER TABLE public.releases ADD CONSTRAINT releases_discogs_id_key UNIQUE (discogs_id);
  END IF;
END;
$$;

CREATE INDEX IF NOT EXISTS releases_spotify_id_idx
  ON public.releases (spotify_id)
  WHERE spotify_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS releases_discogs_id_idx
  ON public.releases (discogs_id)
  WHERE discogs_id IS NOT NULL;

-- site_config: text value → jsonb, uuid id → key PK
ALTER TABLE public.site_config ADD COLUMN IF NOT EXISTS updated_at timestamptz DEFAULT now();

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'site_config'
      AND column_name = 'value' AND data_type = 'text'
  ) THEN
    ALTER TABLE public.site_config
      ALTER COLUMN value TYPE jsonb
      USING CASE
        WHEN value IS NULL OR trim(value) = '' THEN '{}'::jsonb
        ELSE value::jsonb
      END;
  END IF;
END;
$$;

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'site_config' AND column_name = 'id'
  ) THEN
    ALTER TABLE public.site_config DROP COLUMN id;

    IF EXISTS (
      SELECT 1 FROM pg_constraint
      WHERE conname = 'site_config_key_key'
        AND conrelid = 'public.site_config'::regclass
    ) THEN
      ALTER TABLE public.site_config DROP CONSTRAINT site_config_key_key;
    END IF;

    IF NOT EXISTS (
      SELECT 1 FROM pg_constraint
      WHERE conname = 'site_config_pkey'
        AND conrelid = 'public.site_config'::regclass
    ) THEN
      ALTER TABLE public.site_config ADD PRIMARY KEY (key);
    END IF;
  END IF;
END;
$$;

-- bio updated_at
ALTER TABLE public.bio ADD COLUMN IF NOT EXISTS updated_at timestamptz DEFAULT now();
-- bio: achievements + collabs (displayed as lists in the Biography section)
ALTER TABLE public.bio ADD COLUMN IF NOT EXISTS achievements jsonb DEFAULT '[]';
ALTER TABLE public.bio ADD COLUMN IF NOT EXISTS collabs jsonb DEFAULT '[]';

-- NOT NULL backfills
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='music_highlights'
      AND column_name='display_order' AND is_nullable='YES'
  ) THEN
    UPDATE public.music_highlights SET display_order = 0 WHERE display_order IS NULL;
    ALTER TABLE public.music_highlights ALTER COLUMN display_order SET NOT NULL;
  END IF;
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='music_highlights'
      AND column_name='active' AND is_nullable='YES'
  ) THEN
    UPDATE public.music_highlights SET active = true WHERE active IS NULL;
    ALTER TABLE public.music_highlights ALTER COLUMN active SET NOT NULL;
  END IF;
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='music_highlights'
      AND column_name='created_at' AND is_nullable='YES'
  ) THEN
    UPDATE public.music_highlights SET created_at = now() WHERE created_at IS NULL;
    ALTER TABLE public.music_highlights ALTER COLUMN created_at SET NOT NULL;
  END IF;
END;
$$;

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='merchandise'
      AND column_name='display_order' AND is_nullable='YES'
  ) THEN
    UPDATE public.merchandise SET display_order = 0 WHERE display_order IS NULL;
    ALTER TABLE public.merchandise ALTER COLUMN display_order SET NOT NULL;
  END IF;
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='merchandise'
      AND column_name='active' AND is_nullable='YES'
  ) THEN
    UPDATE public.merchandise SET active = true WHERE active IS NULL;
    ALTER TABLE public.merchandise ALTER COLUMN active SET NOT NULL;
  END IF;
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='merchandise'
      AND column_name='created_at' AND is_nullable='YES'
  ) THEN
    UPDATE public.merchandise SET created_at = now() WHERE created_at IS NULL;
    ALTER TABLE public.merchandise ALTER COLUMN created_at SET NOT NULL;
  END IF;
END;
$$;

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='soundpacks'
      AND column_name='display_order' AND is_nullable='YES'
  ) THEN
    UPDATE public.soundpacks SET display_order = 0 WHERE display_order IS NULL;
    ALTER TABLE public.soundpacks ALTER COLUMN display_order SET NOT NULL;
  END IF;
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='soundpacks'
      AND column_name='active' AND is_nullable='YES'
  ) THEN
    UPDATE public.soundpacks SET active = true WHERE active IS NULL;
    ALTER TABLE public.soundpacks ALTER COLUMN active SET NOT NULL;
  END IF;
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='soundpacks'
      AND column_name='created_at' AND is_nullable='YES'
  ) THEN
    UPDATE public.soundpacks SET created_at = now() WHERE created_at IS NULL;
    ALTER TABLE public.soundpacks ALTER COLUMN created_at SET NOT NULL;
  END IF;
END;
$$;


-- --- news_posts ----------------------------------------------
CREATE TABLE IF NOT EXISTS public.news_posts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  slug text NOT NULL UNIQUE,
  excerpt text,
  body text NOT NULL DEFAULT '',
  link text,
  cover_storage_path text,
  cover_url text,
  published_at timestamptz DEFAULT now(),
  active boolean NOT NULL DEFAULT true,
  display_order integer DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS news_posts_slug_idx ON public.news_posts (slug);
CREATE INDEX IF NOT EXISTS news_posts_published_idx ON public.news_posts (published_at DESC);
-- news_posts: optional external article link (from site-config-content import)
ALTER TABLE public.news_posts ADD COLUMN IF NOT EXISTS link text;

-- ============================================================
-- Data API grants
--
-- Supabase stops auto-granting new public-schema tables on
-- 2026-10-30. Existing tables keep current grants, but this
-- file is re-runnable (fresh projects, preview branches,
-- `supabase db reset`), so grant explicitly here too.
-- RLS policies still enforce row-level access; GRANT only
-- opens the table-level gate for the Data API roles.
-- ============================================================

-- anon: public read only
grant select on
  public.releases, public.gigs, public.gallery, public.bio,
  public.members, public.social_links, public.partners,
  public.site_config, public.music_highlights, public.merchandise,
  public.soundpacks, public.products, public.media_downloads,
  public.news_posts
to anon;

-- Anonymous telemetry writes are intentionally not exposed through the Data API.

-- authenticated + service_role: full CRUD (RLS restricts rows)
grant select, insert, update, delete on
  public.releases, public.gigs, public.gallery, public.bio,
  public.members, public.social_links, public.partners,
  public.site_config, public.music_highlights, public.merchandise,
  public.soundpacks, public.products, public.media_downloads,
  public.news_posts, public.profiles, public.sync_jobs,
  public.analytics_events
to authenticated;

grant select, insert, update, delete on
  public.releases, public.gigs, public.gallery, public.bio,
  public.members, public.social_links, public.partners,
  public.site_config, public.music_highlights, public.merchandise,
  public.soundpacks, public.products, public.media_downloads,
  public.news_posts, public.profiles, public.sync_jobs,
  public.analytics_events
to service_role;

-- ============================================================
-- Row Level Security
-- ============================================================
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.releases ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.gigs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.gallery ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bio ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.social_links ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.partners ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.site_config ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.api_secrets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.music_highlights ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.merchandise ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.soundpacks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.media_downloads ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.news_posts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.analytics_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sync_jobs ENABLE ROW LEVEL SECURITY;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='sync_jobs' AND policyname='Admin all sync_jobs') THEN
    EXECUTE $p$CREATE POLICY "Admin all sync_jobs" ON public.sync_jobs USING (
      EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin')
    )$p$;
  END IF;
END; $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='profiles' AND policyname='Admin read') THEN
    EXECUTE 'CREATE POLICY "Admin read" ON public.profiles FOR SELECT USING (auth.uid() = id)';
  END IF;
END; $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='releases' AND policyname='Public read releases') THEN
    EXECUTE 'CREATE POLICY "Public read releases" ON public.releases FOR SELECT USING (active = true)';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='releases' AND policyname='Admin all releases') THEN
    EXECUTE $p$CREATE POLICY "Admin all releases" ON public.releases USING (
      EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin')
    )$p$;
  END IF;
END; $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='gigs' AND policyname='Public read gigs') THEN
    EXECUTE 'CREATE POLICY "Public read gigs" ON public.gigs FOR SELECT USING (active = true)';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='gigs' AND policyname='Admin all gigs') THEN
    EXECUTE $p$CREATE POLICY "Admin all gigs" ON public.gigs USING (
      EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin')
    )$p$;
  END IF;
END; $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='gallery' AND policyname='Public read gallery') THEN
    EXECUTE 'CREATE POLICY "Public read gallery" ON public.gallery FOR SELECT USING (active = true)';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='gallery' AND policyname='Admin all gallery') THEN
    EXECUTE $p$CREATE POLICY "Admin all gallery" ON public.gallery USING (
      EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin')
    )$p$;
  END IF;
END; $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='bio' AND policyname='Public read bio') THEN
    EXECUTE 'CREATE POLICY "Public read bio" ON public.bio FOR SELECT USING (true)';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='bio' AND policyname='Admin all bio') THEN
    EXECUTE $p$CREATE POLICY "Admin all bio" ON public.bio USING (
      EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin')
    )$p$;
  END IF;
END; $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='social_links' AND policyname='Public read social') THEN
    EXECUTE 'CREATE POLICY "Public read social" ON public.social_links FOR SELECT USING (active = true)';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='social_links' AND policyname='Admin all social') THEN
    EXECUTE $p$CREATE POLICY "Admin all social" ON public.social_links USING (
      EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin')
    )$p$;
  END IF;
END; $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='partners' AND policyname='Public read partners') THEN
    EXECUTE 'CREATE POLICY "Public read partners" ON public.partners FOR SELECT USING (active = true)';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='partners' AND policyname='Admin all partners') THEN
    EXECUTE $p$CREATE POLICY "Admin all partners" ON public.partners USING (
      EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin')
    )$p$;
  END IF;
END; $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='music_highlights' AND policyname='Public read music_highlights') THEN
    EXECUTE 'CREATE POLICY "Public read music_highlights" ON public.music_highlights FOR SELECT USING (active = true)';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='music_highlights' AND policyname='Admin all music_highlights') THEN
    EXECUTE $p$CREATE POLICY "Admin all music_highlights" ON public.music_highlights USING (
      EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin')
    )$p$;
  END IF;
END; $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='merchandise' AND policyname='Public read merchandise') THEN
    EXECUTE 'CREATE POLICY "Public read merchandise" ON public.merchandise FOR SELECT USING (active = true)';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='merchandise' AND policyname='Admin all merchandise') THEN
    EXECUTE $p$CREATE POLICY "Admin all merchandise" ON public.merchandise USING (
      EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin')
    )$p$;
  END IF;
END; $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='soundpacks' AND policyname='Public read soundpacks') THEN
    EXECUTE 'CREATE POLICY "Public read soundpacks" ON public.soundpacks FOR SELECT USING (active = true)';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='soundpacks' AND policyname='Admin all soundpacks') THEN
    EXECUTE $p$CREATE POLICY "Admin all soundpacks" ON public.soundpacks USING (
      EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin')
    )$p$;
  END IF;
END; $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='products' AND policyname='Public read products') THEN
    EXECUTE 'CREATE POLICY "Public read products" ON public.products FOR SELECT USING (active = true)';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='products' AND policyname='Admin all products') THEN
    EXECUTE $p$CREATE POLICY "Admin all products" ON public.products USING (
      EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin')
    )$p$;
  END IF;
END; $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='media_downloads' AND policyname='Public read media_downloads') THEN
    EXECUTE 'CREATE POLICY "Public read media_downloads" ON public.media_downloads FOR SELECT USING (active = true)';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='media_downloads' AND policyname='Admin all media_downloads') THEN
    EXECUTE $p$CREATE POLICY "Admin all media_downloads" ON public.media_downloads USING (
      EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin')
    )$p$;
  END IF;
END; $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='site_config' AND policyname='Public read config') THEN
    EXECUTE 'CREATE POLICY "Public read config" ON public.site_config FOR SELECT USING (key <> ''contact_spam_filter'')';
  END IF;
  -- Existing installations may still have the legacy USING (true) policy.
  -- Keep blacklist contents unreadable through anon/authenticated Data API.
  EXECUTE 'ALTER POLICY "Public read config" ON public.site_config USING (key <> ''contact_spam_filter'')';
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='site_config' AND policyname='Admin all config') THEN
    EXECUTE $p$CREATE POLICY "Admin all config" ON public.site_config USING (
      EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin')
    )$p$;
  END IF;
END; $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='api_secrets' AND policyname='Admin read api_secrets') THEN
    EXECUTE $p$CREATE POLICY "Admin read api_secrets" ON public.api_secrets FOR SELECT USING (
      EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin')
    )$p$;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='api_secrets' AND policyname='Admin insert api_secrets') THEN
    EXECUTE $p$CREATE POLICY "Admin insert api_secrets" ON public.api_secrets FOR INSERT WITH CHECK (
      EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin')
    )$p$;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='api_secrets' AND policyname='Admin update api_secrets') THEN
    EXECUTE $p$CREATE POLICY "Admin update api_secrets" ON public.api_secrets FOR UPDATE USING (
      EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin')
    )$p$;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='api_secrets' AND policyname='Admin delete api_secrets') THEN
    EXECUTE $p$CREATE POLICY "Admin delete api_secrets" ON public.api_secrets FOR DELETE USING (
      EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin')
    )$p$;
  END IF;
END; $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='members' AND policyname='Public read members') THEN
    EXECUTE 'CREATE POLICY "Public read members" ON public.members FOR SELECT USING (active = true)';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='members' AND policyname='Admin all members') THEN
    EXECUTE $p$CREATE POLICY "Admin all members" ON public.members USING (
      EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin')
    )$p$;
  END IF;
END; $$;

-- The /api/analytics endpoint enforces signed consent and inserts via service role.
-- Remove the previous bypassable anonymous Data API INSERT policy.
DROP POLICY IF EXISTS "anon insert analytics" ON public.analytics_events;

-- ============================================================
-- Auth trigger
-- ============================================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger AS $$
BEGIN
  INSERT INTO public.profiles (id, role)
  VALUES (new.id, 'user')
  ON CONFLICT (id) DO NOTHING;
  RETURN new;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = '';

-- Only the trusted auth.users trigger should invoke this privileged function.
-- PostgreSQL triggers do not need public EXECUTE grants at firing time.
REVOKE ALL ON FUNCTION public.handle_new_user() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE PROCEDURE public.handle_new_user();

-- ============================================================
-- Default site_config seeds (idempotent)
-- ============================================================
INSERT INTO public.site_config (key, value) VALUES
  ('hero',        '{"headline":"NEUROKLAST","tagline":"Industrial / Electronic","ctaLabel":"INITIALIZE","ctaUrl":"#news","logoUrl":"/brand/neuroklast-wordmark.svg","bootSequenceEnabled":true}'::jsonb),
  ('merchandise', '{"footerText":""}'::jsonb),
  ('footer',      '{"legalNoticeUrl":"/legal-notice","privacyPolicyUrl":"/privacy-policy"}'::jsonb),
  ('legal',       '{"operatorName":"","street":"","zipCity":"","country":"Germany","email":""}'::jsonb),
  ('background',  '{"type":"matrix"}'::jsonb),
  ('appearance',  '{"crtEnabled":true,"scanlineEnabled":true,"noiseEnabled":true,"noiseIntensity":0.15,"glitchEnabled":true,"accentColor":"#dc2626","accentColorSecondary":"#7c3aed","vignetteOpacity":0.5,"chromaticStrength":0.4}'::jsonb),
  ('sections',    '[{"id":"hero","label":"Hero","visible":true,"order":0},{"id":"news","label":"News","visible":true,"order":1},{"id":"bio","label":"Biography","visible":true,"order":2},{"id":"gallery","label":"Gallery","visible":true,"order":3},{"id":"gigs","label":"Events","visible":true,"order":4},{"id":"releases","label":"Discography","visible":true,"order":5},{"id":"media","label":"Media","visible":true,"order":6},{"id":"social","label":"Connect","visible":true,"order":7},{"id":"credits","label":"Credits & Partners","visible":true,"order":8},{"id":"contact","label":"Contact","visible":true,"order":9},{"id":"music-highlights","label":"Music Highlights","visible":true,"order":10},{"id":"merchandise","label":"Merchandise","visible":true,"order":11},{"id":"soundpacks","label":"Soundpacks","visible":true,"order":12},{"id":"products","label":"Products","visible":false,"order":13}]'::jsonb),
  ('social',      '{"spotify":"","instagram":"","facebook":"","youtube":"","soundcloud":"","tiktok":""}'::jsonb),
  ('analytics',   '{"enabled":false,"trackPageViews":false,"trackEvents":false}'::jsonb),
  ('translations', '{}'::jsonb),
  ('catalogue_sync', '{"artistName":"Neuroklast","itunesArtistId":"","spotifyArtistId":"","discogsArtistId":""}'::jsonb),
  ('loadingScreen', '{"enabled":true}'::jsonb)
ON CONFLICT (key) DO NOTHING;
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='news_posts' AND policyname='Public read news') THEN
    EXECUTE 'CREATE POLICY "Public read news" ON public.news_posts FOR SELECT USING (active = true)';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='news_posts' AND policyname='Admin all news') THEN
    EXECUTE $p$CREATE POLICY "Admin all news" ON public.news_posts USING (
      EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin')
    )$p$;
  END IF;
END; $$;

-- ============================================================
-- Media content hashes (idempotent) — used by R2 reconcile + 404 self-heal
-- ============================================================
-- Content-addressed object keys are `${prefix}/<sha256>.${ext}`. The reconcile
-- backfills `content_hash` from the storage path's filename so DB queries and the
-- runtime self-heal could match a stale reference to the live object without
-- relying only on filename/prefix heuristics.
ALTER TABLE public.releases          ADD COLUMN IF NOT EXISTS cover_content_hash text;
ALTER TABLE public.gallery           ADD COLUMN IF NOT EXISTS content_hash text;
ALTER TABLE public.social_links      ADD COLUMN IF NOT EXISTS logo_content_hash text;
ALTER TABLE public.partners          ADD COLUMN IF NOT EXISTS logo_content_hash text;
ALTER TABLE public.merchandise       ADD COLUMN IF NOT EXISTS image_content_hash text;
ALTER TABLE public.soundpacks        ADD COLUMN IF NOT EXISTS image_content_hash text;
ALTER TABLE public.products          ADD COLUMN IF NOT EXISTS image_content_hash text;
-- Plugin catalogue fields. Free products need no license; paid products use Stripe.
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS slug text;
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS kind text NOT NULL DEFAULT 'other';
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS short_description text;
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS features jsonb NOT NULL DEFAULT '[]'::jsonb;
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS system_requirements jsonb NOT NULL DEFAULT '[]'::jsonb;
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS media jsonb NOT NULL DEFAULT '[]'::jsonb;
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS default_channel text NOT NULL DEFAULT 'stable';
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS demo_downloads_enabled boolean NOT NULL DEFAULT true;
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS sales_enabled boolean NOT NULL DEFAULT false;
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS pricing_mode text NOT NULL DEFAULT 'paid';
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS license_required boolean NOT NULL DEFAULT false;
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS license_format text NOT NULL DEFAULT 'v3';
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'products_kind_check') THEN
    ALTER TABLE public.products ADD CONSTRAINT products_kind_check CHECK (kind IN ('plugin', 'other'));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'products_pricing_mode_check') THEN
    ALTER TABLE public.products ADD CONSTRAINT products_pricing_mode_check CHECK (pricing_mode IN ('paid', 'free'));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'products_license_format_check') THEN
    ALTER TABLE public.products ADD CONSTRAINT products_license_format_check CHECK (license_format IN ('v2', 'v3'));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'products_default_channel_check') THEN
    ALTER TABLE public.products ADD CONSTRAINT products_default_channel_check CHECK (default_channel IN ('stable', 'beta', 'alpha'));
  END IF;
END $$;
CREATE UNIQUE INDEX IF NOT EXISTS products_slug_key ON public.products (slug) WHERE slug IS NOT NULL;
ALTER TABLE public.media_downloads   ADD COLUMN IF NOT EXISTS file_content_hash text;
ALTER TABLE public.news_posts        ADD COLUMN IF NOT EXISTS cover_content_hash text;

-- ============================================================
-- Rate limiting (Supabase-backed distributed limiter, no Redis)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.rate_limits (
  key text PRIMARY KEY,
  count integer NOT NULL DEFAULT 1,
  reset_at timestamptz NOT NULL
);

CREATE INDEX IF NOT EXISTS rate_limits_reset_at_idx
  ON public.rate_limits (reset_at);

-- No policies: the public anon key must not read or wipe counters.
-- consume_rate_limit is SECURITY DEFINER, so the app limiter still works.
ALTER TABLE public.rate_limits ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.rate_limits FROM PUBLIC, anon, authenticated;

-- Atomic fixed-window counter. SECURITY DEFINER + service-role only; the
-- anon/authenticated roles cannot invoke it (they could otherwise hammer it).
-- Keys are already hashed IPs (SHA-256 + RATE_LIMIT_SALT) — never raw IPs.
CREATE OR REPLACE FUNCTION public.consume_rate_limit(
  p_key text,
  p_limit integer,
  p_window_seconds integer
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_now timestamptz := now();
  v_reset_at timestamptz;
  v_count integer;
BEGIN
  IF p_limit <= 0 OR p_window_seconds <= 0 THEN
    RETURN jsonb_build_object('count', 0, 'reset_at', 0);
  END IF;

  INSERT INTO public.rate_limits (key, count, reset_at)
  VALUES (p_key, 1, v_now + make_interval(secs => p_window_seconds))
  ON CONFLICT (key) DO NOTHING
  RETURNING count, reset_at INTO v_count, v_reset_at;

  IF NOT FOUND THEN
    UPDATE public.rate_limits SET
      count = CASE
        WHEN reset_at <= v_now THEN 1
        ELSE count + 1
      END,
      reset_at = CASE
        WHEN reset_at <= v_now THEN v_now + make_interval(secs => p_window_seconds)
        ELSE reset_at
      END
    WHERE key = p_key
    RETURNING count, reset_at INTO v_count, v_reset_at;

    -- A sweep from another new key can delete this expired row before the update.
    IF NOT FOUND THEN
      INSERT INTO public.rate_limits (key, count, reset_at)
      VALUES (p_key, 1, v_now + make_interval(secs => p_window_seconds))
      ON CONFLICT (key) DO UPDATE SET
        count = CASE
          WHEN public.rate_limits.reset_at <= v_now THEN 1
          ELSE public.rate_limits.count + 1
        END,
        reset_at = CASE
          WHEN public.rate_limits.reset_at <= v_now THEN v_now + make_interval(secs => p_window_seconds)
          ELSE public.rate_limits.reset_at
        END
      RETURNING count, reset_at INTO v_count, v_reset_at;
    END IF;
  ELSE
    -- Sweep expired keys only when a new key appears, not on every hit.
    DELETE FROM public.rate_limits WHERE reset_at <= v_now AND key <> p_key;
  END IF;

  RETURN jsonb_build_object(
    'count', v_count,
    'reset_at', (extract(epoch FROM v_reset_at) * 1000)::bigint
  );
END;
$$;

REVOKE EXECUTE ON FUNCTION public.consume_rate_limit(text, integer, integer)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.consume_rate_limit(text, integer, integer)
  TO service_role, postgres;

-- Claim a sync tick without replacing the rest of the payload.
CREATE OR REPLACE FUNCTION public.claim_sync_job_tick(p_id uuid, p_stale_before bigint)
RETURNS public.sync_jobs
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_row public.sync_jobs;
BEGIN
  UPDATE public.sync_jobs
  SET
    payload = jsonb_set(
      jsonb_set(COALESCE(payload, '{}'::jsonb), '{processing}', 'true'::jsonb, true),
      '{processingSince}',
      to_jsonb((extract(epoch FROM clock_timestamp()) * 1000)::bigint),
      true
    ),
    updated_at = now()
  WHERE id = p_id
    AND status IN ('pending', 'running')
    AND (
      payload->>'processing' IS NULL
      OR payload->>'processing' = 'false'
      OR COALESCE(NULLIF(payload->>'processingSince', '')::bigint, 0) < p_stale_before
    )
  RETURNING * INTO v_row;

  RETURN v_row;
END;
$$;

REVOKE ALL ON FUNCTION public.claim_sync_job_tick(uuid, bigint) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.claim_sync_job_tick(uuid, bigint) TO service_role, postgres;

-- Compare JSON in Postgres. A PostgREST eq filter stringifies objects as "[object Object]".
CREATE OR REPLACE FUNCTION public.claim_site_config_run(
  p_key text,
  p_previous jsonb,
  p_next jsonb
) RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_count integer;
BEGIN
  IF p_previous IS NULL THEN
    INSERT INTO public.site_config (key, value, updated_at)
    VALUES (p_key, p_next, now())
    ON CONFLICT (key) DO NOTHING;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    RETURN v_count > 0;
  END IF;

  UPDATE public.site_config
  SET value = p_next, updated_at = now()
  WHERE key = p_key AND value = p_previous;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  RETURN v_count > 0;
END;
$$;

REVOKE ALL ON FUNCTION public.claim_site_config_run(text, jsonb, jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.claim_site_config_run(text, jsonb, jsonb) TO service_role, postgres;

-- ============================================================
-- Plugin catalogue (service_role only; public RPC for downloads)
-- Legacy neurokore_* tables are renamed in place so existing data,
-- licences and orders survive. No destructive migration.
-- ============================================================
DO $$
BEGIN
  IF to_regclass('public.neurokore_licenses') IS NOT NULL AND to_regclass('public.plugin_licenses') IS NULL THEN
    ALTER TABLE public.neurokore_licenses RENAME TO plugin_licenses;
  END IF;
  IF to_regclass('public.neurokore_devices') IS NOT NULL AND to_regclass('public.plugin_devices') IS NULL THEN
    ALTER TABLE public.neurokore_devices RENAME TO plugin_devices;
  END IF;
  IF to_regclass('public.neurokore_orders') IS NOT NULL AND to_regclass('public.plugin_orders') IS NULL THEN
    ALTER TABLE public.neurokore_orders RENAME TO plugin_orders;
  END IF;
  IF to_regclass('public.neurokore_releases') IS NOT NULL AND to_regclass('public.plugin_releases') IS NULL THEN
    ALTER TABLE public.neurokore_releases RENAME TO plugin_releases;
  END IF;
  IF to_regclass('public.neurokore_release_artifacts') IS NOT NULL AND to_regclass('public.plugin_release_artifacts') IS NULL THEN
    ALTER TABLE public.neurokore_release_artifacts RENAME TO plugin_release_artifacts;
  END IF;
  IF to_regclass('public.neurokore_download_events') IS NOT NULL AND to_regclass('public.plugin_download_events') IS NULL THEN
    ALTER TABLE public.neurokore_download_events RENAME TO plugin_download_events;
  END IF;
  IF to_regclass('public.neurokore_admin_audit') IS NOT NULL AND to_regclass('public.plugin_admin_audit') IS NULL THEN
    ALTER TABLE public.neurokore_admin_audit RENAME TO plugin_admin_audit;
  END IF;
END $$;

-- Canonical NEUROKORE product. Existing cards without a slug adopt it.
UPDATE public.products SET slug = 'neurokore', kind = 'plugin'
  WHERE slug IS NULL AND upper(title) = 'NEUROKORE';
INSERT INTO public.products (title, slug, kind, short_description, active, pricing_mode, license_required, license_format)
SELECT 'NEUROKORE', 'neurokore', 'plugin', 'Modular distortion and sound design plugin.', false, 'paid', true, 'v2'
WHERE NOT EXISTS (SELECT 1 FROM public.products WHERE slug = 'neurokore');
-- NEUROKORE keeps the v2 document format its shipped plugin verifies.
UPDATE public.products SET kind = 'plugin', pricing_mode = 'paid', license_required = true, license_format = 'v2'
  WHERE slug = 'neurokore';

CREATE TABLE IF NOT EXISTS public.plugin_licenses (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  product_id uuid NOT NULL REFERENCES public.products(id) ON DELETE RESTRICT,
  email text NOT NULL CHECK (email = lower(email)),
  key_hash text NOT NULL UNIQUE,
  key_cipher text NOT NULL,
  tier text NOT NULL CHECK (tier IN ('alpha', 'full')),
  license_format text NOT NULL DEFAULT 'v3' CHECK (license_format IN ('v2', 'v3')),
  max_devices integer NOT NULL DEFAULT 2 CHECK (max_devices BETWEEN 1 AND 5),
  expires_at timestamptz,
  revoked_at timestamptz,
  stripe_session text UNIQUE,
  created_by uuid REFERENCES auth.users(id),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.plugin_devices (
  license_id uuid NOT NULL REFERENCES public.plugin_licenses(id) ON DELETE CASCADE,
  device text NOT NULL CHECK (device ~ '^v2:[a-f0-9]{64}$'),
  activated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (license_id, device)
);

CREATE TABLE IF NOT EXISTS public.plugin_orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  product_id uuid NOT NULL REFERENCES public.products(id) ON DELETE RESTRICT,
  user_id uuid NOT NULL REFERENCES auth.users(id),
  email text NOT NULL,
  price_id text NOT NULL,
  stripe_session text UNIQUE,
  payment_intent text UNIQUE,
  license_id uuid REFERENCES public.plugin_licenses(id),
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Contract confirmation is sent on a durable medium after Stripe fulfilment.
ALTER TABLE public.plugin_orders ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz;
-- Preserve an order tombstone after wiping a sandbox license, preventing webhook replay.
ALTER TABLE public.plugin_orders ADD COLUMN IF NOT EXISTS test_deleted_at timestamptz;

-- Idempotent commerce state and a leased, service-role-only receipt outbox.
ALTER TABLE public.plugin_orders
  ADD COLUMN IF NOT EXISTS payment_state text NOT NULL DEFAULT 'pending',
  ADD COLUMN IF NOT EXISTS payment_state_at timestamptz,
  ADD COLUMN IF NOT EXISTS confirmation_attempts integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS confirmation_claimed_at timestamptz,
  ADD COLUMN IF NOT EXISTS confirmation_error_at timestamptz;
CREATE INDEX IF NOT EXISTS plugin_orders_unconfirmed_idx
  ON public.plugin_orders (created_at) WHERE license_id IS NOT NULL
  AND confirmation_sent_at IS NULL AND test_deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS plugin_orders_payment_state_idx
  ON public.plugin_orders (payment_state, created_at DESC);

-- A missing/expired 2-minute lease is the only case in which one worker can
-- claim the transaction. The row lock prevents simultaneous webhook/admin
-- retries sending multiple emails.
CREATE OR REPLACE FUNCTION public.plugin_claim_confirmation(p_order uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  locked public.plugin_orders;
BEGIN
  SELECT * INTO locked FROM public.plugin_orders WHERE id = p_order FOR UPDATE;
  IF NOT FOUND OR locked.license_id IS NULL OR locked.test_deleted_at IS NOT NULL
    OR locked.confirmation_sent_at IS NOT NULL
    OR locked.confirmation_attempts >= 20
    OR (locked.confirmation_claimed_at IS NOT NULL AND locked.confirmation_claimed_at > now() - interval '2 minutes')
  THEN
    RETURN false;
  END IF;
  UPDATE public.plugin_orders
    SET confirmation_claimed_at = now(),
        confirmation_attempts = confirmation_attempts + 1
    WHERE id = p_order;
  RETURN true;
END;
$$;
REVOKE ALL ON FUNCTION public.plugin_claim_confirmation(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.plugin_claim_confirmation(uuid) TO service_role;

-- Admin-only contact inbox. Order matches are resolved by verified order email
-- in a protected dashboard; no customer licence data is exposed to submitters.
CREATE TABLE IF NOT EXISTS public.plugin_contact_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL CHECK (length(name) BETWEEN 1 AND 100),
  email text NOT NULL CHECK (length(email) BETWEEN 3 AND 254),
  subject text NOT NULL CHECK (length(subject) BETWEEN 1 AND 200),
  message text NOT NULL CHECK (length(message) BETWEEN 10 AND 5000),
  delivery_state text NOT NULL DEFAULT 'pending' CHECK (delivery_state IN ('pending','accepted','failed')),
  created_at timestamptz NOT NULL DEFAULT now(),
  provider_accepted_at timestamptz,
  closed_at timestamptz
);
CREATE INDEX IF NOT EXISTS plugin_contact_requests_email_idx
  ON public.plugin_contact_requests (lower(email), created_at DESC);
CREATE INDEX IF NOT EXISTS plugin_contact_requests_pending_idx
  ON public.plugin_contact_requests (created_at DESC) WHERE closed_at IS NULL;
ALTER TABLE public.plugin_contact_requests ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.plugin_contact_requests FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.plugin_contact_requests TO service_role;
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
  ip_source_key text CHECK (ip_source_key IS NULL OR ip_source_key ~ '^[0-9a-f]{64}

CREATE TABLE IF NOT EXISTS public.plugin_releases (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  product_id uuid NOT NULL REFERENCES public.products(id) ON DELETE RESTRICT,
  version text NOT NULL CHECK (version ~ '^[0-9]+\.[0-9]+\.[0-9]+([-.][0-9A-Za-z.-]+)?$'),
  channel text NOT NULL DEFAULT 'stable' CHECK (channel IN ('stable', 'beta', 'alpha')),
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'validated', 'published', 'withdrawn')),
  title text,
  changelog text,
  release_notes text,
  git_commit_sha text CHECK (git_commit_sha IS NULL OR git_commit_sha ~ '^[a-f0-9]{7,64}$'),
  created_at timestamptz NOT NULL DEFAULT now(),
  validated_at timestamptz,
  published_at timestamptz,
  published_by uuid REFERENCES auth.users(id),
  withdrawn_at timestamptz
);

CREATE TABLE IF NOT EXISTS public.plugin_release_artifacts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  release_id uuid NOT NULL REFERENCES public.plugin_releases(id) ON DELETE RESTRICT,
  platform text NOT NULL CHECK (platform IN ('windows-x64', 'macos-arm64', 'macos-x64', 'linux-x64')),
  architecture text NOT NULL CHECK (architecture IN ('x64', 'arm64')),
  package_type text NOT NULL CHECK (package_type IN ('installer', 'vst3', 'au', 'standalone', 'bundle')),
  filename text NOT NULL CHECK (length(filename) BETWEEN 1 AND 255 AND position('/' in filename) = 0),
  storage_key text NOT NULL CHECK (storage_key LIKE 'releases/%' AND position('..' in storage_key) = 0),
  filesize_bytes bigint NOT NULL CHECK (filesize_bytes > 0),
  sha256 text NOT NULL CHECK (sha256 ~ '^[a-f0-9]{64}$'),
  signing_status text NOT NULL DEFAULT 'unsigned' CHECK (signing_status IN ('unsigned', 'signed', 'notarized')),
  validation_status text NOT NULL DEFAULT 'pending' CHECK (validation_status IN ('pending', 'validated', 'failed')),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (release_id, platform, package_type)
);

-- Anonymous download statistics: no account, licence or buyer reference.
CREATE TABLE IF NOT EXISTS public.plugin_download_events (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  product_id uuid NOT NULL REFERENCES public.products(id) ON DELETE RESTRICT,
  release_id uuid NOT NULL REFERENCES public.plugin_releases(id) ON DELETE RESTRICT,
  artifact_id uuid REFERENCES public.plugin_release_artifacts(id) ON DELETE SET NULL,
  platform text NOT NULL,
  channel text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Administrative mutations: who changed which record. No secrets, keys or hashes.
CREATE TABLE IF NOT EXISTS public.plugin_admin_audit (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  product_id uuid REFERENCES public.products(id) ON DELETE SET NULL,
  actor uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  action text NOT NULL,
  target text,
  detail jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Service-role-only product secrets. Kept out of public.products so the
-- Data API can never expose signing material or Stripe price IDs.
CREATE TABLE IF NOT EXISTS public.plugin_product_secrets (
  product_id uuid PRIMARY KEY REFERENCES public.products(id) ON DELETE CASCADE,
  stripe_price_id text,
  signing_key_cipher text,
  signing_public_key_hex text,
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- Backfill product ownership on pre-existing NEUROKORE rows.
DO $$
DECLARE
  nk uuid;
BEGIN
  SELECT id INTO nk FROM public.products WHERE slug = 'neurokore';

  ALTER TABLE public.plugin_licenses ADD COLUMN IF NOT EXISTS product_id uuid REFERENCES public.products(id);
  ALTER TABLE public.plugin_licenses ADD COLUMN IF NOT EXISTS license_format text DEFAULT 'v3';
  UPDATE public.plugin_licenses SET product_id = nk WHERE product_id IS NULL;
  ALTER TABLE public.plugin_licenses ALTER COLUMN product_id SET NOT NULL;
  UPDATE public.plugin_licenses SET license_format = 'v2' WHERE product_id = nk AND license_format = 'v3';

  ALTER TABLE public.plugin_orders ADD COLUMN IF NOT EXISTS product_id uuid REFERENCES public.products(id);
  UPDATE public.plugin_orders SET product_id = nk WHERE product_id IS NULL;
  ALTER TABLE public.plugin_orders ALTER COLUMN product_id SET NOT NULL;

  ALTER TABLE public.plugin_releases ADD COLUMN IF NOT EXISTS product_id uuid REFERENCES public.products(id);
  UPDATE public.plugin_releases SET product_id = nk WHERE product_id IS NULL;
  ALTER TABLE public.plugin_releases ALTER COLUMN product_id SET NOT NULL;

  ALTER TABLE public.plugin_download_events ADD COLUMN IF NOT EXISTS product_id uuid REFERENCES public.products(id);
  UPDATE public.plugin_download_events e SET product_id = r.product_id
    FROM public.plugin_releases r WHERE e.release_id = r.id AND e.product_id IS NULL;
  ALTER TABLE public.plugin_download_events ALTER COLUMN product_id SET NOT NULL;

  ALTER TABLE public.plugin_admin_audit ADD COLUMN IF NOT EXISTS product_id uuid REFERENCES public.products(id);
END $$;

-- Migrated audit tables got this FK without ON DELETE SET NULL. Recreate it
-- so deleting a product detaches the audit history instead of failing.
DO $$
DECLARE c_name text;
BEGIN
  FOR c_name IN
    SELECT conname FROM pg_constraint
    WHERE conrelid = 'public.plugin_admin_audit'::regclass
      AND contype = 'f'
      AND conkey = ARRAY[(SELECT attnum FROM pg_attribute
                          WHERE attrelid = 'public.plugin_admin_audit'::regclass
                            AND attname = 'product_id')]
  LOOP
    EXECUTE format('ALTER TABLE public.plugin_admin_audit DROP CONSTRAINT %I', c_name);
  END LOOP;
  ALTER TABLE public.plugin_admin_audit
    ADD CONSTRAINT plugin_admin_audit_product_id_fkey
    FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE SET NULL;
END $$;

-- One release per product/version/channel (replaces the old global unique).
ALTER TABLE public.plugin_releases DROP CONSTRAINT IF EXISTS neurokore_releases_version_channel_key;
ALTER TABLE public.plugin_releases DROP CONSTRAINT IF EXISTS plugin_releases_version_channel_key;
CREATE UNIQUE INDEX IF NOT EXISTS plugin_releases_product_version_channel_key
  ON public.plugin_releases (product_id, version, channel);

CREATE INDEX IF NOT EXISTS plugin_licenses_email_idx ON public.plugin_licenses (email);
CREATE INDEX IF NOT EXISTS plugin_licenses_product_idx ON public.plugin_licenses (product_id);
CREATE INDEX IF NOT EXISTS plugin_orders_product_idx ON public.plugin_orders (product_id);
CREATE INDEX IF NOT EXISTS plugin_releases_published_idx
  ON public.plugin_releases (product_id, channel, published_at DESC) WHERE status = 'published';
CREATE INDEX IF NOT EXISTS plugin_release_artifacts_release_idx
  ON public.plugin_release_artifacts (release_id);
CREATE INDEX IF NOT EXISTS plugin_download_events_created_idx
  ON public.plugin_download_events (created_at DESC);
CREATE INDEX IF NOT EXISTS plugin_admin_audit_created_idx
  ON public.plugin_admin_audit (created_at DESC);

ALTER TABLE public.plugin_licenses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_devices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_releases ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_release_artifacts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_download_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_admin_audit ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_product_secrets ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.plugin_licenses, public.plugin_devices, public.plugin_orders,
  public.plugin_releases, public.plugin_release_artifacts, public.plugin_download_events,
  public.plugin_admin_audit, public.plugin_product_secrets FROM PUBLIC, anon, authenticated;
GRANT ALL ON TABLE public.plugin_licenses, public.plugin_devices, public.plugin_orders,
  public.plugin_releases, public.plugin_release_artifacts, public.plugin_download_events,
  public.plugin_admin_audit, public.plugin_product_secrets TO service_role;
DO $$
BEGIN
  IF to_regclass('public.plugin_download_events_id_seq') IS NOT NULL THEN
    EXECUTE 'GRANT USAGE, SELECT ON SEQUENCE public.plugin_download_events_id_seq TO service_role';
  ELSIF to_regclass('public.neurokore_download_events_id_seq') IS NOT NULL THEN
    EXECUTE 'GRANT USAGE, SELECT ON SEQUENCE public.neurokore_download_events_id_seq TO service_role';
  END IF;
  IF to_regclass('public.plugin_admin_audit_id_seq') IS NOT NULL THEN
    EXECUTE 'GRANT USAGE, SELECT ON SEQUENCE public.plugin_admin_audit_id_seq TO service_role';
  ELSIF to_regclass('public.neurokore_admin_audit_id_seq') IS NOT NULL THEN
    EXECUTE 'GRANT USAGE, SELECT ON SEQUENCE public.neurokore_admin_audit_id_seq TO service_role';
  END IF;
END $$;

DROP FUNCTION IF EXISTS public.neurokore_activate(text, text);
DROP FUNCTION IF EXISTS public.neurokore_fulfill(uuid, text, text, text, text);
DROP FUNCTION IF EXISTS public.neurokore_publish_release(uuid, uuid);
DROP FUNCTION IF EXISTS public.neurokore_withdraw_release(uuid);
DROP FUNCTION IF EXISTS public.neurokore_public_releases();

CREATE OR REPLACE FUNCTION public.plugin_activate(p_key_hash text, p_device text, p_product_slug text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  p public.products;
  l public.plugin_licenses;
BEGIN
  SELECT * INTO p FROM public.products WHERE slug = p_product_slug AND kind = 'plugin';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Product unavailable';
  END IF;
  SELECT * INTO l FROM public.plugin_licenses
    WHERE key_hash = p_key_hash AND product_id = p.id FOR UPDATE;
  IF NOT FOUND OR l.revoked_at IS NOT NULL OR (l.expires_at IS NOT NULL AND l.expires_at <= now()) THEN
    RAISE EXCEPTION 'License unavailable';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.plugin_devices WHERE license_id = l.id AND device = p_device) THEN
    IF (SELECT count(*) FROM public.plugin_devices WHERE license_id = l.id) >= l.max_devices THEN
      RAISE EXCEPTION 'Device limit reached';
    END IF;
    INSERT INTO public.plugin_devices (license_id, device) VALUES (l.id, p_device);
  END IF;
  RETURN jsonb_build_object(
    'id', l.id, 'email', l.email, 'tier', l.tier, 'expires_at', l.expires_at,
    'license_format', l.license_format, 'product_slug', p.slug);
END;
$$;

CREATE OR REPLACE FUNCTION public.plugin_fulfill(p_order uuid, p_session text, p_intent text, p_key_hash text, p_key_cipher text)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  o public.plugin_orders;
  p public.products;
  result uuid;
BEGIN
  SELECT * INTO o FROM public.plugin_orders WHERE id = p_order FOR UPDATE;
  IF NOT FOUND OR o.stripe_session IS DISTINCT FROM p_session THEN
    RAISE EXCEPTION 'Order mismatch';
  END IF;
  -- Never issue a second licence for a deliberately cleared sandbox payment.
  IF o.test_deleted_at IS NOT NULL THEN
    RETURN NULL;
  END IF;
  -- Never mint a new key after a verified payment incident.
  IF o.payment_state IN ('refunded', 'partially_refunded', 'disputed', 'dispute_closed') THEN
    RETURN NULL;
  END IF;
  IF o.license_id IS NOT NULL THEN
    RETURN o.license_id;
  END IF;
  SELECT * INTO p FROM public.products WHERE id = o.product_id;
  INSERT INTO public.plugin_licenses (product_id, email, key_hash, key_cipher, tier, license_format, stripe_session)
  VALUES (o.product_id, o.email, p_key_hash, p_key_cipher, 'full', p.license_format, p_session)
  RETURNING id INTO result;
  UPDATE public.plugin_orders SET license_id = result, payment_intent = p_intent WHERE id = p_order;
  RETURN result;
END;
$$;


-- Delete only sandbox-purchased license secrets and device activations.
-- Keep the paid order with a tombstone so repeated webhooks cannot reissue a key.
CREATE OR REPLACE FUNCTION public.plugin_delete_sandbox_license(
  p_license uuid, p_product uuid, p_actor uuid
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  o public.plugin_orders;
  locked_license uuid;
BEGIN
  SELECT * INTO o
    FROM public.plugin_orders
    WHERE license_id = p_license AND product_id = p_product
    FOR UPDATE;
  IF NOT FOUND OR o.test_deleted_at IS NOT NULL
    OR o.price_id <> 'price_1UV6RMEP3z8hPITngA11NGBL'
    OR o.stripe_session IS NULL
    OR left(o.stripe_session, 8) <> 'cs_test_'
  THEN
    RAISE EXCEPTION 'Only NEUROKORE Stripe Sandbox purchases can be deleted';
  END IF;

  SELECT id INTO locked_license FROM public.plugin_licenses
    WHERE id = p_license AND product_id = p_product AND stripe_session = o.stripe_session
    FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Matching sandbox licence missing'; END IF;

  UPDATE public.plugin_orders
    SET license_id = NULL, test_deleted_at = now()
    WHERE id = o.id;
  DELETE FROM public.plugin_licenses WHERE id = p_license AND product_id = p_product;
  INSERT INTO public.plugin_admin_audit(actor, product_id, action, target, detail)
    VALUES (p_actor, p_product, 'license.sandbox.delete', p_license::text,
      jsonb_build_object('order_id', o.id, 'test_payment', true));
  RETURN true;
END;
$$;

CREATE OR REPLACE FUNCTION public.plugin_publish_release(p_release uuid, p_admin uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  r public.plugin_releases;
  total integer;
  ready integer;
BEGIN
  SELECT * INTO r FROM public.plugin_releases WHERE id = p_release FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Release not found';
  END IF;
  IF r.status NOT IN ('draft', 'validated', 'withdrawn') THEN
    RAISE EXCEPTION 'Release cannot be published from its current state';
  END IF;
  SELECT count(*) INTO total FROM public.plugin_release_artifacts WHERE release_id = r.id;
  SELECT count(*) INTO ready FROM public.plugin_release_artifacts
    WHERE release_id = r.id AND validation_status = 'validated';
  IF total = 0 OR ready <> total THEN
    RAISE EXCEPTION 'Release artifacts are incomplete or unvalidated';
  END IF;
  UPDATE public.plugin_releases
    SET status = 'published', published_at = now(), published_by = p_admin,
        withdrawn_at = NULL, validated_at = COALESCE(validated_at, now())
    WHERE id = r.id;
END;
$$;

CREATE OR REPLACE FUNCTION public.plugin_withdraw_release(p_release uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  UPDATE public.plugin_releases
    SET status = 'withdrawn', withdrawn_at = now()
    WHERE id = p_release AND status = 'published';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Release is not published';
  END IF;
END;
$$;

-- Deletes a product that has no licences or orders. Releases, artifacts and
-- download counters go with it; R2 objects are removed by the admin API.
CREATE OR REPLACE FUNCTION public.plugin_delete_product(p_product uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  is_public boolean;
BEGIN
  SELECT active INTO is_public FROM public.products WHERE id = p_product;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Product not found';
  END IF;
  IF COALESCE(is_public, false) THEN
    RAISE EXCEPTION 'Hide the product before deleting it';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.plugin_orders
    WHERE product_id = p_product AND license_id IS NOT NULL
  ) THEN
    RAISE EXCEPTION 'Product has paid orders';
  END IF;

  DELETE FROM public.plugin_download_events WHERE product_id = p_product;
  DELETE FROM public.plugin_release_artifacts
    WHERE release_id IN (SELECT id FROM public.plugin_releases WHERE product_id = p_product);
  DELETE FROM public.plugin_releases WHERE product_id = p_product;
  DELETE FROM public.plugin_devices
    WHERE license_id IN (SELECT id FROM public.plugin_licenses WHERE product_id = p_product);
  DELETE FROM public.plugin_licenses WHERE product_id = p_product;
  DELETE FROM public.plugin_orders WHERE product_id = p_product;
  DELETE FROM public.plugin_product_secrets WHERE product_id = p_product;
  DELETE FROM public.plugin_admin_audit WHERE product_id = p_product;
  DELETE FROM public.products WHERE id = p_product;
END;
$$;

-- Public catalogue: product page fields plus published release metadata and
-- artifact checksums. storage_key, price IDs and signing material never leave.
CREATE OR REPLACE FUNCTION public.plugin_public_catalog()
RETURNS jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = ''
STABLE
AS $$
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'id', p.id,
    'slug', p.slug,
    'title', p.title,
    'short_description', p.short_description,
    'description', p.description,
    'features', p.features,
    'system_requirements', p.system_requirements,
    'media', p.media,
    'pricing_mode', p.pricing_mode,
    'sales_enabled', p.sales_enabled,
    'demo_downloads_enabled', p.demo_downloads_enabled,
    'license_required', p.license_required,
    'default_channel', p.default_channel,
    'display_order', p.display_order,
    'releases', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'id', r.id,
        'version', r.version,
        'channel', r.channel,
        'title', r.title,
        'changelog', r.changelog,
        'release_notes', r.release_notes,
        'published_at', r.published_at,
        'artifacts', COALESCE((
          SELECT jsonb_agg(jsonb_build_object(
            'platform', a.platform,
            'architecture', a.architecture,
            'package_type', a.package_type,
            'filename', a.filename,
            'filesize_bytes', a.filesize_bytes,
            'sha256', a.sha256,
            'signing_status', a.signing_status
          ) ORDER BY a.platform, a.package_type)
          FROM public.plugin_release_artifacts a
          WHERE a.release_id = r.id AND a.validation_status = 'validated'
        ), '[]'::jsonb)
      ) ORDER BY r.published_at DESC)
      FROM public.plugin_releases r
      WHERE r.product_id = p.id AND r.status = 'published' AND r.withdrawn_at IS NULL
    ), '[]'::jsonb)
  ) ORDER BY p.display_order, p.title), '[]'::jsonb)
  FROM public.products p
  WHERE p.active = true AND p.kind = 'plugin' AND p.slug IS NOT NULL;
$$;

REVOKE ALL ON FUNCTION public.plugin_activate(text, text, text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_fulfill(uuid, text, text, text, text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_delete_sandbox_license(uuid, uuid, uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_publish_release(uuid, uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_withdraw_release(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_delete_product(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_public_catalog() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.plugin_activate(text, text, text) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_fulfill(uuid, text, text, text, text) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_delete_sandbox_license(uuid, uuid, uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_publish_release(uuid, uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_withdraw_release(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_delete_product(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_public_catalog() TO service_role;

-- ============================================================
-- Data API table grants (idempotent)
-- From 2026-10-30 Supabase no longer auto-grants new public tables to
-- anon / authenticated / service_role. RLS still filters rows.
-- Keep rate_limits and plugin_* service_role-only (already REVOKEd).
-- ============================================================
GRANT SELECT ON TABLE
  public.releases,
  public.gigs,
  public.gallery,
  public.bio,
  public.members,
  public.social_links,
  public.partners,
  public.site_config,
  public.music_highlights,
  public.merchandise,
  public.soundpacks,
  public.products,
  public.media_downloads,
  public.news_posts
TO anon;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE
  public.profiles,
  public.releases,
  public.gigs,
  public.gallery,
  public.bio,
  public.members,
  public.social_links,
  public.partners,
  public.site_config,
  public.api_secrets,
  public.music_highlights,
  public.merchandise,
  public.soundpacks,
  public.products,
  public.media_downloads,
  public.sync_jobs,
  public.analytics_events,
  public.news_posts
TO authenticated, service_role;

-- Defense in depth: even older Supabase projects may have broad default grants.
-- Anon and authenticated clients must never insert telemetry directly.
REVOKE INSERT ON TABLE public.analytics_events FROM PUBLIC, anon, authenticated;

-- Electronically submitted withdrawal declarations are business records, not
-- anonymous analytics. Only the server's service-role credential may access them.
CREATE TABLE IF NOT EXISTS public.plugin_withdrawal_notices (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL CHECK (length(name) BETWEEN 2 AND 160),
  email text NOT NULL,
  contract_details text NOT NULL CHECK (length(contract_details) BETWEEN 3 AND 500),
  locale text NOT NULL DEFAULT 'en' CHECK (locale IN ('en','de','uk','it','es','pt','ja','ko')),
  received_at timestamptz NOT NULL DEFAULT now(),
  customer_receipt_at timestamptz,
  provider_notice_at timestamptz
);
CREATE INDEX IF NOT EXISTS plugin_withdrawal_receipts_pending_idx
  ON public.plugin_withdrawal_notices (received_at)
  WHERE customer_receipt_at IS NULL OR provider_notice_at IS NULL;
ALTER TABLE public.plugin_withdrawal_notices ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.plugin_withdrawal_notices FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.plugin_withdrawal_notices TO service_role;


-- Betroffenenanfragen: track request status, not copies of sensitive exports.
-- Apply the canonical schema before using /admin/privacy.
CREATE TABLE IF NOT EXISTS public.privacy_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email text NOT NULL CHECK (length(email) BETWEEN 3 AND 254),
  request_type text NOT NULL DEFAULT 'access' CHECK (request_type IN ('access', 'erasure', 'rectification', 'portability', 'objection')),
  status text NOT NULL DEFAULT 'exported' CHECK (status IN ('open', 'exported', 'answered')),
  identity_verified_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  exported_at timestamptz,
  responded_at timestamptz,
  completed_by uuid REFERENCES auth.users(id) ON DELETE SET NULL
);
CREATE INDEX IF NOT EXISTS privacy_requests_created_at_idx ON public.privacy_requests (created_at DESC);
ALTER TABLE public.privacy_requests ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.privacy_requests FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.privacy_requests TO service_role;

-- Preserve the precise text shown during checkout for the contractual record.
ALTER TABLE public.plugin_orders ADD COLUMN IF NOT EXISTS terms_snapshot text;
ALTER TABLE public.plugin_orders ADD COLUMN IF NOT EXISTS licence_snapshot text;
ALTER TABLE public.plugin_orders ADD COLUMN IF NOT EXISTS terms_version text;
-- Record affirmative consent to purchase conditions independently of client-only UI state.
ALTER TABLE public.plugin_orders ADD COLUMN IF NOT EXISTS terms_accepted_at timestamptz;

-- NEUROKORE closed beta diagnostics. No free-text fields and no user/device IDs.
-- POST is allowed only through the Vercel server using service_role.
CREATE TABLE IF NOT EXISTS public.plugin_beta_diagnostics (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  schema_version integer NOT NULL DEFAULT 1 CHECK (schema_version = 1),
  plugin_version text NOT NULL CHECK (length(plugin_version) <= 24),
  event_code text NOT NULL CHECK (event_code IN ('session-start','js-error','promise-rejection','manual-test','native-timeout')),
  os_family text NOT NULL CHECK (os_family IN ('windows11','windows','macos','linux','other')),
  host_family text NOT NULL CHECK (host_family IN ('fl-studio','ableton','reaper','bitwig','cubase','studio-one','logic','pro-tools','reason','garageband','other')),
  plugin_format text NOT NULL CHECK (plugin_format IN ('vst3','au','standalone','other')),
  cpu_cores_bucket smallint NOT NULL CHECK (cpu_cores_bucket IN (2,4,8,16,32)),
  memory_gb_bucket smallint NOT NULL CHECK (memory_gb_bucket IN (8,16,32,64)),
  sample_rate integer NOT NULL CHECK (sample_rate IN (0,44100,48000,88200,96000,192000)),
  buffer_size integer NOT NULL CHECK (buffer_size BETWEEN 0 AND 8192),
  bundle text CHECK (bundle IS NULL OR bundle ~ '^[a-zA-Z0-9_-]{1,70}\.js$'),
  line_number integer CHECK (line_number IS NULL OR line_number BETWEEN 1 AND 100000)
);
CREATE INDEX IF NOT EXISTS plugin_beta_diagnostics_created_idx
  ON public.plugin_beta_diagnostics (created_at DESC);
CREATE INDEX IF NOT EXISTS plugin_beta_diagnostics_code_idx
  ON public.plugin_beta_diagnostics (event_code, created_at DESC);
ALTER TABLE public.plugin_beta_diagnostics ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.plugin_beta_diagnostics FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, DELETE ON TABLE public.plugin_beta_diagnostics TO service_role;


-- ============================================================
-- Stripe payment incident reconciliation (idempotent)
-- Webhook handlers never update licence/payment tables directly.
-- The service-role-only RPC serializes events against fulfilment.
-- ============================================================
ALTER TABLE public.plugin_orders
  ADD COLUMN IF NOT EXISTS test_deleted_at timestamptz,
  ADD COLUMN IF NOT EXISTS payment_state text NOT NULL DEFAULT 'pending',
  ADD COLUMN IF NOT EXISTS payment_state_at timestamptz,
  ADD COLUMN IF NOT EXISTS confirmation_attempts integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS confirmation_claimed_at timestamptz,
  ADD COLUMN IF NOT EXISTS confirmation_error_at timestamptz;

CREATE TABLE IF NOT EXISTS public.plugin_payment_events (
  event_id text PRIMARY KEY CHECK (event_id ~ '^evt_[A-Za-z0-9]+$'),
  order_id uuid NOT NULL REFERENCES public.plugin_orders(id) ON DELETE RESTRICT,
  event_type text NOT NULL,
  payment_state text NOT NULL,
  processed_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS plugin_payment_events_order_idx ON public.plugin_payment_events(order_id, processed_at DESC);
ALTER TABLE public.plugin_payment_events ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.plugin_payment_events FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT ON public.plugin_payment_events TO service_role;

-- State transitions must be serialized with the same row lock as licence issuance.
-- Disputed and fully refunded licences are blocked from future activations.
-- Offline perpetual certificates already installed cannot be recalled.
CREATE OR REPLACE FUNCTION public.plugin_record_payment_event(
  p_order uuid, p_session text, p_intent text, p_event_id text, p_event_type text, p_state text
) RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  o public.plugin_orders;
  state_after text;
BEGIN
  IF p_event_id !~ '^evt_[A-Za-z0-9]+$'
    OR p_state NOT IN ('refunded','partially_refunded','disputed','dispute_closed','failed','expired')
    OR p_event_type NOT IN ('charge.refunded','refund.updated','charge.dispute.created',
      'charge.dispute.closed','charge.dispute.updated','checkout.session.async_payment_failed',
      'checkout.session.expired')
  THEN
    RAISE EXCEPTION 'Unsupported payment event';
  END IF;
  SELECT * INTO o FROM public.plugin_orders WHERE id = p_order FOR UPDATE;
  IF NOT FOUND OR o.stripe_session IS DISTINCT FROM p_session
    OR o.test_deleted_at IS NOT NULL
    OR (p_intent IS NOT NULL AND o.payment_intent IS NOT NULL AND o.payment_intent <> p_intent)
  THEN
    RAISE EXCEPTION 'Payment order mismatch';
  END IF;
  IF EXISTS (SELECT 1 FROM public.plugin_payment_events WHERE event_id = p_event_id) THEN
    RETURN false;
  END IF;

  -- Never reverse a confirmed full refund just because Stripe delivers older events late.
  -- Never lift the conservative hold for a dispute from a later partial refund.
  state_after := CASE
    WHEN o.payment_state = 'refunded' THEN 'refunded'
    WHEN o.payment_state IN ('disputed','dispute_closed')
      AND p_state IN ('partially_refunded','failed','expired') THEN o.payment_state
    WHEN o.payment_state = 'partially_refunded' AND p_state IN ('failed','expired') THEN o.payment_state
    WHEN o.payment_state = 'paid' AND p_state IN ('failed','expired') THEN o.payment_state
    ELSE p_state
  END;
  UPDATE public.plugin_orders SET
    payment_intent = coalesce(payment_intent,p_intent),
    payment_state = state_after,
    payment_state_at = now()
  WHERE id = o.id;
  IF state_after IN ('refunded','disputed','dispute_closed') AND o.license_id IS NOT NULL THEN
    UPDATE public.plugin_licenses
      SET revoked_at = coalesce(revoked_at,now())
      WHERE id = o.license_id;
  END IF;
  INSERT INTO public.plugin_payment_events(event_id,order_id,event_type,payment_state)
    VALUES(p_event_id,o.id,p_event_type,state_after);
  RETURN true;
END;
$$;

CREATE OR REPLACE FUNCTION public.plugin_fulfill(
  p_order uuid, p_session text, p_intent text, p_key_hash text, p_key_cipher text
) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  o public.plugin_orders;
  p public.products;
  result uuid;
BEGIN
  SELECT * INTO o FROM public.plugin_orders WHERE id = p_order FOR UPDATE;
  IF NOT FOUND OR o.stripe_session IS DISTINCT FROM p_session
    OR (o.payment_intent IS NOT NULL AND o.payment_intent <> p_intent) THEN
    RAISE EXCEPTION 'Order mismatch';
  END IF;
  IF o.test_deleted_at IS NOT NULL OR o.payment_state NOT IN ('pending','paid') THEN
    RETURN NULL;
  END IF;
  IF o.license_id IS NOT NULL THEN
    RETURN o.license_id;
  END IF;
  SELECT * INTO p FROM public.products WHERE id = o.product_id;
  INSERT INTO public.plugin_licenses(product_id,email,key_hash,key_cipher,tier,license_format,stripe_session)
    VALUES(o.product_id,o.email,p_key_hash,p_key_cipher,'full',p.license_format,p_session)
    RETURNING id INTO result;
  UPDATE public.plugin_orders
    SET license_id=result,payment_intent=p_intent,payment_state='paid',payment_state_at=now()
    WHERE id=p_order;
  RETURN result;
END;
$$;

-- Prevent two deliveries from sending the same contract email simultaneously.
-- The Resend idempotency key remains the outer retry guard.
CREATE OR REPLACE FUNCTION public.plugin_claim_confirmation(p_order uuid)
RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE locked public.plugin_orders;
BEGIN
  SELECT * INTO locked FROM public.plugin_orders WHERE id=p_order FOR UPDATE;
  IF NOT FOUND OR locked.license_id IS NULL OR locked.payment_state <> 'paid'
    OR locked.test_deleted_at IS NOT NULL OR locked.confirmation_sent_at IS NOT NULL
    OR locked.confirmation_attempts >= 20
    OR (locked.confirmation_claimed_at IS NOT NULL
        AND locked.confirmation_claimed_at > now()-interval '2 minutes') THEN
    RETURN false;
  END IF;
  UPDATE public.plugin_orders SET
    confirmation_claimed_at=now(), confirmation_attempts=confirmation_attempts+1
    WHERE id=p_order;
  RETURN true;
END;
$$;
REVOKE ALL ON FUNCTION public.plugin_record_payment_event(uuid,text,text,text,text,text)
  FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.plugin_claim_confirmation(uuid)
  FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.plugin_fulfill(uuid,text,text,text,text)
  FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.plugin_record_payment_event(uuid,text,text,text,text,text) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_claim_confirmation(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_fulfill(uuid,text,text,text,text) TO service_role;


-- Private registration of trusted third-party OAuth clients.
-- The token must be issued by Supabase Auth and explicitly allowed here.
CREATE TABLE IF NOT EXISTS public.mcp_oauth_clients (
  client_id text PRIMARY KEY CHECK (client_id ~ '^[A-Za-z0-9._:-]{8,180}$'),
  provider text NOT NULL CHECK (provider IN ('claude','opencode','gemini','cursor','other')),
  display_name text NOT NULL CHECK (char_length(display_name) BETWEEN 2 AND 80),
  enabled boolean NOT NULL DEFAULT false,
  created_by uuid NOT NULL REFERENCES auth.users(id),
  updated_by uuid NOT NULL REFERENCES auth.users(id),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.mcp_oauth_clients ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.mcp_oauth_clients FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.mcp_oauth_clients TO service_role;

-- MFA-attested MCP grants: Supabase OAuth exchange creates a NEW AAL1 session,
-- even when the browser's approval session was verified at AAL2.
-- Keep MFA proof in a private, short-lived server-side grant; never weaken
-- the MFA check on the administrator's approval/verification actions.
CREATE TABLE IF NOT EXISTS public.mcp_oauth_mfa_grants (
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  client_id text NOT NULL REFERENCES public.mcp_oauth_clients(client_id) ON DELETE CASCADE,
  verified_at timestamptz NOT NULL DEFAULT now(),
  expires_at timestamptz NOT NULL DEFAULT (now() + interval '30 days'),
  PRIMARY KEY (user_id, client_id),
  CONSTRAINT mcp_oauth_mfa_grant_validity CHECK (expires_at > verified_at)
);
ALTER TABLE public.mcp_oauth_mfa_grants ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.mcp_oauth_mfa_grants FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.mcp_oauth_mfa_grants TO service_role;

-- Validate actual Supabase OAuth session and user consent before accepting
-- the signed OAuth JWT. AAL1 is expected for a separately created OAuth session,
-- but a live MFA-attested authorization MUST exist for the same user and client.
-- SQL SECURITY DEFINER reads private auth.sessions and auth.oauth_consents,
-- while only the server service role can execute the RPC.
CREATE OR REPLACE FUNCTION public.mcp_verify_oauth_mfa_grant(
  p_session_id uuid, p_user_id uuid, p_client_id text
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
      FROM auth.sessions s
      JOIN public.mcp_oauth_mfa_grants g
        ON g.user_id = s.user_id AND g.client_id = p_client_id
      JOIN auth.oauth_consents c
        ON c.user_id = s.user_id AND c.client_id = s.oauth_client_id
     WHERE s.id = p_session_id
       AND s.user_id = p_user_id
       AND s.oauth_client_id::text = p_client_id
       AND c.revoked_at IS NULL
       AND g.verified_at <= now()
       AND g.expires_at > now()
  );
$$;
REVOKE ALL ON FUNCTION public.mcp_verify_oauth_mfa_grant(uuid, uuid, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mcp_verify_oauth_mfa_grant(uuid, uuid, text) TO service_role;

-- MCP editorial change proposals. Neither anonymous nor logged-in visitors can read
-- this table through PostgREST. Only the server-side service role touches it.
-- No AI tool may write directly to public content tables.
CREATE TABLE IF NOT EXISTS public.mcp_content_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  collection text NOT NULL,
  operation text NOT NULL CHECK (operation IN ('create', 'update', 'delete', 'config')),
  target_id uuid,
  target_key text,
  changes jsonb NOT NULL,
  previous_hash text,
  previous_snapshot jsonb,
  requested_by uuid NOT NULL REFERENCES auth.users(id),
  client_id text NOT NULL,
  status text NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'applying', 'approved', 'rejected', 'conflict', 'failed')),
  created_at timestamptz NOT NULL DEFAULT now(),
  reviewed_at timestamptz,
  reviewed_by uuid REFERENCES auth.users(id),
  error text,
  CONSTRAINT mcp_target_check CHECK (
    (operation = 'create' AND target_id IS NULL AND target_key IS NULL AND previous_hash IS NULL AND previous_snapshot IS NULL)
    OR (operation IN ('update','delete') AND target_id IS NOT NULL AND target_key IS NULL AND previous_hash IS NOT NULL AND previous_snapshot IS NOT NULL)
    OR (operation = 'config' AND target_id IS NULL AND target_key IN ('hero','merchandise','translations') AND previous_hash IS NOT NULL AND previous_snapshot IS NOT NULL)
  )
);
-- Upgrade existing installations: allow separately reviewed editorial removal
-- while retaining the same mandatory target/snapshot requirement.
ALTER TABLE public.mcp_content_requests DROP CONSTRAINT IF EXISTS mcp_content_requests_operation_check;
ALTER TABLE public.mcp_content_requests ADD CONSTRAINT mcp_content_requests_operation_check
  CHECK (operation IN ('create','update','delete','config'));
ALTER TABLE public.mcp_content_requests DROP CONSTRAINT IF EXISTS mcp_target_check;
ALTER TABLE public.mcp_content_requests ADD CONSTRAINT mcp_target_check CHECK (
    (operation = 'create' AND target_id IS NULL AND target_key IS NULL AND previous_hash IS NULL AND previous_snapshot IS NULL)
    OR (operation IN ('update','delete') AND target_id IS NOT NULL AND target_key IS NULL AND previous_hash IS NOT NULL AND previous_snapshot IS NOT NULL)
    OR (operation = 'config' AND target_id IS NULL AND target_key IN ('hero','merchandise','translations') AND previous_hash IS NOT NULL AND previous_snapshot IS NOT NULL)
);
CREATE INDEX IF NOT EXISTS mcp_content_requests_queue_idx
  ON public.mcp_content_requests (status, created_at DESC);
ALTER TABLE public.mcp_content_requests ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.mcp_content_requests FROM PUBLIC, anon, authenticated;
GRANT ALL ON public.mcp_content_requests TO service_role;


-- OWASP A01 defense in depth: do not allow external OAuth access tokens to use
-- the existing admin role's broad PostgREST RLS policies directly. OAuth clients
-- have only our dedicated MCP endpoint, which checks the exact client ID + MFA,
-- applies a field allowlist, and queues all writes for separate human approval.
-- Normal Supabase login sessions (without client_id) remain unchanged.
-- This applies to every currently RLS-protected public table, including any
-- future table that has RLS enabled when the schema is next applied.
DO $mcp_oauth_isolation$
DECLARE r record;
BEGIN
  FOR r IN
    SELECT n.nspname AS schema_name, c.relname AS table_name
    FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'public'
      AND c.relkind IN ('r', 'p')
      AND c.relrowsecurity
  LOOP
    IF NOT EXISTS (
      SELECT 1 FROM pg_policies p
      WHERE p.schemaname = r.schema_name
        AND p.tablename = r.table_name
        AND p.policyname = 'Deny direct OAuth client table access'
    ) THEN
      EXECUTE format(
        'CREATE POLICY %I ON %I.%I AS RESTRICTIVE FOR ALL TO authenticated USING ((NULLIF(current_setting(''request.jwt.claims'', true), '''')::jsonb ->> %L) IS NULL) WITH CHECK ((NULLIF(current_setting(''request.jwt.claims'', true), '''')::jsonb ->> %L) IS NULL)',
        'Deny direct OAuth client table access',
        r.schema_name, r.table_name, 'client_id', 'client_id'
      );
    END IF;
  END LOOP;
END;
$mcp_oauth_isolation$;


-- Atomic apply prevents time-of-check/time-of-use races and double approvals.
-- Called exclusively by the server-side service_role after MFA + admin checks.
-- OWASP A01: table, columns and config keys are independently allowlisted.
CREATE OR REPLACE FUNCTION public.mcp_apply_content_request(
  p_request_id uuid, p_reviewer uuid
) RETURNS text
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $mcp_apply$
DECLARE
  proposed public.mcp_content_requests%ROWTYPE;
  field_name text;
  allowed_fields text[];
  columns_list text;
  new_row jsonb;
  old_row jsonb;
  old_value jsonb;
  new_value jsonb;
  result_id uuid;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = p_reviewer AND role = 'admin') THEN
    RAISE EXCEPTION 'Reviewer is not a current administrator';
  END IF;

  SELECT * INTO proposed FROM public.mcp_content_requests
    WHERE id = p_request_id FOR UPDATE;
  IF NOT FOUND OR proposed.status <> 'pending' THEN
    RETURN 'not_pending';
  END IF;
  IF proposed.changes IS NULL OR jsonb_typeof(proposed.changes) <> 'object' THEN
    RAISE EXCEPTION 'Invalid pending proposal';
  END IF;

  IF proposed.operation = 'config' THEN
    IF proposed.collection <> 'site_config'
      OR proposed.target_key NOT IN ('hero', 'merchandise', 'translations') THEN
      RAISE EXCEPTION 'Invalid configuration target';
    END IF;
    SELECT value INTO old_value FROM public.site_config
      WHERE key = proposed.target_key FOR UPDATE;
    IF NOT FOUND THEN old_value := NULL; END IF;
    IF jsonb_build_object('value', old_value) IS DISTINCT FROM proposed.previous_snapshot THEN
      UPDATE public.mcp_content_requests
        SET status='conflict', error='Site copy changed since this proposal',
            reviewed_at=now(), reviewed_by=p_reviewer
        WHERE id=p_request_id;
      RETURN 'conflict';
    END IF;

    IF proposed.target_key = 'hero' THEN
      allowed_fields := ARRAY['headline','tagline','ctaLabel','ctaUrl'];
    ELSIF proposed.target_key = 'merchandise' THEN
      allowed_fields := ARRAY['footerText','footerUrl'];
    ELSE
      allowed_fields := NULL; -- translation keys are validated by the API
    END IF;
    IF allowed_fields IS NOT NULL AND EXISTS (
      SELECT 1 FROM jsonb_object_keys(proposed.changes) key
      WHERE key <> ALL(allowed_fields)
    ) THEN
      RAISE EXCEPTION 'Forbidden config field';
    END IF;
    IF jsonb_typeof(old_value) IS DISTINCT FROM 'object' THEN
      new_value := '{}'::jsonb;
    ELSE
      new_value := old_value;
    END IF;

    IF proposed.target_key = 'translations' THEN
      FOR field_name IN SELECT jsonb_object_keys(proposed.changes) LOOP
        IF field_name IN ('__proto__','prototype','constructor') OR
           jsonb_typeof(proposed.changes -> field_name) <> 'object' THEN
          RAISE EXCEPTION 'Invalid translation patch';
        END IF;
        new_value := jsonb_set(
          new_value, ARRAY[field_name],
          (CASE WHEN jsonb_typeof(new_value -> field_name) = 'object'
             THEN new_value -> field_name ELSE '{}'::jsonb END)
             || (proposed.changes -> field_name), true
        );
      END LOOP;
    ELSE
      new_value := new_value || proposed.changes;
    END IF;
    INSERT INTO public.site_config (key, value, updated_at)
    VALUES (proposed.target_key, new_value, now())
    ON CONFLICT (key) DO UPDATE SET value=excluded.value, updated_at=excluded.updated_at;
  ELSE
    -- No SQL identifier may be accepted without appearing in this registry.
    CASE proposed.collection
      WHEN 'news_posts' THEN allowed_fields := ARRAY['title','slug','excerpt','body','link','cover_storage_path','cover_url','published_at','display_order','active'];
      WHEN 'gigs' THEN allowed_fields := ARRAY['title','event_date','venue','city','country','ticket_url','festival_name','description','gig_type','status','sold_out','supporting_artists','event_links','photo_storage_path','photo_url','active'];
      WHEN 'releases' THEN allowed_fields := ARRAY['title','type','release_date','description','cover_storage_path','cover_url','streaming_links','tracks','custom_links','artists','active','display_order'];
      WHEN 'bio' THEN allowed_fields := ARRAY['content','achievements','collabs'];
      WHEN 'members' THEN allowed_fields := ARRAY['name','role','bio','photo_storage_path','photo_url','display_order','active','membership_status'];
      WHEN 'gallery' THEN allowed_fields := ARRAY['alt','caption','display_order','active'];
      WHEN 'media_downloads' THEN allowed_fields := ARRAY['title','description','category','display_order','active'];
      WHEN 'partners' THEN allowed_fields := ARRAY['name','url','category','description','socials','display_order','active','logo_white'];
      WHEN 'social_links' THEN allowed_fields := ARRAY['platform','url','label','display_order','active'];
      WHEN 'music_highlights' THEN allowed_fields := ARRAY['title','youtube_url','description','display_order','active'];
      WHEN 'merchandise' THEN allowed_fields := ARRAY['title','external_url','display_order','active'];
      WHEN 'products' THEN allowed_fields := ARRAY['title','description','href','display_order','active'];
      WHEN 'soundpacks' THEN allowed_fields := ARRAY['title','description','format_description','license_notes','sample_count','display_order','active'];
      ELSE RAISE EXCEPTION 'Unsupported editorial collection';
    END CASE;
    -- Deliberately destructive operation: only enumerated editorial tables.
    -- Commerce records are excluded because they have order/license relations.
    IF proposed.operation = 'delete' THEN
      IF proposed.collection NOT IN (
        'news_posts','gigs','releases','bio','members','gallery','media_downloads',
        'partners','social_links','music_highlights','merchandise'
      ) THEN
        RAISE EXCEPTION 'Deletion unavailable for this collection';
      END IF;
      IF jsonb_typeof(proposed.changes -> 'reason') IS DISTINCT FROM 'string'
        OR (SELECT count(*) FROM jsonb_object_keys(proposed.changes)) <> 1
        OR char_length(btrim(proposed.changes ->> 'reason')) NOT BETWEEN 5 AND 500
      THEN
        RAISE EXCEPTION 'Invalid deletion reason';
      END IF;
      EXECUTE format('SELECT to_jsonb(t) FROM public.%I t WHERE id = $1 FOR UPDATE', proposed.collection)
        INTO old_row USING proposed.target_id;
      IF old_row IS NULL THEN
        UPDATE public.mcp_content_requests
          SET status='conflict', error='Content no longer exists',
              reviewed_at=now(), reviewed_by=p_reviewer
          WHERE id=p_request_id;
        RETURN 'conflict';
      END IF;
      IF jsonb_typeof(proposed.previous_snapshot) <> 'object'
        OR (proposed.previous_snapshot ->> 'id') IS DISTINCT FROM proposed.target_id::text
      THEN
        RAISE EXCEPTION 'Invalid deletion snapshot';
      END IF;
      FOR field_name IN SELECT unnest(allowed_fields) LOOP
        IF NOT (proposed.previous_snapshot ? field_name)
          OR (old_row -> field_name) IS DISTINCT FROM (proposed.previous_snapshot -> field_name)
        THEN
          UPDATE public.mcp_content_requests
            SET status='conflict', error='Content changed since deletion was proposed',
                reviewed_at=now(), reviewed_by=p_reviewer
            WHERE id=p_request_id;
          RETURN 'conflict';
        END IF;
      END LOOP;
      EXECUTE format('DELETE FROM public.%I WHERE id = $1 RETURNING id', proposed.collection)
        INTO result_id USING proposed.target_id;
      IF result_id IS NULL THEN RAISE EXCEPTION 'Content removal failed'; END IF;
      UPDATE public.mcp_content_requests
        SET status='approved', reviewed_at=now(), reviewed_by=p_reviewer, error=NULL
        WHERE id=p_request_id AND status='pending';
      IF NOT FOUND THEN RAISE EXCEPTION 'Approval status was not updated'; END IF;
      RETURN 'approved';
    END IF;
    IF EXISTS (
      SELECT 1 FROM jsonb_object_keys(proposed.changes) key
      WHERE key <> ALL(allowed_fields)
    ) THEN
      RAISE EXCEPTION 'Forbidden editorial field';
    END IF;
    IF proposed.operation = 'create' THEN
      IF proposed.collection IN ('bio','gallery','media_downloads','soundpacks') THEN
        RAISE EXCEPTION 'Creation disabled for this collection';
      END IF;
      -- No content is created before explicit MFA-backed administrator review.
      -- Once approved, every new editorial item is immediately published.
      -- Override old queued proposals containing active=false as well.
      -- Existing-record updates can still hide content explicitly.
      IF proposed.collection = 'releases' THEN
        new_row := proposed.changes || '{"active":true,"manually_edited":true}'::jsonb;
      ELSE
        new_row := proposed.changes || '{"active":true}'::jsonb;
      END IF;
    ELSIF proposed.operation = 'update' THEN
      new_row := proposed.changes;
      EXECUTE format(
        'SELECT to_jsonb(t) FROM public.%I t WHERE id = $1 FOR UPDATE',
        proposed.collection
      ) INTO old_row USING proposed.target_id;
      IF old_row IS NULL THEN
        UPDATE public.mcp_content_requests
          SET status='conflict', error='Content was deleted',
              reviewed_at=now(), reviewed_by=p_reviewer WHERE id=p_request_id;
        RETURN 'conflict';
      END IF;
      IF jsonb_typeof(proposed.previous_snapshot) <> 'object' THEN
        RAISE EXCEPTION 'Missing previous content snapshot';
      END IF;
      FOR field_name IN SELECT jsonb_object_keys(proposed.previous_snapshot) LOOP
        IF field_name <> 'id' AND field_name <> ALL(allowed_fields) THEN
          RAISE EXCEPTION 'Unexpected snapshot field';
        END IF;
        IF (old_row -> field_name) IS DISTINCT FROM
           (proposed.previous_snapshot -> field_name) THEN
          UPDATE public.mcp_content_requests
            SET status='conflict', error='Content changed since this proposal',
                reviewed_at=now(), reviewed_by=p_reviewer WHERE id=p_request_id;
          RETURN 'conflict';
        END IF;
      END LOOP;
      IF proposed.collection = 'releases' THEN
        new_row := new_row || '{"manually_edited":true}'::jsonb;
      END IF;
    ELSE
      RAISE EXCEPTION 'Invalid editorial operation';
    END IF;

    SELECT string_agg(format('%I', key), ',' ORDER BY key)
      INTO columns_list FROM jsonb_object_keys(new_row) key;
    IF columns_list IS NULL THEN RAISE EXCEPTION 'No editorial fields supplied'; END IF;
    IF proposed.operation = 'create' THEN
      EXECUTE format(
        'INSERT INTO public.%I (%s) SELECT %s FROM jsonb_populate_record(NULL::public.%I, $1) RETURNING id',
        proposed.collection, columns_list, columns_list, proposed.collection
      ) INTO result_id USING new_row;
    ELSE
      EXECUTE format(
        'UPDATE public.%I SET (%s) = (SELECT %s FROM jsonb_populate_record(NULL::public.%I, $1)) WHERE id = $2 RETURNING id',
        proposed.collection, columns_list, columns_list, proposed.collection
      ) INTO result_id USING new_row, proposed.target_id;
    END IF;
    IF result_id IS NULL THEN RAISE EXCEPTION 'Content write did not complete'; END IF;
  END IF;

  UPDATE public.mcp_content_requests
    SET status='approved', reviewed_at=now(), reviewed_by=p_reviewer, error=NULL
    WHERE id=p_request_id AND status='pending';
  IF NOT FOUND THEN RAISE EXCEPTION 'Approval status was not updated'; END IF;
  RETURN 'approved';
END
$mcp_apply$;
REVOKE ALL ON FUNCTION public.mcp_apply_content_request(uuid,uuid)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mcp_apply_content_request(uuid,uuid) TO service_role;


-- Atomic, full-list news sorting. Only the already-authenticated admin server
-- action can call this service-role-only function. Public reads remain unchanged.
CREATE OR REPLACE FUNCTION public.reorder_news_posts(
  p_ids uuid[], p_expected_ids uuid[]
) RETURNS text
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $reorder_news$
DECLARE
  current_ids uuid[];
  requested_count integer;
BEGIN
  requested_count := cardinality(p_ids);
  IF p_ids IS NULL OR p_expected_ids IS NULL
    OR requested_count IS NULL OR requested_count < 1 OR requested_count > 2000
    OR cardinality(p_expected_ids) <> requested_count
    OR array_position(p_ids, NULL) IS NOT NULL
    OR array_position(p_expected_ids, NULL) IS NOT NULL
  THEN
    RAISE EXCEPTION 'Invalid news order';
  END IF;

  IF (SELECT count(DISTINCT item) FROM unnest(p_ids) AS items(item)) <> requested_count
    OR (SELECT count(DISTINCT item) FROM unnest(p_expected_ids) AS items(item)) <> requested_count
  THEN
    RAISE EXCEPTION 'Duplicate news IDs';
  END IF;

  -- Serializes reorder with inserts, deletes and other reorders. Normal
  -- SELECTs on the public website are not blocked by this lock.
  LOCK TABLE public.news_posts IN SHARE ROW EXCLUSIVE MODE;
  SELECT array_agg(id ORDER BY display_order ASC NULLS LAST,
                                 published_at DESC NULLS LAST, id ASC)
    INTO current_ids FROM public.news_posts;

  IF current_ids IS DISTINCT FROM p_expected_ids THEN
    RAISE EXCEPTION 'News order changed. Reload the list and try again.';
  END IF;

  IF NOT (p_ids @> current_ids AND current_ids @> p_ids) THEN
    RAISE EXCEPTION 'News list has changed. Reload the list and try again.';
  END IF;

  UPDATE public.news_posts AS n
     SET display_order = requested.ordinal - 1,
         updated_at = now()
    FROM unnest(p_ids) WITH ORDINALITY AS requested(id, ordinal)
   WHERE n.id = requested.id;

  RETURN 'saved';
END
$reorder_news$;

REVOKE ALL ON FUNCTION public.reorder_news_posts(uuid[],uuid[])
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.reorder_news_posts(uuid[],uuid[]) TO service_role;


-- Production role hardening and targeted foreign-key indexes (2026-10-28).
-- Analytics ingestion and cleanup must use the server's service_role.
-- Public client roles do not need direct read/write of customer analytics.
REVOKE ALL ON TABLE public.analytics_events FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.analytics_events TO service_role;
-- The public product catalogue is read-only. Admin changes require an
-- authenticated admin and the existing RLS policies.
REVOKE INSERT, UPDATE, DELETE ON TABLE public.products FROM PUBLIC, anon;

-- These simple FK indexes are idempotent and contain no personal data themselves.
CREATE INDEX IF NOT EXISTS idx_mcp_content_requests_requested_by_fk ON public.mcp_content_requests (requested_by);
CREATE INDEX IF NOT EXISTS idx_mcp_content_requests_reviewed_by_fk ON public.mcp_content_requests (reviewed_by);
CREATE INDEX IF NOT EXISTS idx_mcp_oauth_clients_created_by_fk ON public.mcp_oauth_clients (created_by);
CREATE INDEX IF NOT EXISTS idx_mcp_oauth_clients_updated_by_fk ON public.mcp_oauth_clients (updated_by);
CREATE INDEX IF NOT EXISTS idx_mcp_oauth_mfa_grants_client_id_fk ON public.mcp_oauth_mfa_grants (client_id);
CREATE INDEX IF NOT EXISTS idx_plugin_admin_audit_actor_fk ON public.plugin_admin_audit (actor);
CREATE INDEX IF NOT EXISTS idx_plugin_admin_audit_product_id_fk ON public.plugin_admin_audit (product_id);
CREATE INDEX IF NOT EXISTS idx_plugin_download_events_artifact_id_fk ON public.plugin_download_events (artifact_id);
CREATE INDEX IF NOT EXISTS idx_plugin_download_events_release_id_fk ON public.plugin_download_events (release_id);
CREATE INDEX IF NOT EXISTS idx_plugin_download_events_product_id_fk ON public.plugin_download_events (product_id);
CREATE INDEX IF NOT EXISTS idx_plugin_licenses_created_by_fk ON public.plugin_licenses (created_by);
CREATE INDEX IF NOT EXISTS idx_plugin_orders_license_id_fk ON public.plugin_orders (license_id);
CREATE INDEX IF NOT EXISTS idx_plugin_orders_user_id_fk ON public.plugin_orders (user_id);
CREATE INDEX IF NOT EXISTS idx_plugin_releases_published_by_fk ON public.plugin_releases (published_by);
CREATE INDEX IF NOT EXISTS idx_privacy_requests_completed_by_fk ON public.privacy_requests (completed_by);
CREATE INDEX IF NOT EXISTS idx_privacy_requests_identity_verified_by_fk ON public.privacy_requests (identity_verified_by);
CREATE INDEX IF NOT EXISTS idx_sync_jobs_created_by_fk ON public.sync_jobs (created_by);


-- ============================================================
-- Billing domain: invoices for services sold by the actual seller.
-- Stripe Managed Payments / merchant-of-record sales remain external.
-- Changes are create-only/idempotent; no destructive migration.
-- ============================================================
CREATE TABLE IF NOT EXISTS public.billing_settings (
  id integer PRIMARY KEY DEFAULT 1 CHECK (id=1),
  seller_name text NOT NULL DEFAULT '',
  seller_street text NOT NULL DEFAULT '',
  seller_postal_code text NOT NULL DEFAULT '',
  seller_city text NOT NULL DEFAULT '',
  seller_country text NOT NULL DEFAULT 'DE',
  seller_tax_id text NOT NULL DEFAULT '',
  seller_email text NOT NULL DEFAULT '',
  seller_phone text NOT NULL DEFAULT '',
  seller_contact_name text NOT NULL DEFAULT '',
  seller_iban text NOT NULL DEFAULT '',
  seller_bic text NOT NULL DEFAULT '',
  tax_mode text NOT NULL DEFAULT 'unverified' CHECK (tax_mode IN ('unverified','small_business','vat_registered')),
  number_prefix text NOT NULL DEFAULT 'RE' CHECK (number_prefix ~ '^[A-Z]{2,8}$'),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.billing_customers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL CHECK (length(trim(name)) > 0),
  email text,
  street text NOT NULL DEFAULT '',
  postal_code text NOT NULL DEFAULT '',
  city text NOT NULL DEFAULT '',
  country text NOT NULL DEFAULT 'DE',
  vat_id text,
  buyer_reference text NOT NULL DEFAULT '',
  contact_name text,
  notes text,
  archived boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.billing_customers ADD COLUMN IF NOT EXISTS buyer_reference text NOT NULL DEFAULT '';
ALTER TABLE public.billing_settings ADD COLUMN IF NOT EXISTS seller_phone text NOT NULL DEFAULT '';
ALTER TABLE public.billing_settings ADD COLUMN IF NOT EXISTS seller_contact_name text NOT NULL DEFAULT '';
CREATE INDEX IF NOT EXISTS billing_customers_name_idx ON public.billing_customers (name);
CREATE TABLE IF NOT EXISTS public.billing_sequences (
  issue_year integer PRIMARY KEY CHECK (issue_year BETWEEN 2000 AND 2200),
  next_value bigint NOT NULL DEFAULT 1 CHECK (next_value BETWEEN 1 AND 1000000),
  confirmed boolean NOT NULL DEFAULT false
);
ALTER TABLE public.billing_sequences ADD COLUMN IF NOT EXISTS confirmed boolean NOT NULL DEFAULT false;
CREATE TABLE IF NOT EXISTS public.billing_invoices (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id uuid REFERENCES public.billing_customers(id) ON DELETE RESTRICT,
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','preparing','issued')),
  number text UNIQUE,
  issue_date date NOT NULL DEFAULT CURRENT_DATE,
  service_date date NOT NULL DEFAULT CURRENT_DATE,
  due_date date NOT NULL DEFAULT (CURRENT_DATE + 14),
  currency text NOT NULL DEFAULT 'EUR' CHECK (currency='EUR'),
  seller jsonb NOT NULL DEFAULT '{}'::jsonb,
  recipient jsonb NOT NULL DEFAULT '{}'::jsonb,
  lines jsonb NOT NULL DEFAULT '[]'::jsonb CHECK (jsonb_typeof(lines)='array'),
  tax_mode text NOT NULL DEFAULT 'unverified' CHECK (tax_mode IN ('unverified','small_business','vat_registered')),
  e_invoice_profile text NOT NULL DEFAULT 'none' CHECK (e_invoice_profile IN ('none','xrechnung')),
  buyer_reference text NOT NULL DEFAULT '',
  subtotal_cents bigint NOT NULL DEFAULT 0 CHECK (subtotal_cents >= 0),
  tax_cents bigint NOT NULL DEFAULT 0 CHECK (tax_cents >= 0),
  total_cents bigint NOT NULL DEFAULT 0 CHECK (total_cents >= 0),
  note text NOT NULL DEFAULT '',
  created_by uuid,
  issued_at timestamptz,
  pdf_object_key text,
  fodt_object_key text,
  xrechnung_object_key text,
  document_sha256 jsonb NOT NULL DEFAULT '{}'::jsonb,
  document_error_at timestamptz,
  revision integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT billing_invoice_xrechnung_archive CHECK (status <> 'issued' OR e_invoice_profile <> 'xrechnung' OR xrechnung_object_key IS NOT NULL),
  CONSTRAINT billing_invoice_state CHECK (
    (status='draft' AND number IS NULL AND issued_at IS NULL)
    OR (status='preparing' AND number IS NOT NULL AND issued_at IS NULL)
    OR (status='issued' AND number IS NOT NULL AND issued_at IS NOT NULL
       AND pdf_object_key IS NOT NULL AND fodt_object_key IS NOT NULL)
  )
);
ALTER TABLE public.billing_invoices ADD COLUMN IF NOT EXISTS e_invoice_profile text NOT NULL DEFAULT 'none';
ALTER TABLE public.billing_invoices ADD COLUMN IF NOT EXISTS buyer_reference text NOT NULL DEFAULT '';
ALTER TABLE public.billing_invoices ADD COLUMN IF NOT EXISTS xrechnung_object_key text;
CREATE INDEX IF NOT EXISTS billing_invoices_search_idx ON public.billing_invoices (created_at DESC);
CREATE INDEX IF NOT EXISTS billing_invoices_customer_idx ON public.billing_invoices (customer_id, created_at DESC);
CREATE TABLE IF NOT EXISTS public.billing_payments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  idempotency_key uuid NOT NULL DEFAULT gen_random_uuid(),
  invoice_id uuid NOT NULL REFERENCES public.billing_invoices(id) ON DELETE RESTRICT,
  amount_cents bigint NOT NULL CHECK (amount_cents > 0),
  paid_on date NOT NULL,
  reference text NOT NULL DEFAULT '',
  created_by uuid,
  created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.billing_payments ADD COLUMN IF NOT EXISTS idempotency_key uuid NOT NULL DEFAULT gen_random_uuid();
CREATE UNIQUE INDEX IF NOT EXISTS billing_payments_idempotency_idx ON public.billing_payments(idempotency_key);
CREATE INDEX IF NOT EXISTS billing_payments_invoice_idx ON public.billing_payments (invoice_id);
CREATE TABLE IF NOT EXISTS public.billing_events (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  invoice_id uuid REFERENCES public.billing_invoices(id) ON DELETE RESTRICT,
  customer_id uuid REFERENCES public.billing_customers(id) ON DELETE RESTRICT,
  actor_id uuid,
  operation text NOT NULL,
  details jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS billing_events_invoice_idx ON public.billing_events (invoice_id, created_at DESC);

-- Never mutate any committed document/amount after issuance, including via service role.
CREATE OR REPLACE FUNCTION public.billing_protect_issued() RETURNS trigger
LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
BEGIN
  IF OLD.status = 'issued' AND NEW IS DISTINCT FROM OLD THEN
    RAISE EXCEPTION 'An issued invoice is immutable; create a correction document';
  END IF;
  IF OLD.status = 'preparing' AND (
    NEW.customer_id IS DISTINCT FROM OLD.customer_id OR NEW.issue_date IS DISTINCT FROM OLD.issue_date
    OR NEW.service_date IS DISTINCT FROM OLD.service_date OR NEW.due_date IS DISTINCT FROM OLD.due_date
    OR NEW.lines IS DISTINCT FROM OLD.lines OR NEW.seller IS DISTINCT FROM OLD.seller
    OR NEW.recipient IS DISTINCT FROM OLD.recipient OR NEW.note IS DISTINCT FROM OLD.note
    OR NEW.tax_mode IS DISTINCT FROM OLD.tax_mode OR NEW.e_invoice_profile IS DISTINCT FROM OLD.e_invoice_profile
    OR NEW.buyer_reference IS DISTINCT FROM OLD.buyer_reference OR NEW.total_cents IS DISTINCT FROM OLD.total_cents
    OR NEW.subtotal_cents IS DISTINCT FROM OLD.subtotal_cents OR NEW.tax_cents IS DISTINCT FROM OLD.tax_cents
    OR NEW.number IS DISTINCT FROM OLD.number
  ) THEN
    RAISE EXCEPTION 'Preparing invoice content is frozen';
  END IF;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS billing_protect_issued_trigger ON public.billing_invoices;
CREATE TRIGGER billing_protect_issued_trigger BEFORE UPDATE ON public.billing_invoices
FOR EACH ROW EXECUTE FUNCTION public.billing_protect_issued();

CREATE OR REPLACE FUNCTION public.billing_prepare_issue(p_id uuid, p_actor uuid)
RETURNS public.billing_invoices LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE
  v public.billing_invoices%ROWTYPE;
  conf public.billing_settings%ROWTYPE;
  counter bigint;
  v_issue_year integer;
  v_confirmed boolean;
BEGIN
  SELECT * INTO v FROM public.billing_invoices WHERE id=p_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Invoice not found'; END IF;
  IF v.status IN ('preparing','issued') THEN RETURN v; END IF;
  IF v.status <> 'draft' THEN RAISE EXCEPTION 'Only a draft can be issued'; END IF;
  SELECT * INTO conf FROM public.billing_settings WHERE id=1;
  IF NOT FOUND OR conf.tax_mode='unverified' OR
     trim(conf.seller_name)='' OR trim(conf.seller_street)='' OR
     trim(conf.seller_postal_code)='' OR trim(conf.seller_city)='' OR
     trim(conf.seller_tax_id)='' THEN
    RAISE EXCEPTION 'Seller identity, address, tax identifier and tax mode must be configured';
  END IF;
  IF v.tax_mode <> conf.tax_mode THEN RAISE EXCEPTION 'Tax setting changed; review the draft'; END IF;
  -- The legal seller identity cannot silently change between preview and issuance.
  IF v.seller IS DISTINCT FROM jsonb_build_object(
      'name',conf.seller_name,'street',conf.seller_street,
      'postal_code',conf.seller_postal_code,'city',conf.seller_city,
      'country',conf.seller_country,'tax_id',conf.seller_tax_id,
      'email',conf.seller_email,'phone',conf.seller_phone,'contact_name',conf.seller_contact_name,
      'iban',conf.seller_iban,'bic',conf.seller_bic
  ) THEN
    RAISE EXCEPTION 'Seller details changed; save and review the draft again';
  END IF;
  IF v.total_cents<=0 OR jsonb_array_length(v.lines)=0 THEN
    RAISE EXCEPTION 'Cannot issue an empty invoice';
  END IF;
  IF nullif(trim(v.recipient->>'name'),'') IS NULL OR
     nullif(trim(v.recipient->>'street'),'') IS NULL OR
     nullif(trim(v.recipient->>'postal_code'),'') IS NULL OR
     nullif(trim(v.recipient->>'city'),'') IS NULL THEN
    RAISE EXCEPTION 'Recipient billing address is incomplete';
  END IF;
  v_issue_year := EXTRACT(YEAR FROM v.issue_date)::integer;
  INSERT INTO public.billing_sequences(issue_year,next_value)
    VALUES(v_issue_year,1) ON CONFLICT(issue_year) DO NOTHING;
  SELECT confirmed INTO v_confirmed FROM public.billing_sequences
    WHERE issue_year=v_issue_year FOR UPDATE;
  IF NOT COALESCE(v_confirmed,false) THEN
    RAISE EXCEPTION 'Confirm the invoice number series and prior external invoices before issuance';
  END IF;
  UPDATE public.billing_sequences SET next_value=next_value+1
    WHERE billing_sequences.issue_year=v_issue_year AND next_value<1000000
    RETURNING next_value-1 INTO counter;
  IF counter IS NULL THEN RAISE EXCEPTION 'Invoice number sequence exhausted'; END IF;
  UPDATE public.billing_invoices SET
    status='preparing',
    number=conf.number_prefix||'-'||v_issue_year||'-'||lpad(counter::text,6,'0'),
    revision=revision+1, updated_at=now()
    WHERE id=p_id RETURNING * INTO v;
  INSERT INTO public.billing_events(invoice_id,actor_id,operation,details)
    VALUES(p_id,p_actor,'invoice_number_reserved',jsonb_build_object('number',v.number));
  RETURN v;
END $$;

DROP FUNCTION IF EXISTS public.billing_finalize_issue(uuid,uuid,text,text,jsonb);
CREATE OR REPLACE FUNCTION public.billing_finalize_issue(
  p_id uuid, p_actor uuid, p_pdf_key text, p_fodt_key text, p_hashes jsonb,
  p_xrechnung_key text DEFAULT NULL
) RETURNS public.billing_invoices LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE v public.billing_invoices%ROWTYPE;
BEGIN
  SELECT * INTO v FROM public.billing_invoices WHERE id=p_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Invoice not found'; END IF;
  IF v.status='issued' THEN
    IF v.pdf_object_key=p_pdf_key AND v.fodt_object_key=p_fodt_key
       AND v.xrechnung_object_key IS NOT DISTINCT FROM p_xrechnung_key
       AND v.document_sha256=p_hashes THEN
      RETURN v;
    END IF;
    RAISE EXCEPTION 'Issued document archive cannot be modified';
  END IF;
  IF v.status<>'preparing' THEN RAISE EXCEPTION 'Invoice not preparing'; END IF;
  IF p_pdf_key IS DISTINCT FROM ('billing/'||p_id||'/'||v.number||'.pdf') OR
     p_fodt_key IS DISTINCT FROM ('billing/'||p_id||'/'||v.number||'.fodt') THEN
    RAISE EXCEPTION 'Unexpected document key';
  END IF;
  IF jsonb_typeof(p_hashes) IS DISTINCT FROM 'object'
     OR NOT COALESCE((p_hashes->>'pdf') ~ '^[0-9a-f]{64}$',false)
     OR NOT COALESCE((p_hashes->>'fodt') ~ '^[0-9a-f]{64}$',false)
     OR NOT COALESCE((p_hashes->>'odt') ~ '^[0-9a-f]{64}$',false) THEN
    RAISE EXCEPTION 'PDF, FODT and ODT SHA-256 checksums are required';
  END IF;
  IF v.e_invoice_profile='xrechnung' THEN
    IF p_xrechnung_key IS DISTINCT FROM ('billing/'||p_id||'/'||v.number||'.xml')
       OR NOT COALESCE((p_hashes->>'xrechnung') ~ '^[0-9a-f]{64}$',false) THEN
      RAISE EXCEPTION 'Validated XRechnung XML archive and checksum are required';
    END IF;
  ELSIF p_xrechnung_key IS NOT NULL OR p_hashes ? 'xrechnung' THEN
    RAISE EXCEPTION 'Unexpected electronic invoice for standard document';
  END IF;
  UPDATE public.billing_invoices SET status='issued',issued_at=now(),
    pdf_object_key=p_pdf_key,fodt_object_key=p_fodt_key,
    xrechnung_object_key=p_xrechnung_key,
    document_sha256=p_hashes,document_error_at=NULL,updated_at=now()
    WHERE id=p_id RETURNING * INTO v;
  INSERT INTO public.billing_events(invoice_id,actor_id,operation,details)
    VALUES(p_id,p_actor,'invoice_issued',jsonb_build_object('number',v.number,'hashes',p_hashes));
  RETURN v;
END $$;

DROP FUNCTION IF EXISTS public.billing_record_payment(uuid,uuid,bigint,date,text);
CREATE OR REPLACE FUNCTION public.billing_record_payment(
  p_id uuid, p_actor uuid, p_amount bigint, p_paid_on date, p_reference text,
  p_idempotency_key uuid
) RETURNS public.billing_payments LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE v public.billing_invoices%ROWTYPE;
  outstanding bigint; result public.billing_payments%ROWTYPE;
BEGIN
  IF p_idempotency_key IS NULL THEN RAISE EXCEPTION 'Payment request ID required'; END IF;
  SELECT * INTO v FROM public.billing_invoices WHERE id=p_id FOR UPDATE;
  IF NOT FOUND OR v.status<>'issued' THEN RAISE EXCEPTION 'Invoice must be issued'; END IF;
  SELECT * INTO result FROM public.billing_payments WHERE idempotency_key=p_idempotency_key;
  IF FOUND THEN
    IF result.invoice_id=p_id AND result.amount_cents=p_amount
       AND result.paid_on=p_paid_on AND result.reference=left(coalesce(p_reference,''),240) THEN
      RETURN result;
    END IF;
    RAISE EXCEPTION 'Payment request ID already used for another operation';
  END IF;
  SELECT v.total_cents-COALESCE(SUM(amount_cents),0) INTO outstanding
    FROM public.billing_payments WHERE invoice_id=p_id;
  IF p_amount<=0 OR p_amount>outstanding THEN RAISE EXCEPTION 'Invalid payment amount'; END IF;
  INSERT INTO public.billing_payments(invoice_id,amount_cents,paid_on,reference,created_by,idempotency_key)
    VALUES(p_id,p_amount,p_paid_on,left(coalesce(p_reference,''),240),p_actor,p_idempotency_key)
    RETURNING * INTO result;
  INSERT INTO public.billing_events(invoice_id,actor_id,operation,details)
    VALUES(p_id,p_actor,'payment_recorded',jsonb_build_object(
      'payment_id',result.id,'amount_cents',p_amount,'idempotency_key',p_idempotency_key));
  RETURN result;
END $$;

ALTER TABLE public.billing_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.billing_customers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.billing_sequences ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.billing_invoices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.billing_payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.billing_events ENABLE ROW LEVEL SECURITY;
-- No authenticated/anon policies: all data access is through the authenticated server domain.
REVOKE ALL ON FUNCTION public.billing_prepare_issue(uuid,uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.billing_finalize_issue(uuid,uuid,text,text,jsonb,text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.billing_record_payment(uuid,uuid,bigint,date,text,uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.billing_prepare_issue(uuid,uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.billing_finalize_issue(uuid,uuid,text,text,jsonb,text) TO service_role;
GRANT EXECUTE ON FUNCTION public.billing_record_payment(uuid,uuid,bigint,date,text,uuid) TO service_role;


-- MCP financial requests are separate from editorial approval requests.
CREATE TABLE IF NOT EXISTS public.billing_mcp_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  operation text NOT NULL CHECK (operation IN ('issue_invoice','record_payment')),
  invoice_id uuid NOT NULL REFERENCES public.billing_invoices(id) ON DELETE RESTRICT,
  payload jsonb NOT NULL DEFAULT '{}'::jsonb,
  requested_by uuid NOT NULL,
  client_id text NOT NULL,
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','processing','approved','rejected')),
  reviewed_by uuid,
  reviewed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS billing_mcp_review_idx ON public.billing_mcp_requests (status,created_at DESC);
ALTER TABLE public.billing_mcp_requests ENABLE ROW LEVEL SECURITY;
-- Payment and request approval must be committed in ONE PostgreSQL transaction.
CREATE OR REPLACE FUNCTION public.billing_approve_mcp_payment(
  p_request_id uuid, p_actor uuid
) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE req public.billing_mcp_requests%ROWTYPE;
  inv public.billing_invoices%ROWTYPE;
  amount bigint; paid_on date; paid bigint; payment_id uuid;
BEGIN
  SELECT * INTO req FROM public.billing_mcp_requests WHERE id=p_request_id FOR UPDATE;
  IF NOT FOUND OR req.status<>'pending' OR req.operation<>'record_payment' THEN
    RAISE EXCEPTION 'Payment review request unavailable';
  END IF;
  amount := (req.payload->>'amount_cents')::bigint;
  paid_on := (req.payload->>'paid_on')::date;
  SELECT * INTO inv FROM public.billing_invoices WHERE id=req.invoice_id FOR UPDATE;
  IF NOT FOUND OR inv.status<>'issued' THEN RAISE EXCEPTION 'Invoice not issued'; END IF;
  SELECT COALESCE(SUM(amount_cents),0) INTO paid FROM public.billing_payments WHERE invoice_id=inv.id;
  IF amount<=0 OR amount>inv.total_cents-paid THEN RAISE EXCEPTION 'Payment exceeds open balance'; END IF;
  INSERT INTO public.billing_payments(invoice_id,amount_cents,paid_on,reference,created_by)
    VALUES(inv.id,amount,paid_on,left(coalesce(req.payload->>'reference',''),240),p_actor)
    RETURNING id INTO payment_id;
  UPDATE public.billing_mcp_requests SET status='approved',reviewed_by=p_actor,reviewed_at=now() WHERE id=req.id;
  INSERT INTO public.billing_events(invoice_id,actor_id,operation,details)
    VALUES(inv.id,p_actor,'mcp_payment_approved',jsonb_build_object('payment_id',payment_id,'request_id',p_request_id));
  RETURN payment_id;
END $$;
REVOKE ALL ON FUNCTION public.billing_approve_mcp_payment(uuid,uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.billing_approve_mcp_payment(uuid,uuid) TO service_role;


-- One-time sequence alignment for pre-existing externally numbered invoices.
-- Refuses changes as soon as this module has reserved a number in that year.
CREATE OR REPLACE FUNCTION public.billing_seed_sequence(
  p_year integer, p_next bigint, p_actor uuid
) RETURNS bigint LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE current_value bigint; was_confirmed boolean;
BEGIN
  IF p_year<2000 OR p_year>2200 OR p_next<1 OR p_next>999999 THEN
    RAISE EXCEPTION 'Invalid invoice sequence seed';
  END IF;
  INSERT INTO public.billing_sequences(issue_year,next_value)
    VALUES(p_year,1) ON CONFLICT(issue_year) DO NOTHING;
  SELECT next_value,confirmed INTO current_value,was_confirmed FROM public.billing_sequences
    WHERE issue_year=p_year FOR UPDATE;
  IF was_confirmed THEN
    IF current_value=p_next THEN RETURN p_next; END IF;
    RAISE EXCEPTION 'Number series already confirmed; it cannot be reset';
  END IF;
  IF EXISTS(SELECT 1 FROM public.billing_invoices
      WHERE issue_date>=make_date(p_year,1,1)
        AND issue_date<make_date(p_year+1,1,1) AND number IS NOT NULL) THEN
    RAISE EXCEPTION 'This invoice year has already been used; sequence cannot be changed';
  END IF;
  UPDATE public.billing_sequences SET next_value=p_next,confirmed=true WHERE issue_year=p_year;
  INSERT INTO public.billing_events(actor_id,operation,details)
    VALUES(p_actor,'invoice_sequence_seeded',jsonb_build_object('year',p_year,'previous',current_value,'next',p_next));
  RETURN p_next;
END $$;
REVOKE ALL ON FUNCTION public.billing_seed_sequence(integer,bigint,uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.billing_seed_sequence(integer,bigint,uuid) TO service_role;


-- Durable append-only financial records. Corrections must be new linked events.
CREATE OR REPLACE FUNCTION public.billing_prevent_destructive_changes() RETURNS trigger
LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
BEGIN
  IF TG_TABLE_NAME='billing_invoices' THEN
    IF TG_OP='DELETE' AND OLD.status='draft' THEN
      RETURN OLD;
    END IF;
  END IF;
  RAISE EXCEPTION 'Financial records are append-only; use a formally linked correction';
END $$;
DROP TRIGGER IF EXISTS billing_invoice_prevent_delete ON public.billing_invoices;
CREATE TRIGGER billing_invoice_prevent_delete BEFORE DELETE ON public.billing_invoices
FOR EACH ROW EXECUTE FUNCTION public.billing_prevent_destructive_changes();
DROP TRIGGER IF EXISTS billing_payment_prevent_changes ON public.billing_payments;
CREATE TRIGGER billing_payment_prevent_changes BEFORE UPDATE OR DELETE ON public.billing_payments
FOR EACH ROW EXECUTE FUNCTION public.billing_prevent_destructive_changes();
DROP TRIGGER IF EXISTS billing_events_prevent_changes ON public.billing_events;
CREATE TRIGGER billing_events_prevent_changes BEFORE UPDATE OR DELETE ON public.billing_events
FOR EACH ROW EXECUTE FUNCTION public.billing_prevent_destructive_changes();


-- Actor-preserving audit for edits before an invoice is issued.
ALTER TABLE public.billing_settings ADD COLUMN IF NOT EXISTS updated_by uuid;
ALTER TABLE public.billing_customers ADD COLUMN IF NOT EXISTS created_by uuid;
ALTER TABLE public.billing_customers ADD COLUMN IF NOT EXISTS updated_by uuid;
ALTER TABLE public.billing_invoices ADD COLUMN IF NOT EXISTS updated_by uuid;

CREATE OR REPLACE FUNCTION public.billing_audit_edits() RETURNS trigger
LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
BEGIN
  IF TG_TABLE_NAME='billing_customers' THEN
    INSERT INTO public.billing_events(customer_id,actor_id,operation)
    VALUES (NEW.id,NEW.updated_by,CASE WHEN TG_OP='INSERT' THEN 'customer_created' ELSE 'customer_updated' END);
  ELSIF TG_TABLE_NAME='billing_invoices' THEN
    IF NEW.status='draft' THEN
      INSERT INTO public.billing_events(invoice_id,actor_id,operation)
      VALUES (NEW.id,NEW.updated_by,CASE WHEN TG_OP='INSERT' THEN 'draft_created' ELSE 'draft_updated' END);
    END IF;
  ELSIF TG_TABLE_NAME='billing_settings' THEN
    INSERT INTO public.billing_events(actor_id,operation,details)
    VALUES (NEW.updated_by,'seller_settings_updated',jsonb_build_object('tax_mode',NEW.tax_mode));
  END IF;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS billing_customer_audit ON public.billing_customers;
CREATE TRIGGER billing_customer_audit AFTER INSERT OR UPDATE ON public.billing_customers
FOR EACH ROW EXECUTE FUNCTION public.billing_audit_edits();
DROP TRIGGER IF EXISTS billing_draft_audit ON public.billing_invoices;
CREATE TRIGGER billing_draft_audit AFTER INSERT OR UPDATE ON public.billing_invoices
FOR EACH ROW EXECUTE FUNCTION public.billing_audit_edits();
DROP TRIGGER IF EXISTS billing_settings_audit ON public.billing_settings;
CREATE TRIGGER billing_settings_audit AFTER INSERT OR UPDATE ON public.billing_settings
FOR EACH ROW EXECUTE FUNCTION public.billing_audit_edits();


-- Permission-safe, aggregated payment totals for paginated invoice overviews.
CREATE OR REPLACE VIEW public.billing_invoice_balances
WITH (security_invoker = true) AS
SELECT invoice_id, SUM(amount_cents)::bigint AS paid_cents
FROM public.billing_payments
GROUP BY invoice_id;
REVOKE ALL ON public.billing_invoice_balances FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.billing_invoice_balances TO service_role;


-- Billing explicit role lockdown. This matches the independent migration.
REVOKE ALL PRIVILEGES ON TABLE
  public.billing_settings,
  public.billing_customers,
  public.billing_sequences,
  public.billing_invoices,
  public.billing_payments,
  public.billing_events,
  public.billing_mcp_requests
FROM PUBLIC, anon, authenticated;

GRANT ALL PRIVILEGES ON TABLE
  public.billing_settings,
  public.billing_customers,
  public.billing_sequences,
  public.billing_invoices,
  public.billing_payments,
  public.billing_events,
  public.billing_mcp_requests
TO service_role;

REVOKE ALL PRIVILEGES ON TABLE public.billing_invoice_balances
FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.billing_invoice_balances TO service_role;


-- Contact sender blocks: independent of the word filter, server-side only.
CREATE TABLE IF NOT EXISTS public.contact_sender_blocks (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  kind text NOT NULL CHECK (kind IN ('email', 'domain')),
  value text NOT NULL CHECK (length(value) BETWEEN 1 AND 254 AND value = lower(btrim(value))),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (kind, value),
  CHECK ((kind = 'email' AND value ~ '^[^@[:space:]]+@[^@[:space:]]+$')
    OR (kind = 'domain' AND value ~ '^[^@[:space:]]+$'))
);
ALTER TABLE public.contact_sender_blocks ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.contact_sender_blocks FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, DELETE ON TABLE public.contact_sender_blocks TO service_role;

-- A mutation and its audit event commit together. Only the server service role
-- can invoke this function; the route independently requires admin MFA.
CREATE OR REPLACE FUNCTION public.set_contact_sender_block(
  p_actor uuid, p_kind text, p_id uuid, p_blocked boolean
) RETURNS void LANGUAGE plpgsql SECURITY INVOKER SET search_path = '' AS $$
DECLARE
  v_email text;
  v_value text;
  v_rule uuid;
BEGIN
  IF p_actor IS NULL OR p_kind IS NULL OR p_kind NOT IN ('email', 'domain')
    OR p_id IS NULL OR p_blocked IS NULL THEN
    RAISE EXCEPTION 'Invalid sender block';
  END IF;
  IF p_blocked THEN
    SELECT lower(btrim(email)) INTO v_email FROM public.plugin_contact_requests WHERE id = p_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Contact request not found'; END IF;
    v_value := CASE WHEN p_kind = 'email' THEN v_email ELSE split_part(v_email, '@', 2) END;
    INSERT INTO public.contact_sender_blocks (kind, value) VALUES (p_kind, v_value)
      ON CONFLICT (kind, value) DO NOTHING RETURNING id INTO v_rule;
  ELSE
    DELETE FROM public.contact_sender_blocks WHERE id = p_id AND kind = p_kind RETURNING id INTO v_rule;
  END IF;
  IF v_rule IS NOT NULL THEN
    INSERT INTO public.plugin_admin_audit (actor, action, target, detail)
      VALUES (p_actor, CASE WHEN p_blocked THEN 'contact.sender_block' ELSE 'contact.sender_unblock' END,
        v_rule::text, jsonb_build_object('kind', p_kind));
  END IF;
END;
$$;
REVOKE ALL ON FUNCTION public.set_contact_sender_block(uuid, text, uuid, boolean) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.set_contact_sender_block(uuid, text, uuid, boolean) TO service_role;
),
  device_key text CHECK (device_key IS NULL OR device_key ~ '^[0-9a-f]{64}

CREATE TABLE IF NOT EXISTS public.plugin_releases (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  product_id uuid NOT NULL REFERENCES public.products(id) ON DELETE RESTRICT,
  version text NOT NULL CHECK (version ~ '^[0-9]+\.[0-9]+\.[0-9]+([-.][0-9A-Za-z.-]+)?$'),
  channel text NOT NULL DEFAULT 'stable' CHECK (channel IN ('stable', 'beta', 'alpha')),
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'validated', 'published', 'withdrawn')),
  title text,
  changelog text,
  release_notes text,
  git_commit_sha text CHECK (git_commit_sha IS NULL OR git_commit_sha ~ '^[a-f0-9]{7,64}$'),
  created_at timestamptz NOT NULL DEFAULT now(),
  validated_at timestamptz,
  published_at timestamptz,
  published_by uuid REFERENCES auth.users(id),
  withdrawn_at timestamptz
);

CREATE TABLE IF NOT EXISTS public.plugin_release_artifacts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  release_id uuid NOT NULL REFERENCES public.plugin_releases(id) ON DELETE RESTRICT,
  platform text NOT NULL CHECK (platform IN ('windows-x64', 'macos-arm64', 'macos-x64', 'linux-x64')),
  architecture text NOT NULL CHECK (architecture IN ('x64', 'arm64')),
  package_type text NOT NULL CHECK (package_type IN ('installer', 'vst3', 'au', 'standalone', 'bundle')),
  filename text NOT NULL CHECK (length(filename) BETWEEN 1 AND 255 AND position('/' in filename) = 0),
  storage_key text NOT NULL CHECK (storage_key LIKE 'releases/%' AND position('..' in storage_key) = 0),
  filesize_bytes bigint NOT NULL CHECK (filesize_bytes > 0),
  sha256 text NOT NULL CHECK (sha256 ~ '^[a-f0-9]{64}$'),
  signing_status text NOT NULL DEFAULT 'unsigned' CHECK (signing_status IN ('unsigned', 'signed', 'notarized')),
  validation_status text NOT NULL DEFAULT 'pending' CHECK (validation_status IN ('pending', 'validated', 'failed')),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (release_id, platform, package_type)
);

-- Anonymous download statistics: no account, licence or buyer reference.
CREATE TABLE IF NOT EXISTS public.plugin_download_events (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  product_id uuid NOT NULL REFERENCES public.products(id) ON DELETE RESTRICT,
  release_id uuid NOT NULL REFERENCES public.plugin_releases(id) ON DELETE RESTRICT,
  artifact_id uuid REFERENCES public.plugin_release_artifacts(id) ON DELETE SET NULL,
  platform text NOT NULL,
  channel text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Administrative mutations: who changed which record. No secrets, keys or hashes.
CREATE TABLE IF NOT EXISTS public.plugin_admin_audit (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  product_id uuid REFERENCES public.products(id) ON DELETE SET NULL,
  actor uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  action text NOT NULL,
  target text,
  detail jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Service-role-only product secrets. Kept out of public.products so the
-- Data API can never expose signing material or Stripe price IDs.
CREATE TABLE IF NOT EXISTS public.plugin_product_secrets (
  product_id uuid PRIMARY KEY REFERENCES public.products(id) ON DELETE CASCADE,
  stripe_price_id text,
  signing_key_cipher text,
  signing_public_key_hex text,
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- Backfill product ownership on pre-existing NEUROKORE rows.
DO $$
DECLARE
  nk uuid;
BEGIN
  SELECT id INTO nk FROM public.products WHERE slug = 'neurokore';

  ALTER TABLE public.plugin_licenses ADD COLUMN IF NOT EXISTS product_id uuid REFERENCES public.products(id);
  ALTER TABLE public.plugin_licenses ADD COLUMN IF NOT EXISTS license_format text DEFAULT 'v3';
  UPDATE public.plugin_licenses SET product_id = nk WHERE product_id IS NULL;
  ALTER TABLE public.plugin_licenses ALTER COLUMN product_id SET NOT NULL;
  UPDATE public.plugin_licenses SET license_format = 'v2' WHERE product_id = nk AND license_format = 'v3';

  ALTER TABLE public.plugin_orders ADD COLUMN IF NOT EXISTS product_id uuid REFERENCES public.products(id);
  UPDATE public.plugin_orders SET product_id = nk WHERE product_id IS NULL;
  ALTER TABLE public.plugin_orders ALTER COLUMN product_id SET NOT NULL;

  ALTER TABLE public.plugin_releases ADD COLUMN IF NOT EXISTS product_id uuid REFERENCES public.products(id);
  UPDATE public.plugin_releases SET product_id = nk WHERE product_id IS NULL;
  ALTER TABLE public.plugin_releases ALTER COLUMN product_id SET NOT NULL;

  ALTER TABLE public.plugin_download_events ADD COLUMN IF NOT EXISTS product_id uuid REFERENCES public.products(id);
  UPDATE public.plugin_download_events e SET product_id = r.product_id
    FROM public.plugin_releases r WHERE e.release_id = r.id AND e.product_id IS NULL;
  ALTER TABLE public.plugin_download_events ALTER COLUMN product_id SET NOT NULL;

  ALTER TABLE public.plugin_admin_audit ADD COLUMN IF NOT EXISTS product_id uuid REFERENCES public.products(id);
END $$;

-- Migrated audit tables got this FK without ON DELETE SET NULL. Recreate it
-- so deleting a product detaches the audit history instead of failing.
DO $$
DECLARE c_name text;
BEGIN
  FOR c_name IN
    SELECT conname FROM pg_constraint
    WHERE conrelid = 'public.plugin_admin_audit'::regclass
      AND contype = 'f'
      AND conkey = ARRAY[(SELECT attnum FROM pg_attribute
                          WHERE attrelid = 'public.plugin_admin_audit'::regclass
                            AND attname = 'product_id')]
  LOOP
    EXECUTE format('ALTER TABLE public.plugin_admin_audit DROP CONSTRAINT %I', c_name);
  END LOOP;
  ALTER TABLE public.plugin_admin_audit
    ADD CONSTRAINT plugin_admin_audit_product_id_fkey
    FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE SET NULL;
END $$;

-- One release per product/version/channel (replaces the old global unique).
ALTER TABLE public.plugin_releases DROP CONSTRAINT IF EXISTS neurokore_releases_version_channel_key;
ALTER TABLE public.plugin_releases DROP CONSTRAINT IF EXISTS plugin_releases_version_channel_key;
CREATE UNIQUE INDEX IF NOT EXISTS plugin_releases_product_version_channel_key
  ON public.plugin_releases (product_id, version, channel);

CREATE INDEX IF NOT EXISTS plugin_licenses_email_idx ON public.plugin_licenses (email);
CREATE INDEX IF NOT EXISTS plugin_licenses_product_idx ON public.plugin_licenses (product_id);
CREATE INDEX IF NOT EXISTS plugin_orders_product_idx ON public.plugin_orders (product_id);
CREATE INDEX IF NOT EXISTS plugin_releases_published_idx
  ON public.plugin_releases (product_id, channel, published_at DESC) WHERE status = 'published';
CREATE INDEX IF NOT EXISTS plugin_release_artifacts_release_idx
  ON public.plugin_release_artifacts (release_id);
CREATE INDEX IF NOT EXISTS plugin_download_events_created_idx
  ON public.plugin_download_events (created_at DESC);
CREATE INDEX IF NOT EXISTS plugin_admin_audit_created_idx
  ON public.plugin_admin_audit (created_at DESC);

ALTER TABLE public.plugin_licenses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_devices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_releases ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_release_artifacts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_download_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_admin_audit ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_product_secrets ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.plugin_licenses, public.plugin_devices, public.plugin_orders,
  public.plugin_releases, public.plugin_release_artifacts, public.plugin_download_events,
  public.plugin_admin_audit, public.plugin_product_secrets FROM PUBLIC, anon, authenticated;
GRANT ALL ON TABLE public.plugin_licenses, public.plugin_devices, public.plugin_orders,
  public.plugin_releases, public.plugin_release_artifacts, public.plugin_download_events,
  public.plugin_admin_audit, public.plugin_product_secrets TO service_role;
DO $$
BEGIN
  IF to_regclass('public.plugin_download_events_id_seq') IS NOT NULL THEN
    EXECUTE 'GRANT USAGE, SELECT ON SEQUENCE public.plugin_download_events_id_seq TO service_role';
  ELSIF to_regclass('public.neurokore_download_events_id_seq') IS NOT NULL THEN
    EXECUTE 'GRANT USAGE, SELECT ON SEQUENCE public.neurokore_download_events_id_seq TO service_role';
  END IF;
  IF to_regclass('public.plugin_admin_audit_id_seq') IS NOT NULL THEN
    EXECUTE 'GRANT USAGE, SELECT ON SEQUENCE public.plugin_admin_audit_id_seq TO service_role';
  ELSIF to_regclass('public.neurokore_admin_audit_id_seq') IS NOT NULL THEN
    EXECUTE 'GRANT USAGE, SELECT ON SEQUENCE public.neurokore_admin_audit_id_seq TO service_role';
  END IF;
END $$;

DROP FUNCTION IF EXISTS public.neurokore_activate(text, text);
DROP FUNCTION IF EXISTS public.neurokore_fulfill(uuid, text, text, text, text);
DROP FUNCTION IF EXISTS public.neurokore_publish_release(uuid, uuid);
DROP FUNCTION IF EXISTS public.neurokore_withdraw_release(uuid);
DROP FUNCTION IF EXISTS public.neurokore_public_releases();

CREATE OR REPLACE FUNCTION public.plugin_activate(p_key_hash text, p_device text, p_product_slug text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  p public.products;
  l public.plugin_licenses;
BEGIN
  SELECT * INTO p FROM public.products WHERE slug = p_product_slug AND kind = 'plugin';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Product unavailable';
  END IF;
  SELECT * INTO l FROM public.plugin_licenses
    WHERE key_hash = p_key_hash AND product_id = p.id FOR UPDATE;
  IF NOT FOUND OR l.revoked_at IS NOT NULL OR (l.expires_at IS NOT NULL AND l.expires_at <= now()) THEN
    RAISE EXCEPTION 'License unavailable';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.plugin_devices WHERE license_id = l.id AND device = p_device) THEN
    IF (SELECT count(*) FROM public.plugin_devices WHERE license_id = l.id) >= l.max_devices THEN
      RAISE EXCEPTION 'Device limit reached';
    END IF;
    INSERT INTO public.plugin_devices (license_id, device) VALUES (l.id, p_device);
  END IF;
  RETURN jsonb_build_object(
    'id', l.id, 'email', l.email, 'tier', l.tier, 'expires_at', l.expires_at,
    'license_format', l.license_format, 'product_slug', p.slug);
END;
$$;

CREATE OR REPLACE FUNCTION public.plugin_fulfill(p_order uuid, p_session text, p_intent text, p_key_hash text, p_key_cipher text)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  o public.plugin_orders;
  p public.products;
  result uuid;
BEGIN
  SELECT * INTO o FROM public.plugin_orders WHERE id = p_order FOR UPDATE;
  IF NOT FOUND OR o.stripe_session IS DISTINCT FROM p_session THEN
    RAISE EXCEPTION 'Order mismatch';
  END IF;
  -- Never issue a second licence for a deliberately cleared sandbox payment.
  IF o.test_deleted_at IS NOT NULL THEN
    RETURN NULL;
  END IF;
  -- Never mint a new key after a verified payment incident.
  IF o.payment_state IN ('refunded', 'partially_refunded', 'disputed', 'dispute_closed') THEN
    RETURN NULL;
  END IF;
  IF o.license_id IS NOT NULL THEN
    RETURN o.license_id;
  END IF;
  SELECT * INTO p FROM public.products WHERE id = o.product_id;
  INSERT INTO public.plugin_licenses (product_id, email, key_hash, key_cipher, tier, license_format, stripe_session)
  VALUES (o.product_id, o.email, p_key_hash, p_key_cipher, 'full', p.license_format, p_session)
  RETURNING id INTO result;
  UPDATE public.plugin_orders SET license_id = result, payment_intent = p_intent WHERE id = p_order;
  RETURN result;
END;
$$;


-- Delete only sandbox-purchased license secrets and device activations.
-- Keep the paid order with a tombstone so repeated webhooks cannot reissue a key.
CREATE OR REPLACE FUNCTION public.plugin_delete_sandbox_license(
  p_license uuid, p_product uuid, p_actor uuid
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  o public.plugin_orders;
  locked_license uuid;
BEGIN
  SELECT * INTO o
    FROM public.plugin_orders
    WHERE license_id = p_license AND product_id = p_product
    FOR UPDATE;
  IF NOT FOUND OR o.test_deleted_at IS NOT NULL
    OR o.price_id <> 'price_1UV6RMEP3z8hPITngA11NGBL'
    OR o.stripe_session IS NULL
    OR left(o.stripe_session, 8) <> 'cs_test_'
  THEN
    RAISE EXCEPTION 'Only NEUROKORE Stripe Sandbox purchases can be deleted';
  END IF;

  SELECT id INTO locked_license FROM public.plugin_licenses
    WHERE id = p_license AND product_id = p_product AND stripe_session = o.stripe_session
    FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Matching sandbox licence missing'; END IF;

  UPDATE public.plugin_orders
    SET license_id = NULL, test_deleted_at = now()
    WHERE id = o.id;
  DELETE FROM public.plugin_licenses WHERE id = p_license AND product_id = p_product;
  INSERT INTO public.plugin_admin_audit(actor, product_id, action, target, detail)
    VALUES (p_actor, p_product, 'license.sandbox.delete', p_license::text,
      jsonb_build_object('order_id', o.id, 'test_payment', true));
  RETURN true;
END;
$$;

CREATE OR REPLACE FUNCTION public.plugin_publish_release(p_release uuid, p_admin uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  r public.plugin_releases;
  total integer;
  ready integer;
BEGIN
  SELECT * INTO r FROM public.plugin_releases WHERE id = p_release FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Release not found';
  END IF;
  IF r.status NOT IN ('draft', 'validated', 'withdrawn') THEN
    RAISE EXCEPTION 'Release cannot be published from its current state';
  END IF;
  SELECT count(*) INTO total FROM public.plugin_release_artifacts WHERE release_id = r.id;
  SELECT count(*) INTO ready FROM public.plugin_release_artifacts
    WHERE release_id = r.id AND validation_status = 'validated';
  IF total = 0 OR ready <> total THEN
    RAISE EXCEPTION 'Release artifacts are incomplete or unvalidated';
  END IF;
  UPDATE public.plugin_releases
    SET status = 'published', published_at = now(), published_by = p_admin,
        withdrawn_at = NULL, validated_at = COALESCE(validated_at, now())
    WHERE id = r.id;
END;
$$;

CREATE OR REPLACE FUNCTION public.plugin_withdraw_release(p_release uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  UPDATE public.plugin_releases
    SET status = 'withdrawn', withdrawn_at = now()
    WHERE id = p_release AND status = 'published';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Release is not published';
  END IF;
END;
$$;

-- Deletes a product that has no licences or orders. Releases, artifacts and
-- download counters go with it; R2 objects are removed by the admin API.
CREATE OR REPLACE FUNCTION public.plugin_delete_product(p_product uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  is_public boolean;
BEGIN
  SELECT active INTO is_public FROM public.products WHERE id = p_product;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Product not found';
  END IF;
  IF COALESCE(is_public, false) THEN
    RAISE EXCEPTION 'Hide the product before deleting it';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.plugin_orders
    WHERE product_id = p_product AND license_id IS NOT NULL
  ) THEN
    RAISE EXCEPTION 'Product has paid orders';
  END IF;

  DELETE FROM public.plugin_download_events WHERE product_id = p_product;
  DELETE FROM public.plugin_release_artifacts
    WHERE release_id IN (SELECT id FROM public.plugin_releases WHERE product_id = p_product);
  DELETE FROM public.plugin_releases WHERE product_id = p_product;
  DELETE FROM public.plugin_devices
    WHERE license_id IN (SELECT id FROM public.plugin_licenses WHERE product_id = p_product);
  DELETE FROM public.plugin_licenses WHERE product_id = p_product;
  DELETE FROM public.plugin_orders WHERE product_id = p_product;
  DELETE FROM public.plugin_product_secrets WHERE product_id = p_product;
  DELETE FROM public.plugin_admin_audit WHERE product_id = p_product;
  DELETE FROM public.products WHERE id = p_product;
END;
$$;

-- Public catalogue: product page fields plus published release metadata and
-- artifact checksums. storage_key, price IDs and signing material never leave.
CREATE OR REPLACE FUNCTION public.plugin_public_catalog()
RETURNS jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = ''
STABLE
AS $$
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'id', p.id,
    'slug', p.slug,
    'title', p.title,
    'short_description', p.short_description,
    'description', p.description,
    'features', p.features,
    'system_requirements', p.system_requirements,
    'media', p.media,
    'pricing_mode', p.pricing_mode,
    'sales_enabled', p.sales_enabled,
    'demo_downloads_enabled', p.demo_downloads_enabled,
    'license_required', p.license_required,
    'default_channel', p.default_channel,
    'display_order', p.display_order,
    'releases', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'id', r.id,
        'version', r.version,
        'channel', r.channel,
        'title', r.title,
        'changelog', r.changelog,
        'release_notes', r.release_notes,
        'published_at', r.published_at,
        'artifacts', COALESCE((
          SELECT jsonb_agg(jsonb_build_object(
            'platform', a.platform,
            'architecture', a.architecture,
            'package_type', a.package_type,
            'filename', a.filename,
            'filesize_bytes', a.filesize_bytes,
            'sha256', a.sha256,
            'signing_status', a.signing_status
          ) ORDER BY a.platform, a.package_type)
          FROM public.plugin_release_artifacts a
          WHERE a.release_id = r.id AND a.validation_status = 'validated'
        ), '[]'::jsonb)
      ) ORDER BY r.published_at DESC)
      FROM public.plugin_releases r
      WHERE r.product_id = p.id AND r.status = 'published' AND r.withdrawn_at IS NULL
    ), '[]'::jsonb)
  ) ORDER BY p.display_order, p.title), '[]'::jsonb)
  FROM public.products p
  WHERE p.active = true AND p.kind = 'plugin' AND p.slug IS NOT NULL;
$$;

REVOKE ALL ON FUNCTION public.plugin_activate(text, text, text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_fulfill(uuid, text, text, text, text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_delete_sandbox_license(uuid, uuid, uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_publish_release(uuid, uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_withdraw_release(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_delete_product(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_public_catalog() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.plugin_activate(text, text, text) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_fulfill(uuid, text, text, text, text) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_delete_sandbox_license(uuid, uuid, uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_publish_release(uuid, uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_withdraw_release(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_delete_product(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_public_catalog() TO service_role;

-- ============================================================
-- Data API table grants (idempotent)
-- From 2026-10-30 Supabase no longer auto-grants new public tables to
-- anon / authenticated / service_role. RLS still filters rows.
-- Keep rate_limits and plugin_* service_role-only (already REVOKEd).
-- ============================================================
GRANT SELECT ON TABLE
  public.releases,
  public.gigs,
  public.gallery,
  public.bio,
  public.members,
  public.social_links,
  public.partners,
  public.site_config,
  public.music_highlights,
  public.merchandise,
  public.soundpacks,
  public.products,
  public.media_downloads,
  public.news_posts
TO anon;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE
  public.profiles,
  public.releases,
  public.gigs,
  public.gallery,
  public.bio,
  public.members,
  public.social_links,
  public.partners,
  public.site_config,
  public.api_secrets,
  public.music_highlights,
  public.merchandise,
  public.soundpacks,
  public.products,
  public.media_downloads,
  public.sync_jobs,
  public.analytics_events,
  public.news_posts
TO authenticated, service_role;

-- Defense in depth: even older Supabase projects may have broad default grants.
-- Anon and authenticated clients must never insert telemetry directly.
REVOKE INSERT ON TABLE public.analytics_events FROM PUBLIC, anon, authenticated;

-- Electronically submitted withdrawal declarations are business records, not
-- anonymous analytics. Only the server's service-role credential may access them.
CREATE TABLE IF NOT EXISTS public.plugin_withdrawal_notices (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL CHECK (length(name) BETWEEN 2 AND 160),
  email text NOT NULL,
  contract_details text NOT NULL CHECK (length(contract_details) BETWEEN 3 AND 500),
  locale text NOT NULL DEFAULT 'en' CHECK (locale IN ('en','de','uk','it','es','pt','ja','ko')),
  received_at timestamptz NOT NULL DEFAULT now(),
  customer_receipt_at timestamptz,
  provider_notice_at timestamptz
);
CREATE INDEX IF NOT EXISTS plugin_withdrawal_receipts_pending_idx
  ON public.plugin_withdrawal_notices (received_at)
  WHERE customer_receipt_at IS NULL OR provider_notice_at IS NULL;
ALTER TABLE public.plugin_withdrawal_notices ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.plugin_withdrawal_notices FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.plugin_withdrawal_notices TO service_role;


-- Betroffenenanfragen: track request status, not copies of sensitive exports.
-- Apply the canonical schema before using /admin/privacy.
CREATE TABLE IF NOT EXISTS public.privacy_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email text NOT NULL CHECK (length(email) BETWEEN 3 AND 254),
  request_type text NOT NULL DEFAULT 'access' CHECK (request_type IN ('access', 'erasure', 'rectification', 'portability', 'objection')),
  status text NOT NULL DEFAULT 'exported' CHECK (status IN ('open', 'exported', 'answered')),
  identity_verified_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  exported_at timestamptz,
  responded_at timestamptz,
  completed_by uuid REFERENCES auth.users(id) ON DELETE SET NULL
);
CREATE INDEX IF NOT EXISTS privacy_requests_created_at_idx ON public.privacy_requests (created_at DESC);
ALTER TABLE public.privacy_requests ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.privacy_requests FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.privacy_requests TO service_role;

-- Preserve the precise text shown during checkout for the contractual record.
ALTER TABLE public.plugin_orders ADD COLUMN IF NOT EXISTS terms_snapshot text;
ALTER TABLE public.plugin_orders ADD COLUMN IF NOT EXISTS licence_snapshot text;
ALTER TABLE public.plugin_orders ADD COLUMN IF NOT EXISTS terms_version text;
-- Record affirmative consent to purchase conditions independently of client-only UI state.
ALTER TABLE public.plugin_orders ADD COLUMN IF NOT EXISTS terms_accepted_at timestamptz;

-- NEUROKORE closed beta diagnostics. No free-text fields and no user/device IDs.
-- POST is allowed only through the Vercel server using service_role.
CREATE TABLE IF NOT EXISTS public.plugin_beta_diagnostics (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  schema_version integer NOT NULL DEFAULT 1 CHECK (schema_version = 1),
  plugin_version text NOT NULL CHECK (length(plugin_version) <= 24),
  event_code text NOT NULL CHECK (event_code IN ('session-start','js-error','promise-rejection','manual-test','native-timeout')),
  os_family text NOT NULL CHECK (os_family IN ('windows11','windows','macos','linux','other')),
  host_family text NOT NULL CHECK (host_family IN ('fl-studio','ableton','reaper','bitwig','cubase','studio-one','logic','pro-tools','reason','garageband','other')),
  plugin_format text NOT NULL CHECK (plugin_format IN ('vst3','au','standalone','other')),
  cpu_cores_bucket smallint NOT NULL CHECK (cpu_cores_bucket IN (2,4,8,16,32)),
  memory_gb_bucket smallint NOT NULL CHECK (memory_gb_bucket IN (8,16,32,64)),
  sample_rate integer NOT NULL CHECK (sample_rate IN (0,44100,48000,88200,96000,192000)),
  buffer_size integer NOT NULL CHECK (buffer_size BETWEEN 0 AND 8192),
  bundle text CHECK (bundle IS NULL OR bundle ~ '^[a-zA-Z0-9_-]{1,70}\.js$'),
  line_number integer CHECK (line_number IS NULL OR line_number BETWEEN 1 AND 100000)
);
CREATE INDEX IF NOT EXISTS plugin_beta_diagnostics_created_idx
  ON public.plugin_beta_diagnostics (created_at DESC);
CREATE INDEX IF NOT EXISTS plugin_beta_diagnostics_code_idx
  ON public.plugin_beta_diagnostics (event_code, created_at DESC);
ALTER TABLE public.plugin_beta_diagnostics ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.plugin_beta_diagnostics FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, DELETE ON TABLE public.plugin_beta_diagnostics TO service_role;


-- ============================================================
-- Stripe payment incident reconciliation (idempotent)
-- Webhook handlers never update licence/payment tables directly.
-- The service-role-only RPC serializes events against fulfilment.
-- ============================================================
ALTER TABLE public.plugin_orders
  ADD COLUMN IF NOT EXISTS test_deleted_at timestamptz,
  ADD COLUMN IF NOT EXISTS payment_state text NOT NULL DEFAULT 'pending',
  ADD COLUMN IF NOT EXISTS payment_state_at timestamptz,
  ADD COLUMN IF NOT EXISTS confirmation_attempts integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS confirmation_claimed_at timestamptz,
  ADD COLUMN IF NOT EXISTS confirmation_error_at timestamptz;

CREATE TABLE IF NOT EXISTS public.plugin_payment_events (
  event_id text PRIMARY KEY CHECK (event_id ~ '^evt_[A-Za-z0-9]+$'),
  order_id uuid NOT NULL REFERENCES public.plugin_orders(id) ON DELETE RESTRICT,
  event_type text NOT NULL,
  payment_state text NOT NULL,
  processed_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS plugin_payment_events_order_idx ON public.plugin_payment_events(order_id, processed_at DESC);
ALTER TABLE public.plugin_payment_events ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.plugin_payment_events FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT ON public.plugin_payment_events TO service_role;

-- State transitions must be serialized with the same row lock as licence issuance.
-- Disputed and fully refunded licences are blocked from future activations.
-- Offline perpetual certificates already installed cannot be recalled.
CREATE OR REPLACE FUNCTION public.plugin_record_payment_event(
  p_order uuid, p_session text, p_intent text, p_event_id text, p_event_type text, p_state text
) RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  o public.plugin_orders;
  state_after text;
BEGIN
  IF p_event_id !~ '^evt_[A-Za-z0-9]+$'
    OR p_state NOT IN ('refunded','partially_refunded','disputed','dispute_closed','failed','expired')
    OR p_event_type NOT IN ('charge.refunded','refund.updated','charge.dispute.created',
      'charge.dispute.closed','charge.dispute.updated','checkout.session.async_payment_failed',
      'checkout.session.expired')
  THEN
    RAISE EXCEPTION 'Unsupported payment event';
  END IF;
  SELECT * INTO o FROM public.plugin_orders WHERE id = p_order FOR UPDATE;
  IF NOT FOUND OR o.stripe_session IS DISTINCT FROM p_session
    OR o.test_deleted_at IS NOT NULL
    OR (p_intent IS NOT NULL AND o.payment_intent IS NOT NULL AND o.payment_intent <> p_intent)
  THEN
    RAISE EXCEPTION 'Payment order mismatch';
  END IF;
  IF EXISTS (SELECT 1 FROM public.plugin_payment_events WHERE event_id = p_event_id) THEN
    RETURN false;
  END IF;

  -- Never reverse a confirmed full refund just because Stripe delivers older events late.
  -- Never lift the conservative hold for a dispute from a later partial refund.
  state_after := CASE
    WHEN o.payment_state = 'refunded' THEN 'refunded'
    WHEN o.payment_state IN ('disputed','dispute_closed')
      AND p_state IN ('partially_refunded','failed','expired') THEN o.payment_state
    WHEN o.payment_state = 'partially_refunded' AND p_state IN ('failed','expired') THEN o.payment_state
    WHEN o.payment_state = 'paid' AND p_state IN ('failed','expired') THEN o.payment_state
    ELSE p_state
  END;
  UPDATE public.plugin_orders SET
    payment_intent = coalesce(payment_intent,p_intent),
    payment_state = state_after,
    payment_state_at = now()
  WHERE id = o.id;
  IF state_after IN ('refunded','disputed','dispute_closed') AND o.license_id IS NOT NULL THEN
    UPDATE public.plugin_licenses
      SET revoked_at = coalesce(revoked_at,now())
      WHERE id = o.license_id;
  END IF;
  INSERT INTO public.plugin_payment_events(event_id,order_id,event_type,payment_state)
    VALUES(p_event_id,o.id,p_event_type,state_after);
  RETURN true;
END;
$$;

CREATE OR REPLACE FUNCTION public.plugin_fulfill(
  p_order uuid, p_session text, p_intent text, p_key_hash text, p_key_cipher text
) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  o public.plugin_orders;
  p public.products;
  result uuid;
BEGIN
  SELECT * INTO o FROM public.plugin_orders WHERE id = p_order FOR UPDATE;
  IF NOT FOUND OR o.stripe_session IS DISTINCT FROM p_session
    OR (o.payment_intent IS NOT NULL AND o.payment_intent <> p_intent) THEN
    RAISE EXCEPTION 'Order mismatch';
  END IF;
  IF o.test_deleted_at IS NOT NULL OR o.payment_state NOT IN ('pending','paid') THEN
    RETURN NULL;
  END IF;
  IF o.license_id IS NOT NULL THEN
    RETURN o.license_id;
  END IF;
  SELECT * INTO p FROM public.products WHERE id = o.product_id;
  INSERT INTO public.plugin_licenses(product_id,email,key_hash,key_cipher,tier,license_format,stripe_session)
    VALUES(o.product_id,o.email,p_key_hash,p_key_cipher,'full',p.license_format,p_session)
    RETURNING id INTO result;
  UPDATE public.plugin_orders
    SET license_id=result,payment_intent=p_intent,payment_state='paid',payment_state_at=now()
    WHERE id=p_order;
  RETURN result;
END;
$$;

-- Prevent two deliveries from sending the same contract email simultaneously.
-- The Resend idempotency key remains the outer retry guard.
CREATE OR REPLACE FUNCTION public.plugin_claim_confirmation(p_order uuid)
RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE locked public.plugin_orders;
BEGIN
  SELECT * INTO locked FROM public.plugin_orders WHERE id=p_order FOR UPDATE;
  IF NOT FOUND OR locked.license_id IS NULL OR locked.payment_state <> 'paid'
    OR locked.test_deleted_at IS NOT NULL OR locked.confirmation_sent_at IS NOT NULL
    OR locked.confirmation_attempts >= 20
    OR (locked.confirmation_claimed_at IS NOT NULL
        AND locked.confirmation_claimed_at > now()-interval '2 minutes') THEN
    RETURN false;
  END IF;
  UPDATE public.plugin_orders SET
    confirmation_claimed_at=now(), confirmation_attempts=confirmation_attempts+1
    WHERE id=p_order;
  RETURN true;
END;
$$;
REVOKE ALL ON FUNCTION public.plugin_record_payment_event(uuid,text,text,text,text,text)
  FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.plugin_claim_confirmation(uuid)
  FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.plugin_fulfill(uuid,text,text,text,text)
  FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.plugin_record_payment_event(uuid,text,text,text,text,text) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_claim_confirmation(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_fulfill(uuid,text,text,text,text) TO service_role;


-- Private registration of trusted third-party OAuth clients.
-- The token must be issued by Supabase Auth and explicitly allowed here.
CREATE TABLE IF NOT EXISTS public.mcp_oauth_clients (
  client_id text PRIMARY KEY CHECK (client_id ~ '^[A-Za-z0-9._:-]{8,180}$'),
  provider text NOT NULL CHECK (provider IN ('claude','opencode','gemini','cursor','other')),
  display_name text NOT NULL CHECK (char_length(display_name) BETWEEN 2 AND 80),
  enabled boolean NOT NULL DEFAULT false,
  created_by uuid NOT NULL REFERENCES auth.users(id),
  updated_by uuid NOT NULL REFERENCES auth.users(id),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.mcp_oauth_clients ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.mcp_oauth_clients FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.mcp_oauth_clients TO service_role;

-- MFA-attested MCP grants: Supabase OAuth exchange creates a NEW AAL1 session,
-- even when the browser's approval session was verified at AAL2.
-- Keep MFA proof in a private, short-lived server-side grant; never weaken
-- the MFA check on the administrator's approval/verification actions.
CREATE TABLE IF NOT EXISTS public.mcp_oauth_mfa_grants (
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  client_id text NOT NULL REFERENCES public.mcp_oauth_clients(client_id) ON DELETE CASCADE,
  verified_at timestamptz NOT NULL DEFAULT now(),
  expires_at timestamptz NOT NULL DEFAULT (now() + interval '30 days'),
  PRIMARY KEY (user_id, client_id),
  CONSTRAINT mcp_oauth_mfa_grant_validity CHECK (expires_at > verified_at)
);
ALTER TABLE public.mcp_oauth_mfa_grants ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.mcp_oauth_mfa_grants FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.mcp_oauth_mfa_grants TO service_role;

-- Validate actual Supabase OAuth session and user consent before accepting
-- the signed OAuth JWT. AAL1 is expected for a separately created OAuth session,
-- but a live MFA-attested authorization MUST exist for the same user and client.
-- SQL SECURITY DEFINER reads private auth.sessions and auth.oauth_consents,
-- while only the server service role can execute the RPC.
CREATE OR REPLACE FUNCTION public.mcp_verify_oauth_mfa_grant(
  p_session_id uuid, p_user_id uuid, p_client_id text
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
      FROM auth.sessions s
      JOIN public.mcp_oauth_mfa_grants g
        ON g.user_id = s.user_id AND g.client_id = p_client_id
      JOIN auth.oauth_consents c
        ON c.user_id = s.user_id AND c.client_id = s.oauth_client_id
     WHERE s.id = p_session_id
       AND s.user_id = p_user_id
       AND s.oauth_client_id::text = p_client_id
       AND c.revoked_at IS NULL
       AND g.verified_at <= now()
       AND g.expires_at > now()
  );
$$;
REVOKE ALL ON FUNCTION public.mcp_verify_oauth_mfa_grant(uuid, uuid, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mcp_verify_oauth_mfa_grant(uuid, uuid, text) TO service_role;

-- MCP editorial change proposals. Neither anonymous nor logged-in visitors can read
-- this table through PostgREST. Only the server-side service role touches it.
-- No AI tool may write directly to public content tables.
CREATE TABLE IF NOT EXISTS public.mcp_content_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  collection text NOT NULL,
  operation text NOT NULL CHECK (operation IN ('create', 'update', 'delete', 'config')),
  target_id uuid,
  target_key text,
  changes jsonb NOT NULL,
  previous_hash text,
  previous_snapshot jsonb,
  requested_by uuid NOT NULL REFERENCES auth.users(id),
  client_id text NOT NULL,
  status text NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'applying', 'approved', 'rejected', 'conflict', 'failed')),
  created_at timestamptz NOT NULL DEFAULT now(),
  reviewed_at timestamptz,
  reviewed_by uuid REFERENCES auth.users(id),
  error text,
  CONSTRAINT mcp_target_check CHECK (
    (operation = 'create' AND target_id IS NULL AND target_key IS NULL AND previous_hash IS NULL AND previous_snapshot IS NULL)
    OR (operation IN ('update','delete') AND target_id IS NOT NULL AND target_key IS NULL AND previous_hash IS NOT NULL AND previous_snapshot IS NOT NULL)
    OR (operation = 'config' AND target_id IS NULL AND target_key IN ('hero','merchandise','translations') AND previous_hash IS NOT NULL AND previous_snapshot IS NOT NULL)
  )
);
-- Upgrade existing installations: allow separately reviewed editorial removal
-- while retaining the same mandatory target/snapshot requirement.
ALTER TABLE public.mcp_content_requests DROP CONSTRAINT IF EXISTS mcp_content_requests_operation_check;
ALTER TABLE public.mcp_content_requests ADD CONSTRAINT mcp_content_requests_operation_check
  CHECK (operation IN ('create','update','delete','config'));
ALTER TABLE public.mcp_content_requests DROP CONSTRAINT IF EXISTS mcp_target_check;
ALTER TABLE public.mcp_content_requests ADD CONSTRAINT mcp_target_check CHECK (
    (operation = 'create' AND target_id IS NULL AND target_key IS NULL AND previous_hash IS NULL AND previous_snapshot IS NULL)
    OR (operation IN ('update','delete') AND target_id IS NOT NULL AND target_key IS NULL AND previous_hash IS NOT NULL AND previous_snapshot IS NOT NULL)
    OR (operation = 'config' AND target_id IS NULL AND target_key IN ('hero','merchandise','translations') AND previous_hash IS NOT NULL AND previous_snapshot IS NOT NULL)
);
CREATE INDEX IF NOT EXISTS mcp_content_requests_queue_idx
  ON public.mcp_content_requests (status, created_at DESC);
ALTER TABLE public.mcp_content_requests ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.mcp_content_requests FROM PUBLIC, anon, authenticated;
GRANT ALL ON public.mcp_content_requests TO service_role;


-- OWASP A01 defense in depth: do not allow external OAuth access tokens to use
-- the existing admin role's broad PostgREST RLS policies directly. OAuth clients
-- have only our dedicated MCP endpoint, which checks the exact client ID + MFA,
-- applies a field allowlist, and queues all writes for separate human approval.
-- Normal Supabase login sessions (without client_id) remain unchanged.
-- This applies to every currently RLS-protected public table, including any
-- future table that has RLS enabled when the schema is next applied.
DO $mcp_oauth_isolation$
DECLARE r record;
BEGIN
  FOR r IN
    SELECT n.nspname AS schema_name, c.relname AS table_name
    FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'public'
      AND c.relkind IN ('r', 'p')
      AND c.relrowsecurity
  LOOP
    IF NOT EXISTS (
      SELECT 1 FROM pg_policies p
      WHERE p.schemaname = r.schema_name
        AND p.tablename = r.table_name
        AND p.policyname = 'Deny direct OAuth client table access'
    ) THEN
      EXECUTE format(
        'CREATE POLICY %I ON %I.%I AS RESTRICTIVE FOR ALL TO authenticated USING ((NULLIF(current_setting(''request.jwt.claims'', true), '''')::jsonb ->> %L) IS NULL) WITH CHECK ((NULLIF(current_setting(''request.jwt.claims'', true), '''')::jsonb ->> %L) IS NULL)',
        'Deny direct OAuth client table access',
        r.schema_name, r.table_name, 'client_id', 'client_id'
      );
    END IF;
  END LOOP;
END;
$mcp_oauth_isolation$;


-- Atomic apply prevents time-of-check/time-of-use races and double approvals.
-- Called exclusively by the server-side service_role after MFA + admin checks.
-- OWASP A01: table, columns and config keys are independently allowlisted.
CREATE OR REPLACE FUNCTION public.mcp_apply_content_request(
  p_request_id uuid, p_reviewer uuid
) RETURNS text
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $mcp_apply$
DECLARE
  proposed public.mcp_content_requests%ROWTYPE;
  field_name text;
  allowed_fields text[];
  columns_list text;
  new_row jsonb;
  old_row jsonb;
  old_value jsonb;
  new_value jsonb;
  result_id uuid;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = p_reviewer AND role = 'admin') THEN
    RAISE EXCEPTION 'Reviewer is not a current administrator';
  END IF;

  SELECT * INTO proposed FROM public.mcp_content_requests
    WHERE id = p_request_id FOR UPDATE;
  IF NOT FOUND OR proposed.status <> 'pending' THEN
    RETURN 'not_pending';
  END IF;
  IF proposed.changes IS NULL OR jsonb_typeof(proposed.changes) <> 'object' THEN
    RAISE EXCEPTION 'Invalid pending proposal';
  END IF;

  IF proposed.operation = 'config' THEN
    IF proposed.collection <> 'site_config'
      OR proposed.target_key NOT IN ('hero', 'merchandise', 'translations') THEN
      RAISE EXCEPTION 'Invalid configuration target';
    END IF;
    SELECT value INTO old_value FROM public.site_config
      WHERE key = proposed.target_key FOR UPDATE;
    IF NOT FOUND THEN old_value := NULL; END IF;
    IF jsonb_build_object('value', old_value) IS DISTINCT FROM proposed.previous_snapshot THEN
      UPDATE public.mcp_content_requests
        SET status='conflict', error='Site copy changed since this proposal',
            reviewed_at=now(), reviewed_by=p_reviewer
        WHERE id=p_request_id;
      RETURN 'conflict';
    END IF;

    IF proposed.target_key = 'hero' THEN
      allowed_fields := ARRAY['headline','tagline','ctaLabel','ctaUrl'];
    ELSIF proposed.target_key = 'merchandise' THEN
      allowed_fields := ARRAY['footerText','footerUrl'];
    ELSE
      allowed_fields := NULL; -- translation keys are validated by the API
    END IF;
    IF allowed_fields IS NOT NULL AND EXISTS (
      SELECT 1 FROM jsonb_object_keys(proposed.changes) key
      WHERE key <> ALL(allowed_fields)
    ) THEN
      RAISE EXCEPTION 'Forbidden config field';
    END IF;
    IF jsonb_typeof(old_value) IS DISTINCT FROM 'object' THEN
      new_value := '{}'::jsonb;
    ELSE
      new_value := old_value;
    END IF;

    IF proposed.target_key = 'translations' THEN
      FOR field_name IN SELECT jsonb_object_keys(proposed.changes) LOOP
        IF field_name IN ('__proto__','prototype','constructor') OR
           jsonb_typeof(proposed.changes -> field_name) <> 'object' THEN
          RAISE EXCEPTION 'Invalid translation patch';
        END IF;
        new_value := jsonb_set(
          new_value, ARRAY[field_name],
          (CASE WHEN jsonb_typeof(new_value -> field_name) = 'object'
             THEN new_value -> field_name ELSE '{}'::jsonb END)
             || (proposed.changes -> field_name), true
        );
      END LOOP;
    ELSE
      new_value := new_value || proposed.changes;
    END IF;
    INSERT INTO public.site_config (key, value, updated_at)
    VALUES (proposed.target_key, new_value, now())
    ON CONFLICT (key) DO UPDATE SET value=excluded.value, updated_at=excluded.updated_at;
  ELSE
    -- No SQL identifier may be accepted without appearing in this registry.
    CASE proposed.collection
      WHEN 'news_posts' THEN allowed_fields := ARRAY['title','slug','excerpt','body','link','cover_storage_path','cover_url','published_at','display_order','active'];
      WHEN 'gigs' THEN allowed_fields := ARRAY['title','event_date','venue','city','country','ticket_url','festival_name','description','gig_type','status','sold_out','supporting_artists','event_links','photo_storage_path','photo_url','active'];
      WHEN 'releases' THEN allowed_fields := ARRAY['title','type','release_date','description','cover_storage_path','cover_url','streaming_links','tracks','custom_links','artists','active','display_order'];
      WHEN 'bio' THEN allowed_fields := ARRAY['content','achievements','collabs'];
      WHEN 'members' THEN allowed_fields := ARRAY['name','role','bio','photo_storage_path','photo_url','display_order','active','membership_status'];
      WHEN 'gallery' THEN allowed_fields := ARRAY['alt','caption','display_order','active'];
      WHEN 'media_downloads' THEN allowed_fields := ARRAY['title','description','category','display_order','active'];
      WHEN 'partners' THEN allowed_fields := ARRAY['name','url','category','description','socials','display_order','active','logo_white'];
      WHEN 'social_links' THEN allowed_fields := ARRAY['platform','url','label','display_order','active'];
      WHEN 'music_highlights' THEN allowed_fields := ARRAY['title','youtube_url','description','display_order','active'];
      WHEN 'merchandise' THEN allowed_fields := ARRAY['title','external_url','display_order','active'];
      WHEN 'products' THEN allowed_fields := ARRAY['title','description','href','display_order','active'];
      WHEN 'soundpacks' THEN allowed_fields := ARRAY['title','description','format_description','license_notes','sample_count','display_order','active'];
      ELSE RAISE EXCEPTION 'Unsupported editorial collection';
    END CASE;
    -- Deliberately destructive operation: only enumerated editorial tables.
    -- Commerce records are excluded because they have order/license relations.
    IF proposed.operation = 'delete' THEN
      IF proposed.collection NOT IN (
        'news_posts','gigs','releases','bio','members','gallery','media_downloads',
        'partners','social_links','music_highlights','merchandise'
      ) THEN
        RAISE EXCEPTION 'Deletion unavailable for this collection';
      END IF;
      IF jsonb_typeof(proposed.changes -> 'reason') IS DISTINCT FROM 'string'
        OR (SELECT count(*) FROM jsonb_object_keys(proposed.changes)) <> 1
        OR char_length(btrim(proposed.changes ->> 'reason')) NOT BETWEEN 5 AND 500
      THEN
        RAISE EXCEPTION 'Invalid deletion reason';
      END IF;
      EXECUTE format('SELECT to_jsonb(t) FROM public.%I t WHERE id = $1 FOR UPDATE', proposed.collection)
        INTO old_row USING proposed.target_id;
      IF old_row IS NULL THEN
        UPDATE public.mcp_content_requests
          SET status='conflict', error='Content no longer exists',
              reviewed_at=now(), reviewed_by=p_reviewer
          WHERE id=p_request_id;
        RETURN 'conflict';
      END IF;
      IF jsonb_typeof(proposed.previous_snapshot) <> 'object'
        OR (proposed.previous_snapshot ->> 'id') IS DISTINCT FROM proposed.target_id::text
      THEN
        RAISE EXCEPTION 'Invalid deletion snapshot';
      END IF;
      FOR field_name IN SELECT unnest(allowed_fields) LOOP
        IF NOT (proposed.previous_snapshot ? field_name)
          OR (old_row -> field_name) IS DISTINCT FROM (proposed.previous_snapshot -> field_name)
        THEN
          UPDATE public.mcp_content_requests
            SET status='conflict', error='Content changed since deletion was proposed',
                reviewed_at=now(), reviewed_by=p_reviewer
            WHERE id=p_request_id;
          RETURN 'conflict';
        END IF;
      END LOOP;
      EXECUTE format('DELETE FROM public.%I WHERE id = $1 RETURNING id', proposed.collection)
        INTO result_id USING proposed.target_id;
      IF result_id IS NULL THEN RAISE EXCEPTION 'Content removal failed'; END IF;
      UPDATE public.mcp_content_requests
        SET status='approved', reviewed_at=now(), reviewed_by=p_reviewer, error=NULL
        WHERE id=p_request_id AND status='pending';
      IF NOT FOUND THEN RAISE EXCEPTION 'Approval status was not updated'; END IF;
      RETURN 'approved';
    END IF;
    IF EXISTS (
      SELECT 1 FROM jsonb_object_keys(proposed.changes) key
      WHERE key <> ALL(allowed_fields)
    ) THEN
      RAISE EXCEPTION 'Forbidden editorial field';
    END IF;
    IF proposed.operation = 'create' THEN
      IF proposed.collection IN ('bio','gallery','media_downloads','soundpacks') THEN
        RAISE EXCEPTION 'Creation disabled for this collection';
      END IF;
      -- No content is created before explicit MFA-backed administrator review.
      -- Once approved, every new editorial item is immediately published.
      -- Override old queued proposals containing active=false as well.
      -- Existing-record updates can still hide content explicitly.
      IF proposed.collection = 'releases' THEN
        new_row := proposed.changes || '{"active":true,"manually_edited":true}'::jsonb;
      ELSE
        new_row := proposed.changes || '{"active":true}'::jsonb;
      END IF;
    ELSIF proposed.operation = 'update' THEN
      new_row := proposed.changes;
      EXECUTE format(
        'SELECT to_jsonb(t) FROM public.%I t WHERE id = $1 FOR UPDATE',
        proposed.collection
      ) INTO old_row USING proposed.target_id;
      IF old_row IS NULL THEN
        UPDATE public.mcp_content_requests
          SET status='conflict', error='Content was deleted',
              reviewed_at=now(), reviewed_by=p_reviewer WHERE id=p_request_id;
        RETURN 'conflict';
      END IF;
      IF jsonb_typeof(proposed.previous_snapshot) <> 'object' THEN
        RAISE EXCEPTION 'Missing previous content snapshot';
      END IF;
      FOR field_name IN SELECT jsonb_object_keys(proposed.previous_snapshot) LOOP
        IF field_name <> 'id' AND field_name <> ALL(allowed_fields) THEN
          RAISE EXCEPTION 'Unexpected snapshot field';
        END IF;
        IF (old_row -> field_name) IS DISTINCT FROM
           (proposed.previous_snapshot -> field_name) THEN
          UPDATE public.mcp_content_requests
            SET status='conflict', error='Content changed since this proposal',
                reviewed_at=now(), reviewed_by=p_reviewer WHERE id=p_request_id;
          RETURN 'conflict';
        END IF;
      END LOOP;
      IF proposed.collection = 'releases' THEN
        new_row := new_row || '{"manually_edited":true}'::jsonb;
      END IF;
    ELSE
      RAISE EXCEPTION 'Invalid editorial operation';
    END IF;

    SELECT string_agg(format('%I', key), ',' ORDER BY key)
      INTO columns_list FROM jsonb_object_keys(new_row) key;
    IF columns_list IS NULL THEN RAISE EXCEPTION 'No editorial fields supplied'; END IF;
    IF proposed.operation = 'create' THEN
      EXECUTE format(
        'INSERT INTO public.%I (%s) SELECT %s FROM jsonb_populate_record(NULL::public.%I, $1) RETURNING id',
        proposed.collection, columns_list, columns_list, proposed.collection
      ) INTO result_id USING new_row;
    ELSE
      EXECUTE format(
        'UPDATE public.%I SET (%s) = (SELECT %s FROM jsonb_populate_record(NULL::public.%I, $1)) WHERE id = $2 RETURNING id',
        proposed.collection, columns_list, columns_list, proposed.collection
      ) INTO result_id USING new_row, proposed.target_id;
    END IF;
    IF result_id IS NULL THEN RAISE EXCEPTION 'Content write did not complete'; END IF;
  END IF;

  UPDATE public.mcp_content_requests
    SET status='approved', reviewed_at=now(), reviewed_by=p_reviewer, error=NULL
    WHERE id=p_request_id AND status='pending';
  IF NOT FOUND THEN RAISE EXCEPTION 'Approval status was not updated'; END IF;
  RETURN 'approved';
END
$mcp_apply$;
REVOKE ALL ON FUNCTION public.mcp_apply_content_request(uuid,uuid)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mcp_apply_content_request(uuid,uuid) TO service_role;


-- Atomic, full-list news sorting. Only the already-authenticated admin server
-- action can call this service-role-only function. Public reads remain unchanged.
CREATE OR REPLACE FUNCTION public.reorder_news_posts(
  p_ids uuid[], p_expected_ids uuid[]
) RETURNS text
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $reorder_news$
DECLARE
  current_ids uuid[];
  requested_count integer;
BEGIN
  requested_count := cardinality(p_ids);
  IF p_ids IS NULL OR p_expected_ids IS NULL
    OR requested_count IS NULL OR requested_count < 1 OR requested_count > 2000
    OR cardinality(p_expected_ids) <> requested_count
    OR array_position(p_ids, NULL) IS NOT NULL
    OR array_position(p_expected_ids, NULL) IS NOT NULL
  THEN
    RAISE EXCEPTION 'Invalid news order';
  END IF;

  IF (SELECT count(DISTINCT item) FROM unnest(p_ids) AS items(item)) <> requested_count
    OR (SELECT count(DISTINCT item) FROM unnest(p_expected_ids) AS items(item)) <> requested_count
  THEN
    RAISE EXCEPTION 'Duplicate news IDs';
  END IF;

  -- Serializes reorder with inserts, deletes and other reorders. Normal
  -- SELECTs on the public website are not blocked by this lock.
  LOCK TABLE public.news_posts IN SHARE ROW EXCLUSIVE MODE;
  SELECT array_agg(id ORDER BY display_order ASC NULLS LAST,
                                 published_at DESC NULLS LAST, id ASC)
    INTO current_ids FROM public.news_posts;

  IF current_ids IS DISTINCT FROM p_expected_ids THEN
    RAISE EXCEPTION 'News order changed. Reload the list and try again.';
  END IF;

  IF NOT (p_ids @> current_ids AND current_ids @> p_ids) THEN
    RAISE EXCEPTION 'News list has changed. Reload the list and try again.';
  END IF;

  UPDATE public.news_posts AS n
     SET display_order = requested.ordinal - 1,
         updated_at = now()
    FROM unnest(p_ids) WITH ORDINALITY AS requested(id, ordinal)
   WHERE n.id = requested.id;

  RETURN 'saved';
END
$reorder_news$;

REVOKE ALL ON FUNCTION public.reorder_news_posts(uuid[],uuid[])
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.reorder_news_posts(uuid[],uuid[]) TO service_role;


-- Production role hardening and targeted foreign-key indexes (2026-10-28).
-- Analytics ingestion and cleanup must use the server's service_role.
-- Public client roles do not need direct read/write of customer analytics.
REVOKE ALL ON TABLE public.analytics_events FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.analytics_events TO service_role;
-- The public product catalogue is read-only. Admin changes require an
-- authenticated admin and the existing RLS policies.
REVOKE INSERT, UPDATE, DELETE ON TABLE public.products FROM PUBLIC, anon;

-- These simple FK indexes are idempotent and contain no personal data themselves.
CREATE INDEX IF NOT EXISTS idx_mcp_content_requests_requested_by_fk ON public.mcp_content_requests (requested_by);
CREATE INDEX IF NOT EXISTS idx_mcp_content_requests_reviewed_by_fk ON public.mcp_content_requests (reviewed_by);
CREATE INDEX IF NOT EXISTS idx_mcp_oauth_clients_created_by_fk ON public.mcp_oauth_clients (created_by);
CREATE INDEX IF NOT EXISTS idx_mcp_oauth_clients_updated_by_fk ON public.mcp_oauth_clients (updated_by);
CREATE INDEX IF NOT EXISTS idx_mcp_oauth_mfa_grants_client_id_fk ON public.mcp_oauth_mfa_grants (client_id);
CREATE INDEX IF NOT EXISTS idx_plugin_admin_audit_actor_fk ON public.plugin_admin_audit (actor);
CREATE INDEX IF NOT EXISTS idx_plugin_admin_audit_product_id_fk ON public.plugin_admin_audit (product_id);
CREATE INDEX IF NOT EXISTS idx_plugin_download_events_artifact_id_fk ON public.plugin_download_events (artifact_id);
CREATE INDEX IF NOT EXISTS idx_plugin_download_events_release_id_fk ON public.plugin_download_events (release_id);
CREATE INDEX IF NOT EXISTS idx_plugin_download_events_product_id_fk ON public.plugin_download_events (product_id);
CREATE INDEX IF NOT EXISTS idx_plugin_licenses_created_by_fk ON public.plugin_licenses (created_by);
CREATE INDEX IF NOT EXISTS idx_plugin_orders_license_id_fk ON public.plugin_orders (license_id);
CREATE INDEX IF NOT EXISTS idx_plugin_orders_user_id_fk ON public.plugin_orders (user_id);
CREATE INDEX IF NOT EXISTS idx_plugin_releases_published_by_fk ON public.plugin_releases (published_by);
CREATE INDEX IF NOT EXISTS idx_privacy_requests_completed_by_fk ON public.privacy_requests (completed_by);
CREATE INDEX IF NOT EXISTS idx_privacy_requests_identity_verified_by_fk ON public.privacy_requests (identity_verified_by);
CREATE INDEX IF NOT EXISTS idx_sync_jobs_created_by_fk ON public.sync_jobs (created_by);


-- ============================================================
-- Billing domain: invoices for services sold by the actual seller.
-- Stripe Managed Payments / merchant-of-record sales remain external.
-- Changes are create-only/idempotent; no destructive migration.
-- ============================================================
CREATE TABLE IF NOT EXISTS public.billing_settings (
  id integer PRIMARY KEY DEFAULT 1 CHECK (id=1),
  seller_name text NOT NULL DEFAULT '',
  seller_street text NOT NULL DEFAULT '',
  seller_postal_code text NOT NULL DEFAULT '',
  seller_city text NOT NULL DEFAULT '',
  seller_country text NOT NULL DEFAULT 'DE',
  seller_tax_id text NOT NULL DEFAULT '',
  seller_email text NOT NULL DEFAULT '',
  seller_phone text NOT NULL DEFAULT '',
  seller_contact_name text NOT NULL DEFAULT '',
  seller_iban text NOT NULL DEFAULT '',
  seller_bic text NOT NULL DEFAULT '',
  tax_mode text NOT NULL DEFAULT 'unverified' CHECK (tax_mode IN ('unverified','small_business','vat_registered')),
  number_prefix text NOT NULL DEFAULT 'RE' CHECK (number_prefix ~ '^[A-Z]{2,8}$'),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.billing_customers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL CHECK (length(trim(name)) > 0),
  email text,
  street text NOT NULL DEFAULT '',
  postal_code text NOT NULL DEFAULT '',
  city text NOT NULL DEFAULT '',
  country text NOT NULL DEFAULT 'DE',
  vat_id text,
  buyer_reference text NOT NULL DEFAULT '',
  contact_name text,
  notes text,
  archived boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.billing_customers ADD COLUMN IF NOT EXISTS buyer_reference text NOT NULL DEFAULT '';
ALTER TABLE public.billing_settings ADD COLUMN IF NOT EXISTS seller_phone text NOT NULL DEFAULT '';
ALTER TABLE public.billing_settings ADD COLUMN IF NOT EXISTS seller_contact_name text NOT NULL DEFAULT '';
CREATE INDEX IF NOT EXISTS billing_customers_name_idx ON public.billing_customers (name);
CREATE TABLE IF NOT EXISTS public.billing_sequences (
  issue_year integer PRIMARY KEY CHECK (issue_year BETWEEN 2000 AND 2200),
  next_value bigint NOT NULL DEFAULT 1 CHECK (next_value BETWEEN 1 AND 1000000),
  confirmed boolean NOT NULL DEFAULT false
);
ALTER TABLE public.billing_sequences ADD COLUMN IF NOT EXISTS confirmed boolean NOT NULL DEFAULT false;
CREATE TABLE IF NOT EXISTS public.billing_invoices (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id uuid REFERENCES public.billing_customers(id) ON DELETE RESTRICT,
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','preparing','issued')),
  number text UNIQUE,
  issue_date date NOT NULL DEFAULT CURRENT_DATE,
  service_date date NOT NULL DEFAULT CURRENT_DATE,
  due_date date NOT NULL DEFAULT (CURRENT_DATE + 14),
  currency text NOT NULL DEFAULT 'EUR' CHECK (currency='EUR'),
  seller jsonb NOT NULL DEFAULT '{}'::jsonb,
  recipient jsonb NOT NULL DEFAULT '{}'::jsonb,
  lines jsonb NOT NULL DEFAULT '[]'::jsonb CHECK (jsonb_typeof(lines)='array'),
  tax_mode text NOT NULL DEFAULT 'unverified' CHECK (tax_mode IN ('unverified','small_business','vat_registered')),
  e_invoice_profile text NOT NULL DEFAULT 'none' CHECK (e_invoice_profile IN ('none','xrechnung')),
  buyer_reference text NOT NULL DEFAULT '',
  subtotal_cents bigint NOT NULL DEFAULT 0 CHECK (subtotal_cents >= 0),
  tax_cents bigint NOT NULL DEFAULT 0 CHECK (tax_cents >= 0),
  total_cents bigint NOT NULL DEFAULT 0 CHECK (total_cents >= 0),
  note text NOT NULL DEFAULT '',
  created_by uuid,
  issued_at timestamptz,
  pdf_object_key text,
  fodt_object_key text,
  xrechnung_object_key text,
  document_sha256 jsonb NOT NULL DEFAULT '{}'::jsonb,
  document_error_at timestamptz,
  revision integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT billing_invoice_xrechnung_archive CHECK (status <> 'issued' OR e_invoice_profile <> 'xrechnung' OR xrechnung_object_key IS NOT NULL),
  CONSTRAINT billing_invoice_state CHECK (
    (status='draft' AND number IS NULL AND issued_at IS NULL)
    OR (status='preparing' AND number IS NOT NULL AND issued_at IS NULL)
    OR (status='issued' AND number IS NOT NULL AND issued_at IS NOT NULL
       AND pdf_object_key IS NOT NULL AND fodt_object_key IS NOT NULL)
  )
);
ALTER TABLE public.billing_invoices ADD COLUMN IF NOT EXISTS e_invoice_profile text NOT NULL DEFAULT 'none';
ALTER TABLE public.billing_invoices ADD COLUMN IF NOT EXISTS buyer_reference text NOT NULL DEFAULT '';
ALTER TABLE public.billing_invoices ADD COLUMN IF NOT EXISTS xrechnung_object_key text;
CREATE INDEX IF NOT EXISTS billing_invoices_search_idx ON public.billing_invoices (created_at DESC);
CREATE INDEX IF NOT EXISTS billing_invoices_customer_idx ON public.billing_invoices (customer_id, created_at DESC);
CREATE TABLE IF NOT EXISTS public.billing_payments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  idempotency_key uuid NOT NULL DEFAULT gen_random_uuid(),
  invoice_id uuid NOT NULL REFERENCES public.billing_invoices(id) ON DELETE RESTRICT,
  amount_cents bigint NOT NULL CHECK (amount_cents > 0),
  paid_on date NOT NULL,
  reference text NOT NULL DEFAULT '',
  created_by uuid,
  created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.billing_payments ADD COLUMN IF NOT EXISTS idempotency_key uuid NOT NULL DEFAULT gen_random_uuid();
CREATE UNIQUE INDEX IF NOT EXISTS billing_payments_idempotency_idx ON public.billing_payments(idempotency_key);
CREATE INDEX IF NOT EXISTS billing_payments_invoice_idx ON public.billing_payments (invoice_id);
CREATE TABLE IF NOT EXISTS public.billing_events (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  invoice_id uuid REFERENCES public.billing_invoices(id) ON DELETE RESTRICT,
  customer_id uuid REFERENCES public.billing_customers(id) ON DELETE RESTRICT,
  actor_id uuid,
  operation text NOT NULL,
  details jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS billing_events_invoice_idx ON public.billing_events (invoice_id, created_at DESC);

-- Never mutate any committed document/amount after issuance, including via service role.
CREATE OR REPLACE FUNCTION public.billing_protect_issued() RETURNS trigger
LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
BEGIN
  IF OLD.status = 'issued' AND NEW IS DISTINCT FROM OLD THEN
    RAISE EXCEPTION 'An issued invoice is immutable; create a correction document';
  END IF;
  IF OLD.status = 'preparing' AND (
    NEW.customer_id IS DISTINCT FROM OLD.customer_id OR NEW.issue_date IS DISTINCT FROM OLD.issue_date
    OR NEW.service_date IS DISTINCT FROM OLD.service_date OR NEW.due_date IS DISTINCT FROM OLD.due_date
    OR NEW.lines IS DISTINCT FROM OLD.lines OR NEW.seller IS DISTINCT FROM OLD.seller
    OR NEW.recipient IS DISTINCT FROM OLD.recipient OR NEW.note IS DISTINCT FROM OLD.note
    OR NEW.tax_mode IS DISTINCT FROM OLD.tax_mode OR NEW.e_invoice_profile IS DISTINCT FROM OLD.e_invoice_profile
    OR NEW.buyer_reference IS DISTINCT FROM OLD.buyer_reference OR NEW.total_cents IS DISTINCT FROM OLD.total_cents
    OR NEW.subtotal_cents IS DISTINCT FROM OLD.subtotal_cents OR NEW.tax_cents IS DISTINCT FROM OLD.tax_cents
    OR NEW.number IS DISTINCT FROM OLD.number
  ) THEN
    RAISE EXCEPTION 'Preparing invoice content is frozen';
  END IF;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS billing_protect_issued_trigger ON public.billing_invoices;
CREATE TRIGGER billing_protect_issued_trigger BEFORE UPDATE ON public.billing_invoices
FOR EACH ROW EXECUTE FUNCTION public.billing_protect_issued();

CREATE OR REPLACE FUNCTION public.billing_prepare_issue(p_id uuid, p_actor uuid)
RETURNS public.billing_invoices LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE
  v public.billing_invoices%ROWTYPE;
  conf public.billing_settings%ROWTYPE;
  counter bigint;
  v_issue_year integer;
  v_confirmed boolean;
BEGIN
  SELECT * INTO v FROM public.billing_invoices WHERE id=p_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Invoice not found'; END IF;
  IF v.status IN ('preparing','issued') THEN RETURN v; END IF;
  IF v.status <> 'draft' THEN RAISE EXCEPTION 'Only a draft can be issued'; END IF;
  SELECT * INTO conf FROM public.billing_settings WHERE id=1;
  IF NOT FOUND OR conf.tax_mode='unverified' OR
     trim(conf.seller_name)='' OR trim(conf.seller_street)='' OR
     trim(conf.seller_postal_code)='' OR trim(conf.seller_city)='' OR
     trim(conf.seller_tax_id)='' THEN
    RAISE EXCEPTION 'Seller identity, address, tax identifier and tax mode must be configured';
  END IF;
  IF v.tax_mode <> conf.tax_mode THEN RAISE EXCEPTION 'Tax setting changed; review the draft'; END IF;
  -- The legal seller identity cannot silently change between preview and issuance.
  IF v.seller IS DISTINCT FROM jsonb_build_object(
      'name',conf.seller_name,'street',conf.seller_street,
      'postal_code',conf.seller_postal_code,'city',conf.seller_city,
      'country',conf.seller_country,'tax_id',conf.seller_tax_id,
      'email',conf.seller_email,'phone',conf.seller_phone,'contact_name',conf.seller_contact_name,
      'iban',conf.seller_iban,'bic',conf.seller_bic
  ) THEN
    RAISE EXCEPTION 'Seller details changed; save and review the draft again';
  END IF;
  IF v.total_cents<=0 OR jsonb_array_length(v.lines)=0 THEN
    RAISE EXCEPTION 'Cannot issue an empty invoice';
  END IF;
  IF nullif(trim(v.recipient->>'name'),'') IS NULL OR
     nullif(trim(v.recipient->>'street'),'') IS NULL OR
     nullif(trim(v.recipient->>'postal_code'),'') IS NULL OR
     nullif(trim(v.recipient->>'city'),'') IS NULL THEN
    RAISE EXCEPTION 'Recipient billing address is incomplete';
  END IF;
  v_issue_year := EXTRACT(YEAR FROM v.issue_date)::integer;
  INSERT INTO public.billing_sequences(issue_year,next_value)
    VALUES(v_issue_year,1) ON CONFLICT(issue_year) DO NOTHING;
  SELECT confirmed INTO v_confirmed FROM public.billing_sequences
    WHERE issue_year=v_issue_year FOR UPDATE;
  IF NOT COALESCE(v_confirmed,false) THEN
    RAISE EXCEPTION 'Confirm the invoice number series and prior external invoices before issuance';
  END IF;
  UPDATE public.billing_sequences SET next_value=next_value+1
    WHERE billing_sequences.issue_year=v_issue_year AND next_value<1000000
    RETURNING next_value-1 INTO counter;
  IF counter IS NULL THEN RAISE EXCEPTION 'Invoice number sequence exhausted'; END IF;
  UPDATE public.billing_invoices SET
    status='preparing',
    number=conf.number_prefix||'-'||v_issue_year||'-'||lpad(counter::text,6,'0'),
    revision=revision+1, updated_at=now()
    WHERE id=p_id RETURNING * INTO v;
  INSERT INTO public.billing_events(invoice_id,actor_id,operation,details)
    VALUES(p_id,p_actor,'invoice_number_reserved',jsonb_build_object('number',v.number));
  RETURN v;
END $$;

DROP FUNCTION IF EXISTS public.billing_finalize_issue(uuid,uuid,text,text,jsonb);
CREATE OR REPLACE FUNCTION public.billing_finalize_issue(
  p_id uuid, p_actor uuid, p_pdf_key text, p_fodt_key text, p_hashes jsonb,
  p_xrechnung_key text DEFAULT NULL
) RETURNS public.billing_invoices LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE v public.billing_invoices%ROWTYPE;
BEGIN
  SELECT * INTO v FROM public.billing_invoices WHERE id=p_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Invoice not found'; END IF;
  IF v.status='issued' THEN
    IF v.pdf_object_key=p_pdf_key AND v.fodt_object_key=p_fodt_key
       AND v.xrechnung_object_key IS NOT DISTINCT FROM p_xrechnung_key
       AND v.document_sha256=p_hashes THEN
      RETURN v;
    END IF;
    RAISE EXCEPTION 'Issued document archive cannot be modified';
  END IF;
  IF v.status<>'preparing' THEN RAISE EXCEPTION 'Invoice not preparing'; END IF;
  IF p_pdf_key IS DISTINCT FROM ('billing/'||p_id||'/'||v.number||'.pdf') OR
     p_fodt_key IS DISTINCT FROM ('billing/'||p_id||'/'||v.number||'.fodt') THEN
    RAISE EXCEPTION 'Unexpected document key';
  END IF;
  IF jsonb_typeof(p_hashes) IS DISTINCT FROM 'object'
     OR NOT COALESCE((p_hashes->>'pdf') ~ '^[0-9a-f]{64}$',false)
     OR NOT COALESCE((p_hashes->>'fodt') ~ '^[0-9a-f]{64}$',false)
     OR NOT COALESCE((p_hashes->>'odt') ~ '^[0-9a-f]{64}$',false) THEN
    RAISE EXCEPTION 'PDF, FODT and ODT SHA-256 checksums are required';
  END IF;
  IF v.e_invoice_profile='xrechnung' THEN
    IF p_xrechnung_key IS DISTINCT FROM ('billing/'||p_id||'/'||v.number||'.xml')
       OR NOT COALESCE((p_hashes->>'xrechnung') ~ '^[0-9a-f]{64}$',false) THEN
      RAISE EXCEPTION 'Validated XRechnung XML archive and checksum are required';
    END IF;
  ELSIF p_xrechnung_key IS NOT NULL OR p_hashes ? 'xrechnung' THEN
    RAISE EXCEPTION 'Unexpected electronic invoice for standard document';
  END IF;
  UPDATE public.billing_invoices SET status='issued',issued_at=now(),
    pdf_object_key=p_pdf_key,fodt_object_key=p_fodt_key,
    xrechnung_object_key=p_xrechnung_key,
    document_sha256=p_hashes,document_error_at=NULL,updated_at=now()
    WHERE id=p_id RETURNING * INTO v;
  INSERT INTO public.billing_events(invoice_id,actor_id,operation,details)
    VALUES(p_id,p_actor,'invoice_issued',jsonb_build_object('number',v.number,'hashes',p_hashes));
  RETURN v;
END $$;

DROP FUNCTION IF EXISTS public.billing_record_payment(uuid,uuid,bigint,date,text);
CREATE OR REPLACE FUNCTION public.billing_record_payment(
  p_id uuid, p_actor uuid, p_amount bigint, p_paid_on date, p_reference text,
  p_idempotency_key uuid
) RETURNS public.billing_payments LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE v public.billing_invoices%ROWTYPE;
  outstanding bigint; result public.billing_payments%ROWTYPE;
BEGIN
  IF p_idempotency_key IS NULL THEN RAISE EXCEPTION 'Payment request ID required'; END IF;
  SELECT * INTO v FROM public.billing_invoices WHERE id=p_id FOR UPDATE;
  IF NOT FOUND OR v.status<>'issued' THEN RAISE EXCEPTION 'Invoice must be issued'; END IF;
  SELECT * INTO result FROM public.billing_payments WHERE idempotency_key=p_idempotency_key;
  IF FOUND THEN
    IF result.invoice_id=p_id AND result.amount_cents=p_amount
       AND result.paid_on=p_paid_on AND result.reference=left(coalesce(p_reference,''),240) THEN
      RETURN result;
    END IF;
    RAISE EXCEPTION 'Payment request ID already used for another operation';
  END IF;
  SELECT v.total_cents-COALESCE(SUM(amount_cents),0) INTO outstanding
    FROM public.billing_payments WHERE invoice_id=p_id;
  IF p_amount<=0 OR p_amount>outstanding THEN RAISE EXCEPTION 'Invalid payment amount'; END IF;
  INSERT INTO public.billing_payments(invoice_id,amount_cents,paid_on,reference,created_by,idempotency_key)
    VALUES(p_id,p_amount,p_paid_on,left(coalesce(p_reference,''),240),p_actor,p_idempotency_key)
    RETURNING * INTO result;
  INSERT INTO public.billing_events(invoice_id,actor_id,operation,details)
    VALUES(p_id,p_actor,'payment_recorded',jsonb_build_object(
      'payment_id',result.id,'amount_cents',p_amount,'idempotency_key',p_idempotency_key));
  RETURN result;
END $$;

ALTER TABLE public.billing_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.billing_customers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.billing_sequences ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.billing_invoices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.billing_payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.billing_events ENABLE ROW LEVEL SECURITY;
-- No authenticated/anon policies: all data access is through the authenticated server domain.
REVOKE ALL ON FUNCTION public.billing_prepare_issue(uuid,uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.billing_finalize_issue(uuid,uuid,text,text,jsonb,text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.billing_record_payment(uuid,uuid,bigint,date,text,uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.billing_prepare_issue(uuid,uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.billing_finalize_issue(uuid,uuid,text,text,jsonb,text) TO service_role;
GRANT EXECUTE ON FUNCTION public.billing_record_payment(uuid,uuid,bigint,date,text,uuid) TO service_role;


-- MCP financial requests are separate from editorial approval requests.
CREATE TABLE IF NOT EXISTS public.billing_mcp_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  operation text NOT NULL CHECK (operation IN ('issue_invoice','record_payment')),
  invoice_id uuid NOT NULL REFERENCES public.billing_invoices(id) ON DELETE RESTRICT,
  payload jsonb NOT NULL DEFAULT '{}'::jsonb,
  requested_by uuid NOT NULL,
  client_id text NOT NULL,
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','processing','approved','rejected')),
  reviewed_by uuid,
  reviewed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS billing_mcp_review_idx ON public.billing_mcp_requests (status,created_at DESC);
ALTER TABLE public.billing_mcp_requests ENABLE ROW LEVEL SECURITY;
-- Payment and request approval must be committed in ONE PostgreSQL transaction.
CREATE OR REPLACE FUNCTION public.billing_approve_mcp_payment(
  p_request_id uuid, p_actor uuid
) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE req public.billing_mcp_requests%ROWTYPE;
  inv public.billing_invoices%ROWTYPE;
  amount bigint; paid_on date; paid bigint; payment_id uuid;
BEGIN
  SELECT * INTO req FROM public.billing_mcp_requests WHERE id=p_request_id FOR UPDATE;
  IF NOT FOUND OR req.status<>'pending' OR req.operation<>'record_payment' THEN
    RAISE EXCEPTION 'Payment review request unavailable';
  END IF;
  amount := (req.payload->>'amount_cents')::bigint;
  paid_on := (req.payload->>'paid_on')::date;
  SELECT * INTO inv FROM public.billing_invoices WHERE id=req.invoice_id FOR UPDATE;
  IF NOT FOUND OR inv.status<>'issued' THEN RAISE EXCEPTION 'Invoice not issued'; END IF;
  SELECT COALESCE(SUM(amount_cents),0) INTO paid FROM public.billing_payments WHERE invoice_id=inv.id;
  IF amount<=0 OR amount>inv.total_cents-paid THEN RAISE EXCEPTION 'Payment exceeds open balance'; END IF;
  INSERT INTO public.billing_payments(invoice_id,amount_cents,paid_on,reference,created_by)
    VALUES(inv.id,amount,paid_on,left(coalesce(req.payload->>'reference',''),240),p_actor)
    RETURNING id INTO payment_id;
  UPDATE public.billing_mcp_requests SET status='approved',reviewed_by=p_actor,reviewed_at=now() WHERE id=req.id;
  INSERT INTO public.billing_events(invoice_id,actor_id,operation,details)
    VALUES(inv.id,p_actor,'mcp_payment_approved',jsonb_build_object('payment_id',payment_id,'request_id',p_request_id));
  RETURN payment_id;
END $$;
REVOKE ALL ON FUNCTION public.billing_approve_mcp_payment(uuid,uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.billing_approve_mcp_payment(uuid,uuid) TO service_role;


-- One-time sequence alignment for pre-existing externally numbered invoices.
-- Refuses changes as soon as this module has reserved a number in that year.
CREATE OR REPLACE FUNCTION public.billing_seed_sequence(
  p_year integer, p_next bigint, p_actor uuid
) RETURNS bigint LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE current_value bigint; was_confirmed boolean;
BEGIN
  IF p_year<2000 OR p_year>2200 OR p_next<1 OR p_next>999999 THEN
    RAISE EXCEPTION 'Invalid invoice sequence seed';
  END IF;
  INSERT INTO public.billing_sequences(issue_year,next_value)
    VALUES(p_year,1) ON CONFLICT(issue_year) DO NOTHING;
  SELECT next_value,confirmed INTO current_value,was_confirmed FROM public.billing_sequences
    WHERE issue_year=p_year FOR UPDATE;
  IF was_confirmed THEN
    IF current_value=p_next THEN RETURN p_next; END IF;
    RAISE EXCEPTION 'Number series already confirmed; it cannot be reset';
  END IF;
  IF EXISTS(SELECT 1 FROM public.billing_invoices
      WHERE issue_date>=make_date(p_year,1,1)
        AND issue_date<make_date(p_year+1,1,1) AND number IS NOT NULL) THEN
    RAISE EXCEPTION 'This invoice year has already been used; sequence cannot be changed';
  END IF;
  UPDATE public.billing_sequences SET next_value=p_next,confirmed=true WHERE issue_year=p_year;
  INSERT INTO public.billing_events(actor_id,operation,details)
    VALUES(p_actor,'invoice_sequence_seeded',jsonb_build_object('year',p_year,'previous',current_value,'next',p_next));
  RETURN p_next;
END $$;
REVOKE ALL ON FUNCTION public.billing_seed_sequence(integer,bigint,uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.billing_seed_sequence(integer,bigint,uuid) TO service_role;


-- Durable append-only financial records. Corrections must be new linked events.
CREATE OR REPLACE FUNCTION public.billing_prevent_destructive_changes() RETURNS trigger
LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
BEGIN
  IF TG_TABLE_NAME='billing_invoices' THEN
    IF TG_OP='DELETE' AND OLD.status='draft' THEN
      RETURN OLD;
    END IF;
  END IF;
  RAISE EXCEPTION 'Financial records are append-only; use a formally linked correction';
END $$;
DROP TRIGGER IF EXISTS billing_invoice_prevent_delete ON public.billing_invoices;
CREATE TRIGGER billing_invoice_prevent_delete BEFORE DELETE ON public.billing_invoices
FOR EACH ROW EXECUTE FUNCTION public.billing_prevent_destructive_changes();
DROP TRIGGER IF EXISTS billing_payment_prevent_changes ON public.billing_payments;
CREATE TRIGGER billing_payment_prevent_changes BEFORE UPDATE OR DELETE ON public.billing_payments
FOR EACH ROW EXECUTE FUNCTION public.billing_prevent_destructive_changes();
DROP TRIGGER IF EXISTS billing_events_prevent_changes ON public.billing_events;
CREATE TRIGGER billing_events_prevent_changes BEFORE UPDATE OR DELETE ON public.billing_events
FOR EACH ROW EXECUTE FUNCTION public.billing_prevent_destructive_changes();


-- Actor-preserving audit for edits before an invoice is issued.
ALTER TABLE public.billing_settings ADD COLUMN IF NOT EXISTS updated_by uuid;
ALTER TABLE public.billing_customers ADD COLUMN IF NOT EXISTS created_by uuid;
ALTER TABLE public.billing_customers ADD COLUMN IF NOT EXISTS updated_by uuid;
ALTER TABLE public.billing_invoices ADD COLUMN IF NOT EXISTS updated_by uuid;

CREATE OR REPLACE FUNCTION public.billing_audit_edits() RETURNS trigger
LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
BEGIN
  IF TG_TABLE_NAME='billing_customers' THEN
    INSERT INTO public.billing_events(customer_id,actor_id,operation)
    VALUES (NEW.id,NEW.updated_by,CASE WHEN TG_OP='INSERT' THEN 'customer_created' ELSE 'customer_updated' END);
  ELSIF TG_TABLE_NAME='billing_invoices' THEN
    IF NEW.status='draft' THEN
      INSERT INTO public.billing_events(invoice_id,actor_id,operation)
      VALUES (NEW.id,NEW.updated_by,CASE WHEN TG_OP='INSERT' THEN 'draft_created' ELSE 'draft_updated' END);
    END IF;
  ELSIF TG_TABLE_NAME='billing_settings' THEN
    INSERT INTO public.billing_events(actor_id,operation,details)
    VALUES (NEW.updated_by,'seller_settings_updated',jsonb_build_object('tax_mode',NEW.tax_mode));
  END IF;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS billing_customer_audit ON public.billing_customers;
CREATE TRIGGER billing_customer_audit AFTER INSERT OR UPDATE ON public.billing_customers
FOR EACH ROW EXECUTE FUNCTION public.billing_audit_edits();
DROP TRIGGER IF EXISTS billing_draft_audit ON public.billing_invoices;
CREATE TRIGGER billing_draft_audit AFTER INSERT OR UPDATE ON public.billing_invoices
FOR EACH ROW EXECUTE FUNCTION public.billing_audit_edits();
DROP TRIGGER IF EXISTS billing_settings_audit ON public.billing_settings;
CREATE TRIGGER billing_settings_audit AFTER INSERT OR UPDATE ON public.billing_settings
FOR EACH ROW EXECUTE FUNCTION public.billing_audit_edits();


-- Permission-safe, aggregated payment totals for paginated invoice overviews.
CREATE OR REPLACE VIEW public.billing_invoice_balances
WITH (security_invoker = true) AS
SELECT invoice_id, SUM(amount_cents)::bigint AS paid_cents
FROM public.billing_payments
GROUP BY invoice_id;
REVOKE ALL ON public.billing_invoice_balances FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.billing_invoice_balances TO service_role;


-- Billing explicit role lockdown. This matches the independent migration.
REVOKE ALL PRIVILEGES ON TABLE
  public.billing_settings,
  public.billing_customers,
  public.billing_sequences,
  public.billing_invoices,
  public.billing_payments,
  public.billing_events,
  public.billing_mcp_requests
FROM PUBLIC, anon, authenticated;

GRANT ALL PRIVILEGES ON TABLE
  public.billing_settings,
  public.billing_customers,
  public.billing_sequences,
  public.billing_invoices,
  public.billing_payments,
  public.billing_events,
  public.billing_mcp_requests
TO service_role;

REVOKE ALL PRIVILEGES ON TABLE public.billing_invoice_balances
FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.billing_invoice_balances TO service_role;


-- Contact sender blocks: independent of the word filter, server-side only.
CREATE TABLE IF NOT EXISTS public.contact_sender_blocks (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  kind text NOT NULL CHECK (kind IN ('email', 'domain')),
  value text NOT NULL CHECK (length(value) BETWEEN 1 AND 254 AND value = lower(btrim(value))),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (kind, value),
  CHECK ((kind = 'email' AND value ~ '^[^@[:space:]]+@[^@[:space:]]+$')
    OR (kind = 'domain' AND value ~ '^[^@[:space:]]+$'))
);
ALTER TABLE public.contact_sender_blocks ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.contact_sender_blocks FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, DELETE ON TABLE public.contact_sender_blocks TO service_role;

-- A mutation and its audit event commit together. Only the server service role
-- can invoke this function; the route independently requires admin MFA.
CREATE OR REPLACE FUNCTION public.set_contact_sender_block(
  p_actor uuid, p_kind text, p_id uuid, p_blocked boolean
) RETURNS void LANGUAGE plpgsql SECURITY INVOKER SET search_path = '' AS $$
DECLARE
  v_email text;
  v_value text;
  v_rule uuid;
BEGIN
  IF p_actor IS NULL OR p_kind IS NULL OR p_kind NOT IN ('email', 'domain')
    OR p_id IS NULL OR p_blocked IS NULL THEN
    RAISE EXCEPTION 'Invalid sender block';
  END IF;
  IF p_blocked THEN
    SELECT lower(btrim(email)) INTO v_email FROM public.plugin_contact_requests WHERE id = p_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Contact request not found'; END IF;
    v_value := CASE WHEN p_kind = 'email' THEN v_email ELSE split_part(v_email, '@', 2) END;
    INSERT INTO public.contact_sender_blocks (kind, value) VALUES (p_kind, v_value)
      ON CONFLICT (kind, value) DO NOTHING RETURNING id INTO v_rule;
  ELSE
    DELETE FROM public.contact_sender_blocks WHERE id = p_id AND kind = p_kind RETURNING id INTO v_rule;
  END IF;
  IF v_rule IS NOT NULL THEN
    INSERT INTO public.plugin_admin_audit (actor, action, target, detail)
      VALUES (p_actor, CASE WHEN p_blocked THEN 'contact.sender_block' ELSE 'contact.sender_unblock' END,
        v_rule::text, jsonb_build_object('kind', p_kind));
  END IF;
END;
$$;
REVOKE ALL ON FUNCTION public.set_contact_sender_block(uuid, text, uuid, boolean) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.set_contact_sender_block(uuid, text, uuid, boolean) TO service_role;
),
  country_code text CHECK (country_code IS NULL OR country_code ~ '^[A-Z]{2}

CREATE TABLE IF NOT EXISTS public.plugin_releases (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  product_id uuid NOT NULL REFERENCES public.products(id) ON DELETE RESTRICT,
  version text NOT NULL CHECK (version ~ '^[0-9]+\.[0-9]+\.[0-9]+([-.][0-9A-Za-z.-]+)?$'),
  channel text NOT NULL DEFAULT 'stable' CHECK (channel IN ('stable', 'beta', 'alpha')),
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'validated', 'published', 'withdrawn')),
  title text,
  changelog text,
  release_notes text,
  git_commit_sha text CHECK (git_commit_sha IS NULL OR git_commit_sha ~ '^[a-f0-9]{7,64}$'),
  created_at timestamptz NOT NULL DEFAULT now(),
  validated_at timestamptz,
  published_at timestamptz,
  published_by uuid REFERENCES auth.users(id),
  withdrawn_at timestamptz
);

CREATE TABLE IF NOT EXISTS public.plugin_release_artifacts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  release_id uuid NOT NULL REFERENCES public.plugin_releases(id) ON DELETE RESTRICT,
  platform text NOT NULL CHECK (platform IN ('windows-x64', 'macos-arm64', 'macos-x64', 'linux-x64')),
  architecture text NOT NULL CHECK (architecture IN ('x64', 'arm64')),
  package_type text NOT NULL CHECK (package_type IN ('installer', 'vst3', 'au', 'standalone', 'bundle')),
  filename text NOT NULL CHECK (length(filename) BETWEEN 1 AND 255 AND position('/' in filename) = 0),
  storage_key text NOT NULL CHECK (storage_key LIKE 'releases/%' AND position('..' in storage_key) = 0),
  filesize_bytes bigint NOT NULL CHECK (filesize_bytes > 0),
  sha256 text NOT NULL CHECK (sha256 ~ '^[a-f0-9]{64}$'),
  signing_status text NOT NULL DEFAULT 'unsigned' CHECK (signing_status IN ('unsigned', 'signed', 'notarized')),
  validation_status text NOT NULL DEFAULT 'pending' CHECK (validation_status IN ('pending', 'validated', 'failed')),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (release_id, platform, package_type)
);

-- Anonymous download statistics: no account, licence or buyer reference.
CREATE TABLE IF NOT EXISTS public.plugin_download_events (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  product_id uuid NOT NULL REFERENCES public.products(id) ON DELETE RESTRICT,
  release_id uuid NOT NULL REFERENCES public.plugin_releases(id) ON DELETE RESTRICT,
  artifact_id uuid REFERENCES public.plugin_release_artifacts(id) ON DELETE SET NULL,
  platform text NOT NULL,
  channel text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Administrative mutations: who changed which record. No secrets, keys or hashes.
CREATE TABLE IF NOT EXISTS public.plugin_admin_audit (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  product_id uuid REFERENCES public.products(id) ON DELETE SET NULL,
  actor uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  action text NOT NULL,
  target text,
  detail jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Service-role-only product secrets. Kept out of public.products so the
-- Data API can never expose signing material or Stripe price IDs.
CREATE TABLE IF NOT EXISTS public.plugin_product_secrets (
  product_id uuid PRIMARY KEY REFERENCES public.products(id) ON DELETE CASCADE,
  stripe_price_id text,
  signing_key_cipher text,
  signing_public_key_hex text,
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- Backfill product ownership on pre-existing NEUROKORE rows.
DO $$
DECLARE
  nk uuid;
BEGIN
  SELECT id INTO nk FROM public.products WHERE slug = 'neurokore';

  ALTER TABLE public.plugin_licenses ADD COLUMN IF NOT EXISTS product_id uuid REFERENCES public.products(id);
  ALTER TABLE public.plugin_licenses ADD COLUMN IF NOT EXISTS license_format text DEFAULT 'v3';
  UPDATE public.plugin_licenses SET product_id = nk WHERE product_id IS NULL;
  ALTER TABLE public.plugin_licenses ALTER COLUMN product_id SET NOT NULL;
  UPDATE public.plugin_licenses SET license_format = 'v2' WHERE product_id = nk AND license_format = 'v3';

  ALTER TABLE public.plugin_orders ADD COLUMN IF NOT EXISTS product_id uuid REFERENCES public.products(id);
  UPDATE public.plugin_orders SET product_id = nk WHERE product_id IS NULL;
  ALTER TABLE public.plugin_orders ALTER COLUMN product_id SET NOT NULL;

  ALTER TABLE public.plugin_releases ADD COLUMN IF NOT EXISTS product_id uuid REFERENCES public.products(id);
  UPDATE public.plugin_releases SET product_id = nk WHERE product_id IS NULL;
  ALTER TABLE public.plugin_releases ALTER COLUMN product_id SET NOT NULL;

  ALTER TABLE public.plugin_download_events ADD COLUMN IF NOT EXISTS product_id uuid REFERENCES public.products(id);
  UPDATE public.plugin_download_events e SET product_id = r.product_id
    FROM public.plugin_releases r WHERE e.release_id = r.id AND e.product_id IS NULL;
  ALTER TABLE public.plugin_download_events ALTER COLUMN product_id SET NOT NULL;

  ALTER TABLE public.plugin_admin_audit ADD COLUMN IF NOT EXISTS product_id uuid REFERENCES public.products(id);
END $$;

-- Migrated audit tables got this FK without ON DELETE SET NULL. Recreate it
-- so deleting a product detaches the audit history instead of failing.
DO $$
DECLARE c_name text;
BEGIN
  FOR c_name IN
    SELECT conname FROM pg_constraint
    WHERE conrelid = 'public.plugin_admin_audit'::regclass
      AND contype = 'f'
      AND conkey = ARRAY[(SELECT attnum FROM pg_attribute
                          WHERE attrelid = 'public.plugin_admin_audit'::regclass
                            AND attname = 'product_id')]
  LOOP
    EXECUTE format('ALTER TABLE public.plugin_admin_audit DROP CONSTRAINT %I', c_name);
  END LOOP;
  ALTER TABLE public.plugin_admin_audit
    ADD CONSTRAINT plugin_admin_audit_product_id_fkey
    FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE SET NULL;
END $$;

-- One release per product/version/channel (replaces the old global unique).
ALTER TABLE public.plugin_releases DROP CONSTRAINT IF EXISTS neurokore_releases_version_channel_key;
ALTER TABLE public.plugin_releases DROP CONSTRAINT IF EXISTS plugin_releases_version_channel_key;
CREATE UNIQUE INDEX IF NOT EXISTS plugin_releases_product_version_channel_key
  ON public.plugin_releases (product_id, version, channel);

CREATE INDEX IF NOT EXISTS plugin_licenses_email_idx ON public.plugin_licenses (email);
CREATE INDEX IF NOT EXISTS plugin_licenses_product_idx ON public.plugin_licenses (product_id);
CREATE INDEX IF NOT EXISTS plugin_orders_product_idx ON public.plugin_orders (product_id);
CREATE INDEX IF NOT EXISTS plugin_releases_published_idx
  ON public.plugin_releases (product_id, channel, published_at DESC) WHERE status = 'published';
CREATE INDEX IF NOT EXISTS plugin_release_artifacts_release_idx
  ON public.plugin_release_artifacts (release_id);
CREATE INDEX IF NOT EXISTS plugin_download_events_created_idx
  ON public.plugin_download_events (created_at DESC);
CREATE INDEX IF NOT EXISTS plugin_admin_audit_created_idx
  ON public.plugin_admin_audit (created_at DESC);

ALTER TABLE public.plugin_licenses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_devices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_releases ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_release_artifacts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_download_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_admin_audit ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_product_secrets ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.plugin_licenses, public.plugin_devices, public.plugin_orders,
  public.plugin_releases, public.plugin_release_artifacts, public.plugin_download_events,
  public.plugin_admin_audit, public.plugin_product_secrets FROM PUBLIC, anon, authenticated;
GRANT ALL ON TABLE public.plugin_licenses, public.plugin_devices, public.plugin_orders,
  public.plugin_releases, public.plugin_release_artifacts, public.plugin_download_events,
  public.plugin_admin_audit, public.plugin_product_secrets TO service_role;
DO $$
BEGIN
  IF to_regclass('public.plugin_download_events_id_seq') IS NOT NULL THEN
    EXECUTE 'GRANT USAGE, SELECT ON SEQUENCE public.plugin_download_events_id_seq TO service_role';
  ELSIF to_regclass('public.neurokore_download_events_id_seq') IS NOT NULL THEN
    EXECUTE 'GRANT USAGE, SELECT ON SEQUENCE public.neurokore_download_events_id_seq TO service_role';
  END IF;
  IF to_regclass('public.plugin_admin_audit_id_seq') IS NOT NULL THEN
    EXECUTE 'GRANT USAGE, SELECT ON SEQUENCE public.plugin_admin_audit_id_seq TO service_role';
  ELSIF to_regclass('public.neurokore_admin_audit_id_seq') IS NOT NULL THEN
    EXECUTE 'GRANT USAGE, SELECT ON SEQUENCE public.neurokore_admin_audit_id_seq TO service_role';
  END IF;
END $$;

DROP FUNCTION IF EXISTS public.neurokore_activate(text, text);
DROP FUNCTION IF EXISTS public.neurokore_fulfill(uuid, text, text, text, text);
DROP FUNCTION IF EXISTS public.neurokore_publish_release(uuid, uuid);
DROP FUNCTION IF EXISTS public.neurokore_withdraw_release(uuid);
DROP FUNCTION IF EXISTS public.neurokore_public_releases();

CREATE OR REPLACE FUNCTION public.plugin_activate(p_key_hash text, p_device text, p_product_slug text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  p public.products;
  l public.plugin_licenses;
BEGIN
  SELECT * INTO p FROM public.products WHERE slug = p_product_slug AND kind = 'plugin';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Product unavailable';
  END IF;
  SELECT * INTO l FROM public.plugin_licenses
    WHERE key_hash = p_key_hash AND product_id = p.id FOR UPDATE;
  IF NOT FOUND OR l.revoked_at IS NOT NULL OR (l.expires_at IS NOT NULL AND l.expires_at <= now()) THEN
    RAISE EXCEPTION 'License unavailable';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.plugin_devices WHERE license_id = l.id AND device = p_device) THEN
    IF (SELECT count(*) FROM public.plugin_devices WHERE license_id = l.id) >= l.max_devices THEN
      RAISE EXCEPTION 'Device limit reached';
    END IF;
    INSERT INTO public.plugin_devices (license_id, device) VALUES (l.id, p_device);
  END IF;
  RETURN jsonb_build_object(
    'id', l.id, 'email', l.email, 'tier', l.tier, 'expires_at', l.expires_at,
    'license_format', l.license_format, 'product_slug', p.slug);
END;
$$;

CREATE OR REPLACE FUNCTION public.plugin_fulfill(p_order uuid, p_session text, p_intent text, p_key_hash text, p_key_cipher text)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  o public.plugin_orders;
  p public.products;
  result uuid;
BEGIN
  SELECT * INTO o FROM public.plugin_orders WHERE id = p_order FOR UPDATE;
  IF NOT FOUND OR o.stripe_session IS DISTINCT FROM p_session THEN
    RAISE EXCEPTION 'Order mismatch';
  END IF;
  -- Never issue a second licence for a deliberately cleared sandbox payment.
  IF o.test_deleted_at IS NOT NULL THEN
    RETURN NULL;
  END IF;
  -- Never mint a new key after a verified payment incident.
  IF o.payment_state IN ('refunded', 'partially_refunded', 'disputed', 'dispute_closed') THEN
    RETURN NULL;
  END IF;
  IF o.license_id IS NOT NULL THEN
    RETURN o.license_id;
  END IF;
  SELECT * INTO p FROM public.products WHERE id = o.product_id;
  INSERT INTO public.plugin_licenses (product_id, email, key_hash, key_cipher, tier, license_format, stripe_session)
  VALUES (o.product_id, o.email, p_key_hash, p_key_cipher, 'full', p.license_format, p_session)
  RETURNING id INTO result;
  UPDATE public.plugin_orders SET license_id = result, payment_intent = p_intent WHERE id = p_order;
  RETURN result;
END;
$$;


-- Delete only sandbox-purchased license secrets and device activations.
-- Keep the paid order with a tombstone so repeated webhooks cannot reissue a key.
CREATE OR REPLACE FUNCTION public.plugin_delete_sandbox_license(
  p_license uuid, p_product uuid, p_actor uuid
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  o public.plugin_orders;
  locked_license uuid;
BEGIN
  SELECT * INTO o
    FROM public.plugin_orders
    WHERE license_id = p_license AND product_id = p_product
    FOR UPDATE;
  IF NOT FOUND OR o.test_deleted_at IS NOT NULL
    OR o.price_id <> 'price_1UV6RMEP3z8hPITngA11NGBL'
    OR o.stripe_session IS NULL
    OR left(o.stripe_session, 8) <> 'cs_test_'
  THEN
    RAISE EXCEPTION 'Only NEUROKORE Stripe Sandbox purchases can be deleted';
  END IF;

  SELECT id INTO locked_license FROM public.plugin_licenses
    WHERE id = p_license AND product_id = p_product AND stripe_session = o.stripe_session
    FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Matching sandbox licence missing'; END IF;

  UPDATE public.plugin_orders
    SET license_id = NULL, test_deleted_at = now()
    WHERE id = o.id;
  DELETE FROM public.plugin_licenses WHERE id = p_license AND product_id = p_product;
  INSERT INTO public.plugin_admin_audit(actor, product_id, action, target, detail)
    VALUES (p_actor, p_product, 'license.sandbox.delete', p_license::text,
      jsonb_build_object('order_id', o.id, 'test_payment', true));
  RETURN true;
END;
$$;

CREATE OR REPLACE FUNCTION public.plugin_publish_release(p_release uuid, p_admin uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  r public.plugin_releases;
  total integer;
  ready integer;
BEGIN
  SELECT * INTO r FROM public.plugin_releases WHERE id = p_release FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Release not found';
  END IF;
  IF r.status NOT IN ('draft', 'validated', 'withdrawn') THEN
    RAISE EXCEPTION 'Release cannot be published from its current state';
  END IF;
  SELECT count(*) INTO total FROM public.plugin_release_artifacts WHERE release_id = r.id;
  SELECT count(*) INTO ready FROM public.plugin_release_artifacts
    WHERE release_id = r.id AND validation_status = 'validated';
  IF total = 0 OR ready <> total THEN
    RAISE EXCEPTION 'Release artifacts are incomplete or unvalidated';
  END IF;
  UPDATE public.plugin_releases
    SET status = 'published', published_at = now(), published_by = p_admin,
        withdrawn_at = NULL, validated_at = COALESCE(validated_at, now())
    WHERE id = r.id;
END;
$$;

CREATE OR REPLACE FUNCTION public.plugin_withdraw_release(p_release uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  UPDATE public.plugin_releases
    SET status = 'withdrawn', withdrawn_at = now()
    WHERE id = p_release AND status = 'published';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Release is not published';
  END IF;
END;
$$;

-- Deletes a product that has no licences or orders. Releases, artifacts and
-- download counters go with it; R2 objects are removed by the admin API.
CREATE OR REPLACE FUNCTION public.plugin_delete_product(p_product uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  is_public boolean;
BEGIN
  SELECT active INTO is_public FROM public.products WHERE id = p_product;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Product not found';
  END IF;
  IF COALESCE(is_public, false) THEN
    RAISE EXCEPTION 'Hide the product before deleting it';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.plugin_orders
    WHERE product_id = p_product AND license_id IS NOT NULL
  ) THEN
    RAISE EXCEPTION 'Product has paid orders';
  END IF;

  DELETE FROM public.plugin_download_events WHERE product_id = p_product;
  DELETE FROM public.plugin_release_artifacts
    WHERE release_id IN (SELECT id FROM public.plugin_releases WHERE product_id = p_product);
  DELETE FROM public.plugin_releases WHERE product_id = p_product;
  DELETE FROM public.plugin_devices
    WHERE license_id IN (SELECT id FROM public.plugin_licenses WHERE product_id = p_product);
  DELETE FROM public.plugin_licenses WHERE product_id = p_product;
  DELETE FROM public.plugin_orders WHERE product_id = p_product;
  DELETE FROM public.plugin_product_secrets WHERE product_id = p_product;
  DELETE FROM public.plugin_admin_audit WHERE product_id = p_product;
  DELETE FROM public.products WHERE id = p_product;
END;
$$;

-- Public catalogue: product page fields plus published release metadata and
-- artifact checksums. storage_key, price IDs and signing material never leave.
CREATE OR REPLACE FUNCTION public.plugin_public_catalog()
RETURNS jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = ''
STABLE
AS $$
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'id', p.id,
    'slug', p.slug,
    'title', p.title,
    'short_description', p.short_description,
    'description', p.description,
    'features', p.features,
    'system_requirements', p.system_requirements,
    'media', p.media,
    'pricing_mode', p.pricing_mode,
    'sales_enabled', p.sales_enabled,
    'demo_downloads_enabled', p.demo_downloads_enabled,
    'license_required', p.license_required,
    'default_channel', p.default_channel,
    'display_order', p.display_order,
    'releases', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'id', r.id,
        'version', r.version,
        'channel', r.channel,
        'title', r.title,
        'changelog', r.changelog,
        'release_notes', r.release_notes,
        'published_at', r.published_at,
        'artifacts', COALESCE((
          SELECT jsonb_agg(jsonb_build_object(
            'platform', a.platform,
            'architecture', a.architecture,
            'package_type', a.package_type,
            'filename', a.filename,
            'filesize_bytes', a.filesize_bytes,
            'sha256', a.sha256,
            'signing_status', a.signing_status
          ) ORDER BY a.platform, a.package_type)
          FROM public.plugin_release_artifacts a
          WHERE a.release_id = r.id AND a.validation_status = 'validated'
        ), '[]'::jsonb)
      ) ORDER BY r.published_at DESC)
      FROM public.plugin_releases r
      WHERE r.product_id = p.id AND r.status = 'published' AND r.withdrawn_at IS NULL
    ), '[]'::jsonb)
  ) ORDER BY p.display_order, p.title), '[]'::jsonb)
  FROM public.products p
  WHERE p.active = true AND p.kind = 'plugin' AND p.slug IS NOT NULL;
$$;

REVOKE ALL ON FUNCTION public.plugin_activate(text, text, text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_fulfill(uuid, text, text, text, text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_delete_sandbox_license(uuid, uuid, uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_publish_release(uuid, uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_withdraw_release(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_delete_product(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_public_catalog() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.plugin_activate(text, text, text) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_fulfill(uuid, text, text, text, text) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_delete_sandbox_license(uuid, uuid, uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_publish_release(uuid, uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_withdraw_release(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_delete_product(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_public_catalog() TO service_role;

-- ============================================================
-- Data API table grants (idempotent)
-- From 2026-10-30 Supabase no longer auto-grants new public tables to
-- anon / authenticated / service_role. RLS still filters rows.
-- Keep rate_limits and plugin_* service_role-only (already REVOKEd).
-- ============================================================
GRANT SELECT ON TABLE
  public.releases,
  public.gigs,
  public.gallery,
  public.bio,
  public.members,
  public.social_links,
  public.partners,
  public.site_config,
  public.music_highlights,
  public.merchandise,
  public.soundpacks,
  public.products,
  public.media_downloads,
  public.news_posts
TO anon;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE
  public.profiles,
  public.releases,
  public.gigs,
  public.gallery,
  public.bio,
  public.members,
  public.social_links,
  public.partners,
  public.site_config,
  public.api_secrets,
  public.music_highlights,
  public.merchandise,
  public.soundpacks,
  public.products,
  public.media_downloads,
  public.sync_jobs,
  public.analytics_events,
  public.news_posts
TO authenticated, service_role;

-- Defense in depth: even older Supabase projects may have broad default grants.
-- Anon and authenticated clients must never insert telemetry directly.
REVOKE INSERT ON TABLE public.analytics_events FROM PUBLIC, anon, authenticated;

-- Electronically submitted withdrawal declarations are business records, not
-- anonymous analytics. Only the server's service-role credential may access them.
CREATE TABLE IF NOT EXISTS public.plugin_withdrawal_notices (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL CHECK (length(name) BETWEEN 2 AND 160),
  email text NOT NULL,
  contract_details text NOT NULL CHECK (length(contract_details) BETWEEN 3 AND 500),
  locale text NOT NULL DEFAULT 'en' CHECK (locale IN ('en','de','uk','it','es','pt','ja','ko')),
  received_at timestamptz NOT NULL DEFAULT now(),
  customer_receipt_at timestamptz,
  provider_notice_at timestamptz
);
CREATE INDEX IF NOT EXISTS plugin_withdrawal_receipts_pending_idx
  ON public.plugin_withdrawal_notices (received_at)
  WHERE customer_receipt_at IS NULL OR provider_notice_at IS NULL;
ALTER TABLE public.plugin_withdrawal_notices ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.plugin_withdrawal_notices FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.plugin_withdrawal_notices TO service_role;


-- Betroffenenanfragen: track request status, not copies of sensitive exports.
-- Apply the canonical schema before using /admin/privacy.
CREATE TABLE IF NOT EXISTS public.privacy_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email text NOT NULL CHECK (length(email) BETWEEN 3 AND 254),
  request_type text NOT NULL DEFAULT 'access' CHECK (request_type IN ('access', 'erasure', 'rectification', 'portability', 'objection')),
  status text NOT NULL DEFAULT 'exported' CHECK (status IN ('open', 'exported', 'answered')),
  identity_verified_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  exported_at timestamptz,
  responded_at timestamptz,
  completed_by uuid REFERENCES auth.users(id) ON DELETE SET NULL
);
CREATE INDEX IF NOT EXISTS privacy_requests_created_at_idx ON public.privacy_requests (created_at DESC);
ALTER TABLE public.privacy_requests ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.privacy_requests FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.privacy_requests TO service_role;

-- Preserve the precise text shown during checkout for the contractual record.
ALTER TABLE public.plugin_orders ADD COLUMN IF NOT EXISTS terms_snapshot text;
ALTER TABLE public.plugin_orders ADD COLUMN IF NOT EXISTS licence_snapshot text;
ALTER TABLE public.plugin_orders ADD COLUMN IF NOT EXISTS terms_version text;
-- Record affirmative consent to purchase conditions independently of client-only UI state.
ALTER TABLE public.plugin_orders ADD COLUMN IF NOT EXISTS terms_accepted_at timestamptz;

-- NEUROKORE closed beta diagnostics. No free-text fields and no user/device IDs.
-- POST is allowed only through the Vercel server using service_role.
CREATE TABLE IF NOT EXISTS public.plugin_beta_diagnostics (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  schema_version integer NOT NULL DEFAULT 1 CHECK (schema_version = 1),
  plugin_version text NOT NULL CHECK (length(plugin_version) <= 24),
  event_code text NOT NULL CHECK (event_code IN ('session-start','js-error','promise-rejection','manual-test','native-timeout')),
  os_family text NOT NULL CHECK (os_family IN ('windows11','windows','macos','linux','other')),
  host_family text NOT NULL CHECK (host_family IN ('fl-studio','ableton','reaper','bitwig','cubase','studio-one','logic','pro-tools','reason','garageband','other')),
  plugin_format text NOT NULL CHECK (plugin_format IN ('vst3','au','standalone','other')),
  cpu_cores_bucket smallint NOT NULL CHECK (cpu_cores_bucket IN (2,4,8,16,32)),
  memory_gb_bucket smallint NOT NULL CHECK (memory_gb_bucket IN (8,16,32,64)),
  sample_rate integer NOT NULL CHECK (sample_rate IN (0,44100,48000,88200,96000,192000)),
  buffer_size integer NOT NULL CHECK (buffer_size BETWEEN 0 AND 8192),
  bundle text CHECK (bundle IS NULL OR bundle ~ '^[a-zA-Z0-9_-]{1,70}\.js$'),
  line_number integer CHECK (line_number IS NULL OR line_number BETWEEN 1 AND 100000)
);
CREATE INDEX IF NOT EXISTS plugin_beta_diagnostics_created_idx
  ON public.plugin_beta_diagnostics (created_at DESC);
CREATE INDEX IF NOT EXISTS plugin_beta_diagnostics_code_idx
  ON public.plugin_beta_diagnostics (event_code, created_at DESC);
ALTER TABLE public.plugin_beta_diagnostics ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.plugin_beta_diagnostics FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, DELETE ON TABLE public.plugin_beta_diagnostics TO service_role;


-- ============================================================
-- Stripe payment incident reconciliation (idempotent)
-- Webhook handlers never update licence/payment tables directly.
-- The service-role-only RPC serializes events against fulfilment.
-- ============================================================
ALTER TABLE public.plugin_orders
  ADD COLUMN IF NOT EXISTS test_deleted_at timestamptz,
  ADD COLUMN IF NOT EXISTS payment_state text NOT NULL DEFAULT 'pending',
  ADD COLUMN IF NOT EXISTS payment_state_at timestamptz,
  ADD COLUMN IF NOT EXISTS confirmation_attempts integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS confirmation_claimed_at timestamptz,
  ADD COLUMN IF NOT EXISTS confirmation_error_at timestamptz;

CREATE TABLE IF NOT EXISTS public.plugin_payment_events (
  event_id text PRIMARY KEY CHECK (event_id ~ '^evt_[A-Za-z0-9]+$'),
  order_id uuid NOT NULL REFERENCES public.plugin_orders(id) ON DELETE RESTRICT,
  event_type text NOT NULL,
  payment_state text NOT NULL,
  processed_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS plugin_payment_events_order_idx ON public.plugin_payment_events(order_id, processed_at DESC);
ALTER TABLE public.plugin_payment_events ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.plugin_payment_events FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT ON public.plugin_payment_events TO service_role;

-- State transitions must be serialized with the same row lock as licence issuance.
-- Disputed and fully refunded licences are blocked from future activations.
-- Offline perpetual certificates already installed cannot be recalled.
CREATE OR REPLACE FUNCTION public.plugin_record_payment_event(
  p_order uuid, p_session text, p_intent text, p_event_id text, p_event_type text, p_state text
) RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  o public.plugin_orders;
  state_after text;
BEGIN
  IF p_event_id !~ '^evt_[A-Za-z0-9]+$'
    OR p_state NOT IN ('refunded','partially_refunded','disputed','dispute_closed','failed','expired')
    OR p_event_type NOT IN ('charge.refunded','refund.updated','charge.dispute.created',
      'charge.dispute.closed','charge.dispute.updated','checkout.session.async_payment_failed',
      'checkout.session.expired')
  THEN
    RAISE EXCEPTION 'Unsupported payment event';
  END IF;
  SELECT * INTO o FROM public.plugin_orders WHERE id = p_order FOR UPDATE;
  IF NOT FOUND OR o.stripe_session IS DISTINCT FROM p_session
    OR o.test_deleted_at IS NOT NULL
    OR (p_intent IS NOT NULL AND o.payment_intent IS NOT NULL AND o.payment_intent <> p_intent)
  THEN
    RAISE EXCEPTION 'Payment order mismatch';
  END IF;
  IF EXISTS (SELECT 1 FROM public.plugin_payment_events WHERE event_id = p_event_id) THEN
    RETURN false;
  END IF;

  -- Never reverse a confirmed full refund just because Stripe delivers older events late.
  -- Never lift the conservative hold for a dispute from a later partial refund.
  state_after := CASE
    WHEN o.payment_state = 'refunded' THEN 'refunded'
    WHEN o.payment_state IN ('disputed','dispute_closed')
      AND p_state IN ('partially_refunded','failed','expired') THEN o.payment_state
    WHEN o.payment_state = 'partially_refunded' AND p_state IN ('failed','expired') THEN o.payment_state
    WHEN o.payment_state = 'paid' AND p_state IN ('failed','expired') THEN o.payment_state
    ELSE p_state
  END;
  UPDATE public.plugin_orders SET
    payment_intent = coalesce(payment_intent,p_intent),
    payment_state = state_after,
    payment_state_at = now()
  WHERE id = o.id;
  IF state_after IN ('refunded','disputed','dispute_closed') AND o.license_id IS NOT NULL THEN
    UPDATE public.plugin_licenses
      SET revoked_at = coalesce(revoked_at,now())
      WHERE id = o.license_id;
  END IF;
  INSERT INTO public.plugin_payment_events(event_id,order_id,event_type,payment_state)
    VALUES(p_event_id,o.id,p_event_type,state_after);
  RETURN true;
END;
$$;

CREATE OR REPLACE FUNCTION public.plugin_fulfill(
  p_order uuid, p_session text, p_intent text, p_key_hash text, p_key_cipher text
) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  o public.plugin_orders;
  p public.products;
  result uuid;
BEGIN
  SELECT * INTO o FROM public.plugin_orders WHERE id = p_order FOR UPDATE;
  IF NOT FOUND OR o.stripe_session IS DISTINCT FROM p_session
    OR (o.payment_intent IS NOT NULL AND o.payment_intent <> p_intent) THEN
    RAISE EXCEPTION 'Order mismatch';
  END IF;
  IF o.test_deleted_at IS NOT NULL OR o.payment_state NOT IN ('pending','paid') THEN
    RETURN NULL;
  END IF;
  IF o.license_id IS NOT NULL THEN
    RETURN o.license_id;
  END IF;
  SELECT * INTO p FROM public.products WHERE id = o.product_id;
  INSERT INTO public.plugin_licenses(product_id,email,key_hash,key_cipher,tier,license_format,stripe_session)
    VALUES(o.product_id,o.email,p_key_hash,p_key_cipher,'full',p.license_format,p_session)
    RETURNING id INTO result;
  UPDATE public.plugin_orders
    SET license_id=result,payment_intent=p_intent,payment_state='paid',payment_state_at=now()
    WHERE id=p_order;
  RETURN result;
END;
$$;

-- Prevent two deliveries from sending the same contract email simultaneously.
-- The Resend idempotency key remains the outer retry guard.
CREATE OR REPLACE FUNCTION public.plugin_claim_confirmation(p_order uuid)
RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE locked public.plugin_orders;
BEGIN
  SELECT * INTO locked FROM public.plugin_orders WHERE id=p_order FOR UPDATE;
  IF NOT FOUND OR locked.license_id IS NULL OR locked.payment_state <> 'paid'
    OR locked.test_deleted_at IS NOT NULL OR locked.confirmation_sent_at IS NOT NULL
    OR locked.confirmation_attempts >= 20
    OR (locked.confirmation_claimed_at IS NOT NULL
        AND locked.confirmation_claimed_at > now()-interval '2 minutes') THEN
    RETURN false;
  END IF;
  UPDATE public.plugin_orders SET
    confirmation_claimed_at=now(), confirmation_attempts=confirmation_attempts+1
    WHERE id=p_order;
  RETURN true;
END;
$$;
REVOKE ALL ON FUNCTION public.plugin_record_payment_event(uuid,text,text,text,text,text)
  FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.plugin_claim_confirmation(uuid)
  FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.plugin_fulfill(uuid,text,text,text,text)
  FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.plugin_record_payment_event(uuid,text,text,text,text,text) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_claim_confirmation(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_fulfill(uuid,text,text,text,text) TO service_role;


-- Private registration of trusted third-party OAuth clients.
-- The token must be issued by Supabase Auth and explicitly allowed here.
CREATE TABLE IF NOT EXISTS public.mcp_oauth_clients (
  client_id text PRIMARY KEY CHECK (client_id ~ '^[A-Za-z0-9._:-]{8,180}$'),
  provider text NOT NULL CHECK (provider IN ('claude','opencode','gemini','cursor','other')),
  display_name text NOT NULL CHECK (char_length(display_name) BETWEEN 2 AND 80),
  enabled boolean NOT NULL DEFAULT false,
  created_by uuid NOT NULL REFERENCES auth.users(id),
  updated_by uuid NOT NULL REFERENCES auth.users(id),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.mcp_oauth_clients ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.mcp_oauth_clients FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.mcp_oauth_clients TO service_role;

-- MFA-attested MCP grants: Supabase OAuth exchange creates a NEW AAL1 session,
-- even when the browser's approval session was verified at AAL2.
-- Keep MFA proof in a private, short-lived server-side grant; never weaken
-- the MFA check on the administrator's approval/verification actions.
CREATE TABLE IF NOT EXISTS public.mcp_oauth_mfa_grants (
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  client_id text NOT NULL REFERENCES public.mcp_oauth_clients(client_id) ON DELETE CASCADE,
  verified_at timestamptz NOT NULL DEFAULT now(),
  expires_at timestamptz NOT NULL DEFAULT (now() + interval '30 days'),
  PRIMARY KEY (user_id, client_id),
  CONSTRAINT mcp_oauth_mfa_grant_validity CHECK (expires_at > verified_at)
);
ALTER TABLE public.mcp_oauth_mfa_grants ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.mcp_oauth_mfa_grants FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.mcp_oauth_mfa_grants TO service_role;

-- Validate actual Supabase OAuth session and user consent before accepting
-- the signed OAuth JWT. AAL1 is expected for a separately created OAuth session,
-- but a live MFA-attested authorization MUST exist for the same user and client.
-- SQL SECURITY DEFINER reads private auth.sessions and auth.oauth_consents,
-- while only the server service role can execute the RPC.
CREATE OR REPLACE FUNCTION public.mcp_verify_oauth_mfa_grant(
  p_session_id uuid, p_user_id uuid, p_client_id text
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
      FROM auth.sessions s
      JOIN public.mcp_oauth_mfa_grants g
        ON g.user_id = s.user_id AND g.client_id = p_client_id
      JOIN auth.oauth_consents c
        ON c.user_id = s.user_id AND c.client_id = s.oauth_client_id
     WHERE s.id = p_session_id
       AND s.user_id = p_user_id
       AND s.oauth_client_id::text = p_client_id
       AND c.revoked_at IS NULL
       AND g.verified_at <= now()
       AND g.expires_at > now()
  );
$$;
REVOKE ALL ON FUNCTION public.mcp_verify_oauth_mfa_grant(uuid, uuid, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mcp_verify_oauth_mfa_grant(uuid, uuid, text) TO service_role;

-- MCP editorial change proposals. Neither anonymous nor logged-in visitors can read
-- this table through PostgREST. Only the server-side service role touches it.
-- No AI tool may write directly to public content tables.
CREATE TABLE IF NOT EXISTS public.mcp_content_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  collection text NOT NULL,
  operation text NOT NULL CHECK (operation IN ('create', 'update', 'delete', 'config')),
  target_id uuid,
  target_key text,
  changes jsonb NOT NULL,
  previous_hash text,
  previous_snapshot jsonb,
  requested_by uuid NOT NULL REFERENCES auth.users(id),
  client_id text NOT NULL,
  status text NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'applying', 'approved', 'rejected', 'conflict', 'failed')),
  created_at timestamptz NOT NULL DEFAULT now(),
  reviewed_at timestamptz,
  reviewed_by uuid REFERENCES auth.users(id),
  error text,
  CONSTRAINT mcp_target_check CHECK (
    (operation = 'create' AND target_id IS NULL AND target_key IS NULL AND previous_hash IS NULL AND previous_snapshot IS NULL)
    OR (operation IN ('update','delete') AND target_id IS NOT NULL AND target_key IS NULL AND previous_hash IS NOT NULL AND previous_snapshot IS NOT NULL)
    OR (operation = 'config' AND target_id IS NULL AND target_key IN ('hero','merchandise','translations') AND previous_hash IS NOT NULL AND previous_snapshot IS NOT NULL)
  )
);
-- Upgrade existing installations: allow separately reviewed editorial removal
-- while retaining the same mandatory target/snapshot requirement.
ALTER TABLE public.mcp_content_requests DROP CONSTRAINT IF EXISTS mcp_content_requests_operation_check;
ALTER TABLE public.mcp_content_requests ADD CONSTRAINT mcp_content_requests_operation_check
  CHECK (operation IN ('create','update','delete','config'));
ALTER TABLE public.mcp_content_requests DROP CONSTRAINT IF EXISTS mcp_target_check;
ALTER TABLE public.mcp_content_requests ADD CONSTRAINT mcp_target_check CHECK (
    (operation = 'create' AND target_id IS NULL AND target_key IS NULL AND previous_hash IS NULL AND previous_snapshot IS NULL)
    OR (operation IN ('update','delete') AND target_id IS NOT NULL AND target_key IS NULL AND previous_hash IS NOT NULL AND previous_snapshot IS NOT NULL)
    OR (operation = 'config' AND target_id IS NULL AND target_key IN ('hero','merchandise','translations') AND previous_hash IS NOT NULL AND previous_snapshot IS NOT NULL)
);
CREATE INDEX IF NOT EXISTS mcp_content_requests_queue_idx
  ON public.mcp_content_requests (status, created_at DESC);
ALTER TABLE public.mcp_content_requests ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.mcp_content_requests FROM PUBLIC, anon, authenticated;
GRANT ALL ON public.mcp_content_requests TO service_role;


-- OWASP A01 defense in depth: do not allow external OAuth access tokens to use
-- the existing admin role's broad PostgREST RLS policies directly. OAuth clients
-- have only our dedicated MCP endpoint, which checks the exact client ID + MFA,
-- applies a field allowlist, and queues all writes for separate human approval.
-- Normal Supabase login sessions (without client_id) remain unchanged.
-- This applies to every currently RLS-protected public table, including any
-- future table that has RLS enabled when the schema is next applied.
DO $mcp_oauth_isolation$
DECLARE r record;
BEGIN
  FOR r IN
    SELECT n.nspname AS schema_name, c.relname AS table_name
    FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'public'
      AND c.relkind IN ('r', 'p')
      AND c.relrowsecurity
  LOOP
    IF NOT EXISTS (
      SELECT 1 FROM pg_policies p
      WHERE p.schemaname = r.schema_name
        AND p.tablename = r.table_name
        AND p.policyname = 'Deny direct OAuth client table access'
    ) THEN
      EXECUTE format(
        'CREATE POLICY %I ON %I.%I AS RESTRICTIVE FOR ALL TO authenticated USING ((NULLIF(current_setting(''request.jwt.claims'', true), '''')::jsonb ->> %L) IS NULL) WITH CHECK ((NULLIF(current_setting(''request.jwt.claims'', true), '''')::jsonb ->> %L) IS NULL)',
        'Deny direct OAuth client table access',
        r.schema_name, r.table_name, 'client_id', 'client_id'
      );
    END IF;
  END LOOP;
END;
$mcp_oauth_isolation$;


-- Atomic apply prevents time-of-check/time-of-use races and double approvals.
-- Called exclusively by the server-side service_role after MFA + admin checks.
-- OWASP A01: table, columns and config keys are independently allowlisted.
CREATE OR REPLACE FUNCTION public.mcp_apply_content_request(
  p_request_id uuid, p_reviewer uuid
) RETURNS text
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $mcp_apply$
DECLARE
  proposed public.mcp_content_requests%ROWTYPE;
  field_name text;
  allowed_fields text[];
  columns_list text;
  new_row jsonb;
  old_row jsonb;
  old_value jsonb;
  new_value jsonb;
  result_id uuid;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = p_reviewer AND role = 'admin') THEN
    RAISE EXCEPTION 'Reviewer is not a current administrator';
  END IF;

  SELECT * INTO proposed FROM public.mcp_content_requests
    WHERE id = p_request_id FOR UPDATE;
  IF NOT FOUND OR proposed.status <> 'pending' THEN
    RETURN 'not_pending';
  END IF;
  IF proposed.changes IS NULL OR jsonb_typeof(proposed.changes) <> 'object' THEN
    RAISE EXCEPTION 'Invalid pending proposal';
  END IF;

  IF proposed.operation = 'config' THEN
    IF proposed.collection <> 'site_config'
      OR proposed.target_key NOT IN ('hero', 'merchandise', 'translations') THEN
      RAISE EXCEPTION 'Invalid configuration target';
    END IF;
    SELECT value INTO old_value FROM public.site_config
      WHERE key = proposed.target_key FOR UPDATE;
    IF NOT FOUND THEN old_value := NULL; END IF;
    IF jsonb_build_object('value', old_value) IS DISTINCT FROM proposed.previous_snapshot THEN
      UPDATE public.mcp_content_requests
        SET status='conflict', error='Site copy changed since this proposal',
            reviewed_at=now(), reviewed_by=p_reviewer
        WHERE id=p_request_id;
      RETURN 'conflict';
    END IF;

    IF proposed.target_key = 'hero' THEN
      allowed_fields := ARRAY['headline','tagline','ctaLabel','ctaUrl'];
    ELSIF proposed.target_key = 'merchandise' THEN
      allowed_fields := ARRAY['footerText','footerUrl'];
    ELSE
      allowed_fields := NULL; -- translation keys are validated by the API
    END IF;
    IF allowed_fields IS NOT NULL AND EXISTS (
      SELECT 1 FROM jsonb_object_keys(proposed.changes) key
      WHERE key <> ALL(allowed_fields)
    ) THEN
      RAISE EXCEPTION 'Forbidden config field';
    END IF;
    IF jsonb_typeof(old_value) IS DISTINCT FROM 'object' THEN
      new_value := '{}'::jsonb;
    ELSE
      new_value := old_value;
    END IF;

    IF proposed.target_key = 'translations' THEN
      FOR field_name IN SELECT jsonb_object_keys(proposed.changes) LOOP
        IF field_name IN ('__proto__','prototype','constructor') OR
           jsonb_typeof(proposed.changes -> field_name) <> 'object' THEN
          RAISE EXCEPTION 'Invalid translation patch';
        END IF;
        new_value := jsonb_set(
          new_value, ARRAY[field_name],
          (CASE WHEN jsonb_typeof(new_value -> field_name) = 'object'
             THEN new_value -> field_name ELSE '{}'::jsonb END)
             || (proposed.changes -> field_name), true
        );
      END LOOP;
    ELSE
      new_value := new_value || proposed.changes;
    END IF;
    INSERT INTO public.site_config (key, value, updated_at)
    VALUES (proposed.target_key, new_value, now())
    ON CONFLICT (key) DO UPDATE SET value=excluded.value, updated_at=excluded.updated_at;
  ELSE
    -- No SQL identifier may be accepted without appearing in this registry.
    CASE proposed.collection
      WHEN 'news_posts' THEN allowed_fields := ARRAY['title','slug','excerpt','body','link','cover_storage_path','cover_url','published_at','display_order','active'];
      WHEN 'gigs' THEN allowed_fields := ARRAY['title','event_date','venue','city','country','ticket_url','festival_name','description','gig_type','status','sold_out','supporting_artists','event_links','photo_storage_path','photo_url','active'];
      WHEN 'releases' THEN allowed_fields := ARRAY['title','type','release_date','description','cover_storage_path','cover_url','streaming_links','tracks','custom_links','artists','active','display_order'];
      WHEN 'bio' THEN allowed_fields := ARRAY['content','achievements','collabs'];
      WHEN 'members' THEN allowed_fields := ARRAY['name','role','bio','photo_storage_path','photo_url','display_order','active','membership_status'];
      WHEN 'gallery' THEN allowed_fields := ARRAY['alt','caption','display_order','active'];
      WHEN 'media_downloads' THEN allowed_fields := ARRAY['title','description','category','display_order','active'];
      WHEN 'partners' THEN allowed_fields := ARRAY['name','url','category','description','socials','display_order','active','logo_white'];
      WHEN 'social_links' THEN allowed_fields := ARRAY['platform','url','label','display_order','active'];
      WHEN 'music_highlights' THEN allowed_fields := ARRAY['title','youtube_url','description','display_order','active'];
      WHEN 'merchandise' THEN allowed_fields := ARRAY['title','external_url','display_order','active'];
      WHEN 'products' THEN allowed_fields := ARRAY['title','description','href','display_order','active'];
      WHEN 'soundpacks' THEN allowed_fields := ARRAY['title','description','format_description','license_notes','sample_count','display_order','active'];
      ELSE RAISE EXCEPTION 'Unsupported editorial collection';
    END CASE;
    -- Deliberately destructive operation: only enumerated editorial tables.
    -- Commerce records are excluded because they have order/license relations.
    IF proposed.operation = 'delete' THEN
      IF proposed.collection NOT IN (
        'news_posts','gigs','releases','bio','members','gallery','media_downloads',
        'partners','social_links','music_highlights','merchandise'
      ) THEN
        RAISE EXCEPTION 'Deletion unavailable for this collection';
      END IF;
      IF jsonb_typeof(proposed.changes -> 'reason') IS DISTINCT FROM 'string'
        OR (SELECT count(*) FROM jsonb_object_keys(proposed.changes)) <> 1
        OR char_length(btrim(proposed.changes ->> 'reason')) NOT BETWEEN 5 AND 500
      THEN
        RAISE EXCEPTION 'Invalid deletion reason';
      END IF;
      EXECUTE format('SELECT to_jsonb(t) FROM public.%I t WHERE id = $1 FOR UPDATE', proposed.collection)
        INTO old_row USING proposed.target_id;
      IF old_row IS NULL THEN
        UPDATE public.mcp_content_requests
          SET status='conflict', error='Content no longer exists',
              reviewed_at=now(), reviewed_by=p_reviewer
          WHERE id=p_request_id;
        RETURN 'conflict';
      END IF;
      IF jsonb_typeof(proposed.previous_snapshot) <> 'object'
        OR (proposed.previous_snapshot ->> 'id') IS DISTINCT FROM proposed.target_id::text
      THEN
        RAISE EXCEPTION 'Invalid deletion snapshot';
      END IF;
      FOR field_name IN SELECT unnest(allowed_fields) LOOP
        IF NOT (proposed.previous_snapshot ? field_name)
          OR (old_row -> field_name) IS DISTINCT FROM (proposed.previous_snapshot -> field_name)
        THEN
          UPDATE public.mcp_content_requests
            SET status='conflict', error='Content changed since deletion was proposed',
                reviewed_at=now(), reviewed_by=p_reviewer
            WHERE id=p_request_id;
          RETURN 'conflict';
        END IF;
      END LOOP;
      EXECUTE format('DELETE FROM public.%I WHERE id = $1 RETURNING id', proposed.collection)
        INTO result_id USING proposed.target_id;
      IF result_id IS NULL THEN RAISE EXCEPTION 'Content removal failed'; END IF;
      UPDATE public.mcp_content_requests
        SET status='approved', reviewed_at=now(), reviewed_by=p_reviewer, error=NULL
        WHERE id=p_request_id AND status='pending';
      IF NOT FOUND THEN RAISE EXCEPTION 'Approval status was not updated'; END IF;
      RETURN 'approved';
    END IF;
    IF EXISTS (
      SELECT 1 FROM jsonb_object_keys(proposed.changes) key
      WHERE key <> ALL(allowed_fields)
    ) THEN
      RAISE EXCEPTION 'Forbidden editorial field';
    END IF;
    IF proposed.operation = 'create' THEN
      IF proposed.collection IN ('bio','gallery','media_downloads','soundpacks') THEN
        RAISE EXCEPTION 'Creation disabled for this collection';
      END IF;
      -- No content is created before explicit MFA-backed administrator review.
      -- Once approved, every new editorial item is immediately published.
      -- Override old queued proposals containing active=false as well.
      -- Existing-record updates can still hide content explicitly.
      IF proposed.collection = 'releases' THEN
        new_row := proposed.changes || '{"active":true,"manually_edited":true}'::jsonb;
      ELSE
        new_row := proposed.changes || '{"active":true}'::jsonb;
      END IF;
    ELSIF proposed.operation = 'update' THEN
      new_row := proposed.changes;
      EXECUTE format(
        'SELECT to_jsonb(t) FROM public.%I t WHERE id = $1 FOR UPDATE',
        proposed.collection
      ) INTO old_row USING proposed.target_id;
      IF old_row IS NULL THEN
        UPDATE public.mcp_content_requests
          SET status='conflict', error='Content was deleted',
              reviewed_at=now(), reviewed_by=p_reviewer WHERE id=p_request_id;
        RETURN 'conflict';
      END IF;
      IF jsonb_typeof(proposed.previous_snapshot) <> 'object' THEN
        RAISE EXCEPTION 'Missing previous content snapshot';
      END IF;
      FOR field_name IN SELECT jsonb_object_keys(proposed.previous_snapshot) LOOP
        IF field_name <> 'id' AND field_name <> ALL(allowed_fields) THEN
          RAISE EXCEPTION 'Unexpected snapshot field';
        END IF;
        IF (old_row -> field_name) IS DISTINCT FROM
           (proposed.previous_snapshot -> field_name) THEN
          UPDATE public.mcp_content_requests
            SET status='conflict', error='Content changed since this proposal',
                reviewed_at=now(), reviewed_by=p_reviewer WHERE id=p_request_id;
          RETURN 'conflict';
        END IF;
      END LOOP;
      IF proposed.collection = 'releases' THEN
        new_row := new_row || '{"manually_edited":true}'::jsonb;
      END IF;
    ELSE
      RAISE EXCEPTION 'Invalid editorial operation';
    END IF;

    SELECT string_agg(format('%I', key), ',' ORDER BY key)
      INTO columns_list FROM jsonb_object_keys(new_row) key;
    IF columns_list IS NULL THEN RAISE EXCEPTION 'No editorial fields supplied'; END IF;
    IF proposed.operation = 'create' THEN
      EXECUTE format(
        'INSERT INTO public.%I (%s) SELECT %s FROM jsonb_populate_record(NULL::public.%I, $1) RETURNING id',
        proposed.collection, columns_list, columns_list, proposed.collection
      ) INTO result_id USING new_row;
    ELSE
      EXECUTE format(
        'UPDATE public.%I SET (%s) = (SELECT %s FROM jsonb_populate_record(NULL::public.%I, $1)) WHERE id = $2 RETURNING id',
        proposed.collection, columns_list, columns_list, proposed.collection
      ) INTO result_id USING new_row, proposed.target_id;
    END IF;
    IF result_id IS NULL THEN RAISE EXCEPTION 'Content write did not complete'; END IF;
  END IF;

  UPDATE public.mcp_content_requests
    SET status='approved', reviewed_at=now(), reviewed_by=p_reviewer, error=NULL
    WHERE id=p_request_id AND status='pending';
  IF NOT FOUND THEN RAISE EXCEPTION 'Approval status was not updated'; END IF;
  RETURN 'approved';
END
$mcp_apply$;
REVOKE ALL ON FUNCTION public.mcp_apply_content_request(uuid,uuid)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mcp_apply_content_request(uuid,uuid) TO service_role;


-- Atomic, full-list news sorting. Only the already-authenticated admin server
-- action can call this service-role-only function. Public reads remain unchanged.
CREATE OR REPLACE FUNCTION public.reorder_news_posts(
  p_ids uuid[], p_expected_ids uuid[]
) RETURNS text
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $reorder_news$
DECLARE
  current_ids uuid[];
  requested_count integer;
BEGIN
  requested_count := cardinality(p_ids);
  IF p_ids IS NULL OR p_expected_ids IS NULL
    OR requested_count IS NULL OR requested_count < 1 OR requested_count > 2000
    OR cardinality(p_expected_ids) <> requested_count
    OR array_position(p_ids, NULL) IS NOT NULL
    OR array_position(p_expected_ids, NULL) IS NOT NULL
  THEN
    RAISE EXCEPTION 'Invalid news order';
  END IF;

  IF (SELECT count(DISTINCT item) FROM unnest(p_ids) AS items(item)) <> requested_count
    OR (SELECT count(DISTINCT item) FROM unnest(p_expected_ids) AS items(item)) <> requested_count
  THEN
    RAISE EXCEPTION 'Duplicate news IDs';
  END IF;

  -- Serializes reorder with inserts, deletes and other reorders. Normal
  -- SELECTs on the public website are not blocked by this lock.
  LOCK TABLE public.news_posts IN SHARE ROW EXCLUSIVE MODE;
  SELECT array_agg(id ORDER BY display_order ASC NULLS LAST,
                                 published_at DESC NULLS LAST, id ASC)
    INTO current_ids FROM public.news_posts;

  IF current_ids IS DISTINCT FROM p_expected_ids THEN
    RAISE EXCEPTION 'News order changed. Reload the list and try again.';
  END IF;

  IF NOT (p_ids @> current_ids AND current_ids @> p_ids) THEN
    RAISE EXCEPTION 'News list has changed. Reload the list and try again.';
  END IF;

  UPDATE public.news_posts AS n
     SET display_order = requested.ordinal - 1,
         updated_at = now()
    FROM unnest(p_ids) WITH ORDINALITY AS requested(id, ordinal)
   WHERE n.id = requested.id;

  RETURN 'saved';
END
$reorder_news$;

REVOKE ALL ON FUNCTION public.reorder_news_posts(uuid[],uuid[])
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.reorder_news_posts(uuid[],uuid[]) TO service_role;


-- Production role hardening and targeted foreign-key indexes (2026-10-28).
-- Analytics ingestion and cleanup must use the server's service_role.
-- Public client roles do not need direct read/write of customer analytics.
REVOKE ALL ON TABLE public.analytics_events FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.analytics_events TO service_role;
-- The public product catalogue is read-only. Admin changes require an
-- authenticated admin and the existing RLS policies.
REVOKE INSERT, UPDATE, DELETE ON TABLE public.products FROM PUBLIC, anon;

-- These simple FK indexes are idempotent and contain no personal data themselves.
CREATE INDEX IF NOT EXISTS idx_mcp_content_requests_requested_by_fk ON public.mcp_content_requests (requested_by);
CREATE INDEX IF NOT EXISTS idx_mcp_content_requests_reviewed_by_fk ON public.mcp_content_requests (reviewed_by);
CREATE INDEX IF NOT EXISTS idx_mcp_oauth_clients_created_by_fk ON public.mcp_oauth_clients (created_by);
CREATE INDEX IF NOT EXISTS idx_mcp_oauth_clients_updated_by_fk ON public.mcp_oauth_clients (updated_by);
CREATE INDEX IF NOT EXISTS idx_mcp_oauth_mfa_grants_client_id_fk ON public.mcp_oauth_mfa_grants (client_id);
CREATE INDEX IF NOT EXISTS idx_plugin_admin_audit_actor_fk ON public.plugin_admin_audit (actor);
CREATE INDEX IF NOT EXISTS idx_plugin_admin_audit_product_id_fk ON public.plugin_admin_audit (product_id);
CREATE INDEX IF NOT EXISTS idx_plugin_download_events_artifact_id_fk ON public.plugin_download_events (artifact_id);
CREATE INDEX IF NOT EXISTS idx_plugin_download_events_release_id_fk ON public.plugin_download_events (release_id);
CREATE INDEX IF NOT EXISTS idx_plugin_download_events_product_id_fk ON public.plugin_download_events (product_id);
CREATE INDEX IF NOT EXISTS idx_plugin_licenses_created_by_fk ON public.plugin_licenses (created_by);
CREATE INDEX IF NOT EXISTS idx_plugin_orders_license_id_fk ON public.plugin_orders (license_id);
CREATE INDEX IF NOT EXISTS idx_plugin_orders_user_id_fk ON public.plugin_orders (user_id);
CREATE INDEX IF NOT EXISTS idx_plugin_releases_published_by_fk ON public.plugin_releases (published_by);
CREATE INDEX IF NOT EXISTS idx_privacy_requests_completed_by_fk ON public.privacy_requests (completed_by);
CREATE INDEX IF NOT EXISTS idx_privacy_requests_identity_verified_by_fk ON public.privacy_requests (identity_verified_by);
CREATE INDEX IF NOT EXISTS idx_sync_jobs_created_by_fk ON public.sync_jobs (created_by);


-- ============================================================
-- Billing domain: invoices for services sold by the actual seller.
-- Stripe Managed Payments / merchant-of-record sales remain external.
-- Changes are create-only/idempotent; no destructive migration.
-- ============================================================
CREATE TABLE IF NOT EXISTS public.billing_settings (
  id integer PRIMARY KEY DEFAULT 1 CHECK (id=1),
  seller_name text NOT NULL DEFAULT '',
  seller_street text NOT NULL DEFAULT '',
  seller_postal_code text NOT NULL DEFAULT '',
  seller_city text NOT NULL DEFAULT '',
  seller_country text NOT NULL DEFAULT 'DE',
  seller_tax_id text NOT NULL DEFAULT '',
  seller_email text NOT NULL DEFAULT '',
  seller_phone text NOT NULL DEFAULT '',
  seller_contact_name text NOT NULL DEFAULT '',
  seller_iban text NOT NULL DEFAULT '',
  seller_bic text NOT NULL DEFAULT '',
  tax_mode text NOT NULL DEFAULT 'unverified' CHECK (tax_mode IN ('unverified','small_business','vat_registered')),
  number_prefix text NOT NULL DEFAULT 'RE' CHECK (number_prefix ~ '^[A-Z]{2,8}$'),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.billing_customers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL CHECK (length(trim(name)) > 0),
  email text,
  street text NOT NULL DEFAULT '',
  postal_code text NOT NULL DEFAULT '',
  city text NOT NULL DEFAULT '',
  country text NOT NULL DEFAULT 'DE',
  vat_id text,
  buyer_reference text NOT NULL DEFAULT '',
  contact_name text,
  notes text,
  archived boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.billing_customers ADD COLUMN IF NOT EXISTS buyer_reference text NOT NULL DEFAULT '';
ALTER TABLE public.billing_settings ADD COLUMN IF NOT EXISTS seller_phone text NOT NULL DEFAULT '';
ALTER TABLE public.billing_settings ADD COLUMN IF NOT EXISTS seller_contact_name text NOT NULL DEFAULT '';
CREATE INDEX IF NOT EXISTS billing_customers_name_idx ON public.billing_customers (name);
CREATE TABLE IF NOT EXISTS public.billing_sequences (
  issue_year integer PRIMARY KEY CHECK (issue_year BETWEEN 2000 AND 2200),
  next_value bigint NOT NULL DEFAULT 1 CHECK (next_value BETWEEN 1 AND 1000000),
  confirmed boolean NOT NULL DEFAULT false
);
ALTER TABLE public.billing_sequences ADD COLUMN IF NOT EXISTS confirmed boolean NOT NULL DEFAULT false;
CREATE TABLE IF NOT EXISTS public.billing_invoices (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id uuid REFERENCES public.billing_customers(id) ON DELETE RESTRICT,
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','preparing','issued')),
  number text UNIQUE,
  issue_date date NOT NULL DEFAULT CURRENT_DATE,
  service_date date NOT NULL DEFAULT CURRENT_DATE,
  due_date date NOT NULL DEFAULT (CURRENT_DATE + 14),
  currency text NOT NULL DEFAULT 'EUR' CHECK (currency='EUR'),
  seller jsonb NOT NULL DEFAULT '{}'::jsonb,
  recipient jsonb NOT NULL DEFAULT '{}'::jsonb,
  lines jsonb NOT NULL DEFAULT '[]'::jsonb CHECK (jsonb_typeof(lines)='array'),
  tax_mode text NOT NULL DEFAULT 'unverified' CHECK (tax_mode IN ('unverified','small_business','vat_registered')),
  e_invoice_profile text NOT NULL DEFAULT 'none' CHECK (e_invoice_profile IN ('none','xrechnung')),
  buyer_reference text NOT NULL DEFAULT '',
  subtotal_cents bigint NOT NULL DEFAULT 0 CHECK (subtotal_cents >= 0),
  tax_cents bigint NOT NULL DEFAULT 0 CHECK (tax_cents >= 0),
  total_cents bigint NOT NULL DEFAULT 0 CHECK (total_cents >= 0),
  note text NOT NULL DEFAULT '',
  created_by uuid,
  issued_at timestamptz,
  pdf_object_key text,
  fodt_object_key text,
  xrechnung_object_key text,
  document_sha256 jsonb NOT NULL DEFAULT '{}'::jsonb,
  document_error_at timestamptz,
  revision integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT billing_invoice_xrechnung_archive CHECK (status <> 'issued' OR e_invoice_profile <> 'xrechnung' OR xrechnung_object_key IS NOT NULL),
  CONSTRAINT billing_invoice_state CHECK (
    (status='draft' AND number IS NULL AND issued_at IS NULL)
    OR (status='preparing' AND number IS NOT NULL AND issued_at IS NULL)
    OR (status='issued' AND number IS NOT NULL AND issued_at IS NOT NULL
       AND pdf_object_key IS NOT NULL AND fodt_object_key IS NOT NULL)
  )
);
ALTER TABLE public.billing_invoices ADD COLUMN IF NOT EXISTS e_invoice_profile text NOT NULL DEFAULT 'none';
ALTER TABLE public.billing_invoices ADD COLUMN IF NOT EXISTS buyer_reference text NOT NULL DEFAULT '';
ALTER TABLE public.billing_invoices ADD COLUMN IF NOT EXISTS xrechnung_object_key text;
CREATE INDEX IF NOT EXISTS billing_invoices_search_idx ON public.billing_invoices (created_at DESC);
CREATE INDEX IF NOT EXISTS billing_invoices_customer_idx ON public.billing_invoices (customer_id, created_at DESC);
CREATE TABLE IF NOT EXISTS public.billing_payments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  idempotency_key uuid NOT NULL DEFAULT gen_random_uuid(),
  invoice_id uuid NOT NULL REFERENCES public.billing_invoices(id) ON DELETE RESTRICT,
  amount_cents bigint NOT NULL CHECK (amount_cents > 0),
  paid_on date NOT NULL,
  reference text NOT NULL DEFAULT '',
  created_by uuid,
  created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.billing_payments ADD COLUMN IF NOT EXISTS idempotency_key uuid NOT NULL DEFAULT gen_random_uuid();
CREATE UNIQUE INDEX IF NOT EXISTS billing_payments_idempotency_idx ON public.billing_payments(idempotency_key);
CREATE INDEX IF NOT EXISTS billing_payments_invoice_idx ON public.billing_payments (invoice_id);
CREATE TABLE IF NOT EXISTS public.billing_events (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  invoice_id uuid REFERENCES public.billing_invoices(id) ON DELETE RESTRICT,
  customer_id uuid REFERENCES public.billing_customers(id) ON DELETE RESTRICT,
  actor_id uuid,
  operation text NOT NULL,
  details jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS billing_events_invoice_idx ON public.billing_events (invoice_id, created_at DESC);

-- Never mutate any committed document/amount after issuance, including via service role.
CREATE OR REPLACE FUNCTION public.billing_protect_issued() RETURNS trigger
LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
BEGIN
  IF OLD.status = 'issued' AND NEW IS DISTINCT FROM OLD THEN
    RAISE EXCEPTION 'An issued invoice is immutable; create a correction document';
  END IF;
  IF OLD.status = 'preparing' AND (
    NEW.customer_id IS DISTINCT FROM OLD.customer_id OR NEW.issue_date IS DISTINCT FROM OLD.issue_date
    OR NEW.service_date IS DISTINCT FROM OLD.service_date OR NEW.due_date IS DISTINCT FROM OLD.due_date
    OR NEW.lines IS DISTINCT FROM OLD.lines OR NEW.seller IS DISTINCT FROM OLD.seller
    OR NEW.recipient IS DISTINCT FROM OLD.recipient OR NEW.note IS DISTINCT FROM OLD.note
    OR NEW.tax_mode IS DISTINCT FROM OLD.tax_mode OR NEW.e_invoice_profile IS DISTINCT FROM OLD.e_invoice_profile
    OR NEW.buyer_reference IS DISTINCT FROM OLD.buyer_reference OR NEW.total_cents IS DISTINCT FROM OLD.total_cents
    OR NEW.subtotal_cents IS DISTINCT FROM OLD.subtotal_cents OR NEW.tax_cents IS DISTINCT FROM OLD.tax_cents
    OR NEW.number IS DISTINCT FROM OLD.number
  ) THEN
    RAISE EXCEPTION 'Preparing invoice content is frozen';
  END IF;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS billing_protect_issued_trigger ON public.billing_invoices;
CREATE TRIGGER billing_protect_issued_trigger BEFORE UPDATE ON public.billing_invoices
FOR EACH ROW EXECUTE FUNCTION public.billing_protect_issued();

CREATE OR REPLACE FUNCTION public.billing_prepare_issue(p_id uuid, p_actor uuid)
RETURNS public.billing_invoices LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE
  v public.billing_invoices%ROWTYPE;
  conf public.billing_settings%ROWTYPE;
  counter bigint;
  v_issue_year integer;
  v_confirmed boolean;
BEGIN
  SELECT * INTO v FROM public.billing_invoices WHERE id=p_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Invoice not found'; END IF;
  IF v.status IN ('preparing','issued') THEN RETURN v; END IF;
  IF v.status <> 'draft' THEN RAISE EXCEPTION 'Only a draft can be issued'; END IF;
  SELECT * INTO conf FROM public.billing_settings WHERE id=1;
  IF NOT FOUND OR conf.tax_mode='unverified' OR
     trim(conf.seller_name)='' OR trim(conf.seller_street)='' OR
     trim(conf.seller_postal_code)='' OR trim(conf.seller_city)='' OR
     trim(conf.seller_tax_id)='' THEN
    RAISE EXCEPTION 'Seller identity, address, tax identifier and tax mode must be configured';
  END IF;
  IF v.tax_mode <> conf.tax_mode THEN RAISE EXCEPTION 'Tax setting changed; review the draft'; END IF;
  -- The legal seller identity cannot silently change between preview and issuance.
  IF v.seller IS DISTINCT FROM jsonb_build_object(
      'name',conf.seller_name,'street',conf.seller_street,
      'postal_code',conf.seller_postal_code,'city',conf.seller_city,
      'country',conf.seller_country,'tax_id',conf.seller_tax_id,
      'email',conf.seller_email,'phone',conf.seller_phone,'contact_name',conf.seller_contact_name,
      'iban',conf.seller_iban,'bic',conf.seller_bic
  ) THEN
    RAISE EXCEPTION 'Seller details changed; save and review the draft again';
  END IF;
  IF v.total_cents<=0 OR jsonb_array_length(v.lines)=0 THEN
    RAISE EXCEPTION 'Cannot issue an empty invoice';
  END IF;
  IF nullif(trim(v.recipient->>'name'),'') IS NULL OR
     nullif(trim(v.recipient->>'street'),'') IS NULL OR
     nullif(trim(v.recipient->>'postal_code'),'') IS NULL OR
     nullif(trim(v.recipient->>'city'),'') IS NULL THEN
    RAISE EXCEPTION 'Recipient billing address is incomplete';
  END IF;
  v_issue_year := EXTRACT(YEAR FROM v.issue_date)::integer;
  INSERT INTO public.billing_sequences(issue_year,next_value)
    VALUES(v_issue_year,1) ON CONFLICT(issue_year) DO NOTHING;
  SELECT confirmed INTO v_confirmed FROM public.billing_sequences
    WHERE issue_year=v_issue_year FOR UPDATE;
  IF NOT COALESCE(v_confirmed,false) THEN
    RAISE EXCEPTION 'Confirm the invoice number series and prior external invoices before issuance';
  END IF;
  UPDATE public.billing_sequences SET next_value=next_value+1
    WHERE billing_sequences.issue_year=v_issue_year AND next_value<1000000
    RETURNING next_value-1 INTO counter;
  IF counter IS NULL THEN RAISE EXCEPTION 'Invoice number sequence exhausted'; END IF;
  UPDATE public.billing_invoices SET
    status='preparing',
    number=conf.number_prefix||'-'||v_issue_year||'-'||lpad(counter::text,6,'0'),
    revision=revision+1, updated_at=now()
    WHERE id=p_id RETURNING * INTO v;
  INSERT INTO public.billing_events(invoice_id,actor_id,operation,details)
    VALUES(p_id,p_actor,'invoice_number_reserved',jsonb_build_object('number',v.number));
  RETURN v;
END $$;

DROP FUNCTION IF EXISTS public.billing_finalize_issue(uuid,uuid,text,text,jsonb);
CREATE OR REPLACE FUNCTION public.billing_finalize_issue(
  p_id uuid, p_actor uuid, p_pdf_key text, p_fodt_key text, p_hashes jsonb,
  p_xrechnung_key text DEFAULT NULL
) RETURNS public.billing_invoices LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE v public.billing_invoices%ROWTYPE;
BEGIN
  SELECT * INTO v FROM public.billing_invoices WHERE id=p_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Invoice not found'; END IF;
  IF v.status='issued' THEN
    IF v.pdf_object_key=p_pdf_key AND v.fodt_object_key=p_fodt_key
       AND v.xrechnung_object_key IS NOT DISTINCT FROM p_xrechnung_key
       AND v.document_sha256=p_hashes THEN
      RETURN v;
    END IF;
    RAISE EXCEPTION 'Issued document archive cannot be modified';
  END IF;
  IF v.status<>'preparing' THEN RAISE EXCEPTION 'Invoice not preparing'; END IF;
  IF p_pdf_key IS DISTINCT FROM ('billing/'||p_id||'/'||v.number||'.pdf') OR
     p_fodt_key IS DISTINCT FROM ('billing/'||p_id||'/'||v.number||'.fodt') THEN
    RAISE EXCEPTION 'Unexpected document key';
  END IF;
  IF jsonb_typeof(p_hashes) IS DISTINCT FROM 'object'
     OR NOT COALESCE((p_hashes->>'pdf') ~ '^[0-9a-f]{64}$',false)
     OR NOT COALESCE((p_hashes->>'fodt') ~ '^[0-9a-f]{64}$',false)
     OR NOT COALESCE((p_hashes->>'odt') ~ '^[0-9a-f]{64}$',false) THEN
    RAISE EXCEPTION 'PDF, FODT and ODT SHA-256 checksums are required';
  END IF;
  IF v.e_invoice_profile='xrechnung' THEN
    IF p_xrechnung_key IS DISTINCT FROM ('billing/'||p_id||'/'||v.number||'.xml')
       OR NOT COALESCE((p_hashes->>'xrechnung') ~ '^[0-9a-f]{64}$',false) THEN
      RAISE EXCEPTION 'Validated XRechnung XML archive and checksum are required';
    END IF;
  ELSIF p_xrechnung_key IS NOT NULL OR p_hashes ? 'xrechnung' THEN
    RAISE EXCEPTION 'Unexpected electronic invoice for standard document';
  END IF;
  UPDATE public.billing_invoices SET status='issued',issued_at=now(),
    pdf_object_key=p_pdf_key,fodt_object_key=p_fodt_key,
    xrechnung_object_key=p_xrechnung_key,
    document_sha256=p_hashes,document_error_at=NULL,updated_at=now()
    WHERE id=p_id RETURNING * INTO v;
  INSERT INTO public.billing_events(invoice_id,actor_id,operation,details)
    VALUES(p_id,p_actor,'invoice_issued',jsonb_build_object('number',v.number,'hashes',p_hashes));
  RETURN v;
END $$;

DROP FUNCTION IF EXISTS public.billing_record_payment(uuid,uuid,bigint,date,text);
CREATE OR REPLACE FUNCTION public.billing_record_payment(
  p_id uuid, p_actor uuid, p_amount bigint, p_paid_on date, p_reference text,
  p_idempotency_key uuid
) RETURNS public.billing_payments LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE v public.billing_invoices%ROWTYPE;
  outstanding bigint; result public.billing_payments%ROWTYPE;
BEGIN
  IF p_idempotency_key IS NULL THEN RAISE EXCEPTION 'Payment request ID required'; END IF;
  SELECT * INTO v FROM public.billing_invoices WHERE id=p_id FOR UPDATE;
  IF NOT FOUND OR v.status<>'issued' THEN RAISE EXCEPTION 'Invoice must be issued'; END IF;
  SELECT * INTO result FROM public.billing_payments WHERE idempotency_key=p_idempotency_key;
  IF FOUND THEN
    IF result.invoice_id=p_id AND result.amount_cents=p_amount
       AND result.paid_on=p_paid_on AND result.reference=left(coalesce(p_reference,''),240) THEN
      RETURN result;
    END IF;
    RAISE EXCEPTION 'Payment request ID already used for another operation';
  END IF;
  SELECT v.total_cents-COALESCE(SUM(amount_cents),0) INTO outstanding
    FROM public.billing_payments WHERE invoice_id=p_id;
  IF p_amount<=0 OR p_amount>outstanding THEN RAISE EXCEPTION 'Invalid payment amount'; END IF;
  INSERT INTO public.billing_payments(invoice_id,amount_cents,paid_on,reference,created_by,idempotency_key)
    VALUES(p_id,p_amount,p_paid_on,left(coalesce(p_reference,''),240),p_actor,p_idempotency_key)
    RETURNING * INTO result;
  INSERT INTO public.billing_events(invoice_id,actor_id,operation,details)
    VALUES(p_id,p_actor,'payment_recorded',jsonb_build_object(
      'payment_id',result.id,'amount_cents',p_amount,'idempotency_key',p_idempotency_key));
  RETURN result;
END $$;

ALTER TABLE public.billing_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.billing_customers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.billing_sequences ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.billing_invoices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.billing_payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.billing_events ENABLE ROW LEVEL SECURITY;
-- No authenticated/anon policies: all data access is through the authenticated server domain.
REVOKE ALL ON FUNCTION public.billing_prepare_issue(uuid,uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.billing_finalize_issue(uuid,uuid,text,text,jsonb,text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.billing_record_payment(uuid,uuid,bigint,date,text,uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.billing_prepare_issue(uuid,uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.billing_finalize_issue(uuid,uuid,text,text,jsonb,text) TO service_role;
GRANT EXECUTE ON FUNCTION public.billing_record_payment(uuid,uuid,bigint,date,text,uuid) TO service_role;


-- MCP financial requests are separate from editorial approval requests.
CREATE TABLE IF NOT EXISTS public.billing_mcp_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  operation text NOT NULL CHECK (operation IN ('issue_invoice','record_payment')),
  invoice_id uuid NOT NULL REFERENCES public.billing_invoices(id) ON DELETE RESTRICT,
  payload jsonb NOT NULL DEFAULT '{}'::jsonb,
  requested_by uuid NOT NULL,
  client_id text NOT NULL,
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','processing','approved','rejected')),
  reviewed_by uuid,
  reviewed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS billing_mcp_review_idx ON public.billing_mcp_requests (status,created_at DESC);
ALTER TABLE public.billing_mcp_requests ENABLE ROW LEVEL SECURITY;
-- Payment and request approval must be committed in ONE PostgreSQL transaction.
CREATE OR REPLACE FUNCTION public.billing_approve_mcp_payment(
  p_request_id uuid, p_actor uuid
) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE req public.billing_mcp_requests%ROWTYPE;
  inv public.billing_invoices%ROWTYPE;
  amount bigint; paid_on date; paid bigint; payment_id uuid;
BEGIN
  SELECT * INTO req FROM public.billing_mcp_requests WHERE id=p_request_id FOR UPDATE;
  IF NOT FOUND OR req.status<>'pending' OR req.operation<>'record_payment' THEN
    RAISE EXCEPTION 'Payment review request unavailable';
  END IF;
  amount := (req.payload->>'amount_cents')::bigint;
  paid_on := (req.payload->>'paid_on')::date;
  SELECT * INTO inv FROM public.billing_invoices WHERE id=req.invoice_id FOR UPDATE;
  IF NOT FOUND OR inv.status<>'issued' THEN RAISE EXCEPTION 'Invoice not issued'; END IF;
  SELECT COALESCE(SUM(amount_cents),0) INTO paid FROM public.billing_payments WHERE invoice_id=inv.id;
  IF amount<=0 OR amount>inv.total_cents-paid THEN RAISE EXCEPTION 'Payment exceeds open balance'; END IF;
  INSERT INTO public.billing_payments(invoice_id,amount_cents,paid_on,reference,created_by)
    VALUES(inv.id,amount,paid_on,left(coalesce(req.payload->>'reference',''),240),p_actor)
    RETURNING id INTO payment_id;
  UPDATE public.billing_mcp_requests SET status='approved',reviewed_by=p_actor,reviewed_at=now() WHERE id=req.id;
  INSERT INTO public.billing_events(invoice_id,actor_id,operation,details)
    VALUES(inv.id,p_actor,'mcp_payment_approved',jsonb_build_object('payment_id',payment_id,'request_id',p_request_id));
  RETURN payment_id;
END $$;
REVOKE ALL ON FUNCTION public.billing_approve_mcp_payment(uuid,uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.billing_approve_mcp_payment(uuid,uuid) TO service_role;


-- One-time sequence alignment for pre-existing externally numbered invoices.
-- Refuses changes as soon as this module has reserved a number in that year.
CREATE OR REPLACE FUNCTION public.billing_seed_sequence(
  p_year integer, p_next bigint, p_actor uuid
) RETURNS bigint LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE current_value bigint; was_confirmed boolean;
BEGIN
  IF p_year<2000 OR p_year>2200 OR p_next<1 OR p_next>999999 THEN
    RAISE EXCEPTION 'Invalid invoice sequence seed';
  END IF;
  INSERT INTO public.billing_sequences(issue_year,next_value)
    VALUES(p_year,1) ON CONFLICT(issue_year) DO NOTHING;
  SELECT next_value,confirmed INTO current_value,was_confirmed FROM public.billing_sequences
    WHERE issue_year=p_year FOR UPDATE;
  IF was_confirmed THEN
    IF current_value=p_next THEN RETURN p_next; END IF;
    RAISE EXCEPTION 'Number series already confirmed; it cannot be reset';
  END IF;
  IF EXISTS(SELECT 1 FROM public.billing_invoices
      WHERE issue_date>=make_date(p_year,1,1)
        AND issue_date<make_date(p_year+1,1,1) AND number IS NOT NULL) THEN
    RAISE EXCEPTION 'This invoice year has already been used; sequence cannot be changed';
  END IF;
  UPDATE public.billing_sequences SET next_value=p_next,confirmed=true WHERE issue_year=p_year;
  INSERT INTO public.billing_events(actor_id,operation,details)
    VALUES(p_actor,'invoice_sequence_seeded',jsonb_build_object('year',p_year,'previous',current_value,'next',p_next));
  RETURN p_next;
END $$;
REVOKE ALL ON FUNCTION public.billing_seed_sequence(integer,bigint,uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.billing_seed_sequence(integer,bigint,uuid) TO service_role;


-- Durable append-only financial records. Corrections must be new linked events.
CREATE OR REPLACE FUNCTION public.billing_prevent_destructive_changes() RETURNS trigger
LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
BEGIN
  IF TG_TABLE_NAME='billing_invoices' THEN
    IF TG_OP='DELETE' AND OLD.status='draft' THEN
      RETURN OLD;
    END IF;
  END IF;
  RAISE EXCEPTION 'Financial records are append-only; use a formally linked correction';
END $$;
DROP TRIGGER IF EXISTS billing_invoice_prevent_delete ON public.billing_invoices;
CREATE TRIGGER billing_invoice_prevent_delete BEFORE DELETE ON public.billing_invoices
FOR EACH ROW EXECUTE FUNCTION public.billing_prevent_destructive_changes();
DROP TRIGGER IF EXISTS billing_payment_prevent_changes ON public.billing_payments;
CREATE TRIGGER billing_payment_prevent_changes BEFORE UPDATE OR DELETE ON public.billing_payments
FOR EACH ROW EXECUTE FUNCTION public.billing_prevent_destructive_changes();
DROP TRIGGER IF EXISTS billing_events_prevent_changes ON public.billing_events;
CREATE TRIGGER billing_events_prevent_changes BEFORE UPDATE OR DELETE ON public.billing_events
FOR EACH ROW EXECUTE FUNCTION public.billing_prevent_destructive_changes();


-- Actor-preserving audit for edits before an invoice is issued.
ALTER TABLE public.billing_settings ADD COLUMN IF NOT EXISTS updated_by uuid;
ALTER TABLE public.billing_customers ADD COLUMN IF NOT EXISTS created_by uuid;
ALTER TABLE public.billing_customers ADD COLUMN IF NOT EXISTS updated_by uuid;
ALTER TABLE public.billing_invoices ADD COLUMN IF NOT EXISTS updated_by uuid;

CREATE OR REPLACE FUNCTION public.billing_audit_edits() RETURNS trigger
LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
BEGIN
  IF TG_TABLE_NAME='billing_customers' THEN
    INSERT INTO public.billing_events(customer_id,actor_id,operation)
    VALUES (NEW.id,NEW.updated_by,CASE WHEN TG_OP='INSERT' THEN 'customer_created' ELSE 'customer_updated' END);
  ELSIF TG_TABLE_NAME='billing_invoices' THEN
    IF NEW.status='draft' THEN
      INSERT INTO public.billing_events(invoice_id,actor_id,operation)
      VALUES (NEW.id,NEW.updated_by,CASE WHEN TG_OP='INSERT' THEN 'draft_created' ELSE 'draft_updated' END);
    END IF;
  ELSIF TG_TABLE_NAME='billing_settings' THEN
    INSERT INTO public.billing_events(actor_id,operation,details)
    VALUES (NEW.updated_by,'seller_settings_updated',jsonb_build_object('tax_mode',NEW.tax_mode));
  END IF;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS billing_customer_audit ON public.billing_customers;
CREATE TRIGGER billing_customer_audit AFTER INSERT OR UPDATE ON public.billing_customers
FOR EACH ROW EXECUTE FUNCTION public.billing_audit_edits();
DROP TRIGGER IF EXISTS billing_draft_audit ON public.billing_invoices;
CREATE TRIGGER billing_draft_audit AFTER INSERT OR UPDATE ON public.billing_invoices
FOR EACH ROW EXECUTE FUNCTION public.billing_audit_edits();
DROP TRIGGER IF EXISTS billing_settings_audit ON public.billing_settings;
CREATE TRIGGER billing_settings_audit AFTER INSERT OR UPDATE ON public.billing_settings
FOR EACH ROW EXECUTE FUNCTION public.billing_audit_edits();


-- Permission-safe, aggregated payment totals for paginated invoice overviews.
CREATE OR REPLACE VIEW public.billing_invoice_balances
WITH (security_invoker = true) AS
SELECT invoice_id, SUM(amount_cents)::bigint AS paid_cents
FROM public.billing_payments
GROUP BY invoice_id;
REVOKE ALL ON public.billing_invoice_balances FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.billing_invoice_balances TO service_role;


-- Billing explicit role lockdown. This matches the independent migration.
REVOKE ALL PRIVILEGES ON TABLE
  public.billing_settings,
  public.billing_customers,
  public.billing_sequences,
  public.billing_invoices,
  public.billing_payments,
  public.billing_events,
  public.billing_mcp_requests
FROM PUBLIC, anon, authenticated;

GRANT ALL PRIVILEGES ON TABLE
  public.billing_settings,
  public.billing_customers,
  public.billing_sequences,
  public.billing_invoices,
  public.billing_payments,
  public.billing_events,
  public.billing_mcp_requests
TO service_role;

REVOKE ALL PRIVILEGES ON TABLE public.billing_invoice_balances
FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.billing_invoice_balances TO service_role;


-- Contact sender blocks: independent of the word filter, server-side only.
CREATE TABLE IF NOT EXISTS public.contact_sender_blocks (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  kind text NOT NULL CHECK (kind IN ('email', 'domain')),
  value text NOT NULL CHECK (length(value) BETWEEN 1 AND 254 AND value = lower(btrim(value))),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (kind, value),
  CHECK ((kind = 'email' AND value ~ '^[^@[:space:]]+@[^@[:space:]]+$')
    OR (kind = 'domain' AND value ~ '^[^@[:space:]]+$'))
);
ALTER TABLE public.contact_sender_blocks ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.contact_sender_blocks FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, DELETE ON TABLE public.contact_sender_blocks TO service_role;

-- A mutation and its audit event commit together. Only the server service role
-- can invoke this function; the route independently requires admin MFA.
CREATE OR REPLACE FUNCTION public.set_contact_sender_block(
  p_actor uuid, p_kind text, p_id uuid, p_blocked boolean
) RETURNS void LANGUAGE plpgsql SECURITY INVOKER SET search_path = '' AS $$
DECLARE
  v_email text;
  v_value text;
  v_rule uuid;
BEGIN
  IF p_actor IS NULL OR p_kind IS NULL OR p_kind NOT IN ('email', 'domain')
    OR p_id IS NULL OR p_blocked IS NULL THEN
    RAISE EXCEPTION 'Invalid sender block';
  END IF;
  IF p_blocked THEN
    SELECT lower(btrim(email)) INTO v_email FROM public.plugin_contact_requests WHERE id = p_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Contact request not found'; END IF;
    v_value := CASE WHEN p_kind = 'email' THEN v_email ELSE split_part(v_email, '@', 2) END;
    INSERT INTO public.contact_sender_blocks (kind, value) VALUES (p_kind, v_value)
      ON CONFLICT (kind, value) DO NOTHING RETURNING id INTO v_rule;
  ELSE
    DELETE FROM public.contact_sender_blocks WHERE id = p_id AND kind = p_kind RETURNING id INTO v_rule;
  END IF;
  IF v_rule IS NOT NULL THEN
    INSERT INTO public.plugin_admin_audit (actor, action, target, detail)
      VALUES (p_actor, CASE WHEN p_blocked THEN 'contact.sender_block' ELSE 'contact.sender_unblock' END,
        v_rule::text, jsonb_build_object('kind', p_kind));
  END IF;
END;
$$;
REVOKE ALL ON FUNCTION public.set_contact_sender_block(uuid, text, uuid, boolean) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.set_contact_sender_block(uuid, text, uuid, boolean) TO service_role;
),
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
AS $
BEGIN
  IF p_action NOT IN ('reviewed','dismissed')
      OR p_reason IS NULL OR length(btrim(p_reason)) NOT BETWEEN 5 AND 500
      OR p_actor IS NULL THEN
    RAISE EXCEPTION 'Invalid security review';
  END IF;
  UPDATE public.contact_security_events
     SET review_state = p_action, reviewed_at = now()
   WHERE id = p_event_id;
  IF NOT FOUND THEN
    RETURN false;
  END IF;
  INSERT INTO public.contact_security_audit(event_id,actor_id,oauth_client_id,action,reason)
    VALUES(p_event_id,p_actor,left(p_client,200),p_action,btrim(p_reason));
  RETURN true;
END;
$;
REVOKE ALL ON FUNCTION public.review_contact_security_event(uuid,text,text,uuid,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.review_contact_security_event(uuid,text,text,uuid,text) TO service_role;

CREATE INDEX IF NOT EXISTS plugin_orders_email_lookup_idx ON public.plugin_orders (lower(email), created_at DESC);

CREATE TABLE IF NOT EXISTS public.plugin_releases (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  product_id uuid NOT NULL REFERENCES public.products(id) ON DELETE RESTRICT,
  version text NOT NULL CHECK (version ~ '^[0-9]+\.[0-9]+\.[0-9]+([-.][0-9A-Za-z.-]+)?$'),
  channel text NOT NULL DEFAULT 'stable' CHECK (channel IN ('stable', 'beta', 'alpha')),
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'validated', 'published', 'withdrawn')),
  title text,
  changelog text,
  release_notes text,
  git_commit_sha text CHECK (git_commit_sha IS NULL OR git_commit_sha ~ '^[a-f0-9]{7,64}$'),
  created_at timestamptz NOT NULL DEFAULT now(),
  validated_at timestamptz,
  published_at timestamptz,
  published_by uuid REFERENCES auth.users(id),
  withdrawn_at timestamptz
);

CREATE TABLE IF NOT EXISTS public.plugin_release_artifacts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  release_id uuid NOT NULL REFERENCES public.plugin_releases(id) ON DELETE RESTRICT,
  platform text NOT NULL CHECK (platform IN ('windows-x64', 'macos-arm64', 'macos-x64', 'linux-x64')),
  architecture text NOT NULL CHECK (architecture IN ('x64', 'arm64')),
  package_type text NOT NULL CHECK (package_type IN ('installer', 'vst3', 'au', 'standalone', 'bundle')),
  filename text NOT NULL CHECK (length(filename) BETWEEN 1 AND 255 AND position('/' in filename) = 0),
  storage_key text NOT NULL CHECK (storage_key LIKE 'releases/%' AND position('..' in storage_key) = 0),
  filesize_bytes bigint NOT NULL CHECK (filesize_bytes > 0),
  sha256 text NOT NULL CHECK (sha256 ~ '^[a-f0-9]{64}$'),
  signing_status text NOT NULL DEFAULT 'unsigned' CHECK (signing_status IN ('unsigned', 'signed', 'notarized')),
  validation_status text NOT NULL DEFAULT 'pending' CHECK (validation_status IN ('pending', 'validated', 'failed')),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (release_id, platform, package_type)
);

-- Anonymous download statistics: no account, licence or buyer reference.
CREATE TABLE IF NOT EXISTS public.plugin_download_events (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  product_id uuid NOT NULL REFERENCES public.products(id) ON DELETE RESTRICT,
  release_id uuid NOT NULL REFERENCES public.plugin_releases(id) ON DELETE RESTRICT,
  artifact_id uuid REFERENCES public.plugin_release_artifacts(id) ON DELETE SET NULL,
  platform text NOT NULL,
  channel text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Administrative mutations: who changed which record. No secrets, keys or hashes.
CREATE TABLE IF NOT EXISTS public.plugin_admin_audit (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  product_id uuid REFERENCES public.products(id) ON DELETE SET NULL,
  actor uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  action text NOT NULL,
  target text,
  detail jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Service-role-only product secrets. Kept out of public.products so the
-- Data API can never expose signing material or Stripe price IDs.
CREATE TABLE IF NOT EXISTS public.plugin_product_secrets (
  product_id uuid PRIMARY KEY REFERENCES public.products(id) ON DELETE CASCADE,
  stripe_price_id text,
  signing_key_cipher text,
  signing_public_key_hex text,
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- Backfill product ownership on pre-existing NEUROKORE rows.
DO $$
DECLARE
  nk uuid;
BEGIN
  SELECT id INTO nk FROM public.products WHERE slug = 'neurokore';

  ALTER TABLE public.plugin_licenses ADD COLUMN IF NOT EXISTS product_id uuid REFERENCES public.products(id);
  ALTER TABLE public.plugin_licenses ADD COLUMN IF NOT EXISTS license_format text DEFAULT 'v3';
  UPDATE public.plugin_licenses SET product_id = nk WHERE product_id IS NULL;
  ALTER TABLE public.plugin_licenses ALTER COLUMN product_id SET NOT NULL;
  UPDATE public.plugin_licenses SET license_format = 'v2' WHERE product_id = nk AND license_format = 'v3';

  ALTER TABLE public.plugin_orders ADD COLUMN IF NOT EXISTS product_id uuid REFERENCES public.products(id);
  UPDATE public.plugin_orders SET product_id = nk WHERE product_id IS NULL;
  ALTER TABLE public.plugin_orders ALTER COLUMN product_id SET NOT NULL;

  ALTER TABLE public.plugin_releases ADD COLUMN IF NOT EXISTS product_id uuid REFERENCES public.products(id);
  UPDATE public.plugin_releases SET product_id = nk WHERE product_id IS NULL;
  ALTER TABLE public.plugin_releases ALTER COLUMN product_id SET NOT NULL;

  ALTER TABLE public.plugin_download_events ADD COLUMN IF NOT EXISTS product_id uuid REFERENCES public.products(id);
  UPDATE public.plugin_download_events e SET product_id = r.product_id
    FROM public.plugin_releases r WHERE e.release_id = r.id AND e.product_id IS NULL;
  ALTER TABLE public.plugin_download_events ALTER COLUMN product_id SET NOT NULL;

  ALTER TABLE public.plugin_admin_audit ADD COLUMN IF NOT EXISTS product_id uuid REFERENCES public.products(id);
END $$;

-- Migrated audit tables got this FK without ON DELETE SET NULL. Recreate it
-- so deleting a product detaches the audit history instead of failing.
DO $$
DECLARE c_name text;
BEGIN
  FOR c_name IN
    SELECT conname FROM pg_constraint
    WHERE conrelid = 'public.plugin_admin_audit'::regclass
      AND contype = 'f'
      AND conkey = ARRAY[(SELECT attnum FROM pg_attribute
                          WHERE attrelid = 'public.plugin_admin_audit'::regclass
                            AND attname = 'product_id')]
  LOOP
    EXECUTE format('ALTER TABLE public.plugin_admin_audit DROP CONSTRAINT %I', c_name);
  END LOOP;
  ALTER TABLE public.plugin_admin_audit
    ADD CONSTRAINT plugin_admin_audit_product_id_fkey
    FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE SET NULL;
END $$;

-- One release per product/version/channel (replaces the old global unique).
ALTER TABLE public.plugin_releases DROP CONSTRAINT IF EXISTS neurokore_releases_version_channel_key;
ALTER TABLE public.plugin_releases DROP CONSTRAINT IF EXISTS plugin_releases_version_channel_key;
CREATE UNIQUE INDEX IF NOT EXISTS plugin_releases_product_version_channel_key
  ON public.plugin_releases (product_id, version, channel);

CREATE INDEX IF NOT EXISTS plugin_licenses_email_idx ON public.plugin_licenses (email);
CREATE INDEX IF NOT EXISTS plugin_licenses_product_idx ON public.plugin_licenses (product_id);
CREATE INDEX IF NOT EXISTS plugin_orders_product_idx ON public.plugin_orders (product_id);
CREATE INDEX IF NOT EXISTS plugin_releases_published_idx
  ON public.plugin_releases (product_id, channel, published_at DESC) WHERE status = 'published';
CREATE INDEX IF NOT EXISTS plugin_release_artifacts_release_idx
  ON public.plugin_release_artifacts (release_id);
CREATE INDEX IF NOT EXISTS plugin_download_events_created_idx
  ON public.plugin_download_events (created_at DESC);
CREATE INDEX IF NOT EXISTS plugin_admin_audit_created_idx
  ON public.plugin_admin_audit (created_at DESC);

ALTER TABLE public.plugin_licenses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_devices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_releases ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_release_artifacts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_download_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_admin_audit ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plugin_product_secrets ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.plugin_licenses, public.plugin_devices, public.plugin_orders,
  public.plugin_releases, public.plugin_release_artifacts, public.plugin_download_events,
  public.plugin_admin_audit, public.plugin_product_secrets FROM PUBLIC, anon, authenticated;
GRANT ALL ON TABLE public.plugin_licenses, public.plugin_devices, public.plugin_orders,
  public.plugin_releases, public.plugin_release_artifacts, public.plugin_download_events,
  public.plugin_admin_audit, public.plugin_product_secrets TO service_role;
DO $$
BEGIN
  IF to_regclass('public.plugin_download_events_id_seq') IS NOT NULL THEN
    EXECUTE 'GRANT USAGE, SELECT ON SEQUENCE public.plugin_download_events_id_seq TO service_role';
  ELSIF to_regclass('public.neurokore_download_events_id_seq') IS NOT NULL THEN
    EXECUTE 'GRANT USAGE, SELECT ON SEQUENCE public.neurokore_download_events_id_seq TO service_role';
  END IF;
  IF to_regclass('public.plugin_admin_audit_id_seq') IS NOT NULL THEN
    EXECUTE 'GRANT USAGE, SELECT ON SEQUENCE public.plugin_admin_audit_id_seq TO service_role';
  ELSIF to_regclass('public.neurokore_admin_audit_id_seq') IS NOT NULL THEN
    EXECUTE 'GRANT USAGE, SELECT ON SEQUENCE public.neurokore_admin_audit_id_seq TO service_role';
  END IF;
END $$;

DROP FUNCTION IF EXISTS public.neurokore_activate(text, text);
DROP FUNCTION IF EXISTS public.neurokore_fulfill(uuid, text, text, text, text);
DROP FUNCTION IF EXISTS public.neurokore_publish_release(uuid, uuid);
DROP FUNCTION IF EXISTS public.neurokore_withdraw_release(uuid);
DROP FUNCTION IF EXISTS public.neurokore_public_releases();

CREATE OR REPLACE FUNCTION public.plugin_activate(p_key_hash text, p_device text, p_product_slug text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  p public.products;
  l public.plugin_licenses;
BEGIN
  SELECT * INTO p FROM public.products WHERE slug = p_product_slug AND kind = 'plugin';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Product unavailable';
  END IF;
  SELECT * INTO l FROM public.plugin_licenses
    WHERE key_hash = p_key_hash AND product_id = p.id FOR UPDATE;
  IF NOT FOUND OR l.revoked_at IS NOT NULL OR (l.expires_at IS NOT NULL AND l.expires_at <= now()) THEN
    RAISE EXCEPTION 'License unavailable';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.plugin_devices WHERE license_id = l.id AND device = p_device) THEN
    IF (SELECT count(*) FROM public.plugin_devices WHERE license_id = l.id) >= l.max_devices THEN
      RAISE EXCEPTION 'Device limit reached';
    END IF;
    INSERT INTO public.plugin_devices (license_id, device) VALUES (l.id, p_device);
  END IF;
  RETURN jsonb_build_object(
    'id', l.id, 'email', l.email, 'tier', l.tier, 'expires_at', l.expires_at,
    'license_format', l.license_format, 'product_slug', p.slug);
END;
$$;

CREATE OR REPLACE FUNCTION public.plugin_fulfill(p_order uuid, p_session text, p_intent text, p_key_hash text, p_key_cipher text)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  o public.plugin_orders;
  p public.products;
  result uuid;
BEGIN
  SELECT * INTO o FROM public.plugin_orders WHERE id = p_order FOR UPDATE;
  IF NOT FOUND OR o.stripe_session IS DISTINCT FROM p_session THEN
    RAISE EXCEPTION 'Order mismatch';
  END IF;
  -- Never issue a second licence for a deliberately cleared sandbox payment.
  IF o.test_deleted_at IS NOT NULL THEN
    RETURN NULL;
  END IF;
  -- Never mint a new key after a verified payment incident.
  IF o.payment_state IN ('refunded', 'partially_refunded', 'disputed', 'dispute_closed') THEN
    RETURN NULL;
  END IF;
  IF o.license_id IS NOT NULL THEN
    RETURN o.license_id;
  END IF;
  SELECT * INTO p FROM public.products WHERE id = o.product_id;
  INSERT INTO public.plugin_licenses (product_id, email, key_hash, key_cipher, tier, license_format, stripe_session)
  VALUES (o.product_id, o.email, p_key_hash, p_key_cipher, 'full', p.license_format, p_session)
  RETURNING id INTO result;
  UPDATE public.plugin_orders SET license_id = result, payment_intent = p_intent WHERE id = p_order;
  RETURN result;
END;
$$;


-- Delete only sandbox-purchased license secrets and device activations.
-- Keep the paid order with a tombstone so repeated webhooks cannot reissue a key.
CREATE OR REPLACE FUNCTION public.plugin_delete_sandbox_license(
  p_license uuid, p_product uuid, p_actor uuid
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  o public.plugin_orders;
  locked_license uuid;
BEGIN
  SELECT * INTO o
    FROM public.plugin_orders
    WHERE license_id = p_license AND product_id = p_product
    FOR UPDATE;
  IF NOT FOUND OR o.test_deleted_at IS NOT NULL
    OR o.price_id <> 'price_1UV6RMEP3z8hPITngA11NGBL'
    OR o.stripe_session IS NULL
    OR left(o.stripe_session, 8) <> 'cs_test_'
  THEN
    RAISE EXCEPTION 'Only NEUROKORE Stripe Sandbox purchases can be deleted';
  END IF;

  SELECT id INTO locked_license FROM public.plugin_licenses
    WHERE id = p_license AND product_id = p_product AND stripe_session = o.stripe_session
    FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Matching sandbox licence missing'; END IF;

  UPDATE public.plugin_orders
    SET license_id = NULL, test_deleted_at = now()
    WHERE id = o.id;
  DELETE FROM public.plugin_licenses WHERE id = p_license AND product_id = p_product;
  INSERT INTO public.plugin_admin_audit(actor, product_id, action, target, detail)
    VALUES (p_actor, p_product, 'license.sandbox.delete', p_license::text,
      jsonb_build_object('order_id', o.id, 'test_payment', true));
  RETURN true;
END;
$$;

CREATE OR REPLACE FUNCTION public.plugin_publish_release(p_release uuid, p_admin uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  r public.plugin_releases;
  total integer;
  ready integer;
BEGIN
  SELECT * INTO r FROM public.plugin_releases WHERE id = p_release FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Release not found';
  END IF;
  IF r.status NOT IN ('draft', 'validated', 'withdrawn') THEN
    RAISE EXCEPTION 'Release cannot be published from its current state';
  END IF;
  SELECT count(*) INTO total FROM public.plugin_release_artifacts WHERE release_id = r.id;
  SELECT count(*) INTO ready FROM public.plugin_release_artifacts
    WHERE release_id = r.id AND validation_status = 'validated';
  IF total = 0 OR ready <> total THEN
    RAISE EXCEPTION 'Release artifacts are incomplete or unvalidated';
  END IF;
  UPDATE public.plugin_releases
    SET status = 'published', published_at = now(), published_by = p_admin,
        withdrawn_at = NULL, validated_at = COALESCE(validated_at, now())
    WHERE id = r.id;
END;
$$;

CREATE OR REPLACE FUNCTION public.plugin_withdraw_release(p_release uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  UPDATE public.plugin_releases
    SET status = 'withdrawn', withdrawn_at = now()
    WHERE id = p_release AND status = 'published';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Release is not published';
  END IF;
END;
$$;

-- Deletes a product that has no licences or orders. Releases, artifacts and
-- download counters go with it; R2 objects are removed by the admin API.
CREATE OR REPLACE FUNCTION public.plugin_delete_product(p_product uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  is_public boolean;
BEGIN
  SELECT active INTO is_public FROM public.products WHERE id = p_product;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Product not found';
  END IF;
  IF COALESCE(is_public, false) THEN
    RAISE EXCEPTION 'Hide the product before deleting it';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.plugin_orders
    WHERE product_id = p_product AND license_id IS NOT NULL
  ) THEN
    RAISE EXCEPTION 'Product has paid orders';
  END IF;

  DELETE FROM public.plugin_download_events WHERE product_id = p_product;
  DELETE FROM public.plugin_release_artifacts
    WHERE release_id IN (SELECT id FROM public.plugin_releases WHERE product_id = p_product);
  DELETE FROM public.plugin_releases WHERE product_id = p_product;
  DELETE FROM public.plugin_devices
    WHERE license_id IN (SELECT id FROM public.plugin_licenses WHERE product_id = p_product);
  DELETE FROM public.plugin_licenses WHERE product_id = p_product;
  DELETE FROM public.plugin_orders WHERE product_id = p_product;
  DELETE FROM public.plugin_product_secrets WHERE product_id = p_product;
  DELETE FROM public.plugin_admin_audit WHERE product_id = p_product;
  DELETE FROM public.products WHERE id = p_product;
END;
$$;

-- Public catalogue: product page fields plus published release metadata and
-- artifact checksums. storage_key, price IDs and signing material never leave.
CREATE OR REPLACE FUNCTION public.plugin_public_catalog()
RETURNS jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = ''
STABLE
AS $$
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'id', p.id,
    'slug', p.slug,
    'title', p.title,
    'short_description', p.short_description,
    'description', p.description,
    'features', p.features,
    'system_requirements', p.system_requirements,
    'media', p.media,
    'pricing_mode', p.pricing_mode,
    'sales_enabled', p.sales_enabled,
    'demo_downloads_enabled', p.demo_downloads_enabled,
    'license_required', p.license_required,
    'default_channel', p.default_channel,
    'display_order', p.display_order,
    'releases', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'id', r.id,
        'version', r.version,
        'channel', r.channel,
        'title', r.title,
        'changelog', r.changelog,
        'release_notes', r.release_notes,
        'published_at', r.published_at,
        'artifacts', COALESCE((
          SELECT jsonb_agg(jsonb_build_object(
            'platform', a.platform,
            'architecture', a.architecture,
            'package_type', a.package_type,
            'filename', a.filename,
            'filesize_bytes', a.filesize_bytes,
            'sha256', a.sha256,
            'signing_status', a.signing_status
          ) ORDER BY a.platform, a.package_type)
          FROM public.plugin_release_artifacts a
          WHERE a.release_id = r.id AND a.validation_status = 'validated'
        ), '[]'::jsonb)
      ) ORDER BY r.published_at DESC)
      FROM public.plugin_releases r
      WHERE r.product_id = p.id AND r.status = 'published' AND r.withdrawn_at IS NULL
    ), '[]'::jsonb)
  ) ORDER BY p.display_order, p.title), '[]'::jsonb)
  FROM public.products p
  WHERE p.active = true AND p.kind = 'plugin' AND p.slug IS NOT NULL;
$$;

REVOKE ALL ON FUNCTION public.plugin_activate(text, text, text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_fulfill(uuid, text, text, text, text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_delete_sandbox_license(uuid, uuid, uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_publish_release(uuid, uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_withdraw_release(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_delete_product(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plugin_public_catalog() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.plugin_activate(text, text, text) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_fulfill(uuid, text, text, text, text) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_delete_sandbox_license(uuid, uuid, uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_publish_release(uuid, uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_withdraw_release(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_delete_product(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_public_catalog() TO service_role;

-- ============================================================
-- Data API table grants (idempotent)
-- From 2026-10-30 Supabase no longer auto-grants new public tables to
-- anon / authenticated / service_role. RLS still filters rows.
-- Keep rate_limits and plugin_* service_role-only (already REVOKEd).
-- ============================================================
GRANT SELECT ON TABLE
  public.releases,
  public.gigs,
  public.gallery,
  public.bio,
  public.members,
  public.social_links,
  public.partners,
  public.site_config,
  public.music_highlights,
  public.merchandise,
  public.soundpacks,
  public.products,
  public.media_downloads,
  public.news_posts
TO anon;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE
  public.profiles,
  public.releases,
  public.gigs,
  public.gallery,
  public.bio,
  public.members,
  public.social_links,
  public.partners,
  public.site_config,
  public.api_secrets,
  public.music_highlights,
  public.merchandise,
  public.soundpacks,
  public.products,
  public.media_downloads,
  public.sync_jobs,
  public.analytics_events,
  public.news_posts
TO authenticated, service_role;

-- Defense in depth: even older Supabase projects may have broad default grants.
-- Anon and authenticated clients must never insert telemetry directly.
REVOKE INSERT ON TABLE public.analytics_events FROM PUBLIC, anon, authenticated;

-- Electronically submitted withdrawal declarations are business records, not
-- anonymous analytics. Only the server's service-role credential may access them.
CREATE TABLE IF NOT EXISTS public.plugin_withdrawal_notices (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL CHECK (length(name) BETWEEN 2 AND 160),
  email text NOT NULL,
  contract_details text NOT NULL CHECK (length(contract_details) BETWEEN 3 AND 500),
  locale text NOT NULL DEFAULT 'en' CHECK (locale IN ('en','de','uk','it','es','pt','ja','ko')),
  received_at timestamptz NOT NULL DEFAULT now(),
  customer_receipt_at timestamptz,
  provider_notice_at timestamptz
);
CREATE INDEX IF NOT EXISTS plugin_withdrawal_receipts_pending_idx
  ON public.plugin_withdrawal_notices (received_at)
  WHERE customer_receipt_at IS NULL OR provider_notice_at IS NULL;
ALTER TABLE public.plugin_withdrawal_notices ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.plugin_withdrawal_notices FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.plugin_withdrawal_notices TO service_role;


-- Betroffenenanfragen: track request status, not copies of sensitive exports.
-- Apply the canonical schema before using /admin/privacy.
CREATE TABLE IF NOT EXISTS public.privacy_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email text NOT NULL CHECK (length(email) BETWEEN 3 AND 254),
  request_type text NOT NULL DEFAULT 'access' CHECK (request_type IN ('access', 'erasure', 'rectification', 'portability', 'objection')),
  status text NOT NULL DEFAULT 'exported' CHECK (status IN ('open', 'exported', 'answered')),
  identity_verified_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  exported_at timestamptz,
  responded_at timestamptz,
  completed_by uuid REFERENCES auth.users(id) ON DELETE SET NULL
);
CREATE INDEX IF NOT EXISTS privacy_requests_created_at_idx ON public.privacy_requests (created_at DESC);
ALTER TABLE public.privacy_requests ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.privacy_requests FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.privacy_requests TO service_role;

-- Preserve the precise text shown during checkout for the contractual record.
ALTER TABLE public.plugin_orders ADD COLUMN IF NOT EXISTS terms_snapshot text;
ALTER TABLE public.plugin_orders ADD COLUMN IF NOT EXISTS licence_snapshot text;
ALTER TABLE public.plugin_orders ADD COLUMN IF NOT EXISTS terms_version text;
-- Record affirmative consent to purchase conditions independently of client-only UI state.
ALTER TABLE public.plugin_orders ADD COLUMN IF NOT EXISTS terms_accepted_at timestamptz;

-- NEUROKORE closed beta diagnostics. No free-text fields and no user/device IDs.
-- POST is allowed only through the Vercel server using service_role.
CREATE TABLE IF NOT EXISTS public.plugin_beta_diagnostics (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  schema_version integer NOT NULL DEFAULT 1 CHECK (schema_version = 1),
  plugin_version text NOT NULL CHECK (length(plugin_version) <= 24),
  event_code text NOT NULL CHECK (event_code IN ('session-start','js-error','promise-rejection','manual-test','native-timeout')),
  os_family text NOT NULL CHECK (os_family IN ('windows11','windows','macos','linux','other')),
  host_family text NOT NULL CHECK (host_family IN ('fl-studio','ableton','reaper','bitwig','cubase','studio-one','logic','pro-tools','reason','garageband','other')),
  plugin_format text NOT NULL CHECK (plugin_format IN ('vst3','au','standalone','other')),
  cpu_cores_bucket smallint NOT NULL CHECK (cpu_cores_bucket IN (2,4,8,16,32)),
  memory_gb_bucket smallint NOT NULL CHECK (memory_gb_bucket IN (8,16,32,64)),
  sample_rate integer NOT NULL CHECK (sample_rate IN (0,44100,48000,88200,96000,192000)),
  buffer_size integer NOT NULL CHECK (buffer_size BETWEEN 0 AND 8192),
  bundle text CHECK (bundle IS NULL OR bundle ~ '^[a-zA-Z0-9_-]{1,70}\.js$'),
  line_number integer CHECK (line_number IS NULL OR line_number BETWEEN 1 AND 100000)
);
CREATE INDEX IF NOT EXISTS plugin_beta_diagnostics_created_idx
  ON public.plugin_beta_diagnostics (created_at DESC);
CREATE INDEX IF NOT EXISTS plugin_beta_diagnostics_code_idx
  ON public.plugin_beta_diagnostics (event_code, created_at DESC);
ALTER TABLE public.plugin_beta_diagnostics ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.plugin_beta_diagnostics FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, DELETE ON TABLE public.plugin_beta_diagnostics TO service_role;


-- ============================================================
-- Stripe payment incident reconciliation (idempotent)
-- Webhook handlers never update licence/payment tables directly.
-- The service-role-only RPC serializes events against fulfilment.
-- ============================================================
ALTER TABLE public.plugin_orders
  ADD COLUMN IF NOT EXISTS test_deleted_at timestamptz,
  ADD COLUMN IF NOT EXISTS payment_state text NOT NULL DEFAULT 'pending',
  ADD COLUMN IF NOT EXISTS payment_state_at timestamptz,
  ADD COLUMN IF NOT EXISTS confirmation_attempts integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS confirmation_claimed_at timestamptz,
  ADD COLUMN IF NOT EXISTS confirmation_error_at timestamptz;

CREATE TABLE IF NOT EXISTS public.plugin_payment_events (
  event_id text PRIMARY KEY CHECK (event_id ~ '^evt_[A-Za-z0-9]+$'),
  order_id uuid NOT NULL REFERENCES public.plugin_orders(id) ON DELETE RESTRICT,
  event_type text NOT NULL,
  payment_state text NOT NULL,
  processed_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS plugin_payment_events_order_idx ON public.plugin_payment_events(order_id, processed_at DESC);
ALTER TABLE public.plugin_payment_events ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.plugin_payment_events FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT ON public.plugin_payment_events TO service_role;

-- State transitions must be serialized with the same row lock as licence issuance.
-- Disputed and fully refunded licences are blocked from future activations.
-- Offline perpetual certificates already installed cannot be recalled.
CREATE OR REPLACE FUNCTION public.plugin_record_payment_event(
  p_order uuid, p_session text, p_intent text, p_event_id text, p_event_type text, p_state text
) RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  o public.plugin_orders;
  state_after text;
BEGIN
  IF p_event_id !~ '^evt_[A-Za-z0-9]+$'
    OR p_state NOT IN ('refunded','partially_refunded','disputed','dispute_closed','failed','expired')
    OR p_event_type NOT IN ('charge.refunded','refund.updated','charge.dispute.created',
      'charge.dispute.closed','charge.dispute.updated','checkout.session.async_payment_failed',
      'checkout.session.expired')
  THEN
    RAISE EXCEPTION 'Unsupported payment event';
  END IF;
  SELECT * INTO o FROM public.plugin_orders WHERE id = p_order FOR UPDATE;
  IF NOT FOUND OR o.stripe_session IS DISTINCT FROM p_session
    OR o.test_deleted_at IS NOT NULL
    OR (p_intent IS NOT NULL AND o.payment_intent IS NOT NULL AND o.payment_intent <> p_intent)
  THEN
    RAISE EXCEPTION 'Payment order mismatch';
  END IF;
  IF EXISTS (SELECT 1 FROM public.plugin_payment_events WHERE event_id = p_event_id) THEN
    RETURN false;
  END IF;

  -- Never reverse a confirmed full refund just because Stripe delivers older events late.
  -- Never lift the conservative hold for a dispute from a later partial refund.
  state_after := CASE
    WHEN o.payment_state = 'refunded' THEN 'refunded'
    WHEN o.payment_state IN ('disputed','dispute_closed')
      AND p_state IN ('partially_refunded','failed','expired') THEN o.payment_state
    WHEN o.payment_state = 'partially_refunded' AND p_state IN ('failed','expired') THEN o.payment_state
    WHEN o.payment_state = 'paid' AND p_state IN ('failed','expired') THEN o.payment_state
    ELSE p_state
  END;
  UPDATE public.plugin_orders SET
    payment_intent = coalesce(payment_intent,p_intent),
    payment_state = state_after,
    payment_state_at = now()
  WHERE id = o.id;
  IF state_after IN ('refunded','disputed','dispute_closed') AND o.license_id IS NOT NULL THEN
    UPDATE public.plugin_licenses
      SET revoked_at = coalesce(revoked_at,now())
      WHERE id = o.license_id;
  END IF;
  INSERT INTO public.plugin_payment_events(event_id,order_id,event_type,payment_state)
    VALUES(p_event_id,o.id,p_event_type,state_after);
  RETURN true;
END;
$$;

CREATE OR REPLACE FUNCTION public.plugin_fulfill(
  p_order uuid, p_session text, p_intent text, p_key_hash text, p_key_cipher text
) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  o public.plugin_orders;
  p public.products;
  result uuid;
BEGIN
  SELECT * INTO o FROM public.plugin_orders WHERE id = p_order FOR UPDATE;
  IF NOT FOUND OR o.stripe_session IS DISTINCT FROM p_session
    OR (o.payment_intent IS NOT NULL AND o.payment_intent <> p_intent) THEN
    RAISE EXCEPTION 'Order mismatch';
  END IF;
  IF o.test_deleted_at IS NOT NULL OR o.payment_state NOT IN ('pending','paid') THEN
    RETURN NULL;
  END IF;
  IF o.license_id IS NOT NULL THEN
    RETURN o.license_id;
  END IF;
  SELECT * INTO p FROM public.products WHERE id = o.product_id;
  INSERT INTO public.plugin_licenses(product_id,email,key_hash,key_cipher,tier,license_format,stripe_session)
    VALUES(o.product_id,o.email,p_key_hash,p_key_cipher,'full',p.license_format,p_session)
    RETURNING id INTO result;
  UPDATE public.plugin_orders
    SET license_id=result,payment_intent=p_intent,payment_state='paid',payment_state_at=now()
    WHERE id=p_order;
  RETURN result;
END;
$$;

-- Prevent two deliveries from sending the same contract email simultaneously.
-- The Resend idempotency key remains the outer retry guard.
CREATE OR REPLACE FUNCTION public.plugin_claim_confirmation(p_order uuid)
RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE locked public.plugin_orders;
BEGIN
  SELECT * INTO locked FROM public.plugin_orders WHERE id=p_order FOR UPDATE;
  IF NOT FOUND OR locked.license_id IS NULL OR locked.payment_state <> 'paid'
    OR locked.test_deleted_at IS NOT NULL OR locked.confirmation_sent_at IS NOT NULL
    OR locked.confirmation_attempts >= 20
    OR (locked.confirmation_claimed_at IS NOT NULL
        AND locked.confirmation_claimed_at > now()-interval '2 minutes') THEN
    RETURN false;
  END IF;
  UPDATE public.plugin_orders SET
    confirmation_claimed_at=now(), confirmation_attempts=confirmation_attempts+1
    WHERE id=p_order;
  RETURN true;
END;
$$;
REVOKE ALL ON FUNCTION public.plugin_record_payment_event(uuid,text,text,text,text,text)
  FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.plugin_claim_confirmation(uuid)
  FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.plugin_fulfill(uuid,text,text,text,text)
  FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.plugin_record_payment_event(uuid,text,text,text,text,text) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_claim_confirmation(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.plugin_fulfill(uuid,text,text,text,text) TO service_role;


-- Private registration of trusted third-party OAuth clients.
-- The token must be issued by Supabase Auth and explicitly allowed here.
CREATE TABLE IF NOT EXISTS public.mcp_oauth_clients (
  client_id text PRIMARY KEY CHECK (client_id ~ '^[A-Za-z0-9._:-]{8,180}$'),
  provider text NOT NULL CHECK (provider IN ('claude','opencode','gemini','cursor','other')),
  display_name text NOT NULL CHECK (char_length(display_name) BETWEEN 2 AND 80),
  enabled boolean NOT NULL DEFAULT false,
  created_by uuid NOT NULL REFERENCES auth.users(id),
  updated_by uuid NOT NULL REFERENCES auth.users(id),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.mcp_oauth_clients ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.mcp_oauth_clients FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.mcp_oauth_clients TO service_role;

-- MFA-attested MCP grants: Supabase OAuth exchange creates a NEW AAL1 session,
-- even when the browser's approval session was verified at AAL2.
-- Keep MFA proof in a private, short-lived server-side grant; never weaken
-- the MFA check on the administrator's approval/verification actions.
CREATE TABLE IF NOT EXISTS public.mcp_oauth_mfa_grants (
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  client_id text NOT NULL REFERENCES public.mcp_oauth_clients(client_id) ON DELETE CASCADE,
  verified_at timestamptz NOT NULL DEFAULT now(),
  expires_at timestamptz NOT NULL DEFAULT (now() + interval '30 days'),
  PRIMARY KEY (user_id, client_id),
  CONSTRAINT mcp_oauth_mfa_grant_validity CHECK (expires_at > verified_at)
);
ALTER TABLE public.mcp_oauth_mfa_grants ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.mcp_oauth_mfa_grants FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.mcp_oauth_mfa_grants TO service_role;

-- Validate actual Supabase OAuth session and user consent before accepting
-- the signed OAuth JWT. AAL1 is expected for a separately created OAuth session,
-- but a live MFA-attested authorization MUST exist for the same user and client.
-- SQL SECURITY DEFINER reads private auth.sessions and auth.oauth_consents,
-- while only the server service role can execute the RPC.
CREATE OR REPLACE FUNCTION public.mcp_verify_oauth_mfa_grant(
  p_session_id uuid, p_user_id uuid, p_client_id text
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
      FROM auth.sessions s
      JOIN public.mcp_oauth_mfa_grants g
        ON g.user_id = s.user_id AND g.client_id = p_client_id
      JOIN auth.oauth_consents c
        ON c.user_id = s.user_id AND c.client_id = s.oauth_client_id
     WHERE s.id = p_session_id
       AND s.user_id = p_user_id
       AND s.oauth_client_id::text = p_client_id
       AND c.revoked_at IS NULL
       AND g.verified_at <= now()
       AND g.expires_at > now()
  );
$$;
REVOKE ALL ON FUNCTION public.mcp_verify_oauth_mfa_grant(uuid, uuid, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mcp_verify_oauth_mfa_grant(uuid, uuid, text) TO service_role;

-- MCP editorial change proposals. Neither anonymous nor logged-in visitors can read
-- this table through PostgREST. Only the server-side service role touches it.
-- No AI tool may write directly to public content tables.
CREATE TABLE IF NOT EXISTS public.mcp_content_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  collection text NOT NULL,
  operation text NOT NULL CHECK (operation IN ('create', 'update', 'delete', 'config')),
  target_id uuid,
  target_key text,
  changes jsonb NOT NULL,
  previous_hash text,
  previous_snapshot jsonb,
  requested_by uuid NOT NULL REFERENCES auth.users(id),
  client_id text NOT NULL,
  status text NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'applying', 'approved', 'rejected', 'conflict', 'failed')),
  created_at timestamptz NOT NULL DEFAULT now(),
  reviewed_at timestamptz,
  reviewed_by uuid REFERENCES auth.users(id),
  error text,
  CONSTRAINT mcp_target_check CHECK (
    (operation = 'create' AND target_id IS NULL AND target_key IS NULL AND previous_hash IS NULL AND previous_snapshot IS NULL)
    OR (operation IN ('update','delete') AND target_id IS NOT NULL AND target_key IS NULL AND previous_hash IS NOT NULL AND previous_snapshot IS NOT NULL)
    OR (operation = 'config' AND target_id IS NULL AND target_key IN ('hero','merchandise','translations') AND previous_hash IS NOT NULL AND previous_snapshot IS NOT NULL)
  )
);
-- Upgrade existing installations: allow separately reviewed editorial removal
-- while retaining the same mandatory target/snapshot requirement.
ALTER TABLE public.mcp_content_requests DROP CONSTRAINT IF EXISTS mcp_content_requests_operation_check;
ALTER TABLE public.mcp_content_requests ADD CONSTRAINT mcp_content_requests_operation_check
  CHECK (operation IN ('create','update','delete','config'));
ALTER TABLE public.mcp_content_requests DROP CONSTRAINT IF EXISTS mcp_target_check;
ALTER TABLE public.mcp_content_requests ADD CONSTRAINT mcp_target_check CHECK (
    (operation = 'create' AND target_id IS NULL AND target_key IS NULL AND previous_hash IS NULL AND previous_snapshot IS NULL)
    OR (operation IN ('update','delete') AND target_id IS NOT NULL AND target_key IS NULL AND previous_hash IS NOT NULL AND previous_snapshot IS NOT NULL)
    OR (operation = 'config' AND target_id IS NULL AND target_key IN ('hero','merchandise','translations') AND previous_hash IS NOT NULL AND previous_snapshot IS NOT NULL)
);
CREATE INDEX IF NOT EXISTS mcp_content_requests_queue_idx
  ON public.mcp_content_requests (status, created_at DESC);
ALTER TABLE public.mcp_content_requests ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.mcp_content_requests FROM PUBLIC, anon, authenticated;
GRANT ALL ON public.mcp_content_requests TO service_role;


-- OWASP A01 defense in depth: do not allow external OAuth access tokens to use
-- the existing admin role's broad PostgREST RLS policies directly. OAuth clients
-- have only our dedicated MCP endpoint, which checks the exact client ID + MFA,
-- applies a field allowlist, and queues all writes for separate human approval.
-- Normal Supabase login sessions (without client_id) remain unchanged.
-- This applies to every currently RLS-protected public table, including any
-- future table that has RLS enabled when the schema is next applied.
DO $mcp_oauth_isolation$
DECLARE r record;
BEGIN
  FOR r IN
    SELECT n.nspname AS schema_name, c.relname AS table_name
    FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'public'
      AND c.relkind IN ('r', 'p')
      AND c.relrowsecurity
  LOOP
    IF NOT EXISTS (
      SELECT 1 FROM pg_policies p
      WHERE p.schemaname = r.schema_name
        AND p.tablename = r.table_name
        AND p.policyname = 'Deny direct OAuth client table access'
    ) THEN
      EXECUTE format(
        'CREATE POLICY %I ON %I.%I AS RESTRICTIVE FOR ALL TO authenticated USING ((NULLIF(current_setting(''request.jwt.claims'', true), '''')::jsonb ->> %L) IS NULL) WITH CHECK ((NULLIF(current_setting(''request.jwt.claims'', true), '''')::jsonb ->> %L) IS NULL)',
        'Deny direct OAuth client table access',
        r.schema_name, r.table_name, 'client_id', 'client_id'
      );
    END IF;
  END LOOP;
END;
$mcp_oauth_isolation$;


-- Atomic apply prevents time-of-check/time-of-use races and double approvals.
-- Called exclusively by the server-side service_role after MFA + admin checks.
-- OWASP A01: table, columns and config keys are independently allowlisted.
CREATE OR REPLACE FUNCTION public.mcp_apply_content_request(
  p_request_id uuid, p_reviewer uuid
) RETURNS text
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $mcp_apply$
DECLARE
  proposed public.mcp_content_requests%ROWTYPE;
  field_name text;
  allowed_fields text[];
  columns_list text;
  new_row jsonb;
  old_row jsonb;
  old_value jsonb;
  new_value jsonb;
  result_id uuid;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = p_reviewer AND role = 'admin') THEN
    RAISE EXCEPTION 'Reviewer is not a current administrator';
  END IF;

  SELECT * INTO proposed FROM public.mcp_content_requests
    WHERE id = p_request_id FOR UPDATE;
  IF NOT FOUND OR proposed.status <> 'pending' THEN
    RETURN 'not_pending';
  END IF;
  IF proposed.changes IS NULL OR jsonb_typeof(proposed.changes) <> 'object' THEN
    RAISE EXCEPTION 'Invalid pending proposal';
  END IF;

  IF proposed.operation = 'config' THEN
    IF proposed.collection <> 'site_config'
      OR proposed.target_key NOT IN ('hero', 'merchandise', 'translations') THEN
      RAISE EXCEPTION 'Invalid configuration target';
    END IF;
    SELECT value INTO old_value FROM public.site_config
      WHERE key = proposed.target_key FOR UPDATE;
    IF NOT FOUND THEN old_value := NULL; END IF;
    IF jsonb_build_object('value', old_value) IS DISTINCT FROM proposed.previous_snapshot THEN
      UPDATE public.mcp_content_requests
        SET status='conflict', error='Site copy changed since this proposal',
            reviewed_at=now(), reviewed_by=p_reviewer
        WHERE id=p_request_id;
      RETURN 'conflict';
    END IF;

    IF proposed.target_key = 'hero' THEN
      allowed_fields := ARRAY['headline','tagline','ctaLabel','ctaUrl'];
    ELSIF proposed.target_key = 'merchandise' THEN
      allowed_fields := ARRAY['footerText','footerUrl'];
    ELSE
      allowed_fields := NULL; -- translation keys are validated by the API
    END IF;
    IF allowed_fields IS NOT NULL AND EXISTS (
      SELECT 1 FROM jsonb_object_keys(proposed.changes) key
      WHERE key <> ALL(allowed_fields)
    ) THEN
      RAISE EXCEPTION 'Forbidden config field';
    END IF;
    IF jsonb_typeof(old_value) IS DISTINCT FROM 'object' THEN
      new_value := '{}'::jsonb;
    ELSE
      new_value := old_value;
    END IF;

    IF proposed.target_key = 'translations' THEN
      FOR field_name IN SELECT jsonb_object_keys(proposed.changes) LOOP
        IF field_name IN ('__proto__','prototype','constructor') OR
           jsonb_typeof(proposed.changes -> field_name) <> 'object' THEN
          RAISE EXCEPTION 'Invalid translation patch';
        END IF;
        new_value := jsonb_set(
          new_value, ARRAY[field_name],
          (CASE WHEN jsonb_typeof(new_value -> field_name) = 'object'
             THEN new_value -> field_name ELSE '{}'::jsonb END)
             || (proposed.changes -> field_name), true
        );
      END LOOP;
    ELSE
      new_value := new_value || proposed.changes;
    END IF;
    INSERT INTO public.site_config (key, value, updated_at)
    VALUES (proposed.target_key, new_value, now())
    ON CONFLICT (key) DO UPDATE SET value=excluded.value, updated_at=excluded.updated_at;
  ELSE
    -- No SQL identifier may be accepted without appearing in this registry.
    CASE proposed.collection
      WHEN 'news_posts' THEN allowed_fields := ARRAY['title','slug','excerpt','body','link','cover_storage_path','cover_url','published_at','display_order','active'];
      WHEN 'gigs' THEN allowed_fields := ARRAY['title','event_date','venue','city','country','ticket_url','festival_name','description','gig_type','status','sold_out','supporting_artists','event_links','photo_storage_path','photo_url','active'];
      WHEN 'releases' THEN allowed_fields := ARRAY['title','type','release_date','description','cover_storage_path','cover_url','streaming_links','tracks','custom_links','artists','active','display_order'];
      WHEN 'bio' THEN allowed_fields := ARRAY['content','achievements','collabs'];
      WHEN 'members' THEN allowed_fields := ARRAY['name','role','bio','photo_storage_path','photo_url','display_order','active','membership_status'];
      WHEN 'gallery' THEN allowed_fields := ARRAY['alt','caption','display_order','active'];
      WHEN 'media_downloads' THEN allowed_fields := ARRAY['title','description','category','display_order','active'];
      WHEN 'partners' THEN allowed_fields := ARRAY['name','url','category','description','socials','display_order','active','logo_white'];
      WHEN 'social_links' THEN allowed_fields := ARRAY['platform','url','label','display_order','active'];
      WHEN 'music_highlights' THEN allowed_fields := ARRAY['title','youtube_url','description','display_order','active'];
      WHEN 'merchandise' THEN allowed_fields := ARRAY['title','external_url','display_order','active'];
      WHEN 'products' THEN allowed_fields := ARRAY['title','description','href','display_order','active'];
      WHEN 'soundpacks' THEN allowed_fields := ARRAY['title','description','format_description','license_notes','sample_count','display_order','active'];
      ELSE RAISE EXCEPTION 'Unsupported editorial collection';
    END CASE;
    -- Deliberately destructive operation: only enumerated editorial tables.
    -- Commerce records are excluded because they have order/license relations.
    IF proposed.operation = 'delete' THEN
      IF proposed.collection NOT IN (
        'news_posts','gigs','releases','bio','members','gallery','media_downloads',
        'partners','social_links','music_highlights','merchandise'
      ) THEN
        RAISE EXCEPTION 'Deletion unavailable for this collection';
      END IF;
      IF jsonb_typeof(proposed.changes -> 'reason') IS DISTINCT FROM 'string'
        OR (SELECT count(*) FROM jsonb_object_keys(proposed.changes)) <> 1
        OR char_length(btrim(proposed.changes ->> 'reason')) NOT BETWEEN 5 AND 500
      THEN
        RAISE EXCEPTION 'Invalid deletion reason';
      END IF;
      EXECUTE format('SELECT to_jsonb(t) FROM public.%I t WHERE id = $1 FOR UPDATE', proposed.collection)
        INTO old_row USING proposed.target_id;
      IF old_row IS NULL THEN
        UPDATE public.mcp_content_requests
          SET status='conflict', error='Content no longer exists',
              reviewed_at=now(), reviewed_by=p_reviewer
          WHERE id=p_request_id;
        RETURN 'conflict';
      END IF;
      IF jsonb_typeof(proposed.previous_snapshot) <> 'object'
        OR (proposed.previous_snapshot ->> 'id') IS DISTINCT FROM proposed.target_id::text
      THEN
        RAISE EXCEPTION 'Invalid deletion snapshot';
      END IF;
      FOR field_name IN SELECT unnest(allowed_fields) LOOP
        IF NOT (proposed.previous_snapshot ? field_name)
          OR (old_row -> field_name) IS DISTINCT FROM (proposed.previous_snapshot -> field_name)
        THEN
          UPDATE public.mcp_content_requests
            SET status='conflict', error='Content changed since deletion was proposed',
                reviewed_at=now(), reviewed_by=p_reviewer
            WHERE id=p_request_id;
          RETURN 'conflict';
        END IF;
      END LOOP;
      EXECUTE format('DELETE FROM public.%I WHERE id = $1 RETURNING id', proposed.collection)
        INTO result_id USING proposed.target_id;
      IF result_id IS NULL THEN RAISE EXCEPTION 'Content removal failed'; END IF;
      UPDATE public.mcp_content_requests
        SET status='approved', reviewed_at=now(), reviewed_by=p_reviewer, error=NULL
        WHERE id=p_request_id AND status='pending';
      IF NOT FOUND THEN RAISE EXCEPTION 'Approval status was not updated'; END IF;
      RETURN 'approved';
    END IF;
    IF EXISTS (
      SELECT 1 FROM jsonb_object_keys(proposed.changes) key
      WHERE key <> ALL(allowed_fields)
    ) THEN
      RAISE EXCEPTION 'Forbidden editorial field';
    END IF;
    IF proposed.operation = 'create' THEN
      IF proposed.collection IN ('bio','gallery','media_downloads','soundpacks') THEN
        RAISE EXCEPTION 'Creation disabled for this collection';
      END IF;
      -- No content is created before explicit MFA-backed administrator review.
      -- Once approved, every new editorial item is immediately published.
      -- Override old queued proposals containing active=false as well.
      -- Existing-record updates can still hide content explicitly.
      IF proposed.collection = 'releases' THEN
        new_row := proposed.changes || '{"active":true,"manually_edited":true}'::jsonb;
      ELSE
        new_row := proposed.changes || '{"active":true}'::jsonb;
      END IF;
    ELSIF proposed.operation = 'update' THEN
      new_row := proposed.changes;
      EXECUTE format(
        'SELECT to_jsonb(t) FROM public.%I t WHERE id = $1 FOR UPDATE',
        proposed.collection
      ) INTO old_row USING proposed.target_id;
      IF old_row IS NULL THEN
        UPDATE public.mcp_content_requests
          SET status='conflict', error='Content was deleted',
              reviewed_at=now(), reviewed_by=p_reviewer WHERE id=p_request_id;
        RETURN 'conflict';
      END IF;
      IF jsonb_typeof(proposed.previous_snapshot) <> 'object' THEN
        RAISE EXCEPTION 'Missing previous content snapshot';
      END IF;
      FOR field_name IN SELECT jsonb_object_keys(proposed.previous_snapshot) LOOP
        IF field_name <> 'id' AND field_name <> ALL(allowed_fields) THEN
          RAISE EXCEPTION 'Unexpected snapshot field';
        END IF;
        IF (old_row -> field_name) IS DISTINCT FROM
           (proposed.previous_snapshot -> field_name) THEN
          UPDATE public.mcp_content_requests
            SET status='conflict', error='Content changed since this proposal',
                reviewed_at=now(), reviewed_by=p_reviewer WHERE id=p_request_id;
          RETURN 'conflict';
        END IF;
      END LOOP;
      IF proposed.collection = 'releases' THEN
        new_row := new_row || '{"manually_edited":true}'::jsonb;
      END IF;
    ELSE
      RAISE EXCEPTION 'Invalid editorial operation';
    END IF;

    SELECT string_agg(format('%I', key), ',' ORDER BY key)
      INTO columns_list FROM jsonb_object_keys(new_row) key;
    IF columns_list IS NULL THEN RAISE EXCEPTION 'No editorial fields supplied'; END IF;
    IF proposed.operation = 'create' THEN
      EXECUTE format(
        'INSERT INTO public.%I (%s) SELECT %s FROM jsonb_populate_record(NULL::public.%I, $1) RETURNING id',
        proposed.collection, columns_list, columns_list, proposed.collection
      ) INTO result_id USING new_row;
    ELSE
      EXECUTE format(
        'UPDATE public.%I SET (%s) = (SELECT %s FROM jsonb_populate_record(NULL::public.%I, $1)) WHERE id = $2 RETURNING id',
        proposed.collection, columns_list, columns_list, proposed.collection
      ) INTO result_id USING new_row, proposed.target_id;
    END IF;
    IF result_id IS NULL THEN RAISE EXCEPTION 'Content write did not complete'; END IF;
  END IF;

  UPDATE public.mcp_content_requests
    SET status='approved', reviewed_at=now(), reviewed_by=p_reviewer, error=NULL
    WHERE id=p_request_id AND status='pending';
  IF NOT FOUND THEN RAISE EXCEPTION 'Approval status was not updated'; END IF;
  RETURN 'approved';
END
$mcp_apply$;
REVOKE ALL ON FUNCTION public.mcp_apply_content_request(uuid,uuid)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mcp_apply_content_request(uuid,uuid) TO service_role;


-- Atomic, full-list news sorting. Only the already-authenticated admin server
-- action can call this service-role-only function. Public reads remain unchanged.
CREATE OR REPLACE FUNCTION public.reorder_news_posts(
  p_ids uuid[], p_expected_ids uuid[]
) RETURNS text
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $reorder_news$
DECLARE
  current_ids uuid[];
  requested_count integer;
BEGIN
  requested_count := cardinality(p_ids);
  IF p_ids IS NULL OR p_expected_ids IS NULL
    OR requested_count IS NULL OR requested_count < 1 OR requested_count > 2000
    OR cardinality(p_expected_ids) <> requested_count
    OR array_position(p_ids, NULL) IS NOT NULL
    OR array_position(p_expected_ids, NULL) IS NOT NULL
  THEN
    RAISE EXCEPTION 'Invalid news order';
  END IF;

  IF (SELECT count(DISTINCT item) FROM unnest(p_ids) AS items(item)) <> requested_count
    OR (SELECT count(DISTINCT item) FROM unnest(p_expected_ids) AS items(item)) <> requested_count
  THEN
    RAISE EXCEPTION 'Duplicate news IDs';
  END IF;

  -- Serializes reorder with inserts, deletes and other reorders. Normal
  -- SELECTs on the public website are not blocked by this lock.
  LOCK TABLE public.news_posts IN SHARE ROW EXCLUSIVE MODE;
  SELECT array_agg(id ORDER BY display_order ASC NULLS LAST,
                                 published_at DESC NULLS LAST, id ASC)
    INTO current_ids FROM public.news_posts;

  IF current_ids IS DISTINCT FROM p_expected_ids THEN
    RAISE EXCEPTION 'News order changed. Reload the list and try again.';
  END IF;

  IF NOT (p_ids @> current_ids AND current_ids @> p_ids) THEN
    RAISE EXCEPTION 'News list has changed. Reload the list and try again.';
  END IF;

  UPDATE public.news_posts AS n
     SET display_order = requested.ordinal - 1,
         updated_at = now()
    FROM unnest(p_ids) WITH ORDINALITY AS requested(id, ordinal)
   WHERE n.id = requested.id;

  RETURN 'saved';
END
$reorder_news$;

REVOKE ALL ON FUNCTION public.reorder_news_posts(uuid[],uuid[])
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.reorder_news_posts(uuid[],uuid[]) TO service_role;


-- Production role hardening and targeted foreign-key indexes (2026-10-28).
-- Analytics ingestion and cleanup must use the server's service_role.
-- Public client roles do not need direct read/write of customer analytics.
REVOKE ALL ON TABLE public.analytics_events FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.analytics_events TO service_role;
-- The public product catalogue is read-only. Admin changes require an
-- authenticated admin and the existing RLS policies.
REVOKE INSERT, UPDATE, DELETE ON TABLE public.products FROM PUBLIC, anon;

-- These simple FK indexes are idempotent and contain no personal data themselves.
CREATE INDEX IF NOT EXISTS idx_mcp_content_requests_requested_by_fk ON public.mcp_content_requests (requested_by);
CREATE INDEX IF NOT EXISTS idx_mcp_content_requests_reviewed_by_fk ON public.mcp_content_requests (reviewed_by);
CREATE INDEX IF NOT EXISTS idx_mcp_oauth_clients_created_by_fk ON public.mcp_oauth_clients (created_by);
CREATE INDEX IF NOT EXISTS idx_mcp_oauth_clients_updated_by_fk ON public.mcp_oauth_clients (updated_by);
CREATE INDEX IF NOT EXISTS idx_mcp_oauth_mfa_grants_client_id_fk ON public.mcp_oauth_mfa_grants (client_id);
CREATE INDEX IF NOT EXISTS idx_plugin_admin_audit_actor_fk ON public.plugin_admin_audit (actor);
CREATE INDEX IF NOT EXISTS idx_plugin_admin_audit_product_id_fk ON public.plugin_admin_audit (product_id);
CREATE INDEX IF NOT EXISTS idx_plugin_download_events_artifact_id_fk ON public.plugin_download_events (artifact_id);
CREATE INDEX IF NOT EXISTS idx_plugin_download_events_release_id_fk ON public.plugin_download_events (release_id);
CREATE INDEX IF NOT EXISTS idx_plugin_download_events_product_id_fk ON public.plugin_download_events (product_id);
CREATE INDEX IF NOT EXISTS idx_plugin_licenses_created_by_fk ON public.plugin_licenses (created_by);
CREATE INDEX IF NOT EXISTS idx_plugin_orders_license_id_fk ON public.plugin_orders (license_id);
CREATE INDEX IF NOT EXISTS idx_plugin_orders_user_id_fk ON public.plugin_orders (user_id);
CREATE INDEX IF NOT EXISTS idx_plugin_releases_published_by_fk ON public.plugin_releases (published_by);
CREATE INDEX IF NOT EXISTS idx_privacy_requests_completed_by_fk ON public.privacy_requests (completed_by);
CREATE INDEX IF NOT EXISTS idx_privacy_requests_identity_verified_by_fk ON public.privacy_requests (identity_verified_by);
CREATE INDEX IF NOT EXISTS idx_sync_jobs_created_by_fk ON public.sync_jobs (created_by);


-- ============================================================
-- Billing domain: invoices for services sold by the actual seller.
-- Stripe Managed Payments / merchant-of-record sales remain external.
-- Changes are create-only/idempotent; no destructive migration.
-- ============================================================
CREATE TABLE IF NOT EXISTS public.billing_settings (
  id integer PRIMARY KEY DEFAULT 1 CHECK (id=1),
  seller_name text NOT NULL DEFAULT '',
  seller_street text NOT NULL DEFAULT '',
  seller_postal_code text NOT NULL DEFAULT '',
  seller_city text NOT NULL DEFAULT '',
  seller_country text NOT NULL DEFAULT 'DE',
  seller_tax_id text NOT NULL DEFAULT '',
  seller_email text NOT NULL DEFAULT '',
  seller_phone text NOT NULL DEFAULT '',
  seller_contact_name text NOT NULL DEFAULT '',
  seller_iban text NOT NULL DEFAULT '',
  seller_bic text NOT NULL DEFAULT '',
  tax_mode text NOT NULL DEFAULT 'unverified' CHECK (tax_mode IN ('unverified','small_business','vat_registered')),
  number_prefix text NOT NULL DEFAULT 'RE' CHECK (number_prefix ~ '^[A-Z]{2,8}$'),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.billing_customers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL CHECK (length(trim(name)) > 0),
  email text,
  street text NOT NULL DEFAULT '',
  postal_code text NOT NULL DEFAULT '',
  city text NOT NULL DEFAULT '',
  country text NOT NULL DEFAULT 'DE',
  vat_id text,
  buyer_reference text NOT NULL DEFAULT '',
  contact_name text,
  notes text,
  archived boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.billing_customers ADD COLUMN IF NOT EXISTS buyer_reference text NOT NULL DEFAULT '';
ALTER TABLE public.billing_settings ADD COLUMN IF NOT EXISTS seller_phone text NOT NULL DEFAULT '';
ALTER TABLE public.billing_settings ADD COLUMN IF NOT EXISTS seller_contact_name text NOT NULL DEFAULT '';
CREATE INDEX IF NOT EXISTS billing_customers_name_idx ON public.billing_customers (name);
CREATE TABLE IF NOT EXISTS public.billing_sequences (
  issue_year integer PRIMARY KEY CHECK (issue_year BETWEEN 2000 AND 2200),
  next_value bigint NOT NULL DEFAULT 1 CHECK (next_value BETWEEN 1 AND 1000000),
  confirmed boolean NOT NULL DEFAULT false
);
ALTER TABLE public.billing_sequences ADD COLUMN IF NOT EXISTS confirmed boolean NOT NULL DEFAULT false;
CREATE TABLE IF NOT EXISTS public.billing_invoices (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id uuid REFERENCES public.billing_customers(id) ON DELETE RESTRICT,
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','preparing','issued')),
  number text UNIQUE,
  issue_date date NOT NULL DEFAULT CURRENT_DATE,
  service_date date NOT NULL DEFAULT CURRENT_DATE,
  due_date date NOT NULL DEFAULT (CURRENT_DATE + 14),
  currency text NOT NULL DEFAULT 'EUR' CHECK (currency='EUR'),
  seller jsonb NOT NULL DEFAULT '{}'::jsonb,
  recipient jsonb NOT NULL DEFAULT '{}'::jsonb,
  lines jsonb NOT NULL DEFAULT '[]'::jsonb CHECK (jsonb_typeof(lines)='array'),
  tax_mode text NOT NULL DEFAULT 'unverified' CHECK (tax_mode IN ('unverified','small_business','vat_registered')),
  e_invoice_profile text NOT NULL DEFAULT 'none' CHECK (e_invoice_profile IN ('none','xrechnung')),
  buyer_reference text NOT NULL DEFAULT '',
  subtotal_cents bigint NOT NULL DEFAULT 0 CHECK (subtotal_cents >= 0),
  tax_cents bigint NOT NULL DEFAULT 0 CHECK (tax_cents >= 0),
  total_cents bigint NOT NULL DEFAULT 0 CHECK (total_cents >= 0),
  note text NOT NULL DEFAULT '',
  created_by uuid,
  issued_at timestamptz,
  pdf_object_key text,
  fodt_object_key text,
  xrechnung_object_key text,
  document_sha256 jsonb NOT NULL DEFAULT '{}'::jsonb,
  document_error_at timestamptz,
  revision integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT billing_invoice_xrechnung_archive CHECK (status <> 'issued' OR e_invoice_profile <> 'xrechnung' OR xrechnung_object_key IS NOT NULL),
  CONSTRAINT billing_invoice_state CHECK (
    (status='draft' AND number IS NULL AND issued_at IS NULL)
    OR (status='preparing' AND number IS NOT NULL AND issued_at IS NULL)
    OR (status='issued' AND number IS NOT NULL AND issued_at IS NOT NULL
       AND pdf_object_key IS NOT NULL AND fodt_object_key IS NOT NULL)
  )
);
ALTER TABLE public.billing_invoices ADD COLUMN IF NOT EXISTS e_invoice_profile text NOT NULL DEFAULT 'none';
ALTER TABLE public.billing_invoices ADD COLUMN IF NOT EXISTS buyer_reference text NOT NULL DEFAULT '';
ALTER TABLE public.billing_invoices ADD COLUMN IF NOT EXISTS xrechnung_object_key text;
CREATE INDEX IF NOT EXISTS billing_invoices_search_idx ON public.billing_invoices (created_at DESC);
CREATE INDEX IF NOT EXISTS billing_invoices_customer_idx ON public.billing_invoices (customer_id, created_at DESC);
CREATE TABLE IF NOT EXISTS public.billing_payments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  idempotency_key uuid NOT NULL DEFAULT gen_random_uuid(),
  invoice_id uuid NOT NULL REFERENCES public.billing_invoices(id) ON DELETE RESTRICT,
  amount_cents bigint NOT NULL CHECK (amount_cents > 0),
  paid_on date NOT NULL,
  reference text NOT NULL DEFAULT '',
  created_by uuid,
  created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.billing_payments ADD COLUMN IF NOT EXISTS idempotency_key uuid NOT NULL DEFAULT gen_random_uuid();
CREATE UNIQUE INDEX IF NOT EXISTS billing_payments_idempotency_idx ON public.billing_payments(idempotency_key);
CREATE INDEX IF NOT EXISTS billing_payments_invoice_idx ON public.billing_payments (invoice_id);
CREATE TABLE IF NOT EXISTS public.billing_events (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  invoice_id uuid REFERENCES public.billing_invoices(id) ON DELETE RESTRICT,
  customer_id uuid REFERENCES public.billing_customers(id) ON DELETE RESTRICT,
  actor_id uuid,
  operation text NOT NULL,
  details jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS billing_events_invoice_idx ON public.billing_events (invoice_id, created_at DESC);

-- Never mutate any committed document/amount after issuance, including via service role.
CREATE OR REPLACE FUNCTION public.billing_protect_issued() RETURNS trigger
LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
BEGIN
  IF OLD.status = 'issued' AND NEW IS DISTINCT FROM OLD THEN
    RAISE EXCEPTION 'An issued invoice is immutable; create a correction document';
  END IF;
  IF OLD.status = 'preparing' AND (
    NEW.customer_id IS DISTINCT FROM OLD.customer_id OR NEW.issue_date IS DISTINCT FROM OLD.issue_date
    OR NEW.service_date IS DISTINCT FROM OLD.service_date OR NEW.due_date IS DISTINCT FROM OLD.due_date
    OR NEW.lines IS DISTINCT FROM OLD.lines OR NEW.seller IS DISTINCT FROM OLD.seller
    OR NEW.recipient IS DISTINCT FROM OLD.recipient OR NEW.note IS DISTINCT FROM OLD.note
    OR NEW.tax_mode IS DISTINCT FROM OLD.tax_mode OR NEW.e_invoice_profile IS DISTINCT FROM OLD.e_invoice_profile
    OR NEW.buyer_reference IS DISTINCT FROM OLD.buyer_reference OR NEW.total_cents IS DISTINCT FROM OLD.total_cents
    OR NEW.subtotal_cents IS DISTINCT FROM OLD.subtotal_cents OR NEW.tax_cents IS DISTINCT FROM OLD.tax_cents
    OR NEW.number IS DISTINCT FROM OLD.number
  ) THEN
    RAISE EXCEPTION 'Preparing invoice content is frozen';
  END IF;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS billing_protect_issued_trigger ON public.billing_invoices;
CREATE TRIGGER billing_protect_issued_trigger BEFORE UPDATE ON public.billing_invoices
FOR EACH ROW EXECUTE FUNCTION public.billing_protect_issued();

CREATE OR REPLACE FUNCTION public.billing_prepare_issue(p_id uuid, p_actor uuid)
RETURNS public.billing_invoices LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE
  v public.billing_invoices%ROWTYPE;
  conf public.billing_settings%ROWTYPE;
  counter bigint;
  v_issue_year integer;
  v_confirmed boolean;
BEGIN
  SELECT * INTO v FROM public.billing_invoices WHERE id=p_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Invoice not found'; END IF;
  IF v.status IN ('preparing','issued') THEN RETURN v; END IF;
  IF v.status <> 'draft' THEN RAISE EXCEPTION 'Only a draft can be issued'; END IF;
  SELECT * INTO conf FROM public.billing_settings WHERE id=1;
  IF NOT FOUND OR conf.tax_mode='unverified' OR
     trim(conf.seller_name)='' OR trim(conf.seller_street)='' OR
     trim(conf.seller_postal_code)='' OR trim(conf.seller_city)='' OR
     trim(conf.seller_tax_id)='' THEN
    RAISE EXCEPTION 'Seller identity, address, tax identifier and tax mode must be configured';
  END IF;
  IF v.tax_mode <> conf.tax_mode THEN RAISE EXCEPTION 'Tax setting changed; review the draft'; END IF;
  -- The legal seller identity cannot silently change between preview and issuance.
  IF v.seller IS DISTINCT FROM jsonb_build_object(
      'name',conf.seller_name,'street',conf.seller_street,
      'postal_code',conf.seller_postal_code,'city',conf.seller_city,
      'country',conf.seller_country,'tax_id',conf.seller_tax_id,
      'email',conf.seller_email,'phone',conf.seller_phone,'contact_name',conf.seller_contact_name,
      'iban',conf.seller_iban,'bic',conf.seller_bic
  ) THEN
    RAISE EXCEPTION 'Seller details changed; save and review the draft again';
  END IF;
  IF v.total_cents<=0 OR jsonb_array_length(v.lines)=0 THEN
    RAISE EXCEPTION 'Cannot issue an empty invoice';
  END IF;
  IF nullif(trim(v.recipient->>'name'),'') IS NULL OR
     nullif(trim(v.recipient->>'street'),'') IS NULL OR
     nullif(trim(v.recipient->>'postal_code'),'') IS NULL OR
     nullif(trim(v.recipient->>'city'),'') IS NULL THEN
    RAISE EXCEPTION 'Recipient billing address is incomplete';
  END IF;
  v_issue_year := EXTRACT(YEAR FROM v.issue_date)::integer;
  INSERT INTO public.billing_sequences(issue_year,next_value)
    VALUES(v_issue_year,1) ON CONFLICT(issue_year) DO NOTHING;
  SELECT confirmed INTO v_confirmed FROM public.billing_sequences
    WHERE issue_year=v_issue_year FOR UPDATE;
  IF NOT COALESCE(v_confirmed,false) THEN
    RAISE EXCEPTION 'Confirm the invoice number series and prior external invoices before issuance';
  END IF;
  UPDATE public.billing_sequences SET next_value=next_value+1
    WHERE billing_sequences.issue_year=v_issue_year AND next_value<1000000
    RETURNING next_value-1 INTO counter;
  IF counter IS NULL THEN RAISE EXCEPTION 'Invoice number sequence exhausted'; END IF;
  UPDATE public.billing_invoices SET
    status='preparing',
    number=conf.number_prefix||'-'||v_issue_year||'-'||lpad(counter::text,6,'0'),
    revision=revision+1, updated_at=now()
    WHERE id=p_id RETURNING * INTO v;
  INSERT INTO public.billing_events(invoice_id,actor_id,operation,details)
    VALUES(p_id,p_actor,'invoice_number_reserved',jsonb_build_object('number',v.number));
  RETURN v;
END $$;

DROP FUNCTION IF EXISTS public.billing_finalize_issue(uuid,uuid,text,text,jsonb);
CREATE OR REPLACE FUNCTION public.billing_finalize_issue(
  p_id uuid, p_actor uuid, p_pdf_key text, p_fodt_key text, p_hashes jsonb,
  p_xrechnung_key text DEFAULT NULL
) RETURNS public.billing_invoices LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE v public.billing_invoices%ROWTYPE;
BEGIN
  SELECT * INTO v FROM public.billing_invoices WHERE id=p_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Invoice not found'; END IF;
  IF v.status='issued' THEN
    IF v.pdf_object_key=p_pdf_key AND v.fodt_object_key=p_fodt_key
       AND v.xrechnung_object_key IS NOT DISTINCT FROM p_xrechnung_key
       AND v.document_sha256=p_hashes THEN
      RETURN v;
    END IF;
    RAISE EXCEPTION 'Issued document archive cannot be modified';
  END IF;
  IF v.status<>'preparing' THEN RAISE EXCEPTION 'Invoice not preparing'; END IF;
  IF p_pdf_key IS DISTINCT FROM ('billing/'||p_id||'/'||v.number||'.pdf') OR
     p_fodt_key IS DISTINCT FROM ('billing/'||p_id||'/'||v.number||'.fodt') THEN
    RAISE EXCEPTION 'Unexpected document key';
  END IF;
  IF jsonb_typeof(p_hashes) IS DISTINCT FROM 'object'
     OR NOT COALESCE((p_hashes->>'pdf') ~ '^[0-9a-f]{64}$',false)
     OR NOT COALESCE((p_hashes->>'fodt') ~ '^[0-9a-f]{64}$',false)
     OR NOT COALESCE((p_hashes->>'odt') ~ '^[0-9a-f]{64}$',false) THEN
    RAISE EXCEPTION 'PDF, FODT and ODT SHA-256 checksums are required';
  END IF;
  IF v.e_invoice_profile='xrechnung' THEN
    IF p_xrechnung_key IS DISTINCT FROM ('billing/'||p_id||'/'||v.number||'.xml')
       OR NOT COALESCE((p_hashes->>'xrechnung') ~ '^[0-9a-f]{64}$',false) THEN
      RAISE EXCEPTION 'Validated XRechnung XML archive and checksum are required';
    END IF;
  ELSIF p_xrechnung_key IS NOT NULL OR p_hashes ? 'xrechnung' THEN
    RAISE EXCEPTION 'Unexpected electronic invoice for standard document';
  END IF;
  UPDATE public.billing_invoices SET status='issued',issued_at=now(),
    pdf_object_key=p_pdf_key,fodt_object_key=p_fodt_key,
    xrechnung_object_key=p_xrechnung_key,
    document_sha256=p_hashes,document_error_at=NULL,updated_at=now()
    WHERE id=p_id RETURNING * INTO v;
  INSERT INTO public.billing_events(invoice_id,actor_id,operation,details)
    VALUES(p_id,p_actor,'invoice_issued',jsonb_build_object('number',v.number,'hashes',p_hashes));
  RETURN v;
END $$;

DROP FUNCTION IF EXISTS public.billing_record_payment(uuid,uuid,bigint,date,text);
CREATE OR REPLACE FUNCTION public.billing_record_payment(
  p_id uuid, p_actor uuid, p_amount bigint, p_paid_on date, p_reference text,
  p_idempotency_key uuid
) RETURNS public.billing_payments LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE v public.billing_invoices%ROWTYPE;
  outstanding bigint; result public.billing_payments%ROWTYPE;
BEGIN
  IF p_idempotency_key IS NULL THEN RAISE EXCEPTION 'Payment request ID required'; END IF;
  SELECT * INTO v FROM public.billing_invoices WHERE id=p_id FOR UPDATE;
  IF NOT FOUND OR v.status<>'issued' THEN RAISE EXCEPTION 'Invoice must be issued'; END IF;
  SELECT * INTO result FROM public.billing_payments WHERE idempotency_key=p_idempotency_key;
  IF FOUND THEN
    IF result.invoice_id=p_id AND result.amount_cents=p_amount
       AND result.paid_on=p_paid_on AND result.reference=left(coalesce(p_reference,''),240) THEN
      RETURN result;
    END IF;
    RAISE EXCEPTION 'Payment request ID already used for another operation';
  END IF;
  SELECT v.total_cents-COALESCE(SUM(amount_cents),0) INTO outstanding
    FROM public.billing_payments WHERE invoice_id=p_id;
  IF p_amount<=0 OR p_amount>outstanding THEN RAISE EXCEPTION 'Invalid payment amount'; END IF;
  INSERT INTO public.billing_payments(invoice_id,amount_cents,paid_on,reference,created_by,idempotency_key)
    VALUES(p_id,p_amount,p_paid_on,left(coalesce(p_reference,''),240),p_actor,p_idempotency_key)
    RETURNING * INTO result;
  INSERT INTO public.billing_events(invoice_id,actor_id,operation,details)
    VALUES(p_id,p_actor,'payment_recorded',jsonb_build_object(
      'payment_id',result.id,'amount_cents',p_amount,'idempotency_key',p_idempotency_key));
  RETURN result;
END $$;

ALTER TABLE public.billing_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.billing_customers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.billing_sequences ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.billing_invoices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.billing_payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.billing_events ENABLE ROW LEVEL SECURITY;
-- No authenticated/anon policies: all data access is through the authenticated server domain.
REVOKE ALL ON FUNCTION public.billing_prepare_issue(uuid,uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.billing_finalize_issue(uuid,uuid,text,text,jsonb,text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.billing_record_payment(uuid,uuid,bigint,date,text,uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.billing_prepare_issue(uuid,uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.billing_finalize_issue(uuid,uuid,text,text,jsonb,text) TO service_role;
GRANT EXECUTE ON FUNCTION public.billing_record_payment(uuid,uuid,bigint,date,text,uuid) TO service_role;


-- MCP financial requests are separate from editorial approval requests.
CREATE TABLE IF NOT EXISTS public.billing_mcp_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  operation text NOT NULL CHECK (operation IN ('issue_invoice','record_payment')),
  invoice_id uuid NOT NULL REFERENCES public.billing_invoices(id) ON DELETE RESTRICT,
  payload jsonb NOT NULL DEFAULT '{}'::jsonb,
  requested_by uuid NOT NULL,
  client_id text NOT NULL,
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','processing','approved','rejected')),
  reviewed_by uuid,
  reviewed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS billing_mcp_review_idx ON public.billing_mcp_requests (status,created_at DESC);
ALTER TABLE public.billing_mcp_requests ENABLE ROW LEVEL SECURITY;
-- Payment and request approval must be committed in ONE PostgreSQL transaction.
CREATE OR REPLACE FUNCTION public.billing_approve_mcp_payment(
  p_request_id uuid, p_actor uuid
) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE req public.billing_mcp_requests%ROWTYPE;
  inv public.billing_invoices%ROWTYPE;
  amount bigint; paid_on date; paid bigint; payment_id uuid;
BEGIN
  SELECT * INTO req FROM public.billing_mcp_requests WHERE id=p_request_id FOR UPDATE;
  IF NOT FOUND OR req.status<>'pending' OR req.operation<>'record_payment' THEN
    RAISE EXCEPTION 'Payment review request unavailable';
  END IF;
  amount := (req.payload->>'amount_cents')::bigint;
  paid_on := (req.payload->>'paid_on')::date;
  SELECT * INTO inv FROM public.billing_invoices WHERE id=req.invoice_id FOR UPDATE;
  IF NOT FOUND OR inv.status<>'issued' THEN RAISE EXCEPTION 'Invoice not issued'; END IF;
  SELECT COALESCE(SUM(amount_cents),0) INTO paid FROM public.billing_payments WHERE invoice_id=inv.id;
  IF amount<=0 OR amount>inv.total_cents-paid THEN RAISE EXCEPTION 'Payment exceeds open balance'; END IF;
  INSERT INTO public.billing_payments(invoice_id,amount_cents,paid_on,reference,created_by)
    VALUES(inv.id,amount,paid_on,left(coalesce(req.payload->>'reference',''),240),p_actor)
    RETURNING id INTO payment_id;
  UPDATE public.billing_mcp_requests SET status='approved',reviewed_by=p_actor,reviewed_at=now() WHERE id=req.id;
  INSERT INTO public.billing_events(invoice_id,actor_id,operation,details)
    VALUES(inv.id,p_actor,'mcp_payment_approved',jsonb_build_object('payment_id',payment_id,'request_id',p_request_id));
  RETURN payment_id;
END $$;
REVOKE ALL ON FUNCTION public.billing_approve_mcp_payment(uuid,uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.billing_approve_mcp_payment(uuid,uuid) TO service_role;


-- One-time sequence alignment for pre-existing externally numbered invoices.
-- Refuses changes as soon as this module has reserved a number in that year.
CREATE OR REPLACE FUNCTION public.billing_seed_sequence(
  p_year integer, p_next bigint, p_actor uuid
) RETURNS bigint LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE current_value bigint; was_confirmed boolean;
BEGIN
  IF p_year<2000 OR p_year>2200 OR p_next<1 OR p_next>999999 THEN
    RAISE EXCEPTION 'Invalid invoice sequence seed';
  END IF;
  INSERT INTO public.billing_sequences(issue_year,next_value)
    VALUES(p_year,1) ON CONFLICT(issue_year) DO NOTHING;
  SELECT next_value,confirmed INTO current_value,was_confirmed FROM public.billing_sequences
    WHERE issue_year=p_year FOR UPDATE;
  IF was_confirmed THEN
    IF current_value=p_next THEN RETURN p_next; END IF;
    RAISE EXCEPTION 'Number series already confirmed; it cannot be reset';
  END IF;
  IF EXISTS(SELECT 1 FROM public.billing_invoices
      WHERE issue_date>=make_date(p_year,1,1)
        AND issue_date<make_date(p_year+1,1,1) AND number IS NOT NULL) THEN
    RAISE EXCEPTION 'This invoice year has already been used; sequence cannot be changed';
  END IF;
  UPDATE public.billing_sequences SET next_value=p_next,confirmed=true WHERE issue_year=p_year;
  INSERT INTO public.billing_events(actor_id,operation,details)
    VALUES(p_actor,'invoice_sequence_seeded',jsonb_build_object('year',p_year,'previous',current_value,'next',p_next));
  RETURN p_next;
END $$;
REVOKE ALL ON FUNCTION public.billing_seed_sequence(integer,bigint,uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.billing_seed_sequence(integer,bigint,uuid) TO service_role;


-- Durable append-only financial records. Corrections must be new linked events.
CREATE OR REPLACE FUNCTION public.billing_prevent_destructive_changes() RETURNS trigger
LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
BEGIN
  IF TG_TABLE_NAME='billing_invoices' THEN
    IF TG_OP='DELETE' AND OLD.status='draft' THEN
      RETURN OLD;
    END IF;
  END IF;
  RAISE EXCEPTION 'Financial records are append-only; use a formally linked correction';
END $$;
DROP TRIGGER IF EXISTS billing_invoice_prevent_delete ON public.billing_invoices;
CREATE TRIGGER billing_invoice_prevent_delete BEFORE DELETE ON public.billing_invoices
FOR EACH ROW EXECUTE FUNCTION public.billing_prevent_destructive_changes();
DROP TRIGGER IF EXISTS billing_payment_prevent_changes ON public.billing_payments;
CREATE TRIGGER billing_payment_prevent_changes BEFORE UPDATE OR DELETE ON public.billing_payments
FOR EACH ROW EXECUTE FUNCTION public.billing_prevent_destructive_changes();
DROP TRIGGER IF EXISTS billing_events_prevent_changes ON public.billing_events;
CREATE TRIGGER billing_events_prevent_changes BEFORE UPDATE OR DELETE ON public.billing_events
FOR EACH ROW EXECUTE FUNCTION public.billing_prevent_destructive_changes();


-- Actor-preserving audit for edits before an invoice is issued.
ALTER TABLE public.billing_settings ADD COLUMN IF NOT EXISTS updated_by uuid;
ALTER TABLE public.billing_customers ADD COLUMN IF NOT EXISTS created_by uuid;
ALTER TABLE public.billing_customers ADD COLUMN IF NOT EXISTS updated_by uuid;
ALTER TABLE public.billing_invoices ADD COLUMN IF NOT EXISTS updated_by uuid;

CREATE OR REPLACE FUNCTION public.billing_audit_edits() RETURNS trigger
LANGUAGE plpgsql SET search_path=public,pg_temp AS $$
BEGIN
  IF TG_TABLE_NAME='billing_customers' THEN
    INSERT INTO public.billing_events(customer_id,actor_id,operation)
    VALUES (NEW.id,NEW.updated_by,CASE WHEN TG_OP='INSERT' THEN 'customer_created' ELSE 'customer_updated' END);
  ELSIF TG_TABLE_NAME='billing_invoices' THEN
    IF NEW.status='draft' THEN
      INSERT INTO public.billing_events(invoice_id,actor_id,operation)
      VALUES (NEW.id,NEW.updated_by,CASE WHEN TG_OP='INSERT' THEN 'draft_created' ELSE 'draft_updated' END);
    END IF;
  ELSIF TG_TABLE_NAME='billing_settings' THEN
    INSERT INTO public.billing_events(actor_id,operation,details)
    VALUES (NEW.updated_by,'seller_settings_updated',jsonb_build_object('tax_mode',NEW.tax_mode));
  END IF;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS billing_customer_audit ON public.billing_customers;
CREATE TRIGGER billing_customer_audit AFTER INSERT OR UPDATE ON public.billing_customers
FOR EACH ROW EXECUTE FUNCTION public.billing_audit_edits();
DROP TRIGGER IF EXISTS billing_draft_audit ON public.billing_invoices;
CREATE TRIGGER billing_draft_audit AFTER INSERT OR UPDATE ON public.billing_invoices
FOR EACH ROW EXECUTE FUNCTION public.billing_audit_edits();
DROP TRIGGER IF EXISTS billing_settings_audit ON public.billing_settings;
CREATE TRIGGER billing_settings_audit AFTER INSERT OR UPDATE ON public.billing_settings
FOR EACH ROW EXECUTE FUNCTION public.billing_audit_edits();


-- Permission-safe, aggregated payment totals for paginated invoice overviews.
CREATE OR REPLACE VIEW public.billing_invoice_balances
WITH (security_invoker = true) AS
SELECT invoice_id, SUM(amount_cents)::bigint AS paid_cents
FROM public.billing_payments
GROUP BY invoice_id;
REVOKE ALL ON public.billing_invoice_balances FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.billing_invoice_balances TO service_role;


-- Billing explicit role lockdown. This matches the independent migration.
REVOKE ALL PRIVILEGES ON TABLE
  public.billing_settings,
  public.billing_customers,
  public.billing_sequences,
  public.billing_invoices,
  public.billing_payments,
  public.billing_events,
  public.billing_mcp_requests
FROM PUBLIC, anon, authenticated;

GRANT ALL PRIVILEGES ON TABLE
  public.billing_settings,
  public.billing_customers,
  public.billing_sequences,
  public.billing_invoices,
  public.billing_payments,
  public.billing_events,
  public.billing_mcp_requests
TO service_role;

REVOKE ALL PRIVILEGES ON TABLE public.billing_invoice_balances
FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.billing_invoice_balances TO service_role;


-- Contact sender blocks: independent of the word filter, server-side only.
CREATE TABLE IF NOT EXISTS public.contact_sender_blocks (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  kind text NOT NULL CHECK (kind IN ('email', 'domain')),
  value text NOT NULL CHECK (length(value) BETWEEN 1 AND 254 AND value = lower(btrim(value))),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (kind, value),
  CHECK ((kind = 'email' AND value ~ '^[^@[:space:]]+@[^@[:space:]]+$')
    OR (kind = 'domain' AND value ~ '^[^@[:space:]]+$'))
);
ALTER TABLE public.contact_sender_blocks ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.contact_sender_blocks FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, DELETE ON TABLE public.contact_sender_blocks TO service_role;

-- A mutation and its audit event commit together. Only the server service role
-- can invoke this function; the route independently requires admin MFA.
CREATE OR REPLACE FUNCTION public.set_contact_sender_block(
  p_actor uuid, p_kind text, p_id uuid, p_blocked boolean
) RETURNS void LANGUAGE plpgsql SECURITY INVOKER SET search_path = '' AS $$
DECLARE
  v_email text;
  v_value text;
  v_rule uuid;
BEGIN
  IF p_actor IS NULL OR p_kind IS NULL OR p_kind NOT IN ('email', 'domain')
    OR p_id IS NULL OR p_blocked IS NULL THEN
    RAISE EXCEPTION 'Invalid sender block';
  END IF;
  IF p_blocked THEN
    SELECT lower(btrim(email)) INTO v_email FROM public.plugin_contact_requests WHERE id = p_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Contact request not found'; END IF;
    v_value := CASE WHEN p_kind = 'email' THEN v_email ELSE split_part(v_email, '@', 2) END;
    INSERT INTO public.contact_sender_blocks (kind, value) VALUES (p_kind, v_value)
      ON CONFLICT (kind, value) DO NOTHING RETURNING id INTO v_rule;
  ELSE
    DELETE FROM public.contact_sender_blocks WHERE id = p_id AND kind = p_kind RETURNING id INTO v_rule;
  END IF;
  IF v_rule IS NOT NULL THEN
    INSERT INTO public.plugin_admin_audit (actor, action, target, detail)
      VALUES (p_actor, CASE WHEN p_blocked THEN 'contact.sender_block' ELSE 'contact.sender_unblock' END,
        v_rule::text, jsonb_build_object('kind', p_kind));
  END IF;
END;
$$;
REVOKE ALL ON FUNCTION public.set_contact_sender_block(uuid, text, uuid, boolean) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.set_contact_sender_block(uuid, text, uuid, boolean) TO service_role;
