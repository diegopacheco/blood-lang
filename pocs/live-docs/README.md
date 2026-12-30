<p align="center"><img src="assets/logo.png" alt="Blood" width="320"></p>

# live-docs

Turns a folder of Markdown files into a website, with Mermaid diagrams drawn as SVG. In watch mode it builds again after every save and the open pages reload.

## How it works

1. Every `.md` file of the folder becomes a page. Other files, such as images, are copied. Hidden files are skipped.
2. `md` turns the text into HTML. Raw HTML in the text is escaped.
3. `mermaid` draws each `mermaid` block as an SVG inside the page, so the browser needs no JavaScript for it.
4. Links to `.md` files become links to the pages.
5. Only files whose content changed are written. Pages of deleted files are removed.
6. `watch` waits for a change in the folder and starts the build again.
7. In watch mode each page loads `.live-docs.js` twice per second. When the number in it changes, the page reloads. No server is needed.

## Architecture

![Architecture](assets/architecture.svg)

## Features

- Flowcharts, sequence, state, class and pie diagrams, drawn at build time.
- A broken diagram shows its line and reason in the page, and the rest of the site is still built.
- A menu with every page, using the first heading as its title.
- Works from the disk: open `index.html` with no web server.
- Files in the site folder that live-docs did not make are not deleted.

## Stack

- Blood 0.0.26: pinned in `package.blood`, because the language has no backward compatibility before 1.0.
- `md`: Markdown to HTML.
- `mermaid`: Mermaid text to SVG.
- `watch`: tells when a file of the folder changes. It and the `walk` package under it are the only ones with permission to use the disk.
- Bash: the scripts.

## Commands

| Command | What it does |
|---|---|
| `build DOCS SITE` | Builds the site once |
| `watch DOCS SITE` | Builds the site, then again after every save, until Ctrl-C |

Exit codes: 0 when it worked, 1 when it failed, 2 when the command was typed wrong.

## Data structures and design decisions

- `package.blood` lists what each package may touch. `md` and `mermaid` get no permissions, so they cannot read the disk or the network.
- The watcher starts before the first build, so a save during that build is not lost.
- `.live-docs.txt` in the site lists the files that live-docs made. Only those can be removed, and paths with `..` are ignored.
- The site cannot be inside the docs folder, because each build would start another one.

## Output of a real run

```text
$ ./scripts/cli.sh build docs data/site
4 pages, 4 files written, 0 removed, 2 ms
$ ./scripts/cli.sh build docs data/site
4 pages, 0 files written, 0 removed, 0 ms
```

## Tests

| Kind | File | What it proves |
|---|---|---|
| unit | [src/unit_tests.blood](src/unit_tests.blood) | Diagrams, links, titles, and that a script inside Markdown never runs |
| integration | [src/integration_tests.blood](src/integration_tests.blood) | Whole folders in a memory disk, removed pages, files that must stay, and the real file watcher |
| watch | [scripts/watch-test.sh](scripts/watch-test.sh) | The real program sees a save, a new folder and a deleted page |

## Printscreens

The pages come from the [docs](docs) folder of this poc.

The start page. The menu is on the left, and the flowchart comes from a `mermaid` block:

![Start page](printscreens/home.png)

A table, a pie chart and a task list:

![Menu page](printscreens/menu.png)

A state diagram and a block of code that is not a diagram:

![Orders page](printscreens/orders.png)

A sequence diagram:

![Messages page](printscreens/messages.png)

A page that reloaded by itself after a save with a mistake in its diagram. The reason is in the red box and the text after it is still there:

![Broken diagram](printscreens/broken-diagram.png)

## Limits

- Every save builds all pages again in memory, because the menu shows the title of each one.
- Symbolic links are skipped.
- When `a.md` and `a.html` are in the same folder, the page wins and a warning is printed.
- An empty folder stays in the site after its last page is deleted.

## Scripts

All scripts live in `scripts/` and run from any directory.

| Script | What it does |
|---|---|
| `./scripts/setup.sh` | Checks the tools, downloads the packages and type checks the code |
| `./scripts/build-all.sh` | Builds the native binary in `bin/app` |
| `./scripts/cli.sh` | Runs the program with your arguments, and builds it first when it is missing |
| `./scripts/ui.sh` | Opens the site of the `docs` folder in the browser, and builds it first when it is missing |
| `./scripts/test-all.sh` | Runs every kind of test and stops at the first failure |
| `./scripts/unit-test.sh` | Runs only the unit tests |
| `./scripts/integration-test.sh` | Runs only the integration tests |
| `./scripts/watch-test.sh` | Starts the real program and changes files under it |

```bash
./scripts/setup.sh
./scripts/build-all.sh
./scripts/test-all.sh
./scripts/cli.sh watch docs data/site
./scripts/ui.sh
```
