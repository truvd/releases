# Install

Truvd is one program, the CLI. It runs your plans, and it also opens the full app in your browser, so you don't need to install the desktop app.

## 1. Install the CLI

On Mac and Linux:

```sh
curl -fsSL https://raw.githubusercontent.com/truvd/releases/main/install.sh | sh
```

On Windows, in PowerShell:

```powershell
irm https://raw.githubusercontent.com/truvd/releases/main/install.ps1 | iex
```

Open a new terminal and check it:

```sh
truvd --version
```

If your terminal does not find it, add the line that the installer printed to `~/.zshrc` or `~/.bashrc`.

## 2. Add it to your project

In the folder of your app:

```sh
truvd init    # adds a truvd-plans folder with a first plan
truvd run     # runs it and saves what happened
```

## 3. Open it in your browser

```sh
truvd open
```

This shows the whole app in your browser: write plans, run them, and see what every step sent and got. It all stays on your own computer. Press Ctrl+C in the terminal to close it.

## 4. Choose what to do next

- **Let your agent write the tests:** install the [plugin](plugins.md) for Claude Code, Codex, Cursor or Antigravity, or add Truvd to any other agent with [MCP](mcp.md).
- **Write one yourself:** follow the [guide](guide.md).

## Browser tests

Only plans that click through web pages, and PDF reports, need one more download:

```sh
truvd browser install
```

## Desktop app

This is optional. It is the same app as `truvd open`, in its own window. It is in testing and not signed yet, so your computer warns you the first time.

- **Mac:** download [Truvd for Mac](https://github.com/truvd/releases/releases/latest/download/truvd-desktop-mac.dmg), drag Truvd to Applications and open it. Then choose Open Anyway in System Settings, Privacy & Security.
- **Windows:** download [Truvd for Windows](https://github.com/truvd/releases/releases/latest/download/truvd-desktop-windows-amd64.zip), unpack it and open `Truvd.exe`. If Windows warns, choose More info, then Run anyway.

## Update or remove

To update, run the install command again. To remove Truvd, delete `~/.local/bin/truvd`, or `%LOCALAPPDATA%\Programs\truvd` on Windows. Your plans stay in your project.
