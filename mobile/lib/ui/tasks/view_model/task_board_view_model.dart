import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/task.dart';
import 'task_list_view_model.dart';

/// The two screens that show task cards.
enum TaskBoard { kanban, cancelled }

/// The Kanban columns, in board order, with the web board's titles.
const kanbanColumns = <(TaskStatus, String)>[
  (TaskStatus.pending, 'Pendente'),
  (TaskStatus.scheduled, 'Ag. Treinamento'),
  (TaskStatus.inTraining, 'Em Treinamento'),
  (TaskStatus.trained, 'Treinado'),
];

/// Filters of the Filtrar sheet, matching the web board's: free text, one
/// company, and a range on the creation date. `null` means "any".
class TaskFilters {
  const TaskFilters({
    this.query = '',
    this.businessId,
    this.businessName,
    this.from,
    this.to,
  });

  final String query;
  final String? businessId;
  final String? businessName;
  final DateTime? from;
  final DateTime? to;

  bool get isActive =>
      query.trim().isNotEmpty ||
      businessId != null ||
      from != null ||
      to != null;

  bool matches(Task task) {
    if (businessId != null && task.businessId != businessId) return false;
    final created = task.createdAt;
    if (from != null && (created == null || created.isBefore(_day(from!)))) {
      return false;
    }
    // `to` is inclusive: anything before the start of the next day
    if (to != null &&
        (created == null || !created.isBefore(_day(to!).add(_oneDay)))) {
      return false;
    }
    final search = query.trim().toLowerCase();
    if (search.isEmpty) return true;
    return [
      task.name,
      task.businessName,
      task.responsible,
    ].any((field) => field.toLowerCase().contains(search));
  }

  static DateTime _day(DateTime date) =>
      DateTime(date.year, date.month, date.day);
  static const _oneDay = Duration(days: 1);
}

/// What the user has opened on a board. Purely visual; nothing here is saved.
class TaskBoardState {
  const TaskBoardState({
    this.expanded,
    this.showingAllSteps = const {},
    this.filters = const TaskFilters(),
  });

  /// `null` until the user opens or closes a card: then the first card is
  /// open, as in the Figma.
  final Set<String>? expanded;
  final Set<String> showingAllSteps;
  final TaskFilters filters;

  bool isExpanded(Task task, {required String? firstTaskId}) =>
      expanded?.contains(task.id) ?? task.id == firstTaskId;
}

class TaskBoardViewModel extends Notifier<TaskBoardState> {
  TaskBoardViewModel(this.board);

  final TaskBoard board;

  @override
  TaskBoardState build() => const TaskBoardState();

  void toggleExpanded(String taskId, {required String? firstTaskId}) {
    final expanded = {
      ...?state.expanded ?? (firstTaskId == null ? null : {firstTaskId}),
    };
    if (!expanded.remove(taskId)) expanded.add(taskId);
    state = TaskBoardState(
      expanded: expanded,
      showingAllSteps: state.showingAllSteps,
      filters: state.filters,
    );
  }

  void toggleShowAllSteps(String taskId) {
    final showing = {...state.showingAllSteps};
    if (!showing.remove(taskId)) showing.add(taskId);
    state = TaskBoardState(
      expanded: state.expanded,
      showingAllSteps: showing,
      filters: state.filters,
    );
  }

  void applyFilters(TaskFilters filters) => state = TaskBoardState(
    expanded: state.expanded,
    showingAllSteps: state.showingAllSteps,
    filters: filters,
  );
}

final taskBoardProvider =
    NotifierProvider.family<TaskBoardViewModel, TaskBoardState, TaskBoard>(
      TaskBoardViewModel.new,
    );

/// One Kanban column and the tasks that pass the board's filters.
class KanbanSection {
  const KanbanSection({
    required this.status,
    required this.title,
    required this.tasks,
  });

  final TaskStatus status;
  final String title;
  final List<Task> tasks;
}

/// The Kanban board: every column, even an empty one, so cards always have
/// somewhere to be moved to.
final kanbanSectionsProvider = Provider<AsyncValue<List<KanbanSection>>>((ref) {
  final filters = ref.watch(
    taskBoardProvider(TaskBoard.kanban).select((s) => s.filters),
  );
  return ref.watch(taskListProvider).whenData((tasks) {
    final visible = tasks.where(filters.matches).toList();
    return [
      for (final (status, title) in kanbanColumns)
        KanbanSection(
          status: status,
          title: title,
          tasks: [
            for (final task in visible)
              if (task.status == status) task,
          ],
        ),
    ];
  });
});

final cancelledTasksProvider = Provider<AsyncValue<List<Task>>>((ref) {
  final filters = ref.watch(
    taskBoardProvider(TaskBoard.cancelled).select((s) => s.filters),
  );
  return ref
      .watch(taskListProvider)
      .whenData(
        (tasks) => [
          for (final task in tasks)
            if (task.status == TaskStatus.cancelled && filters.matches(task))
              task,
        ],
      );
});
