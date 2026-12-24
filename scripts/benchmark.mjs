// Run after moon build --target js --release. Only the Markdown inputs are downloaded.
import { performance } from 'node:perf_hooks';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { createHash } from 'node:crypto';
import { render_wechat_html_v2, inspect_article_json } from '../_build/js/release/build/wxmd.js';

const docs = 'moonbit-docs/3646e7ec1a4c81ec2b786b0cc0cefc88bb1b2965';
const cases = [
  [docs, 'README-zh.md', '8b3dc3ee5964'],
  [docs, 'moonbit-tour/README-zh.md', 'e46bc135014c'],
  ['moonbit-compiler/d4ada10d212b5376f7f8bf49cd2fbaa275a395df', 'README.zh.md', 'da6813f8d717'],
  ['moonbit-course/8613d5eb78f1451cb3cac040b57571d0782fe927', 'README.md', '90137ae6fb5d'],
  [docs, 'next/language/packages.md', 'f1f66890f557'],
  [docs, 'next/language/fundamentals.md', 'bd0062f3ea81'],
];

function median(fn) {
  fn();
  const times = [];
  for (let i = 0; i < 11; i++) {
    const start = performance.now();
    fn();
    times.push(performance.now() - start);
  }
  return times.sort((a, b) => a - b)[5].toFixed(2);
}

const rows = [];
const cache = process.env.WXMD_DOCS_DIR;
for (const [ref, path, hash] of cases) {
  const [repo, sha] = ref.split('/');
  const url = 'https://raw.githubusercontent.com/moonbitlang/' + ref + '/' + path;
  let bytes;
  if (cache) {
    bytes = readFileSync(join(cache, repo, path));
  } else {
    const response = await fetch(url, { signal: AbortSignal.timeout(30000) });
    if (!response.ok) throw Error(url + ' HTTP ' + response.status);
    bytes = Buffer.from(await response.arrayBuffer());
  }
  if (!createHash('sha256').update(bytes).digest('hex').startsWith(hash)) throw Error('输入校验失败 ' + url);
  const md = bytes.toString('utf8');
  const render = () => render_wechat_html_v2(md, 'classic', '', true, true, true, true, true, 15);
  const inspect = () => JSON.parse(inspect_article_json(md));
  const html = render();
  const { stats, diagnostics } = inspect();
  const counts = {};
  for (const d of diagnostics) counts[d.code] = (counts[d.code] ?? 0) + 1;
  const link = '[' + repo + '/' + path + '](https://github.com/moonbitlang/' + repo + '/blob/' + sha + '/' + path + ')';
  rows.push([link, bytes.length, Buffer.byteLength(html), stats.headings, stats.code_blocks, stats.links,
    Object.entries(counts).map(([k,v]) => k + ' × ' + v).join('，') || '无', median(render), median(inspect)]);
  console.error(path, diagnostics.map(d => d.code + '@' + d.line).join(' '));
}

const result = [
  '| 固定版本输入 | 输入 B | HTML B | 标题 | 围栏块 | 链接 | 体检 | 编译 ms | 统计与体检 ms |',
  '|---|---:|---:|---:|---:|---:|---|---:|---:|',
  ...rows.map(row => '| ' + row.join(' | ') + ' |'),
].join('\n');
console.log(result);
