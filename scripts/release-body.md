## 元素周期表 Pro v1.0.2

专业完整的交互式元素周期表，C++17 + Qt6，Windows / Linux 双平台。

### Linux 无需 root 权限（v1.0.2 起）

基于 Qt 6.2.4 + glibc 2.28 构建，兼容统信 UOS / Deepin / 麒麟。
便携包解压后用 `./install-user.sh` 装到 `~/.local`，全程无需 sudo；
开始菜单可见"元素周期表"。也可直接 `./run.sh` 免安装运行。

图形包管理器安装 .deb 若提示"库中没有依赖项"，改用用户级安装即可；
.deb 的 Depends 已修正为 `libc6 (>= 2.28)`。

### 下载

| 平台 | 文件 | 说明 |
|------|------|------|
| Linux (免安装/用户级) | `PeriodicTable-1.0.2-linux-x64.tar.gz` | `tar -xzf` 后 `./run.sh` 或 `./install-user.sh`（无需 root） |
| Linux (APT) | `periodictable-pro_1.0.2_amd64.deb` | `sudo apt install ./periodictable-pro_1.0.2_amd64.deb` |
| Windows x64 | `PeriodicTable-v1.0.2-win64.zip` | 解压即用，含 Qt 运行库 |

校验值见 `SHA256SUMS.txt`（包含全部文件的 SHA256）。
