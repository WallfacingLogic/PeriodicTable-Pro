#include "applog.h"

#include <QCoreApplication>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QFont>
#include <QFontDatabase>
#include <QFontInfo>
#include <QMutex>
#include <QMutexLocker>
#include <QRawFont>
#include <QStandardPaths>
#include <QStringConverter>
#include <QSysInfo>
#include <QTextStream>

#include <cstdio>
#include <cstdlib>
#include <cstring>

#ifdef Q_OS_WIN
#  include <windows.h>
#else
#  include <execinfo.h>
#  include <signal.h>
#  include <unistd.h>
#endif

namespace {

constexpr qint64 kMaxLogBytes = 2 * 1024 * 1024;  // 超过 2MB 轮转
constexpr qint64 kKeepTailBytes = 512 * 1024;     // 轮转时保留尾部

QMutex &logMutex() { static QMutex m; return m; }
QFile &logFile() { static QFile f; return f; }
QTextStream &logStream() { static QTextStream s; return s; }
bool &ready() { static bool r = false; return r; }
PTLog::Level &minLevel() { static PTLog::Level l = PTLog::Info; return l; }
QString &cachedPath() { static QString p; return p; }

// 候选路径按优先级排列；逐级回退直到可写
QStringList candidatePaths()
{
    QStringList l;
    const QString env = qEnvironmentVariable("PT_LOG_FILE");
    if (!env.isEmpty()) l << env;

    const QString xdg = qEnvironmentVariable("XDG_CACHE_HOME");
    if (!xdg.isEmpty()) l << xdg + "/periodic-table/app.log";

    const QString cache = QStandardPaths::writableLocation(QStandardPaths::CacheLocation);
    if (!cache.isEmpty() && cache != xdg) l << cache + "/periodic-table/app.log";

    if (!QDir::homePath().isEmpty() && QDir::homePath() != QLatin1String("/"))
        l << QDir::homePath() + "/.cache/periodic-table/app.log";

    const QString appDir = QCoreApplication::instance()
                               ? QCoreApplication::applicationDirPath()
                               : QString();
    if (!appDir.isEmpty()) l << appDir + "/logs/app.log";

#ifndef Q_OS_WIN
    l << QStringLiteral("/tmp/periodic-table-%1/app.log").arg(int(::getuid()));
#else
    l << QStringLiteral("/tmp/periodic-table/app.log");
#endif

    l.removeDuplicates();
    l.removeAll(QString());
    return l;
}

bool openPath(const QString &path)
{
    const QFileInfo fi(path);
    if (!QDir().mkpath(fi.absolutePath())) return false;

    // 轮转：日志过大时只保留尾部，避免无限增长
    if (fi.exists() && fi.size() > kMaxLogBytes) {
        QByteArray tail;
        QFile in(path);
        if (in.open(QIODevice::ReadOnly)) {
            in.seek(fi.size() - kKeepTailBytes);
            tail = in.readAll();
            in.close();
        }
        QFile::remove(path + ".old");
        QFile::rename(path, path + ".old");
        QFile out(path);
        if (out.open(QIODevice::WriteOnly)) {
            out.write("\xE2\x80\xA6 (前段日志已轮转)\n");
            out.write(tail);
            out.close();
        }
    }

    logFile().setFileName(path);
    if (!logFile().open(QIODevice::Append | QIODevice::Text)) return false;
    logStream().setDevice(&logFile());
    logStream().setEncoding(QStringConverter::Utf8);
    cachedPath() = path;
    return true;
}

// 调用方需持锁
bool ensureOpen()
{
    if (ready()) return true;
    for (const QString &p : candidatePaths()) {
        if (openPath(p)) { ready() = true; return true; }
    }
    return false;
}

const char *levelTag(PTLog::Level lv)
{
    switch (lv) {
    case PTLog::Debug: return "DBG";
    case PTLog::Info:  return "INF";
    case PTLog::Warn:  return "WRN";
    case PTLog::Error: return "ERR";
    }
    return "???";
}

#ifdef Q_OS_WIN
LONG WINAPI winCrashHandler(EXCEPTION_POINTERS *info)
{
    const DWORD code = (info && info->ExceptionRecord) ? info->ExceptionRecord->ExceptionCode : 0;
    const void *addr = (info && info->ExceptionRecord) ? info->ExceptionRecord->ExceptionAddress : nullptr;
    PTLog::error() << QStringLiteral("[CRASH] Windows 未处理异常 code=0x%1 addr=%2")
                          .arg(quint32(code), 8, 16, QLatin1Char('0'))
                          .arg(quintptr(addr), 0, 16);
    PTLog::flush();
    return EXCEPTION_EXECUTE_HANDLER;
}
#else
void posixCrashHandler(int sig)
{
    // 崩溃处理器内只做异步信号安全的操作
    const char *name = "SIGNAL";
    switch (sig) {
    case SIGSEGV: name = "SIGSEGV(段错误)"; break;
    case SIGABRT: name = "SIGABRT(中止)"; break;
    case SIGBUS:  name = "SIGBUS(总线错误)"; break;
    case SIGFPE:  name = "SIGFPE(算术异常)"; break;
    case SIGILL:  name = "SIGILL(非法指令)"; break;
    default: break;
    }

    char head[512];
    const int n = std::snprintf(head, sizeof(head),
                               "\n[CRASH] 收到 %s (signal %d)\n栈回溯:\n", name, sig);
    if (n > 0) {
        const ssize_t w = ::write(STDERR_FILENO, head, size_t(n));
        (void)w;
    }

    void *frames[64];
    const int count = ::backtrace(frames, 64);
    ::backtrace_symbols_fd(frames, count, STDERR_FILENO);

    // 尽力再落一份到日志文件
    FILE *f = std::fopen(PTLog::logFilePath().toUtf8().constData(), "a");
    if (f) {
        if (n > 0) std::fwrite(head, 1, size_t(n), f);
        char **syms = ::backtrace_symbols(frames, count);
        if (syms) {
            for (int i = 0; i < count; ++i) std::fprintf(f, "  %s\n", syms[i]);
            std::free(syms);
        }
        std::fflush(f);
        std::fclose(f);
    }

    ::signal(sig, SIG_DFL);
    ::raise(sig);
}
#endif

} // namespace

