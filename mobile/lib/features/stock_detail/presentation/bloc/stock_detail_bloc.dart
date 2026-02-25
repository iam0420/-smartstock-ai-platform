import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/api/api_client.dart';

abstract class StockDetailEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadStockDetail extends StockDetailEvent {
  final String symbol;
  LoadStockDetail(this.symbol);
  @override
  List<Object?> get props => [symbol];
}

abstract class StockDetailState extends Equatable {
  @override
  List<Object?> get props => [];
}

class StockDetailInitial extends StockDetailState {}
class StockDetailLoading extends StockDetailState {}

class StockDetailLoaded extends StockDetailState {
  final Map<String, dynamic> stock;
  final Map<String, dynamic>? quote;
  final List<Map<String, dynamic>> priceHistory;

  StockDetailLoaded({
    required this.stock,
    this.quote,
    this.priceHistory = const [],
  });

  @override
  List<Object?> get props => [stock, quote, priceHistory];
}

class StockDetailError extends StockDetailState {
  final String message;
  StockDetailError(this.message);
  @override
  List<Object?> get props => [message];
}

class StockDetailBloc extends Bloc<StockDetailEvent, StockDetailState> {
  final ApiClient _api;

  StockDetailBloc(this._api) : super(StockDetailInitial()) {
    on<LoadStockDetail>(_onLoad);
  }

  Future<void> _onLoad(LoadStockDetail event, Emitter<StockDetailState> emit) async {
    emit(StockDetailLoading());
    try {
      // Fetch all data in parallel
      final results = await Future.wait([
        _api.dio.get('/v1/stocks/${event.symbol}'),
        _api.dio.get('/v1/stocks/${event.symbol}/quote'),
      ]);

      final stockData = results[0].data['data'] ?? {};
      final quoteData = results[1].data['data'] ?? {};

      // Extract price history from stock detail
      List<Map<String, dynamic>> priceHistory = [];
      try {
        final stockInfo = stockData['stock'] ?? stockData;
        if (stockInfo['priceHistory'] != null) {
          priceHistory = List<Map<String, dynamic>>.from(
              (stockInfo['priceHistory'] as List).map((e) => Map<String, dynamic>.from(e)));
        }
      } catch (_) {}

      emit(StockDetailLoaded(
        stock: Map<String, dynamic>.from(stockData),
        quote: Map<String, dynamic>.from(quoteData),
        priceHistory: priceHistory,
      ));
    } catch (e) {
      try {
        final quoteRes = await _api.dio.get('/v1/stocks/${event.symbol}/quote');
        emit(StockDetailLoaded(
          stock: {'symbol': event.symbol},
          quote: Map<String, dynamic>.from(quoteRes.data['data'] ?? {}),
          priceHistory: [],
        ));
      } catch (e2) {
        emit(StockDetailError('Failed to load data for ${event.symbol}'));
      }
    }
  }
}
