import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, mkdirSync, readFileSync, rmSync, writeFileSync, existsSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';
import { lint_json, analyze_json } from '../_build/js/release/build/wxmd.js';

const cli = fileURLToPath(new URL('./wxmd.mjs', import.meta.url));
function fixture(t) {
  const dir = mkdtempSync(join(tmpdir(), 'wxmd-test-'));
  t.after(() => rmSync(dir, { recursive: true, force: true }));
  mkdirSync(join(dir, 'docs', '子目录'), { recursive: true });
  const save = (name, content) => writeFileSync(join(dir, name), content);
  const run = (...args) => spawnSync(process.execPath, [cli, ...args], { cwd: dir, encoding: 'utf8' });
  return { dir, save, run };
}

test('UTF-8, theme choice, HTML and clean stdout', t => {
  const { run, save } = fixture(t);
  save('笔记.md', '\uFEFF# 示例');
  const result = run('笔记.md', '--theme', 'ink');
  assert.equal(result.status, 0, result.stderr);
  assert.match(result.stdout, /^<!doctype html>/);
  assert.match(result.stdout, /<h1 [^>]*>示例<\/h1>/);
  assert.notEqual(result.stdout, run('笔记.md').stdout);
  assert.equal(run('笔记.md', '--theme', 'missing').status, 2);
});

test('directory conversion preserves structure, ignores non-Markdown and refuses overwrite', t => {
  const { dir, save, run } = fixture(t);
  save('docs/a.md', '# A');
  save('docs/子目录/b.MARKDOWN', '# B');
  save('docs/c.txt', 'not Markdown');
  assert.equal(run('docs', '-o', 'out').status, 0);
  assert.ok(existsSync(join(dir, 'out', '子目录', 'b.html')));
  assert.ok(!existsSync(join(dir, 'out', 'c.html')));
  save('out/a.html', 'keep');
  assert.equal(run('docs', '-o', 'out').status, 2);
  assert.equal(readFileSync(join(dir, 'out/a.html'), 'utf8'), 'keep');
});

test('catch duplicate output paths before writing', t => {
  const { dir, save, run } = fixture(t);
  save('docs/a.md', 'one');
  save('docs/a.markdown', 'two');
  assert.equal(run('docs', '-o', 'out').status, 2);
  assert.ok(!existsSync(join(dir, 'out')));
});

test('lint returns 1 for errors, 0 for warnings, 2 for invalid input', t => {
  const { run, save } = fixture(t);
  save('docs/article.md', '文字\n**[空]()**');
  const result = run('--lint', '--json', 'docs');
  assert.equal(result.status, 1);
  const [d] = JSON.parse(result.stdout)[0].diagnostics;
  assert.equal(d.code, 'WX008');
  assert.equal(d.line, 2);
  save('docs/article.md', '![本地](cover.jpg)');
  assert.equal(run('--lint', 'docs').status, 0);
  assert.equal(run('--lint', 'absent.md').status, 2);
});

test('public demo starts clean and lint example triggers nested diagnostics', () => {
  const html = readFileSync(new URL('../web/index.html', import.meta.url), 'utf8').replaceAll('\r\n', '\n');
  const sample = id => html.split('const ' + id + ' = `')[1].split('\n`;')[0].replaceAll('\\`', '`');
  const md = sample('SAMPLE_MD');
  assert.deepEqual(JSON.parse(lint_json(md)), []);
  assert.equal(JSON.parse(analyze_json(md)).links, 3);
  const codes = JSON.parse(lint_json(sample('LINT_DEMO_MD'))).map(d => d.code);
  for (const code of ['WX001', 'WX008', 'WX010', 'WX011']) assert.ok(codes.includes(code));
});
