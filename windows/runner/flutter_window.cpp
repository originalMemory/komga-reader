#include "flutter_window.h"

#include <optional>
#include <cstring>
#include <utility>
#include <dwrite.h>
#include <wrl/client.h>
#include <commctrl.h>
#include <shlobj.h>
#include <windowsx.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include "flutter/generated_plugin_registrant.h"
#include "utils.h"

#pragma comment(lib, "comctl32.lib")
#pragma comment(lib, "dwrite.lib")

namespace {
flutter::EncodableList FontFamilies() {
  using Microsoft::WRL::ComPtr;
  flutter::EncodableList families;
  ComPtr<IDWriteFactory> factory;
  ComPtr<IDWriteFontCollection> fonts;
  if (FAILED(DWriteCreateFactory(DWRITE_FACTORY_TYPE_SHARED, __uuidof(IDWriteFactory),
                                 reinterpret_cast<IUnknown**>(factory.GetAddressOf()))) ||
      FAILED(factory->GetSystemFontCollection(&fonts))) return families;
  for (UINT32 i = 0; i < fonts->GetFontFamilyCount(); ++i) {
    ComPtr<IDWriteFontFamily> family;
    ComPtr<IDWriteLocalizedStrings> names;
    if (FAILED(fonts->GetFontFamily(i, &family)) || FAILED(family->GetFamilyNames(&names))) continue;
    UINT32 index = 0, length = 0;
    BOOL found = FALSE;
    names->FindLocaleName(L"en-us", &index, &found);
    if (!found) index = 0;
    if (FAILED(names->GetStringLength(index, &length))) continue;
    std::wstring name(length + 1, L'\0');
    if (SUCCEEDED(names->GetString(index, name.data(), length + 1))) {
      families.emplace_back(Utf8FromUtf16(name.c_str()));
    }
  }
  return families;
}

bool RegisterEpub(HWND hwnd) {
  wchar_t exe[MAX_PATH]{};
  const DWORD size = GetModuleFileNameW(nullptr, exe, MAX_PATH);
  if (!size || size >= MAX_PATH) return false;
  const std::wstring command = std::wstring(L"\"") + exe + L"\" \"%1\"";
  constexpr wchar_t key[] = L"Software\\Classes\\KomgaReader.Epub";
  constexpr wchar_t name[] = L"Komga Reader";
  if (RegSetKeyValueW(HKEY_CURRENT_USER, key, nullptr, REG_SZ, name, sizeof(name)) ||
      RegSetKeyValueW(HKEY_CURRENT_USER, L"Software\\Classes\\KomgaReader.Epub\\shell\\open\\command",
                      nullptr, REG_SZ, command.c_str(), static_cast<DWORD>((command.size() + 1) * sizeof(wchar_t)))) return false;
  // 沿用已有 ProgID，只加入打开方式列表，保留各格式的默认应用。
  for (const auto* ext : {L".epub", L".cbz", L".zip"}) {
    const auto open_with = std::wstring(L"Software\\Classes\\") + ext + L"\\OpenWithProgids";
    if (RegSetKeyValueW(HKEY_CURRENT_USER, open_with.c_str(), L"KomgaReader.Epub", REG_NONE, nullptr, 0)) return false;
  }
  SHChangeNotify(SHCNE_ASSOCCHANGED, SHCNF_IDLIST, nullptr, nullptr);
  ShellExecuteW(hwnd, L"open", L"ms-settings:defaultapps", nullptr, nullptr, SW_SHOWNORMAL);
  return true;
}

constexpr char kWindowKey[] = "Software\\com.xuanniao\\komgareader\\Window";

void SavePlacement(HWND hwnd, std::optional<bool> maximized, bool reader) {
  WINDOWPLACEMENT placement{};
  placement.length = sizeof(placement);
  if (!GetWindowPlacement(hwnd, &placement)) return;
  // 从任务栏关闭时，保留最小化之前的状态。
  placement.showCmd = maximized.value_or(IsZoomed(hwnd) || (placement.flags & WPF_RESTORETOMAXIMIZED))
                          ? SW_SHOWMAXIMIZED : SW_SHOWNORMAL;
  placement.flags = 0;
  RegSetKeyValueA(HKEY_CURRENT_USER, kWindowKey, reader ? "reader" : "main", REG_BINARY,
                  &placement, sizeof(placement));
}

WINDOWPLACEMENT StartupPlacement(HWND hwnd, bool reader = false) {
  WINDOWPLACEMENT placement{};
  DWORD size = sizeof(placement);
  if (RegGetValueA(HKEY_CURRENT_USER, kWindowKey, reader ? "reader" : "main", RRF_RT_REG_BINARY,
                   nullptr, &placement, &size) != ERROR_SUCCESS ||
      size != sizeof(placement)) {
    placement.length = sizeof(placement);
    GetWindowPlacement(hwnd, &placement);
    placement.showCmd = SW_SHOWNORMAL;
  }
  return placement;
}

// Match the logical height and three control buttons in WindowCaption.
int CaptionHit(HWND window, LPARAM position) {
  POINT point{GET_X_LPARAM(position), GET_Y_LPARAM(position)};
  ScreenToClient(window, &point);
  RECT client;
  GetClientRect(window, &client);
  if (!PtInRect(&client, point)) return HTNOWHERE;
  const int dpi = GetDpiForWindow(window);
  if (!IsZoomed(window) && point.y < MulDiv(5, dpi, 96)) {
    if (point.x < MulDiv(10, dpi, 96)) return HTTOPLEFT;
    if (point.x >= client.right - MulDiv(10, dpi, 96)) return HTTOPRIGHT;
    return HTTOP;
  }
  if (point.y < MulDiv(38, dpi, 96) &&
      point.x < client.right - MulDiv(3 * 46, dpi, 96)) return HTCAPTION;
  return HTCLIENT;
}

LRESULT CALLBACK ViewProc(HWND view, UINT message, WPARAM wp, LPARAM lp,
                          UINT_PTR, DWORD_PTR) {
  if (message == WM_NCHITTEST && CaptionHit(GetParent(view), lp) > HTCLIENT) {
    return HTTRANSPARENT;
  }
  return DefSubclassProc(view, message, wp, lp);
}

// Flutter 3.50 的多视图接口仍属实验性。动态查询，旧引擎缺少导出时可以退回单窗口。
struct ViewProperties {
  int width;
  int height;
};

template <typename T>
T EngineProc(const char* name) {
  auto proc = GetProcAddress(GetModuleHandleW(L"flutter_windows.dll"), name);
  T function;
  std::memcpy(&function, &proc, sizeof(function));
  return function;
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

void FlutterWindow::Notify(const char* method, bool value) {
  flutter::MethodChannel<> channel(flutter_controller_->engine()->messenger(),
      "komga/window", &flutter::StandardMethodCodec::GetInstance());
  channel.InvokeMethod(method, std::make_unique<flutter::EncodableValue>(value));
}

bool FlutterWindow::CreateReader(int64_t engine_id) {
  const auto get_engine = EngineProc<FlutterDesktopEngineRef (*)(int64_t)>("FlutterDesktopEngineForId");
  const auto create_view = EngineProc<FlutterDesktopViewControllerRef (*)(
      FlutterDesktopEngineRef, const ViewProperties*)>("FlutterDesktopEngineCreateViewController");
  if (!get_engine || !create_view) return false;
  const auto engine = get_engine(engine_id);
  if (!engine) return false;

  auto window = std::make_unique<FlutterWindow>(project_);
  window->owner_ = this;
  window->reader_placement_ = true;
  if (!window->Create(L"Komga Reader", Point(70, 60), Size(1200, 820))) return false;
  HWND hwnd = window->GetHandle();
  auto placement = StartupPlacement(hwnd, true);
  const RECT rect = window->GetClientArea();
  const ViewProperties props{rect.right, rect.bottom};
  auto controller = create_view(engine, &props);
  if (!controller) return false;
  window->reader_controller_ = controller;
  auto view = FlutterDesktopViewGetHWND(FlutterDesktopViewControllerGetView(controller));
  window->SetChildContent(view);
  SetWindowSubclass(view, ViewProc, 1, 0);
  reader_ = std::move(window);
  SetPropW(GetHandle(), L"KomgaReaderWindow", hwnd);
  if (!SetWindowPlacement(hwnd, &placement)) reader_->Show();
  FlutterDesktopViewControllerForceRedraw(controller);
  return true;
}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  if (owner_) return true;
  startup_placement_ = StartupPlacement(GetHandle());
  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());
  SetWindowSubclass(flutter_controller_->view()->GetNativeWindow(), ViewProc, 1, 0);
  flutter::MethodChannel<> channel(flutter_controller_->engine()->messenger(),
      "komga/window", &flutter::StandardMethodCodec::GetInstance());
  channel.SetMethodCallHandler([this, hwnd = GetHandle()](const auto& call, auto result) {
    const auto& method = call.method_name();
    if (method == "createReader") {
      if (reader_ || (call.arguments() && CreateReader(call.arguments()->LongValue()))) {
        result->Success(flutter::EncodableValue(
            FlutterDesktopViewControllerGetViewId(reader_->reader_controller_)));
      } else {
        result->Error("unavailable", "Unable to create another Flutter view");
      }
      return;
    }
    if (method == "useReaderPlacement") {
      reader_placement_ = true;
      startup_placement_ = StartupPlacement(hwnd, true);
      return result->Success();
    } else if (method == "destroyReader") {
      if (reader_) {
        RemovePropW(hwnd, L"KomgaReaderWindow");
        SavePlacement(reader_->GetHandle(), std::nullopt, true);
        // 先通知引擎顶层窗口已隐藏。销毁视图后 WM_DESTROY 不再转发。
        ShowWindow(reader_->GetHandle(), SW_HIDE);
        reader_->Destroy();
        reader_.reset();
      }
      return result->Success();
    } else if (method == "activateReader") {
      if (reader_) {
        auto target = reader_->GetHandle();
        if (IsIconic(target)) ShowWindow(target, SW_RESTORE);
        SetForegroundWindow(target);
      }
      return result->Success(flutter::EncodableValue(reader_ && GetForegroundWindow() == reader_->GetHandle()));
    } else if (method == "readerControl") {
      if (!reader_) return result->Success();
      HWND target = reader_->GetHandle();
      const auto& action = std::get<std::string>(*call.arguments());
      if (action == "isMaximized") return result->Success(flutter::EncodableValue(IsZoomed(target) != FALSE));
      if (action == "maximize") ShowWindow(target, IsZoomed(target) ? SW_RESTORE : SW_MAXIMIZE);
      if (action == "minimize") ShowWindow(target, SW_MINIMIZE);
      return result->Success();
    }
    const auto maximized = [this, hwnd]() {
      return startup_placement_ ? startup_placement_->showCmd == SW_SHOWMAXIMIZED : IsZoomed(hwnd) != FALSE;
    };
    if (method == "fontFamilies") {
      result->Success(flutter::EncodableValue(FontFamilies()));
      return;
    }
    if (method == "isMaximized") {
      if (IsIconic(hwnd)) {
        result->Success();
      } else {
        result->Success(flutter::EncodableValue(maximized()));
      }
      return;
    }
    if (method == "registerEpub") {
      if (!RegisterEpub(hwnd)) {
        result->Error("registry", "Could not register book file types");
        return;
      }
    } else if (method == "setFrameAutosave") {
      if (std::get<bool>(*call.arguments())) {
        saved_maximized_.reset();
      } else {
        saved_maximized_ = maximized();
      }
    } else if (method == "minimize") {
      PostMessage(hwnd, WM_SYSCOMMAND, SC_MINIMIZE, 0);
    } else if (method == "maximize") {
      // 冷启动时只修改首帧要应用的状态，避免先最大化再被普通窗口布局覆盖。
      if (startup_placement_) {
        startup_placement_->showCmd = maximized() ? SW_SHOWNORMAL : SW_SHOWMAXIMIZED;
      } else {
        ShowWindow(hwnd, maximized() ? SW_RESTORE : SW_MAXIMIZE);
      }
    } else if (method == "close") {
      PostMessage(hwnd, WM_CLOSE, 0, 0);
    } else {
      result->NotImplemented();
      return;
    }
    result->Success();
  });

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    const auto placement = *startup_placement_;
    startup_placement_.reset();
    if (!SetWindowPlacement(GetHandle(), &placement)) Show();
  });
  flutter_controller_->ForceRedraw();
  return true;
}

