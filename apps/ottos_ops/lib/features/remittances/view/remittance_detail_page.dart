import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ottos_core/ottos_core.dart';

import '../../../app/destinations.dart';
import '../../../app/ops_texts.dart';
import '../../../widgets/copy_remittance.dart';
import '../../../widgets/resolve_review_dialog.dart';
import '../cubit/remittance_detail_cubit.dart';
import '../../cash/view/movement_tile.dart';

class RemittanceDetailPage extends StatelessWidget {
  const RemittanceDetailPage({super.key, required this.remittanceId});

  final String remittanceId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      key: ValueKey(remittanceId),
      create: (context) =>
          RemittanceDetailCubit(remittances: context.read<RemittanceRepository>(), id: remittanceId)..load(),
      child: BlocListener<RemittanceDetailCubit, RemittanceDetailState>(
        listenWhen: (previous, current) => current.action != RemittanceAction.none,
        listener: (context, state) {
          final message = switch (state.action) {
            RemittanceAction.assigned => OpsTexts.assigned,
            RemittanceAction.completed => OpsTexts.completed,
            RemittanceAction.postponed => OpsTexts.postponed,
            RemittanceAction.incidentReported => CoreTexts.incidentReported,
            RemittanceAction.reviewResolved => OpsTexts.reviewResolved,
            RemittanceAction.voided => CoreTexts.voidedDone,
            RemittanceAction.failed => state.actionError ?? CoreTexts.unexpectedError,
            RemittanceAction.none => null,
          };
          if (message != null) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(message)));
          }
        },
        child: BlocBuilder<RemittanceDetailCubit, RemittanceDetailState>(
          builder: (context, state) => switch (state.status) {
            RemittanceDetailStatus.loading => const LoadingView(),
            RemittanceDetailStatus.failure => ErrorView(
              message: state.error!,
              onRetry: context.read<RemittanceDetailCubit>().load,
            ),
            RemittanceDetailStatus.success => _RemittanceDetailView(state: state),
          },
        ),
      ),
    );
  }
}

class _RemittanceDetailView extends StatelessWidget {
  const _RemittanceDetailView({required this.state});

  final RemittanceDetailState state;

  @override
  Widget build(BuildContext context) {
    final remittance = state.remittance!;
    final textTheme = Theme.of(context).textTheme;
    final canReadCash = context.canDo(Permissions.cashRead);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => context.go(Destinations.remittances.path),
            icon: const Icon(Icons.arrow_back),
            label: const Text(OpsTexts.remittances),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            RemittanceTitle(
              name: remittance.beneficiaryName,
              code: remittance.code,
              style: textTheme.headlineMedium,
              codeStyle: textTheme.bodyMedium?.copyWith(color: OttosColors.inkMuted),
            ),
            RemittanceStatusChip(remittance: remittance),
            Chip(label: Text(remittance.isPickup ? CoreTexts.pickup : CoreTexts.delivery)),
            if (remittance.onTheHouse) const OnTheHouseBadge(),
          ],
        ),
        _ActionBar(state: state),
        if (remittance.voided case final voided?) ...[const SizedBox(height: 16), VoidedBanner(voided: voided)],
        // A voided remittance cannot change: no review to resolve, no incident to act on.
        if (remittance.review case final review? when !remittance.isVoided) ...[
          const SizedBox(height: 16),
          ReviewBanner(
            review: review,
            action: context.canDo(Permissions.remittancesReview)
                ? FilledButton.tonal(
                    onPressed: state.submitting
                        ? null
                        : () async {
                            final cubit = context.read<RemittanceDetailCubit>();
                            final note = await askResolveNote(context);
                            if (note != null) await cubit.resolveReview(note: note);
                          },
                    child: const Text(OpsTexts.resolve),
                  )
                : null,
          ),
        ],
        if (remittance.incident case final incident? when !remittance.isVoided) ...[
          const SizedBox(height: 16),
          IncidentBanner(incident: incident),
        ],
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final summary = _SummaryCard(remittance: remittance);
            final money = _MoneyCard(remittance: remittance);
            final history = _HistoryCard(state: state);
            final cash = canReadCash
                ? _CashMovementsCard(
                    // A new key reloads the movements after an action changes the remittance.
                    key: ValueKey('${remittance.status}-${remittance.completedAt}-${remittance.isVoided}'),
                    remittanceId: remittance.id,
                  )
                : null;
            if (constraints.maxWidth < 900) {
              return Column(children: [summary, money, history, ?cash]);
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: Column(children: [summary, money])),
                const SizedBox(width: 16),
                Expanded(flex: 2, child: Column(children: [history, ?cash])),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// The actions the workflow allows from the current status, among those the
