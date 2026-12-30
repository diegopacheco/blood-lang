<p align="center"><img src="assets/blood.svg" alt="Blood" width="420"></p>

# blood-lang

Small, self-contained pocs written in [Blood](https://blood-lang.org/), a memory-safe native language with typed effects, built-in verification and no garbage collector. Each poc shows one language feature working in a real program with tests.

## How it works

1. Each folder under `pocs/` is an independent Blood package: `src/` has the code and the tests, `scripts/` has the scripts, `package.blood` has the manifest.
2. The first 15 pocs have `build.sh` and `run.sh`. `build.sh` runs `blood check`, then `blood test`, then `blood build`. A failing test stops the build.
3. The native binary goes to `bin/app`, which git ignores.
4. `run.sh` runs the binary and builds it first when it is missing.
5. `rest-sqlite` and `tui-memory` also have `stop.sh`, which stops the process that `run.sh` recorded in `.run/app.pid`.
6. `kv-wal`, `job-queue`, `money-ledger`, `text-search`, `lru-cache`, `ffi-c` and `live-docs` have their own README, with `setup.sh`, `build-all.sh`, `cli.sh`, `test-all.sh` and one script per kind of test.

## Architecture

![Architecture](assets/architecture.svg)

`rest-sqlite` has three layers. Each one is a Blood `service` that only knows the layer below it:

![rest-sqlite layers](assets/rest-sqlite.svg)

## Features

| Poc | What it shows |
|---|---|
| [json-derive](pocs/json-derive) | `@derive(std.Json)` generates the JSON code at compile time, with renamed and optional fields |
| [cli-command](pocs/cli-command) | `@derive(cli.Command)` turns a struct into a word counter command with flags and usage errors |
| [effects-notes](pocs/effects-notes) | `needs` and `provide` swap the disk and the clock, so tests run in memory and inject disk faults |
| [io-faults](pocs/io-faults) | Breaks a simulated disk and network in 12 ways: full disk, failed and partial writes, power loss, resets, delays, partitions |
| [refinement-types](pocs/refinement-types) | `where` limits what a type accepts, `requires` and `ensures` guard a function |
| [refinement-calendar](pocs/refinement-calendar) | A month that can only be 1 to 12, and a build that proves the compiler refuses 6 wrong snippets |
| [structured-concurrency](pocs/structured-concurrency) | `all`, `race`, `race_ok` and `par_map` run tasks on threads and cancel the losers |
| [simd-search](pocs/simd-search) | Searches 64 MiB with 16 byte SIMD loads in safe code and times it against a byte loop |
| [soa-columns](pocs/soa-columns) | `@derive(std.SoA)` stores structs as one column per field |
| [property-testing](pocs/property-testing) | Random actions against a vault, with failures reduced to a smaller input |
| [property-codec](pocs/property-codec) | Random round trips and junk input against a compression codec, with a planted bug reduced to its smallest input |
| [model-checking](pocs/model-checking) | Explores every state of an airlock and prints the shortest path to the bug |
| [http-api](pocs/http-api) | `@derive(http.Api)` builds the router and a typed client from a service |
| [rest-sqlite](pocs/rest-sqlite) | A REST service with controller, service and dao layers that stores tasks in a SQLite file |
| [tui-memory](pocs/tui-memory) | A full-screen memory game for the terminal, played with the keyboard or the mouse |
| [kv-wal](pocs/kv-wal) | A key-value store with a write-ahead log that loses nothing when the power is cut at any disk operation |
| [job-queue](pocs/job-queue) | Shell commands queued in SQLite, with growing waits between attempts, timeouts and dead jobs |
| [money-ledger](pocs/money-ledger) | Money as an algebra, transfers as a small language, and a compiler that refuses to mix currencies |
| [text-search](pocs/text-search) | Indexes a folder on many threads and prints the best matching files first |
| [lru-cache](pocs/lru-cache) | A cache shared by threads, with proof that what they see fits one order of calls |
| [ffi-c](pocs/ffi-c) | A C library that owns its memory, behind types that refuse leaks, double frees and use after free |
| [live-docs](pocs/live-docs) | Turns a Markdown folder into a site with drawn diagrams, and open pages reload after every save |

## Stack

- Blood 0.0.26: pinned in each `package.blood`, because the language has no backward compatibility before 1.0.
- `verify`: Blood's own model checker, used by `model-checking`, `property-codec` and the tests of `lru-cache`.
- `http`: Blood's own HTTP server and client, used by `http-api` and `rest-sqlite`.
- `sql` and `sql.sqlite`: Blood's own SQL interface and SQLite engine, used by `rest-sqlite`, `job-queue` and `money-ledger`, so no C library is needed.
- `tui`, `terminal` and `ui.tokens`: Blood's own terminal UI packages, used by `tui-memory`.
- `md`, `mermaid` and `watch`: Blood's own Markdown, diagram and file watching packages, used by `live-docs`.
- Clang 16 or newer: Blood needs it to build native binaries.
- Bash: the build and run scripts.

## Contracts/APIs

`http-api` listens on `http://localhost:8080` and keeps notes in memory.

| Method | Path | Body | Answers |
|---|---|---|---|
| GET | `/notes` | none | 200 with every note |
| GET | `/notes/{id}` | none | 200 with the note, 404 when it does not exist |
| POST | `/notes` | `{"text": "learn blood"}` | 201 with the new note, 422 when `text` is missing |

```bash
curl -X POST localhost:8080/notes -H 'content-type: application/json' -d '{"text": "learn blood"}'
curl localhost:8080/notes/1
```

`rest-sqlite` listens on `http://localhost:8081` and keeps tasks in `data/tasks.db`.

| Method | Path | Body | Answers |
|---|---|---|---|
| GET | `/tasks` | none | 200 with every task |
| GET | `/tasks/{id}` | none | 200 with the task, 404 when it does not exist |
| POST | `/tasks` | `{"title": "learn blood"}` | 201 with the new task, 400 when `title` is blank, 422 when it is missing |
| PUT | `/tasks/{id}` | `{"title": "learn blood", "done": true}` | 200 with the task, 400, 404 or 422 |
| DELETE | `/tasks/{id}` | none | 204, or 404 when it does not exist |

```bash
curl -X POST localhost:8081/tasks -H 'content-type: application/json' -d '{"title": "learn blood"}'
curl localhost:8081/tasks
```

## Key data structures and design decisions

- One package per folder, with no shared code, so any poc can be copied out and still build.
- Tests live beside the code, and the build refuses to produce a binary when one fails.
- `http-api` keeps notes in a `Shared<Mutex<Vec<Note>>>`, because requests can run at the same time.
- `model-checking` stores only the two door states, so the checker can visit every reachable state.
- `rest-sqlite` tests swap the SQLite file for an in-memory database, and a database error answers 500 with the detail only in the log.
- `tui-memory` keeps the rules in `src/game.blood` and the drawing in `src/screen.blood`. A wrong pair stays visible until the next pick, so the game needs no timer.
- `http-api`, `rest-sqlite`, `tui-memory`, `model-checking`, `property-codec`, `job-queue`, `money-ledger`, `lru-cache` and `live-docs` commit `package.lock`, so dependencies are pinned by content.

## How to run the pocs and the tests

Blood runs on macOS 15 or newer (arm64) and Linux (x86-64-v3 or arm64). Install it once:

```bash
curl -fsSL https://blood-lang.org/install.sh | sh
```

Build, test and run any poc:

```bash
./pocs/json-derive/scripts/build.sh
./pocs/json-derive/scripts/run.sh
```

`cli-command` accepts arguments:

```bash
./pocs/cli-command/scripts/run.sh -n 1 red blue red
```

`http-api` runs until Ctrl-C.

`rest-sqlite` runs in the background, and `stop.sh` keeps the data:

```bash
./pocs/rest-sqlite/scripts/run.sh
./pocs/rest-sqlite/scripts/stop.sh
```

`test.sh` calls every endpoint, prints formatted JSON and fails when a status is wrong. It needs `curl` and `jq`, starts the server when it is down, and deletes the task it creates:

```bash
./pocs/rest-sqlite/scripts/test.sh
```

`tui-memory` runs in the terminal until `q`, or until `stop.sh` runs in another terminal:

```bash
./pocs/tui-memory/scripts/run.sh
./pocs/tui-memory/scripts/stop.sh
```

The seven newer pocs use the same script names:

```bash
./pocs/kv-wal/scripts/test-all.sh
./pocs/kv-wal/scripts/cli.sh crash-test
./pocs/ffi-c/scripts/cli.sh README.md 5
./pocs/live-docs/scripts/ui.sh
```

Run only the tests of a poc:

```bash
cd pocs/json-derive
~/.blood/bin/blood test
```

## Printscreens

A new `tui-memory` game. All 16 cards are hidden and the double border is the cursor:

![New game](pocs/tui-memory/printscreens/start.png)

In the middle of a game. Matched pairs stay visible, and one card is waiting for its pair:

![Game in progress](pocs/tui-memory/printscreens/playing.png)

All 8 pairs found, with the number of moves:

![Game won](pocs/tui-memory/printscreens/won.png)

Blood is early pre-alpha, and its cryptography and TLS are unaudited.
