# Komga 阅读

在 Android、Windows 和 macOS 上读 EPUB 和漫画。连接自己的 Komga 服务器，可以浏览书库、下载图书并同步阅读进度。在电脑上，也可以直接打开本地文件。

**[下载最新版本](https://github.com/originalMemory/komga-reader/releases/latest)**　·　[macOS 安装与首次打开](#macos-安装与首次打开)　·　[Windows 本地阅读](#windows-本地阅读)

Android 下载页若提供两种 APK，大多数手机选体积较小的 **arm64**。不确定设备架构，或使用 32 位 ARM、x86_64 设备时，选 **universal** 通用包。

![Android 上的继续阅读、EPUB 文字提取排版和漫画翻页界面](docs/screenshots/android-reading.webp)

> 图中使用虚构的「岛屿书房」书库、示例图书和阅读记录。手机截图来自 Android 模拟器，使用四时主题。桌面截图来自 Windows，使用山水主题。点击图片可查看大图。

## 从书库打开第一本书

1. **登录 Komga**　填入设备能访问的服务器地址、邮箱和密码。手机连接家中电脑上的 Komga 时，请使用电脑的局域网地址或域名，手机上的 `localhost` 指向手机自己。
2. **选书**　在「书库」切换系列、图书、收藏或阅读列表。点右上角的放大镜搜索，或在「图书」里用「筛选」缩小范围。
3. **开始阅读**　点封面进入详情，选择阅读模式后点阅读按钮。下次从「推荐 → 继续阅读」找回这本书。想离线读，先点详情页的下载图标，完成后从「足迹 → 本地图书」打开。

![Android 书库中的图书和筛选入口、《海边的信》详情页、轻点正文后展开的阅读菜单](docs/screenshots/android-library.webp)

### 让书页适合你的屏幕

| 想做什么 | 从哪里操作 |
| --- | --- |
| 自己调字号、行距和页边距 | 在 EPUB 详情页选「文字提取」，进入正文后轻点屏幕中央，打开「设置 → 排版」。 |
| 保留原书的字体和图文布局 | 在详情页选「原生网页」。要让这本书恢复使用默认模式，选「跟随全局」。 |
| 跳到某一章或查找一句话 | 轻点正文中央，在阅读菜单里选「目录」或「搜索」。 |
| 从右向左翻漫画，或上下滚动看条漫 | 轻点画面，打开「设置 → 阅读方向」，选择「从右到左」或「连续滚动」。翻页模式还可切换单页和双页。 |

## 回顾阅读与整理摘录

![Android 足迹页的七天阅读趋势、跨书摘录和设置页的八种主题](docs/screenshots/android-journal.webp)

- **回顾阅读**　在「足迹」查看最近七天的时长和趋势。点「阅读日历」回看某一天，或打开「年度阅读报告」看全年统计。
- **整理摘录**　在 EPUB 中选中文字并划线。到「足迹 → 阅读摘录」跨书搜索书签和划线，点一条回到原文，或点「多选」导出按书分组的 Markdown。
- **更换主题**　在「设置 → 外观与阅读」选择八种主题之一。明暗模式可以单独切换，也能跟随系统。
- **换设备**　Komga 同步阅读进度。要带走本机的阅读记录、书签、划线和偏好，在「设置 → 数据备份」导出备份，到另一台设备导入。下载的图书需另行保存或重新下载。

## Windows 本地阅读

下载并完整解压 Windows x64 ZIP，运行 `komga.exe`。请将 DLL 和 `data` 目录保留在程序旁边。

**没有 Komga 服务器也能读。** 在登录页点「打开本地图书」，选择 EPUB、CBZ 或含图片的 ZIP。已登录时从「设置 → 本地阅读」打开。直接打开的文件不会加入服务器书库，也不保存书签或划线。需要续读时，开启「记住本地文件阅读进度」，下次从「最近打开」进入。

![Windows 打开本地 EPUB《海边的信》后的山水主题双栏阅读效果](docs/screenshots/windows-reader.webp)

**连接书库后**，按 `Ctrl + K` 搜索图书，按 `Ctrl + 1` 到 `Ctrl + 4` 依次切换推荐、书库、足迹和设置。想边读边找书，可在「设置 → 外观与阅读 → 阅读窗口」选择「独立窗口（实验性）」。

![Windows 宽屏推荐页，左侧是搜索和导航，右侧按继续阅读、导航和最近发布的图书分组](docs/screenshots/windows-home.webp)

## macOS 安装与首次打开

支持 macOS 12 及以上的 Apple 芯片和 Intel Mac。发行包使用自签名证书，未经 Apple 公证，首次打开时系统可能提示无法验证开发者。通常无需打开终端或运行 `sudo`。

1. 从 [GitHub Releases](https://github.com/originalMemory/komga-reader/releases) 下载 macOS ZIP，核对同名 `.sha256` 文件中的校验值。
2. 解压后将 `Komga Reader.app` 拖到“应用程序”，双击打开。
3. 如果系统提示无法验证开发者或无法检查 App 是否包含恶意软件，请先关闭提示。确认来源可信、校验值一致后，在以下位置找到 Komga Reader，点“仍要打开”，再按提示确认。
   - macOS 13 及以上：系统设置 → 隐私与安全性 → 安全性。
   - macOS 12：系统偏好设置 → 安全性与隐私 → 通用。

“仍要打开”通常只在尝试打开后的一小时内出现。如果系统提示应用已损坏或会损坏电脑，请停止安装并重新核对下载来源。详见 [Apple 官方说明](https://support.apple.com/zh-cn/102445)。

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

EPUB 网页阅读器的构建产物已包含在 `assets/index.html`。修改 [epub-renderer](epub-renderer)
后，在该目录依次运行 `npm ci` 和 `npm run build`，再重新构建应用。

## 许可证

Komga 阅读公开版采用 [MIT 许可证](https://github.com/originalMemory/komga-reader/blob/main/LICENSE)。以下第三方组件保留各自的许可证。

- [EPUB Renderer](epub-renderer/LICENSE)
- [dart-epubz](plugins/dart-epubz/LICENSE)
- [flutter_custom_calendar](plugins/flutter_custom_calendar/LICENSE)
