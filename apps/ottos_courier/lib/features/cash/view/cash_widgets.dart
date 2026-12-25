import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ottos_core/ottos_core.dart';

import '../../../app/courier_texts.dart';
import '../../../app/router.dart';
import '../../../offline/remittance_source.dart';
import '../../../offline/sync_cubit.dart';

/// The balances of a cash box on navy, one line per currency.
class BalancesCard extends StatelessWidget {
  const BalancesCard({
    super.key,
    required this.balances,
    this.title = CourierTexts.balances,
    this.owesText = CourierTexts.owesBusiness,
  });

  final List<Balance> balances;
  final String title;

  /// Under the balances when some currency is negative; null says nothing.
  final String? owesText;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final owes = owesText;
    return Card(
      color: OttosColors.navy,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: textTheme.titleSmall?.copyWith(color: OttosColors.cream)),
            const SizedBox(height: 8),
            BalanceLines(balances: balances),
            if (owes != null && balances.any((balance) => balance.amount < 0)) ...[
              const SizedBox(height: 8),
              Text(owes, style: textTheme.bodySmall?.copyWith(color: OttosColors.cream)),
            ],
          ],
        ),
      ),
    );
  }
}

/// One big line per currency, for a navy card.
class BalanceLines extends StatelessWidget {
  const BalanceLines({super.key, required this.balances, this.fontSize});

  final List<Balance> balances;
  final double? fontSize;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.white, fontSize: fontSize);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (balances.isEmpty) Text(Formatters.money(0, null), style: style),
        for (final balance in balances)
          Text(
            Formatters.money(balance.amount, balance.currency),
            style: style?.copyWith(
              color: balance.amount < 0 ? const Color(0xFFFF8A80) : null,
              fontWeight: FontWeight.w700,
            ),
          ),
      ],
    );
  }
}

/// «Depositar» and «Retirar» of the business cash, for who has `cash:adjust`;
/// nothing for the rest.
class BusinessCashButtons extends StatelessWidget {
  const BusinessCashButtons({super.key, required this.balances, required this.onDone, this.color, this.height = 48});

  final List<Balance> balances;
  final Future<void> Function() onDone;

  /// Of the text and the outline, on a dark card.
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (!context.canDo(Permissions.cashAdjust)) return const SizedBox.shrink();
    final color = this.color;
    Widget button(String label, IconData icon, {required bool deposit}) => Expanded(
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          minimumSize: Size.fromHeight(height),
          foregroundColor: color,
          side: color == null ? null : BorderSide(color: color.withValues(alpha: 0.6)),
        ),
        onPressed: () => runBusinessCashOperation(context, deposit: deposit, balances: balances, onDone: onDone),
        icon: Icon(icon),
        label: Text(label),
      ),
    );
    return Row(
      children: [
        button(CoreTexts.deposit, Icons.add, deposit: true),
        const SizedBox(width: 8),
        button(CoreTexts.withdraw, Icons.remove, deposit: false),
      ],
    );
  }
}

/// One cash movement, signed: green what came in, red what went out. One of a
/// remittance is named by its beneficiary, and tapping it opens the remittance.
class MovementTile extends StatelessWidget {
  /// In a courier's cash, from the courier's point of view.
  const MovementTile({super.key, required this.movement, required this.openable, required this.onReturn})
    : business = false,
      courierNames = const {};

  /// In the business cash: with the courier who got or gave the money back, and
  /// who registered it.
  const MovementTile.business({
    super.key,
    required this.movement,
    required this.courierNames,
    required this.openable,
    required this.onReturn,
  }) : business = true;

  final CashMovement movement;
  final bool business;

  /// Courier names by id.
  final Map<String, String> courierNames;

  /// The remittances that can be opened, from [OpenableRemittances]; null for any.
  final Set<String>? openable;

  /// Back from its remittance, where money may have moved: reloads the page.
  final Future<void> Function() onReturn;

  @override
  Widget build(BuildContext context) {
    final incoming = movement.signedAmount >= 0;
    final color = incoming ? OttosColors.success : OttosColors.danger;
    final text = movementText(
      movement,
      title: business ? CoreTexts.movementTitle(movement.type) : CourierTexts.movementTitle(movement.type.code),
      courier: courierNames[movement.toType == 'COURIER' ? movement.toOwnerId : movement.fromOwnerId],
      actor: business ? movement.actorName ?? CoreTexts.system : null,
    );
    final remittanceId = movement.remittanceId;
    final openable = this.openable;
    final canOpen =
        remittanceId != null &&
        (openable == null || openable.contains(remittanceId)) &&
        (context.canDo(Permissions.remittancesRead) || context.canDo(Permissions.remittancesReadAssigned));
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Icon(incoming ? Icons.south_west : Icons.north_east, color: color),
        title: Text(text.title),
        subtitle: Text(
          [
            text.details,
            // Counted already, though the server does not have it yet.
            if (SyncCubit.isUnsent(movement)) CourierTexts.unsent,
          ].join(' · '),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${incoming ? '+' : ''}${Formatters.money(movement.signedAmount, movement.currency)}',
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
            // Where only some of them open, say which.
            if (canOpen && openable != null) const Icon(Icons.chevron_right, size: 20),
          ],
        ),
        onTap: canOpen
            ? () async {
                await context.push(Routes.remittance(remittanceId));
                await onReturn();
              }
            : null,
      ),
    );
  }
}

/// Gives [builder] the remittances its [MovementTile]s can open, as
/// [RemittanceSource.storedIds] says them, again after each sync.
class OpenableRemittances extends StatefulWidget {
  const OpenableRemittances({super.key, required this.builder});

  final Widget Function(BuildContext context, Set<String>? ids) builder;

  @override
  State<OpenableRemittances> createState() => _OpenableRemittancesState();
}

class _OpenableRemittancesState extends State<OpenableRemittances> {
  late final StreamSubscription<void> _changes;

  /// None until they are known.
  Set<String>? _ids = const {};

  @override
  void initState() {
    super.initState();
    _changes = context.read<RemittanceSource>().changes.listen((_) => _load());
    _load();
  }

  Future<void> _load() async {
    final ids = await context.read<RemittanceSource>().storedIds();
    if (mounted) setState(() => _ids = ids);
  }

  @override
  void dispose() {
    _changes.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _ids);
}
