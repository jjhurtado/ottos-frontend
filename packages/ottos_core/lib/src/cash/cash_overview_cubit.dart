import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../api/api_exception.dart';
import '../models/cash.dart';
import 'cash_repository.dart';

/// Currencies the business works with, USD first: the ones in the box,
/// or USD and CUP while it is empty.
List<String> businessCashCurrencies(List<Balance> balances) {
  final codes = {for (final balance in balances) balance.currency};
  if (codes.isEmpty) codes.addAll(const ['USD', 'CUP']);
  return codes.toList()..sort((a, b) => a == 'USD' ? -1 : (b == 'USD' ? 1 : a.compareTo(b)));
}

enum CashOverviewStatus { loading, success, failure }

final class CashOverviewState extends Equatable {
  const CashOverviewState({
    this.status = CashOverviewStatus.loading,
    this.balances = const [],
    this.couriers = const [],
    this.error,
  });

  final CashOverviewStatus status;

  /// The business cash box, per currency.
  final List<Balance> balances;
  final List<CourierCash> couriers;

  final String? error;

  List<String> get currencies => businessCashCurrencies(balances);

  @override
  List<Object?> get props => [status, balances, couriers, error];
}

/// The business cash box, and the cash each courier carries.
class CashOverviewCubit extends Cubit<CashOverviewState> {
  CashOverviewCubit({required this._cash}) : super(const CashOverviewState());

  final CashRepository _cash;

  /// The latest request: an older answer is dropped (CR-4).
  int _request = 0;

  /// Loads everything; after an operation it refreshes in place, keeping the page.
  Future<void> load() async {
    if (isClosed) return;
    final request = ++_request;
    if (state.status != CashOverviewStatus.success) emit(const CashOverviewState());
    try {
      final results = await Future.wait<Object>([_cash.businessBalances(), _cash.couriers()], eagerError: true);
      if (isClosed || request != _request) return;
      emit(
        CashOverviewState(
          status: CashOverviewStatus.success,
          balances: results[0] as List<Balance>,
          couriers: [...results[1] as List<CourierCash>]
            ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
        ),
      );
    } on ApiException catch (error) {
      if (isClosed || request != _request) return;
      emit(CashOverviewState(status: CashOverviewStatus.failure, error: error.message));
    }
  }
}
