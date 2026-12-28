# Reference

Everything a plan can contain, and every command. New here? Start with the [guide](guide.md), or copy one of the [examples](examples.md).

- [Plan](#plan), [test](#test), [step](#step) and [use](#use)
- Steps: [api](#api), [db](#db), [shell](#shell), [browser](#browser), [ask](#ask), [check](#check)
- [Checks](#checks), [save](#save), [values](#values), [formulas](#formulas), [environments and secrets](#environments-and-secrets)
- [Commands](#commands), and [agents](#agents) with the plugin and MCP

## Plan

A plan is one YAML file in `truvd-plans`. It needs a `name`, and `steps` or `tests`. This one has every part:

```yaml
name: Paying for an order
description: The card service is a test account.
author: Sam
ticket: SHOP-12
tags: [smoke, orders]
secrets: [token]
values: { amount: 3800 }
at_once: 2
setup:
  - use: accounts/sign-in
tests:
  - name: A card is accepted
    steps:
      - name: Pay
        api: POST ${API_URL}/payments
        auth: { bearer: "${token}" }
        body: { amount: "${amount}" }
        expect: { status: 200 }
cleanup:
  - name: Remove the payments
    db: "${DATABASE_URL}"
    query: delete from payments
```

| Word | What it is |
|---|---|
| `name` | What the plan tests |
| `steps` | What to do, in order. The first step that fails ends the plan |
| `tests` | Several small cases, instead of `steps`. A failed one does not stop the next |
| `setup` | Steps to do first. What they save reaches every test. If one fails, no test runs |
| `cleanup` | Steps that always run at the end, also after a failure. One that needs a value nobody got to save is left out |
| `values` | Values for this plan only, as in `values: { email: sam@example.com }`. They win over the environment |
| `secrets` | Names of values to hide in results, as in `secrets: [token]` |
| `at_once` | How many `tests` of this plan run at the same time. Without it they run in order |
| `tags` | For `truvd run --tag smoke` |
| `description`, `author`, `ticket` | For people. `ticket` is what the plan was written for, such as `SHOP-12` |

## Test

| Word | What it is |
|---|---|
| `name` | What the test shows. It can have values in it, such as `${count}` |
| `steps` | What to do, in order |
| `each` | Rows of values. The test is done once for each row |
| `cleanup` | Steps that always run at the end of this test |
| `description` | For people |

```yaml
name: Prices
tests:
  - name: ${count} mugs cost ${price}
    each:
      - { count: 1, price: 12.5 }
      - { count: 2, price: 25 }
    steps:
      - name: Ask for the price
        api: GET ${API_URL}/price?count=${count}
        expect: { body.price: "${price}" }
```

## Step

```yaml
- name: The order is shipped
  as: Sam
  if: country == "US"
  api: GET ${API_URL}/orders/${order}
  retry: 30s
  timeout: 5s
  expect: { status: 200, body.state: shipped }
  save: { parcel: body.parcel.id }
```

A step has a `name`, one of `api`, `db`, `shell`, `browser`, `ask` or `check`, and any of these:

| Word | What it is |
|---|---|
| `expect` | What must come back. See [checks](#checks) |
| `save` | Keeps a value for later steps. See [save](#save) |
| `retry` | Repeats the step until its checks pass, for at most this long: `retry: 30s`. It tries again after 0.2 to 2 seconds |
| `timeout` | Stops a slow step. Without it that is 30 seconds, or 10 minutes when a person is asked |
| `as` | Who does it: `as: Company A`. Each name has its own cookies and browser window, and starts signed out |
| `if` | Leaves the step out when this is not true: `if: country == "US"`. It then shows as skipped |
| `description` | For people |

A `check` step has only `name`, `description` and `if`. Every other step also returns `took_ms`, to use in `expect` and `save`.

## Use

`use` does the steps of another plan here, with its `setup`, and its `cleanup` at the end. The other plan must have `steps`. What it saves can be used afterwards.

```yaml
- use: accounts/sign-in
  with: { email: sam@example.com }
  as: Sam
  if: needs_account
```

`with` gives it values, which win over its own `values`. `as` says who does its steps, and `if` can leave it out.

## api

Sends a request and checks what the server answers.

```yaml
- name: Pay
  api: POST ${API_URL}/payments
  headers: { X-Shop: "7" }
  auth: { bearer: "${token}" }
  body: { amount: 3800 }
  expect: { status: 200, body.status: paid }
```

```result
✓ 200
POST /payments
{ "id": "pay_318", "status": "paid" }
```

### What to send

The methods are `GET`, `POST`, `PUT`, `PATCH`, `DELETE`, `HEAD` and `OPTIONS`.

| Word | What it is |
|---|---|
| `headers` | Names and values. An API key goes here |
| `body` | Sent as JSON |
| `form` | Sent as a web form instead. A list sends a name several times. A file is `{ photo: { file: photos/sam.png } }`, with its path from the project |
| `auth` | How to sign in, see below |
| `times` | Sends the request this many times |
| `together` | `true` sends them all at the same time |

### What comes back

| Path | What it is |
|---|---|
| `status` | The number, such as 200 |
| `body` | The answer. A part of it is `body.items[0].id` |
| `headers`, `cookies` | By name, as in `headers.content-type` |
| `statuses` | With `times`: every status, sorted when sent together. `status` and `body` are then from the reply with the highest status |

Without a check on the status, the step fails on 400 and above.

### Sign in

| `auth` | What it needs, and *may have* |
|---|---|
| `basic`, `digest` | `username`, `password` |
| `bearer` | The token: `bearer: "${token}"` |
| `oauth2` | `token_url`, `client_id`, *`client_secret`, `scope`*. With *`username` and `password`* it signs in as a person |
| `jwt` | `secret`, or a file as `key`. *`algorithm`, `claims`, `kid`*. Each request gets a new token |
| `aws` | `access_key`, `secret_key`, `region`, `service`, *`session_token`* |
| `certificate` | `cert` and `key`, *`ca`*. These are files in the project |

### Cookies

`api` and `browser` steps of one person share cookies, so either can sign in for the other. `cookies.session: { exists: true }` checks one. Results never show the value of a cookie.

## db

Runs a query in the database, to check that something was really saved, or to prepare and remove data.

```yaml
- name: The payment is saved
  db: "${DATABASE_URL}"
  query: select amount from payments where customer = ${user}
  expect: { rows: 1, "row[0].amount": 3800 }
```

```result
✓ 1 row
amount
3800
```

`query` is the SQL. Values such as `${user}` are sent apart from it, so they can't change the query.

### What comes back

| Path | What it is |
|---|---|
| `rows` | How many rows there are, or how many the query changed |
| `row` | The rows, as in `"row[0].amount"` |

### Addresses

| Database | Address |
|---|---|
| PostgreSQL | `postgres://user:password@host:5432/name` |
| MySQL, MariaDB | `mysql://user:password@host:3306/name` |
| SQLite | `sqlite:shop.db`, a file in the project |

## shell

Runs a command or a script in `sh`, for everything that has no step of its own. On Windows it uses the `sh` of Git for Windows.

```yaml
- name: The report has orders
  shell: ./report.sh --json
  dir: tools
  expect: { json.orders.length: { above: 0 } }
```

```result
✓ exit 0
{ "orders": [{ "id": 1042 }, { "id": 1043 }] }
```

`dir` is the folder to run in. Without it that is the project.

### What comes back

| Path | What it is |
|---|---|
| `exit` | The exit code. Without a check on it, any other than 0 fails |
| `output` | What the command printed |
| `error` | What it printed as errors |
| `json` | The output, when it is JSON, as in `json.orders[0].id` |

### Values in a command

Values reach the command as variables, so they can't change it. A shell fills in nothing between single quotes: write `"${name}"`, not `'${name}'`.

## browser

Uses a page the way people do, by the words they see on it. The lines are done in order, and each is one action or one check.

```yaml
- name: Sam changes the order
  browser:
    - open: "${APP_URL}/orders"
    - { click: Edit, in: "Order 42" }
    - fill: { Amount: "2" }
    - click: Save
    - see: Saved
  expect: { errors.length: 0 }
```

```result
✓ “Saved” shown
Page: /orders/42, with a screenshot
Errors on the page: none
```

### Actions

| Action | What it does |
|---|---|
| `open` | Goes to a page |
| `click`, `hover` | A button, link or other text |
| `fill` | Types into fields: `fill: { Email: sam@example.com }` |
| `type` | The same, one key at a time |
| `select` | Chooses from a list: `select: { Country: France }` |
| `check`, `uncheck` | Ticks or clears a box |
| `press` | A key, such as `Enter` |
| `upload` | Chooses a file: `upload: { Photo: photos/sam.png }` |
| `download` | Clicks and waits for the file |
| `accept`, `dismiss` | Says OK or Cancel to a box that the browser opened, right after the click that opens it |
| `answer` | Types into such a box: `answer: { "Your name?": Sam }` |
| `size` | `phone`, `tablet`, `desktop` or `390x844`, until it is changed again |
| `session_storage`, `local_storage` | Keeps values in the page: `local_storage: { theme: dark }` |
| `ask` | Shows the window and waits until a person did something, such as signing in |
| `screenshot` | Takes a picture |

### Checks on the page

| Check | Passes when |
|---|---|
| `see`, `not_see` | The text is there, or is not |
| `has_value` | A field has this in it: `has_value: { Email: sam@example.com }` |
| `has_count` | There are so many: `has_count: { "css=.row": 3 }` |
| `is_enabled`, `is_disabled` | A button or field can be used, or can't |
| `is_checked`, `is_unchecked` | A box has a tick, or has none |

### Find the right thing

- **Names** are what people see on the page. For something without a name use `css=.menu` or `role=row[name="Tea"]`. If a name fits two things, the step fails.
- **`in`** says where to look, when a name is there more than once: `{ click: Edit, in: Sam }`. It is the smallest row, section or dialog with this text.
- **Waiting** is done for you, up to 10 seconds, or most of `timeout` when the step has one.

### What comes back

| Path | What it is |
|---|---|
| `url`, `title`, `text` | Of the page at the end of the step. `text` is all that people can read |
| `errors` | Script errors and failed requests. They fail the step only when you check them, as in `errors.length: 0` |
| `download` | The file: `download.name`, `download.text`, `download.json` and `download.size` |
| `cookies`, `session_storage`, `local_storage` | What the page keeps, by name |

### Other browsers

Truvd uses the Chrome on your computer, or else its own `chromium`. `truvd run --browser firefox` uses another one: `chrome`, `chromium`, `firefox` or `webkit`. Download it once with `truvd browser install firefox`.

## ask

Asks a person for what only they have, such as a code from a phone.

```yaml
- name: The code from the phone
  ask: What code did you get by text?
  save: { code: answer }
```

It returns `answer`. `choices: [yes, no]` shows buttons to press, and `secret: true` hides the answer everywhere.

Nobody is asked when the answer is given: `truvd run --answer code=123456`. In CI nobody can answer, so the run says so before it starts.

For a sign-in that has a code from an authenticator app, `${totp:MFA_KEY}` is the code for the key in `MFA_KEY`.

## check

Compares values that you already have, from `save`, `values` or the environment. The name on the left is written without `${}`.

```yaml
- name: The page and the database agree
  check: { total: "${paid}", order.items.length: { above: 0 } }
```

## Checks

`expect` and `check` have a path on the left and what must be there on the right.

### Paths

`body.id`, `body.items[0].name`, `body.items.length`, a part of a list `body.items[0:5]` or of a text `body.name[0:8]`. In `{ }`, put quotes around a path that has `[`.

### Plain values

A plain value must be the same: `body.status: paid`. An object may have more fields than you name.

### Words

Words say more than a plain value. Several must all pass: `{ above: 1, below: 5 }`.

```yaml
- name: The order looks right
  api: GET ${API_URL}/orders/1042
  expect:
    status: 200
    body.state: { in: [paid, sent] }
    body.total: { above: 0, near: { to: 37.5, within: 0.01 } }
    body.email: { is_a: email, not: { ends_with: test.com } }
    body.placed: { near: { to: now, within: 1h } }
```

```result
✗ body.state is refunded, not one of paid, sent
GET /orders/1042
{ "state": "refunded", "total": 37.5 }
```

| Word | Passes when |
|---|---|
| `is` | It is this value |
| `not` | It is not this value, or not this check: `not: { contains: error }`. It fails when nothing is there |
| `exactly` | It is this value, and an object has no other fields |
| `exists` | `true` when it is there, also when it is null. `false` when it is not |
| `in` | It is one of these: `in: [paid, sent]` |
| `any_of` | At least one of these checks passes: `any_of: [paid, { contains: refund }]` |
| `above`, `below`, `at_least`, `at_most` | A number or a time compares like this. A time can be `now` |
| `near` | It is close: `near: { to: 9.99, within: 0.01 }`, `near: { to: now, within: 1m }` |
| `contains` | The text has this, or the list has this item |
| `starts_with`, `ends_with` | The text begins or ends like this |
| `matches` | The text fits this pattern, a [regular expression](https://github.com/google/re2/wiki/Syntax) |
| `any_case` | It passes when capital letters don't matter: `any_case: paid` |
| `is_a` | It is a `text`, `number`, `integer`, `boolean`, `list`, `object`, `time`, `uuid`, `email` or `url` |

### Words for lists

| Word | Passes when |
|---|---|
| `every` | Each item passes, and there is at least one: `every: { price: { above: 0 } }` |
| `has_count` | So many items fit: `has_count: { of: { state: paid }, at_least: 2 }` |
| `contains_all` | It has all of these, and maybe more |
| `in_any_order` | It has exactly these, in any order |
| `unique` | No item is there twice: `unique: true`, or `unique: id` to look at one part |
| `sorted` | `sorted: up`, `sorted: down` or `sorted: { by: price, order: down }` |

## save

Keeps a part of the result under a name, for later steps.

```yaml
- name: Order a mug
  api: POST ${API_URL}/orders
  save:
    order: body.id
    coupon: { from: body.coupon, or: none }
    number: { from: body.text, matches: '#(\d+)', convert: number }
    due: { from: body.due, convert: { read_date: DD/MM/YYYY } }
    total: "${{ body.price * body.count }}"
```

| Word | What it is |
|---|---|
| `from` | The path of the value |
| `or` | What to keep when nothing is there. Without it the step fails |
| `matches` | Keeps only the piece that fits this pattern, or the part of it in `( )` |
| `convert` | Changes it, with any function under [to change a value](#to-change-a-value), or a list of them: `convert: [trim, lower]` |

Values saved in `setup` reach every test. Those saved in a test stay in it.

## Values

Write these anywhere in a plan: in an address, a body, a query, a command or a name.

| Write | To get |
|---|---|
| `${NAME}` | A value of the environment, of the plan, or one that a step saved |
| `${user.id}`, `${items[0].id}` | A part of a value |
| `${random}` | 8 new letters and digits. Another word gives one more: `${random_company}` |
| `${random_number}`, `${random_uuid}` | A new number or UUID |
| `${fake_email}`, `${fake_name}`, `${fake_phone}` | Data that looks real and belongs to nobody. `${fake_email_2}` is one more |
| `${today}`, `${now}` | The date, and the time in UTC |
| `${today+7d}`, `${now-2h}`, `${due+1d}` | Another date or time, by `w`, `d`, `h`, `m` or `s` |
| `${totp:MFA_KEY}` | The code of an authenticator app |
| `${{ price * 2 }}` | A [formula](#formulas) |

### Rules

- New values, such as `${fake_email}`, stay the same during a test.
- When a name has more than one value, a row of `each` or `with` wins over `values`, and those win over the environment. A step can't save a name that the plan already gives a value.
- In YAML, put quotes around a value that starts with `$` inside `{ }`, and around text that has ` #` or `: ` in it.

## Formulas

`${{ }}` works something out, anywhere a value can be. `if` takes a formula without the brackets too.

```yaml
name: The total is right
values: { items: [{ price: 5 }, { price: 7.5 }], country: US }
steps:
  - name: Pay
    if: country == "US" and len(items) > 0
    api: POST ${API_URL}/payments
    body:
      total: "${{ sum(map(items, .price)) }}"
      shipping: "${{ sum(map(items, .price)) > 50 ? 0 : 4.5 }}"
      due: "${{ format_date(add_time(today, '7d'), 'D MMM YYYY') }}"
```

### What it can do

- **Numbers:** `+`, `-`, `*`, `/`, `%`, `abs`, `round`, `floor`, `ceil`, `min`, `max`, `sum`, `mean`
- **Compare:** `==`, `!=`, `<`, `<=`, `>`, `>=`, `and`, `or`, `not`, `in`, `contains`
- **Choose:** `total > 100 ? 'free' : 'paid'`, and `name ?? 'nobody'` when it is null
- **Lists:** `len`, `first`, `last`, `sort`, `reverse`, `keys` of an object, and with a rule for each item: `filter(items, .price > 5)`, `map(items, .price)`, `find`, `count`, `all`, `any`, `none`
- **Text:** `+` joins two. `split(text, ',')`, `join(list, ',')`, `replace(text, 'a', 'b')`

Values from the environment are text. Use `number(price)` to count with them. For more than this, use a `shell` step.

### To change a value

These work in a formula, as in `number(price)`, and in `convert`.

| Function | What it gives |
|---|---|
| `number`, `text` | The value as a number or as text |
| `json` | What a JSON text says |
| `lower`, `upper`, `trim` | Small letters, capital letters, no spaces around it |
| `cut(text, "#(\d+)")` | The piece that fits a pattern |
| `format_date(time, "D MMM YYYY HH:mm")` | A time written like this |
| `read_date(text, "DD/MM/YYYY")` | The date in a text that is written like this |
| `to_zone(time, "Europe/Paris")` | The time there |
| `add_time(time, "7d")` | An earlier or later time |
| `unix`, `from_unix` | A time as seconds since 1970, and back |
| `base64`, `from_base64` | Base64, and back |
| `url_encode` | Safe to put in an address |
| `sha256`, `hmac(text, key)` | A code to compare or sign with |

## Environments and secrets

An environment is a file with the values of one place, such as your computer or a test server. Git ignores it. `truvd env add local` makes one.

```yaml
# truvd-plans/.truvd/env/local.yaml
API_URL: http://localhost:3000
COUPON: ""
STRIPE_URL:
secrets:
  PASSWORD: mug-lover-7
```

- `truvd run` uses `local`, and `truvd run --env staging` uses `staging.yaml` beside it.
- A variable of the terminal or of CI wins over the file.
- `STRIPE_URL:` has no value yet, so a plan that needs it does not run. `COUPON: ""` is empty on purpose.
- **Only what you call a secret is hidden**, in the file or with `secrets` in the plan. What is made from a secret is hidden too. Passwords inside an address, `Authorization` headers and cookies are always hidden.
- A secret needs at least 4 characters to be hidden.

## Commands

Every command takes `--json`, to print its result for a program, and `--help`.

| Run and read | What it does |
|---|---|
| `truvd run [plan or folder]...` | Runs plans and saves what happened. Without a name it runs all of them |
| `truvd validate [plan or folder]` | Finds mistakes without running anything |
| `truvd show [run]` | Shows a result and its evidence. `--test "A card is accepted"` shows every step of one test |
| `truvd history [plan or folder]` | Lists past runs and what changed in each |
| `truvd open` | Opens the app in your browser. `--no-browser` only prints the address |
| `truvd publish [run]` | Shares a result, see below |

| Plans | What it does |
|---|---|
| `truvd init` | Adds a `truvd-plans` folder with a first plan |
| `truvd list [folder]` | Lists plans and how each last ended. `--find card` looks for a text, `--tag smoke` for a tag |
| `truvd new <plan>` | Adds a plan. `--from orders/checkout` copies one |
| `truvd folder <name>` | Adds a folder |
| `truvd move <plan or folder>...` | Moves with `--into orders`, or renames with `--name pay`. Past runs come along |
| `truvd delete <plan or folder>...` | Moves to `truvd-plans/.truvd/trash` |

| Set up | What it does |
|---|---|
| `truvd env` | Lists environments and what is missing in them |
| `truvd env add <name>` | Adds an environment with every name your plans use |
| `truvd env import` | Copies the values of `.env` files |
| `truvd browser install [browser]` | Downloads what browser steps and PDFs need, once for each computer |
| `truvd mcp` | Lets an agent use Truvd |

### Options of run

| Option | What it does |
|---|---|
| `--env staging` | Uses the values of another environment |
| `--test "A card is accepted"` | Runs only this test |
| `--tag smoke` | Runs only plans with this tag |
| `--at-once 8` | Runs plans together, with at most this many tests at the same time |
| `--browser firefox` | Uses `chrome`, `chromium`, `firefox` or `webkit` |
| `--answer code=123456` | Answers a question before it is asked |

### Options of publish

| Option | What it does |
|---|---|
| `--pr <link>` | Comments on a GitHub pull request or issue |
| `--artifact` | Adds it to the Artifacts tab of that pull request instead |
| `--pdf result.pdf` | Writes a PDF |
| `--junit result.xml` | Writes a report that most CI tools can show |
| `--markdown` | Prints the text for GitHub |
| `--failed-only`, `--no-screenshots` | Leaves out evidence of what passed, or the pictures |

### Exit codes

| Code | What it means |
|---|---|
| 0 | Everything passed |
| 1 | A test failed, a run stopped early, or `validate` found a mistake |
| 2 | The command could not do its work |

## Agents

Your agent can write plans, run them and read the evidence. [Install Truvd](guide.md#install) first, run `truvd init` in the folder of your app, and open the agent there.

### Plugin

The plugin adds the Truvd tools, and three skills that tell the agent how to use them well. In Claude Code:

```sh
claude plugin install truvd --marketplace truvd/plugins
```

In Codex:

```sh
codex plugin marketplace add truvd/plugins
codex plugin add truvd@truvd
```

In Antigravity:

```sh
git clone https://github.com/truvd/plugins truvd-plugins
agy plugin install "$PWD/truvd-plugins/plugins/truvd"
```

For Cursor, see the steps in [truvd/plugins](https://github.com/truvd/plugins#cursor). Start a new session after you install it, then ask:

| Skill | Try asking |
|---|---|
| `create-tests` | Create a Truvd test for repeated payments. Validate it without running it |
| `run-tests` | Run the Truvd checkout plans on local and summarize the failures |
| `debug-tests` | Explain the last failed Truvd checkout run |

### MCP only

Without the plugin, an agent can use the tools alone. Choose one of the two, not both. In Claude Code:

```sh
claude mcp add truvd -- truvd mcp
```

In Codex:

```sh
codex mcp add truvd -- truvd mcp
```

In Cursor, put this in `.cursor/mcp.json` in your project. Most other agents take the same lines in their own settings:

```json
{
  "mcpServers": {
    "truvd": { "command": "truvd", "args": ["mcp"] }
  }
}
```

### Tools

The agent chooses the tools by itself.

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
