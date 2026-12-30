<p align="center"><img src="../../assets/blood.svg" alt="Blood" width="320"></p>

# job-queue

A background job queue in SQLite. A job is a shell command. Failed jobs are tried again, each time after a longer wait, and jobs that never work are kept apart as dead.

## How it works

1. `add` stores the command in `data/jobs.db` as `waiting`.
2. `work` claims up to 4 due jobs in one transaction and gives each one a lease, which is a deadline for the answer.
3. The commands run in parallel, and each one is stopped when it takes too long.
4. Exit code 0 marks the job as `done`. Anything else puts it back with a wait of 1 second, then 2, 4, 8, up to 1 hour.
5. After its last attempt a job is `dead`. `retry` gives it a new set of attempts.

## Architecture

![Architecture](assets/architecture.svg)

## Features

- Survives restarts: jobs live in SQLite, not in memory.
- Dead workers: when a worker disappears, its lease ends and another worker takes the job.
- Late answers are ignored: a worker that lost its lease cannot overwrite the new result.
- Poison jobs stop: a job that kills its worker every time ends up dead instead of looping.

## Stack

- Blood 0.0.26: pinned in `package.blood`, because the language has no backward compatibility before 1.0.
- `sql` and `sql.sqlite`: Blood's own SQL interface and SQLite engine, so no C library is needed.
- Bash: the scripts.

## Commands

| Command | What it does |
|---|---|
| `add COMMAND [ATTEMPTS]` | Queues a shell command, tried 5 times unless told otherwise |
| `work [TIMEOUT_MS]` | Runs until every job is done or dead, 30000 ms per command by default |
| `list` | Prints every job with its status, attempts and last error |
| `retry ID` | Queues a dead job again |

Exit codes: 0 when it worked, 1 when it failed, 2 when the command was typed wrong.

## Data structures and design decisions

- `Status` is an enum in the code and text in the table, and an unknown text is an error, not a default.
- The clock, the runner and the report are services, so tests use a fake clock and fake commands. Waits of hours take milliseconds.
- A result is saved only when the job is still `running` with the same attempt number. That one rule is what ignores late answers.
- `retry_delay` has `requires` and `ensures`, so a wait outside 1 second to 1 hour stops the program.

## Output of a real run

```text
$ ./scripts/cli.sh add 'echo hi'
job 1 queued
$ ./scripts/cli.sh add 'echo no route >&2; exit 4' 2
job 2 queued
$ ./scripts/cli.sh add 'sleep 9' 1
job 3 queued
$ ./scripts/cli.sh work 500
job 1 done on attempt 1: echo hi
job 2 failed attempt 1, next in 1000 ms: exit 4 no route
job 3 dead after 1 attempts: stopped after 500 ms
job 2 dead after 2 attempts: exit 4 no route
$ ./scripts/cli.sh list
1 done 1/5 echo hi
2 dead 2/2 echo no route >&2; exit 4 (exit 4 no route)
3 dead 1/1 sleep 9 (stopped after 500 ms)
$ ./scripts/cli.sh retry 2
job 2 queued again
```

## Tests

| Kind | File | What it proves |
|---|---|---|
| unit | [src/unit_tests.blood](src/unit_tests.blood) | The waits double up to one hour, and only exit code 0 is a success |
| property | [src/property_tests.blood](src/property_tests.blood) | Random jobs always end done or dead, with exactly the attempts they needed |
| integration | [src/integration_tests.blood](src/integration_tests.blood) | SQLite and real shell commands: two workers, dead workers, late answers and timeouts |

## Limits

- A job can run twice when a worker dies after the command and before the result is saved. Commands must be safe to repeat.
- `work` waits for the slowest of its 4 commands before it claims more.
- `work` runs in the foreground and ends when nothing is left.
- Jobs run any shell command with your permissions, so do not queue commands you do not trust.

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
| `./scripts/sql-console.sh` | Opens `data/jobs.db` in `sqlite3` |

```bash
./scripts/setup.sh
./scripts/build-all.sh
./scripts/test-all.sh
./scripts/cli.sh --help
```
