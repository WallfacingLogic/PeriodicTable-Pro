#ifndef MAINWINDOW_H
#define MAINWINDOW_H
#include <QMainWindow>
#include <QTimer>
#include <QHBoxLayout>
#include <QWidget>
#include "periodictablewidget.h"
#include "elementdetailpanel.h"
#include "titlebar.h"

class QLineEdit;
class QComboBox;
class QButtonGroup;
class QLabel;
class QPushButton;

class MainWindow : public QMainWindow {
    Q_OBJECT
public:
    explicit MainWindow(QWidget *parent=nullptr);
    void demoHover(int z); // 开发自检：模拟悬停
    QString detailReport() const; // 开发自检：详情面板布局报告
    QString perfReport() const;   // 开发自检：渲染性能报告
private slots:
    void onElementSelected(int z);
    void onSearch();
    void doSearch();
    void onCatChipToggled(int id, bool checked);
    void onInvertSelection();           // 反选：当前选中↔未选中互换
    void onMaximizeClicked();
private:
    TitleBar *m_titleBar = nullptr;
    bool m_wasMaximized = false;
protected:
    void changeEvent(QEvent *e) override;
#ifdef Q_OS_WIN
    bool nativeEvent(const QByteArray &eventType, void *message, qintptr *result) override;
#endif
private:
    PeriodicTableWidget *m_table = nullptr;
    ElementDetailPanel *m_detail = nullptr;
    QLineEdit *m_search = nullptr;
    QButtonGroup *m_catChips = nullptr;
    QWidget *m_chipHost = nullptr;      // chip 容器（重建 chip 时整体替换）
    QHBoxLayout *m_chipRow = nullptr;
    QPushButton *m_modeChemBtn = nullptr;   // 模式切换：化学分类
    QPushButton *m_modeClassBtn = nullptr;  // 模式切换：金属性分类
    QPushButton *m_invertBtn = nullptr;     // 反选按钮
    QLabel *m_status = nullptr;
    QTimer m_searchDebounce;   // 搜索防抖，避免每键一次都重建缓存
    // 多选分类状态：bit c = 分类 c 选中；id 99 代表"全部"
    quint32 m_catMask = ElementDatabase::kAllCategories;
    quint32 m_classMask = ElementDatabase::kAllClasses;  // 金属性分类掩码
    bool m_useClass = false;    // false=化学分类 true=金属性分类
    bool updatingChips = false; // 防止程序化设置 checked 时递归
    quint32 currentMask() const;
    void rebuildChips();        // 按当前模式重建 chip 行
    void applyMode();           // 应用当前模式到表格/状态栏
};

#endif