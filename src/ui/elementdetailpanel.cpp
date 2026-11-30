#include "elementdetailpanel.h"
#include "applog.h"
#include <QLabel>
#include <QGridLayout>
#include <QFrame>
#include <QScrollArea>
#include <QVBoxLayout>
#include <QHBoxLayout>
#include <QFont>
#include <QPainter>
#include <QPainterPath>
#include <QLinearGradient>
#include <QRadialGradient>
#include <QFontMetrics>

// ==================== ElementHeroCard ====================

ElementHeroCard::ElementHeroCard(QWidget *parent) : QWidget(parent) {
    setSizePolicy(QSizePolicy::Expanding, QSizePolicy::MinimumExpanding);
    // 不再写死最小高度，由 sizeHint() 根据内容动态决定
}

QSize ElementHeroCard::sizeHint() const {
    if (!m_has) return QSize(200, 120);
    // 估算所需高度：符号区(~ch*0.7) + 底部胶囊(~30) + 上下边距
    // 宽度由外部布局决定，这里按典型宽度 300px 估算
    return QSize(200, 160);
}

QSize ElementHeroCard::minimumSizeHint() const {
    return QSize(180, 120);
}

void ElementHeroCard::setElement(const ElementData &e) {
    m_e = e;
    m_has = true;
    update();
    updateGeometry(); // 通知布局重新计算
}

