import '../domain/entities.dart';

class ChartBucket {
  const ChartBucket({
    required this.label,
    required this.value,
  });

  final String label;
  final double value;
}

class SearchSnapshot {
  const SearchSnapshot({
    required this.keyword,
    required this.total,
    required this.timestamp,
  });

  final String keyword;
  final int total;
  final DateTime timestamp;
}

class LinkParseResult {
  const LinkParseResult({
    required this.platform,
    required this.link,
    this.title,
    this.price,
    this.imageUrl,
  });

  final Marketplace platform;
  final String link;
  final String? title;
  final double? price;
  final String? imageUrl;
}
