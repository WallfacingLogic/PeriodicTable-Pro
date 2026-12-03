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
#include <QStringList>

// ==================== ElementHeroCard ====================

ElementHeroCard::ElementHeroCard(QWidget *parent) : QWidget(parent) {
    setSizePolicy(QSizePolicy::Expanding, QSizePolicy::MinimumExpanding);
    // 不再写死最小高度，由 sizeHint() 根据内容动态决定
}

QSize ElementHeroCard::sizeHint() const {
    if (!m_has) return QSize(200, 90);
    // 紧凑默认高度：符号区+文字区+底部胶囊，约 100-110px
    return QSize(200, 105);
}

QSize ElementHeroCard::minimumSizeHint() const {
    return QSize(160, 80);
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
    // 更紧凑的边距
    const qreal margin = qMax(8.0, cw * 0.025);

    // ========== 布局策略：根据宽高比自动选择 ==========
    const bool wide = cw > ch * 1.3;  // 降低阈值，更容易触发宽屏布局
    const bool tall = ch > cw * 1.1;  // 降低阈值

    if (wide) {
        // ---------- 宽屏：左侧符号，右侧文字+底部信息 ----------
        const qreal symSize = qMin(qreal(64), ch * 0.5);  // 减小符号最大尺寸
        const qreal symW = qMax(symSize * 1.4, cw * 0.35);  // 符号区更窄
        const QRectF symRect(card.left() + margin, card.top() + margin, symW, ch - 2 * margin);

        // 大号符号
        {
            QFont f = p.font();
            f.setPixelSize(qMax(22, int(symSize)));  // 减小基准字号
            f.setBold(true);
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 245));
            p.drawText(symRect, Qt::AlignCenter, m_e.symbol);
        }

        // 右上角原子序数
        {
            QFont f = p.font();
            f.setPixelSize(qMax(10, int(ch * 0.07)));  // 减小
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
            f.setPixelSize(qMax(13, int(ch * 0.16)));  // 减小
            f.setBold(true);
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 245));
            const QFontMetrics fm(f);
            p.drawText(QRectF(textLeft, card.top() + ch * 0.15, textW, ch * 0.26),
                       Qt::AlignLeft | Qt::AlignVCenter,
                       fm.elidedText(m_e.nameCn, Qt::ElideRight, int(textW)));

            // 英文名
            f.setPixelSize(qMax(9, int(ch * 0.08)));  // 减小
            f.setBold(false);
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 180));
            const QFontMetrics fm2(f);
            p.drawText(QRectF(textLeft, card.top() + ch * 0.44, textW, ch * 0.18),
                       Qt::AlignLeft | Qt::AlignVCenter,
                       fm2.elidedText(m_e.name, Qt::ElideRight, int(textW)));
        }

        // 底部：分类胶囊 + 原子量
        {
            QFont f = p.font();
            f.setPixelSize(qMax(9, int(ch * 0.075)));  // 减小
            f.setBold(true);
            p.setFont(f);

            const QFontMetrics fm(f);
            const QString pill = m_e.category;
            const int pw = fm.horizontalAdvance(pill) + 16;  // 减小内边距
            const qreal pillH = qMax(qreal(18), ch * 0.13);  // 减小
            const QRectF pillRect(textLeft, card.bottom() - pillH - margin * 0.3, pw, pillH);

            p.setPen(Qt::NoPen);
            p.setBrush(QColor(255, 255, 255, 46));
            p.drawRoundedRect(pillRect, pillH / 2, pillH / 2);
            p.setPen(QColor(255, 255, 255, 235));
            p.drawText(pillRect, Qt::AlignCenter, pill);

            f.setBold(false);
            f.setPixelSize(qMax(8, int(ch * 0.065)));  // 减小
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 170));
            p.drawText(QRectF(pillRect.right() + 8, pillRect.top(),
                              qMax(qreal(60), card.right() - pillRect.right() - margin), pillH),
                       Qt::AlignLeft | Qt::AlignVCenter,
                       QStringLiteral("原子量 %1").arg(QString::number(m_e.atomicMass, 'f', 3)));
        }
    } else if (tall) {
        // ---------- 高屏：上部符号+文字，下部分类+原子量 ----------
        const qreal symSize = qMin(qreal(72), cw * 0.45);  // 减小
        const QRectF symRect(card.left() + margin, card.top() + margin, cw - 2 * margin, ch * 0.4);

        // 大号符号
        {
            QFont f = p.font();
            f.setPixelSize(qMax(28, int(symSize)));  // 减小
            f.setBold(true);
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 245));
            p.drawText(symRect, Qt::AlignCenter, m_e.symbol);
        }

        // 右上角原子序数
        {
            QFont f = p.font();
            f.setPixelSize(qMax(10, int(ch * 0.055)));  // 减小
            f.setBold(true);
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 170));
            p.drawText(card.adjusted(0, margin, -margin, 0),
                       Qt::AlignTop | Qt::AlignRight,
                       QStringLiteral("Z = %1").arg(m_e.atomicNumber));
        }

        // 文字区（符号下方）
        const qreal textTop = symRect.bottom() + margin * 0.3;
        const qreal textH = ch * 0.25;  // 减小
        {
            QFont f = p.font();
            f.setPixelSize(qMax(12, int(ch * 0.09)));  // 减小
            f.setBold(true);
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 245));
            const QFontMetrics fm(f);
            p.drawText(QRectF(card.left() + margin, textTop, cw - 2 * margin, textH * 0.6),
                       Qt::AlignHCenter | Qt::AlignTop,
                       fm.elidedText(m_e.nameCn, Qt::ElideRight, int(cw - 2 * margin)));

            f.setPixelSize(qMax(9, int(ch * 0.06)));  // 减小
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
            f.setPixelSize(qMax(9, int(ch * 0.06)));  // 减小
            f.setBold(true);
            p.setFont(f);

            const QFontMetrics fm(f);
            const QString pill = m_e.category;
            const int pw = fm.horizontalAdvance(pill) + 16;  // 减小
            const qreal pillH = qMax(qreal(20), ch * 0.09);  // 减小
            const QRectF pillRect((cw - pw) / 2 - 50, bottomY - pillH, pw, pillH);

            p.setPen(Qt::NoPen);
            p.setBrush(QColor(255, 255, 255, 46));
            p.drawRoundedRect(pillRect, pillH / 2, pillH / 2);
            p.setPen(QColor(255, 255, 255, 235));
            p.drawText(pillRect, Qt::AlignCenter, pill);

            f.setBold(false);
            f.setPixelSize(qMax(8, int(ch * 0.05)));  // 减小
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 170));
            const QString massText = QStringLiteral("原子量 %1").arg(QString::number(m_e.atomicMass, 'f', 3));
            const int mw = fm.horizontalAdvance(massText) + 16;
            const QRectF massRect(pillRect.right() + 8, bottomY - pillH, mw, pillH);
            p.drawText(massRect, Qt::AlignLeft | Qt::AlignVCenter, massText);
        }
    } else {
        // ---------- 标准比例：紧凑左右布局 ----------
        const qreal symSize = qMin(qreal(56), ch * 0.5);  // 减小
        const qreal symW = qMax(symSize * 1.5, cw * 0.4);  // 符号区更窄
        const QRectF symRect(card.left() + margin, card.top() + margin, symW, ch - 2 * margin);

        // 大号符号
        {
            QFont f = p.font();
            f.setPixelSize(qMax(20, int(symSize)));  // 减小
            f.setBold(true);
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 245));
            p.drawText(symRect, Qt::AlignCenter, m_e.symbol);
        }

        // 右上角原子序数
        {
            QFont f = p.font();
            f.setPixelSize(qMax(10, int(ch * 0.07)));  // 减小
            f.setBold(true);
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 170));
            p.drawText(card.adjusted(0, margin, -margin, 0),
                       Qt::AlignTop | Qt::AlignRight,
                       QStringLiteral("Z = %1").arg(m_e.atomicNumber));
        }

        // 右侧文字区
        const qreal textLeft = symRect.right() + margin;
        const qreal textW = qMax(qreal(60), card.right() - textLeft - margin);
        {
            // 中文名
            QFont f = p.font();
            f.setPixelSize(qMax(12, int(ch * 0.16)));  // 减小
            f.setBold(true);
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 245));
            const QFontMetrics fm(f);
            p.drawText(QRectF(textLeft, card.top() + ch * 0.15, textW, ch * 0.26),
                       Qt::AlignLeft | Qt::AlignVCenter,
                       fm.elidedText(m_e.nameCn, Qt::ElideRight, int(textW)));

            // 英文名
            f.setPixelSize(qMax(9, int(ch * 0.08)));  // 减小
            f.setBold(false);
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 180));
            const QFontMetrics fm2(f);
            p.drawText(QRectF(textLeft, card.top() + ch * 0.44, textW, ch * 0.18),
                       Qt::AlignLeft | Qt::AlignVCenter,
                       fm2.elidedText(m_e.name, Qt::ElideRight, int(textW)));
        }

        // 底部：分类胶囊 + 原子量
        {
            QFont f = p.font();
            f.setPixelSize(qMax(9, int(ch * 0.075)));  // 减小
            f.setBold(true);
            p.setFont(f);

            const QFontMetrics fm(f);
            const QString pill = m_e.category;
            const int pw = fm.horizontalAdvance(pill) + 16;  // 减小
            const qreal pillH = qMax(qreal(18), ch * 0.13);  // 减小
            const QRectF pillRect(textLeft, card.bottom() - pillH - margin * 0.3, pw, pillH);

            p.setPen(Qt::NoPen);
            p.setBrush(QColor(255, 255, 255, 46));
            p.drawRoundedRect(pillRect, pillH / 2, pillH / 2);
            p.setPen(QColor(255, 255, 255, 235));
            p.drawText(pillRect, Qt::AlignCenter, pill);

            f.setBold(false);
            f.setPixelSize(qMax(8, int(ch * 0.065)));  // 减小
            p.setFont(f);
            p.setPen(QColor(255, 255, 255, 170));
            p.drawText(QRectF(pillRect.right() + 8, pillRect.top(),
                              qMax(qreal(60), card.right() - pillRect.right() - margin), pillH),
                       Qt::AlignLeft | Qt::AlignVCenter,
                       QStringLiteral("原子量 %1").arg(QString::number(m_e.atomicMass, 'f', 3)));
        }
    }
}

