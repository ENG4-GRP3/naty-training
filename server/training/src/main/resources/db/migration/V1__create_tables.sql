CREATE EXTENSION IF NOT EXISTS pgcrypto;

DROP TABLE IF EXISTS business;
CREATE TABLE business (
  id_business uuid NOT NULL,
  address varchar(255) DEFAULT NULL,
  cep varchar(200) DEFAULT NULL,
  cnpj varchar(14) NOT NULL,
  created_at timestamp NOT NULL,
  name varchar(100) NOT NULL,
  situation varchar(20) NOT NULL,
  PRIMARY KEY (id_business),
  CONSTRAINT uk_business_cnpj UNIQUE (cnpj),
  CONSTRAINT uk_business_cep UNIQUE (cep),
  CONSTRAINT ck_business_situation CHECK (situation IN ('ativo','pendente','concluido','desativado'))
);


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
  situation varchar(20) NOT NULL,
  PRIMARY KEY (id_step),
  CONSTRAINT ck_step_situation CHECK (situation IN ('pendente','concluido'))
);


DROP TABLE IF EXISTS task;
CREATE TABLE task (
  id_task uuid NOT NULL,
  business varchar(255) NOT NULL,
  complete_at timestamp DEFAULT NULL,
  created_at timestamp NOT NULL,
  department varchar(255) NOT NULL,
  name varchar(100) NOT NULL,
  responsible varchar(255) DEFAULT NULL,
  status varchar(20) NOT NULL,
  step varchar(255) NOT NULL,
  PRIMARY KEY (id_task),
  CONSTRAINT ck_task_status CHECK (status IN ('pendente','agendado','em treinamento','concluido'))
);


DROP TABLE IF EXISTS "user";
CREATE TABLE "user" (
  id_user uuid NOT NULL,
  active varchar(10) NOT NULL,
  name varchar(100) NOT NULL,
  password varchar(20) NOT NULL,
  PRIMARY KEY (id_user),
  CONSTRAINT ck_user_active CHECK (active IN ('ativo','inativo'))
);
