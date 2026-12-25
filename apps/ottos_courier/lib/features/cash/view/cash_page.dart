import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ottos_core/ottos_core.dart';

import '../../../app/courier_texts.dart';
import '../../../app/router.dart';
import '../../../offline/remittance_source.dart';
import '../../../offline/sync_bar.dart';
import '../../../offline/sync_cubit.dart';
import '../cubit/cash_cubit.dart';
import 'cash_widgets.dart';

class CashPage extends StatelessWidget {
  const CashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ownCash = context.canDo(Permissions.cashReadOwn);
    final couriersCash = context.canDo(Permissions.cashRead);
    // The courier's own money pending, summed on the phone (REQ-021 US-3, variant D).
    final courier = context.canDo(Permissions.remittancesReadAssigned);
    final sync = context.syncCubit;
    return BlocProvider(
      create: (context) => CashCubit(
        cash: context.read<CashRepository>(),
        ownCash: ownCash,
        couriersCash: couriersCash,
        // A courier's cash as of the last sync, also without network.
        ownStatement: sync?.cash,
        assigned: courier ? context.read<RemittanceSource>().list : null,
      )..load(),
      child: _ReloadOnSync(
        sync: sync,
        child: BlocBuilder<CashCubit, CashState>(
          builder: (context, state) {
            final cubit = context.read<CashCubit>();
            final statement = state.statement;
            final business = state.business;
            final couriers = state.couriers;
            final pending = state.pending;
            if (!state.loaded) {
              return state.status == CashStatus.failure
                  ? ErrorView(message: state.error!, onRetry: cubit.load)
                  : const LoadingView();
            }
            return RefreshIndicator(
              onRefresh: () async {
                await sync?.sync();
                await cubit.load();
              },
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  // What follows is from the last time it loaded.
                  if (state.status == CashStatus.failure) ErrorView(message: state.error!, onRetry: cubit.load),
                  if (business != null) ...[
                    const _SectionTitle(CoreTexts.businessCash),
                    _BusinessCashCard(balances: business),
                    const SizedBox(height: 12),
                  ],
                  if (couriers != null) ...[
                    _SectionTitle(CourierTexts.couriersCash),
                    if (couriers.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: EmptyView(message: CourierTexts.noCouriers),
                      ),
                    for (final courier in couriers) _CourierCashTile(courier: courier),
                    const SizedBox(height: 12),
                  ],
                  if (statement != null) ...[
                    BalancesCard(balances: statement.cash.balances),
                    if (pending != null) ...[
                      const SizedBox(height: 8),
                      PendingTotalsTiles(
                        totals: pending,
                        deliverLabel: CourierTexts.ownToDeliver,
                        collectLabel: CourierTexts.ownToCollect,
                      ),
                    ],
                    if (context.canDo(Permissions.cashExchangeOwn)) ...[
                      const SizedBox(height: 8),
                      _ExchangeButton(sync: sync),
                    ],
                    const SizedBox(height: 12),
                    _SectionTitle(CourierTexts.movements),
                    if (statement.movements.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: EmptyView(message: CourierTexts.noMovements),
                      ),
                    OpenableRemittances(
                      builder: (context, ids) => Column(
                        children: [
                          for (final movement in statement.movements)
                            MovementTile(movement: movement, openable: ids, onReturn: cubit.load),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}

/// The business cash box (REQ-028 US-1): the balances open its page, with the
/// movements; under them, deposits and withdrawals for who can make them.
class _BusinessCashCard extends StatelessWidget {
  const _BusinessCashCard({required this.balances});

  final List<Balance> balances;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CashCubit>();
    final textTheme = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      color: OttosColors.navy,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          await context.push(Routes.businessCash);
          await cubit.load();
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(CourierTexts.availableBalance, style: textTheme.bodySmall?.copyWith(color: OttosColors.cream)),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(child: BalanceLines(balances: balances, fontSize: 22)),
                  Text(CoreTexts.movements, style: textTheme.bodySmall?.copyWith(color: Colors.white)),
                  const Icon(Icons.chevron_right, color: Colors.white),
                ],
              ),
              if (context.canDo(Permissions.cashAdjust)) const SizedBox(height: 12),
              BusinessCashButtons(balances: balances, onDone: cubit.load, color: Colors.white, height: 44),
            ],
          ),
        ),
      ),
    );
  }
}

/// A courier's balances, with funding and returns for who can move cash.
class _CourierCashTile extends StatelessWidget {
  const _CourierCashTile({required this.courier});

