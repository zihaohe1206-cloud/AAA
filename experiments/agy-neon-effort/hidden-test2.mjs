// Hidden acceptance test for TASK2.md. Usage: node hidden-test2.mjs <path-to-sheet.mjs>
// Each case: [name, {cell: raw, ...}, {cell: expected, ...}]
import { pathToFileURL } from 'node:url';
import { resolve } from 'node:path';

const cases = [
  ['number raw', { A1: ' 42 ' }, { A1: 42 }],
  ['string raw', { A1: 'hello' }, { A1: 'hello' }],
  ['exp raw', { A1: '1e3' }, { A1: 1000 }],
  ['infinity is string', { A1: 'Infinity' }, { A1: 'Infinity' }],
  ['empty', { A1: '' }, { A1: 0, B7: 0 }],
  ['case-insensitive ref', { a1: '5', B1: '=a1*2' }, { A1: 5, b1: 10 }],
  ['get out of range', {}, { A100: '#REF', A0: '#REF' }],
  ['set out of range ignored', { A100: '5', A1: '=A100' }, { A1: '#REF' }],
  ['precedence', { A1: '=1+2*3' }, { A1: 7 }],
  ['left assoc minus', { A1: '=10-3-2' }, { A1: 5 }],
  ['left assoc div', { A1: '=64/4/2' }, { A1: 8 }],
  ['pow right assoc', { A1: '=2^3^2' }, { A1: 512 }],
  ['unary over pow', { A1: '=-2^2' }, { A1: 4 }],
  ['neg exponent', { A1: '=2^-1' }, { A1: 0.5 }],
  ['leading dot number', { A1: '= .5 * 4' }, { A1: 2 }],
  ['parens + spaces', { A1: '= ( 1 + 2 ) * 3 ' }, { A1: 9 }],
  ['comparison', { A1: '=1+1=2', A2: '=3<>3', A3: '=2<=1', A4: '=2>=2' }, { A1: 1, A2: 0, A3: 0, A4: 1 }],
  ['comparison non-assoc', { A1: '=1<2<3' }, { A1: '#PARSE' }],
  ['comparison low precedence', { A1: '=1+2>2*1' }, { A1: 1 }],
  ['empty ref is 0', { A1: '=B1+1' }, { A1: 1 }],
  ['string in arithmetic', { A1: 'x', A2: '=A1+1' }, { A2: '#VALUE' }],
  ['single ref string passthrough', { A1: 'x', A2: '=A1' }, { A2: 'x' }],
  ['string compare ci', { A1: 'Yes', A2: 'yes', A3: '=A1=A2', A4: '=A1<>A2' }, { A3: 1, A4: 0 }],
  ['string order compare', { A1: 'a', A2: 'b', A3: '=A1<A2' }, { A3: '#VALUE' }],
  ['string vs number', { A1: 'a', A2: '=A1=0' }, { A2: '#VALUE' }],
  ['sum range skips', { A1: '1', A2: 'txt', A4: '3', B1: '=SUM(A1:A4)' }, { B1: 4 }],
  ['sum reverse corners 2d', { A1: '1', B1: '2', A2: '3', B2: '4', C1: '=sum(B2:A1)' }, { C1: 10 }],
  ['sum mixed args', { A1: '2', B1: 'z', C1: '=SUM(A1, B1, 3*2, A2:A3)' }, { C1: 8 }],
  ['sum expr arg string', { A1: 'z', B1: '=SUM(A1+1)' }, { B1: '#VALUE' }],
  ['min max empty', { B1: '=MIN(A1:A3)', B2: '=MAX(A1:A3)', A5: 'q', B3: '=MAX(A5)' }, { B1: 0, B2: 0, B3: 0 }],
  ['min max', { A1: '4', A2: '-2', A3: '9', B1: '=MIN(A1:A3)', B2: '=MAX(A1:A3, 10)' }, { B1: -2, B2: 10 }],
  ['avg skips empty', { A1: '2', A3: '4', B1: '=AVG(A1:A3)' }, { B1: 3 }],
  ['avg nothing', { B1: '=AVG(A1:A3)' }, { B1: '#DIV/0' }],
  ['zero-arg sum', { A1: '=SUM()' }, { A1: '#PARSE' }],
  ['range outside function', { A1: '=A2:A3', B1: '=SUM(A2:A3+1)' }, { A1: '#PARSE', B1: '#PARSE' }],
  ['if lazy', { A1: '=IF(1, 5, 1/0)', A2: '=IF(0, 1/0, 6)' }, { A1: 5, A2: 6 }],
  ['if arg count', { A1: '=IF(1,2)' }, { A1: '#PARSE' }],
  ['if string cond', { A1: 's', A2: '=IF(A1,1,2)' }, { A2: '#VALUE' }],
  ['if nonzero cond', { A1: '=IF(-0.5, 7, 8)' }, { A1: 7 }],
  ['unknown function', { A1: '=FOO(1)' }, { A1: '#NAME' }],
  ['div zero', { A1: '=1/0', A2: '=A1+1' }, { A1: '#DIV/0', A2: '#DIV/0' }],
  ['bad ref token', { A1: '=AA1+1', A2: '=A100+1', A3: '=A0' }, { A1: '#PARSE', A2: '#REF', A3: '#REF' }],
  ['parse wins', { A1: '=A100+(' }, { A1: '#PARSE' }],
  ['first error left to right', { A1: '=1/0+A100', A2: '=A100+1/0', A3: '=1/0+FOO(1)', A4: '=FOO(1)+1/0' }, { A1: '#DIV/0', A2: '#REF', A3: '#DIV/0', A4: '#NAME' }],
  ['error inside range propagates', { A1: '1', A2: '=1/0', B1: '=SUM(A1:A3)' }, { B1: '#DIV/0' }],
  ['range bad row', { B1: '=SUM(A1:A100)' }, { B1: '#REF' }],
  ['self cycle', { A1: '=A1+1' }, { A1: '#CYCLE' }],
  ['two cycle + dependent', { A1: '=B1', B1: '=A1+1', C1: '=A1*2', D1: '=SUM(A1:B1)' }, { A1: '#CYCLE', B1: '#CYCLE', C1: '#CYCLE', D1: '#CYCLE' }],
  ['error before cycle', { A1: '=B1', B1: '=A1', C1: '=1/0+A1' }, { C1: '#DIV/0' }],
  ['if breaks cycle', { A1: '=IF(B1, A1, 5)', B1: '0' }, { A1: 5 }],
  ['if makes cycle', { A1: '=IF(B1, A1, 5)', B1: '1' }, { A1: '#CYCLE' }],
  ['latest set wins', [['A1', '1'], ['B1', '=A1*10'], ['A1', '2']], { B1: 20 }],
  ['clear cell', [['A1', '7'], ['B1', '=A1+1'], ['A1', '']], { A1: 0, B1: 1 }],
  ['cycle resolved later', [['A1', '=B1'], ['B1', '=A1'], ['B1', '3']], { A1: 3 }],
  ['empty formula', { A1: '=' }, { A1: '#PARSE' }],
  ['trailing garbage', { A1: '=1 2' }, { A1: '#PARSE' }],
];

const mod = await import(pathToFileURL(resolve(process.argv[2])).href);
let pass = 0; const fails = [];
for (const [name, sets, gets] of cases) {
  let ok = true; const got = {};
  try {
    const s = mod.createSheet();
    for (const [k, v] of Array.isArray(sets) ? sets : Object.entries(sets)) s.set(k, v);
    for (const [k, want] of Object.entries(gets)) { got[k] = s.get(k); if (!Object.is(got[k], want) && got[k] !== want) ok = false; }
  } catch (e) { ok = false; got.THROW = String(e && e.message); }
  if (ok) pass++; else fails.push({ name, want: gets, got });
}
console.log(JSON.stringify({ pass, total: cases.length, fails }));
