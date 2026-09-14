DROP TABLE IF EXISTS department;

CREATE TABLE department (
  id_department uuid NOT NULL,
  name varchar(100) NOT NULL,
  situation varchar(20) NOT NULL,
  PRIMARY KEY (id_department),
  CONSTRAINT ck_department_situation CHECK (situation IN ('agendado','pendente','concluido','cancelado'))
);


DROP TABLE IF EXISTS step;
CREATE TABLE step (
  id_step uuid NOT NULL,
  name varchar(100) NOT NULL,
  description varchar(255) DEFAULT NULL,
  situation varchar(20) NOT NULL,
  complete_at timestamp DEFAULT NULL,
  PRIMARY KEY (id_step),
  CONSTRAINT ck_step_situation CHECK (situation IN ('pendente','concluido'))
);