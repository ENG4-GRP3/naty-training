-- Demo data: companies, people, a populated Kanban board, quizzes with attempts, and
-- the timeline that leads up to all of it.
--
-- Runs only when DEMO_DATA=true (spring.flyway.placeholders.demo-data in application.yml).
-- Otherwise it is recorded as applied and changes nothing, so production stays clean: the
-- accounts below share a published password.
--
-- Logins (password for all of them: demo1234):
--   ADMIN       Marina Alves
--   SUPERVISOR  Rafael Nunes, Beatriz Rocha
--   USER        Lucas Ferreira, Juliana Martins, Thiago Barbosa, Camila Teixeira,
--               Gustavo Ribeiro, Fernanda Costa, Patricia Lima, Bruno Cardoso
--   inactive    Eduardo Pires (cannot sign in)
--
-- Nothing here can belong to anyone real: CNPJs have wrong check digits, phones and CEPs
-- use unassigned numbers, and emails use the reserved .example domain.
--
-- Dates are relative to the day it runs, so the board always looks current. Tasks are not
-- inserted in their final state: demo_event is replayed in order, writing the same
-- revisions Envers would, so a task and its last task_aud snapshot always agree.

DO $demo$
DECLARE
  v_today       date := (now() AT TIME ZONE 'America/Sao_Paulo')::date;
  -- "demo1234", as SecurityConfig's Pbkdf2PasswordEncoder encodes it
  v_password    varchar := '6e6174792d64656d48eba19ee6ed669d14f80a16985c7b5f652057cf7e0101f47ab092b0d337affc';
  v_video       varchar := 'https://www.youtube.com/watch?v=aqz-KE-bpKQ'; -- Big Buck Bunny (CC BY)
  e             record;
  v_task        uuid;
  v_at          timestamp;
  v_rev         integer;
  v_revtype     smallint;
  v_snapshot    boolean;
  v_status      varchar;
  v_type        varchar;
  v_name        varchar;
  v_queue       uuid;
  v_person      uuid;
  v_assignment  uuid;
  v_attempt     uuid;
  v_total       integer;
  v_correct     integer;
  v_score       integer;
  v_passed      boolean;
