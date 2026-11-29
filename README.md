# PeriodicTable Pro — 元素周期表

C++ / Qt6 桌面应用：118 元素专业数据、现代玻璃拟态 UI、搜索 / 分类筛选 / 详情面板。

## 目录结构

```
├── CMakeLists.txt          # 构建配置（STATIC_QT=ON 产出静态单文件 exe）
├── src/
│   ├── main.cpp            # 入口：日志初始化、窗口创建、自检参数
│   ├── core/               # 数据与日志（不依赖 UI）
│   │   ├── elementdata.*   # 118 元素数据库，O(1) 按原子序数查表
│   │   └── applog.*        # 线程安全应用日志（~/.cache/periodic-table/app.log）
│   └── ui/                 # 界面模块
│       ├── mainwindow.*        # 主窗口：搜索栏、分类 chips、状态栏
│       ├── periodictablewidget.* # 周期表画布：三缓存 + 预渲染格子 sprite
│       ├── elementdetailpanel.* # 元素详情面板（标签池复用）
│       ├── glassstyle.*        # 玻璃拟态背景
│       └── titlebar.*          # 自定义无边框标题栏
├── resources/              # 图标、qrc 资源、Windows 版本信息
├── packaging/
│   ├── linux/              # Linux 便携包启动器（run.sh / install-user.sh）
│   └── scripts/            # Linux 发布脚本（4 个，见下）
│   └── windows/           # Windows 发布脚本（1 个）
├── docs/                   # 文档、发布说明
├── tests/                  # 测试
└── dist/                   # 发布产物（gitignored）
```

## 发布脚本（精简后共 5 个）

| 脚本 | 用途 |
|------|------|
| `packaging/scripts/release-linux.sh` | Linux 一条龙：chroot 构建 → 打包 → 验证 |
| `packaging/scripts/chroot-build.sh` | chroot 内编译（gcc-9，供 release-linux 调用） |
| `packaging/scripts/chroot-package-v105-full.sh` | chroot 内打包 112 个自带库（供 release-linux 调用） |
| `packaging/scripts/verify.sh` | 独立验证：依赖/GLIBC/渲染冒烟 |
| `packaging/windows/release-windows.ps1` | Windows 一条龙：配置 → 编译 → 签名 → 打包 |

## 构建

### Windows 静态单文件（推荐）
```powershell
# 需要 C:\QtStatic\install（MSVC 静态 Qt）
cmake -B build -DSTATIC_QT=ON -DCMAKE_PREFIX_PATH=C:\QtStatic\install
cmake --build build --config Release
# 产物: build/Release/PeriodicTable.exe（零依赖单文件）
```

### Windows 动态 Qt
```powershell
cmake -B build -DCMAKE_PREFIX_PATH=C:\Qt\6.12.0\msvc2022_64
cmake --build build --config Release
```

### Linux（UOS / Deepin 兼容）
在 focal chroot（glibc 2.31, gcc-9）内构建，产物 max GLIBC ≤ 2.28：
```bash
# 见 packaging/scripts/chroot-build.sh 与 chroot-package-v105-full.sh
# 产物: dist/PeriodicTable-1.0.5-linux-x64.tar.gz（112 个自带库，解压即用）
```

## 运行参数
| 参数 | 说明 |
|------|------|
| `--check`（Linux run.sh） | 无窗口诊断：动态库检查 + offscreen 渲染 + 日志尾部 |
| `--size WxH` | 指定窗口尺寸 |
| `--screenshot path [--hover Z] [--resize-to WxH] [--sweep] [--mid-resize]` | 渲染一帧后退出（CI 自检） |

## 日志
- 应用日志：`~/.cache/periodic-table/app.log`（Linux）/ `%LOCALAPPDATA%\periodic-table\app.log`（Windows）
- 环境变量 `PT_LOG_FILE` 可覆盖路径
- 启动器日志（Linux）：`~/.cache/periodic-table/launch.log`

## 性能要点
- 元素查找 O(1)：`byAtomicNumber` / `indexOf` 直接按 Z 索引
- 格子预渲染 sprite（normal/hover/selected/selected+hover），paint 只 blit
- dim 格子共用一张灰 sprite
- 搜索预计算小写副本，零分配
- 缩放期间拉伸上一帧快照，180ms 防抖后精绘
