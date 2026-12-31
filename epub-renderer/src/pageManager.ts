import Page, { StyleProperties } from "./components/page";
import "./bookmark_decorator.js";

interface Bookmark {
  uuid: string;
  content: string;
  kind: string;
  locator: { start: number; prefix: string; suffix: string };
}

interface Turn {
  page: number;
}

interface Render extends Turn {
  previousTotal: number;
  book: boolean;
  columns: 1 | 2;
  columnGap?: number;
  path: string;
  anchor?: string;
  initialAnchor?: string;
  returnOffset?: number;
  notes: Bookmark[];
  target?: string;
  search?: Pick<Bookmark, "content" | "locator">;
  style: StyleProperties;
  dark: boolean;
  theme: string;
}

declare global {
  interface Window {
    installReaderSelection: (getMarks: () => Page["bookmarks"] | undefined, desktop: boolean) => void;
    createReaderBookmarks: (root: HTMLElement, pageWidth: () => number) => {
      selection(): Bookmark | null;
      highlightAt(selected: Range): string | undefined;
      tapHighlight(x: number, y: number): boolean;
      quick(boundary: boolean): Bookmark | null;
      rangeOf(mark: NonNullable<Render["search"]>): Range | undefined;
      set(marks: Bookmark[]): void;
      paint(page: number): boolean;
      dispose(): void;
    };
    previousImages: () => string[];
    quickBookmark: (boundary: boolean) => Bookmark | null;
    flutter_inappwebview: { callHandler: (event: string, ...args: unknown[]) => void };
    measurePageLengths: (root: HTMLElement, count: number, width: number, offsets: WeakMap<Node, number>) => number[];
    renderPage: (request: Turn | Render) => Promise<(ReturnType<Page["go"]> & { saved: boolean; glossaries?: string[] }) | { link: "note" | "missing" } | undefined>;
    preloadChapter: (path: string) => void;
    pauseMedia: () => void;
    readerTap: (x: number, y: number) => string | null;
    readerInlineImage: (index: number) => string | undefined;
  }
}

type Illustration = HTMLImageElement | SVGImageElement;

function visibleImage(image: Illustration) {
  // 其他分页也有布局尺寸，不能用当前视口判断是否收录。
  const rect = image.getBoundingClientRect();
  if (!rect.width || !rect.height || getComputedStyle(image).visibility !== "visible") return false;
  for (let el: Element | null = image; el; el = el.parentElement) {
    if (getComputedStyle(el).opacity === "0") return false;
  }
  return true;
}

function bookImage(src: string) {
  try {
    const url = new URL(src, document.baseURI);
    if (url.origin === location.origin && url.pathname.startsWith("/book/")) {
      const path = decodeURIComponent(url.pathname.slice(6));
      if (/\.(png|jpe?g|gif|webp|bmp|avif)$/i.test(path)) return path;
    }
  } catch {
    // 书内失效的地址不影响同章其他图片。
  }
  return undefined;
}

function gallery(page: Page, tapped: Illustration) {
  const images: { src: string | number; original?: string }[] = [];
  let initial = -1;
  page.inlineImages.length = 0;
  page.element.querySelectorAll<Illustration>("img, image").forEach(image => {
    if (image !== tapped && !visibleImage(image)) return;
    if (image instanceof HTMLImageElement && !image.naturalWidth) return;
    const source = image instanceof HTMLImageElement ? image.currentSrc || image.src : image.href.baseVal;
    const src = /^data:image\/(?!svg)/i.test(source) ? page.inlineImages.push(source) - 1 : bookImage(source);
    if (src === undefined) return;
    const href = image.closest("a[href]")?.getAttribute("href");
    const original = href ? bookImage(href) : undefined;
    if (image === tapped) initial = images.length;
    images.push({ src, original: original === src ? undefined : original });
  });
  return initial < 0 ? null : JSON.stringify({ images, initial });
}