BEGIN
  IF lower('${demo-data}') <> 'true' THEN
    RAISE NOTICE 'Demo data skipped: DEMO_DATA is not true.';
    RETURN;
  END IF;

  -- 1. Companies -----------------------------------------------------------------------

  CREATE TEMP TABLE demo_business (
    name varchar, cnpj varchar, cep varchar, address varchar, phone varchar, email varchar,
    situation varchar, days_ago integer, id uuid DEFAULT gen_random_uuid()
  ) ON COMMIT DROP;

  INSERT INTO demo_business (name, cnpj, cep, address, phone, email, situation, days_ago) VALUES
    ('Nova Era Educação',        '99000008000100', '00000108', 'Av. Brasil, 2500 - Centro, Cascavel - PR',                '4500000008', 'contato@novaera.example',    'desativado', 120),
    ('Atlas Logística',          '99000001000100', '00000101', 'Av. Parigot de Souza, 85 - Jardim Gisela, Toledo - PR',   '4500000001', 'contato@atlas.example',      'ativo',       75),
    ('Horizonte Alimentos',      '99000002000100', '00000102', 'Rua Barão do Rio Branco, 410 - Vila Pioneiro, Toledo - PR', '4500000002', 'contato@horizonte.example', 'ativo',      55),
    ('Rota Sul Transportes',     '99000003000100', '00000103', 'Rod. BR-277, km 590 - Cascavel - PR',                     '4500000003', 'operacao@rotasul.example',   'ativo',       45),
    ('Vitória Farma',            '99000004000100', '00000104', 'Rua Raimundo Leonardi, 77 - Centro, Toledo - PR',         '4500000004', 'contato@vitoria.example',    'ativo',       42),
    ('Campo Verde Agro',         '99000005000100', '00000105', 'Linha São Francisco, s/n - Nova Santa Rosa - PR',         '4500000005', 'contato@campoverde.example', 'ativo',       26),
    ('Prisma Tecnologia',        '99000006000100', '00000106', 'Rua Sete de Setembro, 930 - Centro, Toledo - PR',         '4500000006', 'ti@prisma.example',          'pendente',    12),
    ('Porto Alto Contabilidade', '99000007000100', '00000107', 'Rua Guarani, 150 - Vila Industrial, Toledo - PR',         '4500000007', 'contato@portoalto.example',  'pendente',     4);

  INSERT INTO business (id_business, name, cnpj, cep, address, phone, email, situation, created_at)
  SELECT b.id, b.name, b.cnpj, b.cep, b.address, b.phone, b.email, b.situation,
         ((v_today - b.days_ago + time '08:30') AT TIME ZONE 'America/Sao_Paulo')::timestamp
    FROM demo_business b;

  -- 2. People, their login accounts and their queues -----------------------------------

  -- V23 seeded these, but an admin may have renamed or deleted one since
  INSERT INTO department (id_department, name, situation)
  SELECT gen_random_uuid(), v.name, 'pendente'
    FROM (VALUES ('Administrador'), ('Analista'), ('Comercial'), ('Master'), ('Suporte')) AS v(name)
   WHERE NOT EXISTS (SELECT 1 FROM department d WHERE lower(d.name) = lower(v.name));

  -- Supervisors stay out of the queues that receive quizzes, which only a USER can answer
  -- in the app
  CREATE TEMP TABLE demo_person (
    name varchar, role varchar, queues varchar[], active varchar, email varchar, phone varchar,
    id uuid DEFAULT gen_random_uuid()
  ) ON COMMIT DROP;

  INSERT INTO demo_person (name, role, queues, active, email, phone) VALUES
    ('Marina Alves',    'ADMIN',        '{Administrador,Master}', 'ativo',   'marina.alves@naty.example',    '45900000001'),
    ('Rafael Nunes',    'SUPERVISOR',   '{Master}',               'ativo',   'rafael.nunes@naty.example',    '45900000002'),
    ('Beatriz Rocha',   'SUPERVISOR',   '{Master}',               'ativo',   'beatriz.rocha@naty.example',   '45900000003'),
    ('Lucas Ferreira',  'COMMMON_USER', '{Suporte}',              'ativo',   'lucas.ferreira@naty.example',  '45900000004'),
    ('Juliana Martins', 'COMMMON_USER', '{Suporte}',              'ativo',   'juliana.martins@naty.example', '45900000005'),
    ('Thiago Barbosa',  'COMMMON_USER', '{Suporte,Analista}',     'ativo',   'thiago.barbosa@naty.example',  '45900000006'),
    ('Camila Teixeira', 'COMMMON_USER', '{Analista}',             'ativo',   'camila.teixeira@naty.example', '45900000007'),
    ('Gustavo Ribeiro', 'COMMMON_USER', '{Analista}',             'ativo',   'gustavo.ribeiro@naty.example', '45900000008'),
    ('Fernanda Costa',  'COMMMON_USER', '{Comercial}',            'ativo',   'fernanda.costa@naty.example',  '45900000009'),
    ('Patricia Lima',   'COMMMON_USER', '{Comercial}',            'ativo',   'patricia.lima@naty.example',   '45900000010'),
    ('Bruno Cardoso',   'COMMMON_USER', '{}',                     'ativo',   'bruno.cardoso@naty.example',   '45900000011'),
    ('Eduardo Pires',   'COMMMON_USER', '{Suporte}',              'inativo', 'eduardo.pires@naty.example',   '45900000012');

  INSERT INTO person (id_user, name, email, phone, active)
  SELECT p.id, p.name, p.email, p.phone, p.active FROM demo_person p;

  INSERT INTO users (user_name, password, account_non_expired, account_non_locked,
                     credentials_non_expired, enabled, id_person)
  SELECT p.name, v_password, true, true, true, p.active = 'ativo', p.id FROM demo_person p;

  INSERT INTO user_permission (id_user, id_permission)
  SELECT u.id, perm.id
    FROM demo_person p
    JOIN users u ON u.id_person = p.id
    JOIN permission perm ON perm.description = p.role;

  INSERT INTO person_department (id_person, id_department)
  SELECT p.id, d.id_department
    FROM demo_person p
   CROSS JOIN unnest(p.queues) AS q(name)
    JOIN department d ON lower(d.name) = lower(q.name);

  -- 3. Tasks and quizzes, before anything happens to them ------------------------------

  -- `steps` is the wire format without the done flags. A task with a quiz keeps its last
  -- step open until everyone passes, because ticking every step finishes the task.
  CREATE TEMP TABLE demo_task (
    key varchar, business varchar, name varchar, responsible varchar, queues varchar,
    steps varchar, video varchar, id uuid DEFAULT gen_random_uuid()
  ) ON COMMIT DROP;

  INSERT INTO demo_task (key, business, name, responsible, queues, steps, video) VALUES
    ('acesso',        'Nova Era Educação',        'Acesso ao sistema',                       'Rafael Nunes',  'Suporte',               'Primeiro login|Editar perfil', NULL),
    ('migracao',      'Nova Era Educação',        'Migração de dados antigos',               'Rafael Nunes',  'Administrador',         'Exportar base antiga|Conferir duplicados', NULL),
    ('primeiro',      'Atlas Logística',          'Primeiro acesso à plataforma',            'Rafael Nunes',  'Suporte,Administrador', 'Primeiro login|Redefinir senha|Editar perfil', NULL),
    ('chamados',      'Atlas Logística',          'Abertura e acompanhamento de chamados',   'Rafael Nunes',  'Suporte',               'Abrir chamado|Responder chamado|Avaliação da equipe', NULL),
    ('relatorios',    'Atlas Logística',          'Relatórios gerenciais',                   'Beatriz Rocha', 'Analista,Master',       'Criar modelo de relatório|Filtrar por período|Agendar envio por e-mail|Exportar em PDF', NULL),
    ('produtos',      'Horizonte Alimentos',      'Cadastro de produtos',                    'Rafael Nunes',  'Administrador,Analista', 'Cadastrar produto|Importar planilha|Revisar cadastros', NULL),
    ('indicadores',   'Horizonte Alimentos',      'Leitura de indicadores',                  'Beatriz Rocha', 'Analista',              'Ler painel de indicadores|Comparar períodos|Avaliação da equipe', NULL),
    ('duplicada',     'Horizonte Alimentos',      'Controle de estoque (duplicada)',         'Rafael Nunes',  'Administrador',         'Registrar entrada|Registrar saída', NULL),
    ('estoque',       'Horizonte Alimentos',      'Controle de estoque',                     'Beatriz Rocha', 'Administrador',         'Registrar entrada|Registrar saída|Fazer inventário', NULL),
    ('roteirizacao',  'Rota Sul Transportes',     'Roteirização de entregas',                'Rafael Nunes',  'Analista',              'Mapear rotas|Configurar veículos|Validar roteiros', NULL),
    ('kanban',        'Rota Sul Transportes',     'Uso do Kanban',                           'Rafael Nunes',  'Suporte,Analista',      'Mover cards|Agendar treinamento|Concluir etapas|Ver histórico', NULL),
    ('propostas',     'Rota Sul Transportes',     'Cadastro de clientes e propostas',        'Beatriz Rocha', 'Comercial',             'Cadastrar cliente|Montar proposta|Avaliação da equipe', NULL),
    ('passos',        'Vitória Farma',            'Primeiros passos na plataforma',          'Marina Alves',  'Comercial',             '', v_video),
    ('usuarios',      'Vitória Farma',            'Gestão de usuários',                      'Beatriz Rocha', 'Administrador',         'Criar usuário|Alterar perfil|Desativar usuário', NULL),
    ('senhas',        'Vitória Farma',            'Segurança e senhas',                      'Marina Alves',  'Administrador,Suporte', '', v_video),
    ('importacao',    'Campo Verde Agro',         'Importação de cadastros',                 'Rafael Nunes',  'Administrador,Master',  'Preparar planilha|Importar dados|Conferir resultado', NULL),
    ('atendimento',   'Campo Verde Agro',         'Atendimento multicanal',                  'Rafael Nunes',  'Suporte',               'Configurar canais|Simular atendimento|Avaliação da equipe', NULL),
    ('departamentos', 'Campo Verde Agro',         'Configurar departamentos',                'Beatriz Rocha', 'Administrador',         'Criar departamentos|Definir supervisores|Vincular usuários|Revisar permissões', NULL),
    ('reuniao',       'Prisma Tecnologia',        'Reunião de implantação',                  'Beatriz Rocha', 'Comercial,Master',      'Apresentar cronograma|Definir responsáveis', NULL),
    ('filiais',       'Prisma Tecnologia',        'Cadastro de empresas e filiais',          'Rafael Nunes',  'Administrador,Master',  'Cadastrar empresa matriz|Cadastrar filiais', NULL),
    ('requisitos',    'Porto Alto Contabilidade', 'Levantamento de requisitos',              'Beatriz Rocha', 'Analista',              'Entrevistar a equipe|Documentar processos|Validar com o cliente', NULL),
    ('portal',        'Porto Alto Contabilidade', 'Portal do cliente',                       'Marina Alves',  'Comercial',             'Liberar acessos|Apresentar notificações', NULL);

  -- `correct` is the 1-based position of the right option
  CREATE TEMP TABLE demo_question (
    task varchar, sort_order integer, statement varchar, correct integer, options varchar[],
    id uuid DEFAULT gen_random_uuid()
  ) ON COMMIT DROP;

  INSERT INTO demo_question (task, sort_order, statement, correct, options) VALUES
    ('chamados', 0, 'Qual é o primeiro passo ao receber a solicitação de um cliente?', 2,
      ARRAY['Encerrar a conversa', 'Abrir um chamado com a descrição do problema', 'Encaminhar para o comercial']),
    ('chamados', 1, 'Como definir a prioridade de um chamado?', 1,
      ARRAY['Pelo impacto e pela urgência', 'Pela ordem alfabética do cliente', 'Todos têm a mesma prioridade']),
    ('chamados', 2, 'Quando um chamado pode ser encerrado?', 3,
      ARRAY['Assim que for respondido', 'Ao fim do expediente', 'Depois que o cliente confirmar a solução']),
    ('chamados', 3, 'Onde fica registrado tudo o que foi feito em um chamado?', 2,
      ARRAY['No e-mail do atendente', 'No histórico do chamado', 'Em nenhum lugar']),

    ('indicadores', 0, 'O que o percentual de conclusão mostra?', 2,
      ARRAY['Quantas pessoas acessaram o sistema', 'Quanto do treinamento já foi concluído', 'Quantos chamados estão abertos']),
    ('indicadores', 1, 'Qual filtro mostra os dados de um único cliente?', 1,
      ARRAY['Empresa', 'Fila', 'Status']),
    ('indicadores', 2, 'Como ver apenas os dados de um período?', 1,
      ARRAY['Filtrando pelas datas de início e fim', 'Trocando de usuário', 'Não é possível']),
    ('indicadores', 3, 'Um indicador caiu de repente. O que fazer primeiro?', 2,
      ARRAY['Apagar o indicador', 'Conferir os filtros e o período', 'Avisar todos os clientes']),
    ('indicadores', 4, 'Quem pode exportar o relatório do histórico?', 2,
      ARRAY['Qualquer usuário', 'Administradores e supervisores', 'Somente o cliente']),

    ('propostas', 0, 'Qual dado identifica a empresa e não pode se repetir no cadastro?', 3,
      ARRAY['Nome fantasia', 'Telefone', 'CNPJ']),
    ('propostas', 1, 'O que conferir antes de enviar uma proposta?', 1,
      ARRAY['Os valores, o prazo e os dados do cliente', 'Apenas o logotipo', 'Nada, o sistema confere sozinho']),
    ('propostas', 2, 'O cliente mudou de endereço. O que fazer?', 2,
      ARRAY['Criar um novo cadastro', 'Editar o cadastro existente', 'Excluir o cliente']),
    ('propostas', 3, 'Qual é a situação de uma empresa que ainda não iniciou a implantação?', 1,
      ARRAY['Pendente', 'Ativa', 'Desativada']),

    ('passos', 0, 'Onde alterar a própria senha?', 2,
      ARRAY['No Dashboard', 'No perfil', 'Na tela de empresas']),
    ('passos', 1, 'Onde aparecem as tarefas atribuídas a você?', 1,
      ARRAY['Em Minhas Tarefas', 'Em Usuários', 'Em Empresas']),
    ('passos', 2, 'Quantas vezes o questionário pode ser refeito até a aprovação?', 3,
      ARRAY['Uma vez', 'Três vezes', 'Quantas forem necessárias']),

    ('senhas', 0, 'Qual destas é a senha mais segura?', 3,
      ARRAY['123456', 'O nome da empresa', 'Uma frase longa com letras, números e símbolos']),
    ('senhas', 1, 'Um colega pediu a sua senha emprestada. O que fazer?', 1,
      ARRAY['Não compartilhar e orientar a pedir um acesso próprio', 'Enviar por e-mail', 'Anotar em um papel']),
    ('senhas', 2, 'Você suspeita que alguém usou a sua conta. Qual é o primeiro passo?', 2,
      ARRAY['Esperar alguns dias', 'Trocar a senha e avisar o administrador', 'Criar outra conta']),
    ('senhas', 3, 'O que fazer ao se afastar do computador?', 1,
      ARRAY['Bloquear a tela', 'Deixar a sessão aberta', 'Desligar o monitor']),

    ('atendimento', 0, 'O que fazer no início de um atendimento?', 2,
      ARRAY['Pedir que o cliente aguarde', 'Identificar-se e confirmar os dados do cliente', 'Transferir para outro setor']),
    ('atendimento', 1, 'O cliente está irritado. Qual é a melhor postura?', 1,
      ARRAY['Ouvir, manter a calma e buscar a solução', 'Responder no mesmo tom', 'Encerrar o atendimento']),
    ('atendimento', 2, 'Você não sabe a resposta. O que fazer?', 2,
      ARRAY['Inventar uma resposta', 'Informar um prazo e consultar a equipe', 'Ignorar a pergunta']),
    ('atendimento', 3, 'O cliente entrou em contato por dois canais. Como registrar?', 2,
      ARRAY['Um chamado para cada canal', 'Um único chamado com os dois contatos', 'Não registrar']),
    ('atendimento', 4, 'Como finalizar um atendimento?', 1,
      ARRAY['Confirmando se a dúvida foi resolvida', 'Sem aviso', 'Pedindo que o cliente ligue de novo']);

  -- 4. What happened, as the timeline tells it -----------------------------------------

  --   criar         [USER:person | QUEUE:queue]  create the task, with its quiz if it has one
  --   atribuir      USER:person | QUEUE:queue    assign it
  --   agendar       days from today              schedule it
  --   mover         status                       move its card
  --   etapa         1-based position             flip a step
  --   responsavel   name                         change who is responsible
  --   responder     wrong answers                the actor answers its quiz
  --   cancelar, restaurar, excluir
  --
  -- Always at least one day ago, so nothing is in the future whatever time it runs.
  CREATE TEMP TABLE demo_event (
    days_ago integer, time_of_day time, actor varchar, task varchar, action varchar, arg varchar
  ) ON COMMIT DROP;

  INSERT INTO demo_event (days_ago, time_of_day, actor, task, action, arg) VALUES
    (110, '09:00', 'Rafael Nunes',    'acesso',        'criar',       NULL),
    (108, '10:20', 'Rafael Nunes',    'acesso',        'agendar',     '-105'),
    (105, '09:30', 'Rafael Nunes',    'acesso',        'mover',       'em treinamento'),
    (105, '10:10', 'Rafael Nunes',    'acesso',        'etapa',       '1'),
    (105, '10:55', 'Rafael Nunes',    'acesso',        'etapa',       '2'),

    (100, '14:00', 'Rafael Nunes',    'migracao',      'criar',       NULL),
    ( 85, '16:40', 'Marina Alves',    'migracao',      'cancelar',    NULL),

    ( 70, '09:10', 'Rafael Nunes',    'primeiro',      'criar',       NULL),
    ( 69, '10:00', 'Rafael Nunes',    'primeiro',      'agendar',     '-66'),
    ( 66, '09:30', 'Rafael Nunes',    'primeiro',      'mover',       'em treinamento'),
    ( 66, '10:15', 'Rafael Nunes',    'primeiro',      'etapa',       '1'),
    ( 66, '10:50', 'Rafael Nunes',    'primeiro',      'etapa',       '2'),
    ( 66, '11:30', 'Rafael Nunes',    'primeiro',      'etapa',       '3'),

    ( 62, '14:00', 'Marina Alves',    'chamados',      'criar',       'QUEUE:Suporte'),
    ( 61, '09:00', 'Rafael Nunes',    'chamados',      'agendar',     '-58'),
    ( 58, '14:00', 'Lucas Ferreira',  'chamados',      'responder',   '0'),
    ( 58, '15:20', 'Juliana Martins', 'chamados',      'responder',   '2'),
    ( 57, '09:00', 'Rafael Nunes',    'chamados',      'etapa',       '1'),
    ( 57, '09:40', 'Rafael Nunes',    'chamados',      'etapa',       '2'),
    ( 57, '15:00', 'Thiago Barbosa',  'chamados',      'responder',   '1'),
    ( 56, '10:30', 'Juliana Martins', 'chamados',      'responder',   '0'),
    ( 56, '11:00', 'Rafael Nunes',    'chamados',      'etapa',       '3'),

    ( 50, '08:45', 'Rafael Nunes',    'produtos',      'criar',       NULL),
    ( 49, '13:30', 'Rafael Nunes',    'produtos',      'agendar',     '-45'),
    ( 45, '09:00', 'Rafael Nunes',    'produtos',      'mover',       'em treinamento'),
    ( 45, '10:30', 'Rafael Nunes',    'produtos',      'etapa',       '1'),
    ( 44, '09:20', 'Rafael Nunes',    'produtos',      'etapa',       '2'),
    ( 44, '16:10', 'Rafael Nunes',    'produtos',      'etapa',       '3'),

    ( 38, '09:00', 'Marina Alves',    'passos',        'criar',       'USER:Fernanda Costa'),
    ( 36, '10:00', 'Fernanda Costa',  'passos',        'responder',   '1'),
    ( 35, '09:15', 'Fernanda Costa',  'passos',        'responder',   '0'),

    ( 30, '11:00', 'Rafael Nunes',    'roteirizacao',  'criar',       NULL),
    ( 28, '15:00', 'Rafael Nunes',    'roteirizacao',  'agendar',     '-15'),
    ( 17, '08:50', 'Rafael Nunes',    'roteirizacao',  'cancelar',    NULL),

    ( 28, '09:30', 'Beatriz Rocha',   'usuarios',      'criar',       NULL),
    ( 27, '10:45', 'Beatriz Rocha',   'usuarios',      'agendar',     '-14'),
    ( 15, '17:00', 'Beatriz Rocha',   'usuarios',      'cancelar',    NULL),
    (  8, '09:05', 'Marina Alves',    'usuarios',      'restaurar',   NULL),
    (  5, '10:00', 'Marina Alves',    'usuarios',      'responsavel', 'Rafael Nunes'),
    (  1, '11:20', 'Rafael Nunes',    'usuarios',      'agendar',     '7'),

    ( 25, '10:00', 'Rafael Nunes',    'kanban',        'criar',       NULL),
    ( 24, '14:30', 'Rafael Nunes',    'kanban',        'agendar',     '-12'),
    ( 12, '09:00', 'Rafael Nunes',    'kanban',        'mover',       'em treinamento'),
    ( 12, '10:40', 'Rafael Nunes',    'kanban',        'etapa',       '1'),
    (  4, '14:15', 'Rafael Nunes',    'kanban',        'etapa',       '2'),

    ( 22, '08:40', 'Rafael Nunes',    'importacao',    'criar',       NULL),
    ( 21, '09:50', 'Rafael Nunes',    'importacao',    'agendar',     '-10'),
    ( 10, '13:30', 'Rafael Nunes',    'importacao',    'mover',       'em treinamento'),
    ( 10, '15:10', 'Rafael Nunes',    'importacao',    'etapa',       '1'),
    (  3, '10:25', 'Rafael Nunes',    'importacao',    'etapa',       '2'),

    ( 20, '09:00', 'Beatriz Rocha',   'relatorios',    'criar',       NULL),
    ( 18, '11:15', 'Beatriz Rocha',   'relatorios',    'agendar',     '-8'),
    (  8, '14:00', 'Beatriz Rocha',   'relatorios',    'mover',       'em treinamento'),
    (  8, '15:00', 'Beatriz Rocha',   'relatorios',    'etapa',       '1'),
    (  6, '10:10', 'Beatriz Rocha',   'relatorios',    'etapa',       '2'),
    (  5, '16:30', 'Beatriz Rocha',   'relatorios',    'etapa',       '2'),
    (  3, '11:45', 'Beatriz Rocha',   'relatorios',    'etapa',       '2'),

    ( 16, '10:00', 'Marina Alves',    'indicadores',   'criar',       'QUEUE:Analista'),
    ( 15, '09:40', 'Beatriz Rocha',   'indicadores',   'agendar',     '-10'),
    ( 10, '14:30', 'Camila Teixeira', 'indicadores',   'responder',   '0'),
    (  9, '16:00', 'Gustavo Ribeiro', 'indicadores',   'responder',   '2'),
    (  7, '09:30', 'Beatriz Rocha',   'indicadores',   'etapa',       '1'),

    ( 14, '08:55', 'Marina Alves',    'atendimento',   'criar',       'QUEUE:Suporte'),
    ( 11, '13:45', 'Rafael Nunes',    'atendimento',   'agendar',     '-7'),
    (  7, '10:20', 'Lucas Ferreira',  'atendimento',   'responder',   '1'),
    (  6, '15:35', 'Juliana Martins', 'atendimento',   'responder',   '3'),
    (  4, '09:10', 'Rafael Nunes',    'atendimento',   'etapa',       '1'),
    (  2, '14:50', 'Juliana Martins', 'atendimento',   'responder',   '2'),

    ( 13, '11:30', 'Rafael Nunes',    'duplicada',     'criar',       NULL),
    ( 12, '08:35', 'Rafael Nunes',    'duplicada',     'excluir',     NULL),

    ( 10, '09:15', 'Beatriz Rocha',   'reuniao',       'criar',       NULL),
    (  7, '16:20', 'Beatriz Rocha',   'reuniao',       'agendar',     '2'),

    (  9, '10:30', 'Beatriz Rocha',   'estoque',       'criar',       NULL),
    (  2, '09:25', 'Beatriz Rocha',   'estoque',       'agendar',     '5'),

    (  8, '13:50', 'Rafael Nunes',    'filiais',       'criar',       NULL),

    (  6, '08:50', 'Marina Alves',    'propostas',     'criar',       'QUEUE:Comercial'),
    (  4, '11:05', 'Beatriz Rocha',   'propostas',     'agendar',     '3'),

    (  5, '14:40', 'Beatriz Rocha',   'departamentos', 'criar',       NULL),
    (  3, '09:00', 'Marina Alves',    'senhas',        'criar',       'USER:Bruno Cardoso'),
    (  3, '15:15', 'Beatriz Rocha',   'requisitos',    'criar',       NULL),

    (  2, '10:05', 'Marina Alves',    'portal',        'criar',       NULL),
    (  1, '09:35', 'Marina Alves',    'portal',        'atribuir',    'USER:Patricia Lima');

  -- A misspelled task or actor would otherwise drop out of the replay unnoticed
  IF EXISTS (SELECT 1 FROM demo_event ev
              WHERE NOT EXISTS (SELECT 1 FROM demo_task dt WHERE dt.key = ev.task)
                 OR NOT EXISTS (SELECT 1 FROM demo_person p WHERE p.name = ev.actor)) THEN
    RAISE EXCEPTION 'Demo data: an event names an unknown task or person.';
  END IF;

  -- 5. Replay --------------------------------------------------------------------------

  FOR e IN
    SELECT ev.actor, ev.task, ev.action, ev.arg, dt.id AS task_id, p.id AS actor_id,
           (v_today - ev.days_ago + ev.time_of_day) AT TIME ZONE 'America/Sao_Paulo' AS at
      FROM demo_event ev
      JOIN demo_task dt ON dt.key = ev.task
      JOIN demo_person p ON p.name = ev.actor
     ORDER BY at, ev.task
  LOOP
    v_task := e.task_id;
    v_at := e.at::timestamp; -- in the session's zone, which is the JVM's, as LocalDateTime.now() is
    v_revtype := 1;
    v_snapshot := true;

    INSERT INTO revinfo (rev, revtstmp, username)
    VALUES (nextval('revinfo_seq'), (extract(epoch FROM e.at) * 1000)::bigint, e.actor)
    RETURNING rev INTO v_rev;

    CASE e.action
      WHEN 'criar' THEN
        v_revtype := 0;

        INSERT INTO task (id_task, id_business, name, responsible, department, step, status,
                          created_at, quiz_video_url)
        SELECT dt.id, b.id, dt.name, dt.responsible, dt.queues,
               CASE WHEN dt.steps = '' THEN '' ELSE '0::' || replace(dt.steps, '|', '|0::') END,
               'pendente', v_at, dt.video
          FROM demo_task dt
          JOIN demo_business b ON b.name = dt.business
         WHERE dt.id = v_task;

        INSERT INTO quiz_question (id_question, id_task, sort_order, statement)
        SELECT q.id, v_task, q.sort_order, q.statement
          FROM demo_question q
         WHERE q.task = e.task;

        INSERT INTO quiz_option (id_option, id_question, sort_order, label, correct)
        SELECT gen_random_uuid(), q.id, o.position - 1, o.label, o.position = q.correct
          FROM demo_question q
         CROSS JOIN unnest(q.options) WITH ORDINALITY AS o(label, position)
         WHERE q.task = e.task;

      WHEN 'atribuir' THEN
        NULL; -- below, as a task can also be created already assigned

      WHEN 'agendar' THEN
        UPDATE task SET status = 'agendado', complete_at = v_today + e.arg::integer WHERE id_task = v_task;

      WHEN 'mover' THEN
        UPDATE task SET status = e.arg WHERE id_task = v_task;

      WHEN 'cancelar' THEN
        UPDATE task SET status = 'cancelado' WHERE id_task = v_task;

      WHEN 'restaurar' THEN
        UPDATE task SET status = 'pendente' WHERE id_task = v_task;

      WHEN 'responsavel' THEN
        UPDATE task SET responsible = e.arg WHERE id_task = v_task;

      WHEN 'etapa' THEN
        -- Ticking the last step finishes the task, as both clients do
        UPDATE task t
           SET step = flipped.step,
               status = CASE WHEN flipped.step !~ '(^|\|)0::' THEN 'concluido'
                             WHEN t.status = 'concluido' THEN 'em treinamento'
                             ELSE t.status END
          FROM (SELECT string_agg(
                         CASE WHEN s.position = e.arg::integer
                              THEN CASE WHEN left(s.piece, 1) = '1' THEN '0' ELSE '1' END || substr(s.piece, 2)
                              ELSE s.piece END,
                         '|' ORDER BY s.position) AS step
                  FROM task cur
                 CROSS JOIN unnest(string_to_array(cur.step, '|')) WITH ORDINALITY AS s(piece, position)
                 WHERE cur.id_task = v_task) AS flipped
         WHERE t.id_task = v_task;

      WHEN 'responder' THEN
        -- QuizService.submit, then AssignmentService.refreshTaskStatus
        SELECT a.id_assignment INTO STRICT v_assignment
          FROM task_assignment a
         WHERE a.id_task = v_task AND a.id_person = e.actor_id AND a.status <> 'concluido';

        SELECT count(*) INTO v_total FROM quiz_question q WHERE q.id_task = v_task;
        v_correct := v_total - e.arg::integer;
        v_score := v_correct * 100 / v_total;
        v_passed := v_correct * 100 > v_total * 70;
        v_attempt := gen_random_uuid();

        INSERT INTO quiz_attempt (id_attempt, id_assignment, id_task, id_person, correct_count,
                                  total_count, score, passed, submitted_at)
        VALUES (v_attempt, v_assignment, v_task, e.actor_id, v_correct, v_total, v_score, v_passed, v_at);

        INSERT INTO quiz_attempt_aud (id_attempt, rev, revtype, id_assignment, id_task, id_person,
                                      correct_count, total_count, score, passed, submitted_at)
        VALUES (v_attempt, v_rev, 0, v_assignment, v_task, e.actor_id,
                v_correct, v_total, v_score, v_passed, v_at);

        -- The wrong answers are to the last questions
        INSERT INTO quiz_attempt_answer (id_attempt, id_question, id_option, correct)
        SELECT v_attempt, q.id_question, chosen.id_option, chosen.correct
          FROM quiz_question q
         CROSS JOIN LATERAL (
               SELECT o.id_option, o.correct
                 FROM quiz_option o
                WHERE o.id_question = q.id_question AND o.correct = (q.sort_order < v_correct)
                ORDER BY o.sort_order
                LIMIT 1) AS chosen
         WHERE q.id_task = v_task;

        UPDATE task_assignment
           SET attempts = attempts + 1,
               best_score = greatest(best_score, v_score),
               last_attempt_at = v_at,
               status = CASE WHEN v_passed THEN 'concluido' ELSE 'em andamento' END,
               completed_at = CASE WHEN v_passed THEN v_at END
         WHERE id_assignment = v_assignment;

        SELECT t.status INTO v_status FROM task t WHERE t.id_task = v_task;
        IF NOT EXISTS (SELECT 1 FROM task_assignment a WHERE a.id_task = v_task AND a.status <> 'concluido') THEN
          v_snapshot := v_status NOT IN ('concluido', 'cancelado');
          v_status := 'concluido';
        ELSE
          v_snapshot := v_status IN ('pendente', 'agendado');
          v_status := 'em treinamento';
        END IF;
        IF v_snapshot THEN
          UPDATE task SET status = v_status WHERE id_task = v_task;
        END IF;

      WHEN 'excluir' THEN
        v_revtype := 2; -- store_data_at_delete: the last state is kept, so it is copied first
    END CASE;

    IF e.action IN ('criar', 'atribuir') AND e.arg IS NOT NULL THEN
      v_type := split_part(e.arg, ':', 1);
      v_name := split_part(e.arg, ':', 2);
      v_queue := NULL;
      v_person := NULL;
      IF v_type = 'QUEUE' THEN
        SELECT d.id_department, d.name INTO STRICT v_queue, v_name
          FROM department d WHERE lower(d.name) = lower(v_name);
      ELSE
        SELECT p.id INTO STRICT v_person FROM demo_person p WHERE p.name = v_name;
      END IF;

      UPDATE task
         SET assignee_type = v_type, id_assignee_person = v_person,
             id_assignee_department = v_queue, assignee_name = v_name
       WHERE id_task = v_task;

      -- Demo people only: these tasks were finished, or under way, before anyone else joined
      INSERT INTO task_assignment (id_assignment, id_task, id_person, id_department, created_at)
      SELECT gen_random_uuid(), v_task, p.id, v_queue, v_at
        FROM demo_person p
       WHERE p.id = v_person
          OR (p.active = 'ativo' AND EXISTS (SELECT 1 FROM person_department pd
                                              WHERE pd.id_person = p.id AND pd.id_department = v_queue));
    END IF;

    IF v_snapshot THEN
      INSERT INTO task_aud (id_task, rev, revtype, name, id_business, responsible, step, department,
                            created_at, complete_at, status, assignee_type, id_assignee_person,
                            id_assignee_department, assignee_name, quiz_video_url)
      SELECT t.id_task, v_rev, v_revtype, t.name, t.id_business, t.responsible, t.step, t.department,
             t.created_at, t.complete_at, t.status, t.assignee_type, t.id_assignee_person,
             t.id_assignee_department, t.assignee_name, t.quiz_video_url
        FROM task t
       WHERE t.id_task = v_task;
    END IF;

    IF e.action = 'excluir' THEN
      DELETE FROM task WHERE id_task = v_task;
    END IF;
  END LOOP;

  -- 6. Queue auto-sync, for a database that was already in use: its people join the open
  --    demo tasks of their queues, and the demo people join its open queue tasks.
  INSERT INTO task_assignment (id_assignment, id_task, id_person, id_department, created_at)
  SELECT gen_random_uuid(), t.id_task, p.id_user, t.id_assignee_department, localtimestamp
    FROM task t
    JOIN person_department pd ON pd.id_department = t.id_assignee_department
    JOIN person p ON p.id_user = pd.id_person AND p.active = 'ativo'
   WHERE t.assignee_type = 'QUEUE'
     AND t.status NOT IN ('concluido', 'cancelado')
  ON CONFLICT (id_task, id_person) DO NOTHING;
END
$demo$;
