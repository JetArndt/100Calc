// The single source of truth for the 100 polyglot cells.
//
// Every entry is one cell: one language, one file, 40 logical lines.
//   kind: 'engine'  -> arithmetic engine (stdin: "a op b", stdout: number | ERR)
//   kind: 'message' -> message cell  (stdout: one UI phrase, see `message`)
//
// `runtime` keys are resolved by server/runtimes.mjs (null = authored cell,
// no standalone CLI runner is configured for it).
// `comments` drives scripts/balance.mjs, which counts logical lines.
// `esoteric` marks cells whose source format makes line counts meaningless
// (a whole Malbolge program is one line); they are credited at the cell size
// of 40 lines so that all 100 cells keep an equal 1.00% share.

export const TARGET_LINES = 40;

const C = { line: ['//'], block: [['/*', '*/']] };
const HASH = { line: ['#'], block: [] };
const DASH = { line: ['--'], block: [['{-', '-}']] };
const SEMI = { line: [';'], block: [] };
const ML = { line: [], block: [['(*', '*)']] };
const NONE = { line: [], block: [] };

export const ENGINES = [
  // ── 1–25: systems & general-purpose ────────────────────────────────────────
  { id: 1,  name: 'C',            slug: 'c',            file: '001_c.c',            kind: 'engine', runtime: 'c',          comments: C },
  { id: 2,  name: 'C++',          slug: 'cpp',          file: '002_cpp.cpp',        kind: 'engine', runtime: 'cpp',        comments: C },
  { id: 3,  name: 'Rust',         slug: 'rust',         file: '003_rust.rs',        kind: 'engine', runtime: 'rust',       comments: C },
  { id: 4,  name: 'Zig',          slug: 'zig',          file: '004_zig.zig',        kind: 'engine', runtime: 'zig',        comments: { line: ['//'], block: [] } },
  { id: 5,  name: 'Go',           slug: 'go',           file: '005_go.go',          kind: 'engine', runtime: 'go',         comments: C },
  { id: 6,  name: 'Java',         slug: 'java',         file: '006_java.java',      kind: 'engine', runtime: 'java',       comments: C },
  { id: 7,  name: 'C#',           slug: 'csharp',       file: '007_csharp.cs',      kind: 'engine', runtime: 'csharp',     comments: C },
  { id: 8,  name: 'Swift',        slug: 'swift',        file: '008_swift.swift',    kind: 'engine', runtime: 'swift',      comments: C },
  { id: 9,  name: 'Kotlin',       slug: 'kotlin',       file: '009_kotlin.kt',      kind: 'engine', runtime: 'kotlin',     comments: C },
  { id: 10, name: 'D',            slug: 'd',            file: '010_d.d',            kind: 'engine', runtime: 'd',          comments: { line: ['//'], block: [['/*', '*/'], ['/+', '+/']] } },
  { id: 11, name: 'Nim',          slug: 'nim',          file: '011_nim.nim',        kind: 'engine', runtime: 'nim',        comments: HASH },
  { id: 12, name: 'Odin',         slug: 'odin',         file: '012_odin.odin',      kind: 'engine', runtime: 'odin',       comments: C },
  { id: 13, name: 'V',            slug: 'v',            file: '013_v.v',            kind: 'engine', runtime: 'v',          comments: C },
  { id: 14, name: 'Crystal',      slug: 'crystal',      file: '014_crystal.cr',     kind: 'engine', runtime: 'crystal',    comments: HASH },
  { id: 15, name: 'Objective-C',  slug: 'objc',         file: '015_objc.m',         kind: 'engine', runtime: 'objc',       comments: C },
  { id: 16, name: 'JavaScript',   slug: 'javascript',   file: '016_javascript.js',  kind: 'engine', runtime: 'node',       comments: C },
  { id: 17, name: 'TypeScript',   slug: 'typescript',   file: '017_typescript.ts',  kind: 'engine', runtime: 'node-ts',    comments: C },
  { id: 18, name: 'PHP',          slug: 'php',          file: '018_php.php',        kind: 'engine', runtime: 'php',        comments: { line: ['//', '#'], block: [['/*', '*/']] } },
  { id: 19, name: 'Ruby',         slug: 'ruby',         file: '019_ruby.rb',        kind: 'engine', runtime: 'ruby',       comments: HASH },
  { id: 20, name: 'Python',       slug: 'python',       file: '020_python.py',      kind: 'engine', runtime: 'python',     comments: HASH },
  { id: 21, name: 'Lua',          slug: 'lua',          file: '021_lua.lua',        kind: 'engine', runtime: 'lua',        comments: { line: ['--'], block: [['--[[', ']]']] } },
  { id: 22, name: 'Perl',         slug: 'perl',         file: '022_perl.pl',        kind: 'engine', runtime: 'perl',       comments: HASH },
  { id: 23, name: 'R',            slug: 'r',            file: '023_r.R',            kind: 'engine', runtime: 'rscript',    comments: HASH },
  { id: 24, name: 'Dart',         slug: 'dart',         file: '024_dart.dart',      kind: 'engine', runtime: 'dart',       comments: C },
  { id: 25, name: 'PowerShell',   slug: 'powershell',   file: '025_powershell.ps1', kind: 'engine', runtime: 'pwsh',       comments: { line: ['#'], block: [['<#', '#>']] } },

  // ── 26–50: scripting, functional, legacy ───────────────────────────────────
  { id: 26, name: 'Bash',         slug: 'bash',         file: '026_bash.sh',        kind: 'engine', runtime: 'bash',       comments: HASH },
  { id: 27, name: 'Fish',         slug: 'fish',         file: '027_fish.fish',      kind: 'engine', runtime: 'fish',       comments: HASH },
  { id: 28, name: 'Tcl',          slug: 'tcl',          file: '028_tcl.tcl',        kind: 'engine', runtime: 'tcl',        comments: HASH },
  { id: 29, name: 'Groovy',       slug: 'groovy',       file: '029_groovy.groovy',  kind: 'engine', runtime: 'groovy',     comments: C },
  { id: 30, name: 'Elixir',       slug: 'elixir',       file: '030_elixir.exs',     kind: 'engine', runtime: 'elixir',     comments: HASH },
  { id: 31, name: 'Haskell',      slug: 'haskell',      file: '031_haskell.hs',     kind: 'engine', runtime: 'haskell',    comments: DASH },
  { id: 32, name: 'OCaml',        slug: 'ocaml',        file: '032_ocaml.ml',       kind: 'engine', runtime: 'ocaml',      comments: ML },
  { id: 33, name: 'F#',           slug: 'fsharp',       file: '033_fsharp.fsx',     kind: 'engine', runtime: 'fsharp',     comments: { line: ['//'], block: [['(*', '*)']] } },
  { id: 34, name: 'Clojure',      slug: 'clojure',      file: '034_clojure.clj',    kind: 'engine', runtime: 'clojure',    comments: SEMI },
  { id: 35, name: 'Common Lisp',  slug: 'commonlisp',   file: '035_commonlisp.lisp', kind: 'engine', runtime: 'sbcl',      comments: { line: [';'], block: [['#|', '|#']] } },
  { id: 36, name: 'Scheme',       slug: 'scheme',       file: '036_scheme.scm',     kind: 'engine', runtime: 'guile',      comments: { line: [';'], block: [['#|', '|#']] } },
  { id: 37, name: 'Racket',       slug: 'racket',       file: '037_racket.rkt',     kind: 'engine', runtime: 'racket',     comments: { line: [';'], block: [['#|', '|#']] } },
  { id: 38, name: 'Erlang',       slug: 'erlang',       file: '038_erlang.escript', kind: 'engine', runtime: 'escript',    comments: { line: ['%'], block: [] } },
  { id: 39, name: 'Elm',          slug: 'elm',          file: '039_elm.elm',        kind: 'engine', runtime: null,         comments: DASH, note: 'Pure library cell: Elm targets the browser, there is no standalone CLI runtime.' },
  { id: 40, name: 'Gleam',        slug: 'gleam',        file: '040_gleam.gleam',    kind: 'engine', runtime: null,         comments: { line: ['//'], block: [] }, note: 'Library cell: a Gleam executable needs a project (gleam.toml), so no one-file runner is configured.' },
  { id: 41, name: 'PureScript',   slug: 'purescript',   file: '041_purescript.purs', kind: 'engine', runtime: null,        comments: DASH, note: 'Library cell: PureScript builds through Spago projects; no one-file runner is configured.' },
  { id: 42, name: 'Reason',       slug: 'reason',       file: '042_reason.res',     kind: 'engine', runtime: null,         comments: C, note: 'Library cell: Reason compiles through the ReScript/BuckleScript toolchain; no one-file runner is configured.' },
  { id: 43, name: 'Standard ML',  slug: 'sml',          file: '043_sml.sml',        kind: 'engine', runtime: null,         comments: ML, note: 'Library cell: run with Poly/ML or MLton; no portable one-file runner is configured.' },
  { id: 44, name: 'Mercury',      slug: 'mercury',      file: '044_mercury.m',      kind: 'engine', runtime: null,         comments: { line: ['%'], block: [['/*', '*/']] }, note: 'Library cell: Mercury needs mmake/mmc project builds; no one-file runner is configured.' },
  { id: 45, name: 'Unison',       slug: 'unison',       file: '045_unison.u',       kind: 'engine', runtime: null,         comments: DASH, note: 'Library cell: Unison runs inside UCM codebase manager; no standalone runner is configured.' },
  { id: 46, name: 'COBOL',        slug: 'cobol',        file: '046_cobol.cob',      kind: 'engine', runtime: 'cobol',      comments: { line: ['*>'], block: [] } },
  { id: 47, name: 'Fortran',      slug: 'fortran',      file: '047_fortran.f90',    kind: 'engine', runtime: 'fortran',    comments: { line: ['!'], block: [] } },
  { id: 48, name: 'Pascal',       slug: 'pascal',       file: '048_pascal.pas',     kind: 'engine', runtime: 'pascal',     comments: { line: ['//'], block: [['{', '}'], ['(*', '*)']] } },
  { id: 49, name: 'Ada',          slug: 'ada',          file: '049_ada.adb',        kind: 'engine', runtime: 'ada',        comments: { line: ['--'], block: [] } },
  { id: 50, name: 'BASIC',        slug: 'basic',        file: '050_basic.bas',      kind: 'engine', runtime: 'basic',      comments: { line: ["'"], block: [] } },

  // ── 51–75: assembly, array, logic, and other paradigms ─────────────────────
  { id: 51, name: 'Assembly (x86)', slug: 'x86asm',     file: '051_x86asm.asm',     kind: 'engine', runtime: null,         comments: { line: [';'], block: [] }, note: 'Library cell: x86-64 System V (NASM syntax) function calc_cell(a, op, b) using SSE2 registers and libm pow for ^. No runner is configured here.' },
  { id: 52, name: 'Assembly (ARM)', slug: 'armasm',     file: '052_armasm.s',       kind: 'engine', runtime: null,         comments: { line: ['//', '@'], block: [] }, note: 'Library cell: AArch64 (GNU as) function calc_cell(a, op, b) using FP/SIMD registers and libm pow for ^. No runner is configured here.' },
  { id: 53, name: 'ALGOL 68',     slug: 'algol68',      file: '053_algol68.a68',    kind: 'engine', runtime: 'algol68',    comments: { line: ['#'], block: [] } },
  { id: 54, name: 'Smalltalk',    slug: 'smalltalk',    file: '054_smalltalk.st',   kind: 'engine', runtime: 'smalltalk',  comments: { line: [], block: [['"', '"']] } },
  { id: 55, name: 'Prolog',       slug: 'prolog',       file: '055_prolog.pl',      kind: 'engine', runtime: 'prolog',     comments: { line: ['%'], block: [['/*', '*/']] } },
  { id: 56, name: 'Modula-2',     slug: 'modula2',      file: '056_modula2.mod',    kind: 'engine', runtime: null,         comments: ML, note: 'Library cell: ISO Modula-2 MODULE Calc with pure ParseNumber / Apply procedures (StrToReal, MathLib0); no runner is configured here.' },
  { id: 57, name: 'PL/I',         slug: 'pli',          file: '057_pli.pli',        kind: 'engine', runtime: null,         comments: { line: [], block: [['/*', '*/']] }, note: 'Library cell: PL/I procedure CALC(SA, OP, SB, RES) RETURNS(BIT(1)) with a hand-written decimal parser; no runner is configured here.' },
  { id: 58, name: 'Forth',        slug: 'forth',        file: '058_forth.fs',       kind: 'engine', runtime: 'forth',      comments: { line: ['\\'], block: [['(', ')']] } },
  { id: 59, name: 'APL',          slug: 'apl',          file: '059_apl.apl',        kind: 'engine', runtime: 'apl',        comments: { line: ['⍝'], block: [] } },
  { id: 60, name: 'J',            slug: 'j',            file: '060_j.ijs',          kind: 'engine', runtime: null,         comments: { line: ['NB.'], block: [] }, note: 'J 9.x jconsole script (reads stdin via file handle 3). No runner is configured here (Java also ships an unrelated jconsole).' },
  { id: 61, name: 'Janet',        slug: 'janet',        file: '061_janet.janet',    kind: 'engine', runtime: 'janet',      comments: HASH },
  { id: 62, name: 'Red',          slug: 'red',          file: '062_red.red',        kind: 'engine', runtime: 'red',        comments: SEMI },
  { id: 63, name: 'Rebol',        slug: 'rebol',        file: '063_rebol.reb',      kind: 'engine', runtime: 'rebol',      comments: SEMI },
  { id: 64, name: 'Pony',         slug: 'pony',         file: '064_pony.pony',      kind: 'engine', runtime: null,         comments: C, note: 'Library cell: Pony builds as a project with ponyc; no one-file runner is configured.' },
  { id: 65, name: 'Roc',          slug: 'roc',          file: '065_roc.roc',        kind: 'engine', runtime: null,         comments: HASH, note: 'Roc 0.0.x basic-cli app with a pure calc core (run: roc run 065_roc.roc; the platform is fetched by the Roc toolchain). No runner is configured here.' },
  { id: 66, name: 'Vala',         slug: 'vala',         file: '066_vala.vala',      kind: 'engine', runtime: 'vala',       comments: C },
  { id: 67, name: 'Harbour',      slug: 'harbour',      file: '067_harbour.prg',    kind: 'engine', runtime: 'harbour',    comments: C },
  { id: 68, name: 'Factor',       slug: 'factor',       file: '068_factor.factor',  kind: 'engine', runtime: null,         comments: { line: ['!'], block: [] }, note: 'Library cell: run inside the Factor listener (factor -run=calc); no one-file runner is configured (and "factor" on PATH is usually the coreutils prime-factor tool).' },
  { id: 69, name: 'Io',           slug: 'io',           file: '069_io.io',          kind: 'engine', runtime: 'io',         comments: C },
  { id: 70, name: 'P',            slug: 'p',            file: '070_p.p',            kind: 'engine', runtime: null,         comments: C, note: 'Library cell: P# programs are compiled as model-checking machines; no standalone runner is configured.' },
  { id: 71, name: 'Chapel',       slug: 'chapel',       file: '071_chapel.chpl',    kind: 'engine', runtime: 'chapel',     comments: C },
  { id: 72, name: 'Ballerina',    slug: 'ballerina',    file: '072_ballerina.bal',  kind: 'engine', runtime: 'ballerina',  comments: { line: ['//'], block: [] } },
  { id: 73, name: 'MoonScript',   slug: 'moonscript',   file: '073_moonscript.moon', kind: 'engine', runtime: 'moonscript', comments: { line: ['--'], block: [] } },
  { id: 74, name: 'Haxe',         slug: 'haxe',         file: '074_haxe.hx',        kind: 'engine', runtime: null,         comments: C, note: 'Library cell: Haxe compiles per target with a build class path; no one-file runner is configured.' },
  { id: 75, name: 'Gosu',         slug: 'gosu',         file: '075_gosu.gs',        kind: 'engine', runtime: null,         comments: C, note: 'Library cell: Gosu is a JVM language built through its own toolchain; no one-file runner is configured.' },

  // ── 76–90: esoteric & novelty languages (message cells) ────────────────────
  { id: 76, name: 'Brainfuck',    slug: 'brainfuck',    file: '076_brainfuck.bf',   kind: 'message', runtime: 'bf',         comments: NONE, count: 'bf', esoteric: 'Brainfuck has no line structure; the program is wrapped for display.', message: 'Cannot divide by zero', role: 'div0' },
  { id: 77, name: 'Befunge',      slug: 'befunge',      file: '077_befunge.bef',    kind: 'message', runtime: 'befunge',    comments: NONE, esoteric: 'A Befunge-93 playfield is a 2D grid; line count is layout, not size.', message: 'Overflow', role: 'overflow' },
  { id: 78, name: 'INTERCAL',     slug: 'intercal',     file: '078_intercal.i',     kind: 'message', runtime: null,         comments: NONE, esoteric: 'The complete C-INTERCAL program is a short fixed sequence of statements.', message: 'Hello, world!', role: 'hello' },
  { id: 79, name: 'Malbolge',     slug: 'malbolge',     file: '079_malbolge.mal',   kind: 'message', runtime: null,         comments: NONE, esoteric: 'A complete Malbolge program is a single line of 64 characters.', message: 'Hello, world!', role: 'hello' },
  { id: 80, name: 'Whitespace',   slug: 'whitespace',   file: '080_whitespace.ws',  kind: 'message', runtime: 'whitespace', comments: NONE, count: 'ws', esoteric: 'Whitespace source is only spaces, tabs and newlines; lines are instructions, not statements.', message: 'Invalid input', role: 'invalid' },
  { id: 81, name: 'Piet',         slug: 'piet',         file: '081_piet.png',       kind: 'message', runtime: null,         comments: NONE, count: 'image', esoteric: 'A Piet program is a bitmap, not text; it is credited at the cell size.', message: 'Error', role: 'error' },
  { id: 82, name: 'Shakespeare',  slug: 'shakespeare',  file: '082_shakespeare.spl', kind: 'message', runtime: null,        comments: NONE, esoteric: 'A Shakespeare program is a stage play; line count reflects dialogue, not logic.', message: 'Ready', role: 'ready' },
  { id: 83, name: 'LOLCODE',      slug: 'lolcode',      file: '083_lolcode.lol',    kind: 'message', runtime: null,         comments: HASH, esoteric: 'The complete LOLCODE program is three lines; line count is not comparable to an engine.', message: 'Cleared', role: 'cleared' },
  { id: 84, name: 'Ook!',         slug: 'ook',          file: '084_ook.ook',        kind: 'message', runtime: 'ook',        comments: NONE, count: 'ook', esoteric: 'Ook! is a token-for-token re-encoding of a wrapped Brainfuck program.', message: 'Copied', role: 'copied' },
  { id: 85, name: 'Chef',         slug: 'chef',         file: '085_chef.chef',      kind: 'message', runtime: null,         comments: NONE, esoteric: 'A Chef program is a recipe; line count reflects recipe layout.', message: 'Goodbye', role: 'goodbye' },
  { id: 86, name: 'ArnoldC',      slug: 'arnoldc',      file: '086_arnoldc.arnoldc', kind: 'message', runtime: null,        comments: NONE, esoteric: 'The complete ArnoldC program is three lines; line count is not comparable to an engine.', message: 'Keyboard ready', role: 'keyboard' },
  { id: 87, name: 'Rockstar',     slug: 'rockstar',     file: '087_rockstar.rock',  kind: 'message', runtime: null,         comments: NONE, esoteric: 'The complete Rockstar program is a single lyric line.', message: 'Welcome to 100Calc', role: 'welcome' },
  { id: 88, name: 'GolfScript',   slug: 'golfscript',   file: '088_golfscript.gs',  kind: 'message', runtime: null,         comments: HASH, esoteric: 'The complete GolfScript program is a single string literal.', message: 'Made in 100 languages', role: 'made' },
  { id: 89, name: 'Unlambda',     slug: 'unlambda',     file: '089_unlambda.unl',   kind: 'message', runtime: null,         comments: NONE, esoteric: 'Unlambda is a one-expression combinator calculus program; line count is formatting.', message: 'Press AC to clear', role: 'pressac' },
  { id: 90, name: '05AB1E',       slug: '05ab1e',       file: '090_05ab1e.abe',     kind: 'message', runtime: null,         comments: HASH, esoteric: 'The complete 05AB1E program is a single string literal.', message: '100Calc', role: 'brand' },

  // ── 91–100: dependently typed, modern, and query languages ─────────────────
  { id: 91, name: 'Idris',        slug: 'idris',        file: '091_idris.idr',      kind: 'engine', runtime: null,         comments: DASH, note: 'Library cell: run with idris2 --exec main; no runner is configured here.' },
  { id: 92, name: 'Agda',         slug: 'agda',         file: '092_agda.agda',      kind: 'engine', runtime: null,         comments: DASH, note: 'Library cell: a pure Calc module (typechecked with Agda 2.9). Agda needs the file name to match the module, so copy it to Calc.agda and evaluate calc "12 + 5" in the REPL.' },
  { id: 93, name: 'Lean',         slug: 'lean',         file: '093_lean.lean',      kind: 'engine', runtime: 'lean',       comments: { line: ['--'], block: [['/-', '-/']] } },
  { id: 94, name: 'Coq',          slug: 'coq',          file: '094_coq.v',          kind: 'engine', runtime: null,         comments: ML, note: 'Specification cell: a Gallina function with examples; Coq is a proof assistant and does not read stdin directly.' },
  { id: 95, name: 'AssemblyScript', slug: 'assemblyscript', file: '095_assemblyscript.ts', kind: 'engine', runtime: null,   comments: C, note: 'Library cell: compiles to WebAssembly with asc; no runner is configured here.' },
  { id: 96, name: 'Carbon',       slug: 'carbon',       file: '096_carbon.carbon',  kind: 'engine', runtime: null,         comments: C, note: 'Library cell: Carbon compiles with the Carbon toolchain (carbon run); no runner is configured here.' },
  { id: 97, name: 'Dhall',        slug: 'dhall',        file: '097_dhall.dhall',    kind: 'message', runtime: 'dhall',      comments: DASH, esoteric: 'Dhall is a single total expression, not a sequence of statements.', message: 'Math, in 100 tongues', role: 'tagline' },
  { id: 98, name: 'Awk',          slug: 'awk',          file: '098_awk.awk',        kind: 'engine', runtime: 'awk',        comments: HASH },
  { id: 99, name: 'jq',           slug: 'jq',           file: '099_jq.jq',          kind: 'engine', runtime: 'jq',         comments: HASH },
  { id: 100, name: 'Solidity',    slug: 'solidity',     file: '100_solidity.sol',   kind: 'engine', runtime: null,         comments: C, note: 'Library cell: a pure on-chain calculator contract; Solidity has no standalone CLI runtime.' }
];

export const BY_SLUG = new Map(ENGINES.map((e) => [e.slug, e]));
export const BY_ID = new Map(ENGINES.map((e) => [e.id, e]));

export function enginePath(engine, root) {
  return `${root}/engines/${engine.file}`;
}
