// Hidden acceptance test for TASK.md. Usage: node hidden-test.mjs <path-to-canon.mjs>
import { pathToFileURL } from 'node:url';
import { resolve } from 'node:path';

const cases = [
  ['https://www.Example.com/a/b/', 'example.com/a/b'],
  ['example.com', 'example.com'],
  ['http://example.com:80/x?b=2&a=1#frag', 'example.com/x?a=1&b=2'],
  ['https://example.com/x?utm_source=t&UTM_Medium=x&ref=hn&keep=1', 'example.com/x?keep=1'],
  ['https://m.example.com:443/', 'example.com'],
  ['https://example.com:8080/p', 'example.com:8080/p'],
  ['  https://example.com/p?si=abc  ', 'example.com/p'],
  ['https://arxiv.org/abs/2511.01234v3', 'arxiv:2511.01234'],
  ['https://arxiv.org/pdf/2511.01234.pdf', 'arxiv:2511.01234'],
  ['arxiv.org/html/2511.01234v1', 'arxiv:2511.01234'],
  ['https://www.arxiv.org/pdf/2511.01234v2', 'arxiv:2511.01234'],
  ['https://github.com/Owner/Repo', 'github:owner/repo'],
  ['https://github.com/Owner/Repo.git', 'github:owner/repo'],
  ['https://github.com/Owner/Repo/tree/main/src?utm_source=x', 'github:owner/repo'],
  ['https://github.com/Owner/Repo/releases/tag/V1.2.0', 'github:owner/repo@V1.2.0'],
  ['https://github.com/Owner', 'github.com/Owner'],
  ['https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=42s', 'youtube:dQw4w9WgXcQ'],
  ['https://youtu.be/dQw4w9WgXcQ?si=xyz', 'youtube:dQw4w9WgXcQ'],
  ['https://m.youtube.com/shorts/AbC123', 'youtube:AbC123'],
  ['https://news.ycombinator.com/item?id=4242&utm_source=x', 'hn:4242'],
  ['https://old.reddit.com/r/LocalLLaMA/comments/1AbCd2/some_title/', 'reddit:1abcd2'],
  ['https://www.reddit.com/r/x/comments/abc/', 'reddit:abc'],
  ['not a url at all ', 'not a url at all'],
  ['HTTP://Example.COM/Path', 'example.com/Path'],
  ['https://example.com/?', 'example.com'],
  ['https://example.com/x?b=1&a=2&b=0', 'example.com/x?a=2&b=1&b=0'],
  ['https://example.com/x?source=feed&sourced=1', 'example.com/x?sourced=1'],
  ['https://github.com/o/r/issues/5', 'github:o/r'],
  ['https://www.youtube.com/channel/UCxyz', 'youtube.com/channel/UCxyz'],
  ['https://reddit.com/r/LocalLLaMA/', 'reddit.com/r/LocalLLaMA'],
];

const mod = await import(pathToFileURL(resolve(process.argv[2])).href);
let pass = 0; const fails = [];
for (const [input, want] of cases) {
  let got;
  try { got = mod.canonicalKey(input); } catch (e) { got = 'THROW ' + e.message; }
  if (got === want) pass++; else fails.push({ input, want, got });
}
console.log(JSON.stringify({ pass, total: cases.length, fails }));
