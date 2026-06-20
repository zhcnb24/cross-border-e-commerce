import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../core/app_core.dart';
import '../data/data_layer.dart';
import '../database/database_service.dart';
import '../domain/entities.dart';
import '../models/app_models.dart';
import '../repositories/repository_bundle.dart';
import '../services/app_services.dart';

final databaseServiceProvider = Provider<DatabaseService>((ref) => DatabaseService.instance);
final registryProvider = Provider<MarketplaceRegistry>((ref) => MarketplaceRegistry.defaultRegistry());
final secureStorageProvider = Provider<FlutterSecureStorage>((ref) => const FlutterSecureStorage());
final vaultServiceProvider = Provider<SecureVaultService>(
  (ref) => SecureVaultService(ref.watch(secureStorageProvider)),
);
final ocrServiceProvider = Provider<OcrService>((ref) => OcrService());
final translationServiceProvider = Provider<TranslationService>((ref) => TranslationService());
final notificationServiceProvider = Provider<NotificationService>((ref) => NotificationService());
final backgroundTaskServiceProvider = Provider<BackgroundTaskService>((ref) => BackgroundTaskService());
final exportServiceProvider = Provider<ExportService>((ref) => ExportService());
final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(
    databaseService: ref.watch(databaseServiceProvider),
    vaultService: ref.watch(vaultServiceProvider),
  ),
);

final productRepositoryProvider = Provider<ProductRepository>(
  (ref) => AppProductRepository(
    databaseService: ref.watch(databaseServiceProvider),
    registry: ref.watch(registryProvider),
  ),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => AppSettingsRepository(
    databaseService: ref.watch(databaseServiceProvider),
    vaultService: ref.watch(vaultServiceProvider),
  ),
);

final exportRepositoryProvider = Provider<ExportRepository>(
  (ref) => AppExportRepository(ref.watch(exportServiceProvider)),
);

final linkParserRepositoryProvider = Provider<LinkParserRepository>(
  (ref) => AppLinkParserRepository(ref.watch(registryProvider)),
);

final appBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.read(notificationServiceProvider).initialize();
  await ref.read(backgroundTaskServiceProvider).initialize();
  final settings = await ref.read(settingsRepositoryProvider).load();
  await ref.read(backgroundTaskServiceProvider).schedule(settings.monitorSchedules);
});

final dashboardIndexProvider = StateProvider<int>((ref) => 0);

class SettingsController extends AsyncNotifier<AppSettings> {
  SettingsRepository get _settingsRepository => ref.read(settingsRepositoryProvider);
  BackgroundTaskService get _backgroundTaskService => ref.read(backgroundTaskServiceProvider);

  @override
  Future<AppSettings> build() async => _settingsRepository.load();

  Future<void> updateTheme(bool useDarkMode) async {
    final current = state.valueOrNull ?? const AppSettings();
    final next = current.copyWith(useDarkMode: useDarkMode);
    state = AsyncData(next);
    await _settingsRepository.save(next);
  }

  Future<void> updateNotifications(bool enabled) async {
    final current = state.valueOrNull ?? const AppSettings();
    final next = current.copyWith(enableNotifications: enabled);
    state = AsyncData(next);
    await _settingsRepository.save(next);
  }

  Future<void> updateLanguage(LanguageOption language) async {
    final current = state.valueOrNull ?? const AppSettings();
    final next = current.copyWith(language: language);
    state = AsyncData(next);
    await _settingsRepository.save(next);
  }

  Future<void> toggleSchedule(MonitorSchedule schedule) async {
    final current = state.valueOrNull ?? const AppSettings();
    final nextSchedules = current.monitorSchedules.contains(schedule)
        ? (current.monitorSchedules.toSet()..remove(schedule))
        : (current.monitorSchedules.toSet()..add(schedule));
    final next = current.copyWith(monitorSchedules: nextSchedules);
    state = AsyncData(next);
    await _settingsRepository.save(next);
    await _backgroundTaskService.schedule(next.monitorSchedules);
  }
}

final settingsControllerProvider =
    AsyncNotifierProvider<SettingsController, AppSettings>(SettingsController.new);

