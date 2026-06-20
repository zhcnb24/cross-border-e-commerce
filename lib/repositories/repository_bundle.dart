import '../domain/entities.dart';
import '../models/app_models.dart';

abstract class ProductRepository {
  Future<List<Product>> searchProducts(String keyword, SearchFilter filter);

  Future<List<String>> recentSearches();

  Future<void> saveRecentSearch(String keyword);

  Future<List<FavoriteItem>> favoriteItems();

  Future<void> toggleProductFavorite(Product product);

  Future<void> saveKeywordFavorite(String keyword, {String category = '默认分类'});

  Future<void> saveLinkFavorite(String link, {String category = '默认分类'});

  Future<void> deleteFavorites(List<String> ids);

  Future<List<PriceHistoryEntry>> priceHistory(String productId, {int days = 90});

  Future<void> savePricePoint(Product product);

  Future<Product?> findProduct(String productId);

  Future<AnalysisSummary?> analysisSummary(String productId);

  Future<List<Product>> refreshFavorites();
}

abstract class SettingsRepository {
  Future<AppSettings> load();

  Future<void> save(AppSettings settings);
}

abstract class ExportRepository {
  Future<String> exportProducts(List<Product> products);

  Future<String> exportPriceHistory(List<PriceHistoryEntry> history);

  Future<String> exportAnalysisReport(Product product, AnalysisSummary summary);
}

abstract class LinkParserRepository {
  Future<LinkParseResult?> parse(String link);
}
