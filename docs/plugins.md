# Plugins

The plugin teaches your agent to test with Truvd. It connects the [MCP](mcp.md) tools for you, and adds three skills: write tests, run them, and find out why one failed.

## 1. Before you start

[Install Truvd](install.md), and run `truvd init` in the folder of your app.

## 2. Install the plugin

### Claude Code

```sh
claude plugin install truvd --marketplace truvd/plugins
```

### Codex

```sh
codex plugin marketplace add truvd/plugins
codex plugin add truvd@truvd
```

### Cursor

```sh
git clone https://github.com/truvd/plugins truvd-plugins
mkdir -p ~/.cursor/plugins/local
cp -R truvd-plugins/plugins/truvd ~/.cursor/plugins/local/truvd
```

Then start Cursor again.

### Antigravity

```sh
git clone https://github.com/truvd/plugins truvd-plugins
agy plugin install ./truvd-plugins/plugins/truvd
```

## 3. Ask your agent

Start a new session in the folder of your app. Then ask in your own words:

| To | Try asking | Skill |
|---|---|---|
| Write tests | Create Truvd tests for my changes. Validate them without running | `create-tests` |
| Run tests | Run the Truvd checkout plans and tell me what failed | `run-tests` |
| Find the reason | Explain why the last Truvd run failed | `debug-tests` |

Run `truvd open` to see the plans and results in your browser.

## If it does not work

In Claude Code, `claude plugin list` shows whether it is installed. For the rest, see [what can go wrong with MCP](mcp.md#if-it-does-not-work).