class SearchState {
  const SearchState({
    this.query = '',
    this.results = const [],
    this.filter = const SearchFilter(),
    this.isLoading = false,
    this.lastSnapshot,
    this.error,
  });

  final String query;
  final List<Product> results;
  final SearchFilter filter;
  final bool isLoading;
  final SearchSnapshot? lastSnapshot;
  final String? error;

  SearchState copyWith({
    String? query,
    List<Product>? results,
    SearchFilter? filter,
    bool? isLoading,
    SearchSnapshot? lastSnapshot,
    String? error,
  }) {
    return SearchState(
      query: query ?? this.query,
      results: results ?? this.results,
      filter: filter ?? this.filter,
      isLoading: isLoading ?? this.isLoading,
      lastSnapshot: lastSnapshot ?? this.lastSnapshot,
      error: error,
    );
  }
}

class SearchController extends Notifier<SearchState> {
  ProductRepository get _repository => ref.read(productRepositoryProvider);

  @override
  SearchState build() => const SearchState();

  void updateQuery(String value) {
    state = state.copyWith(query: value, error: null);
  }

  void updateSort(SortMode sortMode) {
    state = state.copyWith(filter: state.filter.copyWith(sortMode: sortMode));
  }

  void togglePlatform(Marketplace platform) {
    final current = state.filter.platforms.toSet();
    current.contains(platform) ? current.remove(platform) : current.add(platform);
    state = state.copyWith(filter: state.filter.copyWith(platforms: current));
  }

  Future<void> search([String? keyword]) async {
    final query = (keyword ?? state.query).trim();
    if (query.isEmpty) {
      state = state.copyWith(error: '请输入搜索关键词');
      return;
    }
    state = state.copyWith(query: query, isLoading: true, error: null);
    try {
      final results = await _repository.searchProducts(query, state.filter);
      state = state.copyWith(
        results: results,
        isLoading: false,
        lastSnapshot: SearchSnapshot(
          keyword: query,
          total: results.length,
          timestamp: DateTime.now(),
        ),
      );
      ref.invalidate(recentSearchesProvider);
    } catch (error, stackTrace) {
      AppLogger.error('Search failed', error, stackTrace);
      state = state.copyWith(isLoading: false, error: '搜索失败，请稍后重试');
    }
  }
}

final searchControllerProvider = NotifierProvider<SearchController, SearchState>(SearchController.new);

final recentSearchesProvider = FutureProvider<List<String>>(
  (ref) => ref.watch(productRepositoryProvider).recentSearches(),
);

class FavoritesController extends AsyncNotifier<List<FavoriteItem>> {
  ProductRepository get _repository => ref.read(productRepositoryProvider);

  @override
  Future<List<FavoriteItem>> build() => _repository.favoriteItems();

  Future<void> reload() async {
    state = const AsyncLoading();
    state = AsyncData(await _repository.favoriteItems());
  }

  Future<void> toggleProduct(Product product) async {
    await _repository.toggleProductFavorite(product);
    await reload();
  }

  Future<void> addKeyword(String keyword) async {
    await _repository.saveKeywordFavorite(keyword);
    await reload();
  }

  Future<void> addLink(String link) async {
    await _repository.saveLinkFavorite(link);
    await reload();
  }

  Future<void> deleteSelected(List<String> ids) async {
    await _repository.deleteFavorites(ids);
    await reload();
  }

  Future<List<Product>> refreshFavorites() async {
    final products = await _repository.refreshFavorites();
    await reload();
    return products;
  }
}

final favoritesControllerProvider =
    AsyncNotifierProvider<FavoritesController, List<FavoriteItem>>(FavoritesController.new);

final productDetailProvider = FutureProvider.family<Product?, String>(
  (ref, productId) => ref.watch(productRepositoryProvider).findProduct(productId),
);

final priceHistoryProvider = FutureProvider.family<List<PriceHistoryEntry>, String>(
  (ref, productId) => ref.watch(productRepositoryProvider).priceHistory(productId),
);

