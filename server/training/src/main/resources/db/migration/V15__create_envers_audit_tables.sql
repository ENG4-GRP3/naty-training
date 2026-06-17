-- Hibernate Envers audit tables.
-- ddl-auto is 'none', so Envers cannot create these itself; they are owned here.
-- Column names/types mirror what Hibernate Envers expects:
--   * revinfo            -> custom @RevisionEntity (AuditRevisionEntity): rev / revtstmp / username
--   * task_aud           -> snapshot of the audited `task` row per revision, + rev + revtype
--   * revtype: 0 = ADD (insert), 1 = MOD (update), 2 = DEL (delete)
-- IMPORTANT: any future column added to `task` must also be added to `task_aud`,
-- otherwise Envers inserts will fail at runtime.

CREATE SEQUENCE IF NOT EXISTS revinfo_seq START WITH 1 INCREMENT BY 1;

CREATE TABLE revinfo (
  rev       integer NOT NULL,
  revtstmp  bigint,
  username  varchar(255),
  PRIMARY KEY (rev)
);

CREATE TABLE task_aud (
  id_task      uuid     NOT NULL,
  rev          integer  NOT NULL,
  revtype      smallint NOT NULL,
  name         varchar(100),
  id_business  uuid,
  responsible  varchar(255),
  step         varchar(255),
  department   varchar(255),
  created_at   timestamp,
  complete_at  timestamp,
  status       varchar(20),
  PRIMARY KEY (id_task, rev),
  CONSTRAINT fk_task_aud_revinfo FOREIGN KEY (rev) REFERENCES revinfo (rev)
);
