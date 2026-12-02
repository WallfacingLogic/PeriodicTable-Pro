#include "periodictablewidget.h"
#include "applog.h"
#include <QPainter>
#include <QPainterPath>
#include <QMouseEvent>
#include <QFont>
#include <QLinearGradient>
#include <QRadialGradient>
#include <QFontMetrics>
#include <QElapsedTimer>
#include <QString>
#include <QKeyEvent>
#include <QVariantAnimation>
#include <QEasingCurve>

PeriodicTableWidget::PeriodicTableWidget(QWidget *parent) : QWidget(parent) {
    PTLog::info() << "PeriodicTableWidget 构造";
    setMouseTracking(true);
    setFocusPolicy(Qt::StrongFocus);   // 支持键盘导航
    setMinimumSize(360, 240);          // 允许随窗口自由缩小
    setSizePolicy(QSizePolicy::Expanding, QSizePolicy::Expanding);
    setAttribute(Qt::WA_OpaquePaintEvent, false);
    setAttribute(Qt::WA_NoSystemBackground, true);
    m_hoverZ = 0;
    m_selectedZ = 0;
    m_catMask = ElementDatabase::kAllCategories;
    m_resizeTimer.setSingleShot(true);
    m_resizeTimer.setInterval(180);
    connect(&m_resizeTimer, &QTimer::timeout, this, [this]() {
        m_resizing = false;
        PTLog::debug() << "缩放结束, 触发精绘" << width() << "x" << height();
        m_tableDirty = true;      // 停止缩放后精绘表格
        m_bgDirty = true;         // 重建完整背景光晕
        update();
    });
}

void PeriodicTableWidget::beginResizing() {
    m_resizing = true;
    m_resizeTimer.start();   // 每次 resize 重置计时器
}

void PeriodicTableWidget::setElements(const QVector<ElementData> &els) {
    Q_UNUSED(els);
    rebuildLayout();
    update();
}

void PeriodicTableWidget::setCategoryFilter(quint32 catMask) {
    if (m_useClass) { m_classMask = catMask; }
    else if (m_catMask == catMask) return;
    else m_catMask = catMask;
    // 只重合成表格缓存（120 次 drawPixmap + 可能带 opacity），
    // 不重建任何 cell sprite —— 分类切换从 O(480 格渲染) 降到 O(120 次 blit)
    m_tableDirty = true;
    animateDimChange();   // dim 透明度平滑过渡，避免硬切
    update();
}

// 分类切换时给表格层做一次 140 ms 的淡入：新掩码合成完后整层从 35% 透明度
// 渐变到 100%，视觉上是柔和的过渡而不是硬切。
// （不用逐格透明度动画：单个全局值无法同时表达"一组变亮 + 一组变暗"。）
void PeriodicTableWidget::animateDimChange() {
    if (!m_dimAnim) {
        m_dimAnim = new QVariantAnimation(this);
        m_dimAnim->setDuration(140);
        m_dimAnim->setEasingCurve(QEasingCurve::OutCubic);
        connect(m_dimAnim, &QVariantAnimation::valueChanged, this, [this](const QVariant &v) {
            m_dimOpacity = v.toReal();
            update();
        });
    }
    m_dimAnim->stop();
    m_dimAnim->setStartValue(0.35);
    m_dimAnim->setEndValue(1.0);
    m_dimOpacity = 1.0;   // 缓存合成始终按完全不透明写，动画只作用于绘制层
    m_dimAnim->start();
}

void PeriodicTableWidget::setFilterMode(bool useClass, quint32 mask) {
    m_useClass = useClass;
    if (useClass) m_classMask = mask;
    else m_catMask = mask;
    // 切换分类方案时 sprite 需重建（配色从 e.color 换成 classColor）
    m_cellPixDirty = true;
    m_tableDirty = true;
    update();
}

QSize PeriodicTableWidget::sizeHint() const { return QSize(1180, 560); }

void PeriodicTableWidget::demoHover(int z) { refreshHover(z); }