/// user has permission for, and «Anular» for admins. A voided remittance has
/// none. Nothing at all when there are none.
class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.state});

  final RemittanceDetailState state;

  @override
  Widget build(BuildContext context) {
    final permissions = context.select((AuthBloc bloc) => bloc.state.user?.permissions ?? const <String>{});
    final remittance = state.remittance!;
    final workflow = state.workflow!;
    final cubit = context.read<RemittanceDetailCubit>();
    final open = !remittance.isVoided;
    final canAssign = open && workflow.canAssign(remittance.status, permissions);
    final canComplete = open && workflow.canComplete(remittance.status, permissions);
    final canCompleteFromBusiness =
        open &&
        permissions.contains(Permissions.remittancesCompleteFromBusiness) &&
        !workflow.isFinal(remittance.status);
    final canPostpone =
        open && permissions.contains(Permissions.remittancesPostpone) && !workflow.isFinal(remittance.status);
    // An incident is a failed attempt by the assigned courier.
    final canReportIncident =
        open &&
        permissions.contains(Permissions.remittancesReportIncident) &&
        remittance.courierId != null &&
        !workflow.isFinal(remittance.status);
    // Any status, delivered included: the backend reverses the cash it moved.
    final canVoid = open && permissions.contains(Permissions.remittancesVoid);
    // Voided too: the text then starts with «ANULADA» (REQ-025 AC-1.4).
    final canShare = permissions.contains(Permissions.remittancesShare);
    if (!canAssign &&
        !canComplete &&
        !canCompleteFromBusiness &&
        !canPostpone &&
        !canReportIncident &&
        !canVoid &&
        !canShare) {
      return const SizedBox.shrink();
    }

    final enabled = !state.submitting;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (canAssign)
            FilledButton.tonalIcon(
              onPressed: enabled
                  ? () async {
                      final input = await showAssignDialog(context, currentCourierId: remittance.courierId);
                      if (input != null) await cubit.assign(courierId: input.courierId, note: input.note);
                    }
                  : null,
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: Text(remittance.courierId == null ? OpsTexts.assignCourier : OpsTexts.reassignCourier),
            ),
          if (canComplete)
            FilledButton.icon(
              onPressed: enabled
                  ? () async {
                      final input = await showCompleteDialog(context, isPickup: remittance.isPickup);
                      if (input != null) await cubit.complete(pin: input.pin, note: input.note);
                    }
                  : null,
              icon: const Icon(Icons.check_circle_outline),
              label: Text(remittance.isPickup ? OpsTexts.markCollected : OpsTexts.markDelivered),
            ),
          if (canCompleteFromBusiness)
            FilledButton.tonalIcon(
              onPressed: enabled
                  ? () async {
                      final note = await askCompleteFromBusiness(context, remittance);
                      if (note != null) await cubit.completeFromBusiness(note: note);
                    }
                  : null,
              icon: const Icon(Icons.storefront_outlined),
              label: Text(remittance.isPickup ? CoreTexts.collectedByBusiness : CoreTexts.deliveredByBusiness),
            ),
          if (canPostpone)
            OutlinedButton.icon(
              onPressed: enabled
                  ? () async {
                      final input = await showPostponeDialog(context, current: remittance.expectedDate);
                      if (input != null) await cubit.postpone(newDate: input.newDate, reason: input.reason);
                    }
                  : null,
              icon: const Icon(Icons.event_repeat_outlined),
              label: const Text(CoreTexts.postpone),
            ),
          if (canReportIncident)
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: OttosColors.danger),
              onPressed: enabled
                  ? () async {
                      final input = await showIncidentDialog(context, isPickup: remittance.isPickup);
                      if (input != null) await cubit.reportIncident(reason: input.reason, note: input.note);
                    }
                  : null,
              icon: const Icon(Icons.report_problem_outlined),
              label: Text(remittance.isPickup ? CoreTexts.reportIncidentPickup : CoreTexts.reportIncident),
            ),
          if (canShare)
            OutlinedButton.icon(
              onPressed: () => copyRemittance(ScaffoldMessenger.of(context), remittance),
              icon: const Icon(Icons.content_copy),
              label: const Text(CoreTexts.copy),
            ),
          if (canVoid)
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: OttosColors.danger),
              onPressed: enabled
                  ? () async {
                      final reason = await askVoidReason(context, remittance);
                      if (reason != null) await cubit.voidRemittance(reason: reason);
                    }
                  : null,
              icon: const Icon(Icons.block),
              label: const Text(CoreTexts.voidAction),
            ),
          if (state.submitting) const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.remittance});

  final Remittance remittance;

  @override
  Widget build(BuildContext context) {
    return _Section(
      title: OpsTexts.summary,
      children: [
        InfoRow(label: OpsTexts.customer, value: _join([remittance.customerName, remittance.customerPhone])),
        InfoRow(label: OpsTexts.beneficiary, value: remittance.beneficiaryName),
        InfoRow(label: OpsTexts.phone, value: remittance.beneficiaryPhone),
        InfoRow(label: OpsTexts.alternatePhone, value: remittance.beneficiaryAlternatePhone),
        InfoRow(label: OpsTexts.address, value: remittance.beneficiaryAddress),
        InfoRow(label: OpsTexts.municipality, value: remittance.municipalityName),
        InfoRow(label: OpsTexts.reference, value: remittance.beneficiaryReference),
        InfoRow(
          label: OpsTexts.courier,
          value: remittance.completedFromBusiness
              ? (remittance.isPickup ? CoreTexts.collectedByBusiness : CoreTexts.deliveredByBusiness)
              : remittance.courierName ?? OpsTexts.noCourier,
        ),
        InfoRow(label: OpsTexts.expectedDate, value: Formatters.date(remittance.expectedDate)),
        if (remittance.postponements > 0) InfoRow(label: OpsTexts.postponements, value: '${remittance.postponements}'),
        InfoRow(label: OpsTexts.pin, value: remittance.pin),
        InfoRow(label: OpsTexts.notes, value: remittance.notes),
        InfoRow(label: OpsTexts.createdAt, value: Formatters.dateTime(remittance.createdAt)),
        // Who completed it, with when (REQ-024 AC-1.2).
        if (remittance.completedByName case final name?)
          InfoRow(
            label: OpsTexts.completedBy(isPickup: remittance.isPickup),
            value: '$name · ${Formatters.dateTime(remittance.completedAt)}',
          )
        else
          InfoRow(label: OpsTexts.completedAt, value: Formatters.dateTime(remittance.completedAt)),
      ],
    );
  }

  static String _join(List<String?> parts) => parts.where((part) => part != null && part.isNotEmpty).join(' · ');
}

