<p align="center">
  <img src="Icon/100calc-icon.png" width="260" alt="100Calc logo">
</p>

# 100Calc

100 Calc is an experimental calculator application built using 100 different programming languages.

A small native Windows calculator whose arithmetic core is written **100 times — once in each of 100 languages — with every language given exactly the same share.**

![100Calc desktop app](docs/screenshot-calculator.png)

`100calc.exe` is a ~80 KB Win32 program drawn with GDI in exactly three colours: `#111111`, `#f0f0f0` and `#ff8c32`. No browser, no Electron, no framework, no `npm install`, no build system beyond one `gcc` command.

## Run it

Requirements: Windows 10/11 and Node.js 22.6+ on `PATH` (Node is only used to execute the language cells).

- **Double-click `100calc.exe`** in the repo root, or
- run `npm start` to rebuild the exe with gcc and launch it.

```
npm start            # build 100calc.exe and launch it
npm run build        # just rebuild 100calc.exe (needs a MinGW-w64 gcc)
npm run balance      # prove the 100-way equality (logical-line table)
npm run verify       # run every cell whose toolchain is installed
npm test             # balance check + verify
```

## Using it

- **Keyboard:** digits, `.`, `+ - * /` (and `^` for powers), `Enter` or `=` to evaluate, `Backspace`, `Esc`/`Delete`/`C` to clear, `%`, `N` for ±, `Ctrl+C` copies the display, `F2` opens the language list.
- **Mouse:** click keys, click the display to copy it, use the wheel to scroll lists.
- **Auto engine:** each calculation is handed to a **random** runnable language (never the same one twice in a row while at least two are live); the display shows `via <language>` on the right and the last four calculations keep the attribution.
- **Engines (F2 / LANGUAGES):** all 100 cells are listed. Filled orange square = runnable on this machine, outline = dormant. Click any row to read its source; for a live engine press `Enter` or click `USE` to make it compute every calculation. Click `AUTO` to go back to random selection. Left/Right scrolls long source lines; Esc goes back.
- **About:** click `ABOUT` for the project summary, the *Welcome to 100Calc* heading, the *Hello, world!* greeting spoken by INTERCAL and Malbolge, the tagline from Dhall and the *Goodbye* from Chef.
- **Errors are language cells too:** `7 / 0` shows *Cannot divide by zero* produced live by the Brainfuck cell; `-4 ^ 0.5` shows *Overflow* from Befunge; *Ready*, *Cleared*, *Copied*, the wordmark, the tagline and the panel headings all come from message cells.

| Calculator | Language panel | Source viewer |
|---|---|---|
| ![Calculator](docs/screenshot-calculator.png) | ![Languages](docs/screenshot-languages.png) | ![Source](docs/screenshot-source.png) |

## How "equal" works

The calculator's code is split into two layers:

| Layer | Lines | Share of the 100-way split |
|---|---|---|
| **Polyglot core** — 100 cells, one per language | 100 × 40 = **4,000 logical lines** | **1.00% each** |
| Harness — native Win32 shell, bridge, build/verify/balance scripts | see `npm run balance` | counted separately, not one of the 100 |

Every one of the **84 arithmetic engine cells** is measured by `scripts/balance.mjs` and must contain **exactly 40 logical lines** — blank lines and pure-comment lines are free, everything else counts. Every one of the **16 message cells** is a complete program in an esoteric/novelty language whose natural length is a few lines; those are credited at the same 40-line cell size. So each of the 100 languages owns exactly `40 / 4000 = 1.00%` of the core. No language can drift up or down: `npm run balance:check` (part of `npm test`) fails if any measured cell is not exactly 40.

```
$ npm run balance
 #    Language           Kind     File                        Meas.  Lines   Share  Notes
 001  C                  engine   001_c.c                        40     40   1.00%
 ...
 003  Rust               engine   003_rust.rs                    40     40   1.00%
 ...
 048  Pascal             engine   048_pascal.pas                 40     40   1.00%
 ...
 085  Chef               message  085_chef.chef                  15     40   1.00%  esoteric: credited at cell size; says "Goodbye"
 ...
 100  Solidity           engine   100_solidity.sol               40     40   1.00%

Polyglot core : 100 cells × 40 logical lines = 4000 lines
Share per cell: 1.00% min / 1.00% max  (perfectly equal = 1.00%)
Measured cells: 84/84 at exactly 40 logical lines
Esoteric cells: 16 credited at cell size (non-linear source formats: esolangs, Dhall)
✓ Balance holds: every one of the 100 languages owns exactly 1.00% of the polyglot core.
```

The full table is in [`docs/BALANCE.md`](docs/BALANCE.md).

## The cells

### 84 arithmetic engines

Each engine is a complete implementation of the same contract (full spec in [`docs/CONTRACT.md`](docs/CONTRACT.md)):

