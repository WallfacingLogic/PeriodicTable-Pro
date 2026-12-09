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
│   ├── scripts/            # 构建与验证脚本（见下）
│   └── windows/            # Windows 发布脚本
├── docs/                   # 文档、发布说明
├── tests/                  # 测试
└── dist/                   # 发布产物（gitignored）
```

## 发布脚本

| 脚本 | 用途 |
|------|------|
| `packaging/scripts/win-build.bat` | Windows 静态单文件构建（MSVC + 静态 Qt） |
| `packaging/scripts/wsl-build-focal.sh` | Linux 在 focal chroot 内编译（gcc-9 + Qt 6.2.4） |
| `packaging/scripts/wsl-package-focal.sh` | Linux 组包：Qt + 系统库 + 中文字体 + run.sh |
| `packaging/scripts/wsl-make-tar.sh` | 打出 `dist/*.tar.gz` |
| `packaging/scripts/wsl-final-accept.sh` | 最终验收：解压后用 glibc 2.28 跑 `run.sh --check` |
| `packaging/scripts/wsl-isa-audit.sh` | 指令集基线审计，防止 `-march=native` 混入 |
| `packaging/scripts/verify.sh` | 独立验证：依赖 / GLIBC / 渲染冒烟 |
| `packaging/scripts/build-deb.sh` | 构建 `.deb`（CI 使用） |

完整构建与验证流程见 [`packaging/BUILD-1.0.6.md`](packaging/BUILD-1.0.6.md)。

## 构建

### Windows 静态单文件（推荐）
```bat
packaging\scripts\win-build.bat
```
用 `C:\QtStatic\Qt\6.12.0\msvc2019_64`（静态 Qt）+ `/MT` 静态 CRT，
产物 `PeriodicTable.exe` 零依赖，导入表里只有系统 DLL。

### Linux（UOS / Deepin 兼容）
在 focal chroot（glibc 2.31, gcc-9）内构建，产物 max GLIBC ≤ 2.28：
```bash
packaging/scripts/wsl-mount-chroot.sh      # WSL 重启后必须先跑
packaging/scripts/wsl-build-focal.sh       # 编译
packaging/scripts/wsl-package-focal.sh     # 组包
packaging/scripts/wsl-make-tar.sh          # 出 tar.gz
```

**兼容性注意**：`CMakeLists.txt` 的 Release 编译选项必须是 `-march=x86-64`
（SSE2 基线），不能用 `-march=native`。构建机是 i5-13500H，native 会把
AVX2/BMI/FMA 编进二进制，老 UOS 办公机直接 SIGILL。发版前用
`wsl-isa-audit.sh` 复核主程序的 AVX/BMI/FMA 计数必须为 0。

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
