import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:collection/collection.dart';
import 'package:uuid/uuid.dart';

import '../core/app_core.dart';
import '../database/database_service.dart';
import '../domain/entities.dart';
import '../models/app_models.dart';
import '../repositories/repository_bundle.dart';
import '../services/app_services.dart';

abstract class DataSource {
  String get id;
  Marketplace get platform;
  Future<List<Product>> searchProducts(String keyword);
  Future<Product?> resolveByUrl(String url);
}

class MarketplaceRegistry {
  MarketplaceRegistry({required List<DataSource> sources}) : _sources = List.of(sources);

  final List<DataSource> _sources;

  List<DataSource> get sources => List.unmodifiable(_sources);

  factory MarketplaceRegistry.defaultRegistry() {
    return MarketplaceRegistry(
      sources: [
        TaobaoDataSource(),
        PinduoduoDataSource(),
        JDDataSource(),
        Alibaba1688DataSource(),
        TemuDataSource(),
        AliExpressDataSource(),
      ],
    );
  }
}

class _SeedProduct {
  const _SeedProduct({
    required this.id,
    required this.title,
    required this.basePrice,
    required this.imagePrompt,
    required this.slug,
  });

  final String id;
  final String title;
  final double basePrice;
  final String imagePrompt;
  final String slug;
}

abstract class SeededMarketplaceDataSource implements DataSource {
  SeededMarketplaceDataSource(this.platform, this.catalog);

  @override
  final Marketplace platform;
  final Map<String, List<_SeedProduct>> catalog;

  @override
  String get id => '${platform.name}_source';

  double _priceFor(_SeedProduct item) {
    final now = DateTime.now();
    final seed = item.id.codeUnits.fold<int>(0, (sum, value) => sum + value);
    final wave = sin((now.day + now.hour / 24 + seed % 7) * 0.7) * item.basePrice * 0.04;
    final trend = ((now.weekday + seed) % 3 - 1) * item.basePrice * 0.015;
    return double.parse((item.basePrice + wave + trend).toStringAsFixed(2));
  }

  String _imageUrl(String prompt) {
    final encoded = Uri.encodeComponent(prompt);
    return 'https://coresg-normal.trae.ai/api/ide/v1/text_to_image?prompt=$encoded&image_size=square_hd';
  }

  @override
  Future<List<Product>> searchProducts(String keyword) async {
    final normalized = keyword.trim().toLowerCase();
    final matched = <_SeedProduct>[];

    for (final entry in catalog.entries) {
      final key = entry.key.toLowerCase();
      if (key.contains(normalized) || normalized.contains(key) || normalized.isEmpty) {
        matched.addAll(entry.value);
      } else {
        matched.addAll(
          entry.value.where(
            (item) => item.title.toLowerCase().contains(normalized),
          ),
        );
      }
    }

    final now = DateTime.now();
    return matched
        .map(
          (item) => Product(
            id: '${platform.name}_${item.id}',
            title: item.title,
            price: _priceFor(item),
            platform: platform,
            imageUrl: _imageUrl(item.imagePrompt),
            productUrl: 'https://${platform.name}.qianqiu.local/${item.slug}',
            updatedAt: now,
            searchKeyword: keyword,
          ),
        )
        .toList();
  }

  @override
  Future<Product?> resolveByUrl(String url) async {
    for (final item in catalog.values.expand((element) => element)) {
      final productUrl = 'https://${platform.name}.qianqiu.local/${item.slug}';
      if (url == productUrl) {
        return Product(
          id: '${platform.name}_${item.id}',
          title: item.title,
          price: _priceFor(item),
          platform: platform,
          imageUrl: _imageUrl(item.imagePrompt),
          productUrl: productUrl,
          updatedAt: DateTime.now(),
          searchKeyword: item.title,
        );
      }
    }
    return null;
  }
}

