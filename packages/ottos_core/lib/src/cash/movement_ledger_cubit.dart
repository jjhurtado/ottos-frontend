import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../api/api_exception.dart';
import '../models/cash.dart';
import '../models/page_result.dart';
import 'cash_repository.dart';

enum MovementLedgerStatus { loading, success, failure }

final class MovementLedgerState extends Equatable {
  const MovementLedgerState({
    this.status = MovementLedgerStatus.loading,
    this.filter = const MovementFilter(),
    this.result,
    this.error,
    this.more = false,
  });

  final MovementLedgerStatus status;
  final MovementFilter filter;

  /// The page shown; kept while the next one loads.
  final PageResult<CashMovement>? result;
  final String? error;

  /// The latest request was for the page after the ones shown, to add it to
  /// them (the app's «Ver más»), not for another page or filter.
  final bool more;

  @override
  List<Object?> get props => [status, filter, result?.page, result?.items, result?.totalItems, error, more];
}

/// Reads one page of a cash ledger.
typedef MovementPageFetch = Future<PageResult<CashMovement>> Function(MovementFilter filter, {int page, int size});

/// A cash ledger (the business's or a courier's), newest first, filtered and a
/// page at a time (REQ-024 BR-3).
class MovementLedgerCubit extends Cubit<MovementLedgerState> {
  MovementLedgerCubit(this._fetch) : super(const MovementLedgerState());

  final MovementPageFetch _fetch;

  static const pageSize = 50;

  /// The latest request: an older answer (another filter or page) is dropped (CR-2).
  int _request = 0;

  /// Loads [page], or the current one again.
  Future<void> load({int? page}) async {
    final index = page ?? state.result?.page ?? 0;
    final request = ++_request;
    emit(MovementLedgerState(filter: state.filter, result: state.result));
    try {
      final result = await _fetch(state.filter, page: index, size: pageSize);
      if (isClosed || request != _request) return;
      emit(MovementLedgerState(status: MovementLedgerStatus.success, filter: state.filter, result: result));
    } on ApiException catch (error) {
      if (!isClosed && request == _request) {
        emit(
          MovementLedgerState(
            status: MovementLedgerStatus.failure,
            filter: state.filter,
            result: state.result,
            error: error.message,
          ),
        );
      }
    }
  }

  /// Adds the next page to the movements shown. One that came again, pushed down
  /// by a movement registered in between, is not repeated.
  Future<void> loadMore() async {
    final shown = state.result;
    if (shown == null || state.status == MovementLedgerStatus.loading) return;
    final filter = state.filter;
    final request = ++_request;
    emit(MovementLedgerState(filter: filter, result: shown, more: true));
    try {
      final next = await _fetch(filter, page: shown.page + 1, size: pageSize);
      if (isClosed || request != _request) return;
      final result = PageResult(
        items: {...shown.items, ...next.items}.toList(),
        page: next.page,
        size: next.size,
        totalItems: next.totalItems,
      );
      emit(MovementLedgerState(status: MovementLedgerStatus.success, filter: filter, result: result));
    } on ApiException catch (error) {
      if (isClosed || request != _request) return;
      emit(
        MovementLedgerState(
          status: MovementLedgerStatus.failure,
          filter: filter,
          result: shown,
          error: error.message,
          more: true,
        ),
      );
    }
  }

  /// A new filter starts again at the first page (AC-2.2).
  Future<void> filter(MovementFilter filter) {
    emit(MovementLedgerState(filter: filter, result: state.result));
    return load(page: 0);
  }
}
