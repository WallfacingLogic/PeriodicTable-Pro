#include "mainwindow.h"
#include "elementdata.h"
#include "glassstyle.h"
#include "applog.h"
#include <QLineEdit>
#include <QComboBox>
#include <QHBoxLayout>
#include <QVBoxLayout>
#include <QSplitter>
#include <QLabel>
#include <QPushButton>
#include <QStatusBar>
#include <QButtonGroup>
#include <QScrollArea>
#include <QFrame>
#include <QApplication>
#include <QStringList>
#include <QEvent>
#include <QLayout>
#include <QLayoutItem>

#ifdef Q_OS_WIN
#include <windows.h>
#include <dwmapi.h>
#pragma comment(lib, "dwmapi.lib")
#endif

MainWindow::MainWindow(QWidget *parent) : QMainWindow(parent) {
    PTLog::info() << "MainWindow 构造开始";
    setWindowTitle("元素周期表 · Periodic Table Pro");
    resize(1460, 820);
    setMinimumSize(720, 480);   // 允许缩小到更小尺寸而不遮挡

    // ---------- central host: 自绘深色玻璃背景 ----------
    auto *central = new GlassHost(this);
    central->setObjectName("centralHost");
    auto *root = new QVBoxLayout(central);
    root->setContentsMargins(0, 0, 0, 0);
    root->setSpacing(0);

    // ---------- 自定义标题栏（无边框窗口） ----------
    m_titleBar = new TitleBar(this);
    root->addWidget(m_titleBar);
    connect(m_titleBar, &TitleBar::minimizeClicked, this, &QWidget::showMinimized);
    connect(m_titleBar, &TitleBar::maximizeClicked, this, &MainWindow::onMaximizeClicked);
    connect(m_titleBar, &TitleBar::closeClicked, this, &QWidget::close);

    // 内容区域留边距
    auto *content = new QVBoxLayout();
    content->setContentsMargins(18, 10, 18, 10);
    content->setSpacing(10);
    root->addLayout(content, 1);

    // ---------- top bar（标题已移入自定义标题栏，这里只放搜索） ----------
    auto *top = new QHBoxLayout();
    top->setSpacing(10);
    top->addStretch(1);

    m_search = new QLineEdit(this);
    m_search->setObjectName("searchBox");
    m_search->setPlaceholderText("搜索元素（符号 / 名称 / 原子序数）");
    m_search->setMaximumWidth(420);
    m_search->setMinimumWidth(120);
    m_search->setSizePolicy(QSizePolicy::Expanding, QSizePolicy::Fixed);
    m_search->setClearButtonEnabled(true);
    top->addWidget(m_search, 1);

    auto *btn = new QPushButton("搜索", this);
    btn->setObjectName("searchBtn");
    btn->setCursor(Qt::PointingHandCursor);
    top->addWidget(btn);

    content->addLayout(top);

    // ---------- category chips row：左侧模式切换 segmented、右侧反选 icon，中间分类 chip ----------
    m_chipHost = new QWidget(this);
    m_chipHost->setObjectName("chipHost");
    m_chipRow = new QHBoxLayout(m_chipHost);
    m_chipRow->setContentsMargins(0, 0, 0, 0);
    m_chipRow->setSpacing(6);
    m_catChips = new QButtonGroup(this);
    m_catChips->setExclusive(false); // 允许多选

    rebuildChips();  // 内部会把模式切换、反选、分类 chip 全按顺序加入 m_chipRow

    auto *chipScroll = new QScrollArea(this);
    chipScroll->setObjectName("chipScroll");
    chipScroll->setWidget(m_chipHost);
    chipScroll->setWidgetResizable(true);
    chipScroll->setFrameShape(QFrame::NoFrame);
    chipScroll->setHorizontalScrollBarPolicy(Qt::ScrollBarAsNeeded);
    chipScroll->setVerticalScrollBarPolicy(Qt::ScrollBarAlwaysOff);
    chipScroll->setFixedHeight(38);
    chipScroll->setStyleSheet(
        "QScrollArea#chipScroll{background:transparent;border:none;}"
        "QScrollBar:horizontal{background:transparent;height:0px;}"
        "QScrollBar::handle:horizontal{background:transparent;}");
    content->addWidget(chipScroll);

    connect(m_catChips, QOverload<int, bool>::of(&QButtonGroup::idToggled),
            this, &MainWindow::onCatChipToggled);

    // ---------- main split: table + detail ----------
    auto *split = new QSplitter(Qt::Horizontal, this);
    m_table = new PeriodicTableWidget(this);
    m_detail = new ElementDetailPanel(this);
    split->addWidget(m_table);
    split->addWidget(m_detail);
    // 两侧按比例伸缩：表格占约 70%，详情占约 30%，窗口变化时同步缩放
    split->setStretchFactor(0, 2);
    split->setStretchFactor(1, 1);
    // 设置初始宽度：表格 900px，详情 350px（右侧栏默认更宽，便于看清详情）
    split->setSizes({900, 350});
    split->setCollapsible(0, false);
    split->setCollapsible(1, false);
    content->addWidget(split, 1);

    setCentralWidget(central);
    setStyleSheet(GlassStyle::themeStyleSheet());

    // ---------- status bar ----------
    m_status = new QLabel(this);
    m_status->setObjectName("statusLabel");
    m_status->setText("元素总数 118  ·  点击元素查看详情");
    statusBar()->addWidget(m_status);
    statusBar()->setSizeGripEnabled(false);

    // ---------- connections ----------
    m_searchDebounce.setSingleShot(true);
    connect(&m_searchDebounce, &QTimer::timeout, this, &MainWindow::doSearch);
    connect(m_table, &PeriodicTableWidget::elementSelected, this, &MainWindow::onElementSelected);
    connect(btn, &QPushButton::clicked, this, &MainWindow::onSearch);
    connect(m_search, &QLineEdit::returnPressed, this, &MainWindow::onSearch);
    connect(m_search, &QLineEdit::textChanged, this, &MainWindow::onSearch);

    // 性能优先：不启用 DWM Acrylic（每帧整窗模糊合成是卡顿主因），
    // 背景由 GlassHost 自绘并缓存。如需原生材质可改调 GlassStyle::enableMica。
#ifdef Q_OS_WIN
    // GlassStyle::enableMica((quintptr)winId(), true);
#endif

    // ---------- 无边框窗口 ----------
    // 隐藏原生标题栏，保留系统菜单（任务栏/右键菜单行为正常）。
    // Windows 上用 DWM 扩展 1px 可缩放边框：既有自绘标题栏，也保留边缘缩放与贴靠。
    setWindowFlags(windowFlags() | Qt::FramelessWindowHint | Qt::WindowSystemMenuHint);
#ifdef Q_OS_WIN
    HWND hwnd = (HWND)winId();
    // 去掉原生标题栏样式位，只保留可缩放边框
    LONG_PTR style = GetWindowLongPtr(hwnd, GWL_STYLE);
    style &= ~WS_CAPTION;
    style |= WS_THICKFRAME;
    SetWindowLongPtr(hwnd, GWL_STYLE, style);
    // DWM 扩展 1px 边框：保留阴影/贴靠与边缘缩放
    MARGINS margins = {0, 0, 1, 0};
    DwmExtendFrameIntoClientArea(hwnd, &margins);
    BOOL dark = TRUE;
    DwmSetWindowAttribute(hwnd, DWMWA_USE_IMMERSIVE_DARK_MODE, &dark, sizeof(dark));
    SetWindowPos(hwnd, nullptr, 0, 0, 0, 0,
                 SWP_FRAMECHANGED | SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER);
#endif

    // default select Hydrogen
    onElementSelected(1);
    PTLog::info() << "MainWindow 构造完成, 默认选中 H (Z=1)";
}

