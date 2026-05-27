ALTER TABLE task DROP CONSTRAINT ck_task_status;
ALTER TABLE task ADD CONSTRAINT ck_task_status
  CHECK (status IN ('pendente','agendado','em treinamento','concluido','cancelado'));
