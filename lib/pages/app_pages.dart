import 'dart:io';
import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/app_core.dart';
import '../database/database_service.dart';
import '../domain/entities.dart';
import '../providers/app_providers.dart';
import '../routes/app_router.dart';
import '../widgets/app_widgets.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  List<DashboardModule> get modules => const [
        DashboardModule(
          title: '搜索商品',
          subtitle: '多平台比价与关键词搜索',
          icon: Icons.search_rounded,
          route: AppRoutes.search,
        ),
        DashboardModule(
          title: '图片搜同款',
          subtitle: '拍照、相册、截图导入 OCR 搜索',
          icon: Icons.image_search_rounded,
          route: AppRoutes.imageSearch,
        ),
        DashboardModule(
          title: '链接解析',
          subtitle: '快速解析商品链接信息',
          icon: Icons.link_rounded,
          route: AppRoutes.linkParser,
        ),
        DashboardModule(
          title: '收藏夹',
          subtitle: '商品、关键词、链接统一管理',
          icon: Icons.favorite_rounded,
          route: AppRoutes.favorites,
        ),
        DashboardModule(
          title: '价格监控',
          subtitle: '本地定时刷新与价格提醒',
          icon: Icons.notifications_active_rounded,
          route: AppRoutes.favorites,
          badge: 'WorkManager',
        ),
        DashboardModule(
          title: '利润计算器',
          subtitle: '利润、利润率、净收益实时计算',
          icon: Icons.calculate_rounded,
          route: AppRoutes.profit,
        ),
        DashboardModule(
          title: '数据分析中心',
          subtitle: '价格走势与采购建议',
          icon: Icons.insights_rounded,
          route: AppRoutes.analysis,
        ),
        DashboardModule(
          title: '系统设置',
          subtitle: '主题、通知、备份与语言设置',
          icon: Icons.settings_rounded,
          route: AppRoutes.settings,
        ),
      ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recentSearches = ref.watch(recentSearchesProvider);
    final favorites = ref.watch(favoritesControllerProvider);
    final searchState = ref.watch(searchControllerProvider);
    return AppShellScaffold(
      title: '千秋电商服务',
      subtitle: '跨境电商智能采购助手',
      actions: [
        IconButton(
          onPressed: () => context.push(AppRoutes.settings),
          icon: const Icon(Icons.settings_rounded),
        ),
      ],
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(recentSearchesProvider);
          await ref.read(favoritesControllerProvider.notifier).reload();
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(AppSpacing.md),
              sliver: SliverToBoxAdapter(
                child: _HomeHeroCard(
                  searchCount: recentSearches.valueOrNull?.length ?? 0,
                  favoriteCount: favorites.valueOrNull?.length ?? 0,
                  resultCount: searchState.results.length,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              sliver: SliverToBoxAdapter(
                child: SectionHeader(
                  title: '业务模块',
                  actionLabel: '进入搜索',
                  onAction: () => context.push(AppRoutes.search),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
              sliver: SliverLayoutBuilder(
                builder: (context, constraints) {
                  final width = MediaQuery.sizeOf(context).width;
                  final crossAxisCount = width >= 1200
                      ? 4
                      : width >= 800
                          ? 3
                          : 2;
                  return SliverGrid(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final module = modules[index];
                        return DashboardModuleCard(
                          module: module,
                          onTap: () => context.push(module.route),
                        );
                      },
                      childCount: modules.length,
                    ),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      childAspectRatio: 1.08,
                    ),
                  );
                },
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              sliver: SliverToBoxAdapter(
                child: SectionHeader(
                  title: '最近搜索',
                  actionLabel: '查看全部',
                  onAction: () => context.push(AppRoutes.search),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.xl),
              sliver: SliverToBoxAdapter(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: recentSearches.when(
                      data: (items) => Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final keyword in (items.isEmpty ? ['蓝牙耳机', '宠物饮水机', '手机支架', '充电器'] : items))
                            ActionChip(
                              label: Text(keyword),
                              onPressed: () {
                                ref.read(searchControllerProvider.notifier).search(keyword);
                                context.push(AppRoutes.search);
                              },
                            ),
                        ],
                      ),
                      loading: () => const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: LinearProgressIndicator(),
                      ),
                      error: (_, __) => Text(
                        '暂无最近搜索记录',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeHeroCard extends StatelessWidget {
  const _HomeHeroCard({
    required this.searchCount,
    required this.favoriteCount,
    required this.resultCount,
  });

  final int searchCount;
  final int favoriteCount;
  final int resultCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [
              theme.colorScheme.primary.withOpacity(0.16),
              theme.colorScheme.secondary.withOpacity(0.06),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('智能采购中枢', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Text(
              '面向跨境卖家的多平台搜索、价格分析、收藏监控与利润决策工作台。',
              style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: _MiniStat(label: '最近搜索', value: '$searchCount')),
                const SizedBox(width: 12),
                Expanded(child: _MiniStat(label: '收藏项目', value: '$favoriteCount')),
                const SizedBox(width: 12),
                Expanded(child: _MiniStat(label: '搜索结果', value: '$resultCount')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(label, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(searchControllerProvider).query);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(searchControllerProvider);
    final recent = ref.watch(recentSearchesProvider);
    return AppShellScaffold(
      title: '搜索商品',
      subtitle: '多平台比价与关键词搜索',
      body: RefreshIndicator(
        onRefresh: () => ref.read(searchControllerProvider.notifier).search(),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    onChanged: ref.read(searchControllerProvider.notifier).updateQuery,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => ref.read(searchControllerProvider.notifier).search(),
                    decoration: const InputDecoration(
                      hintText: '例如：蓝牙耳机 / 宠物饮水机 / 手机支架 / 充电器',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 112,
                  child: AnimatedActionButton(
                    label: '搜索',
                    isLoading: state.isLoading,
                    icon: Icons.search_rounded,
                    onPressed: () => ref.read(searchControllerProvider.notifier).search(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<SortMode>(
                            value: state.filter.sortMode,
                            items: SortMode.values
                                .map((item) => DropdownMenuItem(value: item, child: Text(item.label)))
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                ref.read(searchControllerProvider.notifier).updateSort(value);
                              }
                            },
                            decoration: const InputDecoration(labelText: '排序方式'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final platform in Marketplace.values)
                                FilterChip(
                                  label: Text(platform.label),
                                  selected: state.filter.platforms.contains(platform),
                                  onSelected: (_) => ref.read(searchControllerProvider.notifier).togglePlatform(platform),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (state.lastSnapshot != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        '最近一次搜索：${state.lastSnapshot!.keyword}，共 ${state.lastSnapshot!.total} 条结果',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('快捷关键词', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final keyword in ['蓝牙耳机', '宠物饮水机', '手机支架', '充电器'])
                  ActionChip(
                    label: Text(keyword),
                    onPressed: () {
                      _controller.text = keyword;
                      ref.read(searchControllerProvider.notifier).updateQuery(keyword);
                      ref.read(searchControllerProvider.notifier).search(keyword);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            recent.when(
              data: (items) => items.isEmpty
                  ? const SizedBox.shrink()
                  : Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final item in items)
                          InputChip(
                            label: Text(item),
                            onPressed: () {
                              _controller.text = item;
                              ref.read(searchControllerProvider.notifier).updateQuery(item);
                              ref.read(searchControllerProvider.notifier).search(item);
                            },
                          ),
                      ],
                    ),
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
            if (state.error != null) ...[
              const SizedBox(height: 16),
              Text(state.error!, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.danger)),
            ],
            const SizedBox(height: 16),
            if (state.isLoading)
              ...List.generate(
                6,
                (index) => const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: SearchSkeletonCard(),
                ),
              )
            else if (state.results.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      const Icon(Icons.travel_explore_rounded, size: 44),
                      const SizedBox(height: 12),
                      Text('输入关键词后开始多平台搜索', style: Theme.of(context).textTheme.titleMedium),
                    ],
                  ),
                ),
              )
            else
              ...state.results.map(
                (product) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ProductCard(
                    product: product,
                    onTap: () => context.push('${AppRoutes.product}/${product.id}'),
                    onFavorite: () async {
                      await ref.read(favoritesControllerProvider.notifier).toggleProduct(product);
                      showAppFeedback(context, message: product.isFavorite ? '已取消收藏' : '收藏成功', isSuccess: true);
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ImageSearchPage extends ConsumerWidget {
  const ImageSearchPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(imageSearchControllerProvider);
    return AppShellScaffold(
      title: '图片搜同款',
      subtitle: '拍照、相册、截图导入与 OCR 搜索',
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('导入方式', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => ref.read(imageSearchControllerProvider.notifier).loadFromCamera(),
                          icon: const Icon(Icons.photo_camera_rounded),
                          label: const Text('拍照'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => ref.read(imageSearchControllerProvider.notifier).loadFromGallery(),
                          icon: const Icon(Icons.photo_library_rounded),
                          label: const Text('相册'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => ref.read(imageSearchControllerProvider.notifier).loadFromScreenshot(),
                          icon: const Icon(Icons.screenshot_monitor_rounded),
                          label: const Text('截图导入'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (state.file != null) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.file(
                state.file!,
                height: 220,
                fit: BoxFit.cover,
              ),
            ),
          ],
          if (state.isLoading) ...[
            const SizedBox(height: 20),
            const LinearProgressIndicator(),
          ],
          if (state.extractedText.isNotEmpty) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('OCR 识别结果', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 10),
                    Text(state.extractedText),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final keyword in state.keywords)
                          Chip(
                            label: Text(keyword),
                            avatar: const Icon(Icons.auto_awesome_rounded, size: 18),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (state.results.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('自动搜索结果', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            ...state.results.map(
              (product) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ProductCard(
                  product: product,
                  onTap: () => context.push('${AppRoutes.product}/${product.id}'),
                  onFavorite: () async {
                    await ref.read(favoritesControllerProvider.notifier).toggleProduct(product);
                    if (context.mounted) {
                      showAppFeedback(context, message: '收藏成功', isSuccess: true);
                    }
                  },
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class LinkParserPage extends ConsumerStatefulWidget {
  const LinkParserPage({super.key});

  @override
  ConsumerState<LinkParserPage> createState() => _LinkParserPageState();
}

class _LinkParserPageState extends ConsumerState<LinkParserPage> {
  final _controller = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final parseState = ref.watch(linkParseControllerProvider);
    return AppShellScaffold(
      title: '链接解析',
      subtitle: '淘宝 / 拼多多 / 京东 / 1688 / Temu / AliExpress',
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          TextField(
            controller: _controller,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: '粘贴商品链接进行解析',
              prefixIcon: Icon(Icons.link_rounded),
            ),
          ),
          const SizedBox(height: 16),
          AnimatedActionButton(
            label: '开始解析',
            icon: Icons.data_object_rounded,
            isLoading: parseState.isLoading,
            onPressed: () => ref.read(linkParseControllerProvider.notifier).parse(_controller.text.trim()),
          ),
          const SizedBox(height: 16),
          parseState.when(
            data: (result) {
              if (result == null) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Text(
                      '当前支持解析已接入平台结构化链接，未识别到可用平台信息时会返回空结果。',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                );
              }
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(result.platform.label, style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 10),
                      SelectableText(result.link),
                      if (result.title != null) ...[
                        const SizedBox(height: 12),
                        Text(result.title!, style: Theme.of(context).textTheme.titleMedium),
                      ],
                      if (result.price != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          AppFormatters.currency(result.price!),
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: AppColors.primary),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.only(top: 24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, __) => Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text('解析失败，请检查链接格式后重试', style: Theme.of(context).textTheme.bodyLarge),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class FavoritesPage extends ConsumerStatefulWidget {
  const FavoritesPage({super.key});

  @override
  ConsumerState<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends ConsumerState<FavoritesPage> {
  final Set<String> _selectedIds = {};

  @override
  Widget build(BuildContext context) {
    final favoritesState = ref.watch(favoritesControllerProvider);
    return AppShellScaffold(
      title: '收藏夹',
      subtitle: '商品收藏、关键词收藏、链接收藏',
      actions: [
        IconButton(
          onPressed: () async {
            final refreshed = await ref.read(favoritesControllerProvider.notifier).refreshFavorites();
            if (context.mounted) {
              showAppFeedback(context, message: '已刷新 ${refreshed.length} 个商品', isSuccess: true);
            }
          },
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
      body: RefreshIndicator(
        onRefresh: () => ref.read(favoritesControllerProvider.notifier).reload(),
        child: favoritesState.when(
          data: (items) => ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _selectedIds.isEmpty
                          ? null
                          : () async {
                              await ref.read(favoritesControllerProvider.notifier).deleteSelected(_selectedIds.toList());
                              _selectedIds.clear();
                              if (context.mounted) {
                                showAppFeedback(context, message: '批量删除完成', isSuccess: true);
                              }
                            },
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: Text('批量删除 (${_selectedIds.length})'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () async {
                        await _showAddFavoriteDialog(context, ref);
                      },
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('新增收藏'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (items.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Text('暂无收藏内容，先去搜索并加入收藏。', style: Theme.of(context).textTheme.bodyLarge),
                  ),
                )
              else
                ...items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Card(
                      child: CheckboxListTile(
                        value: _selectedIds.contains(item.id),
                        onChanged: (_) {
                          setState(() {
                            _selectedIds.contains(item.id) ? _selectedIds.remove(item.id) : _selectedIds.add(item.id);
                          });
                        },
                        title: Text(item.label),
                        subtitle: Text('${item.type.label} · ${item.category} · ${AppFormatters.dateTime(item.createdAt)}'),
                        secondary: CircleAvatar(
                          child: Icon(
                            item.type == FavoriteType.product
                                ? Icons.inventory_2_rounded
                                : item.type == FavoriteType.keyword
                                    ? Icons.tag_rounded
                                    : Icons.link_rounded,
                          ),
                        ),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => ListView(
            children: const [
              SizedBox(height: 200),
              Center(child: Text('收藏夹加载失败')),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAddFavoriteDialog(BuildContext context, WidgetRef ref) async {
    final textController = TextEditingController();
    FavoriteType type = FavoriteType.keyword;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setLocalState) {
            return AlertDialog(
              title: const Text('新增收藏'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<FavoriteType>(
                    value: type,
                    items: FavoriteType.values
                        .map((item) => DropdownMenuItem(value: item, child: Text(item.label)))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setLocalState(() => type = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: textController,
                    decoration: InputDecoration(
                      hintText: type == FavoriteType.link ? '输入链接' : '输入内容',
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('取消')),
                FilledButton(
                  onPressed: () async {
                    final value = textController.text.trim();
                    if (value.isEmpty) {
                      return;
                    }
                    if (type == FavoriteType.keyword) {
                      await ref.read(favoritesControllerProvider.notifier).addKeyword(value);
                    } else {
                      await ref.read(favoritesControllerProvider.notifier).addLink(value);
                    }
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                    if (context.mounted) {
                      showAppFeedback(context, message: '收藏成功', isSuccess: true);
                    }
                  },
                  child: const Text('保存'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class AnalysisCenterPage extends ConsumerWidget {
  const AnalysisCenterPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoritesState = ref.watch(favoritesControllerProvider);
    return AppShellScaffold(
      title: '数据分析中心',
      subtitle: '价格分析、趋势图表与采购建议',
      body: favoritesState.when(
        data: (items) {
          final products = items.map((item) => item.product).whereType<Product>().toList();
          if (products.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Text('先将商品加入收藏，再查看分析中心。', style: Theme.of(context).textTheme.bodyLarge),
                  ),
                ),
              ],
            );
          }

          final prices = products.map((item) => item.price).toList();
          final currentAvg = prices.reduce((a, b) => a + b) / prices.length;
          final currentMin = prices.reduce(min);
          final currentMax = prices.reduce(max);
          final grouped = <Marketplace, int>{};
          for (final product in products) {
            grouped.update(product.platform, (value) => value + 1, ifAbsent: () => 1);
          }

          final sections = grouped.entries.map((entry) {
            final ratio = entry.value / products.length;
            final colors = {
              Marketplace.taobao: AppColors.primary,
              Marketplace.pinduoduo: AppColors.success,
              Marketplace.jd: AppColors.warning,
              Marketplace.alibaba1688: AppColors.secondary,
              Marketplace.temu: const Color(0xFF8B5CF6),
              Marketplace.aliExpress: const Color(0xFFF97316),
            };
            return PieChartSectionData(
              value: entry.value.toDouble(),
              radius: 58,
              color: colors[entry.key],
              title: '${entry.key.label}\n${AppFormatters.percentage(ratio)}',
              titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white),
            );
          }).toList();

          final focusProduct = products.first;
          final focusHistory = ref.watch(priceHistoryProvider(focusProduct.id));

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              SizedBox(
                height: 148,
                child: Row(
                  children: [
                    Expanded(
                      child: SummaryMetricCard(
                        label: '当前均价',
                        value: AppFormatters.currency(currentAvg),
                        icon: Icons.analytics_rounded,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SummaryMetricCard(
                        label: '历史最低价',
                        value: AppFormatters.currency(currentMin),
                        icon: Icons.south_rounded,
                        tint: AppColors.success,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SummaryMetricCard(
                        label: '历史最高价',
                        value: AppFormatters.currency(currentMax),
                        icon: Icons.north_rounded,
                        tint: AppColors.danger,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text('平台分布', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              CategoryRingChart(sections: sections),
              const SizedBox(height: 16),
              Text('重点商品走势', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              focusHistory.when(
                data: (history) => history.isEmpty
                    ? Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Text('暂无足够历史数据', style: Theme.of(context).textTheme.bodyLarge),
                        ),
                      )
                    : PriceHistoryChart(history: history),
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, __) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Text('走势图加载失败', style: Theme.of(context).textTheme.bodyLarge),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('采购建议', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              ...products.take(4).map(
                (product) => Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    title: Text(product.title),
                    subtitle: Text('${product.platform.label} · 当前 ${AppFormatters.currency(product.price)}'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('${AppRoutes.product}/${product.id}'),
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('分析中心加载失败')),
      ),
    );
  }
}

class ProfitCalculatorPage extends ConsumerStatefulWidget {
  const ProfitCalculatorPage({super.key});

  @override
  ConsumerState<ProfitCalculatorPage> createState() => _ProfitCalculatorPageState();
}

class _ProfitCalculatorPageState extends ConsumerState<ProfitCalculatorPage> {
  late final List<TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    final input = ref.read(profitCalculatorProvider);
    _controllers = [
      TextEditingController(text: input.purchaseCost.toString()),
      TextEditingController(text: input.shippingCost.toString()),
      TextEditingController(text: input.platformFeeRate.toString()),
      TextEditingController(text: input.marketingCost.toString()),
      TextEditingController(text: input.expectedSalePrice.toString()),
    ];
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(profitResultProvider);
    return AppShellScaffold(
      title: '利润计算器',
      subtitle: '采购价、运费、平台抽成、营销费用、预计售价',
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                children: [
                  _InputField(
                    controller: _controllers[0],
                    label: '采购价',
                    onChanged: (value) => ref.read(profitCalculatorProvider.notifier).update(
                          purchaseCost: double.tryParse(value) ?? 0,
                        ),
                  ),
                  const SizedBox(height: 12),
                  _InputField(
                    controller: _controllers[1],
                    label: '运费',
                    onChanged: (value) => ref.read(profitCalculatorProvider.notifier).update(
                          shippingCost: double.tryParse(value) ?? 0,
                        ),
                  ),
                  const SizedBox(height: 12),
                  _InputField(
                    controller: _controllers[2],
                    label: '平台抽成比例',
                    hintText: '例如 0.12 表示 12%',
                    onChanged: (value) => ref.read(profitCalculatorProvider.notifier).update(
                          platformFeeRate: double.tryParse(value) ?? 0,
                        ),
                  ),
                  const SizedBox(height: 12),
                  _InputField(
                    controller: _controllers[3],
                    label: '营销费用',
                    onChanged: (value) => ref.read(profitCalculatorProvider.notifier).update(
                          marketingCost: double.tryParse(value) ?? 0,
                        ),
                  ),
                  const SizedBox(height: 12),
                  _InputField(
                    controller: _controllers[4],
                    label: '预计售价',
                    onChanged: (value) => ref.read(profitCalculatorProvider.notifier).update(
                          expectedSalePrice: double.tryParse(value) ?? 0,
                        ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 160,
            child: Row(
              children: [
                Expanded(
                  child: SummaryMetricCard(
                    label: '利润',
                    value: AppFormatters.currency(result.profit),
                    icon: Icons.savings_rounded,
                    tint: result.profit >= 0 ? AppColors.success : AppColors.danger,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SummaryMetricCard(
                    label: '利润率',
                    value: AppFormatters.percentage(result.margin),
                    icon: Icons.percent_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SummaryMetricCard(
                    label: '净收益',
                    value: AppFormatters.currency(result.netIncome),
                    icon: Icons.account_balance_wallet_rounded,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InputField extends StatelessWidget {
  const _InputField({
    required this.controller,
    required this.label,
    required this.onChanged,
    this.hintText,
  });

  final TextEditingController controller;
  final String label;
  final String? hintText;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: onChanged,
      decoration: InputDecoration(labelText: label, hintText: hintText),
    );
  }
}

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsState = ref.watch(settingsControllerProvider);
    return AppShellScaffold(
      title: '系统设置',
      subtitle: '主题模式、通知设置、数据库备份与语言设置',
      body: settingsState.when(
        data: (settings) => ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    value: settings.useDarkMode,
                    title: const Text('深色模式'),
                    subtitle: const Text('支持深色 / 浅色主题切换'),
                    onChanged: (value) => ref.read(settingsControllerProvider.notifier).updateTheme(value),
                  ),
                  SwitchListTile(
                    value: settings.enableNotifications,
                    title: const Text('通知设置'),
                    subtitle: const Text('价格变化时本地通知提醒'),
                    onChanged: (value) => ref.read(settingsControllerProvider.notifier).updateNotifications(value),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('语言设置', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final language in LanguageOption.values)
                          ChoiceChip(
                            label: Text(language.label),
                            selected: settings.language == language,
                            onSelected: (_) => ref.read(settingsControllerProvider.notifier).updateLanguage(language),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text('价格监控时间', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final schedule in MonitorSchedule.values)
                          FilterChip(
                            label: Text(schedule.label),
                            selected: settings.monitorSchedules.contains(schedule),
                            onSelected: (_) => ref.read(settingsControllerProvider.notifier).toggleSchedule(schedule),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('数据管理', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final file = await ref.read(backupServiceProvider).exportBackup();
                        if (context.mounted) {
                          showAppFeedback(context, message: '数据库备份成功：$file', isSuccess: true);
                        }
                      },
                      icon: const Icon(Icons.backup_rounded),
                      label: const Text('数据库备份'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final restored = await ref.read(backupServiceProvider).restoreBackup();
                        if (context.mounted) {
                          showAppFeedback(context, message: restored ? '数据库恢复成功' : '未选择备份文件', isSuccess: restored);
                        }
                      },
                      icon: const Icon(Icons.restore_page_rounded),
                      label: const Text('数据库恢复'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await ref.read(databaseServiceProvider).clearCache();
                        if (context.mounted) {
                          showAppFeedback(context, message: '缓存清理完成', isSuccess: true);
                        }
                      },
                      icon: const Icon(Icons.cleaning_services_rounded),
                      label: const Text('缓存清理'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('设置加载失败')),
      ),
    );
  }
}

class ProductDetailPage extends ConsumerWidget {
  const ProductDetailPage({
    super.key,
    required this.productId,
  });

  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productState = ref.watch(productDetailProvider(productId));
    final historyState = ref.watch(priceHistoryProvider(productId));
    final analysisState = ref.watch(analysisProvider(productId));

    return AppShellScaffold(
      title: '商品详情',
      subtitle: '历史价格、价格分析与导出',
      body: productState.when(
        data: (product) {
          if (product == null) {
            return const Center(child: Text('未找到商品数据'));
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Hero(
                        tag: product.id,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.network(product.imageUrl, height: 220, width: double.infinity, fit: BoxFit.cover),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(product.title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Chip(label: Text(product.platform.label)),
                          Chip(label: Text('当前 ${AppFormatters.currency(product.price)}')),
                          if (product.lowestPrice != null) Chip(label: Text('最低 ${AppFormatters.currency(product.lowestPrice!)}')),
                          if (product.highestPrice != null) Chip(label: Text('最高 ${AppFormatters.currency(product.highestPrice!)}')),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SelectableText(product.productUrl),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 150,
                child: Row(
                  children: [
                    Expanded(
                      child: SummaryMetricCard(
                        label: '当前价格',
                        value: AppFormatters.currency(product.price),
                        icon: Icons.sell_rounded,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SummaryMetricCard(
                        label: '历史最低价',
                        value: AppFormatters.currency(product.lowestPrice ?? product.price),
                        icon: Icons.south_rounded,
                        tint: AppColors.success,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SummaryMetricCard(
                        label: '历史最高价',
                        value: AppFormatters.currency(product.highestPrice ?? product.price),
                        icon: Icons.north_rounded,
                        tint: AppColors.danger,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              historyState.when(
                data: (history) => history.isEmpty
                    ? Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Text('暂无历史价格数据', style: Theme.of(context).textTheme.bodyLarge),
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('价格走势', style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 12),
                          PriceHistoryChart(history: history),
                        ],
                      ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => const SizedBox.shrink(),
              ),
              const SizedBox(height: 16),
              analysisState.when(
                data: (analysis) {
                  if (analysis == null) {
                    return const SizedBox.shrink();
                  }
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('价格分析', style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              _MetricTag(label: '7天均价', value: AppFormatters.currency(analysis.avg7)),
                              _MetricTag(label: '30天均价', value: AppFormatters.currency(analysis.avg30)),
                              _MetricTag(label: '90天均价', value: AppFormatters.currency(analysis.avg90)),
                              _MetricTag(label: '波动率', value: AppFormatters.percentage(analysis.volatility)),
                              _MetricTag(label: '涨跌幅', value: AppFormatters.percentage(analysis.changeRate)),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(analysis.suggestion, style: Theme.of(context).textTheme.bodyLarge),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final history = await ref.read(productRepositoryProvider).priceHistory(product.id);
                        final file = await ref.read(exportRepositoryProvider).exportPriceHistory(history);
                        if (context.mounted) {
                          showAppFeedback(context, message: '价格记录已导出：$file', isSuccess: true);
                        }
                      },
                      icon: const Icon(Icons.file_download_rounded),
                      label: const Text('导出价格记录'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () async {
                        final analysis = await ref.read(productRepositoryProvider).analysisSummary(product.id);
                        if (analysis == null) {
                          return;
                        }
                        final file = await ref.read(exportRepositoryProvider).exportAnalysisReport(product, analysis);
                        if (context.mounted) {
                          showAppFeedback(context, message: '分析报告已导出：$file', isSuccess: true);
                        }
                      },
                      icon: const Icon(Icons.description_rounded),
                      label: const Text('导出分析报告'),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('商品详情加载失败')),
      ),
    );
  }
}

class _MetricTag extends StatelessWidget {
  const _MetricTag({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.55),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text('$label  $value'),
    );
  }
}
