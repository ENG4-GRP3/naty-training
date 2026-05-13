DROP TABLE IF EXISTS `department`;
DROP TABLE IF EXISTS `step`;

ALTER TABLE business ADD COLUMN `email` varchar(255) DEFAULT NULL;
ALTER TABLE business ADD COLUMN `phone` varchar(255) DEFAULT NULL;


