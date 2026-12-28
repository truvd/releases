# Guide

This takes you from nothing to a tested sign-up. [Reference](reference.md) lists everything a plan can contain.

## Start

[Install Truvd](https://github.com/truvd/releases#install-or-update). Then, in the folder of your app:

```sh
truvd init     # adds a truvd-plans folder with a first plan
truvd run      # runs every plan and saves what happened
truvd open     # shows the result in your browser
```

For browser steps, also run `truvd browser install` once.

A plan is a YAML file in `truvd-plans`, in any folder you like. Commit that folder to share your plans.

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

Every step has a name, one action and what to `expect`. The first step that fails ends the plan. Write names that say what must be true, because that is what people read in the result.

In a browser step, use the names you see on the page.

## Values and secrets

`${API_URL}` comes from an environment, which is a file on your computer:

```yaml
# truvd-plans/.truvd/env/local.yaml
API_URL: http://localhost:3000
APP_URL: http://localhost:3000
DATABASE_URL: postgres://shop@localhost:5432/shop
secrets:
  PASSWORD: mug-lover-7
```

`truvd env add local` makes this file with every name your plans use. Git ignores `.truvd`, so your values stay with you. Add `staging.yaml` beside it and run `truvd run --env staging` to test another server.

**Truvd hides only what you call a secret.** Put passwords and keys under `secrets`. When a step saves a token, name it in the plan with `secrets: [token]`.

## Use the result of one step in the next

`save` keeps a value under a name:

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

## Several small tests in one plan

Use `tests` instead of `steps`. `setup` runs once before them, and `cleanup` always runs at the end. A failed test does not stop the others.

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

`use` does the steps of another plan, so a sign-in is written once. `each` does a test once for each row.

## Data that is new every time

A second sign-up with the same email fails. Use a new one in every run:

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
truvd validate                # finds mistakes without running anything
truvd show                    # shows the newest run, with what each step sent and got
truvd run accounts/sign-up    # runs one plan or folder
```

`truvd open` shows the same in the app, and suggests words while you edit a plan.

## Share a result

```sh
truvd publish --pr https://github.com/owner/repo/pull/12
truvd publish --pdf result.pdf
```

## In CI

Set the values as environment variables, which win over the files. Name the secret ones under `secrets` in the plans that use them.

```sh
truvd browser install                 # only for browser steps
truvd run --at-once 4                 # exits with 1 when a test failed
truvd publish --junit result.xml      # for CI tools that show tests
```

## With an agent

```sh
claude mcp add truvd -- truvd mcp
```

Other agents that support MCP can start `truvd mcp` too. The agent can then write plans, run them and read the evidence.

## Before version 1.0

Truvd is still being tested, so words in a plan can change until 1.0. The release notes say what changed, and `truvd validate` finds what to fix. From 1.0 on, a plan that works keeps working in every later version.