// ==================== ElementDetailPanel ====================

ElementDetailPanel::ElementDetailPanel(QWidget *parent) : QWidget(parent) {
    setObjectName("glassPanel");
    setMinimumWidth(180);  // 更窄的最小宽度
    setSizePolicy(QSizePolicy::Expanding, QSizePolicy::Expanding);

    auto *lay = new QVBoxLayout(this);
    lay->setContentsMargins(12, 10, 12, 10);  // 更紧凑的边距
    lay->setSpacing(8);  // 减小间距

    m_title = new QLabel("选择元素", this);
    m_title->setObjectName("titleText");
    QFont f = m_title->font(); f.setPointSize(16); f.setBold(true);  // 减小标题字号
    m_title->setFont(f);

    m_subtitle = new QLabel("点击周期表任意元素查看详细信息", this);
    m_subtitle->setObjectName("subTitle");
    m_subtitle->setWordWrap(true);

    lay->addWidget(m_title);
    lay->addWidget(m_subtitle);

    m_hero = new ElementHeroCard(this);
    lay->addWidget(m_hero, 0);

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
                          "QScrollBar:vertical{background:transparent;width:5px;margin:0;} "  // 更细的滚动条
                          "QScrollBar::handle:vertical{background:rgba(148,163,184,60);border-radius:2.5px;min-height:24px;} "
                          "QScrollBar::handle:vertical:hover{background:rgba(148,163,184,110);} "
                          "QScrollBar::add-line:vertical,QScrollBar::sub-line:vertical{border:none;background:none;height:0;}");

    auto *inner = new QWidget();
    inner->setObjectName("detailInner");
    m_grid = new QGridLayout(inner);
    m_grid->setContentsMargins(0, 0, 2, 0);  // 减小边距
    m_grid->setHorizontalSpacing(8);  // 减小水平间距
    m_grid->setVerticalSpacing(2);  // 减小垂直间距
    scroll->setWidget(inner);
    lay->addWidget(scroll, 1);
}

