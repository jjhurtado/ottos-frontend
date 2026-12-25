import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ottos_core/ottos_core.dart';

enum CashStatus { loading, success, failure }

final class CashState extends Equatable {
  const CashState({
    this.status = CashStatus.loading,
    this.statement,
    this.business,
    this.couriers,
    this.pending,
    this.error,
  });

  final CashStatus status;

  /// The user's own cash; null for who carries none (sales).
  final CourierStatement? statement;

  /// The business cash box, per currency; null for who cannot see it.
  final List<Balance>? business;

  /// The cash each courier carries; null for who cannot see it.
  final List<CourierCash>? couriers;

  /// What the courier still has to deliver and to collect of their own
  /// remittances (REQ-021 US-3); null for who has none assigned (sales).
  final PendingTotals? pending;
  final String? error;

  bool get loaded => statement != null || couriers != null;

  @override
  List<Object?> get props => [status, statement, business, couriers, pending, error];
}

/// The user's own cash and, for who manages it, the business's and the couriers'.
class CashCubit extends Cubit<CashState> {
  CashCubit({
    required this._cash,
    required this.ownCash,
    required this.couriersCash,
    this._ownStatement,
    this._assigned,
  }) : super(const CashState());

  final CashRepository _cash;

  /// Where the own cash comes from: the phone for couriers, who work offline.
  final Future<CourierStatement?> Function()? _ownStatement;
  final bool ownCash;

  /// `cash:read`: the business cash and the couriers'.
  final bool couriersCash;

  /// The courier's open remittances as the phone has them, with the actions
  /// not sent yet applied, to sum what is pending (BR-7); null shows nothing.
  final Future<List<Remittance>> Function()? _assigned;

  /// The latest request: an older answer is dropped (CR-4).
  int _request = 0;

  Future<void> load() async {
    if (isClosed) return;
    final request = ++_request;
    try {
      final statement = !ownCash ? null : await (_ownStatement ?? _cash.myStatement)();
      final managed = couriersCash
          ? await Future.wait<Object>([_cash.businessBalances(), _cash.couriers()], eagerError: true)
          : null;
      final couriers = managed == null
          ? null
          : ([...managed[1] as List<CourierCash>]
              ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())));
      final assigned = _assigned;
      final pending = assigned == null ? null : PendingTotals.sum(await assigned());
      if (isClosed || request != _request) return;
      emit(
        CashState(
          status: CashStatus.success,
          statement: statement,
          business: managed?[0] as List<Balance>?,
          couriers: couriers,
          pending: pending,
        ),
      );
    } on ApiException catch (error) {
      if (isClosed || request != _request) return;
      emit(
        CashState(
          status: CashStatus.failure,
          statement: state.statement,
          business: state.business,
          couriers: state.couriers,
          pending: state.pending,
          error: error.message,
        ),
      );
    }
  }

  Future<CashMovement> fund(CourierCash courier, CashInput input) => _cash.fundCourier(courier.courierId, input);

  Future<CashMovement> registerReturn(CourierCash courier, CashInput input) =>
      _cash.courierReturn(courier.courierId, input);
}