class TaobaoDataSource extends SeededMarketplaceDataSource {
  TaobaoDataSource()
      : super(
          Marketplace.taobao,
          {
            '蓝牙耳机': [
              const _SeedProduct(
                id: 'tb_earbuds_1',
                title: '蓝牙耳机 ANC 降噪长续航款',
                basePrice: 129,
                imagePrompt: 'realistic bluetooth earbuds product photo on clean white background, premium e-commerce style',
                slug: 'bluetooth-earbuds-anc',
              ),
              const _SeedProduct(
                id: 'tb_earbuds_2',
                title: '半入耳蓝牙耳机电竞低延迟版',
                basePrice: 99,
                imagePrompt: 'realistic wireless gaming earbuds with charging case, studio product lighting',
                slug: 'gaming-earbuds-low-latency',
              ),
            ],
            '宠物饮水机': [
              const _SeedProduct(
                id: 'tb_pet_1',
                title: '智能静音宠物饮水机 3L 循环过滤',
                basePrice: 158,
                imagePrompt: 'realistic pet water fountain for cats and dogs, modern product shot',
                slug: 'pet-fountain-3l-filter',
              ),
            ],
            '手机支架': [
              const _SeedProduct(
                id: 'tb_stand_1',
                title: '桌面折叠手机支架 铝合金加高版',
                basePrice: 29,
                imagePrompt: 'realistic aluminum desk phone stand, premium e-commerce photo',
                slug: 'desk-phone-stand-aluminum',
              ),
            ],
            '充电器': [
              const _SeedProduct(
                id: 'tb_charge_1',
                title: '65W 氮化镓快充充电器 双口版',
                basePrice: 89,
                imagePrompt: 'realistic 65w gan charger on white background, tech product photography',
                slug: '65w-gan-dual-port-charger',
              ),
            ],
          },
        );
}

class PinduoduoDataSource extends SeededMarketplaceDataSource {
  PinduoduoDataSource()
      : super(
          Marketplace.pinduoduo,
          {
            '蓝牙耳机': [
              const _SeedProduct(
                id: 'pdd_earbuds_1',
                title: '高性价比蓝牙耳机 双麦通话版',
                basePrice: 79,
                imagePrompt: 'realistic budget bluetooth earbuds with compact case, clean product image',
                slug: 'budget-bluetooth-earbuds',
              ),
            ],
            '宠物饮水机': [
              const _SeedProduct(
                id: 'pdd_pet_1',
                title: '宠物饮水机大容量可视水位款',
                basePrice: 119,
                imagePrompt: 'realistic pet water fountain with transparent tank, ecommerce lighting',
                slug: 'pet-water-fountain-visible-tank',
              ),
            ],
            '手机支架': [
              const _SeedProduct(
                id: 'pdd_stand_1',
                title: '磁吸车载手机支架 出风口款',
                basePrice: 19,
                imagePrompt: 'realistic magnetic car phone mount, dark background product shot',
                slug: 'magnetic-car-phone-mount',
              ),
            ],
            '充电器': [
              const _SeedProduct(
                id: 'pdd_charge_1',
                title: '30W 快充充电器 Type-C 版',
                basePrice: 35,
                imagePrompt: 'realistic compact 30w usb c charger product photography',
                slug: '30w-usbc-fast-charger',
              ),
            ],
          },
        );
}

class JDDataSource extends SeededMarketplaceDataSource {
  JDDataSource()
      : super(
          Marketplace.jd,
          {
            '蓝牙耳机': [
              const _SeedProduct(
                id: 'jd_earbuds_1',
                title: '真无线蓝牙耳机 HiFi 音质商务款',
                basePrice: 169,
                imagePrompt: 'realistic premium business bluetooth earbuds, luxury product photo',
                slug: 'hifi-business-earbuds',
              ),
            ],
            '宠物饮水机': [
              const _SeedProduct(
                id: 'jd_pet_1',
                title: '宠物饮水机 UV 杀菌净水版',
                basePrice: 199,
                imagePrompt: 'realistic pet water fountain with uv sterilization feature, clean studio shot',
                slug: 'uv-pet-fountain',
              ),
            ],
            '手机支架': [
              const _SeedProduct(
                id: 'jd_stand_1',
                title: '平板手机通用支架 可调节高度',
                basePrice: 49,
                imagePrompt: 'realistic adjustable phone and tablet stand product image',
                slug: 'adjustable-phone-tablet-stand',
              ),
            ],
            '充电器': [
              const _SeedProduct(
                id: 'jd_charge_1',
                title: '100W 多口氮化镓桌面充电器',
                basePrice: 199,
                imagePrompt: 'realistic 100w desktop gan charger with multiple ports',
                slug: '100w-desktop-gan-charger',
              ),
            ],
          },
        );
}