void MainWindow::onMaximizeClicked() {
    if (isMaximized()) showNormal();
    else showMaximized();
}

void MainWindow::changeEvent(QEvent *e) {
    QMainWindow::changeEvent(e);
    if (m_titleBar) m_titleBar->setMaximized(isMaximized());
}

#ifdef Q_OS_WIN
bool MainWindow::nativeEvent(const QByteArray &eventType, void *message, qintptr *result) {
    Q_UNUSED(eventType)
    MSG *msg = static_cast<MSG *>(message);
    if (msg->message != WM_NCHITTEST || isMaximized()) return false;

    const int border = 8; // 可拖拽缩放的边缘宽度
    const POINT pt = msg->pt;
    RECT wr;
    GetWindowRect((HWND)winId(), &wr);
    const int x = (int)(pt.x - wr.left);
    const int y = (int)(pt.y - wr.top);
    const int w = (int)(wr.right - wr.left);
    const int h = (int)(wr.bottom - wr.top);

    bool left = x < border, right = x > w - border;
    bool top = y < border, bottom = y > h - border;

    LRESULT hit = HTCLIENT;
    if (left && top) hit = HTTOPLEFT;
    else if (right && top) hit = HTTOPRIGHT;
    else if (left && bottom) hit = HTBOTTOMLEFT;
    else if (right && bottom) hit = HTBOTTOMRIGHT;
    else if (left) hit = HTLEFT;
    else if (right) hit = HTRIGHT;
    else if (top) hit = HTTOP;
    else if (bottom) hit = HTBOTTOM;

    if (hit != HTCLIENT) { *result = hit; return true; }
    return false;
}
#endif