void ElementHeroCard::paintEvent(QPaintEvent *) {
    QPainter p(this);
    p.setRenderHint(QPainter::Antialiasing, true);

    const QRectF card = QRectF(rect()).adjusted(0.5, 0.5, -0.5, -0.5);
    QPainterPath clip;
    clip.addRoundedRect(card, 16, 16);

    p.save();
    p.setClipPath(clip);

    // 底色：元素分类色的低饱和渐变
    QColor accent = m_has ? m_e.color : QColor(120, 140, 170);
    {
        QLinearGradient g(card.topLeft(), card.bottomRight());
        g.setColorAt(0.0, QColor(accent.red(), accent.green(), accent.blue(), 110));
        g.setColorAt(0.55, QColor(accent.red() / 3, accent.green() / 3, accent.blue() / 3, 150));
        g.setColorAt(1.0, QColor(14, 20, 36, 200));
        p.fillRect(card, g);
    }
    // 右上高光
    {
        QRadialGradient g(card.topRight() + QPointF(-40, 10), qMax(card.width(), card.height()) * 0.6);
        g.setColorAt(0.0, QColor(255, 255, 255, 70));
        g.setColorAt(1.0, QColor(255, 255, 255, 0));
        p.fillRect(card, g);
    }
    // 顶部玻璃高光
    {
        QLinearGradient g(card.topLeft(), card.topLeft() + QPointF(0, card.height() * 0.6));
        g.setColorAt(0.0, QColor(255, 255, 255, 46));
        g.setColorAt(1.0, QColor(255, 255, 255, 0));
        p.fillRect(card, g);
    }
    p.restore();

    // 边框
    p.setPen(QPen(QColor(255, 255, 255, 46), 1));
    p.setBrush(Qt::NoBrush);
    p.drawPath(clip);

    if (!m_has) {
        p.setPen(QColor(203, 213, 225));
        QFont f = p.font();
        f.setPixelSize(qMax(14, int(card.height() * 0.15)));
        p.setFont(f);
        p.drawText(card, Qt::AlignCenter, QStringLiteral("请选择元素"));
        return;
    }

    const qreal cw = card.width(), ch = card.height();
    const qreal margin = qMax(12.0, cw * 0.04);

    // ========== 布局策略：根据宽高比自动选择 ==========
    const bool wide = cw > ch * 1.5;  // 宽屏：左右分栏
    const bool tall = ch > cw * 1.2;  // 高屏：上下分栏

    if (wide) {
        // ---------- 宽屏：左侧符号，右侧文字+底部信息 ----------
        const qreal symSize = qMin(qreal(80), ch * 0.6);
        const qreal symW = qMax(symSize * 1.6, cw * 0.38);
        const QRectF symRect(card.left() + margin, card.top() + margin, symW, ch - 2 * margin);

        // 大号符号
        {
            QFont f = p.font();
            f.setPixelSize(qMax(28, int(symSize)));
            f.setBold(true);
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 245));
            p.drawText(symRect, Qt::AlignCenter, m_e.symbol);
        }

        // 右上角原子序数
        {
            QFont f = p.font();
            f.setPixelSize(qMax(11, int(ch * 0.08)));
            f.setBold(true);
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 170));
            p.drawText(card.adjusted(0, margin, -margin, 0),
                       Qt::AlignTop | Qt::AlignRight,
                       QStringLiteral("Z = %1").arg(m_e.atomicNumber));
        }

        // 右侧文字区
        const qreal textLeft = symRect.right() + margin;
        const qreal textW = qMax(qreal(100), card.right() - textLeft - margin);
        {
            // 中文名
            QFont f = p.font();
            f.setPixelSize(qMax(15, int(ch * 0.18)));
            f.setBold(true);
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 245));
            const QFontMetrics fm(f);
            p.drawText(QRectF(textLeft, card.top() + ch * 0.18, textW, ch * 0.28),
                       Qt::AlignLeft | Qt::AlignVCenter,
                       fm.elidedText(m_e.nameCn, Qt::ElideRight, int(textW)));

            // 英文名
            f.setPixelSize(qMax(11, int(ch * 0.09)));
            f.setBold(false);
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 180));
            const QFontMetrics fm2(f);
            p.drawText(QRectF(textLeft, card.top() + ch * 0.48, textW, ch * 0.2),
                       Qt::AlignLeft | Qt::AlignVCenter,
                       fm2.elidedText(m_e.name, Qt::ElideRight, int(textW)));
        }

        // 底部：分类胶囊 + 原子量（在右侧区域底部）
        {
            QFont f = p.font();
            f.setPixelSize(qMax(10, int(ch * 0.085)));
            f.setBold(true);
            p.setFont(f);

            const QFontMetrics fm(f);
            const QString pill = m_e.category;
            const int pw = fm.horizontalAdvance(pill) + 20;
            const qreal pillH = qMax(qreal(20), ch * 0.15);
            const QRectF pillRect(textLeft, card.bottom() - pillH - margin * 0.5, pw, pillH);

            p.setPen(Qt::NoPen);
            p.setBrush(QColor(255, 255, 255, 46));
            p.drawRoundedRect(pillRect, pillH / 2, pillH / 2);
            p.setPen(QColor(255, 255, 255, 235));
            p.drawText(pillRect, Qt::AlignCenter, pill);

            f.setBold(false);
            f.setPixelSize(qMax(9, int(ch * 0.075)));
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 170));
            p.drawText(QRectF(pillRect.right() + 10, pillRect.top(),
                              qMax(qreal(80), card.right() - pillRect.right() - margin), pillH),
                       Qt::AlignLeft | Qt::AlignVCenter,
                       QStringLiteral("原子量 %1").arg(QString::number(m_e.atomicMass, 'f', 3)));
        }
    } else if (tall) {
        // ---------- 高屏：上部符号+文字，下部分类+原子量 ----------
        const qreal symSize = qMin(qreal(90), cw * 0.5);
        const QRectF symRect(card.left() + margin, card.top() + margin, cw - 2 * margin, ch * 0.45);

        // 大号符号
        {
            QFont f = p.font();
            f.setPixelSize(qMax(36, int(symSize)));
            f.setBold(true);
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 245));
            p.drawText(symRect, Qt::AlignCenter, m_e.symbol);
        }

        // 右上角原子序数
        {
            QFont f = p.font();
            f.setPixelSize(qMax(11, int(ch * 0.06)));
            f.setBold(true);
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 170));
            p.drawText(card.adjusted(0, margin, -margin, 0),
                       Qt::AlignTop | Qt::AlignRight,
                       QStringLiteral("Z = %1").arg(m_e.atomicNumber));
        }

        // 文字区（符号下方）
        const qreal textTop = symRect.bottom() + margin * 0.5;
        const qreal textH = ch * 0.3;
        {
            QFont f = p.font();
            f.setPixelSize(qMax(14, int(ch * 0.1)));
            f.setBold(true);
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 245));
            const QFontMetrics fm(f);
            p.drawText(QRectF(card.left() + margin, textTop, cw - 2 * margin, textH * 0.6),
                       Qt::AlignHCenter | Qt::AlignTop,
                       fm.elidedText(m_e.nameCn, Qt::ElideRight, int(cw - 2 * margin)));

            f.setPixelSize(qMax(10, int(ch * 0.07)));
            f.setBold(false);
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 180));
            const QFontMetrics fm2(f);
            p.drawText(QRectF(card.left() + margin, textTop + textH * 0.55, cw - 2 * margin, textH * 0.5),
                       Qt::AlignHCenter | Qt::AlignTop,
                       fm2.elidedText(m_e.name, Qt::ElideRight, int(cw - 2 * margin)));
        }

        // 底部：分类胶囊 + 原子量（居中横排）
        const qreal bottomY = card.bottom() - margin;
        {
            QFont f = p.font();
            f.setPixelSize(qMax(10, int(ch * 0.07)));
            f.setBold(true);
            p.setFont(f);

            const QFontMetrics fm(f);
            const QString pill = m_e.category;
            const int pw = fm.horizontalAdvance(pill) + 20;
            const qreal pillH = qMax(qreal(22), ch * 0.1);
            const QRectF pillRect((cw - pw) / 2 - 60, bottomY - pillH, pw, pillH);

            p.setPen(Qt::NoPen);
            p.setBrush(QColor(255, 255, 255, 46));
            p.drawRoundedRect(pillRect, pillH / 2, pillH / 2);
            p.setPen(QColor(255, 255, 255, 235));
            p.drawText(pillRect, Qt::AlignCenter, pill);

            f.setBold(false);
            f.setPixelSize(qMax(9, int(ch * 0.06)));
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 170));
            const QString massText = QStringLiteral("原子量 %1").arg(QString::number(m_e.atomicMass, 'f', 3));
            const int mw = fm.horizontalAdvance(massText) + 20;
            const QRectF massRect(pillRect.right() + 10, bottomY - pillH, mw, pillH);
            p.drawText(massRect, Qt::AlignLeft | Qt::AlignVCenter, massText);
        }
    } else {
        // ---------- 标准比例：紧凑左右布局 ----------
        const qreal symSize = qMin(qreal(72), ch * 0.55);
        const qreal symW = qMax(symSize * 1.8, cw * 0.45);
        const QRectF symRect(card.left() + margin, card.top() + margin, symW, ch - 2 * margin);

        // 大号符号
        {
            QFont f = p.font();
            f.setPixelSize(qMax(28, int(symSize)));
            f.setBold(true);
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 245));
            p.drawText(symRect, Qt::AlignCenter, m_e.symbol);
        }

        // 右上角原子序数
        {
            QFont f = p.font();
            f.setPixelSize(qMax(11, int(ch * 0.08)));
            f.setBold(true);
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 170));
            p.drawText(card.adjusted(0, margin, -margin, 0),
                       Qt::AlignTop | Qt::AlignRight,
                       QStringLiteral("Z = %1").arg(m_e.atomicNumber));
        }

        // 右侧文字区
        const qreal textLeft = symRect.right() + margin;
        const qreal textW = qMax(qreal(80), card.right() - textLeft - margin);
        {
            // 中文名
            QFont f = p.font();
            f.setPixelSize(qMax(14, int(ch * 0.18)));
            f.setBold(true);
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 245));
            const QFontMetrics fm(f);
            p.drawText(QRectF(textLeft, card.top() + ch * 0.2, textW, ch * 0.28),
                       Qt::AlignLeft | Qt::AlignVCenter,
                       fm.elidedText(m_e.nameCn, Qt::ElideRight, int(textW)));

            // 英文名
            f.setPixelSize(qMax(10, int(ch * 0.09)));
            f.setBold(false);
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 180));
            const QFontMetrics fm2(f);
            p.drawText(QRectF(textLeft, card.top() + ch * 0.5, textW, ch * 0.2),
                       Qt::AlignLeft | Qt::AlignVCenter,
                       fm2.elidedText(m_e.name, Qt::ElideRight, int(textW)));
        }

        // 底部：分类胶囊 + 原子量
        {
            QFont f = p.font();
            f.setPixelSize(qMax(10, int(ch * 0.085)));
            f.setBold(true);
            p.setFont(f);

            const QFontMetrics fm(f);
            const QString pill = m_e.category;
            const int pw = fm.horizontalAdvance(pill) + 20;
            const qreal pillH = qMax(qreal(20), ch * 0.15);
            const QRectF pillRect(textLeft, card.bottom() - pillH - margin * 0.5, pw, pillH);

            p.setPen(Qt::NoPen);
            p.setBrush(QColor(255, 255, 255, 46));
            p.drawRoundedRect(pillRect, pillH / 2, pillH / 2);
            p.setPen(QColor(255, 255, 255, 235));
            p.drawText(pillRect, Qt::AlignCenter, pill);

            f.setBold(false);
            f.setPixelSize(qMax(9, int(ch * 0.075)));
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 170));
            p.drawText(QRectF(pillRect.right() + 10, pillRect.top(),
                              qMax(qreal(80), card.right() - pillRect.right() - margin), pillH),
                       Qt::AlignLeft | Qt::AlignVCenter,
                       QStringLiteral("原子量 %1").arg(QString::number(m_e.atomicMass, 'f', 3)));
        }
    }
}

