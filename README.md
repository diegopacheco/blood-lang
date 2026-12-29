<p align="center"><img src="assets/blood.svg" alt="Blood" width="420"></p>

# blood-lang

Small, self-contained pocs written in [Blood](https://blood-lang.org/), a memory-safe native language with typed effects, built-in verification and no garbage collector. Each poc shows one language feature working in a real program with tests.

## How it works

1. Each folder under `pocs/` is an independent Blood package: `main.blood` has the code and the tests, `package.blood` has the manifest.
2. `build.sh` runs `blood check`, then `blood test`, then `blood build`. A failing test stops the build.
3. The native binary goes to `bin/app`, which git ignores.
4. `run.sh` runs the binary and builds it first when it is missing.

## Architecture

![Architecture](assets/architecture.svg)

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

## Stack

- Blood 0.0.26: pinned in each `package.blood`, because the language has no backward compatibility before 1.0.
- `verify`: Blood's own model checker, used by `model-checking` and `property-codec`.
- `http`: Blood's own HTTP server and client, used only by `http-api`.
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

## Key data structures and design decisions

- One package per folder, with no shared code, so any poc can be copied out and still build.
- Tests live beside the code in `main.blood`, and the build refuses to produce a binary when one fails.
- `http-api` keeps notes in a `Shared<Mutex<Vec<Note>>>`, because requests can run at the same time.
- `model-checking` stores only the two door states, so the checker can visit every reachable state.
- `http-api`, `model-checking` and `property-codec` commit `package.lock`, so dependencies are pinned by content.

## How to run the pocs and the tests

Blood runs on macOS 15 or newer (arm64) and Linux (x86-64-v3 or arm64). Install it once:

```bash
curl -fsSL https://blood-lang.org/install.sh | sh
```

Build, test and run any poc:

```bash
./pocs/json-derive/build.sh
./pocs/json-derive/run.sh
```

`cli-command` accepts arguments:

```bash
./pocs/cli-command/run.sh -n 1 red blue red
```

`http-api` runs until Ctrl-C.

Run only the tests of a poc:

```bash
cd pocs/json-derive
~/.blood/bin/blood test
```

Blood is early pre-alpha, and its cryptography and TLS are unaudited.
