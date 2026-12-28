<!-- SKYBYTE_AFFILIATE_HEADER_START -->
## VPS 服务商推广链接

### 1. 跨境电商 / TikTok 原生住宅 IP 落地机

**[丽萨主机（LisaHost）](https://lisahost.com/aff.php?aff=11072)**：提供住宅 / ISP IP 套餐，可按需求选择跨境电商、TikTok 和海外账号运营的网络环境。配合本脚本的住宅 IP 中转，由入口 VPS 负责接入，住宅落地机负责访问网站，按线路情况优化连接。

### 2. 精品线路 VPS：主力自用 / 朋友合租 / 中转前置

**[DMIT](https://www.dmit.io/aff.php?aff=18635)**：提供 CN2 GIA 等中国大陆优化线路方案，适合对直连线路有要求的主力节点、多用户分享和中转入口。

**[搬瓦工（BandwagonHost）](https://bandwagonhost.com/aff.php?aff=83101)**：提供 CN2 GIA 等 VPS 套餐，可作为日常自用或中转前置的线路选择。

### 3. 高性价比入门 VPS：新手练手 / 备用节点

**[RackNerd](https://my.racknerd.com/aff.php?aff=18647)**：可关注低预算 VPS 与年付优惠方案，适合练习 Ubuntu/Debian 重装系统、部署 sing-box / Hysteria2，以及搭建备用节点。

**推广说明：** 通过以上链接购买，可能为作者带来佣金，用于支持 SKYBYTE Manager 的开发与维护。价格、线路及 IP 类型以具体套餐为准，实际速度和平台可用性请结合自己的网络测试。
<!-- SKYBYTE_AFFILIATE_HEADER_END -->

---

# SKYBYTE Manager v3.2.3

在使用 systemd 的 Debian 或 Ubuntu VPS 上，以 root 运行本地文件 `bash singbox-v2.sh`，下次输入 `sb` 即可。短命令下载的是线上发布版，版本可能与本地文件不同。

| 主菜单快捷入口 | 搭建方案 | 云防火墙放行 |
| --- | --- | --- |
| `a1` | Reality + Vision | 443/TCP |
| `a2` | Hysteria2 | 443/UDP 和实际启用的跳跃范围 |
| `a3` | XHTTP，选择 Reality 或 TLS/CDN | 443/TCP 或 2053/TCP |
| `a4` | Reality 和 HY2 双协议 | 443/TCP、443/UDP 和实际启用的跳跃范围 |
| `a5` | IPv6 Reality | IPv6 的 443/TCP |

核对计划后，输入 **y** 安装，**e** 修改，回车取消。自定义参数选 **a → 6**。装好后用 **b → 1** 查看链接，**b → 4** 查看二维码。XHTTP 用 **b → 11** 管理。

**从 3.1.x 升级**　本版已移除用户管理。请先用旧版备份。用过旧版个人订阅时，先通过 **b → 6 → 4** 停止旧订阅服务。如已安装旧版配额服务，确认可以中断旧节点后执行 `systemctl disable --now skybyte-users.service`。旧数据原地保留，新备份不再收录。旧个人链接无权读取主节点。需要自用订阅时，在新版 **b → 6 → 6** 签发新链接，再从 **b → 6 → 3** 启动服务。

<details>
<summary>历史版本改动</summary>

**v3.1.6** 改进代理导入。运行 `sb`，选择 **f → 4** 更新。使用 Bright Data 的 HTTP 入口时，进入 **d → 10 → 7 → 4**，分两次输入用户名和密码。原有代理菜单也能识别单行 curl 示例。

**v3.1.5** 在 **d → 10 → 7** 新增 HTTP、HTTPS 和 SOCKS5 代理。选择协议，粘贴 `host:port:username:password`，再选择全局或指定域名。三种代理均仅转发 TCP。已有节点可运行 `sb`，通过 **f → 4** 更新管理脚本。

**v3.1.4** 修复在线更新内核时长时间没有反馈的问题。通过 **f → 1 → 2** 更新时只查询一次最新稳定版。确认后显示下载进度、校验、备份和服务切换步骤。下载连续 15 秒低于 1 KiB/s 会超时，遇到超时或连接中断时改用 IPv4 重试一次。下载、摘要校验或配置检查失败会保留原内核。

**v3.1.3** 内置离线二维码生成。更新后直接用 **b → 4** 查看小火箭节点二维码，XHTTP 用 **b → 11 → 5**。没有 `qrencode` 时自动使用内置 Python 编码器，无需安装软件包或重装节点。

**v3.1.2** 节点安装前会先核对依赖。依赖齐全时，其他任务持有 APT/DPKG 锁只会触发提醒，其他检查仍会执行。需要补装依赖时，请等待持锁任务结束后重试，切勿删除锁文件。安装失败时菜单只显示一次通用错误提示。

**v3.1.1** 安装节点前会核对依赖包、命令和 CA 证书。依赖齐全时跳过 APT，即使 Debian 13 的 `grub-pc` 配置未完成也可继续检查节点。依赖缺失且 `grub-pc` 配置异常时会停止并提示缺少的包。脚本不会修复引导盘。请运行 `dpkg --audit` 检查系统，确认启动方式和引导盘后再处理 GRUB，修复前请勿重启。

**v3.1.0** 新增两个独立的 systemd 定时任务，默认均关闭。

| 入口 | 功能 | 设置时的默认时间 |
| --- | --- | --- |
| **f → 9** | 检查管理脚本正式版，打开 `sb` 时提示新版。仍需通过 **f → 4** 手动安装。 | 09:00 |
| **f → 10** | 自动更新本工具托管的 sing-box 内核，仅限同一主版本的新版稳定版。Linux 系统内核和 Xray 保持不变。 | 04:00 |

选择 **1** 立即检查（不安装）、**2** 每天、**3** 每周一，或 **4** 关闭。按服务器本地时间填写 HH:MM，核对后输入 `y` 确认。菜单显示下次执行时间和上次结果（UTC）。更新内核会重启相关服务，可能短暂断线，建议选择低峰时段。

脚本检查允许开机后补跑。内核更新错过时间不补跑，主服务未运行或有其他管理任务占用锁时跳过。升级前核对版本、SHA-256 和托管配置，并创建备份。跨主版本请通过 **f → 1** 手动确认。重启失败会尝试恢复原内核并重启相关服务，恢复不完整时请查看服务日志。仅卸载托管服务会移除内核定时任务，移除管理脚本则同时移除两项任务。

**v3.0.0** 增加首次下载校验、更新失败后的服务复查和分项卸载。旧版的配置路径、快捷命令和文件归属标记保持不变。

**v2.10.9：** **b → 8** 集中更换 Reality、HY2 与 XHTTP 节点端口；新增 **b → 12** 端口诊断，检查服务、本机 TCP/UDP 监听和本机 TCP 连接，并可检测远程 TCP 端口。

</details>

**a → 3 自动部署 XHTTP，b → 11 管理 XHTTP**：按需使用最新稳定 Xray 内核，自动部署 XHTTP + Reality / TLS-CDN；统一入口管理双内核，独立配置、服务、导出与备份。源码保持模块化，VPS 无需第二个管理项目。[XHTTP 使用与模块说明](docs/XHTTP.md)。

[自动向导](docs/AUTOMATIC-SETUP.md)默认名称为 SKYBYTE。BBR、安装并启用 UFW、离线二维码检查均需主动选择。IPv4 HY2 会尝试配置 20000–30000/UDP 跳跃。安装后可通过 **d → 14** 补配。
**SKYBYTE Manager** 是基于 Bash 的 Ubuntu/Debian VPS 管理工具，提供简体中文和 English 界面，支持 sing-box 的 **VLESS + Reality + Vision、Hysteria2（HY2）及双协议部署**。通过交互菜单管理 Cloudflare Argo 隧道、WARP 出站分流，并导出 Shadowrocket（小火箭）、v2rayN、Clash Verge/Mihomo/OpenClash 和 sing-box JSON 客户端配置。

YouTube：[SKYBYTE9119](https://www.youtube.com/@SKYBYTE9119) · [English](README_EN.md)

如果这个脚本对你有帮助，欢迎订阅我的 YouTube 频道，支持 SKYBYTE 持续更新！

主菜单包含 SKYBYTE ASCII logo；菜单绿色加粗、节点链接红色加粗、警告黄色加粗、错误红色加粗。支持 ANSI 的交互终端显示颜色，`NO_COLOR=1` 可关闭。所有操作确认统一为 `[y/N]`：输入 `y` 或 `Y` 确认，回车或输入 `n/N` 取消。

V2.8.11 新增 **节点安装自动检测**，新安装及追加 Reality 自动检测；同时提供 sky9119.cc 短安装入口。

V2.8.10 新增 **查看节点参数（b → 7）**：查看 UUID、公钥、Short ID、握手网站（SNI）与目标，并提醒保密和安装防火墙。

V2.8.9 新增 **Reality 握手网站更换（d → 12 → 3）**：提供常用网站及自定义目标，通过检测并输入 `y` 后应用，保留现有 UUID、密钥和端口。

主菜单字母不区分大小写，子菜单使用数字。**0** 返回上层，**q** 退出。快捷搭建完成后返回主菜单。

V2.8.6 修复 WARP 菜单把 `\n` 当文字显示的问题；按代理设置（1–3）、分流设置（4–6）、连接检测（7–8）分组，每项独立一行，并显示中文状态。操作确认仍为 `[y/N]`。

V2.8.3 修复精简 VPS 缺少 `curl` 时无法首次下载安装的问题：新启动命令先检测并按需安装 `curl` 与 CA 证书，再启动安装器；APT 或下载失败时停止，保留后续语言选择及菜单输入。请复制下方完整的新安装命令。

## 修改节点端口

直接进入 **b → 8**，已安装 XHTTP 时可先选择 Reality/HY2 或 XHTTP；原 **b → 9 → 1** 继续可用。只询问已安装的 Reality TCP / HY2 UDP 端口，显示当前值；回车保留，输入 `y` 才应用。保留 UUID、密钥、握手网站、TLS 证书；IPv6 备用同步更新。未变更或取消不会重启服务。

检查端口格式和占用，通过现有备份与事务重载节点；UFW 已启用时先放行更改后的端口，放行失败不切换节点。配置、服务或导出失败回滚；失败后已添加的新 UFW 规则会保留并提示核对，旧规则不会自动删除。服务商安全组/NAT 映射需自行修改，客户端须重新导入。

仅改 TCP 端口保留 HY2 跳跃；修改 HY2 监听端口会关闭旧跳跃，按提示重新开启。

## 端口连通性检测

进入 **b → 12**，选择 `1` 查看已安装 Reality/HY2/XHTTP 的服务状态、当前监听端口，以及本机 TCP 连接结果。选择 `2` 可输入一个目标 IP/域名和 TCP 端口，检测本机到目标的 DNS 与 TCP 连接；IPv4、IPv6 均可使用，单目标网络等待上限 12 秒。

要检查客户端网络到 VPS 的公网 TCP 入站，请在另一台装有 Python 3、已下载管理脚本的机器上运行（无需 root）：

```bash
bash singbox-v2.sh --check-port VPS_IP_OR_DOMAIN 443
```

请把地址与 `443` 换成实际 VPS 地址和 TCP 端口。连接成功表示发起检测的机器能建立 TCP 连接；Reality/XHTTP 的协议、凭据与 CDN 回源仍需客户端测试。HY2 使用 UDP/QUIC，本机检测只报告 UDP 监听，公网状态显示“待验证”，请通过 HY2 客户端实际连接并传输。系统防火墙、云安全组和 NAT 映射均需匹配实际协议与端口。

## 独立搭建 IPv6 节点

**a → 5** 直接使用自动向导搭建 IPv6 Reality + Vision：直接确认或按 e 编辑后确认，使用 TCP 443 和首个通过检测的本机原生公网 IPv6，不再询问手动参数。客户端必须支持 IPv6。

进入 **a → 7 → 10**：`1` Reality + Vision（TCP），`2` Hysteria2（UDP），`3` 双协议。选择本机原生公网 IPv6，再填写端口及证书/握手参数，输入 `y` 安装。节点直接使用所选 IPv6 连接，名称带 `IPv6`；监听支持双栈，但不会自动导出 IPv4 地址。

检测地址是否就绪、是否配置在本机、IPv6 路由及 UFW；排除 WARP/TUN 隧道地址。活动 UFW 必须管理 IPv6，并在应用前放行端口。启动后的本地监听检查失败则回退本次安装；已添加的防火墙规则会保留，请核对。自签 HY2 证书包含所选 IPv6，客户端仍须安全导入并验证证书。

已有安装不会被覆盖，已有节点增加备用请用 **d → 13 → 2**。VPS 与客户端均需 IPv6，云安全组需放行实际 IPv6 TCP/UDP 端口。本地检查不保证公网可达；纯 IPv6 VPS 访问 IPv4-only 网站及下载源需要另行准备可用出站。不自动更改默认路由或安装 WARP。

## IPv6 备用入口

进入 **d → 13**：`1` 查看状态，`2` 检测并启用，`3` 移除备用入口。先安装 Reality / HY2 节点，再启用备用入口；主节点切换为双栈监听，额外导出带“IPv6备用”名称的链接及 JSON/YAML 节点（专用备用配置：`sing-box-client-ipv6.json`），原 IPv4 地址、UUID、密钥、端口、SNI保持不变。操作会备份、校验配置并重载正在运行的服务；本地监听或导出失败会回滚。停止的服务保持停止，Argo 回环入口不变。

检测会排除 WARP/WireGuard、TUN 等隧道网卡，不能把代理出口当作入站地址。VPS 必须已经配置原生公网 IPv6 和可用路由，客户端网络也必须支持 IPv6。检测不会安装隧道、修改默认路由或关闭防火墙。活动 UFW 必须管理 IPv6；原端口规则同时放行 IPv6，服务商安全组仍需自行核对。IPv6 备用使用实际节点端口，不使用 IPv4 NAT 映射或端口跳跃；HY2 保留原 SNI 和证书验证。公网能否连接须从 IPv6 客户端实际测试，不能保证 IPv6 永远可用。

配置与含凭据的导出文件保存在当前 VPS；请安装防火墙，先放行 SSH 和实际节点 TCP/UDP 端口，勿公开链接、参数或截图。

## 快速导航

- [Ubuntu/Debian VPS 一键安装](#ubuntudebian-vps-一键安装)
- [菜单与功能](#菜单与功能)
- [Hysteria2 / HY2 与安全证书验证](#hysteria2--hy2-与安全证书验证)
- [Cloudflare Argo 临时 / 固定隧道](#argo-临时--固定隧道)
- [受限网络部署：Argo 应急、IPv6 与 NAT](#受限网络部署argo-应急ipv6-与-natv28)
- [WARP 出站与双栈](#warp-出站与双栈v24)
- [主节点 HTTPS 在线订阅](#主节点-https-在线订阅)
- [住宅 IP 落地与 VPS 中转](#住宅-ip-落地与-vps-中转v26)
- [HAProxy TCP 透传](#haproxy-tcp-透传v27)
- [源码模块与构建](#源码模块与构建) · [测试与范围](#测试与范围)
- [常见问题](#常见问题) · [VPS 服务商推广链接](#vps-服务商推广链接)

## Ubuntu/Debian VPS 一键安装

在使用 systemd 的 Ubuntu 或 Debian 上，以 root 登录 Bash。运行以下命令安装最新稳定版。若缺少 `curl`，命令会先通过 APT 安装 `curl` 和 CA 证书。短命令通过 HTTPS 获取引导脚本，首次下载不核对固定摘要。引导脚本会在运行安装器前校验其 SHA-256。

```bash
(command -v curl >/dev/null || (apt-get update && apt-get install -y curl ca-certificates)) && (s=$(curl -qfsSLm60 --proto '=https' https://sky9119.cc/sb.sh) && bash -c "${s:?}")
```

<details>
<summary>固定版本并校验引导脚本的 SHA-256</summary>

若缺少 `curl`，下面的命令会先通过 APT 安装 `curl` 和 CA 证书。

<!-- SKYBYTE_INSTALL_COMMAND_START -->
```bash
(set -eu; [ "$(id -u)" = 0 ] || { echo 'Root required / 需要 root' >&2; exit 1; }; if ! command -v curl >/dev/null; then apt-get update; apt-get install -y curl ca-certificates; fi; f=$(mktemp); trap 'rm -f -- "$f"' EXIT; curl -q -fsSL --proto '=https' --proto-redir '=https' --max-time 60 --retry 2 --max-filesize 65536 'https://github.com/skylink9119/sing-box-v2/releases/download/v3.2.3/bootstrap.sh' -o "$f"; printf '%s  %s\n' 'b812072433bbbdd7c5a2b669cb97d4db87a7883bc68b2fee6ef43cbbc98d2bff' "$f" | sha256sum -c - >/dev/null || { echo 'Bootstrap SHA256 mismatch / 引导脚本校验失败，已停止' >&2; exit 1; }; bash "$f")
```
<!-- SKYBYTE_INSTALL_COMMAND_END -->

详细的系统检查、错误提示和临时文件清理由 [`bootstrap.sh`](bootstrap.sh) 处理。安装或下载失败会停止，并保留后续语言选择和菜单输入。缺少 `curl` 时，需要可用的 APT 软件源。

上述命令固定下载 v3.2.3 的引导文件，先核对 SHA-256，再运行。请从可信来源复制完整命令。发布前可以在源码目录运行 `python3 scripts/build.py --check` 检查构建。

</details>

一键入口只更新可识别的 SKYBYTE Manager 脚本，下载/语法检查失败保留原副本；安装目录、目标脚本和操作锁不能为软链接。已有管理任务执行中时，请等待任务完成后重试。

安装或更新后，重新登录 SSH，输入 **`sb`** 即可打开主菜单，无需再次下载安装脚本。不带参数的 `/usr/local/bin/sb` 启动 SKYBYTE；`sb 文件名` 仍转交原来的 `/usr/bin/sb` 文件发送工具。现有同名自定义入口、未知文件和符号链接不覆盖；当前终端若缓存了旧命令，可执行 `hash -r` 或重新登录。卸载只删除本工具创建的快捷入口。

**Debian 11/12 安装兼容：** 安装前严格刷新 APT 索引，允许经过签名验证的 Suite 信息变化，索引失败立即停止；安装包 404 时刷新并只重试一次。Debian 11 官方源的归档修复支持 `.list` 和 `.sources`，修改前备份到 `/etc/apt/skybyte-source-backup.*`，保留原来的 HTTP/HTTPS 传输、Signed-By、第三方源和自定义镜像。只对归档条目关闭有效期检查，不关闭包签名或 HTTPS 验证。Debian 12/13 不会改成归档源。 HY2 自签证书使用独立请求配置，避免 Debian 11 的 OpenSSL 1.1.1 重复生成扩展字段；首次安装和后续添加协议均适用，保留证书验证。Debian 11 的官方 LTS 已结束，归档只帮助取得历史软件包，不能恢复安全维护。[Debian 支持周期](https://www.debian.org/releases/bullseye/)、[官方归档](https://www.debian.org/distrib/archive)。

在线首次安装动态查询并使用 sing-box 官方最新稳定版（不安装预发布版），查询失败则停止，不回退旧版；离线模式使用明确指定的 1.14.4 官方安装包。按 GitHub Release API 的 SHA-256 摘要检查下载，不执行远程软件包安装脚本。首次启动选择语言，保存于 `/etc/singbox-v2/language.conf`，菜单 **g → 1** 切换语言。

**已有节点配置、状态、sing-box 二进制、服务或对应端口占用时，首次安装会拒绝覆盖；已有托管节点使用 b → 9 修改。** 普通管理与更新保留 UUID、密码和配置。首次安装在私密临时目录生成并检查后才部署，失败删除本次创建的文件，保留原有文件，允许修复问题后重试。新协议部署使用 TCP 443 / UDP 443；云防火墙需另行设置。

## 菜单与功能

| 菜单 | 分类 | 功能 |
| --- | --- | --- |
| a | 节点安装 | 1–5：Reality / HY2 / XHTTP / 双协议 / IPv6；6：手动参数；7：受限网络部署 |
| b | 节点与订阅 | 节点、订阅、二维码、HTTPS 在线订阅；参数编辑 b → 9，Argo 管理 b → 10，XHTTP 管理 b → 11 |
| d | 服务器与网络 | 初始化 / UFW / 防火墙 / BBR / 跳跃 / 流量 / 资源 / 流媒体 / WARP / sing-box 中转 / HAProxy TCP 透传 / Reality 握手检测 |
| e | 运行状态与日志 | 服务控制 / 日志 / Argo 状态 |
| f | 更新与备份 | 内核版本 / 备份 / 恢复 / 管理脚本更新 / 证书管理 / ACME / 加密备份 / 定时检查与内核更新 |
| g | 脚本设置与卸载 | 语言 / 隐私声明 / 卸载 / 使用说明 |
| q | 退出 | |

初始化更新 apt 索引、升级软件、安装常用工具，检查时间同步、DNS、HTTPS、SSH 和 UFW。保留已有运行中的时间同步服务；不自动开启 UFW、改变 SSH 端口、设置 BBR 或重启。系统升级可能重启相关服务，应保留 VPS 控制台。

开启 UFW 前，从 sshd 监听、`sshd -T` 和当前 `SSH_CONNECTION` 识别 SSH 端口，再要求人工核实；已识别端口与确认端口均会放行。同时按实际配置放行协议端口与已启用的 HY2 跳跃范围。菜单 d → 3 检查实际 HY2 UDP 端口和跳跃范围规则；复杂 UFW 规则可能需要人工判断，无法读取云安全组。

vnStat 显示 **VPS 网卡总流量**，不能当作 Reality/HY2 各自流量；历史统计从 vnStat 开始采集时起算。

## 节点安装前检测

已移除独立的安装前检测菜单；新装节点和追加 Reality 在安装流程中自动检查。逐项显示系统/架构/systemd、Python TLS 1.3、APT/DPKG 实际锁状态、缺少或不在 PATH 的依赖、安装存储空间、TCP/UDP 本机端口与防火墙提醒。Reality 还会检测 DNS、TCP、TLS 1.3、证书与 HTTP/2；GitHub HTTPS 检测有总时限，下载仍会验证 API/CDN 和文件摘要。

失败项阻止下载核心与生成新节点。依赖软件安装仍可能修改系统软件包；自动检查失败时停止后续节点部署。已有 HY2 请通过 **b → 9 → 4** 追加 Reality，追加前也会检测端口和目标。只检测 VPS 本机及其出站，不能确认公网入站、云安全组、NAT/CDN 或客户端连通。

旧短链接指向最新发布版。上方命令固定版本和文件摘要。下载服务可以看到请求 IP 和元数据。若校验失败，请停止安装，从可信的版本页获取完整命令。

## 查看节点参数

主菜单 **b → 7** 按当前主配置显示 VLESS 的 UUID、公钥、Short ID、握手网站（SNI）与实际握手目标，并显示连接地址和端口。Argo 显示自己的 UUID 与域名，Reality 字段标为不适用；仅安装 HY2 时明确提示不使用这些 Reality 参数。只读取本机文件，不生成导出或改变服务，不展示服务端私钥和 HY2 密码。

**节点配置、凭据、订阅和备份等重要数据保存在当前 VPS 上，请勿公开参数、完整链接、二维码或截图。请务必安装并启用防火墙（d → 2），先放行 SSH 与实际节点端口，并检查服务商安全组。**

## Reality 握手网站检测

入口 **d → 12**：选 **1** 检测当前配置中的 Reality 握手目标，选 **2** 检测自定义网站。自定义目标可填域名或 `域名:端口`（默认 443），SNI 回车使用目标域名，也可填写独立的握手域名。同一目标与 SNI 自动去重；没有安装 Reality 时仍可使用自定义检测。

逐项显示 DNS、实际连接的 TCP 地址、TLS 1.3、证书信任链 / 有效期 / 域名匹配、HTTP/2 ALPN 协商，以及醒目的“检测通过 / 检测未通过”。每个目标的网络检测总时限为 12 秒；失败显示原因，不关闭证书验证。操作后留在检测菜单，`0` 返回上一层。

检测仅访问 **本 VPS → 握手目标**，不会修改节点、UUID、密钥、路由或重启服务；不代表客户端、公网节点端口或 CDN 已连通。目标正常时无需按固定周期更换，有异常时再检查或调整。

选 **3** 更换握手网站（也可从 **b → 9 → 3** 进入）：选择常用网站或自定义 SNI，再填写握手目标（默认 `所选域名:443`）。新目标须通过上述检测，输入 `y` 才会应用；失败或取消保留原配置。更新 Reality 节点，UUID、密钥、端口和 HY2 跳跃保持不变。正在运行的服务会短暂重启，配置验证、重启或导出失败时恢复原文件；客户端导出同步更新后，请重新导入节点或更新 SNI。没有 Reality 节点时不会自动安装。

## Hysteria2 / HY2 与安全证书验证

安装时可输入节点名称前缀，直接回车默认 `SKYBYTE`；已有部署可使用菜单 **b → 3** 修改。导出名称自动附加 `-Reality` 或 `-HY2`，例如 `香港线路-Reality`、`香港线路-HY2`，避免双协议重名。名称最多 64 个字符，支持中文、空格及常用符号；URI 名称会正确编码。名称在所有客户端格式中保持一致，修改名称不改服务端配置、UUID 或密码，也不重启服务。节点名称、客户端类型、文件路径和说明在支持颜色的终端中显示黄色加粗，链接和配置内容保持红色。

HY2 可以选择：

- **无域名自动自签名**：生成带实际公网 IP SAN（IPv4 或 IPv6）的证书，默认有效期 365 天。客户端必须信任对应公开证书。
- **托管 ACME**：通过隔离的 Certbot 目录申请域名证书，详见下面的 ACME 说明；自动续签需要显式开启。
- **已有 TLS 证书**：输入证书域名、完整证书链和私钥路径。安装检查有效期、域名/IP 和私钥是否匹配；证书还须能在客户端建立可信证书链。不会改写提供的文件。

服务端密码与客户端密码保持一致，URI 对特殊字符进行编码。保持 TLS 验证开启；自签名证书不受客户端系统默认信任，单独复制 URI 不能解决信任问题。

菜单 b → 2 导出：

| 文件 | 使用方式 |
| --- | --- |
| `v2rayn-nodes.txt` / `v2rayn-subscription.txt` | v2rayN 节点 URI / 本地 Base64 订阅，导入后核实客户端核心及证书信任 |
| `shadowrocket-nodes.txt` / `shadowrocket-subscription.txt` | 小火箭单节点 URI / 本地 Base64 订阅内容；默认仅为本地文件；可另行启用主节点 HTTPS 订阅 |
| `clash-verge.yaml` | Clash Verge Rev/Mihomo 完整本地配置，含代理组和路由；默认本地混合端口 7890 |
| `sing-box-client.json` | sing-box 完整客户端 JSON，默认本地混合端口 1080，路由使用首个节点 |
| `nodes.txt` / `subscription-base64.txt` | Shadowrocket、v2rayN 等支持相应协议的客户端；导入后核实 TLS 信任设置 |
| `mihomo-proxies.yaml` | Mihomo/OpenClash 配置片段，合并 `proxies` 及自签名所需的 `tls.custom-certifactes`（字段拼写为上游格式） |
| `outbounds.json` | 包含 `outbounds` 的 sing-box JSON 配置片段；合并到已有客户端配置 |
| `hy2-client-ca.pem` | 自签名部署的公开证书，供手动建立信任 |
| `hy2-client-ca.cer` / `hy2-client-ca.mobileconfig` | DER 公开证书 / iOS 信任描述文件；描述文件仅为 CA 证书生成，需手动安装并启用信任 |
| `subscription-notes.txt` | 信任说明、证书 SHA-256 指纹及跳跃提示 |

协议从实际 `config.json` 自动识别。自签名 sing-box JSON 内嵌公开证书；Mihomo YAML 内嵌信任证书并提供指纹，`skip-cert-verify: false`。HY2 URI 包含 `insecure=0` 和自签名证书指纹，但不同客户端是否支持 URI 指纹、私有 CA 和跳跃字段存在差异。

Shadowrocket/v2rayN 使用自签名证书时：通过可信 SSH/SFTP 通道取回 `hy2-client-ca.pem`，在服务器运行 `openssl x509 -in /etc/sing-box/hy2-selfsigned.crt -noout -fingerprint -sha256` 并通过可信通道核对指纹；按客户端/所用核心支持的方式导入信任证书，保持证书验证开启。无法配置可信 CA 的客户端应使用受信任 CA 签发的已有证书。**不要传输或导入服务端私钥。**

导出文件包含节点凭据，目录 700、文件 600，仅保存在 `/etc/singbox-v2/`，默认不部署公共订阅服务；启用 HTTPS 主节点订阅须单独确认。不要上传公共仓库或粘贴进公开 issue。证书续期/替换后重启服务；自签名证书更换后重新导出并更新客户端信任。

## 端口跳跃、更新与恢复

节点信息按 v2rayN、Clash Verge/Mihomo YAML、sing-box JSON、小火箭专用链接四块显示，并用虚线隔开。终端显示对应链接、完整 YAML/JSON 和文件路径，不再显示重复的小火箭 Base64 订阅段；兼容订阅文件仍保存在本地。客户端配置仅作为新的本地配置导入，不覆盖已有客户端配置；完整 sing-box JSON 默认使用首个节点，可修改 `route.final` 选择其他出站。经典 Clash 内核不支持这些协议，应使用 Mihomo。订阅文件仍保留原始 URI/Base64 格式，在线地址通过可选 HTTPS 主节点订阅功能单独启用。

**“无域名”不等于“无证书”。** 默认链接保留 `insecure=0`；只导入链接并不能建立自签名证书信任。TLS 开启也不表示信任已建立。

iPhone 可安装导出的 `hy2-client-ca.mobileconfig`，再进入 **设置 → 通用 → 关于本机 → 证书信任设置**，手动开启该证书的完全信任。只安装从自己 VPS 经可信 SSH/SFTP 通道取得、指纹一致的证书。描述文件增加系统根证书信任，停用后可删除；不包含节点密码或服务端私钥。已有证书不是 CA 时不会生成根证书描述文件，也不会替换已有服务端证书。系统信任能否被小火箭的 HY2 实现采用，需要用实际连接日志验证；不支持时使用受信任 CA 证书。参考 [Apple 手动信任证书说明](https://support.apple.com/en-us/102390)。

原 IP 信息、基础网络诊断、HY2/小火箭连接诊断菜单已移除。本机 UDP 正常监听不能证明云防火墙或手机网络已放行 UDP。小火箭应测试实际连接或 URL，普通 ICMP 延迟不能验证 HY2。

自动向导尝试开启 IPv4 HY2 跳跃，手动管理入口 **d → 5**，可选择 nftables（默认）或 iptables。默认范围 `20000–40000`，允许 1024–65535 内最多 20001 个端口，IPv4 UDP 转发到实际 HY2 监听端口。仅使用 `ip singbox_v2_hop` 专属表或 `SKYBYTE_HY2_HOP` 专属 NAT 链，遇到现有同名规则时拒绝覆盖。规则通过 systemd 持久化，并放行已启用的 UFW。sing-box/Mihomo 导出包含跳跃范围与 30 秒间隔，普通 URI 保留基本端口；云防火墙仍需放行范围。关闭后不擅自删除可能被其他应用使用的 UFW 规则，必要时人工清理。跳跃不能保证绕过限速或 UDP 阻断；大范围端口也需服务商允许。

更新会先下载并检查候选二进制，配置检查和备份通过后再替换、重启并检查服务状态；启动失败恢复旧二进制。手动更新需要确认。新版启动会备份并停用归属本工具的旧更新单元，被修改或不属于本工具的单元保留。服务状态不等于端到端可达。

新备份使用 `config/`、`state.json`、`sing-box.bin` 独立路径，包含已有外部证书/私钥的快照。恢复前备份当前配置，并在私密事务目录保存原文件及权限；配置、证书与二进制逐文件原子写入。任一阶段失败时回滚并恢复原服务启停/自启状态；若回滚未能全部完成，明确报告并保留事务目录和备份供人工恢复。只恢复托管配置与证书，不覆盖配置目录里的无关文件；成功后刷新客户端导出并关闭托管跳跃，需要时重新开启。不会替换其他 nftables 表。旧版目录/二进制同名备份格式不能直接恢复。备份不自动删除，请保护磁盘空间和私钥。

## 测试与范围

进入 **g → 3** 后，选 **1** 仅移除本工具的管理脚本和快捷入口，选 **2** 仅卸载托管服务及配置，选 **3** 同时移除两者。核对范围后输入 `y`。尚未部署节点时也可选 1。本地 systemd 单元引用管理脚本时，会提示依赖并取消仅卸载脚本的操作。卸载服务前先备份，保留私密备份。失败时尝试恢复已删除的文件和原有服务状态。回滚不完整时会保留私密目录 `/etc/singbox-v2/.uninstall.*`。外部客户端和主机规则需另行复核，断电或强制终止可能需要手工恢复。

通过 **f → 7 → 7** 预览并设置成功更新后的脚本备份保留数量，默认 10 份，范围 1–1000。自动清理会跳过没有标记的历史目录、失败更新、文件有变化的备份及配置备份。**f → 7 → 1** 显示来源、时间、大小与版本。**f → 3** 在确认前显示配置差异摘要，隐藏具体凭据。Debian 11 软件源转换、索引刷新或同一次软件包安装失败时会尝试恢复原始源文件，已安装的软件包不自动撤销。

保留备份、外部证书、未知用户文件、报告、UFW 放行规则、BBR/FQ 设置及 vnStat 等系统软件；不会重置防火墙或删除其他 nftables 表。备份仍包含私钥，请保护其权限和磁盘空间。需要恢复时先重新部署，再从菜单 f → 3 恢复保留的备份。

```bash
for file in bootstrap.sh install.sh singbox-v2.sh src/*.sh lib/*.sh modules/*.sh tests/*.sh; do bash -n "$file"; done
shellcheck bootstrap.sh install.sh singbox-v2.sh
python3 -m unittest discover -s tests -v
```

设置 `SING_BOX_BIN`、`MIHOMO_BIN` 后，测试包含实际 sing-box 三种服务端配置检查、Mihomo YAML 检查，以及 sing-box/Mihomo 客户端连接 HY2 服务端的本地转发。Mihomo 测试需要 PyYAML。凭据与证书在临时目录运行时生成，不提交仓库。

本地测试需 Python 3.9+、PyYAML 和支持 `x509 -checkhost/-checkip` 的 OpenSSL；macOS 自带旧 LibreSSL 不适合作为该测试环境，可通过 `OPENSSL_BIN` 和命令搜索路径选择 OpenSSL 3。设置 `HAPROXY_BIN` 可运行真实 TCP 透传测试。缺少协议引擎、HAProxy 或 GnuPG 时相应实测会跳过，不能视为已验证。

GitHub Actions 在 Ubuntu 24.04 和 Debian 11、12、13 容器执行检查。详见 [审计与测试记录](docs/TESTING.md)。本地握手不能代替真实 VPS 的云防火墙、UDP NAT、systemd 启动和 Shadowrocket/v2rayN 图形客户端导入测试；这些项目须在有快照和控制台的 VPS 上验证。

## 隐私、法律与参考

仅供合法网络技术学习和服务器管理，遵守当地法律及服务条款。可选 ACME 访问 Let's Encrypt，DNS 验证访问 Cloudflare，公开证书会披露域名。HTTPS订阅向持有Token者返回主节点客户端凭据。安装、更新会访问 GitHub、api.ipify.org/api64.ipify.org；流媒体检测访问所选平台，WARP 安装、验证和 DNS 查询访问 Cloudflare。第三方可看到出口 IP 和请求信息；WARP 转发选定的用户流量。无开发者遥测，不上传节点凭据。报告本地保存，请自行清理。软件按现状提供，部署前备份。

- [sing-box HY2](https://sing-box.sagernet.org/configuration/outbound/hysteria2/)
- [sing-box TLS](https://sing-box.sagernet.org/configuration/shared/tls/)
- [Hysteria URI 格式](https://v2.hysteria.network/docs/developers/URI-Scheme/)
- [Mihomo TLS](https://wiki.metacubex.one/en/config/proxies/tls/)

## Argo 临时 / 固定隧道

菜单 **b → 10** 在已有本工具管理的 Reality/HY2 部署上增加独立 VLESS + WebSocket 节点，源站仅监听本机回环地址，保留已有凭据和配置。各客户端导出使用 HTTPS/WSS 并开启证书验证。Cloudflare 终止外层 TLS，可检查 WebSocket 载荷。

临时模式无需账号和域名，重启后地址变化，需要刷新并重新导入。[Cloudflare 将临时隧道定位为测试用途，不保证可用性](https://developers.cloudflare.com/tunnel/get-started/quick-tunnels/)。固定模式需要先在账号中创建远程管理隧道及公开主机名：HTTP 服务指向 `http://127.0.0.1:8080`（以实际选择端口为准），启用 WebSocket，避免交互式 Access 登录。本地输入主机名和 Token；脚本不自动配置账号 DNS 或路由。

支持状态、启动、停止、重启、刷新和卸载。注册成功不代表端到端可用；断开时不导出旧临时地址。Token 权限为 600，通过 `--token-file` 使用，不进入客户端导出，私密备份包含 Token。卸载保留账号隧道和 DNS，恢复后重新注册再导出。cloudflared 官方下载通过 SHA-256 校验。

## 受限网络部署：Argo 应急、IPv6 与 NAT（V2.8）

入口 **a → 7**。此工具适用于公网入站被阻断、纯 IPv6 或需要手工配置 NAT 映射的 Ubuntu/Debian 主机。它不能恢复 SSH、修复主机网络或绕过已失效的所有出站连接：VPS 仍须能下载所需文件，并主动连接 Cloudflare。若完全失联，请先使用服务商控制台或救援系统恢复主机访问。

- **1 / 2：独立 Argo 临时 / 固定隧道。** 没有现存管理配置时，脚本会先安装一个不监听公网端口的空 sing-box 核心，再创建仅绑定 `127.0.0.1` 的 VLESS + WebSocket 源站。它能在 Cloudflare 出站可用时提供代理入口，不会承载 HY2/QUIC。Quick Tunnel 不需要域名，但地址会变化；Cloudflare 将其限定为测试用途，不承诺 SLA、长期地址或生产可用性。固定隧道需要你预先配置 Cloudflare Tunnel、公开主机名及指向所选回环端口的路由；脚本不创建 DNS 或账号资源。
- **临时部署后增加直连节点：** 进入 **b → 9 → 4**，选择 Reality 或 HY2，填客户端使用的公网 IP/域名、监听地址族与端口。完成后 Argo 隧道仍单独保留。
- **3 / 4：纯 IPv6、非标准端口与 NAT。** 自定义部署可选择本机监听端口/地址族及客户端公布的公网地址。NAT 选项可把管理员节点导出地址和公网映射端口与本机端口分开。提供商必须实际创建对应 TCP/UDP 映射并放行端口；脚本不能替提供商配置 NAT、安全组或路由。HY2 证书身份须匹配客户端连接时使用的名称。
- **5 / 7：Cloudflare 传输设置与连通检查。** Cloudflare Tunnel 出站需要 UDP 7844（QUIC）或 TCP 7844（HTTP/2）；HTTP/2 仍不使用 TCP 443。检测只测试所选地址族的 TCP 7844 可连接性，不能证明 UDP 可用、隧道已注册或客户端端到端连通。按 VPS 及云防火墙出站规则选择地址族/传输。
- **6：WARP 双栈补全。** 导入你已有且可用的 WARP WireGuard 配置，脚本为托管节点建立网关，并可选择全局 WARP 或只让已选媒体/AI 域名走 WARP。它不改变系统默认路由，也不能在首次联网前替自己建立连接。原生 Peer Endpoint 必须能由当前网络访问；纯 IPv6 环境需要可用的 IPv6 Peer Endpoint。双栈检测只验证网关的 IPv4/IPv6 TCP 出口，不保证平台解锁。
- **8：离线官方安装文件。** 在可信网络下载与 CPU 架构对应的官方 sing-box/cloudflared Release 文件及 Release API 元数据，复制到同一绝对路径目录。脚本按元数据 SHA-256 校验并仅提取目标二进制；元数据本身也必须从可信渠道取得。离线目录不包含 Debian/Ubuntu 依赖包：依赖须已安装或 VPS 仍能访问系统软件源。

官方资产映射支持 amd64、arm64、armv7、386，不代表所有旧内核或极小内存机器都兼容；cloudflared、sing-box、WARP 网关会增加资源占用，请只启用需要的组件并监控内存。配置/备份保留在 `/etc/singbox-v2/`；凭据和私钥不应公开。

菜单 **b → 4** 显示小火箭节点二维码，每个已安装且可导出的节点单独生成，用虚线分隔。使用小火箭扫码导入。优先使用已安装的 `qrencode`，缺少时自动使用内置编码器。链接通过管道在本机编码，不上传、不保存二维码图片。终端宽度不足时请加宽窗口或调小字号后重试。HY2 自签名仍需配置信任证书，二维码请勿公开。

新增小火箭专用链接文件 `shadowrocket-native-nodes.txt` 及 Base64 列表 `shadowrocket-native-subscription.txt`。VLESS 使用 Base64 地址和 remarks/peer/xtls 参数，参考 [Xboard 小火箭导出实现](https://github.com/cedar2025/Xboard/blob/master/app/Protocols/Shadowrocket.php)。菜单 b → 4 使用专用链接生成二维码。原有标准文件保留，HY2 沿用开启验证的链接；专用格式尚未进行小火箭图形客户端实测。

进入交互菜单及切换语言后显示绿色加粗的版本和系统概览：操作系统、内核、架构、虚拟化、网卡 IPv4/IPv6，以及服务安装/运行状态。启动不查询第三方归属地；IP 信息菜单已移除。可选探测命令缺失不影响打开菜单。

## 管理脚本更新、证书与诊断（V2.3）

- **f → 1** 更新 sing-box 内核；**f → 4** 检查与更新 SKYBYTE Manager 管理脚本。两者独立。脚本更新读取 GitHub 最新正式 Release，对照发布资产的 SHA256，检查 Bash 与内嵌 Python 语法、版本，再原子替换托管脚本副本。已有配置和凭据保留；脚本备份位于 `/etc/singbox-v2/manager-backups/`。此前运行的Argo 隧道及 HTTPS订阅服务会短暂重启，失败时恢复旧脚本。更新完成会进入新版菜单。开发版不自动降级。
- **d → 7** 分别显示 sing-box 与 Xray 进程数和 RSS，并列出可获取的合计 PSS、有效内存、可用比例和负载。
- 启动时显示 HY2 证书剩余天数，30 天内到期或过期时提示。**f → 5** 可检查有效期、续签后重载此前运行的服务、启停每日检查。域名/私钥不匹配或证书过期时拒绝重载。
- 每日检查**默认关闭**；开启后由 `skybyte-certificate.timer` 执行，并将结果写入 systemd 日志。它不会申请/续签证书；已配置的域名证书有效更新后才自动同步重载。续签工具也可设置部署钩子：`/bin/bash /usr/local/sbin/singbox-v2 --certificate-reload`。首次检查建立指纹基线；如在建立基线前已经续签，请手动同步重载一次。自签名证书改变只提示，须手动重载并重新核实客户端信任，始终保留 TLS 验证。

## 源码模块与构建

源码按职责维护：`src/manager.sh` 只保留配置和模块清单；`lib/` 管理界面、检测、防火墙、服务、流量、订阅及备份；`modules/` 管理 Reality、HY2、Argo、WARP、IPv6、证书和中转；`src/*.py` 保留配置与校验后端。运行 `python3 scripts/build.py` 合成独立脚本，VPS 安装和更新无需逐个下载模块。完整职责表与扩展约定见 [模块开发说明](docs/MODULES.md)。不要直接修改生成文件。

安装仍只需 `install.sh`，部署的脚本自带所有模块，不在运行时下载或加载额外文件。`bash singbox-v2.sh --self-check` 无需 root，可检查内嵌 Python 语法并输出版本。systemd/UFW 操作使用隔离模拟测试；实际 VPS 部署仍需验证。

V2.3.1：交互问题、选择提示和 YES 确认统一绿色加粗，输入前恢复正常颜色；隐藏 Token 输入保持隐藏。非终端或设置 `NO_COLOR` 时使用纯文本。小火箭专用链接和二维码保留。


## WARP 出站与双栈（V2.4）

入口 **d → 9**。菜单 1–3 设置代理，4 选择平台，5 切换模式，6 管理规则，7 检测双栈，8 对比平台响应。默认关闭，配置后默认仅流媒体与 AI 域名使用 WARP，其余直连。可切换 **全局直连 / 全局 WARP / 仅受限域名 WARP**，也可输入自定义域名后缀。默认列表包含上述五个平台及 OpenAI/ChatGPT、Gemini、Claude 的主要域名和部分 CDN；仅希望流媒体时可自定义列表删除 AI 域名。域名规则依赖域名和协议嗅探，IP 直连、ECH、未收录 CDN 可能无法匹配。WARP 不保证任何平台解锁或指定国家出口。

WARP 子菜单 **4** 提供 Netflix、Disney+、ChatGPT、Gemini、四者组合、全部流媒体与 AI 及自定义后缀预设，保留节点凭据和未匹配流量的直连策略。官方客户端安装会有限重试等待真实出口就绪；检查同时校验 `warp=on/plus`、合法公网 IP 和国家字段。已有 WARP 数据或客户端不自动覆盖。

有三种网关来源：

- **官方 WARP 客户端**：使用 Cloudflare 签名 apt 软件源，需确认服务条款，注册并开启本机 SOCKS5 代理模式。已安装的客户端不自动改写，使用“现有本机代理”选项。支持的发行版以 [Cloudflare 软件源](https://pkg.cloudflareclient.com/) 为准。
- **现有本机代理**：仅接受回环监听的 SOCKS5 端口，实际连接 Cloudflare trace 验证 `warp=on/plus` 后再应用。
- **已有 WARP WireGuard 配置**：导入自己合法取得的双栈配置，创建一个共享 sing-box 用户态网关，支持 TCP/UDP。不运行配置里的脚本，不自动申请或生成 WARP 账号；拒绝不支持的配置指令。私钥只保存在服务器私密网关配置，不进入客户端导出。

主节点和 Argo 共用本机网关。修改模式先备份和检查全部候选配置，再重启此前运行的节点，失败恢复路由；已有非托管出站规则拒绝覆盖。新建 Argo 继承当前策略。只有所选出站经过 WARP，系统默认路由不切换。WARP 失效时，所选流量连接失败，不自动改回直连。

脚本探测 SOCKS5 UDP 能力；不支持时对应 UDP 被拒绝，应用能否回退 TCP 取决于应用。全局模式下这一限制影响全部代理内 UDP；HY2 客户端到 VPS 的外层 UDP 传输不受影响。原生 WireGuard 网关的 TCP/UDP 转发已通过本地自动化测试。WARP 菜单的“双栈检测”按目标和实际出口 IP 分别验证 IPv4/IPv6 TCP，不把远程 DNS 连接冒充指定地址族。它可为节点流量提供另一地址族出口，但不补全 VPS 所有系统流量。

IPv6 地址使用正确 URI 方括号和证书 IP SAN。纯 IPv6 VPS 仍需能访问 GitHub、软件源和网关注册地址，可能需要提供商 NAT64 或已有出站；脚本不能在首次下载之前凭空建立 WARP。跨网络连通和 Cloudflare 实际出口需部署后验证。

备份包含 WARP 路由、私密网关配置和服务单元。恢复时同步还原出站策略。卸载停止并移除托管网关，保留外部 WireGuard 源文件；官方客户端仅在注册指纹仍匹配时断开，保留软件包、软件源及注册信息。备份含私钥，请勿分享。

## VPS 质量检测

入口 **d → 9 → 8**；操作后留在当前菜单，`0` 返回。结果统一黄色表格并按终端宽度换行；`NO_COLOR` 或重定向输出纯文本。

| 选择 | 功能 |
| --- | --- |
| 1 | 快速查看硬件信息，不跑性能测试 |
| 2 / 3 | IPv4 / IPv6 的 IP 风险、流媒体与邮件连通性 |
| 4 | 网络质量、三网延迟与测速，可选 IPv4 / IPv6 |
| 5 | 三网详细回程路由，可选 IPv4 / IPv6，不测速 |
| 6 | 完整体检：硬件性能、IP 质量、网络与回程 |
| 7 / 8 | WARP 出口检测 / 直连 IPv4 与 WARP 对比 |

硬件、IP 与网络检测采用 [xykt/HardwareQuality](https://github.com/xykt/HardwareQuality)、[xykt/IPQuality](https://github.com/xykt/IPQuality)、[xykt/NetQuality](https://github.com/xykt/NetQuality)（AGPL-3.0），与 NodeQuality 使用相同上游工具，不是 NodeQuality 官方服务。入口脚本固定 commit 与 SHA256，按需下载校验；不增加常驻服务，打开主菜单不联网。上游所需系统软件包及探测工具可能按需安装，依赖下载仍由上游管理；入口脚本校验不代表全部依赖都有固定哈希。

执行前输入 `y` 确认。完整体检会运行 sysbench/fio，占用 CPU、内存和磁盘；测速消耗流量。所有 xykt 检测启用 `-p` 隐私模式，关闭报告上传，并跳过需要上传成绩的 Geekbench。完整体检不是截图中每一个评分的原样复制；未检测/未知项不能判为通过。检测仍会连接平台、IP 数据服务、NextTrace API、测速节点及 xykt 运行计数服务，对方可见出口 IP 等请求信息。

报告在 `/etc/singbox-v2/reports/quality-*/`：`report.txt`、`report.json` 与各项 `.log`；目录权限 700、文件 600，不生成 HTML、不公开提供下载。JSON 保留原始结构与工具来源，终端每节最多显示 300 行；超出部分查看 JSON。回程上游未提供结构化 JSON，因此按城市和运营商整理跳点表，并在 JSON 中保留 `route_text`。失败、取消或超时仍保存已经取得的结果，完整体检中单项失败会继续下一项。报告可能包含公网 IP 与硬件信息，请自行管理留存和分享。

WARP 与直连对比继续采用 [oneclickvirt/UnlockTests](https://github.com/oneclickvirt/UnlockTests)（Apache-2.0），包含 Netflix、Disney+、ChatGPT、Gemini 等全球平台与 AI；保留上游状态、地区和错误信息，保存本地 `diagnostic-*.json`。它与直连 IP 质量检测的平台覆盖不同。代理出口地址族由 WARP 决定，辅助 DNS 检测可能使用 VPS 系统解析。

检测完成不等于全部通过；VPS 出口测试不能替代客户端连接节点后的实测，也不保证账号资格、住宅属性、片库或实际播放。回程只代表当时 VPS 到指定探测目标的线路。


## 安装后编辑节点（V2.5）

入口 **b → 9**。支持管理员 Reality/HY2 独立端口、服务器 IP/DDNS 域名、Reality 握手域名、追加/移除协议、HY2 带宽与 Salamander 混淆、已有 TLS 证书切换。不能移除最后一个协议。追加 HY2 可自动生成自签名证书，或使用已有/托管 ACME 证书；自签名仍需客户端安全建立信任。

修改会先检查所有候选配置、备份，再写入配置并重启此前运行的节点。失败恢复原配置；现存 UUID、密码保留。追加 Reality 时生成对应密钥；重新加入已移除的 Reality 协议可能产生新公钥，需重新导入。变更同步主节点客户端文件，已启用的 UFW 加入实际端口，旧规则保留。云安全组仍须手动处理。

仅改 TCP 端口保留 HY2 跳跃；修改 HY2 端口或其它相关设置时活动跳跃关闭，请按当前监听端口重新开启。DDNS 仅改变节点连接地址，不自动创建 DNS 记录或提供 DDNS 更新程序。配置通过检查、服务启动成功不等于所有客户端端到端可用。

HY2 支持上下行 Mbps、`ignore_client_bandwidth` 与 Salamander 混淆，服务端和客户端导出同步。忽略客户端带宽时，上下行参数必须均为0。更改混淆后必须刷新客户端配置，普通 ICMP 不能验证 HY2。TLS 验证始终开启。

## ACME 域名证书（V2.5）

入口 **f → 6**，首次 HY2 安装也可选“托管 ACME”。使用发行版 Certbot 软件包，不执行远程证书脚本；配置、工作和日志目录位于 `/etc/singbox-v2/acme/`，不修改 `/etc/letsencrypt/` 或已有网站。

- HTTP-01：域名 A/AAAA 需指向 VPS，公网 TCP80 可达。已占用80时拒绝停止已有服务，可改用 DNS 验证。活动 UFW 加入80/tcp；云安全组需自行放行。
- Cloudflare DNS-01：使用官方 Certbot 插件，Token 隐藏输入、保存于权限600的凭据文件，不进入命令参数、节点导出或 GitHub。按[插件说明](https://certbot-dns-cloudflare.readthedocs.io/en/stable/)限制区域权限。脚本只执行证书验证所需操作。

申请需确认 CA 条款，公开证书会披露域名。成功后可选择用于 HY2；Reality 单协议也可申请证书供 HTTPS订阅使用。失败保留私密日志和未完成目录，菜单6可清理本工具的失败申请后重试，外部目录不删除。

自动续签默认关闭，开启后 `skybyte-acme.timer` 每日两次尝试（服务器时区，随机延迟最多1小时）。Certbot自行判断是否需要续期，不强制每次重发。有效证书更新后同步使用它的 HY2 节点，并重载活动 HTTPS服务；续签失败保留当前证书。操作锁冲突时本次任务失败，下一周期重试，请留意日志和到期提示。参考 [Certbot 使用说明](https://eff-certbot.readthedocs.io/en/stable/using.html)。

## 主节点 HTTPS 在线订阅

先部署主节点并准备可信域名证书，再到 **b → 6** 配置域名、HTTPS端口（默认8443）和证书路径。证书须通过域名、密钥匹配、有效期和系统信任链检查；不默认使用自签名订阅证书，不关闭客户端验证。域名指向本机，云安全组允许实际 TCP 端口。服务是本机直接 HTTPS服务，不自动配置 CDN、反向代理或账号 DNS。

在 **b → 6 → 6** 签发、查看、重置或撤销主节点专用 Token。同一枚 Token 对应小火箭、v2rayN、Mihomo YAML 和 sing-box JSON 四种订阅地址，内容包括已连接的 Argo 节点。请勿对外分享。

仅允许下载上述四种客户端文件。服务在导出前和返回文件前分别验证 Token。重置后，四种旧地址同时失效。

**撤销 Token 只会停止订阅下载。已导入的节点凭据仍然有效。** HY2 自签名证书仍须在客户端单独验证并导入信任。

## 版本、备份与规则维护（V2.5）

**f → 1** 可选本脚本已验证的内核版本 1.14.4（选择安装可能降级）、最新稳定版或指定版本/降级。只下载并校验官方稳定发布，所有主节点、Argo和原生WARP配置必须通过候选内核检查；不自动重写配置。更新失败恢复旧内核。定时更新可在 **f → 10** 设置。

**f → 7** 提供备份列表、新建、恢复预检、GnuPG AES256口令加密导出/导入和明确确认后的保留数量清理。新备份包含SHA256清单，恢复前检查完整性及当前受信任内核的配置兼容性；预检不会执行导入包里的二进制。只导入自己创建、可信传输的备份。加密口令隐藏输入，通过文件描述符交给GnuPG，不放入命令参数；忘记口令无法解密。

导入检查路径、类型、重复条目和大小，拒绝路径穿越、符号/硬链接，导入后仍需 **f → 3** 单独确认恢复。清理只处理带本工具清单的旧备份，未知目录和旧版无清单备份保留；默认不自动删除。SHA256检查完整性，不证明未知备份的来源。备份仍包含节点私钥、DNS Token及订阅Token，请保护口令与文件。

恢复继续保留当前订阅Token，不用旧Token替换现有Token。HTTPS证书单独保存私密快照；仅当状态缺失时补回订阅和ACME数据，新的自动续签需重新启用，失败撤销本次补回。备份中的外部证书被复制为配置目录的私密快照；恢复后若要继续使用当前ACME续签路径，请通过证书菜单重新关联。卸载会备份后移除托管 HTTPS服务、ACME任务和私密ACME目录，保留外部证书、软件包及备份。

**WARP菜单6** 可查看实际出口、手动更新经过正式Release资产SHA256验证的规则列表，并单独确认应用。下载失败保留原列表；更新列表不自动改变现有自定义路由。发布时需附带 `data/warp-rules.json` 资产。规则来源与版本可查看，实际平台可用性仍需验证。

**g → 4** 或 `bash singbox-v2.sh --help` 提供中英文快速说明。主菜单等待输入时不持有操作锁，后台续签可运行；实际管理操作期间仍互斥。源码构建与发布打包：

```bash
python3 scripts/build.py --check
python3 scripts/package_release.py --output /tmp/skybyte-release-3.2.3
```

打包只包含 `bootstrap.sh` 启动命令、安装入口、完整脚本、公开规则列表及SHA256SUMS，不发布运行时配置或凭据。

## 住宅 IP 落地与 VPS 中转（V2.6）

入口 **d → 10：住宅落地 / VPS 中转**，再选 **6「使用说明」** 可查看以下操作步骤及证书复制、指纹核对命令，尚未导入落地节点时也可查看。适用于住宅 IP VPS 对大陆直连较差、希望通过另一台线路较好的 VPS 接入的场景：

**把住宅服务器的节点链接，填进中转服务器的脚本里。手机连接中转服务器。**

先分清两台机器：

- **A：中转服务器**，负责让你的手机连接。
- **B：住宅 IP 服务器**，负责访问网站，让网站看到住宅 IP。

**两台服务器都要有可用节点。** 操作时，分别打开它们的 SSH 终端。为保留住宅 IP，B 的出站保持直连；若开启过 WARP，先切回直连。放行 A 到 B 的实际协议端口：Reality 使用 TCP，HY2 使用 UDP，云防火墙也需放行。

1. **打开 B 的终端。** 未安装节点时先安装 **Reality + Vision** 或 **HY2**；已有可用节点就直接使用。运行 SKYBYTE Manager，选择 **b → 1「查看节点」**，复制红色的完整链接，例如以 `vless://` 或 `hysteria2://` 开头的一整条。
2. **切换到 A 的终端。** 进入 **d → 10「住宅落地 / VPS 中转」**，选择 **1「导入 / 更换落地节点」**，再选择 **1「粘贴节点链接」**。
3. **把刚才 B 的链接粘贴进去，按回车。** 粘贴时屏幕不会显示字符，这是隐藏输入，正常。
4. **处理证书提示。** B 使用 Reality 或受信任 CA 证书的 HY2，可以直接回车。B 使用 HY2 自签名证书，需要先把 **B 的公开证书复制到 A**，核对指纹，再填写它在 A 上的文件路径，具体命令见下方。
5. **选择 `1「全部节点流量走落地」`，输入 `y`。** 回车使用默认模式。脚本先检查配置并验证 B 的 HTTPS 连接与出口 IP；失败不应用，成功后备份并重启原先运行的主节点及 Argo 节点，导入完成时就会启用中转。

**最后，小火箭使用 A 的节点链接或二维码。** 如果 A 的入口也是 HY2 自签名，小火箭仍需信任 A 的公开证书。连接成功后的路线就是：

```text
小火箭 → A 中转服务器 → B 住宅服务器 → 网站
```

在 A 选择 **2「测试落地连接」**，显示的出口应属于 B 的实际住宅出口，再用手机测试实际访问、上传、下载和延迟。

**仅 B 使用 HY2 自签名时：公开证书复制方法。** 在 A 通过可信 SSH/SFTP 执行（将 `住宅VPS_IP` 换成 B 的地址，默认 SSH 端口 22；其他端口在 `scp` 命令中加 `-P` 和实际端口）：

```bash
scp root@住宅VPS_IP:/etc/singbox-v2/hy2-client-ca.pem /root/landing-hy2-ca.pem
```

通过可信通道核对两端的 SHA256 指纹。在 B 执行：

```bash
openssl x509 -in /etc/singbox-v2/hy2-client-ca.pem -noout -fingerprint -sha256
```

在 A 执行：

```bash
openssl x509 -in /root/landing-hy2-ca.pem -noout -fingerprint -sha256
```

确认指纹一致后，在 A 的证书路径提示中填写 `/root/landing-hy2-ca.pem`。只复制公开证书，不要复制 B 的私钥，也不要关闭 TLS 验证。B 使用其他工具部署时，按其实际公开证书路径复制。

支持标准 VLESS/HY2 链接和本项目的小火箭 Reality 专用链接，也可导入只有一个代理出站的 sing-box JSON，包括内嵌公开证书的 JSON；不读取远程订阅或执行导入文件中的指令。带 `pinSHA256` 的链接必须提供对应证书，拒绝 `insecure=1` 等关闭验证设置。B 的密码/UUID 不写入客户端导出或在线订阅。

菜单还提供落地连接测试、全局中转、恢复直连和删除保存的落地凭据。**落地连接失败不会自动切换成中转 VPS 自身出口**；选择指定域名模式时，未匹配流量按设置直连。主动恢复直连后网站会看到中转 VPS 的出口 IP。中转与 WARP 为两种可切换的出站策略，启用其中一种会替换另一种的活动分流；不叠加 WARP。

### HTTP、HTTPS 与 SOCKS5 代理出口

**Bright Data 快捷输入** 适用于 `brd.superproxy.io:44445` 的 HTTP 代理。在 **d → 10 → 7 → 4** 粘贴完整用户名（保留区域、国家等后缀），回车后单独输入密码。主机、端口不同或使用 HTTPS 时，请选择相应的通用协议入口。

**通用输入** 在 **d → 10 → 7** 选择 HTTP、HTTPS 或 SOCKS5。除了四段格式，也可粘贴 `host:port:username` 或包含 `--proxy` 和 `--proxy-user` 的单行 curl 示例。密码留空或为 `[replace with password]` 时，会提示单独输入密码。脚本仅读取代理参数，不执行命令或访问示例中的网址。请在确认前核对显示的协议、主机和端口。输入错误可重试，空行取消。

已安装托管节点时，在 **d → 10 → 7** 选择协议，再粘贴一行 host:port:username:password。IPv6 地址写作 [2001:db8::1]。密码可以含冒号，按原文输入。选择全局或指定域名后确认。代理需允许访问 Cloudflare 的 HTTPS 出口检测地址，检测失败保留原配置。只有 HTTPS 会加密代理认证并校验证书。三种出口均仅转发 TCP，匹配的 UDP 被拒绝。凭据存放在服务器配置、路由状态和私有备份中。选 4 恢复直连后可选 5 删除当前凭据，旧备份仍需保密。

复用现有 sing-box 核心，不新增公网代理监听或独立中转守护进程。导入内容采用字段白名单，不覆盖未知自定义路由；明显指向本 VPS 托管监听端口的回环配置会被拒绝。落地凭据与公开信任证书私密保存在托管路由状态及备份中，更新、恢复和卸载沿用现有管理流程。使用同机域名别名、外部转发或多台 VPS 时，请自行确认没有转发循环。

**速度取决于两段链路的时延、丢包和带宽，以及两台 VPS 的 CPU 与住宅线路上行能力。** 中转不能消除落地链路的瓶颈；请对比直连和中转的实际下载、上传及延迟。内置检查验证 TCP/HTTPS 可达，不证明住宅 IP 分类、流媒体解锁、UDP 公网可达或速度提升。两台 VPS 都可能产生流量费用。协议字段参考 [sing-box VLESS](https://sing-box.sagernet.org/configuration/outbound/vless/) 与 [sing-box Hysteria2](https://sing-box.sagernet.org/configuration/outbound/hysteria2/)。

## HAProxy TCP 透传（V2.7）

入口 **d → 11「HAProxy TCP 透传」**，本菜单 **12「使用说明」**。适用于 A 有较好的接入线路、B 使用 TCP 节点的中转场景，例如 **VLESS + Reality + Vision** 或已有 **Trojan**。A 可以只运行 HAProxy；此模式不要求 A 安装 sing-box 节点。

```text
手机或电脑 → A 的 HAProxy TCP 转发 → B 的节点 → 网站
```

1. **在 B 准备节点。** 本脚本可以安装 Reality/Vision；已有其他工具部署的 Trojan/TCP 节点也可使用。B 保持直连出口以保留住宅 IP，放行来自 A 的实际 TCP 节点端口。
2. **在 A 添加转发。** 进入 **d → 11 → 1**，填写名称、A 监听 IP 和转发端口、B 的 IP/域名和节点 TCP 端口。默认 A 为 `0.0.0.0:8443`、B 端口为 `443`；IPv6 监听可填 `::`，仅接收 IPv6。每个转发端口一条规则，最多 16 条，回车使用默认名称。
3. **输入 `y` 启用。** 检查端口占用、托管 TCP 节点预留端口、明显本机回环和 B 的 TCP 可达性，经 `haproxy -c` 校验后应用。失败保留原配置；服务重启失败恢复原配置与启停、自启状态。修改已有规则会短暂中断 HAProxy 转发连接。启用 UFW 时尝试放行新增 TCP 端口，云防火墙需手动放行。
4. **分别导入两个节点。** 在 A 上运行 `sb`，进入 **d → 11**。手机用小火箭扫码。电脑端请复制终端中单独显示的完整链接，在 v2rayN 主窗口按 **Ctrl+V** 导入。若 B 运行 Trojan，可手动复制 B 的节点，只把连接地址和端口改成 A 的公网地址及转发端口，保留 B 的认证、SNI 与证书验证。自签名证书仍需在手机端安全信任。
5. **分别验证出口。** 在客户端选中刚导入的节点，重连后访问 IP 查询页。确认 A 的原节点和透传节点分别使用预期出口。

| 在 A 上选择 | 显示内容 | 何时使用 |
| --- | --- | --- |
| **13　生成小火箭透传二维码** | A 的公网地址和规则端口，配合 B 的 VLESS + Reality + Vision 认证参数 | 经 A 的 HAProxy 连接到 B。备注含规则名和入口端口 |
| **14　查看本机主节点二维码与出站状态** | 与 `b → 4` 的首个本机节点一致，优先 Reality，只有 HY2 时显示 HY2 | 连接 A 的原主节点。菜单提示当前出站方式 |
| **15　生成 v2rayN 透传链接** | 一条标准 `vless://` 链接，与选项 13 使用同一条 TCP 线路 | 电脑连接 A 的转发端口，使用 B 的 Reality 和 Vision 参数 |
| **16　查看本机 v2rayN 链接与出站状态** | 与 `b → 1` 中 v2rayN 的首条链接一致，保留已设置的公网导出端口 | 电脑连接 A 的原主节点，核对当前出站方式 |

**选 13 或 15 时**，只有一条规则会自动选中，多条时按序号选择。核对 A 的公网 IP 或域名，端口取自规则。若 `d → 10` 中保存了与 B 相同地址和端口的 Reality 节点，可回车复用，也可选 2 换用新链接。没有匹配时，请从 B 的 `b → 1` 复制原始 `vless://` 链接，在 A 的隐藏提示中粘贴。标准和小火箭专用格式均可。地址和端口需与规则一致，域名与 IP 不会联网比对。无需私钥。临时链接仅本次使用。二维码和链接含凭据，请勿公开或录屏。

**两条线路可以同时在线。** 选项 13 至 16 只在终端显示二维码或链接，保留原有地址、监听端口、转发规则、导出文件、订阅及服务状态。A 仅部署 HAProxy 时依然可以选 13 和 15。若 A 原来使用全局中转，两条线路可能共用 B 的出口。确认透传可用后，若需要 A 的节点直出，可在 A 选择 `d → 10 → 4`。该操作会改变所有相关节点的出站并短暂重启服务，独立 HAProxy 转发继续运行。无需修改 B 的 NAT 导出设置。

这是 TCP 字节透传，不终止 TLS，不新增 `insecure` 或 PROXY 协议头。**不支持 HY2/QUIC/原生 UDP**；TCP 节点内封装的 UDP 取决于 B 和客户端支持。HY2 中转继续使用 **d → 10** 的 sing-box 模式。TCP 可达性检测不验证节点认证、流媒体解锁或实际速度；请用客户端实测。域名落地会动态解析，DNS 别名不能指向 A 的任意转发入口，跨机器也应避免转发循环。目标必须是自己控制、具有节点认证的可信 B。

独立服务为 `skybyte-haproxy.service`；文件在 `/etc/singbox-v2/haproxy/`，目录权限 700、状态与配置权限 600。从 Ubuntu/Debian 软件源按需安装 HAProxy，保留软件包现有配置；首次安装期间屏蔽默认服务自动启动，未启用的默认服务保持关闭。已运行的外部 HAProxy 不会被本模式停止或重配。转发进程使用发行版 `haproxy` 用户，服务设置权限与文件系统限制。

本菜单提供状态、启停/自启、重启、TCP 测试和删除规则；**2 修改规则** 可更换落地或监听参数，保留其他规则。更换 B 后，手机认证与 SNI 等参数也需按新的 B 更新。**9 备份、10 恢复、11 卸载**：每次应用已有规则前也会自动备份到 `/etc/singbox-v2/haproxy-backups/`；恢复会校验并替换当前 TCP 规则，按备份状态启停服务。完整 sing-box 备份包含 `haproxy` 子目录，恢复 sing-box 后可从本菜单 10 单独恢复该子目录，避免自动覆盖当前转发规则。完整卸载会备份并移除托管 HAProxy 中转；也可独立卸载，保留软件包、外部 `/etc/haproxy/haproxy.cfg`、其他服务、备份及防火墙规则。未知文件、修改过的服务和软链接会导致拒绝操作。

TCP 转发能力与配置校验参考 [HAProxy TCP 文档](https://www.haproxy.com/documentation/haproxy-configuration-tutorials/protocol-support/tcp/) 和 [HAProxy 2.6 配置手册](https://docs.haproxy.org/2.6/configuration.html)。

## 常见问题

### SKYBYTE Manager 支持哪些 VPS 系统？

支持使用 systemd 的 Ubuntu/Debian VPS，官方资产映射支持 amd64、arm64、armv7 和 386，运行管理功能需要 root 权限。自动化测试配置覆盖 Ubuntu 24.04 和 Debian 11、12、13 的 amd64 环境；其他系统版本与架构需自行验证。

### Hysteria2 必须购买域名和证书吗？

不必。HY2 可以自动生成带公网 IP 的自签名证书，但客户端需要建立可信验证，不能默认跳过 TLS 验证。域名部署可使用已有证书或申请 ACME 证书；主节点 HTTPS 在线订阅需要域名和可信证书。

### 小火箭、v2rayN 和 Clash Verge 如何导入节点？

菜单 **b → 2** 导出客户端文件，**b → 4** 显示小火箭节点二维码。文件在 VPS 的 `/etc/singbox-v2/`，可通过 SSH/SFTP 获取。Clash Verge Rev/Mihomo 使用完整 YAML，OpenClash 可合并 Mihomo 配置片段；请核实所用内核的协议支持。主节点在线订阅通过 **b → 6** 单独启用。

### WARP 出站一定能解锁流媒体和 AI 服务吗？

不能保证。可选择全局直连、全局 WARP 或仅指定流媒体与 AI 域名走 WARP；实际可用性取决于出口 IP、平台策略及账户。流媒体检测结果仅表示检测时的 VPS 出口响应。

## 其他 VPS 服务商推广链接

| 服务商 | 推广入口 |
| --- | --- |
| AkileCloud | [访问 AkileCloud](https://akile.ai/register?aff_code=0be67084-ae2e-4095-a586-2a3ee5c970f0) |

**推广说明：** 上述链接包含作者的推广标识，通过这些链接购买可能为作者带来佣金，用于支持 SKYBYTE Manager 的开发与维护。列表不代表性能排名或流媒体解锁承诺，价格、库存与服务条件以服务商页面为准。

欢迎 [订阅 SKYBYTE YouTube 频道](https://www.youtube.com/@SKYBYTE9119)，获取脚本更新和 VPS 使用教程。