quint32 MainWindow::currentMask() const { return m_catMask; }

void MainWindow::demoHover(int z) {
    if (m_table) m_table->demoHover(z);
}

QString MainWindow::detailReport() const {
    return m_detail ? m_detail->layoutReport() : QStringLiteral("(无详情面板)");
}

QString MainWindow::perfReport() const {
    return m_table ? m_table->perfReport() : QStringLiteral("(无表格)");
}

void MainWindow::onElementSelected(int z) {
    if (const ElementData *e = ElementDatabase::byAtomicNumber(z)) {
        PTLog::debug() << "选中元素 Z=" << z << e->symbol << e->nameCn;
        m_detail->setElement(*e);
        if (m_status)
            m_status->setText(QString("已选 %1 (%2)  ·  Z=%3  ·  %4")
                              .arg(e->nameCn, e->symbol, QString::number(e->atomicNumber), e->category));
    }
}

void MainWindow::onSearch() {
    // textChanged 每键一次都全量扫描 + 重建缓存；加 120ms 防抖
    m_searchDebounce.start(120);
}

void MainWindow::doSearch() {
    const QString q = m_search->text().trimmed().toLower();
    const quint32 mask = m_useClass ? m_classMask : m_catMask;
    PTLog::debug() << "搜索:" << (q.isEmpty() ? QString("(空)") : q)
                   << "mask=0x" << QString::number(mask, 16) << "useClass=" << m_useClass;
    // 搜索在当前选中的分类掩码范围内进行（支持两套分类体系）
    const quint32 idx = ElementDatabase::searchFirstMaskEx(q, mask, m_useClass);
    if (idx < ElementDatabase::elementCount()) {
        const ElementData &e = ElementDatabase::elementAt(idx);
        PTLog::info() << "搜索命中: Z=" << e.atomicNumber << e.symbol << e.nameCn;
        onElementSelected(e.atomicNumber);
    } else {
        PTLog::debug() << "搜索无命中";
    }
}

void MainWindow::onCatChipToggled(int id, bool checked) {
    if (updatingChips) return;
    PTLog::debug() << "分类 chip 切换 id=" << id << "checked=" << checked << "useClass=" << m_useClass;
    updatingChips = true;

    const quint32 allMask = m_useClass ? ElementDatabase::kAllClasses : ElementDatabase::kAllCategories;
    quint32 &mask = m_useClass ? m_classMask : m_catMask;

    if (id == 99) {
        // "全部"：勾上则全选；取消则清空（清空后视为全选以保证有内容显示）
        mask = checked ? allMask : allMask;
        for (auto *b : m_catChips->buttons()) {
            const int bid = m_catChips->id(b);
            if (bid == 99) continue;
            b->setChecked(true); // 全选时所有子分类都勾选
        }
        // "全部"按钮本身保持勾选
        for (auto *b : m_catChips->buttons()) {
            const int bid = m_catChips->id(b);
            if (bid == 99) { b->setChecked(true); break; }
        }
    } else {
        const quint32 bit = quint32(1) << id;
        const bool wasAllSelected = (mask == allMask);
        const bool isCurrentlyChecked = (mask & bit) != 0;

        if (wasAllSelected) {
            // 全选状态下点某个分类 → 仅显示该分类（单选）
            mask = bit;
        } else if (isCurrentlyChecked) {
            // 非全选状态下点已选分类 → 取消该分类
            mask &= ~bit;
            if (mask == 0) mask = allMask; // 全不选则回退全选
        } else {
            // 非全选状态下点未选分类 → 添加该分类
            mask |= bit;
        }

        // 同步 UI
        const bool nowAllSelected = (mask == allMask);
        for (auto *b : m_catChips->buttons()) {
            const int bid = m_catChips->id(b);
            if (bid == 99) {
                b->setChecked(nowAllSelected);
            } else {
                b->setChecked((mask & (quint32(1) << bid)) != 0);
            }
        }
    }

    updatingChips = false;

    // 分类切换：只重合成表格缓存（不重建 sprite），随后重绘
    m_table->setCategoryFilter(mask);

    // 状态栏显示当前筛选信息
    if (m_status) {
        if (mask == allMask) {
            m_status->setText(QString("元素总数 118  ·  %1  ·  点击元素查看详情")
                              .arg(m_useClass ? "金属性分类" : "化学分类"));
        } else {
            int total = 0;
            QStringList names;
            const quint32 cnt = m_useClass ? ElementDatabase::kClassCount : ElementDatabase::categoryCount();
            for (quint32 c = 0; c < cnt; c++) {
                if (mask & (quint32(1) << c)) {
                    total += (int)(m_useClass ? ElementDatabase::countInClass(c)
                                               : ElementDatabase::countInCategory(c));
                    names << (m_useClass ? ElementDatabase::className(c) : ElementDatabase::categoryName(c));
                }
            }
            m_status->setText(QString("已选分类: %1  ·  %2 个元素")
                              .arg(names.join("、")).arg(total));
        }
    }

    doSearch();
}

