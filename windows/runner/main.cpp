#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>
#include <algorithm>

#include "flutter_window.h"
#include "utils.h"

// Only forward to the same executable, keeping separate installations independent.
static bool ForwardEpub(const std::string& path) {
  const auto dot = path.rfind('.');
  if (dot == std::string::npos) return false;
  const char* ext = path.c_str() + dot;
  if (_stricmp(ext, ".epub") && _stricmp(ext, ".cbz") && _stricmp(ext, ".zip")) return false;
  wchar_t exe[MAX_PATH]{};
  if (GetModuleFileNameW(nullptr, exe, MAX_PATH) >= MAX_PATH) return false;
  HWND window = nullptr;
  while ((window = FindWindowExW(nullptr, window, L"FLUTTER_RUNNER_WIN32_WINDOW", nullptr)) != nullptr) {
    DWORD pid = 0;
    GetWindowThreadProcessId(window, &pid);
    HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
    if (!process) continue;
    wchar_t other[MAX_PATH]{};
    DWORD length = MAX_PATH;
    bool same = QueryFullProcessImageNameW(process, 0, other, &length) && !_wcsicmp(exe, other);
    CloseHandle(process);
    if (!same) continue;
    COPYDATASTRUCT data{0x45505542, static_cast<DWORD>(path.size()), const_cast<char*>(path.data())};
    DWORD_PTR accepted = 0;
    if (SendMessageTimeoutW(window, WM_COPYDATA, 0, reinterpret_cast<LPARAM>(&data),
                            SMTO_ABORTIFHUNG, 5000, &accepted) && accepted) {
      const HWND reader = static_cast<HWND>(GetPropW(window, L"KomgaReaderWindow"));
      const HWND target = reader ? reader : window;
      if (IsIconic(target)) ShowWindow(target, SW_RESTORE);
      SetForegroundWindow(target);
      return true;
    }
  }
  return false;
}

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  if (!command_line_arguments.empty() && ForwardEpub(command_line_arguments.front())) {
    CoUninitialize();
    return EXIT_SUCCESS;
  }

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  // Create 会按 DPI 放大逻辑尺寸，先将工作区换算到同一坐标系。
  RECT work{};
  SystemParametersInfo(SPI_GETWORKAREA, 0, &work, 0);
  const int dpi = GetDpiForSystem();
  const int width = MulDiv(work.right - work.left, 96, dpi);
  const int height = MulDiv(work.bottom - work.top, 96, dpi);
  Win32Window::Size size((std::min)(1600, width), (std::min)(1000, height));
  Win32Window::Point origin(MulDiv(work.left, 96, dpi) + (width - size.width) / 2,
                            MulDiv(work.top, 96, dpi) + (height - size.height) / 2);
  const wchar_t* title = PRIMARYLANGID(GetUserDefaultUILanguage()) == LANG_CHINESE
                             ? L"Komga\u9605\u8BFB" : L"Komga Reader";
  if (!window.Create(title, origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