export function startReader() {
  const send = (name: string, ...args: unknown[]) => window.flutter_inappwebview.callHandler(name, ...args);
  const glossref = 'a[epub\\:type~="glossref"], a[role="doc-glossref"]';
  let latest = 0;
  let current: Page | undefined;
  const desktop = new URLSearchParams(location.search).has("desktop");
  let playing: HTMLMediaElement | null = null;
  document.addEventListener("play", event => {
    if (playing === event.target) return;
    playing?.pause();
    playing = event.target as HTMLMediaElement;
    send("mediaPlaying", true);
  }, true);
  function pauseMedia() {
    if (!playing) return;
    playing.pause();
    playing = null;
    send("mediaPlaying", false);
  }
  window.pauseMedia = pauseMedia;
  document.addEventListener("pause", event => {
    if (event.target === playing) pauseMedia();
  }, true);
  window.installReaderSelection(() => current?.bookmarks, desktop);
  window.previousImages = () => Array.from(current!.illustrations).flatMap((image, index) => {
    const rect = image.getBoundingClientRect();
    return rect.width > 0 && rect.right <= 0 ? [`reader:image:${index}`] : [];
  });
  window.quickBookmark = boundary => current?.bookmarks.quick(boundary) ?? null;
  let preload: { path: string; html: Promise<string | undefined> } | undefined;
  async function readChapter(path: string) {
    const response = await fetch(path);
    if (!response.ok) throw new Error(`章节读取失败 (${response.status})`);
    const html = await response.text();
    if (!html.trim()) throw new Error("章节内容为空");
    return html;
  }
  window.preloadChapter = path => {
    if (preload?.path !== path) preload = { path, html: readChapter(path).catch(() => undefined) };
  };

  // 旋转时 WebView 的实际视口可能晚于 Flutter 布局更新。
  let measuredViewport = "";
  const viewport = () => `${innerWidth}x${innerHeight}`;
  window.addEventListener("resize", () => {
    if (measuredViewport && measuredViewport !== viewport()) send("resize");
  });

  window.renderPage = async request => {
    const id = ++latest;
    const page = request.page;
    window.getSelection()?.removeAllRanges();
    const active = () => latest === id;
    let result;
    let glossaries: string[] | undefined;
    if ("path" in request) {
      const { path, dark, style, notes } = request;
      document.documentElement.classList.toggle("book", request.book);
      document.documentElement.classList.toggle("dark", dark);
      document.documentElement.dataset.theme = request.theme;
      let chapter = current;
      if (!chapter || chapter.path !== path) {
        const cached = preload;
        preload = undefined;
        const html = (cached?.path === path ? await cached.html : undefined) ?? await readChapter(path);
        if (!active()) return;
        chapter = new Page(path, html);
        const refs = chapter.element.querySelectorAll(glossref);
        if (refs.length) glossaries = [...new Set(Array.from(refs, a => (a.getAttribute("href") ?? "").split("#")[0]))];
      }
      // 链接目标先在未挂载的章节里查找。注释和失效链接不替换当前页。
      const anchor = request.anchor === chapter.bodyId ? "" : request.anchor ?? request.initialAnchor;
      const image = anchor?.match(/^reader:image:(\d+)$/);
      const target = image ? chapter.illustrations.item(Number(image[1])) : anchor ? chapter.element.querySelector(`#${CSS.escape(anchor)}, a[name="${CSS.escape(anchor)}"]`) : null;
      if (request.anchor && anchor && !target) return { link: "missing" };
      if (request.anchor && target?.matches('[epub\\:type~="footnote"],[epub\\:type~="endnote"],[role="doc-footnote"],[role="doc-endnote"]')) {
        return { link: "note" };
      }
      const previous = (target || request.search || request.target) && chapter !== current ? current : undefined;
      if (chapter !== current) {
        pauseMedia();
        current?.bookmarks.dispose();
        current = undefined;
        history.replaceState(null, "", path);
        await chapter.prepare();
        if (!active()) return;
      }
      const mark = request.target ? notes.find(m => m.uuid === request.target) : undefined;
      measuredViewport = viewport();
      const location = request.search ?? mark;
      const match = location && chapter.bookmarks.rangeOf(location);
      result = (request.search || request.target) && !match ? { anchorMissing: true } : await chapter.show(
        page, request.previousTotal, match ?? target, style, request.columns,
        request.columnGap ?? 0, active, request.returnOffset,
      );
      if (!active() || !result) return;
      // 详情页首次选章时，隐藏锚点与缺失锚点都回到章首。
      if ("anchorMissing" in result && request.initialAnchor && !request.anchor && !location && !request.target) {
        result = chapter.go(0);
      }
      if ("anchorMissing" in result) {
        if (previous) {
          current = previous;
          history.replaceState(null, "", current.path);
          current.mount();
          current.repaint();
        }
        return { link: "missing" };
      }
      if (CSS.highlights) {
        if (request.search && match) CSS.highlights.set("reader-search", new Highlight(match));
        else CSS.highlights.delete("reader-search");
      }
      current = chapter;
      current.bookmarks.set(notes);
    } else {
      result = current!.go(page);
    }
    const saved = current!.repaint();
    return { ...result, saved, glossaries, hasMedia: current!.hasMedia };
  };

  // data URI 不随整章图集回传，只在 Flutter 显示该图时读取。
  window.readerInlineImage = index => current?.inlineImages[index];

  // 空串表示本次点击已消费，null 才交还翻页手势。
  window.readerTap = (x, y) => {
    const target = document.elementFromPoint(x, y);
    if (target?.closest("audio,video")) return "";
    const link = target?.closest("a[href]");
    if (!link && current?.bookmarks.tapHighlight(x, y)) return "";
    const image = target?.closest<Illustration>("img, image");
    if (image && !visibleImage(image)) return null;
    if (current && image && (!link || bookImage(link.getAttribute("href")!))) {
      const payload = gallery(current, image);
      if (payload) return payload;
    }
    if (!link) return null;
    const note = link.matches('[epub\\:type~="noteref"],[role="doc-noteref"]');
    const glossary = link.matches(glossref);
    return JSON.stringify({ href: link.getAttribute("href")!.trim(), note, glossary });
  };
  document.addEventListener("click", event => {
    if ((event.target as Element).closest("a, details > summary")) event.preventDefault();
  });
  send("load");
}
