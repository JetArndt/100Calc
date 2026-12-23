# The cell contract

100Calc is built from **100 cells** — one per language, one file each, all the same size.
`engines/registry.mjs` lists every cell. This document is the spec each cell implements.

## The rule that makes them equal

Every cell must contain **exactly 40 logical lines**.

A *logical line* is a line that contains code. The counter in `scripts/balance.mjs` works it out like this:

1. Block comments (`/* … */`, `{- … -}`, `(* … *)`, `<!-- -->`, …) are removed first.
   (A block comment that sits on its own line therefore leaves nothing to count.)
2. Blank lines are ignored.
3. A line whose first non-space characters are a line-comment token (`//`, `#`, `--`, `;`, `%`,
   `NB.`, `⍀`, `*>` … as configured per language) is ignored.
4. Everything else is one logical line. Trailing comments on a code line are allowed but the
   line still counts once.

So: **write 40 lines of real code**; use blank lines and comments freely for readability.
Check yourself at any time:

```sh
node scripts/balance.mjs --check 3        # show cell #3 (Rust)
node scripts/balance.mjs --check           # check all 100 cells
```

A cell that is not at exactly 40 fails the balance check.

The **16 message cells** (the esoteric/novelty languages, ids 76–90 and Dhall) are complete programs
whose natural length is a handful of lines; line count is not comparable for them. They are credited
at the cell size of 40 lines and flagged `esoteric` in the registry. There is no line target for
them — they must simply be complete and authentic. That leaves 84 arithmetic cells that are actually
measured, every one of them at exactly 40 logical lines.

## Kind 1 — arithmetic engines (84 cells)

A standalone command-line program, standard library only.

### Input

One line on **stdin**:

```
<number> <operator> <number>
```

* Numbers: decimal literals, optionally signed and optionally fractional
  (`12`, `-3.5`, `.5`, `5.`, `+2`). No exponents, no thousands separators.
* Operator: one of `+  -  *  /  ^` — where `^` is exponentiation (`a` to the power `b`).
* Tokens are separated by spaces; splitting on whitespace is fine.

### Output

Exactly one line on **stdout**, then exit with status 0.

* On success: the numeric result, in any ordinary decimal or scientific notation, printed with
  normal double precision. Do **not** round to an integer. `17` or `17.0` are both fine; the
  runner parses the number and normalises it for display.
* On failure: the exact text `ERR`. Failure means any of:
  * wrong number of tokens / malformed number / unknown operator,
  * division by zero (`a / 0`),
  * a non-real or non-finite result: `-4 ^ 0.5`, overflow to infinity, `0/0`, `NaN`, etc.

**Never print `nan`, `inf`, `Infinity`, `NaN` or `-nan` — check for non-finite results and print `ERR`.**

### Test vectors (`test/vectors.json`)

| stdin | stdout (numeric within 1e-9 rel.) |
|---|---|
| `12 + 5` | `17` |
| `9 - 14` | `-5` |
| `6 * 7` | `42` |
| `15 / 4` | `3.75` |
| `-2.5 + 0.5` | `-2` |
| `0.1 + 0.2` | `0.3` (0.30000000000000004 is fine) |
| `3.5 * -2` | `-7` |
| `100 / 8` | `12.5` |
| `2 ^ 10` | `1024` |
| `9 ^ 0.5` | `3` |
| `8.25 - 8.25` | `0` |
| `.5 + .25` | `0.75` |
| `7 / 0` | `ERR` |
| `banana + 1` | `ERR` |
| `4 % 2` | `ERR` |
| `-4 ^ 0.5` | `ERR` |

### Recommended shape

Aim for the obvious three-step program, written the way a native speaker of the language would:

1. read the line and split it into three tokens (validate the number syntax — reject junk like `banana`,
   and in languages whose parser accepts hex/inf/nan, reject those first),
2. apply the operator (guard `/` by zero and guard the result for `NaN` / `±inf` / complex),
3. print the result or `ERR`.

