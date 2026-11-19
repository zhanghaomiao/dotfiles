# dotfiles（chezmoi）

用 [chezmoi](https://www.chezmoi.io/) 管理多台机器上的配置文件（shell、终端、编辑器等），源码在 GitHub，按系统和模板变量生成不同内容。

仓库地址：`git@github.com:zhanghaomiao/dotfiles.git`

---

## 核心概念（30 秒看懂）

| 概念 | 说明 |
|------|------|
| **源码目录** | `~/.local/share/chezmoi`（本仓库克隆到这里） |
| **目标文件** | 你 home 目录里的真实配置，如 `~/.zshrc`、`~/.config/wezterm/` |
| **`chezmoi apply`** | 把源码渲染后，同步到目标路径 |
| **`chezmoi edit`** | 改的是源码，不是直接改 `~/.zshrc`（改完记得 `apply`） |

文件名约定（chezmoi 标准）：

- `dot_xxx` → 部署为 `~/.xxx`（例如 `dot_zshrc.tmpl` → `~/.zshrc`）
- `private_dot_config/` → `~/.config/`，且权限为 `600`
- `*.tmpl` → Go 模板，会根据「机器变量」生成不同内容

---

## 新主机：从零开始

```bash
chezmoi init --apply git@github.com:zhanghaomiao/dotfiles.git
```

第一次运行会**交互式询问**（答案写入 `~/.config/chezmoi/chezmoi.toml`）：

| 变量 | 含义 | 示例 |
|------|------|------|
| `email` | 邮箱（模板里可用） | `you@example.com` |
| `role` | 机器角色 | `desktop` 或 `server` |
| `theme` | 终端/UI 主题 | `light` 或 `dark` |

等价两步：

```bash
chezmoi init git@github.com:zhanghaomiao/dotfiles.git
chezmoi apply
```

验证：

```bash
chezmoi doctor
chezmoi managed
chezmoi diff
```

---

## 平台差异

| 系统 | 说明 |
|------|------|
| **macOS** | 会管理 `~/Library/...`（如 Antigravity 设置） |
| **Linux** | 管理 `~/.config/...`（WSL 也算 Linux） |
| **Windows** | 在 **Windows 用户目录** 下部署；与 WSL 的 home **不是同一份** |

---

## 日常使用（记住这几条就够）

```bash
chezmoi diff                              # 查看会改什么
chezmoi apply                             # 应用所有变更
chezmoi apply ~/.zshrc                    # 只应用单个文件
chezmoi edit ~/.zshrc                     # 编辑源码
chezmoi edit ~/.config/wezterm/config/bindings.lua
chezmoi cd                                # 进入源码目录
chezmoi add ~/.foo/bar.conf               # 纳入管理
chezmoi update                            # 从 GitHub 拉取并应用
chezmoi data                              # 查看机器变量
```

**推荐工作流：** `chezmoi edit` → `chezmoi diff` → `chezmoi apply` → `git commit` + `git push`。

别名：部署后的 `~/.zshrc` 里有 `alias cz='chezmoi'`。

---

## 修改机器变量

```bash
chezmoi edit-config    # 编辑 email / role / theme
chezmoi apply
```

---

## 已初始化机器：模板或配置变了怎么办？

先分清**两份配置**（容易混）：

| 文件 | 位置 | 作用 |
|------|------|------|
| **源码模板** | `~/.local/share/chezmoi/` 里的 `dot_*.tmpl`、`private_*` 等 | 所有机器共享，在 Git 里 |
| **本机变量** | `~/.config/chezmoi/chezmoi.toml` 的 `[data]` | **仅这一台机器**，init 时问答生成，一般不提交 Git |

改模板 ≠ 改 `chezmoi.toml`；处理方式不同。

### 情况 1：Git 上的模板改了（在别的机器上 commit 了）

本机已 init 过，只需**拉源码 + 再 apply**：

```bash
chezmoi diff      # 先看 home 里哪些文件会变（建议必做）
chezmoi update    # = 在源码目录 git pull + chezmoi apply
```

或手动：

```bash
chezmoi cd && git pull && cd -
chezmoi apply
```

只更新某一个文件：

```bash
chezmoi diff ~/.config/wezterm/config/bindings.lua
chezmoi apply ~/.config/wezterm/config/bindings.lua
```

### 情况 2：只改了本机 `chezmoi.toml`（换 theme 等）

例如把 `theme` 从 `light` 改成 `dark`：

```bash
chezmoi edit-config   # 或直接编辑 ~/.config/chezmoi/chezmoi.toml
chezmoi diff          # 所有 .tmpl 渲染结果可能都变
chezmoi apply
```

**不需要**重新 `chezmoi init`。

### 情况 3：仓库里 `.chezmoi.toml.tmpl` 加了新变量

`promptStringOnce` **只在第一次 init 时问一次**，已初始化的机器不会自动弹窗。

需要自己在本机 `chezmoi.toml` 里补上，例如：

```toml
[data]
    email = "you@example.com"
    role = "desktop"
    theme = "dark"
    new_field = "新值"    # 手动添加
```

然后 `chezmoi apply`。

### 情况 4：仓库里删了某些配置（如去掉 tmux）

`chezmoi apply` **不会**自动删除 home 里已有文件。需要：

```bash
chezmoi diff    # 确认源码里已无该项
# 手动删 home 里的旧文件，或：
chezmoi apply --remove    # 按 chezmoi 策略删除「源码已不存在」的目标文件（用前先看 diff）
chezmoi forget <路径>     # 让 chezmoi 不再管理该路径
```

### 情况 5：你直接改过 `~/.zshrc`，但模板也更新了

`chezmoi apply` 可能提示目标文件比上次 apply 后又被改过：

- 要保留本机手改：先 `chezmoi diff`，把改动合并进源码（`chezmoi edit ~/.zshrc`），再 `apply`
- 要用模板覆盖：`chezmoi apply --force`（会丢掉 home 里未合并的修改）

### 一张图记流程

```
别的机器改了模板并 push
        ↓
  本机: chezmoi update   （或 git pull + apply）

只改本机 theme
        ↓
  本机: edit-config → apply

仓库删了某个配置
        ↓
  本机: apply --remove 或手动 rm + forget
```

**日常口诀：** 已 init 的机器永远不用重做 init；**先看 `diff`，再 `update` 或 `apply`**。

---

## 当前管理的配置

运行 `chezmoi managed` 查看完整列表。主要包括：

| 路径 | 说明 |
|------|------|
| `~/.zshrc` | Zsh + Oh My Zsh + Starship |
| `~/.vimrc` | Vim |
| `~/.config/wezterm/` | WezTerm |
| `~/.ssh/config.d/chezmoi-hosts` | SSH 主机清单（MagicDNS 名，全机同步） |
| `~/.config/starship.toml` | Starship |
| `~/.config/yazi/` | Yazi |
| `~/.config/opencode/` | OpenCode |
| `~/.condarc` | Conda |
| `~/.config/pip/`、`~/.config/containers/` | Python / 容器 |

### OpenCode 配置

`~/.config/opencode/opencode.json` 由 `opencode.json.tmpl` 渲染，跨平台差异只有两处：

- Playwright MCP 的 profile / 下载目录：按 macOS / Linux / Windows 自动取对应的用户目录
- LiteLLM 的 API Key：来自 chezmoi 变量 `litellm_api_key`，**不写进 Git**

Key 存在每台机器本地的 `~/.config/chezmoi/chezmoi.toml` 里：

```bash
chezmoi edit-config     # 改 litellm_api_key
chezmoi apply
```

新机器 `chezmoi init` 时会问一次；直接回车表示不用 LiteLLM。
如果没设这个变量，模板会渲染成空字符串（provider 仍在，只是请求会 401）。

其余两个 provider（`molwell` = WireGuard 内网 vLLM、`omlx` = 本机 oMLX）的 key 是占位值，直接写在模板里。

---

## WezTerm 快捷键

Leader：**`Ctrl + Space`**（先按 Leader，松手，再按命令键）。

> **Windows 注意：** 中文输入法常占用 `Ctrl+Space`，会导致 Leader 无效；需在输入法设置里关掉该快捷键，或把 Leader 改成 `Ctrl+b`。

| 先 `Ctrl+Space`，再按 | 动作 |
|----------------------|------|
| `%` 或 `Shift+5` | 左右分屏 |
| `"` 或 `Shift+'` | 上下分屏 |
| `h` / `j` / `k` / `l` | pane 间移动 |
| `x` | 关闭当前 pane |
| `p` 再 `h/j/k/l` | 调整 pane 大小 |
| `f` 再 `k/j` | 调整字体大小 |

### WSL + Windows WezTerm

- WSL 里 `chezmoi apply` → `~/.config/wezterm`
- Windows 版 WezTerm → `C:\Users\<你>\.config\wezterm`

若只用 Windows 版 WezTerm，需在 Windows 上也执行 `chezmoi init --apply`。

---

## SSH 与 Tailscale：一处改，全机同步

### 问题从哪来

| 写法 | Tailscale 重连后 |
|------|------------------|
| `HostName 172.16.3.222` | 公司外连不上 |
| `HostName 100.121.9.76` | **IP 可能变**，SSH 断 |
| `HostName iregene-222` | **MagicDNS 短名不变**，推荐 |

Tailscale 管连通，SSH config 管别名；**HostName 永远写 MagicDNS 名，不写 IP**。

查看机器名：

```bash
tailscale status    # 第一列就是 HostName 应填的名字
```

### 结构：入口文件 + 通用主机 + 本机私有

三层拆分，全部由 chezmoi 生成/管理，macOS、Linux、Windows 一致：

```
~/.ssh/config                     ← chezmoi 管理：只有两行 Include（相对路径）
~/.ssh/config.d/chezmoi-hosts     ← chezmoi 管理：全平台通用主机（Tailscale / WireGuard / 公网 VPS）
~/.ssh/config.d/local             ← 不进 Git：只对某台机器有意义的 Host（可不存在）
```

**源码：**

| 目标 | 源码 |
|---|---|
| `~/.ssh/config` | `private_dot_ssh/config` |
| `~/.ssh/config.d/chezmoi-hosts` | `private_dot_ssh/private_config.d/chezmoi-hosts` |

入口文件用**相对路径** Include（OpenSSH 规范：相对用户配置即相对 `~/.ssh`），
不依赖 Windows 上 `~` 的展开方式；被 Include 的文件不存在时会被静默忽略，
所以 Windows 上不创建 `config.d/local` 也不会报错。

顺序即优先级：OpenSSH 对每个参数取「第一个匹配到的值」，因此
`local` 在前（可覆盖），`Host *` 的全局默认放在 `chezmoi-hosts` 末尾。


### 新机器：不用手工改 `~/.ssh/config`

`chezmoi init --apply` 之后入口文件和通用主机清单就已经就位：

```bash
chezmoi init --apply https://github.com/zhanghaomiao/dotfiles.git
ssh -G dev        # 检查解析结果，不会真的连接
```

如果是 Coder / VS Code Remote 这类会自动改写 `~/.ssh/config` 的工具，
让它们把 Host 段写到 `~/.ssh/config.d/local`，或者接受被覆盖后重新生成。

### Windows 上使用 SSH

1. **装客户端**：Win10+ 自带的 OpenSSH Client（设置 → 系统 → 可选功能），
   或者用 Git Bash 自带的 `ssh`。两者都读 `%USERPROFILE%\.ssh\config`。
2. **装 chezmoi**：`winget install twpayne.chezmoi`（或 `scoop install chezmoi`）。
3. **初始化**：第一次没有 SSH key，用 HTTPS 地址，避免 `git@github.com` 先要 key：

   ```powershell
   chezmoi init --apply https://github.com/zhanghaomiao/dotfiles.git
   ```

4. **拷贝私钥**：`~/.ssh/id_ecdsa`、`id_ed25519` 不在 Git 里，需要手动复制到
   `C:\Users\<你>\.ssh\`。Windows 的 OpenSSH 会检查文件 ACL，
   只允许当前用户读写（`icacls` 修权限，或直接让 chezmoi/windows 默认继承）。
5. **可选：ssh-agent**（有 passphrase 的 key 才需要）：

   ```powershell
   Get-Service ssh-agent | Set-Service -StartupType Automatic
   Start-Service ssh-agent
   ssh-add $env:USERPROFILE\.ssh\id_ed25519
   ```

6. **网络前提**：`mw` / `h20` / `5090` 需要 WireGuard 已连接；
   `icor` / `banwa` 是公网服务器（目前在 Mac 上只能用密码登录）；
   `ug` / `ub` 仅家庭局域网（192.168.31.x）可用。
7. **不要加 `ControlMaster`**：Windows OpenSSH 不支持连接复用，加了会报错。

> 另外：仓库里加了 `.gitattributes`（`* text=auto eol=lf`），
> 防止 Windows 上 Git 的 `core.autocrlf` 把 `~/.ssh/config` 写成 CRLF。


### 日常：加机器 / 改名 / Tailscale 变了

只改 chezmoi 源码一处，所有机器同步：

```bash
chezmoi edit ~/.ssh/config.d/chezmoi-hosts
chezmoi apply
git commit -am "ssh: add myserver" && git push

# 别的机器
chezmoi update
```

**新加一台：**

```ssh
Host myserver
    HostName iregene-999    # tailscale status 里的名字
    User zhanghm
    IdentityFile ~/.ssh/id_ecdsa
```

### 什么不用放进 chezmoi

- `~/.ssh/config.d/local`：Coder 自动生成的段、仅某台机器才有的临时 Host
- `~/.ssh/id_*`、`known_hosts`：私钥和主机指纹属于本机，不进 Git
- 私钥如果非要同步，用 `chezmoi add --encrypt`（age/gpg），不要明文提交

---

## 仓库目录结构

```
.chezmoi.toml.tmpl      # 首次 init 交互变量
.chezmoitemplates/
.chezmoiignore          # 按 OS 忽略规则
.gitattributes          # 强制源码工作区用 LF（Windows 关键）
dot_zshrc.tmpl          # → ~/.zshrc
dot_vimrc.tmpl          # → ~/.vimrc
private_dot_config/     # → ~/.config/
private_dot_ssh/        # → ~/.ssh/config + ~/.ssh/config.d/chezmoi-hosts
private_Library/        # → ~/Library/（仅 macOS）
```

---

## 常见问题

### 改了 `~/.zshrc` 但下次 apply 被覆盖

用 `chezmoi edit ~/.zshrc` 改源码，再 `apply`。

### 本机还有已删除工具的旧配置

从仓库移除后，chezmoi 不会自动删掉 home 里已有文件。可手动删除，例如：

```bash
rm -rf ~/.config/alacritty ~/.config/zellij ~/.tmux.conf ~/.local/bin/tmux-smart
chezmoi forget ~/.config/alacritty ~/.config/zellij ~/.tmux.conf ~/.local/bin/tmux-smart 2>/dev/null || true
```

---

## 参考

- [chezmoi 文档](https://www.chezmoi.io/user-guide/)
- [WezTerm 文档](https://wezfurlong.org/wezterm/)
