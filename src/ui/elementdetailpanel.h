#ifndef ELEMENTDETAILPANEL_H
#define ELEMENTDETAILPANEL_H
#include <QWidget>
#include "elementdata.h"

class QLabel;
class QGridLayout;

// 详情面板顶部的元素主视觉卡片（大符号 + 名称 + 分类色）
class ElementHeroCard : public QWidget {
    Q_OBJECT
public:
    explicit ElementHeroCard(QWidget *parent = nullptr);
    void setElement(const ElementData &e);
    QSize sizeHint() const override;
    QSize minimumSizeHint() const override;
protected:
    void paintEvent(QPaintEvent *e) override;
private:
    ElementData m_e;
    bool m_has = false;
};

class ElementDetailPanel : public QWidget {
    Q_OBJECT
public:
    explicit ElementDetailPanel(QWidget *parent=nullptr);
    void setElement(const ElementData &e);
    // 开发自检：返回属性行布局报告（每行文本 / 实际宽 / 需求宽），用于发现裁切
    QString layoutReport() const;
protected:
    void resizeEvent(QResizeEvent *e) override;
private:
    QLabel *m_title = nullptr;
    QLabel *m_subtitle = nullptr;
    ElementHeroCard *m_hero = nullptr;
    QGridLayout *m_grid = nullptr;
    // 属性行标签复用池：避免每次切换元素都 delete/recreate 全部 QLabel
    QVector<QLabel *> m_keyLabels;
    QVector<QLabel *> m_valLabels;
    int m_usedRows = 0;
    ElementData m_current;      // 当前元素（宽度变化时按新宽度重排版）
    bool m_hasCurrent = false;
    int m_keyWidth = 74;        // 键列宽度，随面板宽度自适应
    void clearGrid();
    void ensureRow(int row);
    void updateKeyWidth();      // 按面板宽度重算键列宽度
    void refill();              // 用 m_current 重新填一遍属性（宽度变化后调用）
};

#endif