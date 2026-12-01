-- Admin rights flag on users (granted from the Utilisateurs panel ADMIN button).
-- The built-in 'admin' account is always an administrator.
ALTER TABLE users ADD COLUMN IF NOT EXISTS is_admin BOOLEAN DEFAULT FALSE;
UPDATE users SET is_admin = TRUE WHERE username = 'admin' AND (is_admin IS NULL OR is_admin = FALSE);
