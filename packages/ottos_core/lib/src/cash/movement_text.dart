import '../l10n/core_texts.dart';
import '../models/cash.dart';
import '../utils/formatters.dart';

/// How a cash movement reads in every list of both apps (REQ-028 BR-3): one of
/// a remittance is titled with its beneficiary, and what it was goes below:
/// "Rosa Pérez", "Entrega · 29 oct 2026 14:20 · OT-ABC123". Without a name (an
/// older server, or no remittance), the title is [title].
///
/// [courier] and [actor] are shown when the list knows them; [named] is false
/// where the beneficiary is already known, as in the remittance's own page.
({String title, String details}) movementText(
  CashMovement movement, {
  required String title,
  String? courier,
  String? actor,
  bool named = true,
}) {
  final name = named ? Formatters.cleanName(movement.beneficiaryName) : null;
  final code = movement.remittanceCode;
  final note = movement.note?.trim();
  return (
    title: name ?? [title, ?courier].join(' · '),
    details: [
      if (name != null) ...[CoreTexts.movementKind(movement.type), courier],
      Formatters.dateTime(movement.occurredAt),
      actor,
      code,
      if (movement.rate != null) CoreTexts.exchangeRateValue(Formatters.money(movement.rate, null)),
      // The server's own note only repeats the code: once is enough.
      if (note != code && note != 'Void of $code') note,
    ].whereType<String>().where((part) => part.isNotEmpty).join(' · '),
  );
}
