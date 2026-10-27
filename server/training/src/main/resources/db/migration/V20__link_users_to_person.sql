-- Every login account (users) gets exactly one profile (person), so
-- GET /user/me can always answer. Until now the link was optional: the
-- seeded accounts had none, and deleting a person left its account behind.

-- Login reads users.password; the copy on person is no longer written, and
-- the old copies (including V2's plain-text one) are removed.
ALTER TABLE person ALTER COLUMN password DROP NOT NULL;
UPDATE person SET password = NULL;

-- 1. Link an account to the person with the same name, but only where the
--    match is unambiguous both ways and the person is not linked yet.
WITH candidates AS (
  SELECT u.id AS user_id, p.id_user AS person_id
    FROM users u
    JOIN person p ON lower(trim(p.name)) = lower(trim(u.user_name))
   WHERE u.id_person IS NULL
     AND NOT EXISTS (SELECT 1 FROM users linked WHERE linked.id_person = p.id_user)
),
one_to_one AS (
  SELECT c.user_id, c.person_id
    FROM candidates c
   WHERE (SELECT count(*) FROM candidates x WHERE x.user_id = c.user_id) = 1
     AND (SELECT count(*) FROM candidates y WHERE y.person_id = c.person_id) = 1
)
UPDATE users u
   SET id_person = o.person_id
  FROM one_to_one o
 WHERE u.id = o.user_id;

-- 2. Any account still without a person gets a new one, named after the
--    login. This also covers accounts whose person was deleted: they could
--    still sign in, and now at least show up in the user list.
UPDATE users SET id_person = gen_random_uuid() WHERE id_person IS NULL;

INSERT INTO person (id_user, name, active)
SELECT u.id_person,
       left(u.user_name, 100),
       CASE WHEN coalesce(u.enabled, true) THEN 'ativo' ELSE 'inativo' END
  FROM users u
 WHERE NOT EXISTS (SELECT 1 FROM person p WHERE p.id_user = u.id_person);

-- 3. An inactive person can no longer sign in (the API keeps the two in
--    step from now on; this fixes rows saved before it did).
UPDATE users u
   SET enabled = (p.active = 'ativo')
  FROM person p
 WHERE p.id_user = u.id_person;

ALTER TABLE users ALTER COLUMN id_person SET NOT NULL;
ALTER TABLE users ADD CONSTRAINT uk_users_id_person UNIQUE (id_person);
ALTER TABLE users ADD CONSTRAINT fk_users_person
  FOREIGN KEY (id_person) REFERENCES person (id_user);