  final CourierCash courier;

  @override
  Widget build(BuildContext context) {
    final canWrite = context.canDo(Permissions.cashWrite);
    final cubit = context.read<CashCubit>();
    final textTheme = Theme.of(context).textTheme;
    Future<void> operate(String title, String confirm, Future<CashMovement> Function(CashInput) submit) =>
        runCashOperation(
          context,
          title: title,
          confirmLabel: confirm,
          currencies: courierCashCurrencies(courier.balances),
          submit: submit,
          onDone: cubit.load,
        );

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      // The whole card opens the courier's cash, with their movements.
      child: InkWell(
        onTap: () async {
          await context.push(Routes.courierCash(courier.courierId));
          await cubit.load();
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(courier.name, style: textTheme.titleSmall)),
                  if (courier.negative) const Icon(Icons.warning_amber, color: OttosColors.danger, size: 20),
                  const Icon(Icons.chevron_right),
                ],
              ),
              const SizedBox(height: 4),
              BalancesText(
                balances: courier.balances,
                empty: Formatters.money(0, null),
                style: textTheme.bodyMedium,
                negativeColor: OttosColors.danger,
              ),
              if (canWrite)
                Wrap(
                  spacing: 4,
                  children: [
                    TextButton.icon(
                      onPressed: () => operate(
                        CourierTexts.fundTitle(courier.name),
                        CourierTexts.fund,
                        (input) => cubit.fund(courier, input),
                      ),
                      icon: const Icon(Icons.arrow_forward),
                      label: const Text(CourierTexts.fund),
                    ),
                    TextButton.icon(
                      onPressed: () => operate(
                        CourierTexts.returnTitle(courier.name),
                        CourierTexts.registerReturn,
                        (input) => cubit.registerReturn(courier, input),
                      ),
                      icon: const Icon(Icons.arrow_back),
                      label: const Text(CourierTexts.registerReturn),
                    ),
                  ],
                )
              else
                const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

/// Reloads the cash after each sync, which may bring the server's balance.
class _ReloadOnSync extends StatelessWidget {
  const _ReloadOnSync({required this.sync, required this.child});

  final SyncCubit? sync;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final sync = this.sync;
    if (sync == null) return child;
    return BlocListener<SyncCubit, SyncStatus>(
      bloc: sync,
      listenWhen: (previous, current) => previous.revision != current.revision,
      listener: (context, _) => context.read<CashCubit>().load(),
      child: child,
    );
  }
}

/// Records a currency exchange of the courier's own cash; offline it waits in
/// the queue and the balance already shows it.
class _ExchangeButton extends StatelessWidget {
  const _ExchangeButton({required this.sync});

  final SyncCubit? sync;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CashCubit>();
    final cash = context.read<CashRepository>();
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      onPressed: () async {
        final messenger = ScaffoldMessenger.of(context);
        final input = await showExchangeDialog(context);
        if (input == null) return;
        final sync = this.sync;
        final outcome = sync != null ? await sync.exchange(input) : await _online(cash, input);
        messenger.showSnackBar(
          SnackBar(
            content: Text(switch (outcome) {
              Applied(flaggedForReview: true) => CourierTexts.exchangeFlagged,
              _ => CourierTexts.outcome(outcome, done: CourierTexts.exchangeDone),
            }),
          ),
        );
        await cubit.load();
      },
      icon: const Icon(Icons.currency_exchange),
      label: const Text(CoreTexts.exchangeTitle),
    );
  }

  /// Without sync (tests, or a user who works online) it goes straight to the server.
  static Future<ActionOutcome> _online(CashRepository cash, ExchangeInput input) async {
    try {
      final exchange = await cash.exchangeOwn(input);
      return Applied(null, flaggedForReview: exchange.pendingReview);
    } on ApiException catch (error) {
      return Rejected(error.message);
    }
  }
}
