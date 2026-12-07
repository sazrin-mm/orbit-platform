BEGIN;
DO $guard$
BEGIN
  IF current_database() <> 'orbit_supervision_dev' THEN
    RAISE EXCEPTION 'Authentication migration targets orbit_supervision_dev only';
  END IF;
END
$guard$;

CREATE SCHEMA orbit_auth;
REVOKE ALL ON SCHEMA orbit_auth FROM PUBLIC;

CREATE TABLE orbit_auth.accounts (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  full_name text NOT NULL CHECK (char_length(full_name) BETWEEN 2 AND 100),
  display_name text NOT NULL CHECK (char_length(display_name) BETWEEN 2 AND 100),
  email text NOT NULL UNIQUE CHECK (email = lower(email) AND email LIKE '%.test'),
  username text NOT NULL UNIQUE CHECK (username ~ '^[a-z][a-z0-9_.-]{2,31}$'),
  password_hash text NOT NULL CHECK (char_length(password_hash) = 60),
  contact text NOT NULL CHECK (contact ~ '^[+]120255501[0-9]{2}$'),
  category text NOT NULL CHECK (category IN ('general','student','staff','external')),
  claimed_id text CHECK (claimed_id ~ '^SYN-[A-Z0-9-]{2,35}$'),
  verified_identifier text UNIQUE CHECK (verified_identifier ~ '^SYN-[A-Z0-9-]{2,35}$'),
  role text NOT NULL DEFAULT 'member'
    CHECK (role IN ('member','student','supervisor','admin','pd','assessor','examiner','dean')),
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','pending','disabled')),
  supervision_reference text,
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK (role <> 'student' OR (verified_identifier IS NOT NULL AND supervision_reference IS NOT NULL)),
  CHECK (role <> 'supervisor' OR supervision_reference IS NOT NULL)
);

CREATE TABLE orbit_auth.sessions (
  token_digest text PRIMARY KEY CHECK (token_digest ~ '^[0-9a-f]{64}$'),
  account_id uuid NOT NULL REFERENCES orbit_auth.accounts(id) ON DELETE CASCADE,
  expires_at timestamptz NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX orbit_auth_sessions_account_idx ON orbit_auth.sessions(account_id);

CREATE TABLE orbit_auth.audit (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  account_id uuid REFERENCES orbit_auth.accounts(id),
  event text NOT NULL CHECK (event IN
    ('registration','login','logout','profile_update','password_change','demo_role_assigned')),
  occurred_at timestamptz NOT NULL DEFAULT now()
);

GRANT USAGE ON SCHEMA orbit_auth TO orbit_auth_dev;
GRANT SELECT ON orbit_auth.accounts TO orbit_auth_dev;
GRANT INSERT (full_name,display_name,email,username,password_hash,contact,category,claimed_id),
      UPDATE (display_name,contact,password_hash) ON orbit_auth.accounts TO orbit_auth_dev;
GRANT SELECT, INSERT, DELETE ON orbit_auth.sessions TO orbit_auth_dev;
GRANT INSERT (account_id,event) ON orbit_auth.audit TO orbit_auth_dev;
COMMIT;