class Alibaba1688DataSource extends SeededMarketplaceDataSource {
  Alibaba1688DataSource()
      : super(
          Marketplace.alibaba1688,
          {
            '蓝牙耳机': [
              const _SeedProduct(
                id: '1688_earbuds_1',
                title: '跨境爆款蓝牙耳机 OEM 代发款',
                basePrice: 58,
                imagePrompt: 'realistic OEM bluetooth earbuds wholesale product photo',
                slug: 'oem-bluetooth-earbuds-wholesale',
              ),
            ],
            '宠物饮水机': [
              const _SeedProduct(
                id: '1688_pet_1',
                title: '宠物饮水机工厂直供 跨境热卖款',
                basePrice: 86,
                imagePrompt: 'realistic wholesale pet water fountain product shot',
                slug: 'wholesale-pet-fountain',
              ),
            ],
            '手机支架': [
              const _SeedProduct(
                id: '1688_stand_1',
                title: '手机支架工厂批发便携折叠款',
                basePrice: 9.9,
                imagePrompt: 'realistic foldable portable phone stand wholesale style photo',
                slug: 'portable-foldable-phone-stand',
              ),
            ],
            '充电器': [
              const _SeedProduct(
                id: '1688_charge_1',
                title: '跨境 20W 快充充电器 白牌代工',
                basePrice: 14.9,
                imagePrompt: 'realistic 20w white label charger wholesale product image',
                slug: '20w-white-label-charger',
              ),
            ],
          },
        );
}

class TemuDataSource extends SeededMarketplaceDataSource {
  TemuDataSource()
      : super(
          Marketplace.temu,
          {
            '蓝牙耳机': [
              const _SeedProduct(
                id: 'temu_earbuds_1',
                title: 'Bluetooth Earbuds ENC Calling Edition',
                basePrice: 12.8,
                imagePrompt: 'realistic bluetooth earbuds retail packaging ecommerce product photo',
                slug: 'temu-enc-earbuds',
              ),
            ],
            '宠物饮水机': [
              const _SeedProduct(
                id: 'temu_pet_1',
                title: 'Pet Water Fountain Smart Filter Bowl',
                basePrice: 18.5,
                imagePrompt: 'realistic modern pet water fountain bowl product photography',
                slug: 'temu-smart-pet-fountain',
              ),
            ],
            '手机支架': [
              const _SeedProduct(
                id: 'temu_stand_1',
                title: 'Foldable Desktop Phone Holder',
                basePrice: 4.8,
                imagePrompt: 'realistic foldable phone holder on white background',
                slug: 'temu-phone-holder',
              ),
            ],
            '充电器': [
              const _SeedProduct(
                id: 'temu_charge_1',
                title: 'USB-C Fast Charger Compact Travel',
                basePrice: 6.9,
                imagePrompt: 'realistic usb c travel fast charger, compact shape',
                slug: 'temu-travel-charger',
              ),
            ],
          },
        );
}