- **input:** `a op b` — decimal operands (optional sign, optional fraction), operator one of `+ - * / ^`.
- **output:** the double-precision result, or `ERR` for malformed input, unknown operator, division by zero, or non-real/non-finite results (`-4 ^ 0.5`, overflow). Never `nan`/`inf`.
- **form:** most cells are standalone CLI programs that read the line from stdin and print the result (that is what `npm run verify` drives). Languages that need a project/build system, an FFI, or are proof assistants (Elm, PureScript, Mercury, Coq, Agda, Solidity, x86/ARM assembly, Modula-2, PL/I, Carbon, AssemblyScript, …) are **library-form cells**: pure functions/modules with the same parsing, operator, and finiteness rules, each with a note in the registry describing its entry point.
- **size:** exactly 40 logical lines, standard library only, written the way that language is normally written.

16 vectors (`test/vectors.json`) exercise signs, decimals, powers, division, malformed input and domain errors.

### 16 message cells

The esoteric languages print phrases that the desktop shell displays verbatim:

| # | Language | Prints | Where it appears |
|---|---|---|---|
| 76 | Brainfuck | `Cannot divide by zero` | division-by-zero error |
| 77 | Befunge-93 | `Overflow` | overflow / non-real result error |
| 78 | INTERCAL | `Hello, world!` | greeting in the About panel |
| 79 | Malbolge | `Hello, world!` | greeting in the About panel |
| 80 | Whitespace | `Invalid input` | malformed-input error |
| 81 | Piet | `Error` | generic error |
| 82 | Shakespeare | `Ready` | default status line |
| 83 | LOLCODE | `Cleared` | status after AC |
| 84 | Ook! | `Copied` | status after copying the display |
| 85 | Chef | `Goodbye` | footer of the About panel |
| 86 | ArnoldC | `Keyboard ready` | hint under the keypad |
| 87 | Rockstar | `Welcome to 100Calc` | heading of the About panel |
| 88 | GolfScript | `Made in 100 languages` | heading of the language list |
| 89 | Unlambda | `Press AC to clear` | hint under the keypad while an error is showing |
| 90 | 05AB1E | `100Calc` | window/header wordmark |
| 97 | Dhall | `Math, in 100 tongues` | tagline under the keypad / in About |

If a message cell's runtime is missing, the bridge falls back to the expected phrase from the registry (so the UI never breaks); when it is live (the four built-in interpreters), the phrase is actually produced by running the cell, and a mismatch is reported as a failure by `npm run verify`.

## What is live on the dev machine

`npm run verify` compiles and runs every cell it can find; the rest are reported dormant.

- **19 / 84 engines live and passing all 16 vectors:** C, C++, Rust, Zig, Go, Java, C#, JavaScript, TypeScript, PHP, Ruby, Python, Lua, Perl, PowerShell, Bash, Fortran, Awk, jq.
- **4 / 16 message cells live and passing:** Brainfuck, Befunge, Whitespace, Ook! (executed by tiny built-in interpreters in `scripts/lib/esolangs.mjs`; the Piet bitmap was verified separately against the same output).

