DROP TABLE IF EXISTS `task`;
CREATE TABLE `task` (
  `id_task` binary(16) NOT NULL,
  `id_business` binary(16) NOT NULL, 
  `complete_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL,
  `department` varchar(255) NOT NULL,
  `name` varchar(100) NOT NULL,
  `responsible` varchar(255) DEFAULT NULL,
  `status` enum('pendente','agendado','em treinamento','concluido') NOT NULL,
  `step` varchar(255) NOT NULL,
  PRIMARY KEY (`id_task`),
  CONSTRAINT `fk_task_business` FOREIGN KEY (`id_business`) REFERENCES `business` (`id_business`)
);