void PeriodicTableWidget::rebuildLayout() {
    m_cells.clear();
    // 清空 Z 索引（m_cells.clear() 后旧指针失效）
    for (int z = 0; z < 119; ++z) m_cellByZ[z] = nullptr;
    const int marginTop = 26;
    const int marginBottom = 40;
    const int marginX = 8;

    const int availW0 = qMax(360, width() - 2 * marginX);
    const int availH = qMax(200, height() - marginTop - marginBottom);
    int side = qMin(availW0 / 18, availH / 10);
    if (side < 20) side = 20;
    if (side > MAX_CELL) side = MAX_CELL;

    const int gutter = qMax(26, side / 2 + 8);
    const int availW = qMax(360, width() - gutter - 2 * marginX);
    side = qMin(availW / 18, availH / 10);
    if (side < 20) side = 20;
    if (side > MAX_CELL) side = MAX_CELL;
    m_side = side;

    const int gridW = side * 18;
    m_startX = marginX + gutter + qMax(0, (availW - gridW) / 2);
    m_startY = marginTop + qMax(0, (availH - side * 10) / 2);

    auto cellAt = [&](int row, int col) {
        return QRect(m_startX + col * side, m_startY + row * side, side - 2, side - 2);
    };

    m_cells.reserve(120);
    for (quint32 i = 0; i < ElementDatabase::elementCount(); i++) {
        const ElementData &e = ElementDatabase::elementAt(i);
        if (e.atomicNumber == 0) continue;
        if (e.period < 1 || e.period > 7 || e.group < 1 || e.group > 18) continue;

        const bool lanthanide = (e.atomicNumber >= 57 && e.atomicNumber <= 71);
        const bool actinide = (e.atomicNumber >= 89 && e.atomicNumber <= 103);

        Cell cell;
        cell.z = e.atomicNumber;
        cell.elementIndex = i;
        if (lanthanide || actinide) {
            const int idx = lanthanide ? (e.atomicNumber - 57) : (e.atomicNumber - 89);
            const int row = lanthanide ? 8 : 9;
            cell.rect = cellAt(row, 2 + idx);
        } else {
            cell.rect = cellAt(e.period - 1, e.group - 1);
        }
        m_cells.append(cell);
        // 建立 Z -> Cell 索引（O(1)）
        if (cell.z >= 1 && cell.z <= 118)
            m_cellByZ[cell.z] = &m_cells.last();
    }

    for (int period : {6, 7}) {
        Cell ph;
        ph.rect = cellAt(period - 1, 2);
        ph.placeholder = true;
        ph.placeholderText = (period == 6) ? QStringLiteral("57-71") : QStringLiteral("89-103");
        m_cells.append(ph);
    }

    // O(1) 命中网格
    m_hitGrid.fill(0, 18 * 10);
    for (const auto &cell : m_cells) {
        const int col = (cell.rect.left() - m_startX) / side;
        const int row = (cell.rect.top() - m_startY) / side;
        if (col >= 0 && col < 18 && row >= 0 && row < 10)
            m_hitGrid[row * 18 + col] = cell.z;
    }

    m_lastHoverRect = QRect();
    m_lastCardRect = QRect();
    m_tableDirty = true;
    m_cellPixDirty = true;   // 格子尺寸变化，预渲染小图需重建
}

void PeriodicTableWidget::resizeEvent(QResizeEvent *e) {
    Q_UNUSED(e)
    if (!m_resizing)
        PTLog::debug() << "开始缩放 ->" << width() << "x" << height();
    beginResizing();
    rebuildLayout();       // 仅重算格子坐标（轻量，无分配大对象）
    // 缩放期间不重建昂贵缓存，直接快速刷新；精绘在 timer 超时后进行
    update();
}