class _MoneyCard extends StatelessWidget {
  const _MoneyCard({required this.remittance});

  final Remittance remittance;

  @override
  Widget build(BuildContext context) {
    final source = remittance.sourceCurrency;
    // A pickup hands nothing over: what the courier collects, the business's
    // fee and the rate, which is only informative.
    if (remittance.isPickup) {
      return _Section(
        title: OpsTexts.money,
        children: [
          InfoRow(
            label: OpsTexts.cashToCollect,
            value: Formatters.money(remittance.cashAmount, remittance.cashCurrency),
          ),
          InfoRow(
            label: OpsTexts.fee,
            value: [
              Formatters.money(remittance.fee, source),
              if (remittance.feeOverridden == true) CoreTexts.rateTypedByHand,
            ].join(' · '),
          ),
          InfoRow(
            label: OpsTexts.rate,
            value: [
              Formatters.money(remittance.rate, null),
              if (remittance.rateOverridden == true) CoreTexts.rateTypedByHand,
              CoreTexts.rateInformative,
            ].join(' · '),
          ),
        ],
      );
    }
    return _Section(
      title: OpsTexts.money,
      children: [
        InfoRow(label: OpsTexts.amount, value: Formatters.money(remittance.amount, source)),
        InfoRow(
          label: OpsTexts.fee,
          value: [
            Formatters.money(remittance.fee, source),
            if (remittance.onTheHouse) CoreTexts.onTheHouse,
          ].join(' · '),
        ),
        if (remittance.onTheHouse && remittance.waivedFee != null)
          InfoRow(label: CoreTexts.waivedFee, value: Formatters.money(remittance.waivedFee, source)),
        if (remittance.onTheHouse && remittance.onTheHouseReason != null)
          InfoRow(label: CoreTexts.onTheHouseReason, value: remittance.onTheHouseReason),
        InfoRow(label: OpsTexts.total, value: Formatters.money(remittance.total, source)),
        InfoRow(
          label: OpsTexts.rate,
          value: [
            Formatters.money(remittance.rate, null),
            if (remittance.rateOverridden == true) CoreTexts.rateTypedByHand,
          ].join(' · '),
        ),
        InfoRow(
          label: OpsTexts.amountToDeliver,
          value: Formatters.money(remittance.amountToDeliver, remittance.targetCurrency),
        ),
      ],
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.state});

