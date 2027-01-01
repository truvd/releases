# Truvd

Truvd runs test plans anyone can read, across your API, database, browser and shell. Then it shows what every step sent, and what came back. It is in beta, so words in a plan can still change.

## Install or update

Mac and Linux:

```sh
curl -fsSL https://truvd.com/install.sh | sh
```

Windows, in PowerShell:

```powershell
irm https://truvd.com/install.ps1 | iex
```

You can also download it from [Releases](https://github.com/truvd/releases/releases). `checksums.txt` has the SHA-256 of every file.

## Desktop app

It has everything the command has.

Mac: this downloads the app and opens it. Then drag Truvd to Applications.

```sh
curl -fL -o ~/Downloads/truvd.dmg https://truvd.com/download/mac && open ~/Downloads/truvd.dmg
```

If you download it with a browser instead, your Mac blocks it the first time, because the app is not signed with Apple yet. Open System Settings, Privacy & Security, and choose Open Anyway.

Windows: download [truvd-desktop-windows-amd64.zip](https://truvd.com/download/windows), unpack it and open `Truvd.exe`. If Windows warns about it, choose More info, then Run anyway.

Linux: use `truvd open`, which shows the same app in your browser.

## Start

```sh
truvd project init --example  # adds a truvd-plans folder with a first plan
truvd plan run                # runs every plan and saves what happened
truvd open                    # shows the result in your browser
```

The docs are on [truvd.com](https://truvd.com/docs/install/). The [guide](https://truvd.com/docs/guide/) shows how to write a plan, the [examples](https://truvd.com/docs/examples/) are whole plans to copy, [truvd/examples](https://github.com/truvd/examples) has plans to run with a small shop, and [Plan file](https://truvd.com/docs/plan/) lists what it can contain.

Commit `truvd-plans` to share your plans. Your own values and results are in `.truvd` inside it, which git ignores. Results hide only the values you list under `secrets`.

Browser steps and PDFs need a one-time download: `truvd browser install`. An agent can use Truvd too, see [MCP](https://truvd.com/docs/mcp/) and [Plugins](https://truvd.com/docs/plugins/).

## Remove

Delete `~/.local/bin/truvd`, or `%LOCALAPPDATA%\Programs\truvd` on Windows. For the desktop app, delete Truvd from Applications, or the folder you unpacked. Your plans stay in the `truvd-plans` folder of each project.

## Help

Something wrong or missing? [Open an issue](https://github.com/truvd/releases/issues/new/choose). Please leave out passwords and private addresses.

Truvd is free to use. Its [license](LICENSE) says what is allowed.