void ElementDetailPanel::ensureRow(int row) {
    while (int(m_keyLabels.size()) <= row) {
        auto *lk = new QLabel(this);
        lk->setObjectName("propKey");
        lk->setStyleSheet("color:#8fa3bd; font-size:12px; background:transparent;");
        lk->setFixedWidth(m_keyWidth);
        lk->setAlignment(Qt::AlignRight | Qt::AlignVCenter);
        m_keyLabels.append(lk);

        auto *lv = new QLabel(this);
        lv->setObjectName("propVal");
        lv->setStyleSheet("color:#e8eef7; font-size:12.5px; background:transparent;");
        lv->setWordWrap(true);
        lv->setAlignment(Qt::AlignLeft | Qt::AlignVCenter);
        lv->setTextInteractionFlags(Qt::TextSelectableByMouse);
        m_valLabels.append(lv);
    }
}

// 键列宽度随面板宽度自适应：窄面板收窄到 58px，宽面板最多 92px。
// 这样窄屏下"周期 / 族"这类长键名不会挤占数值列。
void ElementDetailPanel::updateKeyWidth() {
    const int avail = width() - 24 /*左右边距*/ - 8 /*列间距*/ - 5 /*滚动条*/;
    int kw = qBound(58, int(avail * 0.30), 92);
    if (kw == m_keyWidth) return;
    m_keyWidth = kw;
    for (auto *lk : m_keyLabels) lk->setFixedWidth(kw);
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
    m_current = e;
    m_hasCurrent = true;
    m_title->setText(QString("%1 · %2").arg(e.nameCn, e.symbol));
    m_subtitle->setText(QString("第 %1 周期  ·  第 %2 族  ·  %3")
                            .arg(e.period).arg(e.group).arg(e.category));
    m_hero->setElement(e);
    refill();
}

