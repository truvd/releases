# Truvd

Build faster, on your own or with AI. Verify your code in minutes, not by hand, and see the proof.

Describe what should happen in a short YAML plan. Truvd does it in your real app and shows every request, database row and screenshot.

## Try it

Run these commands in an empty folder.

```sh
npx truvd project init --example
npx truvd plan run first
npx truvd open
```

The last command opens the results in your browser. Press Ctrl+C to stop the app.

## Install

Use `npm install -D truvd` for one project or `npm install -g truvd` for the `truvd` command everywhere. Keep optional dependencies enabled. npm selects the CLI for your platform. No Go build or postinstall script is required.

Supported platforms include macOS and Linux on Apple Silicon or ARM64 and x64, and Windows x64. For browser tests, run `npx truvd browser install` once.

[Guide](https://truvd.com/docs/guide/) · [Coding agents](https://truvd.com/docs/plugins/) · [Example plans](https://github.com/truvd/examples) · [Report a problem](https://github.com/truvd/releases/issues)
