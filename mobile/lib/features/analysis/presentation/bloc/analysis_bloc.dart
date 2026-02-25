import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/api/api_client.dart';

abstract class AnalysisEvent extends Equatable {
  @override
  List<Object?> get props => [];
}
class RequestAnalysis extends AnalysisEvent {
  final String symbol;
  RequestAnalysis(this.symbol);
  @override
  List<Object?> get props => [symbol];
}

abstract class AnalysisState extends Equatable {
  @override
  List<Object?> get props => [];
}
class AnalysisInitial extends AnalysisState {}
class AnalysisLoading extends AnalysisState {}
class AnalysisLoaded extends AnalysisState {
  final Map<String, dynamic> analysis;
  AnalysisLoaded(this.analysis);
  @override
  List<Object?> get props => [analysis];
}
class AnalysisError extends AnalysisState {
  final String message;
  AnalysisError(this.message);
  @override
  List<Object?> get props => [message];
}

class AnalysisBloc extends Bloc<AnalysisEvent, AnalysisState> {
  final ApiClient _api;
  AnalysisBloc(this._api) : super(AnalysisInitial()) {
    on<RequestAnalysis>(_onRequest);
  }

  Future<void> _onRequest(RequestAnalysis event, Emitter<AnalysisState> emit) async {
    emit(AnalysisLoading());
    try {
      final res = await _api.dio.post('/v1/analysis', data: {
        'symbol': event.symbol,
        'analysisType': 'FULL',
      });
      emit(AnalysisLoaded(Map<String, dynamic>.from(res.data['data'] ?? {})));
    } catch (e) {
      emit(AnalysisError('Analysis failed. Please try again.'));
    }
  }
}
