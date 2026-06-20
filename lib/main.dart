import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/app_core.dart';

void main() {
  FlutterError.onError = (details) {
    AppLogger.error('Flutter framework error', details.exception, details.stack ?? StackTrace.current);
  };

  runZonedGuarded(
    () {
      WidgetsFlutterBinding.ensureInitialized();
      runApp(const ProviderScope(child: QianQiuApp()));
    },
    (error, stackTrace) => AppLogger.error('Uncaught zone error', error, stackTrace),
  );
}