void PeriodicTableWidget::ensureBackground() {
    // 缩放期间不重建任何缓存——直接拉伸上一帧快照。
    if (m_resizing) return;
    if (m_bgLogical == size() && !m_bgPix.isNull() && !m_bgDirty) return;
    QElapsedTimer timer; timer.start();

    const qreal dpr = devicePixelRatioF();
    m_bgPix = QPixmap(size() * dpr);
    m_bgPix.setDevicePixelRatio(dpr);
    QPainter p(&m_bgPix);
    const int W = width(), H = height();
    QLinearGradient bg(0, 0, 0, H);
    bg.setColorAt(0.0, QColor(8, 12, 24));
    bg.setColorAt(0.5, QColor(13, 20, 38));
    bg.setColorAt(1.0, QColor(6, 10, 22));
    p.fillRect(0, 0, W, H, bg);
    {
        QRectF b1(W * 0.15, H * 0.1, 380, 380);
        QRadialGradient g(b1.center(), b1.width() / 2);
        g.setColorAt(0.0, QColor(56, 189, 248, 70));
        g.setColorAt(1.0, QColor(56, 189, 248, 0));
        p.fillRect(b1, g);
    }
    {
        QRectF b2(W * 0.65, H * 0.45, 420, 420);
        QRadialGradient g(b2.center(), b2.width() / 2);
        g.setColorAt(0.0, QColor(168, 85, 247, 55));
        g.setColorAt(1.0, QColor(168, 85, 247, 0));
        p.fillRect(b2, g);
    }
    m_bgDirty = false;
    m_bgLogical = size();
    m_tBgCache = timer.elapsed();
}

// 合成完整静态画面快照（供缩放期拉伸）。仅在非缩放、缓存更新后调用。
void PeriodicTableWidget::ensureFrame() {
    if (m_resizing) return;
    if (m_bgPix.isNull() || m_tablePix.isNull()) return;
    if (m_framePix.size() == m_bgPix.size() && !m_framePix.isNull() && !m_tableDirty)
        return;
    m_framePix = QPixmap(m_bgPix.size());
    m_framePix.setDevicePixelRatio(m_bgPix.devicePixelRatio());
    QPainter p(&m_framePix);
    p.drawPixmap(0, 0, m_bgPix);
    p.drawPixmap(0, 0, m_tablePix);
}

void PeriodicTableWidget::ensureTableCache() {
    if (m_resizing) return; // 缩放期间不重建昂贵表格缓存
    if (!m_tableDirty && m_tableLogical == size() && !m_tablePix.isNull()) return;
    QElapsedTimer timer; timer.start();
    ensureCellPix();  // 只在尺寸变化时重建正常态 sprite；分类切换不触发
    const qreal dpr = devicePixelRatioF();
    m_tablePix = QPixmap(size() * dpr);
    m_tablePix.setDevicePixelRatio(dpr);
    m_tablePix.fill(Qt::transparent);
    QPainter p(&m_tablePix);
    p.setRenderHint(QPainter::Antialiasing, true);
    p.setRenderHint(QPainter::TextAntialiasing, true);
    drawAxisLabels(p);
    for (int i = 0; i < m_cells.size(); ++i) {
        const Cell &cell = m_cells[i];
        const bool sel = cell.z == m_selectedZ;
        const QPixmap &cp = statePix(i, false, sel);
        // dim 格子用低透明度 blit，sprite 本身不含 dim 态
        if (!cell.placeholder && !sel) {
            const ElementData &e = ElementDatabase::elementAt(cell.elementIndex);
            if (isDimmed(e.categoryIndex, e.classIndex))
                p.setOpacity(m_dimOpacity);
        }
        p.drawPixmap(cell.rect.topLeft(), cp);
        p.setOpacity(1.0);
    }
    drawLegend(p);
    m_tableLogical = size();
    m_tableDirty = false;
    m_tTableCache = timer.elapsed();
    ++m_tableCacheCount;
}

QString PeriodicTableWidget::perfReport() const {
    return QStringLiteral(
        "sprite 构建 %1 次，最近 %2 ms（正常态 120 张，悬停/选中懒渲染: hover %3 / sel %4）\n"
        "表格缓存合成 %5 次，最近 %6 ms\n"
        "背景缓存构建 %7 ms\n"
        "格子边长 %8 px，格子总数 %9")
        .arg(m_spriteBuildCount).arg(m_tSpriteBuild)
        .arg(m_lazyHoverCount).arg(m_lazySelCount)
        .arg(m_tableCacheCount).arg(m_tTableCache)
        .arg(m_tBgCache)
        .arg(m_side).arg(m_cells.size());
}

