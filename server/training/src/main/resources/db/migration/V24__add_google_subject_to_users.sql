-- Google Sign-In: the Google account ("sub") linked to a login account.
--
-- This was V21__add_google_subject_to_users.sql, which collided with
-- V21__Add_forgot_password.sql (Flyway refuses two migrations with one version).
-- Forgot-password keeps V21 because V22 alters its table; this one moved here.
-- IF NOT EXISTS lets a dev database that ran the old V21 apply it again safely.
ALTER TABLE users ADD COLUMN IF NOT EXISTS google_subject varchar(255);

CREATE UNIQUE INDEX IF NOT EXISTS uk_users_google_subject
    ON users (google_subject)
    WHERE google_subject IS NOT NULL;
