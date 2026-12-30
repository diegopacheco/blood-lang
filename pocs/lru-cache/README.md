<p align="center"><img src="../../assets/blood.svg" alt="Blood" width="320"></p>

# lru-cache

A cache in memory that many threads can share. When it is full it drops the key that was used least recently, and values expire after a set time.

## How it works

1. A `Map` finds the position of a key, and a linked list keeps the keys in order of use.
2. `get` moves the key to the front of the list. An expired value is removed and counts as a miss.
3. `put` adds the key at the front. When the cache is full, the last key of the list leaves first.
4. `Cache` puts one lock around it all, so threads see one change at a time.

## Architecture

![Architecture](assets/architecture.svg)

## Features

- Constant time: reading, writing and dropping a key do not get slower as the cache grows.
- Expiry: old values are never returned.
- Any types: keys and values are generic.
- Counts hits and misses, to know if the size is right.

## Stack

- Blood 0.0.26: pinned in `package.blood`, because the language has no backward compatibility before 1.0.
- `verify`: Blood's own checker, used only by the tests.
- Bash: the scripts.

## Commands

| Command | What it does |
|---|---|
| `tour` | Shows which key leaves a cache of 2, and how a value expires |
| `bench THREADS CAPACITY` | 200000 reads of 1000 keys, with 1 to 64 threads |

Exit codes: 0 when it worked, 1 when it failed, 2 when the command was typed wrong.

## Data structures and design decisions

- The list has no pointers. It uses positions in one `Vec`, so memory stays in one block and the borrow rules are simple.
- `Lru` gets the time as a number and knows nothing about threads. `Cache` adds the lock and the clock.
- `Cache` is a `linear` type, so the compiler refuses code that forgets to close it.
- Keys and values must be `Storable`, so nobody can cache a borrowed value that disappears later.
- Blood already has a `cache` package. This poc writes its own to show how one works.

## Output of a real run

```text
$ ./scripts/cli.sh tour
read ana: 1
cy came in, so bob left because it was read least recently: nothing
ana is still here: 1
cy is removed by hand: true
60 ms later ana expired: nothing
$ ./scripts/cli.sh bench 1 100
200000 reads from 1 threads, 13 percent found in the cache, 100 keys kept
22222222 reads per second
$ ./scripts/cli.sh bench 8 100
200000 reads from 8 threads, 13 percent found in the cache, 100 keys kept
2597402 reads per second
```

## Tests

| Kind | File | What it proves |
|---|---|---|
| unit | [src/unit_tests.blood](src/unit_tests.blood) | Which key leaves, and the exact moment a value expires |
| property | [src/property_tests.blood](src/property_tests.blood) | Random actions give the same values, in the same order, as a slow and obvious cache |
| concurrency | [src/concurrency_tests.blood](src/concurrency_tests.blood) | What 4 real threads see can always be explained by one order of calls, in 50 rounds |

## Limits

- One lock for everything: 8 threads are slower than 1, as the run above shows. Many threads need a cache split into parts.
- An expired value stays in memory until it is read or pushed out.
- Two threads that miss the same key both load it.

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
| `./scripts/concurrency-test.sh` | Runs only the concurrency tests |

```bash
./scripts/setup.sh
./scripts/build-all.sh
./scripts/test-all.sh
./scripts/cli.sh --help
```
