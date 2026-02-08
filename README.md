# Claude Usage Monitor

A native macOS menu bar app for monitoring Claude Max Plan usage in real-time. Supports multiple accounts.

[中文文档](README_CN.md)

![macOS](https://img.shields.io/badge/macOS-13.0%2B-blue)
![Swift](https://img.shields.io/badge/Swift-5.9%2B-orange)
![License](https://img.shields.io/badge/license-MIT-green)

## Features

- Real-time 5-hour / 7-day usage tracking in menu bar
- Multi-account support
- Color-coded status indicators (green / yellow / red)
- Reset countdown timers
- Extra credits tracking
- Configurable font size
- Optional launch at login
- Auto-refresh every 30 seconds
- Native Swift / Cocoa - no Electron, no dependencies

## Screenshots

```
Menu bar:  ◉ 35%2h14m|100%1h14m

Dropdown:
  ● 5h         ███░░░░░░░  35%   ↻ 2h14m
  ● 7d         ████░░░░░░  37%   ↻ 5d7h
  ● 7d Sonnet  ░░░░░░░░░░   2%   ↻ 6d20h
    Extra      844 / 5000
```

## Requirements

- macOS 13.0+
- Xcode Command Line Tools (`xcode-select --install`)
- Claude Code CLI (`claude login` for OAuth token)

## Install

### Download DMG (Recommended)

Go to [Releases](../../releases/latest), download `ClaudeUsageMonitor.dmg`, open it and drag the app to Applications.

### From Source

```bash
git clone https://github.com/user/claude-usage-monitor.git
cd claude-usage-monitor
make run
```

### Install to /Applications

```bash
make install
```

### Create DMG for Distribution

```bash
make dmg
```

Or use the build script:

```bash
./build.sh        # Build only
./build.sh dmg    # Create DMG
./build.sh install # Install to /Applications
```

## Usage

1. Click the `◉` icon in the menu bar
2. Click **Add Account...**
3. Enter a name for the account (e.g. "Work", "Personal")
4. Complete the `claude login` flow in the Terminal window that opens
5. Click **Done** after login completes
6. Your usage will appear in the menu bar

### Settings

Click **Settings...** (or `Cmd+,`) to configure:

- **Font Size** - Adjust the menu bar text size (8-16pt)
- **Show reset time** - Toggle countdown display in the menu bar
- **Launch at login** - Auto-start when you log in

## How It Works

The app uses the Anthropic OAuth usage API:

```
GET https://api.anthropic.com/api/oauth/usage
Authorization: Bearer <oauth-token>
anthropic-beta: oauth-2025-04-20
```

Tokens are obtained via `claude login` (full OAuth flow) and stored locally in `~/.claude/usage-monitor-accounts.json`. Settings are stored in `~/.claude/usage-monitor-settings.json`.

## API Response Fields

| Field | Description |
|-------|-------------|
| `five_hour` | 5-hour rolling window utilization |
| `seven_day` | 7-day rolling window |
| `seven_day_opus` | Opus model 7-day limit |
| `seven_day_sonnet` | Sonnet model 7-day limit |
| `seven_day_cowork` | Cowork feature 7-day limit |
| `extra_usage` | Extra credits used / monthly limit |

## Make Targets

| Target | Description |
|--------|-------------|
| `make build` | Compile the app |
| `make run` | Build and launch |
| `make install` | Install to /Applications |
| `make uninstall` | Remove from /Applications |
| `make autostart` | Install + enable launch at login |
| `make autostart-remove` | Disable launch at login |
| `make dmg` | Create distributable DMG |
| `make clean` | Remove build artifacts |

## Project Structure

```
claude-usage-monitor/
├── UsageMonitor.swift          # All source code (single file)
├── Info.plist                  # App bundle metadata
├── com.claude.usage-monitor.plist  # LaunchAgent template
├── Makefile                    # Build system
├── build.sh                   # Build helper script
├── README.md                  # English docs
├── README_CN.md               # Chinese docs
└── .gitignore
```

## Troubleshooting

**"Could not find token in Keychain"**
Make sure you completed `claude login` in the Terminal and saw "Logged in" before clicking Done.

**"OAuth token does not meet scope requirement"**
You need to use `claude login` (full OAuth), not `claude setup-token` (limited scope).

**Two icons appear in menu bar**
Kill all instances: `pkill -f ClaudeUsageMonitor` then relaunch.

**App doesn't appear after build**
Make sure Xcode Command Line Tools are installed: `xcode-select --install`

## License

MIT
