import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ottos_core/ottos_core.dart';

import '../../../app/ops_texts.dart';
import '../../../widgets/page_header.dart';
import '../../../app/router.dart';

/// One ledger movement: what it was, when, who registered it, its remittance's
/// name and code (tapping opens it), its note and the signed amount (green when money enters
/// the account being looked at).
class MovementTile extends StatelessWidget {
  const MovementTile({super.key, required this.movement, this.courierNames = const {}, this.named = true});

  final CashMovement movement;

  /// Courier names by id, to say who received or returned cash.
  final Map<String, String> courierNames;

  /// False in the remittance's own page, where every movement has the same name.
  final bool named;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final incoming = movement.signedAmount >= 0;
    final courierId = movement.toType == 'COURIER' ? movement.toOwnerId : movement.fromOwnerId;
    final courier = courierId == null ? null : courierNames[courierId];
    final remittanceId = movement.remittanceId;
    final text = movementText(
      movement,
      title: OpsTexts.movementTitle(movement.type),
      courier: courier,
      actor: movement.actorName ?? OpsTexts.system,
      named: named,
    );
    final color = incoming ? OttosColors.success : colors.error;
    final amount = Text(
      '${incoming ? '+' : '−'}${Formatters.money(movement.signedAmount.abs(), movement.currency)}',
      style: TextStyle(fontWeight: FontWeight.w600, color: color),
    );
    final compact = isCompact(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(incoming ? Icons.south_west : Icons.north_east, color: color),
      // On a phone the amount goes under the title, so the text keeps the width.
      title: compact
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(text.title), amount])
          : Text(text.title),
      subtitle: Text(text.details),
      trailing: compact ? null : amount,
      onTap: remittanceId == null ? null : () => context.go(Routes.remittance(remittanceId)),
    );
  }
}
