DROP TABLE IF EXISTS `business`;
CREATE TABLE `business` (
  `id_business` binary(16) NOT NULL,
  `address` varchar(255) DEFAULT NULL,
  `cep` varchar(200) DEFAULT NULL,
  `cnpj` varchar(14) NOT NULL,
  `created_at` datetime NOT NULL,
  `name` varchar(100) NOT NULL,
  `situation` enum('ativo','pendente','concluido','desativado') NOT NULL,
  PRIMARY KEY (`id_business`),
  UNIQUE KEY `UKfr6rax8o8kgokh1gx4s4s9uoj` (`cnpj`),
  UNIQUE KEY `UKco065hp64qixgg8861nnwi1pw` (`cep`)
);


DROP TABLE IF EXISTS `department`;
CREATE TABLE `department` (
  `id_department` binary(16) NOT NULL,
  `name` varchar(100) NOT NULL,
  `situation` enum('agendado','pendente','concluido','cancelado') NOT NULL,
  PRIMARY KEY (`id_department`)
);


DROP TABLE IF EXISTS `step`;
CREATE TABLE `step` (
  `id_step` binary(16) NOT NULL,
  `name` varchar(100) NOT NULL,
  `situation` enum('pendente','concluido') NOT NULL,
  PRIMARY KEY (`id_step`)
);


DROP TABLE IF EXISTS `task`;
CREATE TABLE `task` (
  `id_task` binary(16) NOT NULL,
  `business` varchar(255) NOT NULL,
  `complete_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL,
  `department` varchar(255) NOT NULL,
  `name` varchar(100) NOT NULL,
  `responsible` varchar(255) DEFAULT NULL,
  `status` enum('pendente','agendado','em treinamento','concluido') NOT NULL,
  `step` varchar(255) NOT NULL,
  PRIMARY KEY (`id_task`)
);


DROP TABLE IF EXISTS `user`;
CREATE TABLE `user` (
  `id_user` binary(16) NOT NULL,
  `active` enum('ativo','inativo') NOT NULL,
  `name` varchar(100) NOT NULL,
  `password` varchar(20) NOT NULL,
  PRIMARY KEY (`id_user`)
);