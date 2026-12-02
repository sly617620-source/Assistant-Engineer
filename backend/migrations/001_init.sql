-- مساعد المهندس: المخطط الأولي (PostgreSQL 15+)
BEGIN;
CREATE TABLE users (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email text UNIQUE, phone text UNIQUE,
  password_hash text NOT NULL,
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','suspended','deleted')),
  created_at timestamptz NOT NULL DEFAULT now(), deleted_at timestamptz,
  CHECK (email IS NOT NULL OR phone IS NOT NULL OR status = 'deleted'));
CREATE TABLE profiles (
  user_id uuid PRIMARY KEY REFERENCES users ON DELETE CASCADE,
  username text NOT NULL UNIQUE, display_name text NOT NULL,
  specialty text, country char(2), locale text NOT NULL DEFAULT 'ar',
  avatar_key text, is_public boolean NOT NULL DEFAULT false);
CREATE TABLE roles (id smallint PRIMARY KEY, name text NOT NULL UNIQUE);
INSERT INTO roles VALUES (1,'user'),(2,'creator'),(3,'moderator'),(4,'admin');
CREATE TABLE user_roles (
  user_id uuid REFERENCES users ON DELETE CASCADE, role_id smallint REFERENCES roles,
  granted_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (user_id, role_id));
CREATE TABLE blocks (
  id text PRIMARY KEY, name_ar text NOT NULL, name_en text NOT NULL,
  category text NOT NULL, tags text[] NOT NULL DEFAULT '{}',
  unit text NOT NULL DEFAULT 'mm', insertion_point jsonb NOT NULL,
  license text NOT NULL, software text NOT NULL, min_version text NOT NULL,
  version text NOT NULL, is_free boolean NOT NULL DEFAULT false,
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','published','retired')),
  updated_at timestamptz NOT NULL DEFAULT now());
CREATE INDEX blocks_category_idx ON blocks (category) WHERE status='published';
CREATE INDEX blocks_tags_idx ON blocks USING gin (tags);
CREATE TABLE block_files (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), block_id text NOT NULL REFERENCES blocks ON DELETE CASCADE,
  kind text NOT NULL CHECK (kind IN ('source','preview','license')),
  storage_key text NOT NULL, sha256 char(64) NOT NULL, bytes bigint NOT NULL CHECK (bytes > 0));
CREATE INDEX ON block_files (block_id);
CREATE TABLE block_variants (
  block_id text REFERENCES blocks ON DELETE CASCADE,
  view text CHECK (view IN ('Plan','Elevation','Section')),
  preview_key text, verified_at timestamptz, PRIMARY KEY (block_id, view));
CREATE TABLE templates (
  id text PRIMARY KEY, name_ar text NOT NULL, name_en text NOT NULL,
  discipline text NOT NULL, paper text NOT NULL CHECK (paper IN ('A0','A1','A2','A3','A4')),
  scale text, license text NOT NULL, is_free boolean NOT NULL DEFAULT false,
  status text NOT NULL DEFAULT 'draft');
CREATE TABLE template_versions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), template_id text NOT NULL REFERENCES templates ON DELETE CASCADE,
  version text NOT NULL, storage_key text NOT NULL, sha256 char(64) NOT NULL,
  min_autocad text NOT NULL, changelog text, released_at date NOT NULL, UNIQUE (template_id, version));
CREATE TABLE lessons (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), software text NOT NULL, title_ar text NOT NULL,
  body_md text, url text, level text, is_free boolean NOT NULL DEFAULT true, updated_at timestamptz DEFAULT now());
CREATE INDEX ON lessons (software, level);
CREATE TABLE projects (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), owner_id uuid NOT NULL REFERENCES users ON DELETE CASCADE,
  title text NOT NULL, description text NOT NULL DEFAULT '',
  visibility text NOT NULL DEFAULT 'private' CHECK (visibility IN ('private','link','public')),
  created_at timestamptz NOT NULL DEFAULT now(), deleted_at timestamptz);
CREATE INDEX ON projects (owner_id) WHERE deleted_at IS NULL;
CREATE TABLE project_assets (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), project_id uuid NOT NULL REFERENCES projects ON DELETE CASCADE,
  storage_key text NOT NULL UNIQUE, content_type text NOT NULL, bytes bigint NOT NULL,
  scan_status text NOT NULL DEFAULT 'pending' CHECK (scan_status IN ('pending','clean','rejected')),
  position int NOT NULL DEFAULT 0, created_at timestamptz NOT NULL DEFAULT now());
