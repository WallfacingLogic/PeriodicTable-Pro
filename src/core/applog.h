#ifndef APPLOG_H
#define APPLOG_H

#include <QString>
#include <QStringList>

// 轻量应用日志模块（线程安全、可崩溃捕获、老系统友好）
//
// 日志路径优先级：
//   1. 环境变量 PT_LOG_FILE
//   2. $XDG_CACHE_HOME/periodic-table/app.log
//   3. $HOME/.cache/periodic-table/app.log
//   4. <可执行文件目录>/logs/app.log      （HOME 不可写的老系统/U盘场景）
//   5. /tmp/periodic-table-<uid>/app.log  （最后兜底）
//
// 环境变量：
//   PT_LOG_LEVEL     0=Debug 1=Info 2=Warn 3=Error，默认 1
//   PT_LOG_TO_STDERR 1=同时输出到 stderr（命令行排查用）
//   PT_LOG_FILE      覆盖日志文件路径（run.sh 会设置）
//
// 用法：PTLog::info() << "启动" << 123;  或  PTLog::log(PTLog::Info, "msg");
class PTLog {
public:
    enum Level { Debug = 0, Info = 1, Warn = 2, Error = 3 };

    // 初始化日志文件；重复调用安全。返回是否成功打开。
    static bool init();
    // 安装崩溃处理器（SIGSEGV/SIGABRT/SIGBUS/SIGFPE/SIGILL + Windows 未处理异常）。
    // 崩溃时把回退栈写入日志，便于在用户机器上定位老系统问题。
    static void installCrashHandler();
    // 记录一次完整环境快照（系统/Qt/glibc/显示/字体/路径），--diag 与启动时调用。
    static void diag();
    // 字体自检：判定中文字形是否真的可用（缺字时界面会全变方框但不报错）。
    static void checkFonts();

    static void log(Level lv, const QString &msg);
    static void setLevel(Level lv);
    static Level level();
    static void flush();

    static QString logFilePath();
    // 当前日志文件字节数；文件不存在时返回 0。
    // 用于 --diag 只输出本次运行新增的内容，避免打印上一次运行的旧记录。
    static qint64 logFileSizeSafe();
    static bool isReady();

    // 链式：PTLog::info() << "x" << 1;
    class Line {
    public:
        explicit Line(Level lv) : m_lv(lv) {}
        ~Line() { PTLog::log(m_lv, m_buf); }
        Line &operator<<(const QString &s) { append(s); return *this; }
        Line &operator<<(const char *s) { append(QString::fromUtf8(s)); return *this; }
        Line &operator<<(const QByteArray &s) { append(QString::fromUtf8(s)); return *this; }
        // 列表要放在模板之前显式匹配，否则会被当成数字去 QString::number
        Line &operator<<(const QStringList &l) { append(l.join(QLatin1Char(' '))); return *this; }
        template <typename T> Line &operator<<(const T &v) {
            append(QString::number(v));
            return *this;
        }
    private:
        void append(const QString &s) {
            if (!m_buf.isEmpty()) m_buf += ' ';
            m_buf += s;
        }
        Level m_lv;
        QString m_buf;
    };

    static Line debug() { return Line(Debug); }
    static Line info()  { return Line(Info); }
    static Line warn()  { return Line(Warn); }
    static Line error() { return Line(Error); }
};

#endif // APPLOG_H
