import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow, FlutterAppLifecycleDelegate {
    private let mode = "main"
    private var epubChannel: FlutterMethodChannel?
    private var scopedFiles = [Int: URL]()
    private var nextScope = 0
    private var pendingPath: String?
    private var ready = false

    func handleOpen(_ urls: [URL]) -> Bool {
        guard let url = urls
            .first(where: { $0.isFileURL && ["epub", "cbz", "zip"].contains($0.pathExtension.lowercased()) })
        else { return false }
        if ready {
            epubChannel?.invokeMethod("open", arguments: url.path)
        } else {
            pendingPath = url.path
        }
        return true
    }

    override func awakeFromNib() {
        let flutterViewController = FlutterViewController()
        self.contentViewController = flutterViewController
        let login = FlutterMethodChannel(name: "komga/login", binaryMessenger: flutterViewController.engine.binaryMessenger)
        login.setMethodCallHandler { call, result in
            guard let args = call.arguments as? [String: Any], let folder = args["folder"] as? String,
                  !folder.isEmpty, folder.allSatisfy({ $0.isLetter }) else {
                return result(FlutterMethodNotImplemented)
            }
            do {
                let support = try FileManager.default.url(
                    for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
                )
                let files = try LoginFiles(directory: support.appendingPathComponent("KomgaReader/Login/\(folder)"))
                switch call.method {
                case "read":
                    result(try files.read())
                case "set":
                    guard let name = args["key"] as? String else { return result(FlutterMethodNotImplemented) }
                    try files.set(name, value: args["value"] as? String)
                    result(nil)
                case "clear":
                    try files.clear()
                    result(nil)
                default:
                    result(FlutterMethodNotImplemented)
                }
            } catch {
                result(FlutterError(code: "login_files", message: "无法读写本机加密登录信息", details: nil))
            }
        }
        flutterViewController.registrar(forPlugin: "LocalEpub").addApplicationDelegate(self)
        epubChannel = FlutterMethodChannel(
            name: "komga/epub",
            binaryMessenger: flutterViewController.engine.binaryMessenger
        )
        epubChannel?.setMethodCallHandler { [weak self] call, result in
            guard let self = self else { return result(FlutterMethodNotImplemented) }
            switch call.method {
            case "initialPath":
                self.ready = true
                result(self.pendingPath)
                self.pendingPath = nil
            case "bookmark":
                let url = URL(fileURLWithPath: call.arguments as! String)
                let data = try? url.bookmarkData(options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess])
                result(data.map { FlutterStandardTypedData(bytes: $0) })
            case "beginAccess":
                let data = (call.arguments as! FlutterStandardTypedData).data
                var stale = false
                guard let url = try? URL(
                    resolvingBookmarkData: data,
                    options: [.withSecurityScope, .withoutUI, .withoutMounting],
                    relativeTo: nil,
                    bookmarkDataIsStale: &stale
                ),
                    url.startAccessingSecurityScopedResource() else { return result(nil) }
                self.nextScope += 1
                self.scopedFiles[self.nextScope] = url
                result(self.nextScope)
            case "endAccess":
                self.scopedFiles.removeValue(forKey: call.arguments as! Int)?.stopAccessingSecurityScopedResource()
                result(nil)
            case "reveal":
                NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: call.arguments as! String)])
                result(nil)
            default:
                result(FlutterMethodNotImplemented)
            }
        }

        // Flutter 绘制标题栏，AppKit 保留窗口按钮和标题栏拖动区域。
        styleMask.insert(.fullSizeContentView)
        titlebarAppearsTransparent = true
        titleVisibility = .hidden
        titlebarSeparatorStyle = .none

        if !setFrameUsingName(mode), let area = screen?.visibleFrame ?? NSScreen.main?.visibleFrame {
            setFrame(NSRect(x: 0, y: 0, width: min(1600, area.width), height: min(1000, area.height)), display: false)
            center()
        }
        setFrameAutosaveName(mode)

        let channel = FlutterMethodChannel(
            name: "komga/window",
            binaryMessenger: flutterViewController.engine.binaryMessenger
        )
        channel.setMethodCallHandler { [weak self] call, result in
            guard let self = self else {
                result(FlutterMethodNotImplemented)
                return
            }
            switch call.method {
            case "fontFamilies":
                result(NSFontManager.shared.availableFontFamilies)
                return
            case "isMaximized":
                result(self.styleMask.contains(.fullScreen) ? nil : self.isZoomed)
                return
            case "maximize":
                if !self.styleMask.contains(.fullScreen) { self.zoom(nil) }
            case "setFrameAutosave":
                if call.arguments as? Bool == true {
                    self.setFrameAutosaveName(self.mode)
                } else {
                    self.saveFrame(usingName: self.mode)
                    self.setFrameAutosaveName("")
                }
            default:
                result(FlutterMethodNotImplemented)
                return
            }
            result(nil)
        }

        RegisterGeneratedPlugins(registry: flutterViewController)

        super.awakeFromNib()
    }
}