// 按当前面板宽度重排版（宽度变化时由 resizeEvent 调用）
void ElementDetailPanel::resizeEvent(QResizeEvent *e) {
    QWidget::resizeEvent(e);
    const int before = m_keyWidth;
    updateKeyWidth();
    // 键列宽度变了才需要重新填（温度行格式也随宽度切换）
    if (m_hasCurrent && before != m_keyWidth) refill();
}

void ElementDetailPanel::refill() {
    if (!m_hasCurrent) return;
    const ElementData &e = m_current;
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
        m_grid->addWidget(lk, row, 0, Qt::AlignTop | Qt::AlignRight);
        m_grid->addWidget(lv, row, 1, Qt::AlignTop | Qt::AlignLeft);
        m_grid->setRowMinimumHeight(row, 26);
        row++;
    };

    const QString dash = QStringLiteral("—");

    // 智能数值格式：按量级选精度，绝不出现科学计数法（8.988e-05 -> 0.00008988）
    auto fmt = [](double v) -> QString {
        if (!(v > 0.0)) return QStringLiteral("—");
        int prec;
        if (v >= 1000.0)      prec = 1;
        else if (v >= 100.0)  prec = 2;
        else if (v >= 1.0)    prec = 4;
        else if (v >= 0.01)   prec = 5;
        else if (v >= 0.0001) prec = 8;
        else                  prec = 10;
        QString s = QString::number(v, 'f', prec);
        if (s.contains('.')) {
            while (s.endsWith('0')) s.chop(1);
            if (s.endsWith('.')) s.chop(1);
        }
        return s;
    };
    // 开尔文 -> 摄氏度（保留 2 位，去掉多余 0）
    auto kelvinToC = [](double k) -> QString {
        double c = k - 273.15;
        QString s = QString::number(c, 'f', 2);
        while (s.endsWith('0')) s.chop(1);
        if (s.endsWith('.')) s.chop(1);
        return s;
    };
    // 窄面板（数值列 < 150px）下温度只显示 K，避免折行
    const int valW = width() - 24 - m_keyWidth - 8 - 5;
    const bool compact = valW < 150;
    auto tempRow = [&](double k) -> QString {
        if (!(k > 0.0)) return dash;
        if (compact) return fmt(k) + QStringLiteral(" K");
        return QStringLiteral("%1 K  (%2 °C)").arg(fmt(k), kelvinToC(k));
    };

    add("原子序数", QString::number(e.atomicNumber));
    add("元素符号", e.symbol);
    add("中文名", e.nameCn);
    add("英文名", e.name);
    add("分类", e.category);
    add("金属性", ElementDatabase::className(e.classIndex));
    add("原子量", fmt(e.atomicMass) + QStringLiteral(" u"));
    add("周期 / 族", QString("%1 / %2").arg(e.period).arg(e.group));
    add("区块", e.block.toUpper());
    add("电子构型", e.electronConfig);
    add("电负性", e.electronegativity > 0 ? fmt(e.electronegativity) : dash);
    add("密度", e.density > 0 ? fmt(e.density) + QStringLiteral(" g/cm³") : dash);
    add("熔点", tempRow(e.meltingPoint));
    add("沸点", tempRow(e.boilingPoint));
    add("常温状态", e.phaseAtSTP == "Solid" ? QStringLiteral("固态")
                          : e.phaseAtSTP == "Liquid" ? QStringLiteral("液态")
                          : e.phaseAtSTP == "Gas" ? QStringLiteral("气态")
                          : QStringLiteral("未知"));
    add("价电子数", QString::number(e.valenceElectrons));
    add("化合价", e.valences.isEmpty() ? QStringLiteral("未知") : e.valences);
    add("发现年份", e.discovery == "Ancient" ? QStringLiteral("古代已知") : e.discovery);

    m_grid->setColumnStretch(1, 1);
    m_usedRows = row;   // 记录实际使用的行数（此前漏掉，导致自检统计不到行）
}

