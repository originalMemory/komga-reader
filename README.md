# Komga 阅读

用 Flutter 开发的 Komga 客户端，支持 EPUB 和漫画阅读。

- 连接自己的 Komga 服务器，浏览书库、下载图书并同步阅读进度。
- EPUB 可选原生网页或文字提取排版，支持目录、书签、划线和全文搜索。
- 在足迹页查看阅读日历、摘录和年度报告，在设置页备份或恢复本地阅读数据。
- 桌面端可以直接打开本地 EPUB、CBZ 和 ZIP 文件。

## 开发

使用 [.fvmrc](.fvmrc) 指定的 Flutter SDK，在项目根目录运行以下命令。

~~~sh
flutter pub get
flutter analyze
flutter test
flutter run -t lib/main.dart
~~~

## 构建

Windows 需要 Visual Studio 的 C++ 桌面开发工作负载和 Git。运行
`flutter build windows --release` 后，在 `build/windows/x64/runner/Release/` 查看程序和依赖文件。

Android 开发调试使用 `flutter run`。项目未配置发行签名，分发 APK 前需要自行配置
[Android 应用签名](https://developer.android.com/studio/publish/app-signing)。

macOS 使用 Xcode 构建。调试可运行 `flutter run -d macos`。Release 使用固定的本地签名证书，
自行分发时请在 Runner 的 Release 配置中选择自己的签名身份。GitHub 提供的 macOS 包未经 Apple 公证。
登录 Cookie 使用 CryptoKit AES-GCM 加密，保存在应用沙盒的 Application Support/KomgaReader/Login/reader 下。
密钥与密文同目录，请勿共享整个目录。

EPUB 网页阅读器的构建产物已包含在 `assets/index.html`。修改 [epub-renderer](epub-renderer)
后，在该目录依次运行 `npm ci` 和 `npm run build`，再重新构建应用。

## 第三方组件

- [EPUB Renderer](epub-renderer/LICENSE)
- [dart-epubz](plugins/dart-epubz/LICENSE)
- [flutter_custom_calendar](plugins/flutter_custom_calendar/LICENSE)
