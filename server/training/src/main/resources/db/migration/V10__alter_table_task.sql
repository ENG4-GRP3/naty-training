DROP TABLE IF EXISTS task;
CREATE TABLE task (
  id_task uuid NOT NULL,
  id_business uuid NOT NULL,
  complete_at timestamp DEFAULT NULL,
  created_at timestamp NOT NULL,
  department varchar(255) NOT NULL,
  name varchar(100) NOT NULL,
  responsible varchar(255) DEFAULT NULL,
  status varchar(20) NOT NULL,
  step varchar(255) NOT NULL,
  PRIMARY KEY (id_task),
  CONSTRAINT fk_task_business FOREIGN KEY (id_business) REFERENCES business (id_business),
  CONSTRAINT ck_task_status CHECK (status IN ('pendente','agendado','em treinamento','concluido'))
);
