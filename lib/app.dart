import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers/app_providers.dart';
import 'routes/app_router.dart';
import 'theme/app_theme.dart';

class QianQiuApp extends ConsumerStatefulWidget {
  const QianQiuApp({super.key});

  @override
  ConsumerState<QianQiuApp> createState() => _QianQiuAppState();
}

class _QianQiuAppState extends ConsumerState<QianQiuApp> {
  late final _router = AppRouter.create();

  @override
  Widget build(BuildContext context) {
    final bootstrap = ref.watch(appBootstrapProvider);
    final settings = ref.watch(settingsControllerProvider).valueOrNull;

    return MaterialApp.router(
      title: '千秋电商服务',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings?.useDarkMode == true ? ThemeMode.dark : ThemeMode.light,
      routerConfig: _router,
      builder: (context, child) {
        return Stack(
          children: [
            if (child != null) child,
            bootstrap.when(
              data: (_) => const SizedBox.shrink(),
              loading: () => const _BootstrapOverlay(),
              error: (_, __) => const SizedBox.shrink(),
            ),
          ],
        );
      },
    );
  }
}

class _BootstrapOverlay extends StatelessWidget {
  const _BootstrapOverlay();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ColoredBox(
        color: Colors.black.withOpacity(0.08),
        child: const Center(child: CircularProgressIndicator()),
      ),
    );
  }
}
