INSERT INTO business (id_business, address, cep, cnpj, created_at, name, situation)
  VALUES ('d513ca1a-4084-11f1-964e-0254afbe8de6', NULL, '85900001', '48055059001', '2026-04-04 10:52:09', 'naty-2', 'ativo');

UPDATE task
  SET id_business = 'd513ca1a-4084-11f1-964e-0254afbe8de6'
  WHERE id_business = 'df037f9f-2eaa-419d-a330-3150891f92f5';
