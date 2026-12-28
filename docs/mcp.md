# MCP

MCP lets your agent use Truvd: it can write plans, run them and read what happened. Use Claude Code, Codex, Cursor or Antigravity? The [plugin](plugins.md) sets this up for you and adds skills. Choose one of the two, not both.

## 1. Before you start

[Install Truvd](install.md), and run `truvd init` in the folder of your app.

## 2. Add Truvd to your agent

You never start the server yourself. Your agent does that with `truvd mcp`.

### Claude Code

```sh
claude mcp add truvd -- truvd mcp
```

This adds it for you, in this project. Add `--scope user` after `add` to have it in all your projects, or `--scope project` to share it with your team in `.mcp.json`.

### Codex

```sh
codex mcp add truvd -- truvd mcp
```

### Cursor

Put this in `.cursor/mcp.json` in your project:

```json
{
  "mcpServers": {
    "truvd": { "type": "stdio", "command": "truvd", "args": ["mcp"] }
  }
}
```

### VS Code with Copilot

Put this in `.mcp.json` in your project:

```json
{
  "mcpServers": {
    "truvd": { "type": "stdio", "command": "truvd", "args": ["mcp"], "tools": ["*"] }
  }
}
```

### Antigravity

```sh
agy mcp add truvd -- truvd mcp
```

### Another agent

Most agents have a settings file for MCP. Add a server with the command `truvd` and the argument `mcp`, as in the lines for Cursor.

## 3. Check that it works

Start a new session of your agent in the folder of your app, and ask:

> Which Truvd plans are there?

It should use the tool `list_plans` and name your first plan. In Claude Code, `/mcp` also shows whether `truvd` is connected.

## 4. Ask for a test

> Write a Truvd plan that checks that a new user can sign up. Then run it and show me what happened.

Run `truvd open` to see the plan and its result in your browser.

## If it does not work

| What you see | What to do |
|---|---|
| `truvd` is not found | Close your editor and open it again. If that does not help, use the full path as the command. `which truvd` shows it, or `where truvd` on Windows |
| There is no `truvd-plans` folder here | Run `truvd init`, and open your agent in that same folder |
| The agent does not use Truvd | Start a new session, and say "Truvd" in your question |

## Tools

You don't need to know these. Your agent chooses them by itself.

| Plans | What it does |
|---|---|
| `get_guide` | Tells the agent every word a plan can have |
| `list_plans` | Lists plans and folders, and how each plan last ended |
| `get_plan` | Reads a plan |
| `create_plan` | Saves a plan, and refuses one with mistakes. It replaces a plan with the same name |
| `validate_plan` | Finds mistakes without running anything |
| `move_plans` | Moves or renames plans and folders |
| `delete_plans` | Moves plans and folders to the trash |
| `add_folder` | Adds a folder |

| Runs | What it does |
|---|---|
| `run_plan` | Runs plans, and returns the failed steps with their evidence |
| `answer_question` | Gives your answer when a step asks for one |
| `list_runs` | Lists past runs and what changed in each |
| `get_result` | Reads what every step sent and what came back, with screenshots |
| `publish_result` | Shares a result on GitHub, or writes a PDF or JUnit report |

| Set up | What it does |
|---|---|
| `list_environments` | Lists environments and what is missing in them. Secrets are never shown |
| `add_environment` | Adds an environment for you to fill in |
| `import_environments` | Copies the values of `.env` files |
| `install_browser` | Downloads what browser steps need |