// 预渲染每个格子为独立小图：paint 时只需 drawPixmap，避免重复建路径/渐变/字体
// sprite 不参与 dim 判断——dim 在 ensureTableCache 合成时用 setOpacity 实现，
// 这样 setCategoryFilter 只需置 m_tableDirty，零 sprite 重建，分类切换即时。
// 只有正常态一次性全渲染；悬停/选中/选中悬停三态按需懒渲染（见 statePix）。
void PeriodicTableWidget::ensureCellPix() {
    if (!m_cellPixDirty && m_cellPix.size() == m_cells.size()) return;
    QElapsedTimer timer; timer.start();
    const qreal dpr = devicePixelRatioF();
    const int n = m_cells.size();
    m_cellPix.resize(n);
    // 三态懒缓存先清空，用到时再填
    m_cellPixHover.clear();
    m_cellPixSel.clear();
    m_cellPixSelHover.clear();
    m_cellPixHover.resize(n);
    m_cellPixSel.resize(n);
    m_cellPixSelHover.resize(n);

    // 临时把掩码换成全选，让 drawCell 渲染正常态（dim 由合成时 opacity 处理）
    // 关键：保持 m_useClass 不变，这样 sprite 颜色按当前分类模式取色（化学/金属性）
    const quint32 savedMask = m_useClass ? m_classMask : m_catMask;
    if (m_useClass) m_classMask = ElementDatabase::kAllClasses;
    else m_catMask = ElementDatabase::kAllCategories;

    for (int i = 0; i < n; ++i) {
        const Cell &cell = m_cells[i];
        const QRect r = cell.rect;
        QPixmap pm(QSize(r.size() * dpr));
        pm.setDevicePixelRatio(dpr);
        pm.fill(Qt::transparent);
        QPainter p(&pm);
        p.setRenderHint(QPainter::Antialiasing, true);
        p.setRenderHint(QPainter::TextAntialiasing, true);
        p.translate(-r.topLeft());
        drawCell(p, cell, false, false);
        m_cellPix[i] = pm;
    }

    if (m_useClass) m_classMask = savedMask;
    else m_catMask = savedMask;
    m_cellPixDirty = false;
    m_tSpriteBuild = timer.elapsed();
    ++m_spriteBuildCount;
}

// 取指定状态的 sprite；未渲染则就地渲染。120 格里最多只有一个格子处于选中态，
// 悬停也只有一个，因此这里的按需渲染把启动成本从 480 张降到 ~121 张。
const QPixmap &PeriodicTableWidget::statePix(int idx, bool hover, bool sel) const {
    auto &vec = sel ? (hover ? m_cellPixSelHover : m_cellPixSel)
                    : (hover ? m_cellPixHover : m_cellPix);
    if (idx < 0 || idx >= vec.size()) return m_cellPix[0];

    // 占位符与正常态共用（drawCell 对 placeholder 忽略 hover/sel）
    if (!(hover || sel) || m_cells[idx].placeholder) {
        if (vec[idx].isNull()) vec[idx] = m_cellPix[idx];
        return vec[idx];
    }

    if (!vec[idx].isNull()) return vec[idx];

    if (hover) ++m_lazyHoverCount; else ++m_lazySelCount;
    const Cell &cell = m_cells[idx];
    const QRect r = cell.rect;
    const qreal dpr = devicePixelRatioF();
    QPixmap pm(QSize(r.size() * dpr));
    pm.setDevicePixelRatio(dpr);
    pm.fill(Qt::transparent);
    QPainter p(&pm);
    p.setRenderHint(QPainter::Antialiasing, true);
    p.setRenderHint(QPainter::TextAntialiasing, true);
    p.translate(-r.topLeft());
    drawCell(p, cell, hover, sel);
    vec[idx] = pm;
    return vec[idx];
}

