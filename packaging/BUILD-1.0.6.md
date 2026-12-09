# ============================================================
# PeriodicTable 1.0.6
#
# 交付物：
#   dist/PeriodicTable-1.0.6-win64-static.exe   Windows 单文件（静态 Qt + 静态 CRT）
#   dist/PeriodicTable-1.0.6-linux-x64.tar.gz   Linux 自包含包（glibc >= 2.28）
#
# 目标：老统信 UOS / Deepin（glibc 2.28）。已在真实 glibc 2.28 加载器下验证：
#   - 离屏渲染 + 字体自检通过
#   - 真实 xcb（Xvfb）出图
#   - 目标机零字体情况下仍可用（自带 Noto Sans CJK）
#
# 构建环境：Ubuntu 20.04 focal chroot + gcc-9 + Qt 6.2.4
#   为什么不能在 Kali 里构建：Kali 的 Qt 6.11 需要 GLIBC_2.34，UOS 上直接退出。
# ============================================================

一、Windows 版（单文件，无需安装）

  双击 dist\PeriodicTable-1.0.6-win64-static.exe 即可。
  导入表已核对：33 个 DLL 全部是系统 DLL / api-ms-win-*，没有 Qt6*.dll、没有 MSVC 运行时 DLL。

  重新构建：
    build\win-configure.bat      # 用 C:\QtStatic\Qt\6.12.0\msvc2019_64 配置
    build\win-build.bat          # 编译

  注意：静态 Qt kit 用的是 /MT 静态 CRT，CMake 必须带
    -DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded
  否则 libcpmt.lib 与 msvcprt.lib 会报几十个 LNK2005 多重定义。
  另外构建目录不能含中文（link.exe 写 PDB 会失败），所以用 C:\pt-build\win。

二、Linux 版（老统信 UOS / Deepin）

  解压：
    tar -xzf PeriodicTable-1.0.6-linux-x64.tar.gz
    cd PeriodicTable-1.0.6-linux-x64
    ./run.sh                 # 启动
    ./run.sh --check         # 无窗口自检（出图 + 字体 + 依赖），出问题先跑这个
    ./run.sh --diag          # 环境诊断

  日志：
    ~/.cache/periodic-table/app.log        应用日志
    ~/.cache/periodic-table/launch.log     启动器日志
    PT_LOG_LEVEL=0 ./run.sh                打开调试日志

  安装到菜单（可选）：
    ./install-user.sh

三、Linux 包的组成与取舍

  自带（lib/ 共 125 个库）：
    Qt 6.2.4 全部所需模块、ICU 56、xcb/X11 全套、xkbcommon、
    fontconfig/freetype/glib/dbus、GL 栈（libGL/libGLX/libEGL/libGLESv2/libOpenGL/libGLdispatch）

  不打包 glibc 核心（libc/libm/libpthread/libdl/ld-linux）——用目标系统的。
  这一点很关键：程序只用 GLIBC_2.14 的符号，所以目标机 glibc 2.28 足够。

  少量库 focal 版要求太高（GLIBC_2.29+），改用 Debian 10(buster) 构建：
    libpng16.so.16  libselinux.so.1  libsystemd.so.0
    libblkid.so.1   libmount.so.1     libgcrypt.so.20
    libgpg-error.so.0  liblz4.so.1

  字体：NotoSansCJK-Regular.ttc + Bold.ttc（约 40 MB）
    老系统经常没有中文字体，带着才不会满屏方框。

  无符号链接：所有 .so 已展开成实体文件，U 盘 exFAT 拷贝不会断链。

四、run.sh 的一个重要细节

  run.sh 不 export LD_LIBRARY_PATH，只在启动程序的瞬间用
    LD_LIBRARY_PATH="$DIR/lib" "$DIR/PeriodicTable" "$@"
  单次指定。

  原因：包里带了 libselinux/libsystemd 这些系统库的老版本，
  一旦全局导出，系统自带的 sed/find/ldd 也会加载它们，出现
    libselinux.so.1: no version information available
  严重时系统工具直接崩。这个坑在验收时真实出现过，已修。

五、验收方法（可复现）

  Windows：
    dist\PeriodicTable-1.0.6-win64-static.exe --diag
    看"字体自检: 通过"，日志里"版本 1.0.6 Qt 6.12.0"。

  Linux（在当前机器上用真实 glibc 2.28 跑）：
    packaging/scripts/wsl-test-glibc228.sh    # 离屏渲染
    packaging/scripts/wsl-xcb-228.sh          # 真实 xcb 出图
    packaging/scripts/wsl-font-isolation.sh   # 目标机无字体场景
    packaging/scripts/wsl-final-accept.sh     # 解压后 ./run.sh --check

  静态检查：
    objdump -p PeriodicTable | grep 'DLL Name'      # Linux 看 ELF NEEDED
    objdump -T <每个 .so> | grep GLIBC_ | sort -uV  # 最高需求不得超 2.28

六、打包脚本（WSL Kali 中跑，root）

  packaging/scripts/wsl-mount-chroot.sh      挂载 chroot 的 proc/sys/dev
  packaging/scripts/wsl-build-focal.sh       在 focal chroot 里编译
  packaging/scripts/wsl-package-focal.sh     组包 + 三道自动校验
  packaging/scripts/wsl-make-tar.sh          打 tar.gz 到 dist/

  WSL 重启后必须先跑 wsl-mount-chroot.sh，否则 chroot 里没有 /proc。
