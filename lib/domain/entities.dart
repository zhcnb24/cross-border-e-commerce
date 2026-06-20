import 'package:flutter/material.dart';

enum Marketplace {
  taobao('淘宝'),
  pinduoduo('拼多多'),
  jd('京东'),
  alibaba1688('1688'),
  temu('Temu'),
  aliExpress('AliExpress');

  const Marketplace(this.label);
  final String label;
}

enum FavoriteType {
  product('商品'),
  keyword('关键词'),
  link('链接');

  const FavoriteType(this.label);
  final String label;
}

enum SortMode {
  priceAsc('价格升序'),
  priceDesc('价格降序'),
  updatedDesc('更新时间');

  const SortMode(this.label);
  final String label;
}

enum LanguageOption {
  zh('中文'),
  en('English'),
  ja('日本語'),
  ko('한국어');

  const LanguageOption(this.label);
  final String label;
}

enum MonitorSchedule {
  morning(9, '09:00'),
  afternoon(15, '15:00'),
  night(21, '21:00');

  const MonitorSchedule(this.hour, this.label);
  final int hour;
  final String label;
}

@immutable
class SearchFilter {
  const SearchFilter({
    this.sortMode = SortMode.updatedDesc,
    this.platforms = const {},
  });

  final SortMode sortMode;
  final Set<Marketplace> platforms;

  SearchFilter copyWith({
    SortMode? sortMode,
    Set<Marketplace>? platforms,
  }) {
    return SearchFilter(
      sortMode: sortMode ?? this.sortMode,
      platforms: platforms ?? this.platforms,
    );
  }
}

@immutable
class Product {
  const Product({
    required this.id,
    required this.title,
    required this.price,
    required this.platform,
    required this.imageUrl,
    required this.productUrl,
    required this.updatedAt,
    required this.searchKeyword,
    this.lowestPrice,
    this.highestPrice,
    this.previousPrice,
    this.isFavorite = false,
  });

  final String id;
  final String title;
  final double price;
  final Marketplace platform;
  final String imageUrl;
  final String productUrl;
  final DateTime updatedAt;
  final String searchKeyword;
  final double? lowestPrice;
  final double? highestPrice;
  final double? previousPrice;
  final bool isFavorite;

  double get priceChange => previousPrice == null ? 0 : price - previousPrice!;
  double get priceChangeRate =>
      previousPrice == null || previousPrice == 0 ? 0 : (price - previousPrice!) / previousPrice!;

  Product copyWith({
    String? id,
    String? title,
    double? price,
    Marketplace? platform,
    String? imageUrl,
    String? productUrl,
    DateTime? updatedAt,
    String? searchKeyword,
    double? lowestPrice,
    double? highestPrice,
    double? previousPrice,
    bool? isFavorite,
  }) {
    return Product(
      id: id ?? this.id,
      title: title ?? this.title,
      price: price ?? this.price,
      platform: platform ?? this.platform,
      imageUrl: imageUrl ?? this.imageUrl,
      productUrl: productUrl ?? this.productUrl,
      updatedAt: updatedAt ?? this.updatedAt,
      searchKeyword: searchKeyword ?? this.searchKeyword,
      lowestPrice: lowestPrice ?? this.lowestPrice,
      highestPrice: highestPrice ?? this.highestPrice,
      previousPrice: previousPrice ?? this.previousPrice,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}

@immutable
class PriceHistoryEntry {
  const PriceHistoryEntry({
    required this.id,
    required this.productId,
    required this.productTitle,
    required this.platform,
    required this.price,
    required this.recordedAt,
    required this.imageUrl,
    required this.productUrl,
  });

  final String id;
  final String productId;
  final String productTitle;
  final Marketplace platform;
  final double price;
  final DateTime recordedAt;
  final String imageUrl;
  final String productUrl;
}

@immutable
class FavoriteItem {
  const FavoriteItem({
    required this.id,
    required this.type,
    required this.label,
    required this.category,
    required this.createdAt,
    this.product,
  });

  final String id;
  final FavoriteType type;
  final String label;
  final String category;
  final DateTime createdAt;
  final Product? product;
}

@immutable
class AnalysisSummary {
  const AnalysisSummary({
    required this.currentPrice,
    required this.lowestPrice,
    required this.highestPrice,
    required this.avg7,
    required this.avg30,
    required this.avg90,
    required this.volatility,
    required this.changeRate,
    required this.suggestion,
  });

  final double currentPrice;
  final double lowestPrice;
  final double highestPrice;
  final double avg7;
  final double avg30;
  final double avg90;
  final double volatility;
  final double changeRate;
  final String suggestion;
}

@immutable
class ProfitInput {
  const ProfitInput({
    this.purchaseCost = 0,
    this.shippingCost = 0,
    this.platformFeeRate = 0,
    this.marketingCost = 0,
    this.expectedSalePrice = 0,
  });

  final double purchaseCost;
  final double shippingCost;
  final double platformFeeRate;
  final double marketingCost;
  final double expectedSalePrice;

  ProfitInput copyWith({
    double? purchaseCost,
    double? shippingCost,
    double? platformFeeRate,
    double? marketingCost,
    double? expectedSalePrice,
  }) {
    return ProfitInput(
      purchaseCost: purchaseCost ?? this.purchaseCost,
      shippingCost: shippingCost ?? this.shippingCost,
      platformFeeRate: platformFeeRate ?? this.platformFeeRate,
      marketingCost: marketingCost ?? this.marketingCost,
      expectedSalePrice: expectedSalePrice ?? this.expectedSalePrice,
    );
  }
}

@immutable
class ProfitResult {
  const ProfitResult({
    required this.profit,
    required this.margin,
    required this.netIncome,
  });

  final double profit;
  final double margin;
  final double netIncome;
}

@immutable
class AppSettings {
  const AppSettings({
    this.useDarkMode = false,
    this.enableNotifications = true,
    this.language = LanguageOption.zh,
    this.monitorSchedules = const {
      MonitorSchedule.morning,
      MonitorSchedule.afternoon,
      MonitorSchedule.night,
    },
  });

  final bool useDarkMode;
  final bool enableNotifications;
  final LanguageOption language;
  final Set<MonitorSchedule> monitorSchedules;

  AppSettings copyWith({
    bool? useDarkMode,
    bool? enableNotifications,
    LanguageOption? language,
    Set<MonitorSchedule>? monitorSchedules,
  }) {
    return AppSettings(
      useDarkMode: useDarkMode ?? this.useDarkMode,
      enableNotifications: enableNotifications ?? this.enableNotifications,
      language: language ?? this.language,
      monitorSchedules: monitorSchedules ?? this.monitorSchedules,
    );
  }
}

@immutable
class DashboardModule {
  const DashboardModule({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.route,
    this.badge,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String route;
  final String? badge;
}
