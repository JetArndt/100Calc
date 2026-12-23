import fs from 'node:fs';

const NUMBER = /^[+-]?(\d+\.?\d*|\.\d+)$/;

function parse(text) {
  if (!NUMBER.test(text)) return null;
  const value = Number(text);
  return Number.isFinite(value) ? value : null;
}

function apply(a, op, b) {
  switch (op) {
    case '+':
      return a + b;
    case '-':
      return a - b;
    case '*':
      return a * b;
    case '/':
      return b === 0 ? null : a / b;
    case '^':
      if (a < 0 && !Number.isInteger(b)) return null;
      const value = Math.pow(a, b);
      return Number.isFinite(value) ? value : null;
    default:
      return null;
  }
}

function main() {
  const parts = fs.readFileSync(0, 'utf8').trim().split(/\s+/);
  if (parts.length !== 3) {
    console.log('ERR');
    return;
  }
  const [a, b] = [parse(parts[0]), parse(parts[2])];
  if (a === null || b === null) {
    console.log('ERR');
    return;
  }
  const result = apply(a, parts[1], b);
  console.log(result === null || !Number.isFinite(result) ? 'ERR' : result);
}

main();
