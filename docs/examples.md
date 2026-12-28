# Examples

Whole plans for common jobs. Copy one into `truvd-plans`, and change the names and addresses to yours.

`${API_URL}`, `${PASSWORD}` and other names in capitals come from your [environment](guide.md#values-and-secrets). `use: accounts/sign-in` stands for your own plan that signs in and saves `token`.

## Refuse every wrong input

`each` does the test once for each row. The name says which one failed.

```yaml
name: Sign-up refuses wrong input
tests:
  - name: ${problem} is refused
    each:
      - { email: "", password: long-enough-1, problem: An empty email }
      - { email: sam, password: long-enough-1, problem: An email without a domain }
      - { email: sam@example.com, password: abc, problem: A short password }
    steps:
      - name: Sign up
        api: POST ${API_URL}/users
        body: { email: "${email}", password: "${password}" }
        expect: { status: 422, body.error: { exists: true } }
```

```result
✗ 201, not 422
An email without a domain is refused
POST /users
{ "id": 91, "email": "sam" }
```

## Pay only once when the button is pressed twice

`times` and `together` send the same request at the same moment, which is hard to do by hand.

```yaml
name: A double click pays once
secrets: [token]
steps:
  - use: accounts/sign-in
  - name: Two payments arrive together
    api: POST ${API_URL}/orders/${ORDER}/pay
    auth: { bearer: "${token}" }
    times: 2
    together: true
    expect: { statuses: [200, 409] }
  - name: Only one payment is saved
    db: "${DATABASE_URL}"
    query: select id from payments where order_id = ${ORDER}
    expect: { rows: 1 }
```

```result
✗ 2 rows, not 1
select id from payments where order_id = 1042
id
318
319
```

## Check that the page, the API and the database agree

Save the same number in three places, then compare.

```yaml
name: The total is the same everywhere
steps:
  - name: The page shows a total
    browser:
      - open: "${APP_URL}/orders/1042"
      - see: Total
    save: { page: { from: text, matches: 'Total: \$([\d.]+)', convert: number } }
  - name: The API has a total
    api: GET ${API_URL}/orders/1042
    save: { api: body.total }
  - name: The database has a total
    db: "${DATABASE_URL}"
    query: select total from orders where id = 1042
    save: { saved: "row[0].total" }
  - name: They are the same
    check: { page: "${saved}", api: "${saved}" }
```

```result
✓ Both are the same
page: 37.5
api:  37.5
```

## Wait for a job in the background

`retry` asks again until the checks pass. There is no fixed waiting time to guess.

```yaml
name: An order gets its invoice
steps:
  - name: Order a mug
    api: POST ${API_URL}/orders
    body: { product: mug, email: "${fake_email}" }
    expect: { status: 201 }
    save: { order: body.id }
  - name: The invoice is ready within a minute
    api: GET ${API_URL}/orders/${order}/invoice
    retry: 1m
    expect: { status: 200, body.number: { starts_with: INV- } }
```

```result
✓ 200
GET /orders/1042/invoice
{ "number": "INV-2026-1042" }
```

## Test with two people

Each name after `as` has its own cookies and browser window.

```yaml
name: A buyer never sees the orders of another
steps:
  - name: Sam signs in
    as: Sam
    api: POST ${API_URL}/sign-in
    body: { email: sam@example.com, password: "${PASSWORD}" }
  - name: Lee signs in
    as: Lee
    api: POST ${API_URL}/sign-in
    body: { email: lee@example.com, password: "${PASSWORD}" }
  - name: Sam places an order
    as: Sam
    api: POST ${API_URL}/orders
    body: { product: mug }
    save: { order: body.id }
  - name: Lee can't open it
    as: Lee
    api: GET ${API_URL}/orders/${order}
    expect: { status: 404 }
```

```result
✗ 200, not 404
GET /orders/1042 (as Lee)
{ "id": 1042, "owner": "sam@example.com" }
```

## Sign in with a code from an authenticator app

Put the key of the app under `secrets` in your environment. `${totp:MFA_KEY}` is the code it shows right now.

```yaml
name: Sam signs in with a second step
steps:
  - name: The password is not enough
    api: POST ${API_URL}/sign-in
    body: { email: sam@example.com, password: "${PASSWORD}" }
    expect: { status: 401, body.next: code }
  - name: The code opens the account
    api: POST ${API_URL}/sign-in
    body: { email: sam@example.com, password: "${PASSWORD}", code: "${totp:MFA_KEY}" }
    expect: { status: 200, cookies.session: { exists: true } }
```

## Send a file and download a report

`file` is a path from the project. `download` clicks, waits for the file and reads it.

```yaml
name: Photos and exports
steps:
  - name: A photo is saved
    api: POST ${API_URL}/photos
    form: { title: My mug, photo: { file: photos/mug.png } }
    expect: { status: 201, body.kind: image/png }
  - name: The export has the order
    browser:
      - open: "${APP_URL}/orders"
      - download: Export
    expect: { download.name: orders.csv, download.text: { contains: "1042" } }
```

## Check a list

`sorted`, `unique` and `every` look at the whole list.

```yaml
name: Products come cheapest first
steps:
  - name: Ask for the first page
    api: GET ${API_URL}/products?sort=price
    expect:
      body.items.length: { at_most: 20 }
      body.items: { sorted: { by: price, order: up }, unique: id, every: { price: { above: 0 } } }
```

```result
✗ item 3 is not in order
expected: sorted by price, lowest first
[{ "price": 9 }, { "price": 18 }, { "price": 12.5 }]
```

## Leave nothing behind

`cleanup` runs at the end, also when a step failed. If the coupon was never made, there is no `${coupon}`, and its cleanup is left out.

```yaml
name: A coupon can be used
steps:
  - name: Make a coupon
    api: POST ${API_URL}/coupons
    body: { code: "TEST-${random}", percent: 10 }
    expect: { status: 201 }
    save: { coupon: body.id }
  - name: It lowers the price
    api: GET ${API_URL}/cart?coupon=${coupon}
    expect: { body.total: { below: 100 } }
cleanup:
  - name: Remove the coupon
    api: DELETE ${API_URL}/coupons/${coupon}
```

## Let a person sign in

For a sign-in that only a person can do. A browser window opens, and the plan goes on when the person says they are done. It can't run in CI.

```yaml
name: The dashboard opens after single sign-on
steps:
  - name: Someone signs in
    browser:
      - open: "${APP_URL}"
      - ask: Sign in with your own account
      - see: Dashboard
```