class AliExpressDataSource extends SeededMarketplaceDataSource {
  AliExpressDataSource()
      : super(
          Marketplace.aliExpress,
          {
            '蓝牙耳机': [
              const _SeedProduct(
                id: 'ae_earbuds_1',
                title: 'Noise Canceling Wireless Earbuds Global Version',
                basePrice: 21.9,
                imagePrompt: 'realistic global ecommerce wireless earbuds product render photo',
                slug: 'ae-wireless-earbuds-global',
              ),
            ],
            '宠物饮水机': [
              const _SeedProduct(
                id: 'ae_pet_1',
                title: 'Automatic Cat Water Fountain Filter Set',
                basePrice: 24.5,
                imagePrompt: 'realistic automatic cat water fountain product studio image',
                slug: 'ae-cat-water-fountain',
              ),
            ],
            '手机支架': [
              const _SeedProduct(
                id: 'ae_stand_1',
                title: 'Magnetic Phone Stand Adjustable Arm',
                basePrice: 7.8,
                imagePrompt: 'realistic adjustable magnetic phone stand clean studio shot',
                slug: 'ae-magnetic-phone-stand',
              ),
            ],
            '充电器': [
              const _SeedProduct(
                id: 'ae_charge_1',
                title: '65W PD Charger EU Plug Travel Edition',
                basePrice: 15.9,
                imagePrompt: 'realistic eu plug 65w charger on white background',
                slug: 'ae-65w-pd-travel-charger',
              ),
            ],
          },
        );
}

class AppProductRepository implements ProductRepository {
  AppProductRepository({
    required this.databaseService,
    required this.registry,
  });

  final DatabaseService databaseService;
  final MarketplaceRegistry registry;
  final _uuid = const Uuid();

  @override
  Future<List<Product>> searchProducts(String keyword, SearchFilter filter) async {
    final sources = filter.platforms.isEmpty
        ? registry.sources
        : registry.sources.where((item) => filter.platforms.contains(item.platform)).toList();

    final results = (await Future.wait(sources.map((source) => source.searchProducts(keyword))))
        .expand((items) => items)
        .toList();

    final favoriteProductIds = (await databaseService.query(
      'favorites',
      where: 'type = ?',
      whereArgs: ['product'],
    ))
        .map((row) => row['product_id'] as String?)
        .whereType<String>()
        .toSet();

    final enriched = <Product>[];
    for (final product in results) {
      final history = await priceHistory(product.id, days: 90);
      final prices = history.map((item) => item.price).toList();
      enriched.add(
        product.copyWith(
          isFavorite: favoriteProductIds.contains(product.id),
          lowestPrice: prices.isEmpty ? product.price : min(prices.reduce(min), product.price),
          highestPrice: prices.isEmpty ? product.price : max(prices.reduce(max), product.price),
          previousPrice: history.length > 1 ? history[1].price : null,
        ),
      );
    }

    enriched.sort((a, b) {
      switch (filter.sortMode) {
        case SortMode.priceAsc:
          return a.price.compareTo(b.price);
        case SortMode.priceDesc:
          return b.price.compareTo(a.price);
        case SortMode.updatedDesc:
          return b.updatedAt.compareTo(a.updatedAt);
      }
    });

    await saveRecentSearch(keyword);
    for (final product in enriched) {
      await databaseService.upsert('products', _productRow(product));
      await savePricePoint(product);
    }
    return enriched;
  }

  @override
  Future<List<String>> recentSearches() async {
    final rows = await databaseService.query('recent_searches', orderBy: 'searched_at DESC', limit: 8);
    return rows.map((row) => row['keyword']! as String).toList();
  }

  @override
  Future<void> saveRecentSearch(String keyword) async {
    if (keyword.trim().isEmpty) {
      return;
    }
    await databaseService.upsert(
      'recent_searches',
      {
        'keyword': keyword.trim(),
        'searched_at': DateTime.now().toIso8601String(),
      },
    );
  }

  @override
  Future<List<FavoriteItem>> favoriteItems() async {
    final favorites = await databaseService.query('favorites', orderBy: 'created_at DESC');
    final products = await databaseService.query('products');
    final productMap = {for (final row in products) row['id'] as String: _productFromRow(row)};

    return favorites
        .map(
          (row) => FavoriteItem(
            id: row['id']! as String,
            type: FavoriteType.values.firstWhere((item) => item.name == row['type']),
            label: row['label']! as String,
            category: row['category']! as String,
            createdAt: DateTime.parse(row['created_at']! as String),
            product: productMap[row['product_id']],
          ),
        )
        .toList();
  }

