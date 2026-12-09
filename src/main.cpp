#include <QApplication>
#include <QIcon>
#include <QPixmap>
#include <QTimer>
#include <QStringList>
#include <QSysInfo>
#include <QDir>
#include <QFile>
#include <QElapsedTimer>
#include <QTextStream>
#include <cstdio>
#include "mainwindow.h"
#include "applog.h"

// Qt 消息接管：把 qWarning/qCritical 也写进 app.log，方便 Linux 排障
static void ptMessageHandler(QtMsgType type, const QMessageLogContext &ctx, const QString &msg) {
    const char *tag = type == QtDebugMsg ? "DBG" : type == QtInfoMsg ? "INF"
                    : type == QtWarningMsg ? "WRN" : "ERR";
    PTLog::log(type == QtDebugMsg ? PTLog::Debug : type == QtInfoMsg ? PTLog::Info
              : type == QtWarningMsg ? PTLog::Warn : PTLog::Error,
              QString("[qt %1] %2 (%3:%4)").arg(tag, msg,
                  QString::fromLatin1(ctx.file ? ctx.file : ""), QString::number(ctx.line)));
}

int main(int argc, char **argv) {
    // 日志先于 QApplication 初始化：即使 Qt 库/平台插件加载失败也有据可查。
    PTLog::init();
    PTLog::installCrashHandler();
    qInstallMessageHandler(ptMessageHandler);

    // 早期崩溃也留痕：记录动态库加载前的环境
    if (qEnvironmentVariableIsSet("PT_LOG_EARLY")) {
        PTLog::info() << "==== 进程启动（Qt 加载前）====";
        PTLog::info() << "参数:" << QString::fromLocal8Bit(
            argc > 0 ? argv[0] : "");
    }

    QApplication a(argc, argv);
    a.setStyle("Fusion");
    // 窗口图标：优先用 .ico（Windows 任务栏/标题栏/Alt+Tab 显示高清多尺寸），
    // 回退到 qrc 里的 png。exe 自身也嵌入了 IDI_APP_ICON（见 resources/app.rc）
    // 资源管理器里看到的文件图标。
#ifdef Q_OS_WIN
    a.setWindowIcon(QIcon(":/resources/PeriodicTable.ico"));
#else
    a.setWindowIcon(QIcon(":/resources/PeriodicTable.png"));
#endif
    a.setApplicationName("PeriodicTable Pro");
    a.setApplicationVersion("1.0.6");

    const QStringList args = a.arguments();

    PTLog::info() << "==== 启动 ====";
    PTLog::info() << "版本" << a.applicationVersion()
                  << "Qt" << qVersion()
                  << "机器" << QSysInfo::prettyProductName()
                  << "内核" << QSysInfo::kernelVersion();
    PTLog::info() << "参数:" << args.join(' ');
    PTLog::info() << "日志文件:" << PTLog::logFilePath();

    // --diag：只输出环境诊断后退出（老系统排障用，无需图形界面）
    //
    // 注意：这里只打印"本次运行"写下的内容。日志是追加写、且会跨次保留，
    // 早先直接把整个 app.log 读出来输出，用户会看到上一次运行的时间戳和
    // 参数，误以为程序没生效。所以先记下当前字节数，之后只读新增部分。
    if (args.contains("--diag")) {
        const qint64 logOffset = PTLog::logFileSizeSafe();
        PTLog::diag();
        PTLog::checkFonts();
        PTLog::flush();
        QTextStream out(stdout);
        QFile f(PTLog::logFilePath());
        if (f.open(QIODevice::ReadOnly | QIODevice::Text)) {
            if (!f.seek(qMin(logOffset, f.size())))
                f.seek(0);
            out << QString::fromUtf8(f.readAll());
        }
        return 0;
    }

    PTLog::info() << "平台插件:" << qEnvironmentVariable("QT_QPA_PLATFORM")
                  << "DISPLAY=" << qEnvironmentVariable("DISPLAY")
                  << "WAYLAND=" << qEnvironmentVariable("WAYLAND_DISPLAY");

    // 字体自检：老系统最常见的问题是中文全变方框而程序不报错。
    // 每次启动都做一次（毫秒级），失败时日志里会明确写出来。
    PTLog::checkFonts();

    MainWindow w;
#ifdef Q_OS_WIN
    w.setWindowIcon(QIcon(":/resources/PeriodicTable.ico"));
#else
    w.setWindowIcon(QIcon(":/resources/PeriodicTable.png"));
#endif
    // 调试：--size WxH 指定窗口尺寸，验证不同尺寸下的布局
    {
        const int si = args.indexOf("--size");
        if (si >= 0 && si + 1 < args.size()) {
            const QString wh = args.at(si + 1);
            const int x = wh.indexOf('x');
            if (x > 0) {
                bool ok1 = false, ok2 = false;
                int ww = wh.left(x).toInt(&ok1), hh = wh.mid(x + 1).toInt(&ok2);
                if (ok1 && ok2) w.resize(ww, hh);
            }
        }
    }
    w.show();
    PTLog::info() << "窗口已显示, 尺寸" << w.width() << "x" << w.height();

    // 开发自检：--screenshot <path> [--hover Z] 渲染一帧后退出
    const int idx = args.indexOf("--screenshot");
    if (idx >= 0 && idx + 1 < args.size()) {
        const QString out = args.at(idx + 1);
        int hoverZ = 0;
        const int hidx = args.indexOf("--hover");
        if (hidx >= 0 && hidx + 1 < args.size()) hoverZ = args.at(hidx + 1).toInt();
        // --resize-to WxH：先渲染大窗，再缩到目标尺寸并二次渲染，验证动态缩放
        QString resizeTo;
        const int ridx = args.indexOf("--resize-to");
        if (ridx >= 0 && ridx + 1 < args.size()) resizeTo = args.at(ridx + 1);

        // --sweep：模拟鼠标连续滑过多个格子，验证悬停残影/白线
        bool sweep = args.contains("--sweep");
        bool midResize = args.contains("--mid-resize");

        QTimer::singleShot(700, &w, [&w, out, hoverZ, resizeTo, sweep, midResize]() {
            if (sweep) {
                // 依次悬停多个元素，模拟快速滑动（都触发脏矩形刷新）
                for (int z : {1, 3, 11, 19, 37, 55, 87, 6, 14, 32, 50, 82}) {
                    w.demoHover(z);
                    QApplication::processEvents();
                }
                w.grab().save(out);
                QCoreApplication::quit();
                return;
            }
            if (!resizeTo.isEmpty()) {
                const int x = resizeTo.indexOf('x');
                if (x > 0) {
                    bool ok1 = false, ok2 = false;
                    w.resize(resizeTo.left(x).toInt(&ok1), resizeTo.mid(x + 1).toInt(&ok2));
                }
                // --mid-resize：在精绘定时器(180ms)触发前抓取缩放中间帧
                if (midResize) {
                    QTimer::singleShot(50, &w, [&w, out]() {
                        w.grab().save(out);
                        QCoreApplication::quit();
                    });
                } else {
                // 缩窗后再等两帧，让 resizeEvent/paintEvent 稳定
                QTimer::singleShot(600, &w, [&w, out, hoverZ]() {
                    if (hoverZ > 0) w.demoHover(hoverZ);
                    w.grab().save(out);
                    QCoreApplication::quit();
                });
                }
            } else {
                if (hoverZ > 0) w.demoHover(hoverZ);
                w.grab().save(out);
                QCoreApplication::quit();
            }
        });
    }

    // 开发自检：--report <path> [--sizes WxH,WxH,...] 输出详情面板布局报告
    const int repIdx = args.indexOf("--report");
    if (repIdx >= 0 && repIdx + 1 < args.size()) {
        const QString outPath = args.at(repIdx + 1);
        QStringList sizes;
        const int szIdx = args.indexOf("--sizes");
        if (szIdx >= 0 && szIdx + 1 < args.size())
            sizes = args.at(szIdx + 1).split(',', Qt::SkipEmptyParts);
        if (sizes.isEmpty()) sizes << QString("%1x%2").arg(w.width()).arg(w.height());

        QTimer::singleShot(800, &w, [&w, outPath, sizes]() {
            QStringList all;
            for (const QString &wh : sizes) {
                const int x = wh.indexOf('x');
                if (x > 0) {
                    bool ok1 = false, ok2 = false;
                    const int ww = wh.left(x).toInt(&ok1), hh = wh.mid(x + 1).toInt(&ok2);
                    if (ok1 && ok2) {
                        w.resize(ww, hh);
                        // 等布局与 180ms 缩放定时器跑完
                        QElapsedTimer t; t.start();
                        while (t.elapsed() < 700) QApplication::processEvents(QEventLoop::AllEvents, 50);
                    }
                }
                all << QStringLiteral("===== %1 =====").arg(wh);
                all << w.detailReport();
                all << QStringLiteral("-- 性能 --");
                all << w.perfReport();
            }
            QFile f(outPath);
            if (f.open(QIODevice::WriteOnly | QIODevice::Text)) {
                f.write(all.join('\n').toUtf8());
                f.close();
            }
            QTextStream(stdout) << all.join('\n') << "\n";
            QCoreApplication::quit();
        });
        PTLog::info() << "事件循环退出, 退出码待返回";
        return a.exec();
    }

    PTLog::info() << "事件循环退出, 退出码待返回";
    const int rc = a.exec();
    PTLog::info() << "==== 正常退出, rc=" << rc << "====";
    return rc;
}
