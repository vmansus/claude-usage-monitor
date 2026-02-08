# Claude Usage Monitor

macOS 原生菜单栏应用，实时监控 Claude Max Plan 用量。支持多账号。

[English](README.md)

## 功能

- 菜单栏实时显示 5 小时 / 7 天用量百分比
- 多账号支持
- 颜色状态指示（绿 / 黄 / 红）
- 额度重置倒计时
- Extra 额外额度追踪
- 字体大小可调
- 可选开机自启动
- 每 30 秒自动刷新
- 原生 Swift / Cocoa，无依赖

## 系统要求

- macOS 13.0+
- Xcode 命令行工具（`xcode-select --install`）
- Claude Code CLI（用于 `claude login` 获取 OAuth token）

## 安装

### 下载 DMG（推荐）

前往 [Releases](../../releases/latest)，下载 `ClaudeUsageMonitor.dmg`，打开后将应用拖入 Applications 即可。

### 从源码编译运行

```bash
git clone https://github.com/user/claude-usage-monitor.git
cd claude-usage-monitor
make run
```

### 安装到 /Applications

```bash
make install
```

### 打包 DMG 分发

```bash
make dmg
```

也可以用构建脚本：

```bash
./build.sh          # 仅编译
./build.sh dmg      # 打包 DMG
./build.sh install  # 安装到 /Applications
```

## 使用方法

1. 点击菜单栏的 `◉` 图标
2. 点击 **Add Account...**
3. 输入账号名称（如 "工作号"、"个人号"）
4. 在自动打开的终端中完成 `claude login` 流程
5. 登录完成后点击 **Done**
6. 用量数据会显示在菜单栏

### 设置

点击 **Settings...**（或 `Cmd+,`）：

- **Font Size** — 状态栏字体大小（8-16pt）
- **Show reset time** — 是否在状态栏显示重置倒计时
- **Launch at login** — 开机自动启动

## 工作原理

调用 Anthropic OAuth 用量 API：

```
GET https://api.anthropic.com/api/oauth/usage
Authorization: Bearer <oauth-token>
anthropic-beta: oauth-2025-04-20
```

Token 通过 `claude login`（完整 OAuth 流程）获取，存储在 `~/.claude/usage-monitor-accounts.json`。

**注意**：必须使用 `claude login`，不能用 `claude setup-token`（权限不足）。

## API 返回字段

| 字段 | 说明 |
|------|------|
| `five_hour` | 5 小时滚动窗口使用率 |
| `seven_day` | 7 天滚动窗口 |
| `seven_day_opus` | Opus 模型 7 天限额 |
| `seven_day_sonnet` | Sonnet 模型 7 天限额 |
| `seven_day_cowork` | Cowork 功能 7 天限额 |
| `extra_usage` | 额外额度使用量 / 月度上限 |

## Make 命令

| 命令 | 说明 |
|------|------|
| `make build` | 编译应用 |
| `make run` | 编译并启动 |
| `make install` | 安装到 /Applications |
| `make uninstall` | 从 /Applications 卸载 |
| `make autostart` | 安装并设置开机自启 |
| `make autostart-remove` | 取消开机自启 |
| `make dmg` | 打包 DMG |
| `make clean` | 清理构建产物 |

## 常见问题

**"Could not find token in Keychain"**
确保在终端中完成了 `claude login` 并看到 "Logged in" 后再点 Done。

**"OAuth token does not meet scope requirement"**
必须用 `claude login`（完整 OAuth），不能用 `claude setup-token`（权限不足）。

**菜单栏出现两个图标**
杀掉所有实例：`pkill -f ClaudeUsageMonitor`，然后重新启动。

**编译后看不到应用**
确保安装了 Xcode 命令行工具：`xcode-select --install`

## 许可证

MIT