  @override
  Future<void> toggleProductFavorite(Product product) async {
    final existing = await databaseService.query(
      'favorites',
      where: 'product_id = ?',
      whereArgs: [product.id],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      await databaseService.delete('favorites', where: 'product_id = ?', whereArgs: [product.id]);
      await databaseService.update(
        'products',
        {'is_favorite': 0},
        where: 'id = ?',
        whereArgs: [product.id],
      );
      return;
    }
    await databaseService.upsert(
      'favorites',
      {
        'id': _uuid.v4(),
        'type': FavoriteType.product.name,
        'label': product.title,
        'category': '商品收藏',
        'product_id': product.id,
        'created_at': DateTime.now().toIso8601String(),
      },
    );
    await databaseService.upsert(
      'products',
      _productRow(product.copyWith(isFavorite: true)),
    );
  }

  @override
  Future<void> saveKeywordFavorite(String keyword, {String category = '默认分类'}) async {
    await databaseService.upsert(
      'favorites',
      {
        'id': _uuid.v4(),
        'type': FavoriteType.keyword.name,
        'label': keyword,
        'category': category,
        'created_at': DateTime.now().toIso8601String(),
      },
    );
  }

  @override
  Future<void> saveLinkFavorite(String link, {String category = '默认分类'}) async {
    await databaseService.upsert(
      'favorites',
      {
        'id': _uuid.v4(),
        'type': FavoriteType.link.name,
        'label': link,
        'category': category,
        'created_at': DateTime.now().toIso8601String(),
      },
    );
  }

  @override
  Future<void> deleteFavorites(List<String> ids) async {
    if (ids.isEmpty) {
      return;
    }
    final placeholders = ids.map((_) => '?').join(',');
    await databaseService.delete('favorites', where: 'id IN ($placeholders)', whereArgs: ids);
  }

  @override
  Future<List<PriceHistoryEntry>> priceHistory(String productId, {int days = 90}) async {
    final threshold = DateTime.now().subtract(Duration(days: days)).toIso8601String();
    final rows = await databaseService.query(
      'price_history',
      where: 'product_id = ? AND recorded_at >= ?',
      whereArgs: [productId, threshold],
      orderBy: 'recorded_at DESC',
    );
    return rows.map(_priceHistoryFromRow).toList();
  }

  @override
  Future<void> savePricePoint(Product product) async {
    await databaseService.upsert(
      'price_history',
      {
        'id': '${product.id}_${product.updatedAt.millisecondsSinceEpoch}',
        'product_id': product.id,
        'product_title': product.title,
        'platform': product.platform.name,
        'price': product.price,
        'recorded_at': product.updatedAt.toIso8601String(),
        'image_url': product.imageUrl,
        'product_url': product.productUrl,
      },
    );
  }

  @override
  Future<Product?> findProduct(String productId) async {
    final rows = await databaseService.query('products', where: 'id = ?', whereArgs: [productId], limit: 1);
    if (rows.isEmpty) {
      return null;
    }
    final product = _productFromRow(rows.first);
    final history = await priceHistory(productId);
    final prices = history.map((item) => item.price).toList();
    return product.copyWith(
      previousPrice: history.length > 1 ? history[1].price : null,
      lowestPrice: prices.isEmpty ? product.price : min(prices.reduce(min), product.price),
      highestPrice: prices.isEmpty ? product.price : max(prices.reduce(max), product.price),
    );
  }