// ==================== ElementDetailPanel ====================

ElementDetailPanel::ElementDetailPanel(QWidget *parent) : QWidget(parent) {
    setObjectName("glassPanel");
    setMinimumWidth(200);
    setSizePolicy(QSizePolicy::Expanding, QSizePolicy::Expanding);

    auto *lay = new QVBoxLayout(this);
    lay->setContentsMargins(16, 16, 16, 16);
    lay->setSpacing(12);

    m_title = new QLabel("选择元素", this);
    m_title->setObjectName("titleText");
    QFont f = m_title->font(); f.setPointSize(20); f.setBold(true);
    m_title->setFont(f);

    m_subtitle = new QLabel("点击周期表任意元素查看详细信息", this);
    m_subtitle->setObjectName("subTitle");
    m_subtitle->setWordWrap(true);

    lay->addWidget(m_title);
    lay->addWidget(m_subtitle);

    m_hero = new ElementHeroCard(this);
    lay->addWidget(m_hero, 0);  // Hero 不拉伸，按 sizeHint 定高

    auto *line = new QFrame(this);
    line->setFrameShape(QFrame::HLine);
    line->setFixedHeight(1);
    line->setStyleSheet("background: rgba(148,163,184,45); border:none;");
    lay->addWidget(line);

    auto *scroll = new QScrollArea(this);
    scroll->setWidgetResizable(true);
    scroll->setFrameShape(QFrame::NoFrame);
    scroll->setHorizontalScrollBarPolicy(Qt::ScrollBarAlwaysOff);
    scroll->setStyleSheet("QScrollArea{background:transparent;border:none;} "
                          "QScrollBar:vertical{background:transparent;width:6px;margin:0;} "
                          "QScrollBar::handle:vertical{background:rgba(148,163,184,60);border-radius:3px;min-height:30px;} "
                          "QScrollBar::handle:vertical:hover{background:rgba(148,163,184,110);} "
                          "QScrollBar::add-line:vertical,QScrollBar::sub-line:vertical{border:none;background:none;height:0;}");

    auto *inner = new QWidget();
    inner->setObjectName("detailInner");
    m_grid = new QGridLayout(inner);
    m_grid->setContentsMargins(0, 2, 4, 2);
    m_grid->setHorizontalSpacing(12);
    m_grid->setVerticalSpacing(4);  // 稍微加大行间距
    scroll->setWidget(inner);
    lay->addWidget(scroll, 1);  // ScrollArea 撑满剩余空间，19 行属性完整可滚动
}

