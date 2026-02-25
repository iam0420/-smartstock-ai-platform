import 'package:get_it/get_it.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../api/api_client.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/home/presentation/bloc/home_bloc.dart';
import '../../features/stock_detail/presentation/bloc/stock_detail_bloc.dart';
import '../../features/analysis/presentation/bloc/analysis_bloc.dart';

final getIt = GetIt.instance;

Future<void> configureDependencies() async {
  // Core
  getIt.registerLazySingleton(() => ApiClient());
  getIt.registerLazySingleton(() => const FlutterSecureStorage());

  // BLoCs
  getIt.registerFactory(() => AuthBloc(getIt<ApiClient>(), getIt<FlutterSecureStorage>()));
  getIt.registerFactory(() => HomeBloc(getIt<ApiClient>()));
  getIt.registerFactory(() => StockDetailBloc(getIt<ApiClient>()));
  getIt.registerFactory(() => AnalysisBloc(getIt<ApiClient>()));
}
