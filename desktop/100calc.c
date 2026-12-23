/*
 * 100Calc - native Windows desktop shell.
 *
 * A small, flat, three-colour Win32 calculator. The shell only draws the
 * window, handles keys and keeps the display state; every calculation is sent
 * to scripts/engine-bridge.mjs, which runs one of the 100 language cells.
 *
 * Palette (the only colours used):
 *   background  #111111
 *   foreground  #f0f0f0
 *   accent      #ff8c32
 */

#define _WIN32_WINNT 0x0601
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <dwmapi.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "registry.gen.h"

#define COL_BG     RGB(17, 17, 17)
#define COL_FG     RGB(240, 240, 240)
#define COL_ACCENT RGB(255, 140, 50)

#define BASE_W 380
#define BASE_H 620
#define M      16

#define TIMER_PRESS  1
#define TIMER_STATUS 2
#define WM_APP_DONE  (WM_APP + 1)
#define IDI_APP_ICON 1

/* ── small helpers ───────────────────────────────────────────────────────── */

static int g_dpi = 96;
static int g_scale = 100;
static int S(int v) { return MulDiv(v, g_dpi, 96); }

static int min_i(int a, int b) { return a < b ? a : b; }
static int max_i(int a, int b) { return a > b ? a : b; }

static int pt_in(RECT r, int x, int y) {
    return x >= r.left && x < r.right && y >= r.top && y < r.bottom;
}

static void fill_rect(HDC dc, RECT r, COLORREF c) {
    HBRUSH b = CreateSolidBrush(c);
    FillRect(dc, &r, b);
    DeleteObject(b);
}

static void frame_rect(HDC dc, RECT r, COLORREF c) {
    RECT t;
    t = r; t.bottom = r.top + 1; FillRect(dc, &t, NULL);
    HBRUSH b = CreateSolidBrush(c);
    t = r; t.bottom = r.top + 1; FillRect(dc, &t, b);
    t = r; t.top = r.bottom - 1; FillRect(dc, &t, b);
    t = r; t.right = r.left + 1; FillRect(dc, &t, b);
    t = r; t.left = r.right - 1; FillRect(dc, &t, b);
    DeleteObject(b);
}

static void widen(const char *utf8, wchar_t *out, int cap) {
    int n = MultiByteToWideChar(CP_UTF8, 0, utf8 ? utf8 : "", -1, out, cap);
    if (n <= 0) out[0] = 0;
    else out[cap - 1] = 0;
}

static void draw_text(HDC dc, int x, int y, int w, int h, const char *utf8, HFONT font, COLORREF color, UINT flags) {
    if (!utf8 || !*utf8 || w <= 0 || h <= 0) return;
    wchar_t buf[4096];
    widen(utf8, buf, 4096);
    RECT r = { x, y, x + w, y + h };
    HGDIOBJ old = SelectObject(dc, font);
    SetTextColor(dc, color);
    SetBkMode(dc, TRANSPARENT);
    DrawTextW(dc, buf, -1, &r, flags | DT_NOPREFIX);
    SelectObject(dc, old);
}

static void draw_text_in(HDC dc, RECT r, const char *utf8, HFONT font, COLORREF color, UINT flags) {
    draw_text(dc, r.left, r.top, r.right - r.left, r.bottom - r.top, utf8, font, color, flags);
}

static HFONT make_font(const wchar_t *face, int px, int weight) {
    return CreateFontW(-S(px), 0, 0, 0, weight, FALSE, FALSE, FALSE, DEFAULT_CHARSET,
                       OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY,
                       DEFAULT_PITCH | FF_DONTCARE, face);
}

/* ── fonts ───────────────────────────────────────────────────────────────── */

static HFONT fBrand, fH1, fBody, fBodyB, fSmall, fSmallB, fKey, fKeyFn, fResult, fResultS, fMono, fMonoS, fMonoB, fCode, fHello;

static void create_fonts(void) {
    fHello   = CreateFontW(-S(25), 0, 0, 0, FW_NORMAL, TRUE, FALSE, FALSE, DEFAULT_CHARSET,
                           OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY,
                           DEFAULT_PITCH | FF_DONTCARE, L"Georgia");
    fBrand   = make_font(L"Segoe UI", 15, FW_BOLD);
    fH1      = make_font(L"Segoe UI", 15, FW_BOLD);
    fBody    = make_font(L"Segoe UI", 13, FW_NORMAL);
    fBodyB   = make_font(L"Segoe UI", 13, FW_SEMIBOLD);
    fSmall   = make_font(L"Segoe UI", 11, FW_NORMAL);
    fSmallB  = make_font(L"Segoe UI", 11, FW_SEMIBOLD);
    fKey     = make_font(L"Segoe UI", 19, FW_SEMIBOLD);
    fKeyFn   = make_font(L"Segoe UI", 12, FW_BOLD);
    fResult  = make_font(L"Segoe UI", 42, FW_SEMIBOLD);
    fResultS = make_font(L"Segoe UI", 27, FW_SEMIBOLD);
    fMono    = make_font(L"Consolas", 13, FW_NORMAL);
    fMonoS   = make_font(L"Consolas", 11, FW_NORMAL);
    fMonoB   = make_font(L"Consolas", 12, FW_BOLD);
    fCode    = make_font(L"Consolas", 12, FW_NORMAL);
}

static void destroy_fonts(void) {
    HFONT fs[] = { fBrand, fH1, fBody, fBodyB, fSmall, fSmallB, fKey, fKeyFn, fResult, fResultS, fMono, fMonoS, fMonoB, fCode, fHello };
    for (size_t i = 0; i < sizeof fs / sizeof fs[0]; i++) if (fs[i]) DeleteObject(fs[i]);
}

/* ── application state ───────────────────────────────────────────────────── */

static HWND g_hwnd = NULL;

static int g_live[CELL_COUNT];
static int g_liveEngines[CELL_COUNT];
static int g_liveEngineCount = 0;
static int g_liveMessageCount = 0;

static char g_msg_brand[96] = "100Calc";
static char g_msg_tagline[128] = "Math, in 100 tongues";
static char g_msg_ready[160] = "Ready";
static char g_msg_ready_from[96] = "";
static char g_msg_cleared[96] = "Cleared";
static char g_msg_cleared_from[96] = "";
static char g_msg_copied[96] = "Copied";
static char g_msg_copied_from[96] = "";
static char g_msg_div0[160] = "Cannot divide by zero";
static char g_msg_overflow[96] = "Overflow";
static char g_msg_invalid[96] = "Invalid input";
static char g_msg_error[96] = "Error";
static char g_msg_made[160] = "Made in 100 languages";
static char g_msg_keyboard[96] = "Keyboard ready";
static char g_msg_pressac[128] = "Press AC to clear";
static char g_msg_welcome[160] = "Welcome to 100Calc";
static char g_msg_goodbye[96] = "Goodbye";
static char g_msg_hello[96] = "Hello, world!";
static char g_msg_hello_from[160] = "";

static char g_display[48] = "0";
static char g_acc[48] = "";
static char g_pendingOp = 0;
static int g_waiting = 0;
static int g_error = 0;
static char g_expr[160] = "";
static char g_chip[64] = "";
static int g_showChip = 0;
static volatile LONG g_busy = 0;
static int g_selected = -1;      /* -1 = Auto, otherwise index into CELLS */
static int g_lastAuto = -1;      /* last random pick for Auto (never repeat twice in a row) */
static int g_pressedKey = -1;

static char g_status[192] = "";
static char g_statusFrom[128] = "";
static int g_statusError = 0;

typedef struct {
    char text[240];
    char engine[80];
    int isError;
} HistEntry;
static HistEntry g_hist[4];
static int g_histCount = 0;

/* ── panel state ─────────────────────────────────────────────────────────── */

enum { PANEL_CLOSED = 0, PANEL_LIST = 1, PANEL_SOURCE = 2, PANEL_ABOUT = 3 };
static int g_panel = PANEL_CLOSED;
static int g_panelTop = 0;       /* first visible list row: 0 = AUTO, 1..100 = cells */
static int g_viewing = -1;       /* cell whose source is open */
static char *g_src = NULL;
static int g_srcLines = 0;
static int g_srcV = 0, g_srcH = 0;

/* ── bridge to the language cells ────────────────────────────────────────── */

static wchar_t g_root[MAX_PATH] = L"";
static wchar_t g_bridge[MAX_PATH] = L"";
static wchar_t g_node[MAX_PATH] = L"";
static wchar_t g_tmpDir[MAX_PATH] = L"";
static wchar_t g_tmpOut[MAX_PATH] = L"";
static int g_backendOk = 0;
static char g_backendError[256] = "";

