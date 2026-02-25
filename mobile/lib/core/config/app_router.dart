import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/stock_detail/presentation/pages/stock_detail_page.dart';
import '../../features/analysis/presentation/pages/analysis_page.dart';
import '../../features/home/presentation/pages/main_shell.dart';
import '../../features/watchlist/presentation/pages/watchlist_page.dart';
import '../../features/portfolio/presentation/pages/portfolio_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';

class AppRouter {
  static final router = GoRouter(
    initialLocation: '/login',
    routes: [
      // Auth Routes
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterPage(),
      ),

      // Main App Shell with Bottom Navigation
      ShellRoute(
        builder: (context, state, child) => MainShell(child: child),
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => const HomePage(),
          ),
          GoRoute(
            path: '/watchlist',
            builder: (context, state) => const WatchlistPage(),
          ),
          GoRoute(
            path: '/portfolio',
            builder: (context, state) => const PortfolioPage(),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsPage(),
          ),
        ],
      ),

      // Detail Routes
      GoRoute(
        path: '/stock/:symbol',
        builder: (context, state) => StockDetailPage(
          symbol: state.pathParameters['symbol']!,
        ),
      ),
      GoRoute(
        path: '/analysis/:symbol',
        builder: (context, state) => AnalysisPage(
          symbol: state.pathParameters['symbol']!,
        ),
      ),
    ],
  );
}