// 按边长生成一组字体并缓存：drawCell 每次调用都新建 QFont 会有可观开销
void PeriodicTableWidget::ensureCellFonts(int side) const {
    if (m_fonts.side == side) return;
    m_fonts.side = side;
    m_fonts.num.setBold(true);
    m_fonts.num.setPixelSize(qMax(8, side / 4));
    m_fonts.sym = m_fonts.num;
    m_fonts.sym.setPixelSize(qMax(10, side / 3));
    m_fonts.name = m_fonts.num;
    m_fonts.name.setPixelSize(qMax(7, side / 5));
    m_fonts.name.setBold(false);
    m_fonts.ph = m_fonts.num;
    m_fonts.ph.setPixelSize(qMax(7, (side - 2) / 6));
    m_fonts.ph.setBold(false);
}

int PeriodicTableWidget::hitTest(const QPoint &pt) const {
    const int col = (pt.x() - m_startX) / m_side;
    const int row = (pt.y() - m_startY) / m_side;
    if (col < 0 || col >= 18 || row < 0 || row >= 10) return 0;
    return m_hitGrid[row * 18 + col];
}

QRect PeriodicTableWidget::hoverCellRect(int z) const {
    if (z >= 1 && z <= 118 && m_cellByZ[z])
        return m_cellByZ[z]->rect;
    return QRect();
}

QRect PeriodicTableWidget::hoverCardRect(const QRect &cr) const {
    const int W = 210, H = 96;
    if (cr.isNull()) return QRect();
    int x = cr.center().x() - W / 2;
    int y = cr.top() - H - 8;
    if (y < 4) y = cr.bottom() + 8;
    x = qBound(4, x, width() - W - 4);
    y = qBound(4, y, height() - H - 4);
    return QRect(x, y, W, H);
}

void PeriodicTableWidget::refreshHover(int z) {
    if (z == m_hoverZ) return;
    // 外扩 2px 覆盖抗锯齿边缘，确保旧痕迹被完全擦除
    QRect dirty = m_lastHoverRect.united(m_lastCardRect).adjusted(-2, -2, 2, 2);
    m_hoverZ = z;
    if (z == 0) {
        m_lastHoverRect = QRect();
        m_lastCardRect = QRect();
    } else {
        const QRect cr = hoverCellRect(z);
        m_lastHoverRect = cr;
        m_lastCardRect = hoverCardRect(cr);
        dirty = dirty.united(cr.adjusted(-2, -2, 2, 2))
                     .united(m_lastCardRect.adjusted(-2, -2, 2, 2));
    }
    update(dirty);
}

void PeriodicTableWidget::mouseMoveEvent(QMouseEvent *e) {
    const int z = hitTest(e->pos());
    if (z != m_hoverZ) refreshHover(z);
}

void PeriodicTableWidget::leaveEvent(QEvent *) { refreshHover(0); }

void PeriodicTableWidget::selectByZ(int z) {
    if (z < 1 || z > 118) return;
    if (m_selectedZ == z) return;
    m_selectedZ = z;
    m_tableDirty = true;
    update();
    emit elementSelected(z);
}

void PeriodicTableWidget::mousePressEvent(QMouseEvent *e) {
    const int z = hitTest(e->pos());
    if (z) {
        PTLog::info() << "点击元素 Z=" << z;
        setFocus(Qt::MouseFocusReason);
        selectByZ(z);
    }
}

