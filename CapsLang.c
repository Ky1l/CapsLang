#define WIN32_LEAN_AND_MEAN
#include <windows.h>

static BOOL held, consume;

static BOOL pressed(int key) {
    return (GetAsyncKeyState(key) & 0x8000) != 0;
}

static void toggle_language(void) {
    HWND window = GetForegroundWindow();
    if (!window) return;
    DWORD thread = GetWindowThreadProcessId(window, NULL);
    HKL current = GetKeyboardLayout(thread);
    WORD target = LOWORD((ULONG_PTR)current) == 0x0419 ? 0x0409 : 0x0419;
    HKL layouts[32];
    int count = GetKeyboardLayoutList(32, layouts);
    GUITHREADINFO info = {0};
    info.cbSize = sizeof(info);
    if (GetGUIThreadInfo(thread, &info) && info.hwndFocus)
        window = info.hwndFocus;
    for (int i=0; i<count; ++i) {
        if (LOWORD((ULONG_PTR)layouts[i]) == target) {
            PostMessageW(window, WM_INPUTLANGCHANGEREQUEST, 0, (LPARAM)layouts[i]);
            return;
        }
    }
}

static LRESULT CALLBACK keyboard(int code, WPARAM msg, LPARAM data) {
    if (code == HC_ACTION && ((KBDLLHOOKSTRUCT *)data)->vkCode == VK_CAPITAL) {
        if (msg == WM_KEYDOWN || msg == WM_SYSKEYDOWN) {
            if (!held) {
                held = TRUE;
                consume = !pressed(VK_SHIFT) && !pressed(VK_CONTROL) &&
                          !pressed(VK_MENU) && !pressed(VK_LWIN) && !pressed(VK_RWIN);
                if (consume) toggle_language();
            }
            if (consume) return 1;
        } else if (msg == WM_KEYUP || msg == WM_SYSKEYUP) {
            held = FALSE;
            if (consume) { consume = FALSE; return 1; }
        }
    }
    return CallNextHookEx(NULL, code, msg, data);
}

void entry(void) {
    HANDLE mutex = CreateMutexW(NULL, FALSE, L"Local\\CapsLang.RuEn.v1");
    if (!mutex || GetLastError() == ERROR_ALREADY_EXISTS) ExitProcess(1);
    HHOOK hook = SetWindowsHookExW(WH_KEYBOARD_LL, keyboard, GetModuleHandleW(NULL), 0);
    if (!hook) ExitProcess(2);
    MSG msg;
    while (GetMessageW(&msg, NULL, 0, 0) > 0) {
        TranslateMessage(&msg);
        DispatchMessageW(&msg);
    }
    UnhookWindowsHookEx(hook);
    CloseHandle(mutex);
    ExitProcess(0);
}
