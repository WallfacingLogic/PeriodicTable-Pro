#ifndef APPLOG_H
#define APPLOG_H

#include <QString>
#include <QFile>
#include <QTextStream>
#include <QMutex>
#include <QDateTime>
#include <QStandardPaths>
#include <QDir>

// 轻量应用日志：线程安全，写入 ~/.cache/periodic-table/app.log
// Linux 自包含包由 run.sh 设置 PT_LOG_FILE 可覆盖路径。
// 用法：PTLog::info("启动") << "detail"; 或 PTLog::log(PTLog::Info, "msg");
class PTLog {
public:
    enum Level { Debug = 0, Info = 1, Warn = 2, Error = 3 };

    static void init() {
        QMutexLocker lk(&mutex());
        if (initialized()) return;
        QString path = qEnvironmentVariable("PT_LOG_FILE");
        if (path.isEmpty()) {
            const QString base = QStandardPaths::writableLocation(QStandardPaths::CacheLocation);
            const QString dir = base.isEmpty() ? QDir::homePath() + "/.cache/periodic-table"
                                               : base + "/periodic-table";
            QDir().mkpath(dir);
            path = dir + "/app.log";
        }
        file().setFileName(path);
        if (file().open(QIODevice::Append | QIODevice::Text)) {
            stream().setDevice(&file());
            s_init = true;
            // 轮转：超过 2MB 时截断为尾部 512KB
            if (file().size() > 2 * 1024 * 1024) {
                file().close();
                QString bak = path + ".old";
                QFile::remove(bak);
                QFile::rename(path, bak);
                if (file().open(QIODevice::Append | QIODevice::Text)) {
                    stream().setDevice(&file());
                }
            }
        }
    }

    static void log(Level lv, const QString &msg) {
        QMutexLocker lk(&mutex());
        if (!initialized()) { init_locked(); }
        if (!s_init) return;
        const char *tag = lv == Debug ? "DBG" : lv == Info ? "INF" : lv == Warn ? "WRN" : "ERR";
        stream() << QDateTime::currentDateTime().toString("yyyy-MM-dd HH:mm:ss.zzz")
                 << " [" << tag << "] " << msg << "\n";
        stream().flush();
    }

    // 链式：PTLog::info("x") << " y";
    class Line {
    public:
        Line(Level lv) : m_lv(lv), m_first(true) {}
        ~Line() { PTLog::log(m_lv, m_buf); }
        template <typename T> Line &operator<<(const T &v) {
            if (!m_first) m_buf += ' ';
            m_buf += QString::number(v);
            m_first = false;
            return *this;
        }
        Line &operator<<(const QString &s) { append(s); return *this; }
        Line &operator<<(const char *s) { append(QString::fromUtf8(s)); return *this; }
    private:
        void append(const QString &s) {
            if (!m_first) m_buf += ' ';
            m_buf += s;
            m_first = false;
        }
        Level m_lv;
        bool m_first;
        QString m_buf;
    };

    static Line debug() { return Line(Debug); }
    static Line info() { return Line(Info); }
    static Line warn() { return Line(Warn); }
    static Line error() { return Line(Error); }

    static QString logFilePath() {
        if (!file().fileName().isEmpty()) return file().fileName();
        QString path = qEnvironmentVariable("PT_LOG_FILE");
        if (path.isEmpty()) {
            const QString base = QStandardPaths::writableLocation(QStandardPaths::CacheLocation);
            path = (base.isEmpty() ? QDir::homePath() + "/.cache" : base) + "/periodic-table/app.log";
        }
        return path;
    }

private:
    static bool initialized() { return s_init; }
    static void init_locked() {
        // 已持锁调用
        QString path = qEnvironmentVariable("PT_LOG_FILE");
        if (path.isEmpty()) {
            const QString base = QStandardPaths::writableLocation(QStandardPaths::CacheLocation);
            const QString dir = base.isEmpty() ? QDir::homePath() + "/.cache/periodic-table"
                                               : base + "/periodic-table";
            QDir().mkpath(dir);
            path = dir + "/app.log";
        }
        file().setFileName(path);
        if (file().open(QIODevice::Append | QIODevice::Text)) {
            stream().setDevice(&file());
            s_init = true;
        }
    }
    static QFile &file() { static QFile f; return f; }
    static QTextStream &stream() { static QTextStream s; return s; }
    static QMutex &mutex() { static QMutex m; return m; }
    static bool s_init;
};

#endif // APPLOG_H