That is 23 / 100 cells runnable here. The other 65 engines and 12 message cells are **authored** — complete files written to the contract at exactly 40 logical lines, but their toolchains (Swift, Kotlin, D, Nim, Odin, V, Crystal, Objective-C, R, Dart, Fish, Tcl, Groovy, Elixir, Haskell, OCaml, F#, Clojure, Common Lisp, Scheme, Racket, Erlang, Elm, Gleam, PureScript, Reason, Standard ML, Mercury, Unison, COBOL, Pascal, Ada, BASIC, assembly, ALGOL 68, Smalltalk, Prolog, Modula-2, PL/I, Forth, APL, J, Janet, Red, Rebol, Pony, Roc, Vala, Harbour, Factor, Io, P, Chapel, Ballerina, MoonScript, Haxe, Gosu, INTERCAL, Malbolge, Piet, Shakespeare, LOLCODE, Chef, ArnoldC, Rockstar, GolfScript, Unlambda, 05AB1E, Idris, Agda, Lean, Coq, AssemblyScript, Carbon, Solidity) are not installed here, so they are marked dormant in the app and shown as such in the Languages panel.

**Read this before trusting a dormant cell:** files for languages without a compiler on this machine were written carefully for current stable versions but most have not been compiled here. The runtime adapters for those toolchains in `scripts/lib/runtimes.mjs` are best-effort and likewise untested. The 19 live engines and 4 live message cells are the ones actually exercised by `npm run verify` on this machine. (Five of the dormant cells were checked out-of-band with temporary toolchains that were removed afterwards: Agda 2.9, Lean 4.15 and Coq 8.20 typechecked/evaluated their cells, AssemblyScript 0.27 compiled to Wasm and ran, and Solidity 0.8.24 compiled and ran the contract; they still show as dormant in the app because no runner is installed for them.)

### Portable toolchains

`scripts/lib/runtimes.mjs` searches `PATH` and also these folders, if they exist, so toolchains can be dropped in without touching system settings:

- `%LOCALAPPDATA%\100calc-toolchains\` (subfolders and their `bin` folders are added)
- `%USERPROFILE%\.100calc\toolchains\`
- the folder named by `CALC_TOOLCHAINS`
- Git for Windows' `usr\bin` (for `perl`, `gawk`), which is normally not on `PATH`

Install any missing compiler or interpreter (or unpack a portable build into the folder above) and rerun `npm run verify`; the app will pick it up on next launch and those cells turn live. Rust on Windows works either with a normal MSVC setup or, as on the dev machine, with the `x86_64-pc-windows-gnu` target plus a MinGW `gcc` as linker.

## Repository layout

```
100calc.exe                  prebuilt native desktop app (Windows x64) with the app icon embedded
Icon/100calc-icon.png        application logo, also used as the exe/window icon and README logo
desktop/100calc.c            Win32/GDI shell: flat 3-colour UI, keypad, panels, random engine pick
desktop/100calc.ico          multi-size Windows icon (16-256 px) made from Icon/100calc-icon.png
desktop/100calc.rc           icon resource script compiled into 100calc.exe by windres
desktop/registry.gen.h       generated table of the 100 cells (from engines/registry.mjs)
engines/registry.mjs         single source of truth: id, name, file, kind, runtime, phrase, comments
engines/NNN_slug.ext         100 cells (84 engines + 16 message cells)
scripts/engine-bridge.mjs    CLI bridge the app calls: state | messages | calc <engine> <a> <op> <b>
scripts/lib/runtimes.mjs     toolchain detection, compilation cache, execution
scripts/lib/runner.mjs       runs a cell (toolchain or built-in esolang interpreter)
scripts/lib/esolangs.mjs     small interpreters for Brainfuck, Ook!, Whitespace, Befunge-93
scripts/build.mjs            generates the header and compiles desktop/100calc.c with gcc
scripts/balance.mjs          logical-line counter and equality check
scripts/verify.mjs           16-vector conformance run + message-cell checks
scripts/gen-registry.mjs     registry.mjs -> desktop/registry.gen.h
test/vectors.json            the 16 test vectors
docs/CONTRACT.md             cell contract and counting rules
docs/BALANCE.md              full 100-row balance table (generated by npm run balance)
docs/VERIFY.md               verify report from the dev machine
docs/screenshot-*.png        screenshots of the app
```

### How a key press travels

1. `desktop/100calc.c` updates the display state and starts a worker thread.
2. The worker runs `node scripts/engine-bridge.mjs calc <slug> <a> <op> <b>` hidden (`CREATE_NO_WINDOW`), reading the one-line tab-separated answer from a temp file.
3. The bridge picks the cell file, runs it through `scripts/lib/runner.mjs` (compile-once cache for compiled languages in `.cache/cells/`), normalises the number to 12 significant digits, or maps `ERR`/non-finite to the matching message phrase.
4. The worker posts the result back to the window; the UI thread updates the display, attribution, history or error status.

The bridge is also the only thing shared with the dev tooling (`npm run verify` uses the same runner), so the app and the tests run cells the same way.

### Rebuilding the exe

```
npm run build
```

This regenerates `desktop/registry.gen.h`, finds `gcc` and `windres` on `PATH` or in the portable toolchain folders, compiles the icon resource (`desktop/100calc.rc` + `desktop/100calc.ico`), and builds a static `100calc.exe` (`-O2 -mwindows -static -s -lgdi32 -luser32 -ldwmapi`). The build itself needs no Node packages. If you replace `Icon/100calc-icon.png`, regenerate the icon with a quick sharp + png-to-ico conversion into `desktop/100calc.ico` (multi-size 16/24/32/48/64/128/256 px) before building.

## Honest notes

- **The shell is harness code.** The native shell (`desktop/100calc.c`, Win32 C), the Node bridge, the build/verify/balance scripts and the esolang interpreters are not part of the 100-way split; they are reported separately by `npm run balance`.
- **Not every engine is a stdin/stdout CLI.** Around twenty of the 84 engine cells are library-form functions (see the cell's note in the Language panel); the other sixty-odd read `a op b` from stdin like the contract describes. All 84 are measured at exactly 40 logical lines.
- **Line count is the equality metric.** 40 logical lines of COBOL and 40 logical lines of APL are not equal effort; the point is that no language dominates the codebase by size, and each owns exactly 1.00% of the cells' source.
- **The C# cell** targets the old .NET Framework `csc.exe` (C# 5) because that is what exists on the dev machine; it also compiles under `mcs`.
- **The Bash cell** does its decimal math with `awk`, since bash has no floating point.
- **The Piet cell** is a real 539×1 pixel PNG program; the app shows a description for it rather than decoding the image, and no built-in Piet interpreter is shipped, so it is listed as authored/dormant.
- **Function keys** (`F2`, etc.) and fonts (`Segoe UI`, `Consolas`, `Georgia`) are Windows defaults; the UI palette itself is only the three colours above.
- **Compiled cells can be rebuilt safely.** Each compiled engine is built in a private temp folder and swapped into `.cache/cells/<slug>/`, and a failed run triggers one clean rebuild, so the app and `npm run verify` can run at the same time.

## Why?

I'm bored.

## Contributing

Contributions are welcome, provided they do not make the architecture any more sensible.

## License

Licensed under the [GNU v2](LICENSE).