Wrap parsing/conversion in the language's error mechanism where needed so bad input prints `ERR`
instead of crashing.

### Example (Python, 40 logical lines)

```python
import sys


def parse(text):
    body = text[1:] if text[:1] in "+-" else text
    if not body or body.count(".") > 1:
        return None
    for ch in body:
        if ch != "." and not ch.isdigit():
            return None
    if body == ".":
        return None
    return float(text)


def apply(a, op, b):
    if op == "+":
        return a + b
    if op == "-":
        return a - b
    if op == "*":
        return a * b
    if op == "/":
        return None if b == 0 else a / b
    if op == "^":
        if a < 0 and b != int(b):
            return None
        value = a ** b
        return value if isinstance(value, float) else float(value)
    return None


def main():
    parts = sys.stdin.readline().split()
    if len(parts) != 3:
        print("ERR")
        return
    a, b = parse(parts[0]), parse(parts[2])
    if a is None or b is None:
        print("ERR")
        return
    try:
        result = apply(a, parts[1], b)
    except (ZeroDivisionError, OverflowError, ValueError):
        result = None
    if result is None or result != result or result in (float("inf"), float("-inf")):
        print("ERR")
        return
    print(result)


main()
```

(The Python cell in `engines/020_python.py` follows this shape at exactly 40 lines.)

### Library cells

Cells whose language has no standalone CLI story (Elm, Gleam, PureScript, Reason, Standard ML,
Mercury, Unison, Pony, P, Haxe, Gosu, Idris, Agda, Coq, AssemblyScript, Carbon, Solidity, x86/ARM
assembly) are still 40-line **library-form** cells: implement the same three steps as a clean
function/module (plus a `main`/entry point if the language has one). Their registry `note` says how
they are meant to be built or run.

## Kind 2 — message cells (16 cells)

Esoteric languages cannot reasonably implement decimal arithmetic under a uniform stdin contract.
Instead each message cell is an authentic program in that language that prints **one phrase used
by the calculator's UI**, followed by a newline and nothing else.

| # | Language | Prints | Used by the app as |
|---|---|---|---|
| 76 | Brainfuck | `Cannot divide by zero` | error text on division by zero |
| 77 | Befunge | `Overflow` | error text on overflow / non-real results |
| 78 | INTERCAL | `Hello, world!` | greeting in About |
| 79 | Malbolge | `Hello, world!` | greeting in About |
| 80 | Whitespace | `Invalid input` | error text on malformed input |
| 81 | Piet | `Error` | generic error text |
| 82 | Shakespeare | `Ready` | status line at start-up |
| 83 | LOLCODE | `Cleared` | status line after AC |
| 84 | Ook! | `Copied` | toast after copying the display |
| 85 | Chef | `Goodbye` | About panel footer |
| 86 | ArnoldC | `Keyboard ready` | hint chip under the keypad |
| 87 | Rockstar | `Welcome to 100Calc` | About panel heading |
| 88 | GolfScript | `Made in 100 languages` | Engines panel heading |
| 89 | Unlambda | `Press AC to clear` | AC button tooltip |
| 90 | 05AB1E | `100Calc` | header wordmark |
| 97 | Dhall | `Math, in 100 tongues` | tagline under the wordmark |

The registry carries the same table (`kind: 'message'`, `message`, `role`).

* All sixteen carry `esoteric` in the registry (credited at cell size), but they must be complete
  programs for their language, not pseudocode. If a natural program comes out at 3 or 60 lines, that
  is fine — do not pad it.

## House rules for every file

* UTF-8, LF line endings, no BOM, no trailing whitespace, newline at end of file.
* Standard library only. No network, no files, no environment variables.
* Keep it idiomatic and readable; comments are welcome (they are free — they don't count).
* Do not edit `engines/registry.mjs` from a cell; if metadata looks wrong, mention it in your report.
* Total effort is the same for every cell: roughly 40 lines of thoughtful, idiomatic code.
