INSERT INTO business (id_business, address, cep, cnpj, created_at, name, situation)
  VALUES ('df037f9f-2eaa-419d-a330-3150891f92f5', NULL, '85900000', '48055059000', '2026-04-04 10:52:09', 'naty', 'ativo');

INSERT INTO department (id_department, name, situation)
  VALUES (gen_random_uuid(), 'Comercial', 'pendente');

INSERT INTO step (id_step, name, situation)
  VALUES (gen_random_uuid(), 'Concluido', 'concluido');

INSERT INTO task (id_task, business, complete_at, created_at, department, name, responsible, status, step)
  VALUES (gen_random_uuid(), 'naty', '2026-04-04 11:03:56', '2026-04-04 11:03:56', 'comercial', 'Reunião com comercial', 'Bayer', 'concluido', 'Concluido');

INSERT INTO "user" (id_user, active, name, password)
  VALUES (gen_random_uuid(), 'ativo', 'Joabe', '1234');
