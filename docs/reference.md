# Reference

Everything a plan can contain. New here? Start with the [guide](guide.md).

- [Plan](#plan), [test](#test), [step](#step) and [use](#use)
- Steps: [api](#api), [db](#db), [shell](#shell), [browser](#browser), [ask](#ask), [check](#check)
- [Checks](#checks), [save](#save), [values](#values), [formulas](#formulas), [environments and secrets](#environments-and-secrets)

## Plan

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
| `description`, `author`, `ticket` | For people. `ticket` is what the plan was written for, such as `SHOP-12`. |

## Test

| Word | What it is |
|---|---|
| `name` | What the test shows. It can have values in it |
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

A step has a `name`, one of `api`, `db`, `shell`, `browser`, `ask` or `check`, and any of these:

| Word | What it is |
|---|---|
| `expect` | What must come back. See [checks](#checks) |
| `save` | Keeps a value for later steps. See [save](#save) |
| `retry` | Repeats the step until its checks pass, for at most this long: `retry: 30s` |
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

```yaml
- name: Pay
  api: POST ${API_URL}/payments
  headers: { X-Shop: "7" }
  auth: { bearer: "${token}" }
  body: { amount: 3800 }
  expect: { status: 200, body.status: paid }
```

The methods are `GET`, `POST`, `PUT`, `PATCH`, `DELETE`, `HEAD` and `OPTIONS`.

| Word | What it is |
|---|---|
| `headers` | Names and values. An API key goes here |
| `body` | Sent as JSON |
| `form` | Sent as a web form instead. A list sends a name several times. A file is `{ photo: { file: photos/sam.png } }`, with its path from the project |
| `auth` | How to sign in, see below |
| `times` | Sends the request this many times |
| `together` | `true` sends them all at the same time |

It returns `status`, `headers`, `body`, `cookies` and, with `times`, `statuses`: all of them, sorted when sent together. `status` and `body` are then from the reply with the highest status.

Without a check on the status, the step fails on 400 and above.

| `auth` | What it needs, and *may have* |
|---|---|
| `basic`, `digest` | `username`, `password` |
| `bearer` | The token: `bearer: "${token}"` |
| `oauth2` | `token_url`, `client_id`, *`client_secret`, `scope`*. With *`username` and `password`* it signs in as a person |
| `jwt` | `secret`, or a file as `key`. *`algorithm`, `claims`, `kid`*. Each request gets a new token |
| `aws` | `access_key`, `secret_key`, `region`, `service`, *`session_token`* |
| `certificate` | `cert` and `key`, *`ca`*. These are files in the project |

`api` and `browser` steps of one person share cookies, so either can sign in for the other. `cookies.session: { exists: true }` checks one. Results never show the value of a cookie.

## db

```yaml
- name: The payment is saved
  db: "${DATABASE_URL}"
  query: select amount from payments where customer = ${user}
  expect: { rows: 1, "row[0].amount": 3800 }
```

`query` is the SQL. It returns `rows`, which is how many there are, and `row`, a list of them. Values can't change the query, because they are escaped.

| Database | Address |
|---|---|
| PostgreSQL | `postgres://user:password@host:5432/name` |
| MySQL, MariaDB | `mysql://user:password@host:3306/name` |
| SQLite | `sqlite:shop.db`, a file in the project |

## shell

```yaml
- name: The report has orders
  shell: ./report.sh --json
  dir: tools
  expect: { json.orders.length: { above: 0 } }
```

Runs a command or a script in `sh`, for everything that has no step of its own. `dir` is the folder to run in.

It returns `exit`, `output`, `error` (what the command wrote as errors) and `json` when the output is JSON. Without a check on `exit`, any other than 0 fails.

Values reach the command as variables, so they can't change it. A shell fills in nothing between single quotes: write `"${name}"`, not `'${name}'`.

## browser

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

| Check | Passes when |
|---|---|
| `see`, `not_see` | The text is there, or is not |
| `has_value` | A field has this in it: `has_value: { Email: sam@example.com }` |
| `has_count` | There are so many: `has_count: { "css=.row": 3 }` |
| `is_enabled`, `is_disabled` | A button or field can be used, or can't |
| `is_checked`, `is_unchecked` | A box has a tick, or has none |

- **Names** are what people see on the page. For something without a name use `css=.menu` or `role=row[name="Tea"]`. If a name fits two things, the step fails.
- **`in`** says where to look, when a name is there more than once: `{ click: Edit, in: Sam }`. It is the smallest row, section or dialog with this text.
- **Waiting** is done for you, up to 10 seconds, or most of `timeout` when the step has one.

It returns `url`, `title`, `text`, `cookies`, `session_storage`, `local_storage`, `errors` (script errors and failed requests, which fail the step only when you check them) and `download`, with `download.name`, `download.text`, `download.json` and `download.size`.

`truvd run --browser firefox` uses another browser: `chrome`, `chromium`, `firefox` or `webkit`.

## ask

For what only a person has, such as a code from a phone:

```yaml
- name: The code from the phone
  ask: What code did you get by text?
  save: { code: answer }
```

`choices: [yes, no]` shows buttons, and `secret: true` hides the answer everywhere. It returns `answer`.

Nobody is asked when the answer is given: `truvd run --answer code=123456`. In CI nobody can answer, so the run says so before it starts.

For a sign-in that has a code from an authenticator app, `${totp:MFA_KEY}` is the code for the key in `MFA_KEY`.

## check

Compares values that are there already, with nothing else to do. Names of values are on the left:

```yaml
- name: The page and the database agree
  check: { total: "${paid}", order.items.length: { above: 0 } }
```

## Checks

`expect` and `check` have a path on the left and what must be there on the right.

**Paths:** `body.id`, `body.items[0].name`, `body.items.length`, a part of a list `body.items[0:5]` or of a text `body.name[0:8]`. In `{ }`, put quotes around a path that has `[`.

**A plain value** must be the same. An object may have more fields than you name.

**Words** say more. Several must all pass: `{ above: 1, below: 5 }`.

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

For lists:

| Word | Passes when |
|---|---|
| `every` | Each item passes, and there is at least one: `every: { price: { above: 0 } }` |
| `has_count` | So many items fit: `has_count: { of: { state: paid }, at_least: 2 }` |
| `contains_all` | It has all of these, and maybe more |
| `in_any_order` | It has exactly these, in any order |
| `unique` | No item is there twice: `unique: true`, or `unique: id` to look at one part |
| `sorted` | `sorted: up`, `sorted: down` or `sorted: { by: price, order: down }` |

## save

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

New values stay the same during a test. Your own value wins when it has the same name as one of these.

In YAML, put quotes around a value that starts with `$` inside `{ }`, and around text that has ` #` or `: ` in it.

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
