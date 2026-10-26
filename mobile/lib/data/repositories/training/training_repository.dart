import '../../../domain/models/training.dart';
import '../../../utils/result.dart';

/// Treinamentos do Dashboard e da aba Treinamentos.
abstract interface class TrainingRepository {
  Future<Result<DashboardSummary>> getDashboard();

  /// [onlyMine] limita aos treinamentos do usuário logado.
  Future<Result<List<Training>>> getTrainings({required bool onlyMine});
}

/// Dados simulados até o backend expor os endpoints de treinamento.
class TrainingRepositoryMock implements TrainingRepository {
  TrainingRepositoryMock({this.latency = const Duration(milliseconds: 600)});

  final Duration latency;

  // Usuário do protótipo; "Meus" filtra por ele
  static const _mockUserName = 'Natália';

  static const _trainings = [
    Training(
      id: 1,
      title: 'Onboarding do módulo financeiro',
      company: 'Business',
      responsible: 'Carlos',
      status: TrainingStatus.pending,
      departments: ['Comercial', 'Suporte'],
    ),
    Training(
      id: 2,
      title: 'Treinamento de emissão de NF-e',
      company: 'Alfa Logística',
      responsible: 'Marina',
      status: TrainingStatus.scheduled,
      departments: ['Financeiro'],
    ),
    Training(
      id: 3,
      title: 'Configuração de perfis de acesso',
      company: 'Grupo Vale',
      responsible: 'Rafael',
      status: TrainingStatus.trained,
      departments: ['Suporte'],
    ),
    Training(
      id: 4,
      title: 'Relatórios gerenciais',
      company: 'Sul Motores',
      responsible: 'Natália',
      status: TrainingStatus.cancelled,
      departments: ['Comercial'],
    ),
    Training(
      id: 5,
      title: 'Integração com o e-commerce',
      company: 'Loja Central',
      responsible: 'Carlos',
      status: TrainingStatus.scheduled,
      departments: ['Comercial', 'TI'],
    ),
    Training(
      id: 6,
      title: 'Rotinas de estoque',
      company: 'Distribuidora Norte',
      responsible: 'Marina',
      status: TrainingStatus.pending,
      departments: ['Suporte'],
    ),
    Training(
      id: 7,
      title: 'Fechamento mensal',
      company: 'Contábil Pro',
      responsible: 'Rafael',
      status: TrainingStatus.trained,
      departments: ['Financeiro'],
    ),
    Training(
      id: 8,
      title: 'Atendimento via chat',
      company: 'Business',
      responsible: 'Natália',
      status: TrainingStatus.pending,
      departments: ['Suporte'],
    ),
  ];

  @override
  Future<Result<DashboardSummary>> getDashboard() async {
    await Future<void>.delayed(latency);
    return const Result.ok(
      DashboardSummary(userName: _mockUserName, trainings: _trainings),
    );
  }

  @override
  Future<Result<List<Training>>> getTrainings({required bool onlyMine}) async {
    await Future<void>.delayed(latency);
    if (!onlyMine) return const Result.ok(_trainings);
    return Result.ok(
      _trainings.where((t) => t.responsible == _mockUserName).toList(),
    );
  }
}
