# EPUB 网页渲染器

本目录与 Flutter 阅读器在同一仓库维护。使用 Node.js 24，在此目录运行 `npm ci` 安装依赖，运行 `npm run build` 检查类型、构建单文件页面并自动复制到 [../assets/index.html](../assets/index.html)。提交时包含这个文件。`dist/` 仅用于本地预览。

## 与 Flutter 的交互

完整请求的 `theme` 表示界面主题（`jade`、`orrery`、`petal`），`dark` 表示夜间模式。具体色值由 [style.css](src/style.css) 独立维护。日夜采用不同的 CSS 变量，夜间色值按整页反色前的底稿设置。默认颜色使用低优先级选择器，保留书内自定义配色。

桌面端通过 `?desktop` 启用键鼠交互，完整渲染请求用 `book` 启用桌面和平板共用的书页样式， `columns` 决定一屏显示一栏还是两栏。双栏时 `columnGap` 指定中缝的像素宽度，外侧留白由 Flutter 控制。

桌面和移动端均只保留一个 WebView。收到 `load` 后，Flutter 等待 `window.renderPage(request)` 返回实际页码、总页数、当前页 UTF-16 长度 `length` 和书签状态 `saved`。页码从 0 开始，负数表示末页。同模式续读、重排和链接返回时，Flutter 用 `returnOffset` 传入原始章内文字偏移，并保留该偏移直到真正翻页。分页数变化时，先用 `previousTotal` 将原页中心按章内比例映射到当前屏数，再按可用的文字偏移定位。传 0 表示没有历史分页。同章翻页和截图预取只传 `page`，跨章和重排传完整请求。过期请求的结果会被丢弃，书签原文未找到时返回 `{link: "missing"}` 并保留原页。在章首或章末调用 `window.preloadChapter(path)` 只预取一章 HTML，不创建第二套 DOM。

`window.readerTap(x, y)` 使用视口坐标，优先处理链接。链接返回包含原始 `href`、脚注标识 `note` 和词条引用标识 `glossary` 的 JSON 字符串，已处理的划线返回空串，只有返回 `null` 时 Flutter 才继续判断翻页或打开阅读菜单。选区通过 `selection` 上报。

点按正文插图时，按当前章节的 DOM 顺序返回 `{images, initial}`。只收录参与排版的可见位图，包含其他分页上的插图。相同图片按元素分别计数，`initial` 从 0 开始。每项的 `src` 是 EPUB 包内路径，内嵌图片则用本次画廊内的内嵌图索引，显示时通过 `window.readerInlineImage(index)` 读取。缩略图链接到书内高清图片时附带 `original`，其他链接仍走原有跳转流程。

链接跳转时，`renderPage` 在替换章节前查找锚点，指向 `body` 的 ID 时打开章首。目标是注释或不存在时分别返回 `{link: "note"}` 或 `{link: "missing"}`，保留当前正文。普通翻页的 `offset` 是当前屏起始文字位置，跳到锚点、书签或搜索结果时优先使用目标文字在章节中的位置。后退和前进通过 `returnOffset` 定位，偏移为 0 时也按原文定位。连续插图可能共享偏移，查找时从换算后的页码出发。

加载新章节时，渲染器通过 `glossaries` 返回去重后的词条引用文件路径。两种模式共用 Flutter 的词条索引和图文资料卡，书内只需普通 XHTML 链接、定义列表和 EPUB 语义。

从目录启动时，`initialAnchor` 仅用于首屏定位。正文中的 `details` 在分页前全部展开，`summary` 作为静态标题显示。书签按原文定位，选区可以跨标题和正文连续复制、划线。只有资料卡保留补充资料的折叠交互。

正文搜索通过完整渲染请求的 `search` 传递 `content` 和 `locator`。网页复用书签匹配生成 DOM Range，按当前分栏定位并用 CSS 高亮选中的词句。搜索不写入书签。桌面网页取得焦点时将 Ctrl+F 或 ⌘F 转发为 `onKeyDown("Find")`，Alt+左右方向键和 ⌘+左右方括号分别转发为 `HistoryBack`、`HistoryForward`。

## 来源与许可

渲染器基于 Flafy 的 EPUB Renderer，原始版权声明和 MIT 许可见 [LICENSE](LICENSE)。并入阅读器前的开发历史保留在 [originalMemory/epub-renderer 的 0070176](https://github.com/originalMemory/epub-renderer/tree/00701761ce362234fd83ceb57b1603bebe34ffe1)。