final analysisProvider = FutureProvider.family<AnalysisSummary?, String>(
  (ref, productId) => ref.watch(productRepositoryProvider).analysisSummary(productId),
);

class ProfitCalculatorController extends Notifier<ProfitInput> {
  @override
  ProfitInput build() => const ProfitInput();

  void update({
    double? purchaseCost,
    double? shippingCost,
    double? platformFeeRate,
    double? marketingCost,
    double? expectedSalePrice,
  }) {
    state = state.copyWith(
      purchaseCost: purchaseCost,
      shippingCost: shippingCost,
      platformFeeRate: platformFeeRate,
      marketingCost: marketingCost,
      expectedSalePrice: expectedSalePrice,
    );
  }
}

final profitCalculatorProvider =
    NotifierProvider<ProfitCalculatorController, ProfitInput>(ProfitCalculatorController.new);

final profitResultProvider = Provider<ProfitResult>((ref) {
  final input = ref.watch(profitCalculatorProvider);
  final fee = input.expectedSalePrice * input.platformFeeRate;
  final totalCost = input.purchaseCost + input.shippingCost + fee + input.marketingCost;
  final profit = input.expectedSalePrice - totalCost;
  final margin = input.expectedSalePrice == 0 ? 0 : profit / input.expectedSalePrice;
  return ProfitResult(
    profit: profit,
    margin: margin,
    netIncome: profit,
  );
});

class ImageSearchState {
  const ImageSearchState({
    this.file,
    this.extractedText = '',
    this.keywords = const [],
    this.results = const [],
    this.isLoading = false,
    this.error,
  });

  final File? file;
  final String extractedText;
  final List<String> keywords;
  final List<Product> results;
  final bool isLoading;
  final String? error;

  ImageSearchState copyWith({
    File? file,
    String? extractedText,
    List<String>? keywords,
    List<Product>? results,
    bool? isLoading,
    String? error,
  }) {
    return ImageSearchState(
      file: file ?? this.file,
      extractedText: extractedText ?? this.extractedText,
      keywords: keywords ?? this.keywords,
      results: results ?? this.results,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class ImageSearchController extends Notifier<ImageSearchState> {
  OcrService get _ocrService => ref.read(ocrServiceProvider);
  ProductRepository get _repository => ref.read(productRepositoryProvider);

  @override
  ImageSearchState build() => const ImageSearchState();

  Future<void> loadFromCamera() async {
    final file = await _ocrService.pickFromCamera();
    if (file != null) {
      await _processFile(File(file.path));
    }
  }

  Future<void> loadFromGallery() async {
    final file = await _ocrService.pickFromGallery();
    if (file != null) {
      await _processFile(File(file.path));
    }
  }

  Future<void> loadFromScreenshot() async {
    final file = await _ocrService.pickScreenshot();
    if (file != null) {
      await _processFile(file);
    }
  }

  Future<void> _processFile(File file) async {
    state = state.copyWith(file: file, isLoading: true, error: null);
    try {
      final text = await _ocrService.extractTextFromPath(file.path);
      final keywords = _ocrService.extractKeywords(text);
      final results = keywords.isEmpty
          ? <Product>[]
          : await _repository.searchProducts(keywords.first, const SearchFilter());
      state = state.copyWith(
        file: file,
        extractedText: text,
        keywords: keywords,
        results: results,
        isLoading: false,
      );
    } catch (error, stackTrace) {
      AppLogger.error('OCR search failed', error, stackTrace);
      state = state.copyWith(isLoading: false, error: '图片识别失败，请重试');
    }
  }
}

final imageSearchControllerProvider =
    NotifierProvider<ImageSearchController, ImageSearchState>(ImageSearchController.new);

class LinkParseController extends AsyncNotifier<LinkParseResult?> {
  LinkParserRepository get _repository => ref.read(linkParserRepositoryProvider);

  @override
  Future<LinkParseResult?> build() async => null;

  Future<void> parse(String link) async {
    state = const AsyncLoading();
    state = AsyncData(await _repository.parse(link));
  }
}

final linkParseControllerProvider =
    AsyncNotifierProvider<LinkParseController, LinkParseResult?>(LinkParseController.new);