void ElementDetailPanel::ensureRow(int row) {
    while (int(m_keyLabels.size()) <= row) {
        auto *lk = new QLabel(this);
        lk->setObjectName("propKey");
        lk->setStyleSheet("color:#8fa3bd; font-size:12px; background:transparent;");
        lk->setMinimumWidth(60);
        m_keyLabels.append(lk);

        auto *lv = new QLabel(this);
        lv->setObjectName("propVal");
        lv->setStyleSheet("color:#e8eef7; font-size:13px; background:transparent;");
        lv->setWordWrap(true);
        lv->setTextInteractionFlags(Qt::TextSelectableByMouse);
        m_valLabels.append(lv);
    }
}

void ElementDetailPanel::clearGrid() {
    m_usedRows = 0;
    // 从布局中移除但不删除控件，保留在复用池中；只把本次会用到的行重新 add
    for (int i = 0; i < int(m_keyLabels.size()); ++i) {
        m_grid->removeWidget(m_keyLabels[i]);
        m_grid->removeWidget(m_valLabels[i]);
        m_keyLabels[i]->hide();
        m_valLabels[i]->hide();
    }
}

void ElementDetailPanel::setElement(const ElementData &e) {
    PTLog::debug() << "详情面板更新: Z=" << e.atomicNumber << e.symbol << e.nameCn;
    m_title->setText(QString("%1 · %2").arg(e.nameCn, e.symbol));
    m_subtitle->setText(QString("第 %1 周期  ·  第 %2 族  ·  %3")
                            .arg(e.period).arg(e.group).arg(e.category));
    m_hero->setElement(e);

    clearGrid();
    int row = 0;
    auto add = [&](const QString &k, const QString &v) {
        ensureRow(row);
        auto *lk = m_keyLabels[row];
        auto *lv = m_valLabels[row];
        lk->setText(k);
        lv->setText(v);
        lk->show();
        lv->show();
        m_grid->addWidget(lk, row, 0, Qt::AlignTop | Qt::AlignLeft);
        m_grid->addWidget(lv, row, 1, Qt::AlignTop);
        m_grid->setRowMinimumHeight(row, 26);
        row++;
    };

    const QString dash = QStringLiteral("—");
    auto num = [&](double v, int prec) {
        return v > 0.0 ? QString::number(v, 'f', prec) : dash;
    };

    add("原子序数", QString::number(e.atomicNumber));
    add("元素符号", e.symbol);
    add("中文名", e.nameCn);
    add("英文名", e.name);
    add("分类", e.category);
    add("原子量", QString::number(e.atomicMass, 'f', 4));
    add("周期 / 族", QString("%1 / %2").arg(e.period).arg(e.group));
    add("区块", e.block.toUpper());
    add("电子构型", e.electronConfig);
    add("电负性", e.electronegativity > 0 ? QString::number(e.electronegativity, 'f', 2) : dash);
    add("密度 (g/cm³)", e.density > 0 ? QString::number(e.density, 'g', 4) : dash);
    add("熔点 (K)", num(e.meltingPoint, 2));
    add("沸点 (K)", num(e.boilingPoint, 2));
    add("常温状态", e.phaseAtSTP == "Solid" ? QStringLiteral("固态")
                          : e.phaseAtSTP == "Liquid" ? QStringLiteral("液态")
                          : e.phaseAtSTP == "Gas" ? QStringLiteral("气态")
                          : QStringLiteral("未知"));
    add("价电子数", QString::number(e.valenceElectrons));
    add("发现年份", e.discovery == "Ancient" ? QStringLiteral("古代已知") : e.discovery);

    m_grid->setColumnStretch(1, 1);
}