// ---------------- 公开接口 ----------------

bool PTLog::init()
{
    QMutexLocker lk(&logMutex());
    if (ready()) return true;

    const QString lv = qEnvironmentVariable("PT_LOG_LEVEL");
    if (!lv.isEmpty()) {
        bool ok = false;
        const int v = lv.toInt(&ok);
        if (ok) minLevel() = Level(qBound(0, v, 3));
    }
    return ensureOpen();
}

void PTLog::installCrashHandler()
{
#ifdef Q_OS_WIN
    SetUnhandledExceptionFilter(winCrashHandler);
#else
    struct sigaction sa;
    std::memset(&sa, 0, sizeof(sa));
    sa.sa_handler = posixCrashHandler;
    sigemptyset(&sa.sa_mask);
    sa.sa_flags = SA_RESETHAND | SA_NODEFER;
    for (int sig : {SIGSEGV, SIGABRT, SIGBUS, SIGFPE, SIGILL})
        ::sigaction(sig, &sa, nullptr);
#endif
}

void PTLog::setLevel(Level lv) { minLevel() = lv; }
PTLog::Level PTLog::level() { return minLevel(); }
bool PTLog::isReady() { return ready(); }

void PTLog::flush()
{
    QMutexLocker lk(&logMutex());
    if (ready()) logStream().flush();
}

QString PTLog::logFilePath()
{
    if (!cachedPath().isEmpty()) return cachedPath();
    const QStringList c = candidatePaths();
    return c.isEmpty() ? QStringLiteral("(无可用日志路径)") : c.first();
}

qint64 PTLog::logFileSizeSafe()
{
    const QString p = logFilePath();
    if (p.isEmpty() || p.startsWith(QLatin1Char('('))) return 0;
    QFileInfo fi(p);
    return fi.exists() ? fi.size() : 0;
}

void PTLog::log(Level lv, const QString &msg)
{
    if (lv < minLevel()) return;
    const QString line = QStringLiteral("%1 [%2] %3\n")
                             .arg(QDateTime::currentDateTime().toString("yyyy-MM-dd HH:mm:ss.zzz"),
                                  QString::fromLatin1(levelTag(lv)), msg);
    {
        QMutexLocker lk(&logMutex());
        if (!ensureOpen()) return;
        logStream() << line;
        logStream().flush();
    }
    if (qEnvironmentVariableIsSet("PT_LOG_TO_STDERR"))
        std::fputs(line.toUtf8().constData(), stderr);
}

