# Guide

Truvd tests your app from a plan: a short YAML file that says what to do and what must come back. It can call your API, look in your database, use your pages in a browser and run commands. Then it shows what every step sent and got.

This guide takes you from installing it to a tested sign-up. [Examples](examples.md) has whole plans to copy, and the [reference](reference.md) has every word.

## Install

Truvd is one program. On Mac and Linux:

```sh
curl -fsSL https://raw.githubusercontent.com/truvd/releases/main/install.sh | sh
```

On Windows, in PowerShell:

```powershell
irm https://raw.githubusercontent.com/truvd/releases/main/install.ps1 | iex
```

Then open a new terminal and check it:

```sh
truvd --version
```

If your terminal does not find it, add the line that the installer printed to `~/.zshrc` or `~/.bashrc`.

To update later, run the same install command again. For browser steps and PDFs, also run this once:

```sh
truvd browser install
```

### Desktop app

If you prefer an app with its own window, it has everything the command has. It is in testing and not signed yet, so your computer warns you the first time.

- **Mac:** download [Truvd for Mac](https://github.com/truvd/releases/releases/latest/download/truvd-desktop-mac.dmg), drag Truvd to Applications and open it. Then choose Open Anyway in System Settings, Privacy & Security.
- **Windows:** download [Truvd for Windows](https://github.com/truvd/releases/releases/latest/download/truvd-desktop-windows-amd64.zip), unpack it and open `Truvd.exe`. If Windows warns, choose More info, then Run anyway.
- **Linux:** use `truvd open`, which shows the same app in your browser.

## Start

In the folder of your app:

```sh
truvd init     # adds a truvd-plans folder with a first plan
truvd run      # runs every plan and saves what happened
truvd open     # shows the result in your browser
```

Plans are YAML files in `truvd-plans`, in any folders you like. Commit them with your code.

| Place | What it is | In git |
|---|---|---|
| `truvd-plans/accounts/sign-up.yaml` | A plan, called `accounts/sign-up` | Yes |
| `truvd-plans/.truvd/env/local.yaml` | Your own addresses and passwords | No |
| `truvd-plans/.truvd/runs` | What happened in every run | No |

## Your first plan

A plan has a name and steps that run in order. This one is `truvd-plans/accounts/sign-up.yaml`:

```yaml
name: A new user can sign up
steps:
  - name: Sign up
    api: POST ${API_URL}/users
    body: { name: Sam, email: sam@example.com, password: "${PASSWORD}" }
    expect: { status: 201, body.name: Sam }

  - name: The user is saved
    db: "${DATABASE_URL}"
    query: select name from users where email = 'sam@example.com'
    expect: { rows: 1, "row[0].name": Sam }

  - name: The page welcomes them
    browser:
      - open: "${APP_URL}/sign-in"
      - fill: { Email: sam@example.com, Password: "${PASSWORD}" }
      - click: Sign in
      - see: Welcome, Sam
```

```result
✓ 201
POST /users
{ "id": 91, "name": "Sam" }
```

- **A step** has a `name`, one thing to do, such as `api` or `db`, and what to `expect`. The first step that fails ends the plan.
- **Names** say what must be true, because that is what people read in the result.
- **`${API_URL}`** is a value from your environment, which comes next.
- **In a browser step**, use the names you see on the page.
- **Quotes** are needed around `${...}` inside `{ }`, and around a path with `[`. Without them it is not correct YAML.

## Values and secrets

An environment is a file on your computer with the values of one place:

```yaml
# truvd-plans/.truvd/env/local.yaml
API_URL: http://localhost:3000
APP_URL: http://localhost:3000
DATABASE_URL: postgres://shop@localhost:5432/shop
secrets:
  PASSWORD: mug-lover-7
```

```sh
truvd env add local           # makes this file, with every name your plans use
truvd run accounts/sign-up    # runs the plan with these values
```

To test another server, make one more with `truvd env add staging`, and use it with `truvd run --env staging`.

**Truvd hides only what you call a secret.** Put passwords and keys under `secrets`. When a step saves a token, name it in the plan with `secrets: [token]`.

## Use the result of one step in the next

`save` keeps a part of what came back. Later steps use it as `${name}`:

```yaml
name: Sam can pay
secrets: [token]
steps:
  - name: Sign in
    api: POST ${API_URL}/sign-in
    body: { email: sam@example.com, password: "${PASSWORD}" }
    save: { token: body.token }

  - name: Pay
    api: POST ${API_URL}/payments
    auth: { bearer: "${token}" }
    body: { amount: 3800 }
    expect: { status: 200, body.status: paid }
```

```result
✓ 200
POST /payments
Authorization: [hidden]
{ "id": "pay_318", "status": "paid" }
```

## Several small tests in one plan

Use `tests` instead of `steps` when small cases need the same start. A failed test does not stop the others.

```yaml
name: Refused cards
secrets: [token]
setup:
  - use: accounts/sign-in
tests:
  - name: A card that is ${problem} is refused
    each:
      - { card: "4000000000000069", problem: expired }
      - { card: "4000000000000002", problem: blocked }
    steps:
      - name: Pay
        api: POST ${API_URL}/payments
        auth: { bearer: "${token}" }
        body: { card: "${card}" }
        expect: { status: 402, body.error: { contains: "${problem}" } }
cleanup:
  - name: Remove the payments
    db: "${DATABASE_URL}"
    query: delete from payments
```

- **`setup`** runs once, before the tests.
- **`use`** does the steps of another plan, here `truvd-plans/accounts/sign-in.yaml`. What that plan saves, such as `token`, can be used after it. So you write a sign-in once.
- **`each`** does the test once for each row.
- **`cleanup`** always runs at the end, also after a failure.

## Data that is new every time

Your first plan passes only once, because the email is taken after that. Use a new one in every run:

```yaml
name: Anyone can sign up
steps:
  - name: Sign up
    api: POST ${API_URL}/users
    body: { name: "${fake_name}", email: "${fake_email}", trial_ends: "${today+14d}" }
    expect: { status: 201 }
```

## Things that take a while

Don't wait a fixed time. `retry` repeats a step until its checks pass:

```yaml
- name: The order is shipped
  api: GET ${API_URL}/orders/${order}
  retry: 30s
  expect: { body.state: shipped }
```

## When a plan fails

```sh
truvd show                    # shows what each step of the newest run sent and got
truvd validate                # finds mistakes in plans without running them
truvd run accounts/sign-up    # runs one plan or folder again
```

`truvd open` shows the same in the app, and suggests words while you edit a plan.

## Share a result

```sh
truvd publish --pr https://github.com/owner/repo/pull/12
truvd publish --pdf result.pdf
```

## In CI

Set the values as environment variables, which win over the files. Name the secret ones under `secrets` in the plans that use them. This is a workflow for GitHub Actions:

```yml
name: Test plans
on: pull_request
jobs:
  truvd:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - run: ./start-the-app.sh # your own way to start it
      - run: |
          curl -fsSL https://raw.githubusercontent.com/truvd/releases/main/install.sh | sh
          echo "$HOME/.local/bin" >> "$GITHUB_PATH"
      - run: truvd browser install # only for browser steps
      - run: truvd run --at-once 4
        env:
          API_URL: http://localhost:3000
          PASSWORD: ${{ secrets.PASSWORD }}
      - run: truvd publish --markdown >> "$GITHUB_STEP_SUMMARY"
        if: always()
```

`truvd run` exits with 1 when a test failed, which stops the build. For other CI tools, `truvd publish --junit result.xml` writes a report they can show.

## With an agent

The plugin lets your agent write plans, run them and read the evidence. In Claude Code:

```sh
claude plugin install truvd --marketplace truvd/plugins
```

There is one for Codex, Cursor and Antigravity too, and every other agent that supports MCP can start `truvd mcp`. See [agents](reference.md#agents).

## Before version 1.0

Truvd is still being tested, so words in a plan can change until 1.0. The release notes say what changed, and `truvd validate` finds what to fix. From 1.0 on, a plan that works keeps working in every later version.
