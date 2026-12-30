<p align="center"><img src="assets/logo.png" alt="Blood" width="320"></p>

# ffi-c

Counts the words of a text file with a small C library. The C code owns its memory, and the Blood types around it refuse programs that leak it, free it twice or use it after it is freed.

## How it works

1. `c/words.c` is a hash table in C. It gives out two pointers, a word table and a sorted list, and each one must be freed once.
2. `src/c_words.blood` declares the C functions as an `extern service`. A `NULL` from C becomes `.None`.
3. `src/counter.blood` puts each pointer in a `linear` type, `Counter` and `Top`. Blood refuses code that does not close them exactly once.
4. The list points into the memory of the table, so `Top` holds a `view` of its `Counter`. The table cannot be closed or changed while a list is open.
5. C error codes become the `WordsError` failure, so no caller can ignore them by accident.

## Architecture

![Architecture](assets/architecture.svg)

## Features

- No leaks: a forgotten `close` does not compile.
- No use after free: a closed `Counter` cannot be read, and a `Top` cannot outlive its `Counter`.
- No made up pointers: only `counter.blood` can build a `Counter`.
- Running out of memory in C is a normal error in Blood, and what was already counted stays.
- No `std.Unsafe` in the Blood code. Text goes to C as a borrowed slice and comes back as a copy.

## Stack

- Blood 0.0.26: pinned in `package.blood`, because the language has no backward compatibility before 1.0.
- C11: the library, built by Blood with `-Wall -Wextra -Werror`.
- No packages and no external C library.
- Bash: the scripts.

## Commands

| Command | What it does |
|---|---|
| `FILE` | Prints the 10 most used words of the file |
| `FILE HOW_MANY` | Prints that many words |

Exit codes: 0 when it worked, 1 when it failed, 2 when the command was typed wrong.

## Data structures and design decisions

- The C table is an array of linked lists that doubles when it has more words than slots. When it cannot grow, it keeps working and gets slower.
- `Counter` has a `changes` number that nobody reads. Blood checks what a function changes in Blood memory, and it cannot see changes made inside C. Without this field it accepted a program that added words while a list was open.
- The C library counts its live blocks per thread and can be told to fail at a chosen allocation. The tests use both to prove that nothing leaks.

## Output of a real run

```text
$ ./scripts/cli.sh ../kv-wal/README.md 5
729 words, 256 different, 516 C blocks in use
51 the
24 a
21 and
21 scripts
17 sh
0 C blocks in use after closing
```

## Tests

| Kind | File | What it proves |
|---|---|---|
| unit | [src/unit_tests.blood](src/unit_tests.blood) | Counting, order, ties, and that an empty word is refused |
| property | [src/property_tests.blood](src/property_tests.blood) | The C table agrees with a Blood `Map` on random words |
| memory | [src/memory_tests.blood](src/memory_tests.blood) | 0 C blocks left after closing, also when C runs out of memory at each allocation. Runs with AddressSanitizer |
| compile | [src/refused](src/refused) | 6 wrong programs that the compiler must refuse, each for the expected reason |

## Limits

- Blood checks the Blood side. A bug inside `words.c` can still break memory, which is why the memory tests use AddressSanitizer.
- The whole file is read into memory.
- The hash has no secret seed, so a file made on purpose can make counting slow.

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
| `./scripts/memory-test.sh` | Runs only the memory tests, with AddressSanitizer |
| `./scripts/compile-test.sh` | Checks that the 6 wrong programs do not compile |

```bash
./scripts/setup.sh
./scripts/build-all.sh
./scripts/test-all.sh
./scripts/cli.sh README.md 5
```
