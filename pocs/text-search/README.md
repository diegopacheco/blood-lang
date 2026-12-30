<p align="center"><img src="../../assets/blood.svg" alt="Blood" width="320"></p>

# text-search

Searches a folder of text files by words and prints the best matches first, with the line that matched.

## How it works

1. The folder and its subfolders are read. Hidden, binary and larger than 4 MiB files are skipped.
2. Each file is split into lower case words on many threads.
3. The index keeps, for each word, the files that have it and how many times.
4. Each file gets a score with BM25: rare words count more, repeated words count less each time, and long files count less.
5. The 10 best files are printed with the first line that has one of the words.

## Architecture

![Architecture](assets/architecture.svg)

## Features

- Best match first, not only a list of files that contain the word.
- Any of the words can match, and files with more of them come first.
- Upper case, lower case and punctuation do not matter. Accents do.
- Terminal control characters in files are escaped before printing.

## Stack

- Blood 0.0.26: pinned in `package.blood`, because the language has no backward compatibility before 1.0.
- No packages: files, threads and column storage come from the Blood standard library.
- Bash: the scripts.

## Commands

| Command | What it does |
|---|---|
| `FOLDER WORDS...` | Prints the 10 files that match best |
| `--help` | Prints how to use it |

Exit codes: 0 when it worked, 1 when it failed, 2 when the command was typed wrong.

## Data structures and design decisions

- The files of a word are stored with `@derive(std.SoA)`: one column for the file and one for the count.
- `par_map` counts the words of each file with no shared data. The results are joined in order, so the answer is the same on any number of threads.
- The words of the query are split by the same function as the files, so they always match.
- The index lives in memory and is built on every run. That keeps it always right, and there is no file to update.

## Output of a real run

```text
$ ./scripts/cli.sh src words index
7 files read in 0 ms, 0 skipped
1753 words, 294 different, indexed in 0 ms
6 files match, found in 1 us
1.60 src/unit_tests.blood:3: test "words ignore case and punctuation, and keep accents and numbers" {
1.56 src/index.blood:13: pub struct Index { documents: Vec<Document>, terms: Map<str, Posting.SoA>, total: u64 }
1.46 src/property_tests.blood:14: fn times(text: str, word: str) -> u32 { words(text).count { other => other == word }.to_u32() }
1.36 src/main.blood:3: const USAGE: str = "usage: cli.sh FOLDER WORDS...
0.37 src/words.blood:9: pub fn words(text: str) -> Vec<str> {
0.30 src/files.blood:42: let wanted = query_words(query)
```

## Tests

| Kind | File | What it proves |
|---|---|---|
| unit | [src/unit_tests.blood](src/unit_tests.blood) | Splitting words, rare words, short files, repeated and unknown words |
| property | [src/property_tests.blood](src/property_tests.blood) | Random folders give the same result as a slow search that reads everything again, and as one thread |
| integration | [src/integration_tests.blood](src/integration_tests.blood) | Subfolders are read, and hidden, binary and huge files are not |

## Limits

- The whole folder is read on every search, so very large folders are slow.
- Whole words only: `run` does not find `running`.
- All files must fit in memory.
- Files that cannot be read are counted as skipped, without the reason.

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

```bash
./scripts/setup.sh
./scripts/build-all.sh
./scripts/test-all.sh
./scripts/cli.sh --help
```