  final RemittanceDetailState state;

  @override
  Widget build(BuildContext context) {
    final outline = Theme.of(context).colorScheme.outline;
    return _Section(
      title: OpsTexts.history,
      children: [
        if (state.events.isEmpty) const Text(OpsTexts.noHistory),
        for (final event in state.events)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.circle, size: 12, color: OttosColors.teal),
            minLeadingWidth: 12,
            title: Text(OpsTexts.eventTitle(event.type)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (event.toStatus != null)
                  Text(
                    [
                      state.statusName(event.fromStatus),
                      state.statusName(event.toStatus),
                    ].where((name) => name.isNotEmpty).join(' → '),
                  ),
                if (event.newDate != null)
                  Text(
                    [
                      Formatters.date(event.previousDate),
                      Formatters.date(event.newDate),
                    ].where((date) => date.isNotEmpty).join(' → '),
                  ),
                if (event.incidentReason != null) Text(CoreTexts.incidentReason(event.incidentReason!)),
                if (event.reviewReason != null) Text(CoreTexts.reviewReason(event.reviewReason!)),
                if (event.note != null && event.note!.isNotEmpty) Text(event.note!),
                Text(
                  [
                    Formatters.dateTime(event.occurredAt),
                    // No actor: the system did it; an actor without a name: an older server.
                    if (event.actorName case final name?)
                      CoreTexts.by(name)
                    else if (event.actorId == null)
                      CoreTexts.bySystem,
                  ].join(' '),
                  style: TextStyle(color: outline, fontSize: 12),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Cash movements this remittance caused (payment, payout, collection).
class _CashMovementsCard extends StatefulWidget {
  const _CashMovementsCard({super.key, required this.remittanceId});

  final String remittanceId;

  @override
  State<_CashMovementsCard> createState() => _CashMovementsCardState();
}

class _CashMovementsCardState extends State<_CashMovementsCard> {
  late final Future<List<CashMovement>> _movements;

  @override
  void initState() {
    super.initState();
    _movements = context.read<CashRepository>().remittanceMovements(widget.remittanceId);
  }

  @override
  Widget build(BuildContext context) {
    return _Section(
      title: OpsTexts.cashMovements,
      children: [
        FutureBuilder<List<CashMovement>>(
          future: _movements,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              final error = snapshot.error;
              return Text(error is ApiException ? error.message : CoreTexts.unexpectedError);
            }
            final movements = snapshot.data;
            if (movements == null) return const LinearProgressIndicator();
            if (movements.isEmpty) return const Text(OpsTexts.noMovements);
            return Column(children: [for (final movement in movements) MovementTile(movement: movement, named: false)]);
          },
        ),
      ],
    );
  }
}
