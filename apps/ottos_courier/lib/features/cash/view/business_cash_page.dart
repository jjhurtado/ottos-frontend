import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ottos_core/ottos_core.dart';

import '../../../app/courier_texts.dart';
import 'cash_widgets.dart';

/// SCR-26, the business cash box as sales see it from «Caja» (REQ-028): its
/// balances, deposits and withdrawals, and every movement. Online only.
class BusinessCashPage extends StatelessWidget {
  const BusinessCashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cash = context.read<CashRepository>();
    return MultiBlocProvider(
      providers: [
        // With the couriers, for their names in the movements.
        BlocProvider(create: (_) => CashOverviewCubit(cash: cash)..load()),
        BlocProvider(create: (_) => MovementLedgerCubit(cash.businessMovements)..load()),
      ],
      child: Scaffold(
        appBar: AppBar(title: const Text(CoreTexts.businessCash)),
        body: BlocBuilder<CashOverviewCubit, CashOverviewState>(
          builder: (context, state) => switch (state.status) {
            CashOverviewStatus.loading => const LoadingView(),
            CashOverviewStatus.failure => ErrorView(message: state.error!, onRetry: () => _reload(context)),
            CashOverviewStatus.success => RefreshIndicator(
              onRefresh: () => _reload(context),
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  BalancesCard(balances: state.balances, title: CourierTexts.availableBalance, owesText: null),
                  const SizedBox(height: 8),
                  BusinessCashButtons(balances: state.balances, onDone: () => _reload(context)),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                    child: Text(CoreTexts.movements, style: Theme.of(context).textTheme.titleMedium),
                  ),
                  _Movements(
                    courierNames: {for (final courier in state.couriers) courier.courierId: courier.name},
                    onReturn: () => _reload(context),
                  ),
                ],
              ),
            ),
          },
        ),
      ),
    );
  }

  /// The balances and the newest movements, with the filters chosen.
  static Future<void> _reload(BuildContext context) async {
    if (!context.mounted) return;
    await Future.wait([context.read<CashOverviewCubit>().load(), context.read<MovementLedgerCubit>().load(page: 0)]);
  }
}

class _Movements extends StatelessWidget {
  const _Movements({required this.courierNames, required this.onReturn});

  final Map<String, String> courierNames;
  final Future<void> Function() onReturn;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MovementLedgerCubit, MovementLedgerState>(
      builder: (context, state) {
        final cubit = context.read<MovementLedgerCubit>();
        final result = state.result;
        final loading = state.status == MovementLedgerStatus.loading;
        final failed = state.status == MovementLedgerStatus.failure;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Filters(filter: state.filter),
            const SizedBox(height: 12),
            if (failed && !state.more)
              ErrorView(message: state.error!, onRetry: () => cubit.load(page: 0))
            else if (result == null)
              const Padding(padding: EdgeInsets.all(24), child: LoadingView())
            else ...[
              if (loading && !state.more) const LinearProgressIndicator(),
              if (result.items.isEmpty && !loading)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: EmptyView(
                    message: state.filter.isEmpty ? CoreTexts.noMovements : CoreTexts.noMovementsFiltered,
                  ),
                ),
              OpenableRemittances(
                builder: (context, ids) => Column(
                  children: [
                    for (final movement in result.items)
                      MovementTile.business(
                        movement: movement,
                        courierNames: courierNames,
                        openable: ids,
                        onReturn: onReturn,
                      ),
                  ],
                ),
              ),
              if (loading && state.more)
                const Padding(padding: EdgeInsets.all(12), child: LoadingView())
              else if (failed)
                ErrorView(message: state.error!, onRetry: cubit.loadMore)
              else if (!loading && result.page + 1 < result.totalPages)
                TextButton(onPressed: cubit.loadMore, child: const Text(CourierTexts.showMore)),
            ],
          ],
        );
      },
    );
  }
}

/// The type of movement and the days, side by side.
class _Filters extends StatelessWidget {
  const _Filters({required this.filter});

  final MovementFilter filter;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MovementLedgerCubit>();
    final (from, to) = (filter.from, filter.to);

    Future<void> pickDays() async {
      final days = await showDateRangePicker(
        context: context,
        initialDateRange: from == null || to == null ? null : DateTimeRange(start: from, end: to),
        firstDate: DateTime(2026),
        lastDate: BusinessTime.today(),
      );
      if (days != null) await cubit.filter(filter.copyWith(from: days.start, to: days.end));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: OttosDropdown<CashMovementType?>(
                label: CoreTexts.movementType,
                value: filter.type,
                isDense: true,
                options: [
                  (null, CoreTexts.allMovementTypes),
                  for (final type in CashMovementType.values)
                    if (type != CashMovementType.unknown) (type, CoreTexts.movementTitle(type)),
                ],
                onChanged: (type) => cubit.filter(filter.copyWith(type: type)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  backgroundColor: Colors.white,
                  foregroundColor: Theme.of(context).colorScheme.onSurface,
                  side: BorderSide(color: Theme.of(context).colorScheme.outline),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: pickDays,
                child: Text(
                  from == null || to == null ? CourierTexts.allDates : Formatters.days(from, to),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
        if (!filter.isEmpty)
          TextButton.icon(
            onPressed: () => cubit.filter(const MovementFilter()),
            icon: const Icon(Icons.filter_alt_off_outlined),
            label: const Text(CoreTexts.clearFilters),
          ),
      ],
    );
  }
}
