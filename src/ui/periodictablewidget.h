#ifndef PERIODICTABLEWIDGET_H
#define PERIODICTABLEWIDGET_H

#include <QWidget>
#include <QVector>
#include <QPixmap>
#include <QTimer>
#include "elementdata.h"

class QVariantAnimation;

class PeriodicTableWidget : public QWidget {
    Q_OBJECT
public:
    explicit PeriodicTableWidget(QWidget *parent = nullptr);
    void setElements(const QVector<ElementData> &els);
    void setCategoryFilter(quint32 catMask);
    // 分类方案切换：useClass=false 用 10 大类化学分类，=true 用 金属/非金属/稀有气体
    void setFilterMode(bool useClass, quint32 mask);
    bool filterUsesClass() const { return m_useClass; }
    void demoHover(int z);
    void selectByZ(int z);           // 程序化选中（键盘导航 / 搜索跳转共用）
    int selectedZ() const { return m_selectedZ; }
    QSize sizeHint() const override;
    // 开发自检：返回缓存构建耗时（毫秒），用于量化性能优化
    QString perfReport() const;
signals:
    void elementSelected(int atomicNumber);
protected:
    void paintEvent(QPaintEvent *e) override;
    void mousePressEvent(QMouseEvent *e) override;
    void mouseMoveEvent(QMouseEvent *e) override;
    void leaveEvent(QEvent *e) override;
    void resizeEvent(QResizeEvent *e) override;
    void keyPressEvent(QKeyEvent *e) override;
    bool focusNextPrevChild(bool next) override { Q_UNUSED(next) return false; }
private:
    struct Cell {
        QRect rect;
        int z = 0;
        quint32 elementIndex = 0;
        bool placeholder = false;
        QString placeholderText;
    };
    QVector<Cell> m_cells;
    // 按 Z 索引的格子指针（z 1..118），hoverCellRect / paintEvent 从 O(N) 变 O(1)
    const Cell *m_cellByZ[119] = {};
    QVector<int> m_hitGrid;       // 18x10 O(1) 命中查表
    int m_side = 40;
    int m_startX = 0;
    int m_startY = 0;
    int m_hoverZ = 0;
    int m_selectedZ = 0;
    quint32 m_catMask = ElementDatabase::kAllCategories;
    // 第二套分类（金属性）：useClass=true 时启用 m_classMask
    bool m_useClass = false;
    quint32 m_classMask = ElementDatabase::kAllClasses;
    // 当前生效的过滤掩码与 dim 判定（随模式切换）
    quint32 activeMask() const { return m_useClass ? m_classMask : m_catMask; }
    bool isDimmed(quint32 categoryIndex, quint32 classIndex) const {
        const quint32 m = activeMask();
        const quint32 idx = m_useClass ? classIndex : categoryIndex;
        const quint32 cnt = m_useClass ? ElementDatabase::kClassCount : ElementDatabase::categoryCount();
        return m == 0 || idx >= cnt || ((m & (quint32(1) << idx)) == 0);
    }

    // 两张严格 1:1 的静态缓存：
    //  m_bgPix   — 背景渐变/光晕
    //  m_tablePix— 标签 + 所有格子 + 图例（不含悬停）
    // 悬停态永不写入缓存；每次刷新都从缓存按脏区 1:1 blit 覆盖旧痕迹，
    // 从数学上杜绝"缩放拉伸"与"抗锯齿残影累积"。
    QPixmap m_bgPix;
    QSize m_bgLogical;
    bool m_bgDirty = true;
    QPixmap m_tablePix;
    QSize m_tableLogical;
    bool m_tableDirty = true;
    // 每个格子的预渲染小图（含圆角/渐变/高光/边框/文字），尺寸变化时整体重建。
    // 正常态一次性渲染；悬停态 / 选中态 / 选中+悬停态**按需懒渲染**，
    // 绝大多数格子永远不会被选中，省下约 75% 的 sprite 渲染与内存。
    // sprite 不含 dim 态：dim 由合成时 setOpacity 低透明度 blit 实现。
    mutable QVector<QPixmap> m_cellPix;          // 与 m_cells 同序（正常态 / placeholder）
    mutable QVector<QPixmap> m_cellPixHover;     // 悬停态（懒）
    mutable QVector<QPixmap> m_cellPixSel;       // 选中态（懒）
    mutable QVector<QPixmap> m_cellPixSelHover;  // 选中+悬停（懒）
    bool m_cellPixDirty = true;
    // 取指定状态的 sprite；未渲染则就地渲染后返回。返回引用避免拷贝。
    const QPixmap &statePix(int idx, bool hover, bool sel) const;
    void ensureCellPix();
    // 按格子边长缓存的字体，避免每次绘制都新建 QFont
    struct CellFonts {
        int side = -1;
        QFont num;    // 原子序数
        QFont sym;    // 元素符号
        QFont name;   // 中文名
        QFont ph;     // 占位符 57-71
    };
    mutable CellFonts m_fonts;
    void ensureCellFonts(int side) const;

    // 性能计时（自检用）
    mutable qint64 m_tSpriteBuild = 0;   // 正常态 sprite 全量构建耗时
    mutable int m_spriteBuildCount = 0;  // 累计构建次数
    mutable qint64 m_tTableCache = 0;    // 表格缓存合成耗时
    mutable qint64 m_tBgCache = 0;       // 背景缓存构建耗时
    mutable int m_tableCacheCount = 0;
    mutable int m_lazyHoverCount = 0;    // 懒渲染悬停态次数
    mutable int m_lazySelCount = 0;      // 懒渲染选中态次数
    // 最近一帧完整合成画面（背景+表格）。缩放期间直接把它拉伸 blit，
    // 保留玻璃/圆角/抗锯齿全部质感，且每帧只有一次 GPU 纹理缩放，极快。
    QPixmap m_framePix;
    void ensureBackground();
    void ensureTableCache();
    void ensureFrame();

    // 缩放期间走快速路径：跳过文字/抗锯齿与背景光晕重建，
    // 缩放停止后延迟精绘，实现丝滑无延迟拖动。
    QTimer m_resizeTimer;
    bool m_resizing = false;
    void beginResizing();

    // 分类切换淡入：dim 透明度从上一帧值平滑过渡到目标值（0.22 / 1.0）
    QVariantAnimation *m_dimAnim = nullptr;
    qreal m_dimOpacity = 1.0;   // 当前用于 dim 格子的透明度
    void animateDimChange();

    // 悬停锚定区域（脏矩形用；浮卡锚定到格子，不跟随鼠标）
    QRect m_lastHoverRect;
    QRect m_lastCardRect;

    void rebuildLayout();
    void drawCell(QPainter &p, const Cell &cell, bool hover, bool sel) const;
    void drawLegend(QPainter &p) const;
    void drawAxisLabels(QPainter &p) const;
    int hitTest(const QPoint &p) const;
    QRect hoverCellRect(int z) const;
    QRect hoverCardRect(const QRect &cellRect) const;
    void paintHoverCard(QPainter &p, const QRect &r) const;
    void refreshHover(int z);

    static constexpr int MAX_CELL = 76; // 格子边长上限，保证 18 列始终完整可见
};

#endif