  @override
  Future<AnalysisSummary?> analysisSummary(String productId) async {
    final history = await priceHistory(productId);
    if (history.isEmpty) {
      final product = await findProduct(productId);
      if (product == null) {
        return null;
      }
      return AnalysisSummary(
        currentPrice: product.price,
        lowestPrice: product.price,
        highestPrice: product.price,
        avg7: product.price,
        avg30: product.price,
        avg90: product.price,
        volatility: 0,
        changeRate: 0,
        suggestion: '当前历史样本不足，建议继续观察价格趋势。',
      );
    }
    final ordered = history.reversed.toList();
    final allPrices = ordered.map((item) => item.price).toList();
    final current = ordered.last.price;
    final avg7 = _average(ordered.skip(max(0, ordered.length - 7)).map((item) => item.price).toList());
    final avg30 = _average(ordered.skip(max(0, ordered.length - 30)).map((item) => item.price).toList());
    final avg90 = _average(allPrices);
    final lowest = allPrices.reduce(min);
    final highest = allPrices.reduce(max);
    final volatility = allPrices.length <= 1 ? 0 : _stdDev(allPrices) / avg90;
    final changeRate = ordered.length < 2 ? 0 : (current - ordered.first.price) / ordered.first.price;
    final suggestion = current <= avg30 * 0.85
        ? '当前价格低于30天均价15%，建议重点关注采购。'
        : current <= avg7 * 0.92
            ? '当前价格处于短期低位，适合加入采购观察。'
            : '价格仍处于常规波动区间，建议持续监控。';
    return AnalysisSummary(
      currentPrice: current,
      lowestPrice: lowest,
      highestPrice: highest,
      avg7: avg7,
      avg30: avg30,
      avg90: avg90,
      volatility: volatility,
      changeRate: changeRate,
      suggestion: suggestion,
    );
  }

  @override
  Future<List<Product>> refreshFavorites() async {
    final favorites = await favoriteItems();
    final products = favorites.map((item) => item.product).whereType<Product>().toList();
    final refreshed = <Product>[];
    for (final product in products) {
      final source = registry.sources.firstWhereOrNull((item) => item.platform == product.platform);
      final latest = source == null ? null : await source.resolveByUrl(product.productUrl);
      if (latest != null) {
        final updated = latest.copyWith(isFavorite: true);
        await databaseService.upsert('products', _productRow(updated));
        await savePricePoint(updated);
        refreshed.add(updated);
      }
    }
    return refreshed;
  }

  double _average(List<double> values) {
    if (values.isEmpty) {
      return 0;
    }
    return values.reduce((a, b) => a + b) / values.length;
  }

  double _stdDev(List<double> values) {
    if (values.isEmpty) {
      return 0;
    }
    final avg = _average(values);
    final variance = values.fold<double>(0, (sum, value) => sum + pow(value - avg, 2)) / values.length;
    return sqrt(variance);
  }

  Map<String, Object?> _productRow(Product product) {
    return {
      'id': product.id,
      'title': product.title,
      'platform': product.platform.name,
      'price': product.price,
      'image_url': product.imageUrl,
      'product_url': product.productUrl,
      'search_keyword': product.searchKeyword,
      'updated_at': product.updatedAt.toIso8601String(),
      'is_favorite': product.isFavorite ? 1 : 0,
    };
  }

  Product _productFromRow(Map<String, Object?> row) {
    return Product(
      id: row['id']! as String,
      title: row['title']! as String,
      price: (row['price']! as num).toDouble(),
      platform: Marketplace.values.firstWhere((item) => item.name == row['platform']),
      imageUrl: row['image_url']! as String,
      productUrl: row['product_url']! as String,
      updatedAt: DateTime.parse(row['updated_at']! as String),
      searchKeyword: row['search_keyword']! as String,
      isFavorite: (row['is_favorite']! as int) == 1,
    );
  }

  PriceHistoryEntry _priceHistoryFromRow(Map<String, Object?> row) {
    return PriceHistoryEntry(
      id: row['id']! as String,
      productId: row['product_id']! as String,
      productTitle: row['product_title']! as String,
      platform: Marketplace.values.firstWhere((item) => item.name == row['platform']),
      price: (row['price']! as num).toDouble(),
      recordedAt: DateTime.parse(row['recorded_at']! as String),
      imageUrl: row['image_url']! as String,
      productUrl: row['product_url']! as String,
    );
  }
}

