import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/business_model.dart';
import '../../../utils/masks.dart';
import '../../../utils/result.dart';
import '../../core/error_message.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/masked_input_formatter.dart';
import '../view_model/business_view_model.dart';
import 'business_style.dart';

/// Opens the company form: empty for a new company, filled when [editing].
Future<void> showBusinessForm(BuildContext context, {BusinessModel? editing}) {
  final theme = AppTheme.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: theme.colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => Theme(
      data: theme,
      child: BusinessFormSheet(editing: editing),
    ),
  );
}

/// The company's details: the same fields as the web's Adicionar Empresa
/// modal, plus the CEP. Saving goes through [BusinessViewModel.save], which
/// is `POST /business` for a new company and `PUT /business/{id}` for an
/// edit.
class BusinessFormSheet extends ConsumerStatefulWidget {
  const BusinessFormSheet({this.editing, super.key});

  final BusinessModel? editing;

  @override
  ConsumerState<BusinessFormSheet> createState() => _BusinessFormSheetState();
}

class _BusinessFormSheetState extends ConsumerState<BusinessFormSheet> {
  late final _name = TextEditingController(text: widget.editing?.name);
  late final _cnpj = TextEditingController(
    text: maskCnpj(widget.editing?.cnpj),
  );
  late final _cep = TextEditingController(text: maskCep(widget.editing?.cep));
  late final _address = TextEditingController(text: widget.editing?.address);
  late final _phone = TextEditingController(
    text: maskPhone(widget.editing?.phone),
  );
  late final _email = TextEditingController(text: widget.editing?.email);

  final _cnpjFormatter = MaskedInputFormatter(cnpjMask);
  final _cepFormatter = MaskedInputFormatter(cepMask);
  final _phoneFormatter = MaskedInputFormatter.phone();

  late BusinessSituation _situation =
      widget.editing?.situation ?? BusinessSituation.active;

  bool _saving = false;
  String? _error;

  bool get _isEditing => widget.editing != null;

  /// The three a person can pick, plus the one the company already has when
  /// it is none of them, so opening and saving never changes it by accident.
  List<BusinessSituation> get _situations => [
    ...BusinessSituation.selectable,
    if (!BusinessSituation.selectable.contains(widget.editing?.situation) &&
        widget.editing != null)
      widget.editing!.situation,
  ];

  @override
  void dispose() {
    _name.dispose();
    _cnpj.dispose();
    _cep.dispose();
    _address.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final draft = BusinessDraft(
      name: _name.text,
      cnpj: digitsOf(_cnpj.text),
      cep: digitsOf(_cep.text),
      address: _address.text,
      phone: digitsOf(_phone.text),
      email: _email.text,
      situation: _situation,
    );
    final problem = draft.problem(keepingCnpj: widget.editing?.cnpj);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final result = await ref
        .read(businessListProvider.notifier)
        .save(draft, id: widget.editing?.id);
    if (!mounted) return;

    switch (result) {
      case Ok():
        Navigator.of(context).pop();
      case Error(:final error):
        setState(() {
          _saving = false;
          _error = errorMessageFor(error);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Padding(
      // Keeps the focused field above the keyboard
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isEditing ? 'Editar empresa' : 'Adicionar empresa',
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _name,
              enabled: !_saving,
              textCapitalization: TextCapitalization.words,
              maxLength: 100,
              decoration: const InputDecoration(
                labelText: 'Nome da empresa',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _cnpj,
              enabled: !_saving,
              keyboardType: TextInputType.number,
              inputFormatters: [_cnpjFormatter],
              decoration: const InputDecoration(
                labelText: 'CNPJ',
                hintText: '00.000.000/0000-00',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _cep,
              enabled: !_saving,
              keyboardType: TextInputType.number,
              inputFormatters: [_cepFormatter],
              decoration: const InputDecoration(
                labelText: 'CEP',
                hintText: '00000-000',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _address,
              enabled: !_saving,
              textCapitalization: TextCapitalization.sentences,
              minLines: 1,
              maxLines: 3,
              maxLength: 255,
              decoration: const InputDecoration(
                labelText: 'Endereço',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              enabled: !_saving,
              keyboardType: TextInputType.phone,
              inputFormatters: [_phoneFormatter],
              decoration: const InputDecoration(
                labelText: 'Telefone com DDD',
                hintText: '(45) 99999-9999',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _email,
              enabled: !_saving,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 20),
            Text('Situação', style: text.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final situation in _situations)
                  ChoiceChip(
                    label: Text(situation.label),
                    selected: _situation == situation,
                    showCheckmark: false,
                    selectedColor: situation.color.withValues(alpha: 0.2),
                    side: BorderSide(
                      color: _situation == situation
                          ? situation.color
                          : Theme.of(context).colorScheme.outlineVariant,
                    ),
                    onSelected: _saving
                        ? null
                        : (_) => setState(() => _situation = situation),
                  ),
              ],
            ),
            if (_error case final error?) ...[
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: BusinessPalette.primary,
                minimumSize: const Size.fromHeight(48),
              ),
              child: _saving
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_isEditing ? 'Salvar alterações' : 'Criar empresa'),
            ),
          ],
        ),
      ),
    );
  }
}