CREATE INDEX ON project_assets (project_id);
CREATE TABLE portfolios (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL UNIQUE REFERENCES users ON DELETE CASCADE,
  theme text NOT NULL DEFAULT 'classic', share_token_hash char(64) UNIQUE,
  revoked_at timestamptz, published_at timestamptz);
CREATE TABLE portfolio_items (
  portfolio_id uuid REFERENCES portfolios ON DELETE CASCADE, project_id uuid REFERENCES projects ON DELETE CASCADE,
  position int NOT NULL DEFAULT 0, PRIMARY KEY (portfolio_id, project_id));
CREATE TABLE ai_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES users ON DELETE CASCADE,
  kind text NOT NULL, input jsonb NOT NULL, external_consent_at timestamptz NOT NULL,
  provider text, status text NOT NULL DEFAULT 'queued', cost_usd numeric(10,4),
  created_at timestamptz NOT NULL DEFAULT now());
CREATE INDEX ON ai_requests (user_id, created_at DESC);
CREATE TABLE ai_results (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), request_id uuid NOT NULL UNIQUE REFERENCES ai_requests ON DELETE CASCADE,
  output jsonb NOT NULL, confidence numeric(3,2) CHECK (confidence BETWEEN 0 AND 1),
  saved_by_user boolean NOT NULL DEFAULT false, expires_at timestamptz);
CREATE TABLE favorites (
  user_id uuid REFERENCES users ON DELETE CASCADE, item_type text, item_id text,
  created_at timestamptz DEFAULT now(), PRIMARY KEY (user_id, item_type, item_id));
CREATE TABLE downloads (
  id bigserial PRIMARY KEY, user_id uuid REFERENCES users ON DELETE SET NULL,
  item_type text NOT NULL, item_id text NOT NULL, created_at timestamptz NOT NULL DEFAULT now());
CREATE INDEX ON downloads (user_id, created_at);
CREATE TABLE community_posts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), author_id uuid NOT NULL REFERENCES users ON DELETE CASCADE,
  project_id uuid REFERENCES projects ON DELETE SET NULL, body text NOT NULL,
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','visible','hidden')),
  created_at timestamptz NOT NULL DEFAULT now());
CREATE INDEX ON community_posts (status, created_at DESC);
CREATE TABLE comments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), post_id uuid NOT NULL REFERENCES community_posts ON DELETE CASCADE,
  author_id uuid NOT NULL REFERENCES users ON DELETE CASCADE, body text NOT NULL,
  status text NOT NULL DEFAULT 'visible', created_at timestamptz NOT NULL DEFAULT now());
CREATE INDEX ON comments (post_id, created_at);
CREATE TABLE reports (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), reporter_id uuid REFERENCES users ON DELETE SET NULL,
  target_type text NOT NULL, target_id text NOT NULL, reason text NOT NULL,
  status text NOT NULL DEFAULT 'open', handled_by uuid REFERENCES users ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(), UNIQUE (reporter_id, target_type, target_id));
CREATE TABLE subscriptions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid REFERENCES users ON DELETE SET NULL,
  plan text NOT NULL, status text NOT NULL, price_minor int NOT NULL, currency char(3) NOT NULL,
  provider text NOT NULL, provider_ref text UNIQUE, current_period_end timestamptz,
  cancel_at_period_end boolean NOT NULL DEFAULT false);
CREATE INDEX ON subscriptions (user_id, status);
CREATE TABLE payments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), subscription_id uuid REFERENCES subscriptions ON DELETE RESTRICT,
  amount_minor int NOT NULL, vat_minor int NOT NULL DEFAULT 0, currency char(3) NOT NULL,
  status text NOT NULL, provider_event_id text NOT NULL UNIQUE, created_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE usage_limits (
  user_id uuid REFERENCES users ON DELETE CASCADE, feature text, period date,
  used int NOT NULL DEFAULT 0 CHECK (used >= 0), max_allowed int NOT NULL, PRIMARY KEY (user_id, feature, period));
CREATE TABLE audit_logs (
  id bigserial PRIMARY KEY, actor_id uuid, action text NOT NULL, target text,
  ip inet, meta jsonb NOT NULL DEFAULT '{}', created_at timestamptz NOT NULL DEFAULT now());
CREATE INDEX ON audit_logs (actor_id, created_at DESC);
COMMIT;