void PeriodicTableWidget::keyPressEvent(QKeyEvent *e) {
    // 方向键在周期表内按"周期/族"移动，Home 回到 H，End 到 Og
    const int cur = m_selectedZ > 0 ? m_selectedZ : 1;
    const ElementData *e0 = ElementDatabase::byAtomicNumber(cur);
    if (!e0) { QWidget::keyPressEvent(e); return; }

    int tr = e0->period - 1;
    int tc = e0->group - 1;
    const bool lanth = (cur >= 57 && cur <= 71);
    const bool actin = (cur >= 89 && cur <= 103);
    if (lanth) { tr = 7; tc = 2 + (cur - 57); }
    if (actin) { tr = 8; tc = 2 + (cur - 89); }

    bool moved = false;
    switch (e->key()) {
    case Qt::Key_Left:  --tc; moved = true; break;
    case Qt::Key_Right: ++tc; moved = true; break;
    case Qt::Key_Up:    --tr; moved = true; break;
    case Qt::Key_Down:  ++tr; moved = true; break;
    case Qt::Key_Home:  selectByZ(1); return;
    case Qt::Key_End:   selectByZ(118); return;
    default: QWidget::keyPressEvent(e); return;
    }
    if (!moved) return;

    // 在命中网格上找最近的非空格子（f 区第 8/9 行，主表 0..6 行）
    if (tr < 0) tr = 0;
    if (tr > 9) tr = 9;
    tc = qBound(0, tc, 17);
    int found = m_hitGrid[tr * 18 + tc];
    // 该格为空时向左右两侧逐步搜索，避免卡住
    for (int d = 1; d <= 17 && found == 0; ++d) {
        if (tc - d >= 0) found = m_hitGrid[tr * 18 + (tc - d)];
        if (found) break;
        if (tc + d < 18) found = m_hitGrid[tr * 18 + (tc + d)];
    }
    if (found > 0) selectByZ(found);
}

void PeriodicTableWidget::drawAxisLabels(QPainter &p) const {
    const int side = m_side, startX = m_startX, startY = m_startY;
    p.setPen(QColor(148, 163, 184, 170));
    QFont hf = p.font();
    hf.setPixelSize(qMax(8, side / 3));
    hf.setBold(true);
    p.setFont(hf);
    for (int g = 1; g <= 18; g++)
        p.drawText(QRect(startX + (g - 1) * side, startY - side / 2, side, side / 2),
                   Qt::AlignCenter, QString::number(g));
    for (int per = 1; per <= 7; per++)
        p.drawText(QRect(startX - side / 2, startY + (per - 1) * side, side / 2, side),
                   Qt::AlignCenter, QString::number(per));
    p.drawText(QRect(startX - side / 2, startY + 8 * side, side / 2, side), Qt::AlignCenter, "Ln");
    p.drawText(QRect(startX - side / 2, startY + 9 * side, side / 2, side), Qt::AlignCenter, "Ac");
}

void PeriodicTableWidget::drawCell(QPainter &p, const Cell &cell, bool hover, bool sel) const {
    const QRect r = cell.rect;
    const int side = m_side;
    ensureCellFonts(side);

    if (cell.placeholder) {
        QPainterPath path;
        path.addRoundedRect(r, side / 5, side / 5);
        p.fillPath(path, QColor(148, 163, 184, 26));
        p.setPen(QPen(QColor(148, 163, 184, 60), 1.0, Qt::DashLine));
        p.drawPath(path);
        p.setPen(QColor(148, 163, 184, 150));
        p.setFont(m_fonts.ph);
        p.drawText(r, Qt::AlignCenter, cell.placeholderText);
        return;
    }

    const ElementData &e = ElementDatabase::elementAt(cell.elementIndex);

    // 配色：金属性分类模式用独立 classColor，否则用原化学分类 color
    QColor base = m_useClass ? ElementDatabase::classColor(e.classIndex) : e.color;
    if (hover) base = base.lighter(135);
    if (sel) base = QColor("#ef4444");  // 选中态用亮红，避免与金属(蓝)/非金属(琥珀)/稀有气体(紫)冲突

    QPainterPath path;
    path.addRoundedRect(r, side / 5, side / 5);

    QLinearGradient grad(r.topLeft(), r.bottomRight());
    QColor c1 = base.lighter(118), c2 = base.darker(118);
    grad.setColorAt(0.0, c1);
    grad.setColorAt(1.0, c2);
    p.fillPath(path, grad);

    QLinearGradient shine(r.topLeft(), r.topLeft() + QPointF(0, r.height() * 0.55));
    shine.setColorAt(0.0, QColor(255, 255, 255, 120));
    shine.setColorAt(1.0, QColor(255, 255, 255, 0));
    p.fillPath(path, shine);

    p.setPen(QPen(sel ? QColor("#f59e0b") : QColor(255, 255, 255, 60), sel ? 2.0 : 1.0));
    p.drawPath(path);

    QColor txt = QColor(15, 23, 42);
    p.setPen(txt);

    p.setFont(m_fonts.num);
    p.drawText(r.adjusted(2, 1, -2, -2), Qt::AlignTop | Qt::AlignLeft, QString::number(e.atomicNumber));

    p.setFont(m_fonts.sym);
    p.drawText(r, Qt::AlignCenter, e.symbol);

    p.setFont(m_fonts.name);
    p.drawText(r.adjusted(0, 0, 0, -1), Qt::AlignBottom | Qt::AlignCenter, e.nameCn);
}

