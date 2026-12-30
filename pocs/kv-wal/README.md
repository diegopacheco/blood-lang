<p align="center"><img src="../../assets/blood.svg" alt="Blood" width="320"></p>

# kv-wal

A key-value store that writes every change to a log on disk before it changes memory. After a crash it reads the log and rebuilds its data.

## How it works

1. `set` and `delete` turn the change into a record: size, checksum, then the change.
2. The record is added to the end of `data/kv.log` and synced to the disk.
3. Only then the value changes in memory and the command prints `saved`.
4. On start, the log is replayed. The first record that is cut or has a wrong checksum ends the replay, and the rest is removed from the file.
5. `compact` writes a new log with only the live values and swaps it with the old one in one step.

## Architecture

![Architecture](assets/architecture.svg)

## Features

- No lost writes: once a command says `saved`, a power cut cannot remove the value.
- Torn writes are found: a half written record fails its checksum and is dropped.
- Compaction: the log does not grow forever when the same key changes many times.
- `crash-test`: runs the store on a simulated disk and cuts the power at every disk operation.

## Stack

- Blood 0.0.26: pinned in `package.blood`, because the language has no backward compatibility before 1.0.
- No packages: files, checksums and the simulated disk come from the Blood standard library.
- Bash: the scripts.

## Commands

| Command | What it does |
|---|---|
| `set KEY VALUE` | Saves a value |
| `get KEY` | Prints a value, exit 1 when the key does not exist |
| `delete KEY` | Removes a key, exit 1 when it does not exist |
| `list` | Prints every key and value |
| `stats` | Prints the log size and what the last start recovered |
| `compact` | Rewrites the log with only the live values |
| `crash-test` | Cuts the power at every disk operation and counts lost writes |

Exit codes: 0 when it worked, 1 when it failed, 2 when the command was typed wrong.

## Data structures and design decisions

- `Store` is a `linear` type, so the compiler refuses code that forgets to close the file.
- The log is the only copy on disk. Memory holds a `Map` with the live values.
- After a failed write or sync the store refuses more writes, because nobody knows what reached the disk. Opening it again recovers.
- A file lock keeps two commands from writing at the same time.

## Output of a real run

```text
$ ./scripts/cli.sh set ana 1
saved ana
$ ./scripts/cli.sh set ana "two words"
saved ana
$ ./scripts/cli.sh list
ana = two words
$ ./scripts/cli.sh stats
keys: 1, log: 50 bytes
changes replayed: 2, torn bytes dropped: 0
$ ./scripts/cli.sh compact
log went from 50 to 29 bytes
$ ./scripts/cli.sh crash-test
power cut at 17 disk operations, 272 crashes in total
recovered: 272, lost a confirmed write: 0
```

## Tests

| Kind | File | What it proves |
|---|---|---|
| unit | [src/unit_tests.blood](src/unit_tests.blood) | Reopening, compaction, and that a write after a torn record is not lost behind it |
| property | [src/property_tests.blood](src/property_tests.blood) | A log cut at any byte gives back only whole changes, and a flipped bit is never read as another change |
| chaos | [src/chaos_tests.blood](src/chaos_tests.blood) | 272 crashes at 17 disk operations lose 0 confirmed writes, plus failed writes and a full disk |

## Limits

- All values must fit in memory, and one record can have at most 16 MiB.
- Every write waits for the disk, so writing many keys one by one is slow.
- Damage in the middle of the log drops every record after it.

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
| `./scripts/chaos-test.sh` | Runs only the chaos tests |

```bash
./scripts/setup.sh
./scripts/build-all.sh
./scripts/test-all.sh
./scripts/cli.sh --help
```
