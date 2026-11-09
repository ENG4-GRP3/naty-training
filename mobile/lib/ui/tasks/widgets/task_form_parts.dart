import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/themes/task_colors.dart';
import '../../core/themes/task_icons.dart';
import '../../core/ui/inset_surface.dart';
import '../../core/ui/raised_surface.dart';

/// Abre a folha do formulário no estilo do Figma "Criar Tarefas".
Future<T?> showTaskFormSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black12,
    // Topo da folha no Figma: y=141 de 874
    builder: (sheetContext) =>
        FractionallySizedBox(heightFactor: 0.84, child: builder(sheetContext)),
  );
}

/// Folha de vidro escuro com a barra (ícone, título, Salvar e X).
class TaskFormFrame extends StatelessWidget {
  const TaskFormFrame({
    required this.title,
    required this.onSave,
    required this.child,
    super.key,
  });

  final String title;

  /// `null` desliga o Salvar, enquanto a tarefa é enviada.
  final VoidCallback? onSave;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Sobe junto com o teclado
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
        child: ColoredBox(
          color: TaskColors.of(context).formGlass,
          child: Column(
            children: [
              _buildBar(context),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(7, 22, 7, 24 + keyboard),
                  child: child,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBar(BuildContext context) {
    return Container(
      color: TaskColors.of(context).cardBackground,
      padding: const EdgeInsets.fromLTRB(32, 8, 22, 8),
      child: Row(
        children: [
          InsetSurface(
            color: TaskColors.purpleHeader,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                gradient: TaskColors.formAccentGradient,
              ),
              child: SvgPicture.asset(
                TaskIcons.taskList,
                width: 14,
                height: 14,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: TaskColors.of(context).formLabel,
              ),
            ),
          ),
          _SaveButton(onTap: onSave),
          const SizedBox(width: 14),
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: SvgPicture.asset(
              TaskIcons.cancelled,
              width: 18,
              height: 18,
              colorFilter: const ColorFilter.mode(
                TaskColors.cancelledHeader,
                BlendMode.srcIn,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return RaisedSurface(
      radius: 11,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // No onTap: the task is being sent
                if (onTap == null)
                  SizedBox.square(
                    dimension: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.5,
                      color: TaskColors.formSave,
                    ),
                  )
                else
                  Icon(
                    Icons.save_outlined,
                    size: 12,
                    color: TaskColors.formSave,
                  ),
                SizedBox(width: 4),
                Text(
                  '|',
                  style: TextStyle(
                    fontSize: 9,
                    color: TaskColors.of(context).divider,
                  ),
                ),
                SizedBox(width: 4),
                Text(
                  'Salvar',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: TaskColors.formSave,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cartão com a faixa em gradiente e o campo de título por cima.
class TaskFormCard extends StatelessWidget {
  const TaskFormCard({
    required this.titleController,
    required this.titleHint,
    required this.children,
    this.enabled = true,
    super.key,
  });

  final TextEditingController titleController;
  final String titleHint;
  final List<Widget> children;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: TaskColors.of(context).cardBackground,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: TaskColors.shadow,
            offset: Offset(0, 4),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            decoration: const BoxDecoration(
              gradient: TaskColors.formHeaderGradient,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: InsetSurface(
              color: TaskColors.of(context).cardBackground,
              borderRadius: BorderRadius.circular(14),
              child: TextField(
                controller: titleController,
                enabled: enabled,
                style: TextStyle(
                  fontSize: 16,
                  color: TaskColors.of(context).formTitle,
                ),
                decoration: InputDecoration(
                  hintText: titleHint,
                  hintStyle: TextStyle(
                    fontSize: 16,
                    color: TaskColors.of(context).formHint,
                  ),
                  isDense: true,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

/// Rótulo de seção do formulário ("Responsável", "Etapas"...).
class TaskFormLabel extends StatelessWidget {
  const TaskFormLabel(this.text, {this.trailing, super.key});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Row(
        children: [
          Text(
            text,
            style: TextStyle(
              fontSize: 16,
              color: TaskColors.of(context).formLabel,
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 6), trailing!],
        ],
      ),
    );
  }
}

/// Campo cinza com sombra interna.
class TaskFormField extends StatelessWidget {
  const TaskFormField({
    required this.controller,
    required this.hint,
    this.textCapitalization = TextCapitalization.none,
    this.enabled = true,
    super.key,
  });

  final TextEditingController controller;
  final String hint;
  final TextCapitalization textCapitalization;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return InsetSurface(
      color: TaskColors.of(context).box,
      borderRadius: BorderRadius.circular(18.5),
      child: TextField(
        controller: controller,
        enabled: enabled,
        textCapitalization: textCapitalization,
        style: TextStyle(fontSize: 13, color: TaskColors.of(context).formText),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            fontSize: 13,
            color: TaskColors.of(context).formHint,
          ),
          isDense: true,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 11,
          ),
        ),
      ),
    );
  }
}

/// Caixa cinza do tamanho de um [TaskFormField], para lista suspensa ou data.
class TaskFormBox extends StatelessWidget {
  const TaskFormBox({required this.child, this.onTap, super.key});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InsetSurface(
      color: TaskColors.of(context).box,
      borderRadius: BorderRadius.circular(18.5),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 37),
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DefaultTextStyle.merge(
              style: TextStyle(
                fontSize: 13,
                color: TaskColors.of(context).formText,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Caixa cinza com as linhas de uma lista (etapas, filas).
class TaskFormListBox extends StatelessWidget {
  const TaskFormListBox({
    required this.children,
    this.emptyText = 'Nada adicionado ainda.',
    super.key,
  });

  final List<Widget> children;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: InsetSurface(
        color: TaskColors.of(context).box,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: children.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    emptyText,
                    style: TextStyle(
                      fontSize: 12,
                      color: TaskColors.of(context).formHint,
                    ),
                  ),
                )
              : Column(children: children),
        ),
      ),
    );
  }
}

/// Linha da lista: caixa de seleção opcional, texto (ou campo, com
/// [controller]) e X para remover.
class TaskFormListRow extends StatelessWidget {
  const TaskFormListRow({
    this.text = '',
    this.controller,
    this.hint = '',
    this.onRemove,
    this.checked,
    this.onToggle,
    this.textColor,
    this.enabled = true,
    super.key,
  });

  final String text;
  final TextEditingController? controller;
  final String hint;

  /// `null` esconde o X.
  final VoidCallback? onRemove;

  /// `null` esconde a caixa de seleção.
  final bool? checked;
  final VoidCallback? onToggle;

  /// Defaults to the form's text colour.
  final Color? textColor;

  /// `false` keeps the row as is but ignores taps, while the form saves.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 13,
      color: textColor ?? TaskColors.of(context).formText,
    );
    final toggle = enabled ? onToggle : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Material(
        color: TaskColors.of(context).cardBackground,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: controller == null ? toggle : null,
          borderRadius: BorderRadius.circular(10),
          // Altura das linhas no Figma
          child: Container(
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                if (checked != null)
                  GestureDetector(
                    onTap: toggle,
                    child: Icon(
                      checked!
                          ? Icons.check_box_outlined
                          : Icons.check_box_outline_blank,
                      size: 18,
                      color: TaskColors.of(context).formText,
                    ),
                  ),
                const SizedBox(width: 6),
                Expanded(
                  child: controller == null
                      ? Text(
                          text,
                          overflow: TextOverflow.ellipsis,
                          style: style,
                        )
                      : TextField(
                          controller: controller,
                          enabled: enabled,
                          textCapitalization: TextCapitalization.sentences,
                          style: style,
                          decoration: InputDecoration(
                            hintText: hint,
                            hintStyle: TextStyle(
                              fontSize: 13,
                              color: TaskColors.of(context).formHint,
                            ),
                            isDense: true,
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                ),
                // Área de toque compacta para a linha manter os 30 px do Figma
                if (onRemove != null)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: enabled ? onRemove : null,
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: SvgPicture.asset(
                        TaskIcons.cancelled,
                        width: 12,
                        height: 12,
                        colorFilter: const ColorFilter.mode(
                          TaskColors.cancelledHeader,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Botão "+ | Adicionar" (108x33 no Figma).
class TaskFormAddButton extends StatelessWidget {
  const TaskFormAddButton({required this.onTap, super.key});

  /// `null` disables the button.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return RaisedSurface(
      radius: 16.5,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.add,
                  size: 14,
                  color: TaskColors.of(context).formText,
                ),
                SizedBox(width: 6),
                Text(
                  '|',
                  style: TextStyle(
                    fontSize: 11,
                    color: TaskColors.of(context).divider,
                  ),
                ),
                SizedBox(width: 6),
                Text(
                  'Adicionar',
                  style: TextStyle(
                    fontSize: 11,
                    color: TaskColors.of(context).formText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Título em gradiente verde-roxo ("Filas").
class TaskFormGradientTitle extends StatelessWidget {
  const TaskFormGradientTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ShaderMask(
        shaderCallback: TaskColors.formAccentGradient.createShader,
        child: Text(
          text,
          style: const TextStyle(fontSize: 20, color: Colors.white),
        ),
      ),
    );
  }
}

/// Aviso de campo obrigatório no topo do cartão.
class TaskFormError extends StatelessWidget {
  const TaskFormError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Semantics(
        liveRegion: true,
        child: Text(
          message,
          style: const TextStyle(
            fontSize: 12,
            color: TaskColors.cancelledHeader,
          ),
        ),
      ),
    );
  }
}