QString ElementDetailPanel::layoutReport() const {
    QStringList out;
    out << QString("面板 %1x%2  hero %3x%4")
               .arg(width()).arg(height())
               .arg(m_hero->width()).arg(m_hero->height());
    const QFontMetrics fmKey(m_keyLabels.isEmpty() ? font() : m_keyLabels[0]->font());
    for (int i = 0; i < m_usedRows && i < int(m_keyLabels.size()); ++i) {
        const QLabel *lk = m_keyLabels[i];
        const QLabel *lv = m_valLabels[i];
        const int keyNeed = fmKey.horizontalAdvance(lk->text());
        const QFontMetrics fmVal(lv->font());
        // 值可能有换行，取最长行
        int valNeed = 0;
        for (const QString &ln : lv->text().split('\n'))
            valNeed = qMax(valNeed, fmVal.horizontalAdvance(ln));
        const QString flag = (valNeed > lv->width() + 1 && !lv->wordWrap())
                                 ? QStringLiteral("  <== 裁切")
                                 : QString();
        out << QString("%1: key[%2/%3] val[%4/%5]%6")
                   .arg(lk->text()).arg(keyNeed).arg(lk->width())
                   .arg(valNeed).arg(lv->width()).arg(flag);
    }
    return out.join('\n');
}