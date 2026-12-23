import fs from 'node:fs';

const NUMBER: RegExp = /^[+-]?(\d+\.?\d*|\.\d+)$/;

function parse(text: string): number | null {
  if (!NUMBER.test(text)) return null;
  const value: number = Number(text);
  return Number.isFinite(value) ? value : null;
}

function apply(a: number, op: string, b: number): number | null {
  switch (op) {
    case '+':
      return a + b;
    case '-':
      return a - b;
    case '*':
      return a * b;
    case '/':
      return b === 0 ? null : a / b;
    case '^': {
      if (a < 0 && !Number.isInteger(b)) return null;
      return Math.pow(a, b);
    }
    default:
      return null;
  }
}

function main(): void {
  const parts: string[] = fs.readFileSync(0, 'utf8').trim().split(/\s+/);
  if (parts.length !== 3) {
    console.log('ERR');
    return;
  }
  const [a, b]: (number | null)[] = [parse(parts[0]), parse(parts[2])];
  if (a === null || b === null) {
    console.log('ERR');
    return;
  }
  const result: number | null = apply(a, parts[1], b);
  console.log(result === null || !Number.isFinite(result) ? 'ERR' : result);
}

main();