void PeriodicTableWidget::drawLegend(QPainter &p) const {
    QFont lf = p.font();
    lf.setPixelSize(11);
    p.setFont(lf);
    const QFontMetrics fm(lf);
    const int dot = 8, gap = 5, itemGap = 14;
    int x = m_startX;
    const int y = height() - 18;
    const quint32 cnt = m_useClass ? ElementDatabase::kClassCount : ElementDatabase::categoryCount();
    const quint32 mask = activeMask();
    for (quint32 c = 0; c < cnt; ++c) {
        QColor swatch(148, 163, 184);
        QString label;
        if (m_useClass) {
            swatch = ElementDatabase::classColor(c);
            label = QString("%1 %2").arg(ElementDatabase::className(c))
                                     .arg(ElementDatabase::countInClass(c));
        } else {
            const quint32 n = ElementDatabase::countInCategory(c);
            if (n > 0) swatch = ElementDatabase::elementAt(ElementDatabase::elementAtInCategory(c, 0)).color;
            label = QString("%1 %2").arg(ElementDatabase::categoryName(c)).arg(n);
        }
        const int w = dot + gap + fm.horizontalAdvance(label) + itemGap;
        if (x + w > width() - 8) break;
        const bool active = ((mask & (quint32(1) << c)) != 0);
        p.setPen(Qt::NoPen);
        p.setBrush(swatch);
        p.drawEllipse(QRectF(x, y - dot / 2.0 - 2, dot, dot));
        p.setPen(active ? QColor(248, 250, 252) : QColor(148, 163, 184));
        p.drawText(QPointF(x + dot + gap, y), label);
        if (active) {
            p.setPen(QPen(QColor(251, 191, 36, 180), 1));
            p.drawLine(QPointF(x, y + 5), QPointF(x + w - itemGap, y + 5));
        }
        x += w;
    }
}

