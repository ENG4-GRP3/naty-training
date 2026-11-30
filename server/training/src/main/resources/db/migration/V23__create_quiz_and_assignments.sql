-- Quiz module: queue membership, task assignment (to one person or to a queue),
-- a quiz per task, each person's progress on it, and their graded attempts.
--
-- ddl-auto is 'none', so Envers relies on these tables existing (see V15): every
-- column added to `task` must also be added to `task_aud`, and every column of an
-- @Audited entity needs its twin in that entity's `_aud` table.

-- 1. Queues ("filas") people belong to. V19 recreated `department` empty, and the
--    web has been offering these five names hard-coded, so seed them.
INSERT INTO department (id_department, name, situation)
SELECT gen_random_uuid(), v.name, 'pendente'
FROM (VALUES ('Administrador'), ('Analista'), ('Comercial'), ('Master'), ('Suporte')) AS v(name)
WHERE NOT EXISTS (SELECT 1 FROM department d WHERE lower(d.name) = lower(v.name));

CREATE TABLE person_department (
  id_person      uuid NOT NULL,
  id_department  uuid NOT NULL,
  PRIMARY KEY (id_person, id_department),
  CONSTRAINT fk_person_department_person FOREIGN KEY (id_person) REFERENCES person (id_user) ON DELETE CASCADE,
  CONSTRAINT fk_person_department_department FOREIGN KEY (id_department) REFERENCES department (id_department) ON DELETE CASCADE
);
CREATE INDEX ix_person_department_department ON person_department (id_department);

-- 2. Who a task is assigned to: nobody, one person, or every member of a queue.
--    The name is copied in so the timeline still says who it was after they are gone.
ALTER TABLE task
  ADD COLUMN assignee_type varchar(10),
  ADD COLUMN id_assignee_person uuid,
  ADD COLUMN id_assignee_department uuid,
  ADD COLUMN assignee_name varchar(100),
  ADD CONSTRAINT fk_task_assignee_person FOREIGN KEY (id_assignee_person) REFERENCES person (id_user),
  ADD CONSTRAINT fk_task_assignee_department FOREIGN KEY (id_assignee_department) REFERENCES department (id_department),
  ADD CONSTRAINT ck_task_assignee CHECK (
       (assignee_type IS NULL AND id_assignee_person IS NULL AND id_assignee_department IS NULL)
    OR (assignee_type = 'USER' AND id_assignee_person IS NOT NULL AND id_assignee_department IS NULL)
    OR (assignee_type = 'QUEUE' AND id_assignee_department IS NOT NULL AND id_assignee_person IS NULL));

ALTER TABLE task_aud
  ADD COLUMN assignee_type varchar(10),
  ADD COLUMN id_assignee_person uuid,
  ADD COLUMN id_assignee_department uuid,
  ADD COLUMN assignee_name varchar(100);

-- 3. A task's quiz: ordered multiple-choice questions with exactly one correct option.
CREATE TABLE quiz_question (
  id_question  uuid NOT NULL,
  id_task      uuid NOT NULL,
  sort_order   integer NOT NULL,
  statement    varchar(500) NOT NULL,
  PRIMARY KEY (id_question),
  CONSTRAINT fk_quiz_question_task FOREIGN KEY (id_task) REFERENCES task (id_task) ON DELETE CASCADE
);
CREATE INDEX ix_quiz_question_task ON quiz_question (id_task);

CREATE TABLE quiz_option (
  id_option    uuid NOT NULL,
  id_question  uuid NOT NULL,
  sort_order   integer NOT NULL,
  label        varchar(300) NOT NULL,
  correct      boolean NOT NULL DEFAULT false,
  PRIMARY KEY (id_option),
  CONSTRAINT fk_quiz_option_question FOREIGN KEY (id_question) REFERENCES quiz_question (id_question) ON DELETE CASCADE
);
CREATE INDEX ix_quiz_option_question ON quiz_option (id_question);

-- 4. One row per person a task reaches, directly or through a queue: their progress.
CREATE TABLE task_assignment (
  id_assignment    uuid NOT NULL,
  id_task          uuid NOT NULL,
  id_person        uuid NOT NULL,
  id_department    uuid,          -- the queue it came through; NULL when assigned directly
  status           varchar(20) NOT NULL DEFAULT 'pendente',
  attempts         integer NOT NULL DEFAULT 0,
  best_score       integer,
  created_at       timestamp NOT NULL,
  last_attempt_at  timestamp,
  completed_at     timestamp,
  PRIMARY KEY (id_assignment),
  CONSTRAINT uk_task_assignment_task_person UNIQUE (id_task, id_person),
  CONSTRAINT fk_task_assignment_task FOREIGN KEY (id_task) REFERENCES task (id_task) ON DELETE CASCADE,
  CONSTRAINT fk_task_assignment_person FOREIGN KEY (id_person) REFERENCES person (id_user) ON DELETE CASCADE,
  CONSTRAINT fk_task_assignment_department FOREIGN KEY (id_department) REFERENCES department (id_department) ON DELETE SET NULL,
  CONSTRAINT ck_task_assignment_status CHECK (status IN ('pendente', 'em andamento', 'concluido'))
);
CREATE INDEX ix_task_assignment_person ON task_assignment (id_person);

-- 5. Graded attempts. Audited: each one is a quiz event on the timeline. The task and
--    person are copied in so an attempt's snapshot stands on its own.
CREATE TABLE quiz_attempt (
  id_attempt     uuid NOT NULL,
  id_assignment  uuid NOT NULL,
  id_task        uuid NOT NULL,
  id_person      uuid NOT NULL,
  correct_count  integer NOT NULL,
  total_count    integer NOT NULL,
  score          integer NOT NULL,
  passed         boolean NOT NULL,
  submitted_at   timestamp NOT NULL,
  PRIMARY KEY (id_attempt),
  CONSTRAINT fk_quiz_attempt_assignment FOREIGN KEY (id_assignment) REFERENCES task_assignment (id_assignment) ON DELETE CASCADE
);
CREATE INDEX ix_quiz_attempt_assignment ON quiz_attempt (id_assignment);

-- The option chosen for each question: what the person actually answered.
CREATE TABLE quiz_attempt_answer (
  id_attempt   uuid NOT NULL,
  id_question  uuid NOT NULL,
  id_option    uuid NOT NULL,
  correct      boolean NOT NULL,
  PRIMARY KEY (id_attempt, id_question),
  CONSTRAINT fk_quiz_attempt_answer_attempt FOREIGN KEY (id_attempt) REFERENCES quiz_attempt (id_attempt) ON DELETE CASCADE
);

CREATE TABLE quiz_attempt_aud (
  id_attempt     uuid     NOT NULL,
  rev            integer  NOT NULL,
  revtype        smallint NOT NULL,
  id_assignment  uuid,
  id_task        uuid,
  id_person      uuid,
  correct_count  integer,
  total_count    integer,
  score          integer,
  passed         boolean,
  submitted_at   timestamp,
  PRIMARY KEY (id_attempt, rev),
  CONSTRAINT fk_quiz_attempt_aud_revinfo FOREIGN KEY (rev) REFERENCES revinfo (rev)
);