void PTLog::diag()
{
    info() << "==== 环境诊断 ====";
    info() << "系统:" << QSysInfo::prettyProductName()
           << "内核:" << QSysInfo::kernelVersion()
           << "架构:" << QSysInfo::currentCpuArchitecture();
#if defined(Q_OS_LINUX)
    {
        QFile osr(QStringLiteral("/etc/os-release"));
        if (osr.open(QIODevice::ReadOnly | QIODevice::Text)) {
            const QString all = QString::fromUtf8(osr.readAll());
            for (const QString &line : all.split(QLatin1Char('\n'))) {
                const QString t = line.trimmed();
                if (t.startsWith(QLatin1String("PRETTY_NAME="))
                    || t.startsWith(QLatin1String("VERSION_ID=")))
                    info() << "发行版:" << t;
            }
        }
    }
    {
        // 老系统排障最关键：实际加载的 glibc 版本
        QString glibc;
        const QFileInfo fi(QStringLiteral("/lib/x86_64-linux-gnu/libc.so.6"));
        if (fi.exists()) glibc = fi.symLinkTarget();
        info() << "libc.so.6 ->" << (glibc.isEmpty() ? QStringLiteral("(未找到)") : glibc);
        QFile f(QStringLiteral("/proc/version"));
        if (f.open(QIODevice::ReadOnly | QIODevice::Text))
            info() << "proc/version:" << QString::fromUtf8(f.readAll()).trimmed();
    }
#endif
    info() << "Qt(编译):" << QStringLiteral(QT_VERSION_STR) << "Qt(运行):" << qVersion();
    info() << "平台插件:" << qEnvironmentVariable("QT_QPA_PLATFORM")
           << "DISPLAY=" << qEnvironmentVariable("DISPLAY")
           << "WAYLAND_DISPLAY=" << qEnvironmentVariable("WAYLAND_DISPLAY")
           << "XDG_SESSION_TYPE=" << qEnvironmentVariable("XDG_SESSION_TYPE");
    info() << "程序目录:" << QCoreApplication::applicationDirPath();
    info() << "当前目录:" << QDir::currentPath() << "用户:" << qEnvironmentVariable("USER");
    info() << "日志文件:" << logFilePath();
    info() << "PT_LOG_FILE=" << qEnvironmentVariable("PT_LOG_FILE")
           << "PT_LOG_LEVEL=" << qEnvironmentVariable("PT_LOG_LEVEL");
}

void PTLog::checkFonts()
{
    // 中文缺字形时界面会全变方框，但程序不报错。这里做可判定的自检：
    // 直接问字体引擎"这个 Unicode 码位有没有字形"，比量宽度可靠
    //（CJK 字体里缺字通常也是全角宽，宽度无法区分）。
    info() << "==== 字体自检 ====";
    const QStringList fams = QFontDatabase::families();
    int cjkFam = 0;
    QStringList sample;
    for (const QString &f : fams) {
        if (f.contains("Noto", Qt::CaseInsensitive) || f.contains("CJK", Qt::CaseInsensitive)
            || f.contains("WenQuanYi", Qt::CaseInsensitive) || f.contains("Droid", Qt::CaseInsensitive)
            || f.contains("Source Han", Qt::CaseInsensitive) || f.contains("UMing", Qt::CaseInsensitive)
            || f.contains("Micro Hei", Qt::CaseInsensitive)) {
            ++cjkFam;
            if (sample.size() < 6) sample << f;
        }
    }
    info() << "可用字体族数量:" << fams.size() << "中文字体族数量:" << cjkFam;

    const QFont def;
    const QFontInfo fi(def);
    info() << "默认字体:" << fi.family() << "族=" << def.family()
           << "字号=" << fi.pixelSize() << "px";

    // 逐个码位问字体引擎是否有字形
    const QRawFont raw = QRawFont::fromFont(def);
    auto has = [&raw](uint ucs4) -> int {
        if (!raw.isValid()) return -1;  // 未知
        return raw.supportsCharacter(ucs4) ? 1 : 0;
    };
    struct Probe { const char *label; uint ucs4; };
    const Probe probes[] = {
        {"氢", 0x6C22}, {"元", 0x5143}, {"素", 0x7D20}, {"价", 0x4EF7},
    };
    int hit = 0, miss = 0, unknown = 0;
    QString detail;
    for (const Probe &p : probes) {
        const int r = has(p.ucs4);
        if (r == 1) ++hit; else if (r == 0) ++miss; else ++unknown;
        detail += QStringLiteral("%1=%2 ").arg(QString::fromUtf8(p.label),
                 r == 1 ? QStringLiteral("有") : r == 0 ? QStringLiteral("无") : QStringLiteral("?"));
    }
    info() << "字形探测:" << detail;
    // 私用区码位应当没有字形，用作反向对照
    const int priv = has(0xE000);
    info() << "对照(私用区 U+E000):" << (priv == 1 ? "有字形" : priv == 0 ? "无字形(正常)" : "未知")
           << "字形总数:" << (raw.isValid() ? raw.glyphIndexesForString(QString::fromUtf8("氢元素价")).size() : 0);

    if (!raw.isValid()) {
        warn() << "字体自检: 跳过（无法读取字体引擎信息）";
        return;
    }
    if (hit == 4 && priv == 0)
        info() << "字体自检: 通过（4/4 中文字形存在，缺字对照正常）";
    else if (hit == 0)
        error() << "字体自检: 失败（中文字形全部缺失，界面会显示方框）-> 检查 fonts/ 与 FONTCONFIG_FILE";
    else
        warn() << "字体自检: 部分缺失（" << hit << "/4）-> 部分中文可能显示为方框";

    info() << "FONTCONFIG_FILE=" << qEnvironmentVariable("FONTCONFIG_FILE")
           << "QT_QPA_FONTDIR=" << qEnvironmentVariable("QT_QPA_FONTDIR");
}