class AppSettingsRepository implements SettingsRepository {
  AppSettingsRepository({
    required this.databaseService,
    required this.vaultService,
  });

  final DatabaseService databaseService;
  final SecureVaultService vaultService;

  @override
  Future<AppSettings> load() async {
    final rows = await databaseService.query('settings', where: 'id = 1', limit: 1);
    if (rows.isEmpty) {
      return const AppSettings();
    }
    try {
      final decrypted = await vaultService.decryptText(rows.first['payload']! as String);
      final decoded = jsonDecode(decrypted) as Map<String, dynamic>;
      return AppSettings(
        useDarkMode: decoded['useDarkMode'] as bool? ?? false,
        enableNotifications: decoded['enableNotifications'] as bool? ?? true,
        language: LanguageOption.values.firstWhere(
          (item) => item.name == (decoded['language'] as String? ?? LanguageOption.zh.name),
        ),
        monitorSchedules: () {
          final schedules = (decoded['monitorSchedules'] as List<dynamic>? ?? [])
              .map((value) => MonitorSchedule.values.firstWhere((item) => item.name == value))
              .toSet();
          return schedules.isEmpty
              ? {
                  MonitorSchedule.morning,
                  MonitorSchedule.afternoon,
                  MonitorSchedule.night,
                }
              : schedules;
        }(),
      );
    } catch (_) {
      return const AppSettings();
    }
  }

  @override
  Future<void> save(AppSettings settings) async {
    final payload = jsonEncode({
      'useDarkMode': settings.useDarkMode,
      'enableNotifications': settings.enableNotifications,
      'language': settings.language.name,
      'monitorSchedules': settings.monitorSchedules.map((item) => item.name).toList(),
    });
    final encrypted = await vaultService.encryptText(payload);
    await databaseService.upsert(
      'settings',
      {
        'id': 1,
        'payload': encrypted,
      },
    );
  }
}

class AppExportRepository implements ExportRepository {
  AppExportRepository(this.exportService);

  final ExportService exportService;

  @override
  Future<String> exportAnalysisReport(Product product, AnalysisSummary summary) {
    return exportService.exportAnalysisReport(product, summary);
  }

  @override
  Future<String> exportPriceHistory(List<PriceHistoryEntry> history) {
    return exportService.exportPriceHistory(history);
  }

  @override
  Future<String> exportProducts(List<Product> products) {
    return exportService.exportProducts(products);
  }
}

class AppLinkParserRepository implements LinkParserRepository {
  AppLinkParserRepository(this.registry);

  final MarketplaceRegistry registry;

  @override
  Future<LinkParseResult?> parse(String link) async {
    final lower = link.toLowerCase();
    Marketplace? platform;
    if (lower.contains('taobao') || lower.contains(Marketplace.taobao.name)) {
      platform = Marketplace.taobao;
    } else if (lower.contains('pinduoduo') || lower.contains(Marketplace.pinduoduo.name)) {
      platform = Marketplace.pinduoduo;
    } else if (lower.contains('jd') || lower.contains(Marketplace.jd.name)) {
      platform = Marketplace.jd;
    } else if (lower.contains('1688') || lower.contains(Marketplace.alibaba1688.name)) {
      platform = Marketplace.alibaba1688;
    } else if (lower.contains('temu')) {
      platform = Marketplace.temu;
    } else if (lower.contains('aliexpress') || lower.contains(Marketplace.aliExpress.name.toLowerCase())) {
      platform = Marketplace.aliExpress;
    }
    if (platform == null) {
      return null;
    }
    final source = registry.sources.firstWhereOrNull((item) => item.platform == platform);
    final resolved = source == null ? null : await source.resolveByUrl(link);
    return LinkParseResult(
      platform: platform,
      link: link,
      title: resolved?.title,
      price: resolved?.price,
      imageUrl: resolved?.imageUrl,
    );
  }
}