void MainWindow::onInvertSelection() {
    const quint32 allMask = m_useClass ? ElementDatabase::kAllClasses : ElementDatabase::kAllCategories;
    quint32 &mask = m_useClass ? m_classMask : m_catMask;

    // 反选：当前选中↔未选中互换
    mask = (~mask) & allMask;
    if (mask == 0) mask = allMask; // 全不选则回退全选

    updatingChips = true;
    for (auto *b : m_catChips->buttons()) {
        const int bid = m_catChips->id(b);
        if (bid == 99) {
            b->setChecked(mask == allMask);
        } else {
            b->setChecked((mask & (quint32(1) << bid)) != 0);
        }
    }
    updatingChips = false;

    m_table->setCategoryFilter(mask);

    if (m_status) {
        if (mask == allMask) {
            m_status->setText(QString("元素总数 118  ·  %1  ·  点击元素查看详情")
                              .arg(m_useClass ? "金属性分类" : "化学分类"));
        } else {
            int total = 0;
            QStringList names;
            const quint32 cnt = m_useClass ? ElementDatabase::kClassCount : ElementDatabase::categoryCount();
            for (quint32 c = 0; c < cnt; c++) {
                if (mask & (quint32(1) << c)) {
                    total += (int)(m_useClass ? ElementDatabase::countInClass(c)
                                               : ElementDatabase::countInCategory(c));
                    names << (m_useClass ? ElementDatabase::className(c) : ElementDatabase::categoryName(c));
                }
            }
            m_status->setText(QString("已选分类: %1  ·  %2 个元素")
                              .arg(names.join("、")).arg(total));
        }
    }
    doSearch();
}

