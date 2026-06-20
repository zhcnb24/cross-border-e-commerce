import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../animations/app_animations.dart';
import '../pages/app_pages.dart';

class AppRoutes {
  static const home = '/';
  static const search = '/search';
  static const imageSearch = '/image-search';
  static const linkParser = '/link-parser';
  static const favorites = '/favorites';
  static const analysis = '/analysis';
  static const profit = '/profit';
  static const settings = '/settings';
  static const product = '/product';
}

class AppRouter {
  static GoRouter create() {
    return GoRouter(
      initialLocation: AppRoutes.home,
      routes: [
        GoRoute(
          path: AppRoutes.home,
          pageBuilder: (context, state) => _buildPage(
            key: state.pageKey,
            child: const HomePage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.search,
          pageBuilder: (context, state) => _buildPage(key: state.pageKey, child: const SearchPage()),
        ),
        GoRoute(
          path: AppRoutes.imageSearch,
          pageBuilder: (context, state) => _buildPage(key: state.pageKey, child: const ImageSearchPage()),
        ),
        GoRoute(
          path: AppRoutes.linkParser,
          pageBuilder: (context, state) => _buildPage(key: state.pageKey, child: const LinkParserPage()),
        ),
        GoRoute(
          path: AppRoutes.favorites,
          pageBuilder: (context, state) => _buildPage(key: state.pageKey, child: const FavoritesPage()),
        ),
        GoRoute(
          path: AppRoutes.analysis,
          pageBuilder: (context, state) => _buildPage(key: state.pageKey, child: const AnalysisCenterPage()),
        ),
        GoRoute(
          path: AppRoutes.profit,
          pageBuilder: (context, state) => _buildPage(key: state.pageKey, child: const ProfitCalculatorPage()),
        ),
        GoRoute(
          path: AppRoutes.settings,
          pageBuilder: (context, state) => _buildPage(key: state.pageKey, child: const SettingsPage()),
        ),
        GoRoute(
          path: '${AppRoutes.product}/:id',
          pageBuilder: (context, state) => _buildPage(
            key: state.pageKey,
            child: ProductDetailPage(productId: state.pathParameters['id']!),
          ),
        ),
      ],
    );
  }

  static CustomTransitionPage<void> _buildPage({
    required LocalKey key,
    required Widget child,
  }) {
    return CustomTransitionPage<void>(
      key: key,
      child: child,
      transitionDuration: const Duration(milliseconds: 260),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      transitionsBuilder: AppPageTransitions.fadeScaleTransition,
    );
  }
}
