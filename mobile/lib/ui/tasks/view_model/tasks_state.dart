import '../../../domain/models/task_models.dart';

/// Estado simples da tela de tarefas para gerenciar as seções e expansões.
class TasksScreenState {
  const TasksScreenState({required this.sections});

  final List<TaskSection> sections;

  TasksScreenState copyWith({List<TaskSection>? sections}) {
    return TasksScreenState(sections: sections ?? this.sections);
  }
}

// Perfis do protótipo (cores do Figma)
const _suporte = TaskRoleTag(label: 'Suporte', colorHex: 0xFFB5B544);
const _admin = TaskRoleTag(label: 'Administrador', colorHex: 0xFFB54446);
const _master = TaskRoleTag(label: 'Master', colorHex: 0xFF445EB5);
const _analista = TaskRoleTag(label: 'Analista', colorHex: 0xFF5BB544);

// Datas relativas a hoje para os mocks parecerem prazos reais
String _dateInDays(int days) {
  final date = DateTime.now().add(Duration(days: days));
  String twoDigits(int value) => value.toString().padLeft(2, '0');
  return '${twoDigits(date.day)}/${twoDigits(date.month)}/${date.year}';
}

/// Estado mock inicial com os dados exibidos no mockup de design.
TasksScreenState createInitialTasksState() {
  return TasksScreenState(
    sections: [
      TaskSection(
        title: 'Pendente',
        tasks: [
          TaskItem(
            id: 'task-1',
            title: 'Gestão de tarefas',
            date: _dateInDays(2),
            isExpanded: true,
            roles: const [_suporte, _admin, _master, _analista],
            steps: const [
              TaskStepItem(title: 'Ensinar a adicionar'),
              TaskStepItem(title: 'Ensinar a editar'),
              TaskStepItem(title: 'Ensinar a remover'),
              TaskStepItem(title: 'Ensinar a filtrar'),
              TaskStepItem(title: 'Ensinar a exportar relatório'),
            ],
          ),
          TaskItem(
            id: 'task-2',
            title: 'Cadastro de empresas',
            date: _dateInDays(4),
            roles: const [_admin, _master],
            steps: const [
              TaskStepItem(title: 'Cadastrar empresa matriz'),
              TaskStepItem(title: 'Cadastrar filiais'),
            ],
          ),
          TaskItem(
            id: 'task-3',
            title: 'Configurar departamentos',
            date: _dateInDays(7),
            roles: const [_admin],
            steps: const [
              TaskStepItem(title: 'Criar departamentos'),
              TaskStepItem(title: 'Definir supervisores'),
              TaskStepItem(title: 'Vincular usuários'),
              TaskStepItem(title: 'Revisar permissões'),
            ],
          ),
        ],
      ),
      TaskSection(
        title: 'Ag. Treinamento',
        tasks: [
          TaskItem(
            id: 'task-4',
            title: 'Treinamento do suporte',
            date: _dateInDays(9),
            roles: const [_suporte],
            steps: const [
              TaskStepItem(title: 'Abrir chamado'),
              TaskStepItem(title: 'Responder chamado'),
              TaskStepItem(title: 'Encerrar chamado'),
            ],
          ),
          TaskItem(
            id: 'task-5',
            title: 'Treinamento de analistas',
            date: _dateInDays(12),
            roles: const [_analista, _master],
            steps: const [
              TaskStepItem(title: 'Ler painel de indicadores'),
              TaskStepItem(title: 'Gerar relatório mensal'),
            ],
          ),
        ],
      ),
      TaskSection(
        title: 'Em Treinamento',
        tasks: [
          TaskItem(
            id: 'task-6',
            title: 'Uso do Kanban',
            date: _dateInDays(1),
            roles: const [_suporte, _analista],
            steps: const [
              TaskStepItem(title: 'Mover cards', isDone: true),
              TaskStepItem(title: 'Comentar em tarefas', isDone: true),
              TaskStepItem(title: 'Ver histórico'),
              TaskStepItem(title: 'Anexar arquivos'),
            ],
          ),
          TaskItem(
            id: 'task-7',
            title: 'Gestão de usuários',
            date: _dateInDays(3),
            roles: const [_admin],
            steps: const [
              TaskStepItem(title: 'Convidar usuário', isDone: true),
              TaskStepItem(title: 'Alterar perfil'),
              TaskStepItem(title: 'Desativar usuário'),
            ],
          ),
        ],
      ),
      TaskSection(
        title: 'Treinado',
        tasks: [
          TaskItem(
            id: 'task-8',
            title: 'Acesso ao sistema',
            date: _dateInDays(0),
            roles: const [_suporte, _admin, _master, _analista],
            steps: const [
              TaskStepItem(title: 'Primeiro login', isDone: true),
              TaskStepItem(title: 'Redefinir senha', isDone: true),
              TaskStepItem(title: 'Editar perfil', isDone: true),
            ],
          ),
          TaskItem(
            id: 'task-9',
            title: 'Navegação básica',
            date: _dateInDays(1),
            roles: const [_analista],
            steps: const [
              TaskStepItem(title: 'Usar o menu lateral', isDone: true),
              TaskStepItem(title: 'Buscar tarefas', isDone: true),
            ],
          ),
        ],
      ),
    ],
  );
}

/// Mock da tela de tarefas canceladas; a primeira vem aberta como no Figma.
List<TaskItem> createCancelledTasks() {
  return [
    TaskItem(
      id: 'cancelled-1',
      title: 'Integração com o ERP',
      date: _dateInDays(5),
      isExpanded: true,
      roles: const [_suporte, _admin, _master, _analista],
      steps: const [
        TaskStepItem(title: 'Mapear campos do ERP'),
        TaskStepItem(title: 'Configurar sincronização'),
        TaskStepItem(title: 'Validar importação'),
        TaskStepItem(title: 'Treinar equipe financeira'),
      ],
    ),
    TaskItem(
      id: 'cancelled-2',
      title: 'Relatórios personalizados',
      date: _dateInDays(8),
      roles: const [_analista],
      steps: const [
        TaskStepItem(title: 'Criar modelo de relatório'),
        TaskStepItem(title: 'Agendar envio por e-mail'),
      ],
    ),
    TaskItem(
      id: 'cancelled-3',
      title: 'Aplicativo do cliente',
      date: _dateInDays(11),
      roles: const [_suporte, _master],
      steps: const [
        TaskStepItem(title: 'Instalar o app'),
        TaskStepItem(title: 'Liberar acessos'),
        TaskStepItem(title: 'Apresentar notificações'),
      ],
    ),
    TaskItem(
      id: 'cancelled-4',
      title: 'Migração de dados antigos',
      date: _dateInDays(15),
      roles: const [_admin],
      steps: const [
        TaskStepItem(title: 'Exportar base antiga'),
        TaskStepItem(title: 'Conferir duplicados'),
      ],
    ),
  ];
}
