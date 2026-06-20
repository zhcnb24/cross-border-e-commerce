# 千秋电商服务

QianQiu E-Commerce Service，面向跨境电商卖家的智能采购助手。

## 当前阶段

- 首页
- 多平台搜索比价
- 图片搜同款
- 链接解析
- 收藏夹
- 历史价格记录
- 数据分析中心
- 利润计算器
- 本地数据库
- WorkManager 价格监控
- 导出与备份恢复

## 技术栈

- Flutter
- Dart
- Material 3
- Riverpod
- SQLite
- WorkManager
- OCR
- MVVM
- Repository Pattern

## Android 构建

```bash
flutter pub get
flutter build apk --release
```

## GitHub Actions 自动发布

- 推送到 `main`：自动构建 Release APK 并上传到 Actions Artifacts
- 推送标签 `v*`：自动构建 Release APK 并发布到 GitHub Releases

## 注意

- 当前仓库已包含完整工程代码
- 如需替换正式应用图标，请将最终图标文件提交到仓库后再更新 Android 图标资源