static char *run_bridge_w(const wchar_t *args, int timeoutMs) {
    if (!g_backendOk) return NULL;
    wchar_t cmd[2048];
    _snwprintf(cmd, 2048, L"\"%ls\" \"%ls\" %ls", g_node, g_bridge, args);
    cmd[2047] = 0;

    SECURITY_ATTRIBUTES sa;
    sa.nLength = sizeof sa;
    sa.lpSecurityDescriptor = NULL;
    sa.bInheritHandle = TRUE;

    HANDLE hOut = CreateFileW(g_tmpOut, GENERIC_WRITE | GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE,
                              &sa, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    if (hOut == INVALID_HANDLE_VALUE) return NULL;
    HANDLE hNul = CreateFileW(L"NUL", GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE, &sa, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);

    STARTUPINFOW si;
    memset(&si, 0, sizeof si);
    si.cb = sizeof si;
    si.dwFlags = STARTF_USESTDHANDLES | STARTF_USESHOWWINDOW;
    si.wShowWindow = SW_HIDE;
    si.hStdOutput = hOut;
    si.hStdError = hOut;
    si.hStdInput = hNul;

    PROCESS_INFORMATION pi;
    memset(&pi, 0, sizeof pi);
    BOOL ok = CreateProcessW(g_node, cmd, NULL, NULL, TRUE, CREATE_NO_WINDOW, NULL, g_root, &si, &pi);
    if (ok) {
        DWORD w = WaitForSingleObject(pi.hProcess, (DWORD)timeoutMs);
        if (w == WAIT_TIMEOUT) TerminateProcess(pi.hProcess, 1);
        CloseHandle(pi.hThread);
        CloseHandle(pi.hProcess);
    }
    CloseHandle(hOut);
    if (hNul != INVALID_HANDLE_VALUE) CloseHandle(hNul);

    char *result = NULL;
    HANDLE hIn = CreateFileW(g_tmpOut, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE, NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
    if (hIn != INVALID_HANDLE_VALUE) {
        LARGE_INTEGER sz;
        if (GetFileSizeEx(hIn, &sz)) {
            size_t len = (size_t)sz.QuadPart;
            result = (char *)malloc(len + 1);
            if (result) {
                DWORD rd = 0;
                ReadFile(hIn, result, (DWORD)len, &rd, NULL);
                result[rd] = 0;
            }
        }
        CloseHandle(hIn);
    }
    return result;
}

static char *run_bridge_a(const char *args, int timeoutMs) {
    wchar_t wargs[1024];
    widen(args, wargs, 1024);
    return run_bridge_w(wargs, timeoutMs);
}

static int find_slug(const char *slug) {
    for (int i = 0; i < CELL_COUNT; i++) if (strcmp(CELLS[i].slug, slug) == 0) return i;
    return -1;
}

static void clean_field(char *s) {
    for (char *p = s; *p; p++) if (*p == '\r' || *p == '\n' || *p == '\t') *p = ' ';
}

static void load_state(void) {
    for (int i = 0; i < CELL_COUNT; i++) g_live[i] = 0;
    char *out = run_bridge_a("state", 90000);
    if (!out) return;
    char *p = out;
    while (p && *p) {
        char *nl = strchr(p, '\n');
        if (nl) *nl = 0;
        char *t = strchr(p, '\t');
        if (t) {
            *t = 0;
            int idx = find_slug(p);
            if (idx >= 0) g_live[idx] = atoi(t + 1);
        }
        p = nl ? nl + 1 : NULL;
    }
    free(out);
    g_liveEngineCount = 0;
    g_liveMessageCount = 0;
    for (int i = 0; i < CELL_COUNT; i++) {
        if (!g_live[i]) continue;
        if (CELLS[i].kind == 0) g_liveEngines[g_liveEngineCount++] = i;
        else g_liveMessageCount++;
    }
}

static void set_msg(char *dst, size_t cap, const char *text) {
    snprintf(dst, cap, "%s", text ? text : "");
}

static void load_messages(void) {
    char *out = run_bridge_a("messages", 90000);
    if (!out) return;
    char *p = out;
    while (p && *p) {
        char *nl = strchr(p, '\n');
        if (nl) *nl = 0;
        char *t1 = strchr(p, '\t');
        if (t1) {
            *t1 = 0;
            char *t2 = strchr(t1 + 1, '\t');
            if (t2) *t2 = 0;
            const char *role = p, *text = t1 + 1, *from = t2 ? t2 + 1 : "";
            if (strcmp(role, "brand") == 0) set_msg(g_msg_brand, sizeof g_msg_brand, text);
            else if (strcmp(role, "tagline") == 0) set_msg(g_msg_tagline, sizeof g_msg_tagline, text);
            else if (strcmp(role, "ready") == 0) { set_msg(g_msg_ready, sizeof g_msg_ready, text); set_msg(g_msg_ready_from, sizeof g_msg_ready_from, from); }
            else if (strcmp(role, "cleared") == 0) { set_msg(g_msg_cleared, sizeof g_msg_cleared, text); set_msg(g_msg_cleared_from, sizeof g_msg_cleared_from, from); }
            else if (strcmp(role, "copied") == 0) { set_msg(g_msg_copied, sizeof g_msg_copied, text); set_msg(g_msg_copied_from, sizeof g_msg_copied_from, from); }
            else if (strcmp(role, "div0") == 0) set_msg(g_msg_div0, sizeof g_msg_div0, text);
            else if (strcmp(role, "overflow") == 0) set_msg(g_msg_overflow, sizeof g_msg_overflow, text);
            else if (strcmp(role, "invalid") == 0) set_msg(g_msg_invalid, sizeof g_msg_invalid, text);
            else if (strcmp(role, "error") == 0) set_msg(g_msg_error, sizeof g_msg_error, text);
            else if (strcmp(role, "made") == 0) set_msg(g_msg_made, sizeof g_msg_made, text);
            else if (strcmp(role, "keyboard") == 0) set_msg(g_msg_keyboard, sizeof g_msg_keyboard, text);
            else if (strcmp(role, "pressac") == 0) set_msg(g_msg_pressac, sizeof g_msg_pressac, text);
            else if (strcmp(role, "welcome") == 0) set_msg(g_msg_welcome, sizeof g_msg_welcome, text);
            else if (strcmp(role, "goodbye") == 0) set_msg(g_msg_goodbye, sizeof g_msg_goodbye, text);
            else if (strcmp(role, "hello") == 0) { set_msg(g_msg_hello, sizeof g_msg_hello, text); set_msg(g_msg_hello_from, sizeof g_msg_hello_from, from); }
        }
        p = nl ? nl + 1 : NULL;
    }
    free(out);
}

/* ── status, history, helpers ────────────────────────────────────────────── */

static void set_status(const char *text, const char *from, int isError) {
    snprintf(g_status, sizeof g_status, "%s", text ? text : "");
    snprintf(g_statusFrom, sizeof g_statusFrom, "%s", from ? from : "");
    g_statusError = isError;
}

static void default_status(void) {
    set_status(g_msg_ready, g_msg_ready_from, 0);
}

static void trim_num(const char *in, char *out, size_t cap) {
    snprintf(out, cap, "%s", in);
    if (strchr(out, '.')) {
        size_t len = strlen(out);
        while (len > 0 && out[len - 1] == '0') out[--len] = 0;
        if (len > 0 && out[len - 1] == '.') out[len - 1] = 0;
        if (out[0] == 0 || strcmp(out, "-0") == 0) snprintf(out, cap, "0");
    }
}

static void push_history(const char *expr, const char *result, const char *engine, int isError) {
    for (int i = 3; i > 0; i--) g_hist[i] = g_hist[i - 1];
    snprintf(g_hist[0].text, sizeof g_hist[0].text, "%s = %s", expr, result);
    snprintf(g_hist[0].engine, sizeof g_hist[0].engine, "%s", engine ? engine : "");
    g_hist[0].isError = isError;
    if (g_histCount < 4) g_histCount++;
}

/* ── asynchronous calculation ────────────────────────────────────────────── */

enum { K_EQUALS = 1, K_CHAIN, K_PERCENT, K_NEGATE };

typedef struct {
    int kind;
    int nextOp;
    char engine[32];
    char a[48], b[48];
    char op;
    char expr[160];
    char label[64];
} Job;

static DWORD WINAPI calc_thread(LPVOID param) {
    Job *j = (Job *)param;
    char args[320];
    snprintf(args, sizeof args, "calc %s %s %c %s", j->engine, j->a, j->op, j->b);
    char *out = run_bridge_a(args, 60000);
    if (!out) out = _strdup("ERR\terror\tError\t");
    PostMessageW(g_hwnd, WM_APP_DONE, (WPARAM)j, (LPARAM)out);
    return 0;
}

static void start_calc(int kind, int nextOp, const char *a, char op, const char *b, const char *expr, const char *label) {
    if (g_busy) return;
    if (!g_backendOk) {
        g_error = 1;
        snprintf(g_display, sizeof g_display, "Error");
        g_pendingOp = 0;
        set_status(g_backendError, "", 1);
        InvalidateRect(g_hwnd, NULL, FALSE);
        return;
    }
    int engineIdx = -1;
    if (g_selected >= 0 && g_selected < CELL_COUNT && CELLS[g_selected].kind == 0 && g_live[g_selected]) {
        engineIdx = g_selected;
    } else if (g_liveEngineCount == 1) {
        engineIdx = g_liveEngines[0];
    } else if (g_liveEngineCount > 1) {
        /* Auto mode: a random live engine, never the same one twice in a row. */
        do {
            engineIdx = g_liveEngines[rand() % g_liveEngineCount];
        } while (engineIdx == g_lastAuto);
        g_lastAuto = engineIdx;
    }
    if (engineIdx < 0) {
        g_error = 1;
        snprintf(g_display, sizeof g_display, "Error");
        g_pendingOp = 0;
        set_status(g_msg_error, "", 1);
        InvalidateRect(g_hwnd, NULL, FALSE);
        return;
    }
    Job *j = (Job *)calloc(1, sizeof(Job));
    if (!j) return;
    j->kind = kind;
    j->nextOp = nextOp;
    j->op = op;
    snprintf(j->engine, sizeof j->engine, "%s", CELLS[engineIdx].slug);
    snprintf(j->a, sizeof j->a, "%s", a);
    snprintf(j->b, sizeof j->b, "%s", b);
    snprintf(j->expr, sizeof j->expr, "%s", expr ? expr : "");
    snprintf(j->label, sizeof j->label, "%s", label ? label : "");
    InterlockedExchange(&g_busy, 1);
    InvalidateRect(g_hwnd, NULL, FALSE);
    HANDLE th = CreateThread(NULL, 0, calc_thread, j, 0, NULL);
    if (th) CloseHandle(th);
    else { free(j); InterlockedExchange(&g_busy, 0); }
}

static void on_calc_done(Job *j, char *out) {
    InterlockedExchange(&g_busy, 0);
    char *nl = strchr(out, '\n');
    if (nl) *nl = 0;
    char *cr = strchr(out, '\r');
    if (cr) *cr = 0;

    char *f[5] = { 0 };
    int nf = 0;
    char *p = out;
    while (p && nf < 5) {
        f[nf++] = p;
        char *t = strchr(p, '\t');
        if (!t) break;
        *t = 0;
        p = t + 1;
    }

    if (nf >= 3 && strcmp(f[0], "OK") == 0) {
        const char *value = f[1];
        const char *engineName = f[2];
        g_error = 0;
        if (j->kind == K_EQUALS) {
            snprintf(g_display, sizeof g_display, "%s", value);
            g_pendingOp = 0;
            g_waiting = 1;
            snprintf(g_expr, sizeof g_expr, "%s =", j->expr);
            snprintf(g_chip, sizeof g_chip, "%s", engineName);
            g_showChip = 1;
            default_status();
            push_history(j->expr, value, engineName, 0);
        } else if (j->kind == K_CHAIN) {
            char ta[48];
            snprintf(g_display, sizeof g_display, "%s", value);
            snprintf(g_acc, sizeof g_acc, "%s", value);
            trim_num(g_acc, ta, sizeof ta);
            g_pendingOp = (char)j->nextOp;
            g_waiting = 1;
            g_showChip = 0;
            snprintf(g_expr, sizeof g_expr, "%s %c", ta, j->nextOp);
            default_status();
            push_history(j->expr, value, engineName, 0);
        } else { /* unary % or +/- */
            snprintf(g_display, sizeof g_display, "%s", value);
            if (g_pendingOp) {
                char ta[48];
                snprintf(g_acc, sizeof g_acc, "%s", value);
                trim_num(g_acc, ta, sizeof ta);
                snprintf(g_expr, sizeof g_expr, "%s %c", ta, g_pendingOp);
            } else {
                snprintf(g_expr, sizeof g_expr, "%s", j->label);
            }
            g_waiting = 1;
            snprintf(g_chip, sizeof g_chip, "%s", engineName);
            g_showChip = 1;
            default_status();
        }
    } else {
        const char *text = nf >= 3 ? f[2] : "Error";
        const char *from = nf >= 4 ? f[3] : "";
        g_error = 1;
        g_pendingOp = 0;
        g_showChip = 0;
        g_waiting = 0;
        snprintf(g_display, sizeof g_display, "Error");
        if (j->kind == K_PERCENT || j->kind == K_NEGATE) snprintf(g_expr, sizeof g_expr, "%s", j->label);
        else snprintf(g_expr, sizeof g_expr, "%s =", j->expr);
        set_status(text, from, 1);
        push_history((j->kind == K_PERCENT || j->kind == K_NEGATE) ? j->label : j->expr, text, from, 1);
    }
    InvalidateRect(g_hwnd, NULL, FALSE);
}

/* ── keypad logic ────────────────────────────────────────────────────────── */

enum { KEY_DIGIT = 0, KEY_DOT, KEY_OP, KEY_EQUALS, KEY_CLEAR, KEY_BACK, KEY_PERCENT, KEY_NEGATE };

typedef struct {
    const char *label;
    int type;
    char op;
    char digit;
} KeyDef;

static const KeyDef KEYS[20] = {
    { "AC",  KEY_CLEAR,   0, 0 },
    { "DEL", KEY_BACK,    0, 0 },
    { "%",   KEY_PERCENT, 0, 0 },
    { "/",   KEY_OP,      '/', 0 },
    { "7",   KEY_DIGIT,   0, '7' },
    { "8",   KEY_DIGIT,   0, '8' },
    { "9",   KEY_DIGIT,   0, '9' },
    { "*",   KEY_OP,      '*', 0 },
    { "4",   KEY_DIGIT,   0, '4' },
    { "5",   KEY_DIGIT,   0, '5' },
    { "6",   KEY_DIGIT,   0, '6' },
    { "-",   KEY_OP,      '-', 0 },
    { "1",   KEY_DIGIT,   0, '1' },
    { "2",   KEY_DIGIT,   0, '2' },
    { "3",   KEY_DIGIT,   0, '3' },
    { "+",   KEY_OP,      '+', 0 },
    { "+/-", KEY_NEGATE,  0, 0 },
    { "0",   KEY_DIGIT,   0, '0' },
    { ".",   KEY_DOT,     0, 0 },
    { "=",   KEY_EQUALS,  0, 0 }
};

static void reset_all(void) {
    snprintf(g_display, sizeof g_display, "0");
    g_acc[0] = 0;
    g_pendingOp = 0;
    g_waiting = 0;
    g_error = 0;
    g_expr[0] = 0;
    g_showChip = 0;
}

static int digit_count(const char *s) {
    int n = 0;
    for (; *s; s++) if (*s >= '0' && *s <= '9') n++;
    return n;
}

static void input_digit(char d) {
    if (g_busy) return;
    if (g_error) reset_all();
    if (g_waiting) {
        g_display[0] = d;
        g_display[1] = 0;
        g_waiting = 0;
        g_showChip = 0;
        if (!g_pendingOp) g_expr[0] = 0;
    } else if (strcmp(g_display, "0") == 0) {
        g_display[0] = d;
        g_display[1] = 0;
        g_showChip = 0;
    } else if (digit_count(g_display) < 14) {
        size_t l = strlen(g_display);
        if (l + 1 < sizeof g_display) { g_display[l] = d; g_display[l + 1] = 0; }
        g_showChip = 0;
    }
    default_status();
    InvalidateRect(g_hwnd, NULL, FALSE);
}

static void input_dot(void) {
    if (g_busy) return;
    if (g_error) reset_all();
    if (g_waiting) {
        snprintf(g_display, sizeof g_display, "0.");
        g_waiting = 0;
        g_showChip = 0;
        if (!g_pendingOp) g_expr[0] = 0;
    } else if (!strchr(g_display, '.')) {
        size_t l = strlen(g_display);
        if (l + 1 < sizeof g_display) { g_display[l] = '.'; g_display[l + 1] = 0; }
        g_showChip = 0;
    }
    InvalidateRect(g_hwnd, NULL, FALSE);
}

static void clear_all(void) {
    if (g_busy) return;
    reset_all();
    set_status(g_msg_cleared, g_msg_cleared_from, 0);
    InvalidateRect(g_hwnd, NULL, FALSE);
}

static void backspace(void) {
    if (g_busy) return;
    if (g_error) { clear_all(); return; }
    if (g_waiting) return;
    size_t l = strlen(g_display);
    if (l <= 1 || (l == 2 && g_display[0] == '-')) snprintf(g_display, sizeof g_display, "0");
    else {
        g_display[l - 1] = 0;
        if (strcmp(g_display, "-") == 0) snprintf(g_display, sizeof g_display, "0");
    }
    g_showChip = 0;
    InvalidateRect(g_hwnd, NULL, FALSE);
}

static void set_operator(char op) {
    if (g_busy || g_error) return;
    if (g_pendingOp && !g_waiting) {
        char expr[160], ta[48], tb[48];
        trim_num(g_acc, ta, sizeof ta);
        trim_num(g_display, tb, sizeof tb);
        snprintf(expr, sizeof expr, "%s %c %s", ta, g_pendingOp, tb);
        start_calc(K_CHAIN, (int)op, g_acc, g_pendingOp, g_display, expr, "");
    } else {
        if (!g_pendingOp) snprintf(g_acc, sizeof g_acc, "%s", g_display);
        g_pendingOp = op;
        g_waiting = 1;
        g_showChip = 0;
        char ta[48];
        trim_num(g_acc, ta, sizeof ta);
        snprintf(g_expr, sizeof g_expr, "%s %c", ta, op);
        default_status();
        InvalidateRect(g_hwnd, NULL, FALSE);
    }
}

static void equals_pressed(void) {
    if (g_busy || g_error || !g_pendingOp) return;
    char expr[160], ta[48], tb[48];
    trim_num(g_acc, ta, sizeof ta);
    trim_num(g_display, tb, sizeof tb);
    snprintf(expr, sizeof expr, "%s %c %s", ta, g_pendingOp, tb);
    start_calc(K_EQUALS, 0, g_acc, g_pendingOp, g_display, expr, "");
}

static void unary_pressed(int which) {
    if (g_busy || g_error) return;
    if (which == K_PERCENT) start_calc(K_PERCENT, 0, g_display, '/', "100", "%", "%");
    else start_calc(K_NEGATE, 0, g_display, '*', "-1", "+/-", "+/-");
}

static void copy_display(void) {
    if (g_busy || g_error) return;
    int n = MultiByteToWideChar(CP_UTF8, 0, g_display, -1, NULL, 0);
    HGLOBAL h = GlobalAlloc(GMEM_MOVEABLE, (SIZE_T)n * sizeof(wchar_t));
    if (h) {
        wchar_t *w = (wchar_t *)GlobalLock(h);
        if (w) {
            MultiByteToWideChar(CP_UTF8, 0, g_display, -1, w, n);
            GlobalUnlock(h);
            if (OpenClipboard(g_hwnd)) {
                EmptyClipboard();
                SetClipboardData(CF_UNICODETEXT, h);
                CloseClipboard();
                h = NULL;
            }
        }
    }
    if (h) GlobalFree(h);
    set_status(g_msg_copied, g_msg_copied_from, 0);
    SetTimer(g_hwnd, TIMER_STATUS, 1500, NULL);
    InvalidateRect(g_hwnd, NULL, FALSE);
}

static void perform_key(int idx) {
    const KeyDef *k = &KEYS[idx];
    switch (k->type) {
        case KEY_DIGIT:   input_digit(k->digit); break;
        case KEY_DOT:     input_dot(); break;
        case KEY_OP:      set_operator(k->op); break;
        case KEY_EQUALS:  equals_pressed(); break;
        case KEY_CLEAR:   clear_all(); break;
        case KEY_BACK:    backspace(); break;
        case KEY_PERCENT: unary_pressed(K_PERCENT); break;
        case KEY_NEGATE:  unary_pressed(K_NEGATE); break;
    }
}

/* ── layout ──────────────────────────────────────────────────────────────── */

static RECT lang_button_rect(int W) {
    RECT r = { W - S(M) - S(94), S(9), W - S(M), S(35) };
    return r;
}

static RECT about_button_rect(int W) {
    RECT r = { W - S(M) - S(94) - S(6) - S(56), S(9), W - S(M) - S(94) - S(6), S(35) };
    return r;
}

static RECT display_rect(int W) {
    RECT r = { S(M), S(44), W - S(M), S(160) };
    return r;
}

static RECT key_rect(int W, int idx) {
    int gap = S(8), kh = S(55);
    int kw = (W - 2 * S(M) - 3 * gap) / 4;
    int col = idx % 4, row = idx / 4;
    int x = S(M) + col * (kw + gap);
    int y = S(172) + row * (kh + gap);
    RECT r = { x, y, x + kw, y + kh };
    return r;
}

static RECT list_rect(int W) {
    RECT r = { S(M), S(68), W - S(M), S(546) };
    return r;
}

static RECT back_rect(int W) {
    RECT r = { W - S(M) - S(58), S(41), W - S(M), S(64) };
    return r;
}

static RECT use_rect(int W) {
    RECT r = { W - S(M) - S(58) - S(6) - S(48), S(41), W - S(M) - S(58) - S(6), S(64) };
    return r;
}

static RECT src_box_rect(int W) {
    RECT r = { S(M), S(108), W - S(M), S(546) };
    return r;
}

/* ── source viewing ──────────────────────────────────────────────────────── */

static void set_viewing_scroll(void) {
    g_panelTop = g_viewing + 1 - 6;
    if (g_panelTop < 0) g_panelTop = 0;
    if (g_panelTop > CELL_COUNT - 18) g_panelTop = CELL_COUNT - 18;
}

static void free_source(void) {
    free(g_src);
    g_src = NULL;
    g_srcLines = 0;
    g_srcV = 0;
    g_srcH = 0;
}

static char *transform_source(const char *raw, int len, int isWs, int *outLen) {
    /* tabs -> spaces, CRLF -> LF; Whitespace programs get visible glyphs. */
    char *out = (char *)malloc((size_t)len * 4 + 32);
    if (!out) return NULL;
    int o = 0;
    for (int i = 0; i < len; i++) {
        unsigned char c = (unsigned char)raw[i];
        if (c == '\r') continue;
        if (isWs && c == ' ') { out[o++] = (char)0xC2; out[o++] = (char)0xB7; continue; }   /* middle dot */
        if (isWs && c == '\t') { out[o++] = (char)0xE2; out[o++] = (char)0x86; out[o++] = (char)0x92; continue; } /* arrow */
        if (c == '\t') { for (int k = 0; k < 4; k++) out[o++] = ' '; continue; }
        out[o++] = (char)c;
    }
    out[o] = 0;
    *outLen = o;
    return out;
}

static void load_source(int idx) {
    free_source();
    const CellDef *c = &CELLS[idx];
    if (strstr(c->file, ".png")) {
        char buf[600];
        snprintf(buf, sizeof buf,
                 "Piet program bitmap (image cell)\n\n"
                 "File: engines/%s\n\n"
                 "A Piet program is a picture, not text. This one is a\n"
                 "539 x 1 codel strip built from 13 colour blocks.\n"
                 "It prints: %s\n\n"
                 "Open engines/%s in any image viewer to see it.",
                 c->file, c->message, c->file);
        g_src = _strdup(buf);
    } else {
        char pathA[MAX_PATH * 2];
        snprintf(pathA, sizeof pathA, "%ls\\engines\\%s", g_root, c->file);
        wchar_t pathW[MAX_PATH * 2];
        widen(pathA, pathW, MAX_PATH * 2);
        FILE *f = _wfopen(pathW, L"rb");
        if (!f) {
            g_src = _strdup("(source file not found)");
        } else {
            fseek(f, 0, SEEK_END);
            long sz = ftell(f);
            fseek(f, 0, SEEK_SET);
            if (sz < 0 || sz > 4 * 1024 * 1024) sz = 0;
            char *raw = (char *)malloc((size_t)sz + 1);
            if (raw) {
                size_t rd = fread(raw, 1, (size_t)sz, f);
                raw[rd] = 0;
                int outLen = 0;
                int isWs = (strcmp(c->slug, "whitespace") == 0);
                g_src = transform_source(raw, (int)rd, isWs, &outLen);
                free(raw);
            }
            fclose(f);
        }
    }
    if (!g_src) g_src = _strdup("");
    g_srcV = 0;
    g_srcH = 0;
    g_srcLines = 1;
    for (char *p = g_src; *p; p++) if (*p == '\n') g_srcLines++;
}

static int src_line_height(void) { return S(17); }

static int src_visible_lines(int H) {
    (void)H;
    RECT box = src_box_rect(S(BASE_W));
    return max_i(1, (box.bottom - box.top - S(12)) / src_line_height());
}

static void src_clamp(void) {
    int vis = src_visible_lines(S(BASE_H));
    int maxV = max_i(0, g_srcLines - vis);
    if (g_srcV > maxV) g_srcV = maxV;
    if (g_srcV < 0) g_srcV = 0;
    if (g_srcH < 0) g_srcH = 0;
    if (g_srcH > 300) g_srcH = 300;
}

static void open_panel_list(void) {
    g_panel = PANEL_LIST;
    if (g_selected >= 0) set_viewing_scroll(); else g_panelTop = 0;
    InvalidateRect(g_hwnd, NULL, FALSE);
}

static void open_source(int idx) {
    g_panel = PANEL_SOURCE;
    g_viewing = idx;
    load_source(idx);
    src_clamp();
    InvalidateRect(g_hwnd, NULL, FALSE);
}

static void back_to_list(void) {
    g_panel = PANEL_LIST;
    g_srcV = 0;
    g_srcH = 0;
    if (g_viewing >= 0) set_viewing_scroll();
    InvalidateRect(g_hwnd, NULL, FALSE);
}

static void close_panel(void) {
    g_panel = PANEL_CLOSED;
    InvalidateRect(g_hwnd, NULL, FALSE);
}

static void use_viewing_engine(void) {
    if (g_viewing < 0) return;
    if (CELLS[g_viewing].kind == 0 && g_live[g_viewing]) {
        g_selected = g_viewing;
        g_showChip = 0;
        close_panel();
    }
}

/* ── drawing: header (always visible) ────────────────────────────────────── */

static void draw_header(HDC dc, int W) {
    draw_text(dc, S(M), S(8), W - S(M) * 2 - S(160), S(28), g_msg_brand, fBrand, COL_FG, DT_LEFT | DT_VCENTER | DT_SINGLELINE);

    RECT ab = about_button_rect(W);
    int aboutOpen = (g_panel == PANEL_ABOUT);
    frame_rect(dc, ab, aboutOpen ? COL_ACCENT : COL_FG);
    draw_text_in(dc, ab, "ABOUT", fSmallB, aboutOpen ? COL_ACCENT : COL_FG, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

    RECT lb = lang_button_rect(W);
    int open = (g_panel == PANEL_LIST || g_panel == PANEL_SOURCE);
    frame_rect(dc, lb, open ? COL_ACCENT : COL_FG);
    draw_text_in(dc, lb, open ? "CLOSE" : "LANGUAGES", fSmallB, open ? COL_ACCENT : COL_FG, DT_CENTER | DT_VCENTER | DT_SINGLELINE);
}

/* ── drawing: main calculator ────────────────────────────────────────────── */

static void draw_main(HDC dc, int W, int H) {
    (void)H;
    /* display */
    RECT dr = display_rect(W);
    frame_rect(dc, dr, COL_FG);

    draw_text(dc, dr.left + S(10), dr.top + S(7), dr.right - dr.left - S(160), S(18), g_expr, fMono, COL_FG,
              DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);
    if (g_showChip && g_chip[0]) {
        char chip[96];
        snprintf(chip, sizeof chip, "via %s", g_chip);
        draw_text(dc, dr.right - S(160), dr.top + S(7), S(150), S(18), chip, fMono, COL_ACCENT,
                  DT_RIGHT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);
    }

    const char *shown = g_error ? "Error" : g_display;
    HFONT rf = strlen(shown) > 13 ? fResultS : fResult;
    const char *big = g_busy ? "..." : shown;
    draw_text(dc, dr.left + S(10), dr.top + S(32), dr.right - dr.left - S(20), S(58), big, rf,
              g_error ? COL_ACCENT : COL_FG, DT_RIGHT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);

    draw_text(dc, dr.left + S(10), dr.bottom - S(27), dr.right - dr.left - S(140), S(18), g_status, fSmall,
              g_statusError ? COL_ACCENT : COL_FG, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);
    if (g_statusFrom[0]) {
        char from[160];
        snprintf(from, sizeof from, "from %s", g_statusFrom);
        draw_text(dc, dr.right - S(170), dr.bottom - S(27), S(160), S(18), from, fMonoS, COL_FG,
                  DT_RIGHT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);
    }

    /* keypad */
    for (int i = 0; i < 20; i++) {
        RECT kr = key_rect(W, i);
        const KeyDef *k = &KEYS[i];
        int isOp = (k->type == KEY_OP);
        int isEq = (k->type == KEY_EQUALS);
        int pressed = (i == g_pressedKey);
        COLORREF textCol = COL_FG;
        if (isEq) {
            fill_rect(dc, kr, pressed ? COL_FG : COL_ACCENT);
            textCol = COL_BG;
        } else if (pressed) {
            fill_rect(dc, kr, isOp ? COL_ACCENT : COL_FG);
            textCol = COL_BG;
        } else {
            frame_rect(dc, kr, isOp ? COL_ACCENT : COL_FG);
            textCol = isOp ? COL_ACCENT : COL_FG;
        }
        HFONT kf = (k->type == KEY_CLEAR || k->type == KEY_BACK || k->type == KEY_NEGATE || k->type == KEY_PERCENT) ? fKeyFn : fKey;
        draw_text_in(dc, kr, k->label, kf, textCol, DT_CENTER | DT_VCENTER | DT_SINGLELINE);
    }

    /* hint row: ArnoldC says "Keyboard ready"; in an error state Unlambda says "Press AC to clear" */
    draw_text(dc, S(M), S(489), S(190), S(16), g_error ? g_msg_pressac : g_msg_keyboard, fSmall,
              g_error ? COL_ACCENT : COL_FG, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);
    draw_text(dc, W / 2 - S(40), S(489), W / 2 - S(M) + S(40), S(16), "F2 = languages", fMonoS, COL_FG,
              DT_RIGHT | DT_VCENTER | DT_SINGLELINE);

    /* history */
    for (int i = 0; i < g_histCount; i++) {
        int y = S(512) + i * S(21);
        draw_text(dc, S(M), y, W - 2 * S(M) - S(112), S(19), g_hist[i].text, fMonoS,
                  g_hist[i].isError ? COL_ACCENT : COL_FG, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);
        draw_text(dc, W - S(M) - S(110), y, S(110), S(19), g_hist[i].engine, fMonoS, COL_ACCENT,
                  DT_RIGHT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);
    }
    if (g_histCount == 0) {
        draw_text(dc, S(M), S(512), W - 2 * S(M), S(19), g_msg_tagline, fMonoS, COL_ACCENT,
                  DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);
    }
}

/* ── drawing: language list panel ────────────────────────────────────────── */

static int list_row_h(void) { return S(22); }

static int list_visible_rows(int W) {
    RECT lr = list_rect(W);
    return max_i(1, (lr.bottom - lr.top - 2) / list_row_h());
}

static void draw_panel_list(HDC dc, int W, int H) {
    (void)H;
    char tmp[256];
    draw_text(dc, S(M), S(42), S(240), S(22), g_msg_made, fH1, COL_FG, DT_LEFT | DT_VCENTER | DT_SINGLELINE);
    snprintf(tmp, sizeof tmp, "%d/%d live", g_liveEngineCount + g_liveMessageCount, CELL_COUNT);
    draw_text(dc, W - S(M) - S(120), S(42), S(120), S(22), tmp, fMonoS, COL_ACCENT, DT_RIGHT | DT_VCENTER | DT_SINGLELINE);

    RECT lr = list_rect(W);
    frame_rect(dc, lr, COL_FG);
    int rowH = list_row_h();
    int vis = list_visible_rows(W);
    int total = 1 + CELL_COUNT;
    int maxTop = max_i(0, total - vis);
    if (g_panelTop > maxTop) g_panelTop = maxTop;
    if (g_panelTop < 0) g_panelTop = 0;

    RECT inner = { lr.left + 1, lr.top + 1, lr.right - 1, lr.bottom - 1 };
    int savedClip = SaveDC(dc);
    IntersectClipRect(dc, inner.left, inner.top, inner.right, inner.bottom);

    for (int r = 0; r < vis; r++) {
        int item = g_panelTop + r;
        if (item >= total) break;
        RECT rr = { inner.left, inner.top + r * rowH, inner.right, inner.top + (r + 1) * rowH };
        int inverted = 0;
        if (item == 0) {
            inverted = (g_selected < 0);
            if (inverted) fill_rect(dc, rr, COL_FG);
            COLORREF fg = inverted ? COL_BG : COL_FG;
            COLORREF ac = inverted ? COL_BG : COL_ACCENT;
            RECT sq = { rr.left + S(8), rr.top + (rowH - S(6)) / 2, rr.left + S(8) + S(6), rr.top + (rowH - S(6)) / 2 + S(6) };
            fill_rect(dc, sq, ac);
            draw_text(dc, rr.left + S(20), rr.top, S(120), rowH, "AUTO", fBodyB, fg, DT_LEFT | DT_VCENTER | DT_SINGLELINE);
            snprintf(tmp, sizeof tmp, "random of %d live engines", g_liveEngineCount);
            draw_text(dc, rr.right - S(200), rr.top, S(194), rowH, tmp, fMonoS, fg, DT_RIGHT | DT_VCENTER | DT_SINGLELINE);
        } else {
            int idx = item - 1;
            const CellDef *c = &CELLS[idx];
            inverted = (g_selected == idx);
            if (inverted) fill_rect(dc, rr, COL_FG);
            COLORREF fg = inverted ? COL_BG : COL_FG;
            COLORREF ac = inverted ? COL_BG : COL_ACCENT;
            RECT sq = { rr.left + S(8), rr.top + (rowH - S(6)) / 2, rr.left + S(8) + S(6), rr.top + (rowH - S(6)) / 2 + S(6) };
            if (g_live[idx]) fill_rect(dc, sq, ac);
            else frame_rect(dc, sq, fg);
            snprintf(tmp, sizeof tmp, "%03d  %s", c->id, c->name);
            draw_text(dc, rr.left + S(20), rr.top, S(160), rowH, tmp, fBody, (c->kind == 0 && !g_live[idx]) ? fg : fg,
                      DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);
            if (c->kind == 1) {
                draw_text(dc, rr.left + S(176), rr.top, rr.right - rr.left - S(182), rowH, c->message, fMonoS,
                          inverted ? COL_BG : COL_FG, DT_RIGHT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);
            } else {
                draw_text(dc, rr.right - S(60), rr.top, S(54), rowH, g_live[idx] ? "live" : "off", fMonoS,
                          g_live[idx] ? ac : fg, DT_RIGHT | DT_VCENTER | DT_SINGLELINE);
            }
        }
    }
    RestoreDC(dc, savedClip);

    /* footer hints */
    draw_text(dc, S(M), S(554), W - 2 * S(M), S(18),
              "Click a row to read its source. AUTO picks a random engine.",
              fSmall, COL_FG, DT_LEFT | DT_VCENTER | DT_SINGLELINE);
    draw_text(dc, S(M), S(574), W - 2 * S(M), S(18),
              "Wheel or Up/Down: scroll    F2 or Esc: close",
              fSmall, COL_FG, DT_LEFT | DT_VCENTER | DT_SINGLELINE);
}

/* ── drawing: source panel ───────────────────────────────────────────────── */

static void draw_panel_source(HDC dc, int W, int H) {
    (void)H;
    if (g_viewing < 0) return;
    const CellDef *c = &CELLS[g_viewing];
    char tmp[512];
    snprintf(tmp, sizeof tmp, "%03d  %s", c->id, c->name);
    draw_text(dc, S(M), S(41), W - 2 * S(M) - S(70), S(24), tmp, fH1, COL_FG, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);

    RECT bb = back_rect(W);
    frame_rect(dc, bb, COL_FG);
    draw_text_in(dc, bb, "BACK", fSmallB, COL_FG, DT_CENTER | DT_VCENTER | DT_SINGLELINE);

    int canUse = (c->kind == 0 && g_live[g_viewing]);
    if (canUse) {
        RECT ub = use_rect(W);
        fill_rect(dc, ub, COL_ACCENT);
        draw_text_in(dc, ub, "USE", fSmallB, COL_BG, DT_CENTER | DT_VCENTER | DT_SINGLELINE);
    }

    snprintf(tmp, sizeof tmp, "%s  -  %s  -  %d lines  -  1.00%%", c->file, c->kind == 0 ? "engine" : "message", TARGET_LINES);
    draw_text(dc, S(M), S(68), W - 2 * S(M), S(16), tmp, fMonoS, COL_FG, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);

    int live = g_live[g_viewing];
    if (c->kind == 1) {
        snprintf(tmp, sizeof tmp, "MESSAGE CELL  -  prints \"%s\"  [%s]", c->message, live ? "live" : "expected text");
    } else if (live) {
        snprintf(tmp, sizeof tmp, "LIVE  -  Enter or USE: use this engine    Left/Right: scroll");
    } else {
        snprintf(tmp, sizeof tmp, "DORMANT  -  no runnable toolchain on this machine");
    }
    draw_text(dc, S(M), S(85), W - 2 * S(M), S(17), tmp, fSmallB, live ? COL_ACCENT : COL_FG, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);

    RECT box = src_box_rect(W);
    frame_rect(dc, box, COL_FG);
    int lh = src_line_height();

    /* locate first line */
    const char *line = g_src;
    int lineNo = 0;
    while (line && *line && lineNo < g_srcV) {
        const char *nl = strchr(line, '\n');
        if (!nl) { line = NULL; break; }
        line = nl + 1;
        lineNo++;
    }

    int savedSrc = SaveDC(dc);
    IntersectClipRect(dc, box.left + 2, box.top + 2, box.right - 2, box.bottom - 2);
    int y = box.top + S(6);
    while (line && *line && y + lh <= box.bottom - 2) {
        const char *nl = strchr(line, '\n');
        int len = nl ? (int)(nl - line) : (int)strlen(line);
        int start = g_srcH < len ? g_srcH : len;
        while (start < len && ((unsigned char)line[start] & 0xC0) == 0x80) start++;
        if (start < len) {
            char lbuf[1024];
            int cl = len - start;
            if (cl > (int)sizeof lbuf - 1) cl = (int)sizeof lbuf - 1;
            memcpy(lbuf, line + start, (size_t)cl);
            lbuf[cl] = 0;
            draw_text(dc, box.left + S(8), y, box.right - box.left - S(16), lh, lbuf, fCode, COL_FG, DT_LEFT | DT_TOP | DT_SINGLELINE);
        }
        if (!nl) break;
        line = nl + 1;
        y += lh;
    }
    RestoreDC(dc, savedSrc);

    /* footer note */
    char note[1400];
    if (c->note[0]) snprintf(note, sizeof note, "%s", c->note);
    else if (c->esoteric[0]) snprintf(note, sizeof note, "Line count: %s Credited at the 40-line cell size so its share stays 1.00%%.", c->esoteric);
    else if (c->kind == 1) snprintf(note, sizeof note, "This cell prints \"%s\" - a phrase the calculator interface displays.", c->message);
    else note[0] = 0;
    if (note[0]) {
        char full[1500];
        snprintf(full, sizeof full, "%s", note);
        draw_text(dc, S(M), S(553), W - 2 * S(M), S(58), full, fSmall, COL_FG, DT_LEFT | DT_TOP | DT_WORDBREAK | DT_END_ELLIPSIS);
    }
}

/* ── drawing: about panel ────────────────────────────────────────────────── */

static void draw_panel_about(HDC dc, int W, int H) {
    (void)H;
    char tmp[400];
    int x = S(M), w = W - 2 * S(M);
    draw_text(dc, x, S(44), w, S(24), g_msg_welcome, fH1, COL_FG, DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);

    static const char *body[] = {
        "A flat, three-colour calculator with one stubborn idea:",
        "every calculation is computed by a real program written",
        "in another language.",
        "",
        "84 arithmetic engines implement the same stdin/stdout",
        "contract (\"a op b\" in, number or ERR out) and each is",
        "exactly 40 logical lines long. 16 esoteric message cells",
        "print the interface's own phrases: the divide-by-zero",
        "error comes from Brainfuck, \"Cleared\" from LOLCODE,",
        "the wordmark from 05AB1E, this greeting from INTERCAL",
        "and Malbolge."
    };
    int y = S(76);
    for (size_t i = 0; i < sizeof body / sizeof body[0]; i++) {
        if (body[i][0]) draw_text(dc, x, y, w, S(18), body[i], fBody, COL_FG, DT_LEFT | DT_VCENTER | DT_SINGLELINE);
        y += S(18);
    }
    y += S(6);
    RECT rule = { x, y, x + w, y + 1 };
    fill_rect(dc, rule, COL_FG);
    y += S(12);
    snprintf(tmp, sizeof tmp, "%d / %d cells runnable here right now.", g_liveEngineCount + g_liveMessageCount, CELL_COUNT);
    draw_text(dc, x, y, w, S(18), tmp, fBodyB, COL_ACCENT, DT_LEFT | DT_VCENTER | DT_SINGLELINE);
    y += S(20);
    snprintf(tmp, sizeof tmp, "Every language owns 1.00%%: 100 x %d = %d lines.", TARGET_LINES, CELL_COUNT * TARGET_LINES);
    draw_text(dc, x, y, w, S(18), tmp, fBody, COL_FG, DT_LEFT | DT_VCENTER | DT_SINGLELINE);
    y += S(30);
    rule = (RECT){ x, y, x + w, y + 1 };
    fill_rect(dc, rule, COL_FG);
    y += S(16);
    draw_text(dc, x, y, w, S(34), g_msg_hello, fHello, COL_ACCENT, DT_LEFT | DT_VCENTER | DT_SINGLELINE);
    y += S(36);
    snprintf(tmp, sizeof tmp, "spoken by %s", g_msg_hello_from);
    draw_text(dc, x, y, w, S(18), tmp, fMonoS, COL_FG, DT_LEFT | DT_VCENTER | DT_SINGLELINE);
    y += S(24);
    draw_text(dc, x, y, w, S(22), g_msg_tagline, fHello, COL_ACCENT, DT_LEFT | DT_VCENTER | DT_SINGLELINE);

    int fy = S(552);
    rule = (RECT){ x, fy, x + w, fy + 1 };
    fill_rect(dc, rule, COL_FG);
    snprintf(tmp, sizeof tmp, "%s - the shell is harness code; the 100 cells live in engines/.", g_msg_goodbye);
    draw_text(dc, x, fy + S(8), w, S(34), tmp, fSmall, COL_FG, DT_LEFT | DT_TOP | DT_WORDBREAK);
    draw_text(dc, x, S(594), w, S(16), "F2 or Esc: close", fSmall, COL_FG, DT_LEFT | DT_VCENTER | DT_SINGLELINE);
}

/* ── window procedure ────────────────────────────────────────────────────── */

static void toggle_panel(void) {
    if (g_panel == PANEL_CLOSED) open_panel_list();
    else close_panel();
}

static void toggle_about(void) {
    if (g_panel == PANEL_ABOUT) close_panel();
    else { g_panel = PANEL_ABOUT; InvalidateRect(g_hwnd, NULL, FALSE); }
}

static void flash_key(int idx) {
    if (idx < 0 || idx >= 20) return;
    g_pressedKey = idx;
    SetTimer(g_hwnd, TIMER_PRESS, 90, NULL);
    InvalidateRect(g_hwnd, NULL, FALSE);
}

static int digit_to_key(int d) {
    static const int map[10] = { 17, 12, 13, 14, 8, 9, 10, 4, 5, 6 };
    return (d >= 0 && d <= 9) ? map[d] : -1;
}

static void on_keydown(WPARAM vk) {
    int ctrl = (GetKeyState(VK_CONTROL) & 0x8000) != 0;

    if (vk == VK_F2) {
        if (g_panel == PANEL_ABOUT) close_panel();
        else toggle_panel();
        return;
    }

    if (g_panel == PANEL_ABOUT) {
        if (vk == VK_ESCAPE) close_panel();
        return;
    }

    if (g_panel == PANEL_LIST) {
        int vis = list_visible_rows(S(BASE_W));
        if (vk == VK_ESCAPE) { close_panel(); return; }
        if (vk == VK_DOWN) g_panelTop++;
        else if (vk == VK_UP) g_panelTop--;
        else if (vk == VK_NEXT) g_panelTop += vis - 1;
        else if (vk == VK_PRIOR) g_panelTop -= vis - 1;
        else if (vk == VK_HOME) g_panelTop = 0;
        else if (vk == VK_END) g_panelTop = 1 + CELL_COUNT;
        InvalidateRect(g_hwnd, NULL, FALSE);
        return;
    }

    if (g_panel == PANEL_SOURCE) {
        if (vk == VK_ESCAPE || vk == VK_BACK) { back_to_list(); return; }
        if (vk == VK_RETURN) { use_viewing_engine(); return; }
        if (vk == VK_DOWN) g_srcV++;
        else if (vk == VK_UP) g_srcV--;
        else if (vk == VK_NEXT) g_srcV += src_visible_lines(S(BASE_H)) - 1;
        else if (vk == VK_PRIOR) g_srcV -= src_visible_lines(S(BASE_H)) - 1;
        else if (vk == VK_RIGHT) g_srcH += 4;
        else if (vk == VK_LEFT) g_srcH -= 4;
        else if (vk == VK_HOME) g_srcH = 0;
        src_clamp();
        InvalidateRect(g_hwnd, NULL, FALSE);
        return;
    }

    if (ctrl && vk == 'C') { copy_display(); return; }
    if (g_busy) return;
    int shift = (GetKeyState(VK_SHIFT) & 0x8000) != 0;

    if (vk >= '0' && vk <= '9' && !shift) { int k = digit_to_key((int)vk - '0'); flash_key(k); input_digit((char)vk); return; }
    if (vk >= VK_NUMPAD0 && vk <= VK_NUMPAD9) { int d = (int)vk - VK_NUMPAD0; flash_key(digit_to_key(d)); input_digit((char)('0' + d)); return; }
    if (shift && vk == '8') { flash_key(7); set_operator('*'); return; }

    switch (vk) {
        case VK_RETURN:    flash_key(19); equals_pressed(); break;
        case VK_BACK:      flash_key(1);  backspace(); break;
        case VK_ESCAPE:
        case VK_DELETE:    flash_key(0);  clear_all(); break;
        case VK_DECIMAL:   flash_key(18); input_dot(); break;
        case VK_ADD:       flash_key(15); set_operator('+'); break;
        case VK_SUBTRACT:  flash_key(11); set_operator('-'); break;
        case VK_MULTIPLY:  flash_key(7);  set_operator('*'); break;
        case VK_DIVIDE:    flash_key(3);  set_operator('/'); break;
        case VK_OEM_PLUS:
            if (shift) { flash_key(15); set_operator('+'); }
            else { flash_key(19); equals_pressed(); }
            break;
        case VK_OEM_MINUS: flash_key(11); set_operator('-'); break;
        case VK_OEM_PERIOD:
        case VK_OEM_COMMA: flash_key(18); input_dot(); break;
        case VK_OEM_2:     flash_key(3);  set_operator('/'); break;
        default:
            if (vk == '=' || vk == '+' || vk == '-') { flash_key(vk == '=' ? 19 : vk == '+' ? 15 : 11); if (vk == '=') equals_pressed(); else set_operator((char)vk); }
            else if (vk == '*' || vk == 'x' || vk == 'X') { flash_key(7); set_operator('*'); }
            else if (vk == '/') { flash_key(3); set_operator('/'); }
            else if (vk == '^') { set_operator('^'); }
            else if (vk == '.' || vk == ',') { flash_key(18); input_dot(); }
            else if (vk == '%') { flash_key(2); unary_pressed(K_PERCENT); }
            else if (vk == 'n' || vk == 'N') { flash_key(16); unary_pressed(K_NEGATE); }
            else if (vk == 'c' || vk == 'C') { flash_key(0); clear_all(); }
            break;
    }
}

static void on_lbutton_down(int mx, int my) {
    int W = S(BASE_W);
    RECT lb = lang_button_rect(W);
    if (pt_in(lb, mx, my)) { toggle_panel(); return; }
    RECT ab = about_button_rect(W);
    if (pt_in(ab, mx, my)) { toggle_about(); return; }

    if (g_panel == PANEL_CLOSED) {
        if (g_busy) return;
        RECT dr = display_rect(W);
        if (pt_in(dr, mx, my)) { copy_display(); return; }
        for (int i = 0; i < 20; i++) {
            RECT kr = key_rect(W, i);
            if (pt_in(kr, mx, my)) { flash_key(i); perform_key(i); return; }
        }
    } else if (g_panel == PANEL_LIST) {
        RECT lr = list_rect(W);
        if (pt_in(lr, mx, my)) {
            int rowH = list_row_h();
            int row = (my - lr.top - 1) / rowH;
            if (row < 0) return;
            int item = g_panelTop + row;
            if (item > CELL_COUNT) return;
            if (item == 0) { g_selected = -1; g_showChip = 0; close_panel(); return; }
            open_source(item - 1);
        }
    } else if (g_panel == PANEL_SOURCE) {
        RECT bb = back_rect(W);
        if (pt_in(bb, mx, my)) { back_to_list(); return; }
        if (g_viewing >= 0 && CELLS[g_viewing].kind == 0 && g_live[g_viewing]) {
            RECT ub = use_rect(W);
            if (pt_in(ub, mx, my)) { use_viewing_engine(); return; }
        }
    }
}

static LRESULT CALLBACK wnd_proc(HWND hwnd, UINT msg, WPARAM wp, LPARAM lp) {
    switch (msg) {
        case WM_CREATE:
            g_hwnd = hwnd;
            create_fonts();
            return 0;

        case WM_DESTROY:
            free_source();
            destroy_fonts();
            PostQuitMessage(0);
            return 0;

        case WM_ERASEBKGND:
            return 1;

        case WM_PAINT: {
            PAINTSTRUCT ps;
            HDC dc = BeginPaint(hwnd, &ps);
            RECT cr;
            GetClientRect(hwnd, &cr);
            int W = cr.right, H = cr.bottom;
            HDC mem = CreateCompatibleDC(dc);
            HBITMAP bmp = CreateCompatibleBitmap(dc, W, H);
            HGDIOBJ ob = SelectObject(mem, bmp);
            HBRUSH bg = CreateSolidBrush(COL_BG);
            FillRect(mem, &cr, bg);
            DeleteObject(bg);

            draw_header(mem, W);
            if (g_panel == PANEL_LIST) draw_panel_list(mem, W, H);
            else if (g_panel == PANEL_SOURCE) draw_panel_source(mem, W, H);
            else if (g_panel == PANEL_ABOUT) draw_panel_about(mem, W, H);
            else draw_main(mem, W, H);

            BitBlt(dc, 0, 0, W, H, mem, 0, 0, SRCCOPY);
            SelectObject(mem, ob);
            DeleteObject(bmp);
            DeleteDC(mem);
            EndPaint(hwnd, &ps);
            return 0;
        }

        case WM_LBUTTONDOWN:
            on_lbutton_down((int)(short)LOWORD(lp), (int)(short)HIWORD(lp));
            return 0;

        case WM_MOUSEWHEEL: {
            int delta = (int)(short)HIWORD(wp);
            int steps = delta / WHEEL_DELTA;
            if (g_panel == PANEL_LIST) {
                g_panelTop -= steps * 3;
                InvalidateRect(hwnd, NULL, FALSE);
            } else if (g_panel == PANEL_SOURCE) {
                g_srcV -= steps * 3;
                src_clamp();
                InvalidateRect(hwnd, NULL, FALSE);
            }
            return 0;
        }

        case WM_KEYDOWN:
            on_keydown(wp);
            return 0;

        case WM_TIMER:
            if (wp == TIMER_PRESS) {
                KillTimer(hwnd, TIMER_PRESS);
                g_pressedKey = -1;
                InvalidateRect(hwnd, NULL, FALSE);
            } else if (wp == TIMER_STATUS) {
                KillTimer(hwnd, TIMER_STATUS);
                default_status();
                InvalidateRect(hwnd, NULL, FALSE);
            }
            return 0;

        case WM_APP_DONE: {
            Job *j = (Job *)wp;
            char *out = (char *)lp;
            if (j && out) on_calc_done(j, out);
            free(out);
            free(j);
            return 0;
        }

        case WM_GETMINMAXINFO: {
            MINMAXINFO *mmi = (MINMAXINFO *)lp;
            RECT r = { 0, 0, S(BASE_W), S(BASE_H) };
            DWORD style = (DWORD)GetWindowLongPtrW(hwnd, GWL_STYLE);
            DWORD ex = (DWORD)GetWindowLongPtrW(hwnd, GWL_EXSTYLE);
            AdjustWindowRectEx(&r, style, FALSE, ex);
            mmi->ptMinTrackSize.x = r.right - r.left;
            mmi->ptMinTrackSize.y = r.bottom - r.top;
            mmi->ptMaxTrackSize.x = r.right - r.left;
            mmi->ptMaxTrackSize.y = r.bottom - r.top;
            return 0;
        }
    }
    return DefWindowProcW(hwnd, msg, wp, lp);
}

/* ── entry point ─────────────────────────────────────────────────────────── */

static void init_paths(void) {
    wchar_t exe[MAX_PATH];
    DWORD n = GetModuleFileNameW(NULL, exe, MAX_PATH);
    if (n == 0 || n >= MAX_PATH) exe[0] = 0;
    wcscpy(g_root, exe);
    wchar_t *slash = wcsrchr(g_root, L'\\');
    if (slash) *slash = 0;

    _snwprintf(g_bridge, MAX_PATH, L"%ls\\scripts\\engine-bridge.mjs", g_root);
    wchar_t cache[MAX_PATH];
    _snwprintf(cache, MAX_PATH, L"%ls\\.cache", g_root);
    CreateDirectoryW(cache, NULL);
    _snwprintf(g_tmpDir, MAX_PATH, L"%ls\\tmp", cache);
    CreateDirectoryW(g_tmpDir, NULL);
    _snwprintf(g_tmpOut, MAX_PATH, L"%ls\\bridge_out.txt", g_tmpDir);

    wchar_t nodeBuf[MAX_PATH];
    DWORD r = SearchPathW(NULL, L"node.exe", NULL, MAX_PATH, nodeBuf, NULL);
    if (r > 0 && r < MAX_PATH) wcscpy(g_node, nodeBuf);

    if (!g_node[0]) {
        snprintf(g_backendError, sizeof g_backendError, "Node.js not found on PATH - it is needed to run the language cells");
        return;
    }
    if (GetFileAttributesW(g_bridge) == INVALID_FILE_ATTRIBUTES) {
        snprintf(g_backendError, sizeof g_backendError, "scripts/engine-bridge.mjs not found next to 100calc.exe");
        return;
    }
    g_backendOk = 1;
}

int WINAPI WinMain(HINSTANCE hInst, HINSTANCE hPrev, LPSTR cmdLine, int nShow) {
    (void)hPrev;
    (void)cmdLine;

    SetProcessDPIAware();
    srand((unsigned)GetTickCount() ^ (unsigned)GetCurrentProcessId());
    HDC sdc = GetDC(NULL);
    if (sdc) {
        int dpi = GetDeviceCaps(sdc, LOGPIXELSX);
        if (dpi >= 96) g_dpi = dpi;
        ReleaseDC(NULL, sdc);
    }

    init_paths();
    if (g_backendOk) {
        load_messages();
        load_state();
    } else {
        set_status(g_backendError, "", 1);
    }
    if (!g_backendOk) g_statusError = 1;
    else default_status();

    WNDCLASSEXW wc;
    memset(&wc, 0, sizeof wc);
    wc.cbSize = sizeof wc;
    wc.style = CS_HREDRAW | CS_VREDRAW;
    wc.lpfnWndProc = wnd_proc;
    wc.hInstance = hInst;
    wc.hCursor = LoadCursorW(NULL, IDC_ARROW);
    wc.hbrBackground = CreateSolidBrush(COL_BG);
    wc.lpszClassName = L"100CalcWnd";

    /* Application icon (desktop/100calc.ico, compiled in as resource ID 1). */
    HICON hIconBig = (HICON)LoadImageW(hInst, MAKEINTRESOURCEW(IDI_APP_ICON), IMAGE_ICON,
                                       GetSystemMetrics(SM_CXICON), GetSystemMetrics(SM_CYICON), LR_DEFAULTCOLOR);
    HICON hIconSmall = (HICON)LoadImageW(hInst, MAKEINTRESOURCEW(IDI_APP_ICON), IMAGE_ICON,
                                         GetSystemMetrics(SM_CXSMICON), GetSystemMetrics(SM_CYSMICON), LR_DEFAULTCOLOR);
    wc.hIcon = hIconBig;
    wc.hIconSm = hIconSmall;
    RegisterClassExW(&wc);

    DWORD style = WS_OVERLAPPED | WS_CAPTION | WS_SYSMENU | WS_MINIMIZEBOX;
    RECT wr = { 0, 0, S(BASE_W), S(BASE_H) };
    AdjustWindowRectEx(&wr, style, FALSE, 0);
    int ww = wr.right - wr.left, wh = wr.bottom - wr.top;

    RECT work;
    SystemParametersInfoW(SPI_GETWORKAREA, 0, &work, 0);
    int x = work.left + ((work.right - work.left) - ww) / 2;
    int y = work.top + ((work.bottom - work.top) - wh) / 2;

    HWND hwnd = CreateWindowExW(0, L"100CalcWnd", L"100Calc", style, x, y, ww, wh, NULL, NULL, hInst, NULL);
    if (!hwnd) return 1;

    if (hIconBig) SendMessageW(hwnd, WM_SETICON, ICON_BIG, (LPARAM)hIconBig);
    if (hIconSmall) SendMessageW(hwnd, WM_SETICON, ICON_SMALL, (LPARAM)hIconSmall);

    ShowWindow(hwnd, nShow);

    /* Dark title bar on Windows 10 1809+ / Windows 11 so the frame matches the palette. */
    BOOL darkTitle = TRUE;
    if (FAILED(DwmSetWindowAttribute(hwnd, 20, &darkTitle, sizeof darkTitle)))
        DwmSetWindowAttribute(hwnd, 19, &darkTitle, sizeof darkTitle);

    UpdateWindow(hwnd);

    MSG msg;
    while (GetMessageW(&msg, NULL, 0, 0) > 0) {
        TranslateMessage(&msg);
        DispatchMessageW(&msg);
    }
    return (int)msg.wParam;
}