void PeriodicTableWidget::paintHoverCard(QPainter &p, const QRect &r) const {
    const ElementData *e = ElementDatabase::byAtomicNumber(m_hoverZ);
    if (!e) return;
    // 悬停卡配色跟随当前分类体系：金属性模式下用 classColor，与格子一致
    const QColor accent = m_useClass ? ElementDatabase::classColor(e->classIndex) : e->color;
    const QString catText = m_useClass ? ElementDatabase::className(e->classIndex) : e->category;
    QPainterPath path;
    path.addRoundedRect(r, 12, 12);
    p.save();
    p.setClipPath(path);
    p.fillPath(path, QColor(16, 24, 42, 226));
    {
        QRadialGradient g(r.topLeft() + QPointF(30, 0), 130);
        g.setColorAt(0.0, QColor(accent.red(), accent.green(), accent.blue(), 90));
        g.setColorAt(1.0, QColor(accent.red(), accent.green(), accent.blue(), 0));
        p.fillPath(path, g);
    }
    {
        QLinearGradient g(r.topLeft(), r.topLeft() + QPointF(0, r.height() * 0.55));
        g.setColorAt(0.0, QColor(255, 255, 255, 42));
        g.setColorAt(1.0, QColor(255, 255, 255, 0));
        p.fillPath(path, g);
    }
    p.restore();
    p.setPen(QPen(QColor(255, 255, 255, 70), 1));
    p.setBrush(Qt::NoBrush);
    p.drawPath(path);

    p.setPen(QColor(148, 163, 184));
    QFont f = p.font(); f.setPixelSize(10); p.setFont(f);
    p.drawText(QRect(r.left() + 14, r.top() + 10, 60, 16), Qt::AlignLeft | Qt::AlignVCenter,
               QString("Z = %1").arg(e->atomicNumber));
    QFont fs = f; fs.setPixelSize(26); fs.setBold(true); p.setFont(fs);
    p.setPen(QColor(248, 250, 252));
    p.drawText(QRect(r.left() + 14, r.top() + 22, 70, 40), Qt::AlignLeft | Qt::AlignVCenter, e->symbol);
    QFont fc = f; fc.setPixelSize(16); fc.setBold(true); p.setFont(fc);
    p.setPen(QColor(226, 232, 240));
    p.drawText(QRect(r.left() + 84, r.top() + 26, r.width() - 96, 26), Qt::AlignLeft | Qt::AlignVCenter, e->nameCn);
    QFont fe = f; fe.setPixelSize(11); p.setFont(fe);
    p.setPen(QColor(148, 163, 184));
    p.drawText(QRect(r.left() + 84, r.top() + 50, r.width() - 96, 18), Qt::AlignLeft | Qt::AlignVCenter, e->name);
    p.setPen(QColor(accent.lighter(140)));
    p.drawText(QRect(r.left() + 14, r.bottom() - 26, r.width() - 28, 18), Qt::AlignLeft | Qt::AlignVCenter, catText);
}

void PeriodicTableWidget::paintEvent(QPaintEvent *e) {
    QPainter p(this);
    const QRect exposed = e->rect();

    // ===== 缩放快速路径：把上一帧完整玻璃画面做一次 GPU 拉伸 blit =====
    // 保留圆角/渐变/光晕/抗锯齿全部质感；每帧只有一次纹理缩放，极快。
    if (m_resizing) {
        if (!m_framePix.isNull()) {
            p.setRenderHint(QPainter::SmoothPixmapTransform, true); // 平滑拉伸，文字/圆角不锯齿
            p.drawPixmap(rect(), m_framePix, m_framePix.rect());
        } else {
            p.fillRect(rect(), QColor(10, 16, 30));
        }
        return;
    }

    // ===== 静止精绘路径：重建缓存 + 1:1 精绘 + 更新快照 =====
    ensureBackground();
    ensureTableCache();
    ensureFrame();

    p.setRenderHint(QPainter::Antialiasing, true);
    p.setRenderHint(QPainter::TextAntialiasing, true);
    p.setClipRect(exposed);
    p.drawPixmap(0, 0, m_bgPix);
    // 表格层淡入（分类切换时 m_dimOpacity 从 0.35 缓动到 1.0）
    p.setOpacity(m_dimOpacity);
    p.drawPixmap(0, 0, m_tablePix);
    p.setOpacity(1.0);

    if (m_hoverZ != 0) {
        const Cell *hc = (m_hoverZ >= 1 && m_hoverZ <= 118) ? m_cellByZ[m_hoverZ] : nullptr;
        if (hc && !hc->placeholder) {
            // 从懒缓存取悬停/选中态 sprite，未渲染则就地渲染
            int idx = int(hc - m_cells.constData());
            bool sel = hc->z == m_selectedZ;
            const QPixmap &cp = statePix(idx, true, sel);
            if (!cp.isNull()) {
                // dim 分类下的悬停格也用低透明度，与表格一致
                const ElementData &e = ElementDatabase::elementAt(hc->elementIndex);
                if (!sel && isDimmed(e.categoryIndex, e.classIndex))
                    p.setOpacity(m_dimOpacity);
                p.drawPixmap(hc->rect.topLeft(), cp);
                p.setOpacity(1.0);
            }
        }
        const QRect cr = hoverCellRect(m_hoverZ);
        if (!cr.isNull()) paintHoverCard(p, hoverCardRect(cr));
    }
}