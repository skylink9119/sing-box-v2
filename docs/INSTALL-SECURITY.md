# 安装校验、最小依赖与进程资源

## 安装链

构建顺序为管理脚本 → install.sh → bootstrap.sh。install.sh 固定管理脚本的
SHA256；bootstrap.sh 固定 install.sh 的 SHA256。下载为空、语法不合法、哈希不符、
脚本与校验清单同时被替换时，均停止执行。安装入口保持版本固定。

这条链以最初获取的 bootstrap 为信任起点。HTTPS 和同一 Release 的 SHA256SUMS
不能独立抵御整个仓库被接管。已信任入口的固定哈希可拒绝后续文件被替换；
首次入口可额外使用 GitHub 构建证明核验。

`.github/workflows/attest.yml` 从发布标签重建，逐文件比较公开 Release 附件后，
为这些构建文件生成 GitHub/Sigstore 来源证明。CI actions 固定到 commit SHA。
证明不是代码无漏洞的保证，也不能替代对源仓库、工作流身份和源码提交的信任。

下载正式版文件后，可在具有 GitHub CLI 的管理电脑核验，再复制到 VPS：

```bash
gh attestation verify bootstrap.sh --repo skylink9119/sing-box-v2 --signer-workflow skylink9119/sing-box-v2/.github/workflows/attest.yml
```

也可以对 install.sh、singbox-v2.sh 和其余发布附件分别执行同一命令。
证明在 Release 发布后由工作流生成；工作流未通过时不要把该版本当作已通过来源验证。
GitHub 文档：https://docs.github.com/en/actions/how-tos/secure-your-work/use-artifact-attestations/use-artifact-attestations

## 非交互管理脚本安装

在 root 的 Ubuntu/Debian 上下载并验证 bootstrap 后：

```bash
bash bootstrap.sh --non-interactive
```

也可设置 `SKYBYTE_NON_INTERACTIVE=1`。此模式只安装经过校验的管理脚本，成功退出，
不读取菜单输入、不创建节点、不启用服务、防火墙或 BBR。安装完成会输出管理脚本绝对路径；
首次交互运行时再选择语言并注册 sb 快捷命令。它不是无人值守节点部署接口。
默认交互安装方式不变。未知参数或非法环境变量在下载前报错。

## 依赖包

普通安装入口只在缺少工具时补装 curl、CA 证书、Python 与 util-linux；
节点安装按协议准备必要依赖，QR、流量统计、证书、WARP 等功能按需安装。
vim/git/htop/mtr/traceroute 等原先属于用户主动选择的“新服务器初始化”，
并非普通节点安装的默认包。现在初始化也默认只装基础依赖，额外运维工具和系统升级
分别输入 y 才执行，并使用 --no-install-recommends。

## 进程与内存

在 d → 7 查看 sing-box 与 Xray 进程的 RSS、合计 PSS（可读时）、系统负载与可用内存。报告会考虑可见的 cgroup 限制。RSS 可能重复计算共享页，实际占用取决于连接数、协议及负载。
