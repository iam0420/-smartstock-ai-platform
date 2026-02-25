import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/api/api_client.dart';

// ===== EVENTS =====
abstract class HomeEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadHomeData extends HomeEvent {}
class SearchStocks extends HomeEvent {
  final String query;
  SearchStocks(this.query);
  @override
  List<Object?> get props => [query];
}
class RefreshHomeData extends HomeEvent {}

// ===== STATES =====
abstract class HomeState extends Equatable {
  @override
  List<Object?> get props => [];
}

class HomeInitial extends HomeState {}
class HomeLoading extends HomeState {}

class HomeLoaded extends HomeState {
  final Map<String, dynamic> indices;
  final List<Map<String, dynamic>> gainers;
  final List<Map<String, dynamic>> losers;
  final List<Map<String, dynamic>> allStocks;
  final List<String> sectors;

  HomeLoaded({
    required this.indices,
    required this.gainers,
    required this.losers,
    required this.allStocks,
    required this.sectors,
  });

  @override
  List<Object?> get props => [indices, gainers, losers, allStocks, sectors];
}

class HomeError extends HomeState {
  final String message;
  HomeError(this.message);
  @override
  List<Object?> get props => [message];
}

class SearchResults extends HomeState {
  final List<Map<String, dynamic>> dbResults;
  final List<Map<String, dynamic>> yahooResults;
  final String query;
  SearchResults({required this.dbResults, required this.yahooResults, required this.query});
  @override
  List<Object?> get props => [dbResults, yahooResults, query];
}

// ===== BLOC =====
class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final ApiClient _api;

  HomeBloc(this._api) : super(HomeInitial()) {
    on<LoadHomeData>(_onLoad);
    on<SearchStocks>(_onSearch);
    on<RefreshHomeData>((e, emit) => add(LoadHomeData()));
  }

  Future<void> _onLoad(LoadHomeData event, Emitter<HomeState> emit) async {
    emit(HomeLoading());
    try {
      // Fetch live data in parallel
      final results = await Future.wait([
        _api.dio.get('/v1/stocks/market/indices'),       // Live indices
        _api.dio.get('/v1/stocks/market/movers'),        // Live gainers/losers
        _api.dio.get('/v1/stocks/top/LARGE'),            // All NIFTY stocks
        _api.dio.get('/v1/stocks/sectors'),              // Sectors
      ]);

      // Parse indices
      final indicesData = results[0].data['data'] ?? {};
      final indices = Map<String, dynamic>.from(indicesData);

      // Parse movers
      final moversData = results[1].data['data'] ?? {};
      final gainers = List<Map<String, dynamic>>.from(
          (moversData['gainers'] ?? []).map((e) => Map<String, dynamic>.from(e)));
      final losers = List<Map<String, dynamic>>.from(
          (moversData['losers'] ?? []).map((e) => Map<String, dynamic>.from(e)));

      // Parse all stocks
      final allStocks = List<Map<String, dynamic>>.from(
          (results[2].data['data'] ?? []).map((e) => Map<String, dynamic>.from(e)));

      // Parse sectors
      final sectors = List<String>.from(results[3].data['data'] ?? []);

      emit(HomeLoaded(
        indices: indices,
        gainers: gainers,
        losers: losers,
        allStocks: allStocks,
        sectors: sectors,
      ));
    } catch (e) {
      print('❌ Home load error: $e');
      emit(HomeError('Failed to load market data. Pull to refresh.'));
    }
  }

  Future<void> _onSearch(SearchStocks event, Emitter<HomeState> emit) async {
    if (event.query.trim().isEmpty) {
      add(LoadHomeData());
      return;
    }
    try {
      final res = await _api.dio.get('/v1/stocks/search',
          queryParameters: {'query': event.query, 'size': 20});
      final data = res.data['data'] ?? {};

      final dbResults = List<Map<String, dynamic>>.from(
          (data['content'] ?? []).map((e) => Map<String, dynamic>.from(e)));
      final yahooResults = List<Map<String, dynamic>>.from(
          (data['yahooResults'] ?? []).map((e) => Map<String, dynamic>.from(e)));

      emit(SearchResults(
        dbResults: dbResults,
        yahooResults: yahooResults,
        query: event.query,
      ));
    } catch (e) {
      emit(HomeError('Search failed. Try again.'));
    }
  }
}