void FlutterWindow::OnDestroy() {
  if (reader_) {
    reader_->Destroy();
    reader_.reset();
  }
  if (reader_controller_) {
    // 销毁子 HWND 会同步回调父窗口，此时 Flutter 已经移除了对应视图。
    FlutterDesktopViewControllerDestroy(std::exchange(reader_controller_, nullptr));
  }
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (message == WM_CLOSE && (owner_ || reader_)) {
    (owner_ ? owner_ : this)->Notify("closeRequested", owner_ == nullptr);
    return 0;
  }
  if (owner_ && reader_controller_) {
    if (message == WM_ACTIVATE) owner_->Notify("readerActive", LOWORD(wparam) != WA_INACTIVE);
    LRESULT handled;
    if (FlutterDesktopViewControllerHandleTopLevelWindowProc(reader_controller_, hwnd, message, wparam, lparam, &handled)) {
      return handled;
    }
  }
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_COPYDATA: {
      const auto* data = reinterpret_cast<const COPYDATASTRUCT*>(lparam);
      if (owner_) return SendMessage(owner_->GetHandle(), message, wparam, lparam);
      if (!flutter_controller_ || !data || data->dwData != 0x45505542 ||
          !data->lpData || !data->cbData || data->cbData > 131072) return FALSE;
      std::string path(static_cast<const char*>(data->lpData), data->cbData);
      flutter::MethodChannel<> channel(flutter_controller_->engine()->messenger(),
          "komga/epub", &flutter::StandardMethodCodec::GetInstance());
      channel.InvokeMethod("open", std::make_unique<flutter::EncodableValue>(path));
      return TRUE;
    }
    case WM_CLOSE:
      SavePlacement(hwnd, saved_maximized_, reader_placement_);
      break;
    case WM_NCCALCSIZE: {
      // Keep the native resize frame and maximized work area, remove only the caption.
      auto rect = reinterpret_cast<RECT*>(lparam);
      const LONG top = rect->top;
      DefWindowProc(hwnd, message, wparam, lparam);
      rect->top = top + (IsZoomed(hwnd) ? GetSystemMetricsForDpi(SM_CYSIZEFRAME, GetDpiForWindow(hwnd)) +
                                              GetSystemMetricsForDpi(SM_CXPADDEDBORDER, GetDpiForWindow(hwnd)) : 0);
      return 0;
    }
    case WM_NCHITTEST: {
      const int hit = CaptionHit(hwnd, lparam);
      if (hit != HTNOWHERE) return hit;
      break;
    }
    case WM_FONTCHANGE:
      if (flutter_controller_) flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
