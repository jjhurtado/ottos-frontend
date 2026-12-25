import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../api/api_exception.dart';
import '../cash/cash_overview_cubit.dart';
import '../cash/cash_repository.dart';
import '../l10n/core_texts.dart';
import '../models/cash.dart';
import '../models/exchange.dart';
import '../utils/formatters.dart';
import 'form_pair.dart';
import 'ottos_dropdown.dart';

/// Currencies to fund a courier or take a return in: the cash's own ones, then any other the courier holds.
List<String> courierCashCurrencies(List<Balance> balances) =>
    {...exchangeCurrencies, for (final balance in balances) balance.currency}.toList();

/// Runs [showCashOperationDialog]; once a movement is registered, says so and calls [onDone].
/// When the answer was lost the movement may be registered too: the dialog warns, and closing it also calls [onDone].
Future<void> runCashOperation(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required List<String> currencies,
  required Future<CashMovement> Function(CashInput input) submit,
  required FutureOr<void> Function() onDone,
  bool noteRequired = false,
  String? help,
}) async {
  var answerLost = false;
  final movement = await showCashOperationDialog(
    context,
    title: title,
    confirmLabel: confirmLabel,
    currencies: currencies,
    submit: (input) async {
      try {
        return await submit(input);
      } catch (error) {
        // Only a 4xx says it was not registered: a proxy error or an unreadable answer leaves it unknown.
        final status = error is ApiException ? error.statusCode : null;
        if (status != null && status < 500) rethrow;
        answerLost = true;
        throw const ApiException(CoreTexts.movementUnconfirmed);
      }
    },
    noteRequired: noteRequired,
    help: help,
  );
  if (!context.mounted || (movement == null && !answerLost)) return;
  if (movement != null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(CoreTexts.movementRegistered(Formatters.money(movement.amount, movement.currency)))),
    );
  }
  await onDone();
}

/// «Depositar» or «Retirar» of the business box, whose [balances] say the currencies (`cash:adjust`).
Future<void> runBusinessCashOperation(
  BuildContext context, {
  required bool deposit,
  required List<Balance> balances,
  required FutureOr<void> Function() onDone,
}) {
  final cash = context.read<CashRepository>();
  final title = deposit ? CoreTexts.deposit : CoreTexts.withdraw;
  return runCashOperation(
    context,
    title: title,
    confirmLabel: title,
    currencies: businessCashCurrencies(balances),
    submit: deposit ? cash.deposit : cash.withdraw,
    noteRequired: true,
    help: deposit ? CoreTexts.depositHelp : CoreTexts.withdrawHelp,
    onDone: onDone,
  );
}

/// Asks for amount, currency and note, then runs [submit]; returns the movement
/// registered, or null if cancelled. Errors from the API stay in the dialog.
Future<CashMovement?> showCashOperationDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required List<String> currencies,
  required Future<CashMovement> Function(CashInput input) submit,
  bool noteRequired = false,
  String? help,
}) {
  return showDialog<CashMovement>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _CashOperationDialog(
      title: title,
      confirmLabel: confirmLabel,
      currencies: currencies,
      submit: submit,
      noteRequired: noteRequired,
      help: help,
    ),
  );
}

class _CashOperationDialog extends StatefulWidget {
  const _CashOperationDialog({
    required this.title,
    required this.confirmLabel,
    required this.currencies,
    required this.submit,
    required this.noteRequired,
    this.help,
  });

  final String title;
  final String confirmLabel;
  final List<String> currencies;
  final Future<CashMovement> Function(CashInput input) submit;
  final bool noteRequired;
  final String? help;

  @override
  State<_CashOperationDialog> createState() => _CashOperationDialogState();
}

class _CashOperationDialogState extends State<_CashOperationDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late String _currency = widget.currencies.first;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  static double? _parse(String text) => double.tryParse(text.trim().replaceAll(',', '.'));

  Future<void> _save() async {
    // Money: a second tap before the button is redrawn must not register it twice.
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final movement = await widget.submit(
        CashInput(amount: _parse(_amount.text)!, currency: _currency, note: _note.text),
      );
      if (mounted) Navigator.of(context).pop(movement);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = error.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Closed while sending, nobody would know whether it was registered.
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: Text(widget.title),
        content: SizedBox(
          width: 420,
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: labelRoom,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.help != null) ...[Text(widget.help!), const SizedBox(height: 16)],
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _amount,
                          enabled: !_saving,
                          autofocus: true,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*[.,]?\d{0,2}'))],
                          decoration: const InputDecoration(labelText: '${CoreTexts.amount} *'),
                          validator: (text) => (_parse(text ?? '') ?? 0) > 0 ? null : CoreTexts.amountRequired,
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 120,
                        child: OttosDropdown<String>(
                          label: CoreTexts.currency,
                          value: _currency,
                          options: [for (final currency in widget.currencies) (currency, currency)],
                          onChanged: _saving ? null : (currency) => setState(() => _currency = currency),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _note,
                    enabled: !_saving,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: widget.noteRequired ? '${CoreTexts.reason} *' : CoreTexts.note,
                    ),
                    validator: (text) =>
                        widget.noteRequired && (text ?? '').trim().isEmpty ? CoreTexts.requiredField : null,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
            child: const Text(CoreTexts.cancel),
          ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text(widget.confirmLabel),
          ),
        ],
      ),
    );
  }
}
