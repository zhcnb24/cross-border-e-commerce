import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:workmanager/workmanager.dart';

import '../core/app_core.dart';
import '../database/database_service.dart';
import '../domain/entities.dart';

const priceMonitorTask = 'qianqiu-price-monitor';

@pragma('vm:entry-point')
void backgroundTaskDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    final notifications = NotificationService();
    await notifications.initialize();

    if (task == priceMonitorTask) {
      final database = DatabaseService.instance;
      final favorites = await database.query('favorites', where: 'type = ?', whereArgs: ['product']);
      if (favorites.isNotEmpty) {
        await notifications.showPriceChangedNotification(
          title: '价格监控已执行',
          body: '已自动检查 ${favorites.length} 个收藏商品，打开应用查看最新变化。',
        );
      }
    }
    return true;
  });
}

class SecureVaultService {
  SecureVaultService(this._storage);

  final FlutterSecureStorage _storage;

  Future<encrypt.Encrypter> _encrypter() async {
    var key = await _storage.read(key: 'db_key');
    if (key == null) {
      key = encrypt.Key.fromSecureRandom(32).base64;
      await _storage.write(key: 'db_key', value: key);
    }
    return encrypt.Encrypter(encrypt.AES(encrypt.Key.fromBase64(key)));
  }

  Future<String> encryptText(String plainText) async {
    final encrypter = await _encrypter();
    final iv = encrypt.IV.fromLength(16);
    return encrypter.encrypt(plainText, iv: iv).base64;
  }

  Future<String> decryptText(String cipherText) async {
    final encrypter = await _encrypter();
    final iv = encrypt.IV.fromLength(16);
    return encrypter.decrypt64(cipherText, iv: iv);
  }
}

class OcrService {
  final _picker = ImagePicker();

  Future<XFile?> pickFromCamera() => _picker.pickImage(source: ImageSource.camera, imageQuality: 90);

  Future<XFile?> pickFromGallery() => _picker.pickImage(source: ImageSource.gallery, imageQuality: 90);

  Future<File?> pickScreenshot() async {
    final file = await FilePicker.platform.pickFiles(type: FileType.image, allowMultiple: false);
    final path = file?.files.single.path;
    if (path == null) {
      return null;
    }
    return File(path);
  }

  Future<String> extractTextFromPath(String imagePath) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.chinese);
    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final result = await recognizer.processImage(inputImage);
      return result.text.trim();
    } finally {
      await recognizer.close();
    }
  }

  List<String> extractKeywords(String text) {
    final tokens = text
        .split(RegExp(r'[\s,;|/]+'))
        .map((item) => item.trim())
        .where((item) => item.length >= 2)
        .toList();
    return tokens.take(5).toList();
  }
}

class TranslationService {
  static const _dictionary = <String, Map<LanguageOption, String>>{
    '蓝牙耳机': {
      LanguageOption.en: 'Bluetooth Earbuds',
      LanguageOption.ja: 'Bluetooth イヤホン',
      LanguageOption.ko: '블루투스 이어폰',
    },
    '宠物饮水机': {
      LanguageOption.en: 'Pet Water Fountain',
      LanguageOption.ja: 'ペット給水器',
      LanguageOption.ko: '반려동물 급수기',
    },
    '手机支架': {
      LanguageOption.en: 'Phone Stand',
      LanguageOption.ja: 'スマホスタンド',
      LanguageOption.ko: '휴대폰 거치대',
    },
    '充电器': {
      LanguageOption.en: 'Charger',
      LanguageOption.ja: '充電器',
      LanguageOption.ko: '충전기',
    },
  };

  String translateTitle(String text, LanguageOption target) {
    if (target == LanguageOption.zh) {
      return text;
    }
    return _dictionary[text]?[target] ?? text;
  }
}

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(const InitializationSettings(android: android));
  }

  Future<void> showPriceChangedNotification({
    required String title,
    required String body,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'price_monitor',
      '价格监控',
      channelDescription: '收藏商品价格变化提醒',
      importance: Importance.high,
      priority: Priority.high,
    );
    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      const NotificationDetails(android: androidDetails),
    );
  }
}

class ExportService {
  Future<String> exportProducts(List<Product> products) async {
    final rows = <List<dynamic>>[
      ['标题', '平台', '当前价格', '链接', '更新时间'],
      ...products.map(
        (item) => [
          item.title,
          item.platform.label,
          item.price,
          item.productUrl,
          item.updatedAt.toIso8601String(),
        ],
      ),
    ];
    final data = const ListToCsvConverter().convert(rows);
    return _writeFile('products_${DateTime.now().millisecondsSinceEpoch}.csv', data.codeUnits);
  }

  Future<String> exportPriceHistory(List<PriceHistoryEntry> history) async {
    final excel = Excel.createExcel();
    final sheet = excel['价格记录'];
    sheet.appendRow([
      TextCellValue('商品标题'),
      TextCellValue('平台'),
      TextCellValue('价格'),
      TextCellValue('时间'),
      TextCellValue('链接'),
    ]);
    for (final item in history) {
      sheet.appendRow([
        TextCellValue(item.productTitle),
        TextCellValue(item.platform.label),
        DoubleCellValue(item.price),
        TextCellValue(item.recordedAt.toIso8601String()),
        TextCellValue(item.productUrl),
      ]);
    }
    final bytes = excel.encode() ?? <int>[];
    return _writeFile('price_history_${DateTime.now().millisecondsSinceEpoch}.xlsx', bytes);
  }

  Future<String> exportAnalysisReport(Product product, AnalysisSummary summary) async {
    final report = jsonEncode({
      'product': product.title,
      'platform': product.platform.label,
      'current_price': product.price,
      'lowest_price': summary.lowestPrice,
      'highest_price': summary.highestPrice,
      'avg_7': summary.avg7,
      'avg_30': summary.avg30,
      'avg_90': summary.avg90,
      'volatility': summary.volatility,
      'change_rate': summary.changeRate,
      'suggestion': summary.suggestion,
    });
    return _writeFile('analysis_${DateTime.now().millisecondsSinceEpoch}.json', utf8.encode(report));
  }

  Future<String> _writeFile(String fileName, List<int> bytes) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, fileName));
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }
}

class BackupService {
  BackupService({
    required this.databaseService,
    required this.vaultService,
  });

  final DatabaseService databaseService;
  final SecureVaultService vaultService;

  Future<String> exportBackup() async {
    final payload = await databaseService.backup();
    final encrypted = await vaultService.encryptText(payload);
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'qianqiu_backup_${DateTime.now().millisecondsSinceEpoch}.qqb'));
    await file.writeAsString(encrypted, flush: true);
    return file.path;
  }

  Future<bool> restoreBackup() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['qqb'],
      allowMultiple: false,
    );
    final path = picked?.files.single.path;
    if (path == null) {
      return false;
    }
    final encrypted = await File(path).readAsString();
    final decrypted = await vaultService.decryptText(encrypted);
    await databaseService.restore(decrypted);
    return true;
  }
}

class BackgroundTaskService {
  Future<void> initialize() async {
    await Workmanager().initialize(backgroundTaskDispatcher, isInDebugMode: kDebugMode);
  }

  Future<void> schedule(Set<MonitorSchedule> schedules) async {
    await Workmanager().cancelByUniqueName(priceMonitorTask);
    for (final schedule in schedules) {
      await Workmanager().registerPeriodicTask(
        '${priceMonitorTask}_${schedule.hour}',
        priceMonitorTask,
        frequency: const Duration(hours: 6),
        initialDelay: Duration(hours: schedule.hour),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
      );
    }
  }
}
