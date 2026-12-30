<p align="center"><img src="../../assets/blood.svg" alt="Blood" width="320"></p>

# money-ledger

A ledger that moves money between accounts. Money is a small algebra, transfers read like the business rule, and the types refuse code that mixes currencies.

## How it works

1. An amount carries its currency in its type: `usd(100)` is an `Amount<Usd>`, in cents.
2. `transfer(usd(100)).from(alice).to(bob)` builds a transfer. Each step gives a new type, so a transfer without a payee cannot be posted.
3. `post(key)` writes the transfer and its two entries in one transaction. One entry takes the money and the other gives it.
4. The same key with the same transfer moves nothing the second time. The same key with another transfer is an error.
5. A balance is never stored. It is the sum of the entries.

## Architecture

![Architecture](assets/architecture.svg)

## Features

- Currencies cannot mix: adding USD to BRL, or paying a BRL account with USD, does not compile.
- Amounts are never zero or negative: `usd(0)` does not compile.
- `split` never loses a cent: 100.00 in 3 parts is 33.34, 33.33 and 33.33.
- No overdraft, unless the account was opened with it.
- `check` proves that both sides of every stored transfer cancel out.

## Stack

- Blood 0.0.26: pinned in `package.blood`, because the language has no backward compatibility before 1.0.
- `sql` and `sql.sqlite`: Blood's own SQL interface and SQLite engine, so no C library is needed.
- Bash: the scripts.

## Commands

| Command | What it does |
|---|---|
| `open NAME USD\|BRL [overdraft]` | Creates an account, `overdraft` lets it go below zero |
| `send AMOUNT USD\|BRL FROM TO KEY` | Moves money once for each KEY |
| `accounts` | Prints every account and its balance |
| `history NAME` | Prints every entry of an account |
| `check` | Counts transfers whose two sides do not cancel out, exit 1 when there are any |
| `split AMOUNT USD\|BRL PARTS` | Divides money without losing a cent |
| `convert AMOUNT USD BRL RATE` | Changes USD to BRL, or BRL to USD |

Exit codes: 0 when it worked, 1 when it failed, 2 when the command was typed wrong.

## Data structures and design decisions

- `Money<C>` can be negative and has `zero`, `add`, `negate` and `subtract`. `Amount<C>` is always positive and is the only thing a transfer accepts.
- `Rate<From, To>` has a direction, so a USD to BRL rate cannot convert BRL.
- Limits such as `u64 where self >= 1` are proved by the compiler only for unsigned numbers, so amounts are `u64` and money is `i64`.
- The database repeats the currency and overdraft rules, because account names come from outside the program.
- The wrong snippets live in `src/refused` as text, so the normal build ignores them.

## Output of a real run

```text
$ ./scripts/cli.sh open bank USD overdraft
opened bank in USD
$ ./scripts/cli.sh open alice USD
opened alice in USD
$ ./scripts/cli.sh send 100.00 USD bank alice pay-1
100.00 USD from bank to alice: sent
$ ./scripts/cli.sh send 100.00 USD bank alice pay-1
100.00 USD from bank to alice: already sent before, nothing moved
$ ./scripts/cli.sh send 200 USD alice bank pay-2
error: the balance is too low
$ ./scripts/cli.sh accounts
alice: 100.00 USD
bank: -100.00 USD
$ ./scripts/cli.sh check
transfers out of balance: 0
$ ./scripts/cli.sh split 100 USD 3
33.34 USD
33.33 USD
33.33 USD
$ ./scripts/cli.sh convert 10 USD BRL 5.255
52.55 BRL
```

## Tests

| Kind | File | What it proves |
|---|---|---|
| unit | [src/unit_tests.blood](src/unit_tests.blood) | Printing, rounding, overflow, and refusing unclear amounts such as `1,50` |
| property | [src/property_tests.blood](src/property_tests.blood) | The laws of the algebra, splits that add up, and random transfers that never create money |
| integration | [src/integration_tests.blood](src/integration_tests.blood) | Balances, repeated keys, overdraft and wrong currency on SQLite |
| chaos | [src/chaos_tests.blood](src/chaos_tests.blood) | A power cut at every disk operation never leaves half a transfer and never loses a confirmed one |
| compile | [src/refused](src/refused) | 7 wrong snippets are refused, each for the expected reason |

## Limits

- Two currencies, both with 2 decimals. A new one needs a type and a branch in `src/main.blood`.
- `convert` only calculates. It does not move money between accounts of different currencies.
- One amount can have at most 1,000,000,000,000 cents.
- Balances are summed on every read, so an account with millions of entries gets slow.

## Scripts

All scripts live in `scripts/` and run from any directory.

| Script | What it does |
|---|---|
| `./scripts/setup.sh` | Checks the tools, downloads the packages and type checks the code |
| `./scripts/build-all.sh` | Builds the native binary in `bin/app` |
| `./scripts/cli.sh` | Runs the program with your arguments, and builds it first when it is missing |
| `./scripts/test-all.sh` | Runs every kind of test and stops at the first failure |
| `./scripts/unit-test.sh` | Runs only the unit tests |
| `./scripts/property-test.sh` | Runs only the property tests |
| `./scripts/integration-test.sh` | Runs only the integration tests |
| `./scripts/chaos-test.sh` | Runs only the chaos tests |
| `./scripts/compile-test.sh` | Proves that the compiler refuses 7 wrong snippets |
| `./scripts/sql-console.sh` | Opens `data/ledger.db` in `sqlite3` |

```bash
./scripts/setup.sh
./scripts/build-all.sh
./scripts/test-all.sh
./scripts/cli.sh --help
```
