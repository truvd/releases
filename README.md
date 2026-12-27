# Truvd

Truvd runs test plans anyone can read, across your API, database, browser and shell. Then it shows what every step sent, and what came back.

## Install or update

Mac and Linux:

```sh
curl -fsSL https://raw.githubusercontent.com/truvd/releases/main/install.sh | sh
```

Windows, in PowerShell:

```powershell
irm https://raw.githubusercontent.com/truvd/releases/main/install.ps1 | iex
```

You can also download it from [Releases](https://github.com/truvd/releases/releases). `checksums.txt` has the SHA-256 of every file.

## Start

```sh
truvd init     # adds a truvd-plans folder with a first plan
truvd run      # runs every plan and saves what happened
truvd open     # shows the result in your browser
```

Commit `truvd-plans` to share your plans. Your own values and results are in `.truvd` inside it, which git ignores. Results hide only the values you list under `secrets`.

Browser steps and PDFs need a one-time download: `truvd browser install`. An agent can use Truvd too: `claude mcp add truvd -- truvd mcp`.

## Remove

Delete `~/.local/bin/truvd`, or `%LOCALAPPDATA%\Programs\truvd` on Windows. Your plans stay in the `truvd-plans` folder of each project.

## Help

Something wrong or missing? [Open an issue](https://github.com/truvd/releases/issues). Please leave out passwords and private addresses.

Truvd is free to use. Its [license](LICENSE) says what is allowed.
