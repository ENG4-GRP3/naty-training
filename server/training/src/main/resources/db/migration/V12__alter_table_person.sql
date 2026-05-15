ALTER TABLE `task`
MODIFY COLUMN status 
ENUM('pendente', 'agendado', 'em treinamento', 'concluido', 'cancelado') 
NOT NULL;