 <p align="center">
  <img src="Icon/100calc-icon.png" width="220" alt="100Calc logo">
</p>

# 100Calc

100Calc is an experimental native Windows calculator built around an arithmetic core written in 100 different programming languages.

The application is a lightweight Win32 desktop program, with an approximately 80 KB executable. Electron or heavyweight framework required.

 <p align="left">
  <img src="docs/screenshot-calculator.png" width="220" alt="100Calc Calc">
</p>

## Features

- Basic arithmetic and scientific operations.
- 100 programming language cells.
- Automatic random language selection for calculations.
- Manually select individual runnable languages.
- Browse the source code of every language.
- Calculation history and keyboard support.
- Native Windows interface.

## Running 100Calc

**Requirements:** Windows 10/11 and Node.js 22.6+.

Double-click `100calc.exe` or run:

```bash
npm start
```

### Commands

| Command | Description |
|---|---|
| `npm start` | Build and launch |
| `npm run build` | Build the executable |
| `npm run balance` | Check the 100-way split |
| `npm run verify` | Test available languages |
| `npm test` | Run all checks |

Building requires MinGW-w64 GCC.

## The 100 languages

The arithmetic core consists of 100 language cells:

- **84 arithmetic engines** implement the same calculation contract.
- **16 message cells** produce messages displayed throughout the application.

Each language receives an equal 1% share of the core, measured using a 40-logical-line cell size.

That's 4,000 logical lines across 100 languages.

The balance checker enforces this split automatically.

See [BALANCE.md](docs/BALANCE.md) for the complete breakdown and [CONTRACT.md](docs/CONTRACT.md) for the arithmetic specification.

## Runtime status

Not all 100 languages are runnable on every machine. 100Calc detects available compilers and interpreters automatically.

On the development machine:

- **19 / 84** arithmetic engines are live.
- **4 / 16** message cells are live.
- **23 / 100** cells are runnable.

The remaining cells have been written but most have not been tested locally. Install their required toolchains to make more engines available.

See [VERIFY.md](docs/VERIFY.md) for verification details.

## Why?

I'm bored.

## Contributing

Contributions are welcome, provided they don't make the architecture any more sensible.

## License

Licensed under the [GNU General Public License v2.0](LICENSE).