void MainWindow::rebuildChips() {
    if (!m_chipHost || !m_chipRow) return;
    // 清空旧 chip
    updatingChips = true;
    QLayoutItem *item;
    while ((item = m_chipRow->takeAt(0)) != nullptr) {
        if (item->widget()) item->widget()->deleteLater();
        delete item;
    }

    // 左侧：模式切换 segmented control（两个紧贴的按钮，单选）
    auto *modeGroup = new QWidget(m_chipHost);
    modeGroup->setObjectName("modeGroup");
    auto *modeLayout = new QHBoxLayout(modeGroup);
    modeLayout->setContentsMargins(0, 0, 0, 0);
    modeLayout->setSpacing(0);

    m_modeChemBtn = new QPushButton("化学分类", modeGroup);
    m_modeChemBtn->setObjectName("modeBtn");
    m_modeChemBtn->setCheckable(true);
    m_modeChemBtn->setChecked(!m_useClass);
    m_modeChemBtn->setCursor(Qt::PointingHandCursor);
    m_modeChemBtn->setToolTip("10 大类化学分类");
    connect(m_modeChemBtn, &QPushButton::toggled, this, [this](bool on) {
        if (on && m_useClass) { m_useClass = false; rebuildChips(); applyMode(); }
    });

    m_modeClassBtn = new QPushButton("金属性分类", modeGroup);
    m_modeClassBtn->setObjectName("modeBtn");
    m_modeClassBtn->setCheckable(true);
    m_modeClassBtn->setChecked(m_useClass);
    m_modeClassBtn->setCursor(Qt::PointingHandCursor);
    m_modeClassBtn->setToolTip("金属/非金属/稀有气体");
    connect(m_modeClassBtn, &QPushButton::toggled, this, [this](bool on) {
        if (on && !m_useClass) { m_useClass = true; rebuildChips(); applyMode(); }
    });

    modeLayout->addWidget(m_modeChemBtn);
    modeLayout->addWidget(m_modeClassBtn);
    m_chipRow->addWidget(modeGroup);

    // 分隔
    auto *sep = new QWidget(m_chipHost);
    sep->setObjectName("chipSep");
    sep->setFixedWidth(1);
    m_chipRow->addWidget(sep);

    // 中间：分类 chip（含"全部"）
    const quint32 allMask = m_useClass ? ElementDatabase::kAllClasses : ElementDatabase::kAllCategories;
    const quint32 mask = m_useClass ? m_classMask : m_catMask;

    auto *allChip = new QPushButton("全部", m_chipHost);
    allChip->setObjectName("catChip");
    allChip->setCheckable(true);
    allChip->setChecked(mask == allMask);
    allChip->setCursor(Qt::PointingHandCursor);
    allChip->setToolTip("全选 / 全不选");
    m_catChips->addButton(allChip, 99);
    m_chipRow->addWidget(allChip);

    const quint32 cnt = m_useClass ? ElementDatabase::kClassCount : ElementDatabase::categoryCount();
    for (quint32 c = 0; c < cnt; c++) {
        const QString name = m_useClass ? ElementDatabase::className(c) : ElementDatabase::categoryName(c);
        auto *chip = new QPushButton(name, m_chipHost);
        chip->setObjectName("catChip");
        chip->setCheckable(true);
        chip->setChecked((mask & (quint32(1) << c)) != 0);
        chip->setCursor(Qt::PointingHandCursor);
        m_catChips->addButton(chip, (int)c);
        m_chipRow->addWidget(chip);
    }

    // 分隔
    auto *sep2 = new QWidget(m_chipHost);
    sep2->setObjectName("chipSep");
    sep2->setFixedWidth(1);
    m_chipRow->addWidget(sep2);

    // 右侧：反选 icon button
    m_invertBtn = new QPushButton(m_chipHost);
    m_invertBtn->setObjectName("iconBtn");
    m_invertBtn->setCursor(Qt::PointingHandCursor);
    m_invertBtn->setToolTip("反向选择：当前选中↔未选中互换");
    m_invertBtn->setFixedSize(32, 32);
    m_invertBtn->setText("⇄"); // Unicode 箭头，后续可换成 QIcon
    connect(m_invertBtn, &QPushButton::clicked, this, &MainWindow::onInvertSelection);
    m_chipRow->addWidget(m_invertBtn);

    m_chipRow->addStretch(1);
    updatingChips = false;
}

void MainWindow::applyMode() {
    const quint32 mask = m_useClass ? m_classMask : m_catMask;
    m_table->setFilterMode(m_useClass, mask);
    if (m_status) {
        const quint32 allMask = m_useClass ? ElementDatabase::kAllClasses : ElementDatabase::kAllCategories;
        if (mask == allMask) {
            m_status->setText(QString("元素总数 118  ·  %1  ·  点击元素查看详情")
                              .arg(m_useClass ? "金属性分类" : "化学分类"));
        } else {
            int total = 0;
            QStringList names;
            const quint32 cnt = m_useClass ? ElementDatabase::kClassCount : ElementDatabase::categoryCount();
            for (quint32 c = 0; c < cnt; c++) {
                if (mask & (quint32(1) << c)) {
                    total += (int)(m_useClass ? ElementDatabase::countInClass(c)
                                               : ElementDatabase::countInCategory(c));
                    names << (m_useClass ? ElementDatabase::className(c) : ElementDatabase::categoryName(c));
                }
            }
            m_status->setText(QString("已选分类: %1  ·  %2 个元素")
                              .arg(names.join("、")).arg(total));
        }
    }
    doSearch();
}