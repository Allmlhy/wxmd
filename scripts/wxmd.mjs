#!/usr/bin/env node
import { existsSync, mkdirSync, readFileSync, readdirSync, statSync, writeFileSync } from 'node:fs';
import { dirname, extname, join, relative, resolve } from 'node:path';
import { parseArgs } from 'node:util';

const usage = `wxmd · Markdown 转公众号 HTML
  node scripts/wxmd.mjs article.md [-o article.html] [--theme ink]
  node scripts/wxmd.mjs articles/ -o dist/
  node scripts/wxmd.mjs --lint articles/ [--json]

单文件默认输出到标准输出，目录转换保留相对路径。仅处理 .md 和 .markdown。
默认禁止覆盖已有文件。体检模式检测到 error 返回 1，调用或读写失败返回 2。`;

function* markdownFiles(dir) {
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    const full = join(dir, entry.name);
    if (entry.isDirectory() && !['.git', 'node_modules', '_build'].includes(entry.name)) {
      yield* markdownFiles(full);
    } else if (entry.isFile() && /\.(md|markdown)$/i.test(entry.name)) {
      yield full;
    }
  }
}

async function main() {
  const { values, positionals } = parseArgs({ allowPositionals: true, options: {
    help: { type: 'boolean', short: 'h' },
    output: { type: 'string', short: 'o' },
    theme: { type: 'string' },
    lint: { type: 'boolean' },
    json: { type: 'boolean' },
  }});
  if (values.help) return console.log(usage);
  const { output, lint, json, theme = 'classic' } = values;
  if (positionals.length !== 1 || (lint && (output !== undefined || values.theme !== undefined))
    || (json && !lint) || output === '') throw Error(usage);

  const bundle = new URL('../_build/js/release/build/wxmd.js', import.meta.url);
  if (!existsSync(bundle)) throw Error('请先运行 moon build --target js --release');
  const wxmd = await import(bundle);
  const themes = JSON.parse(wxmd.list_themes_json()).map(t => t.id);
  if (!themes.includes(theme)) throw Error('可用主题为 ' + themes.join(', '));
  const source = resolve(positionals[0]);
  const input = statSync(source);
  const dir = input.isDirectory();
  if (!dir && (!input.isFile() || !/\.(md|markdown)$/i.test(source))) throw Error('请输入 Markdown 文件或目录');
  if (dir && !lint && !output) throw Error('目录转换需要 -o 输出目录');
  if (dir && output && existsSync(output) && !statSync(output).isDirectory()) throw Error('输出目录已被文件占用');
  const files = dir ? [...markdownFiles(source)].sort() : [source];
  if (!files.length) throw Error('目录中没有 Markdown 文件');

  // Preflight all outputs, including same-stem .md and .markdown files.
  const targets = new Set();
  const jobs = files.map(file => {
    let target;
    if (output) {
      const name = dir ? relative(source, file) : '';
      target = dir ? resolve(output, name.slice(0, -extname(name).length) + '.html') : resolve(output);
      if (!/\.html?$/i.test(target)) throw Error('输出文件请使用 .html 或 .htm 扩展名');
      const key = process.platform === 'win32' ? target.toLowerCase() : target;
      if (targets.has(key) || existsSync(target)) throw Error('输出文件已存在或重名，请换一个路径 ' + target);
      targets.add(key);
    }
    return { file, target };
  });

  const results = [];
  for (const { file, target } of jobs) {
    const md = readFileSync(file, 'utf8').replace(/^\uFEFF/, '');
    if (lint) {
      const diagnostics = JSON.parse(wxmd.lint_json(md));
      const name = relative(process.cwd(), file);
      if (json) results.push({ file: name, diagnostics });
      else for (const d of diagnostics) console.log(`${name}:${d.line} ${d.level} ${d.code} ${d.message}`);
      if (diagnostics.some(d => d.level === 'error')) process.exitCode = 1;
    } else {
      const article = wxmd.render_wechat_html(md, theme, true, true, 15);
      const html = '<!doctype html><html lang="zh-CN"><head><meta charset="utf-8">' +
        '<meta name="viewport" content="width=device-width, initial-scale=1"><title>wxmd</title>' +
        '</head><body style="max-width:720px;margin:24px auto;padding:0 16px">' + article + '</body></html>\n';
      if (target) {
        mkdirSync(dirname(target), { recursive: true });
        writeFileSync(target, html, { flag: 'wx' });
        console.error(relative(process.cwd(), target));
      } else process.stdout.write(html);
    }
  }
  if (json) console.log(JSON.stringify(results, null, 2));
}

main().catch(error => {
  console.error(error.message);
  process.exitCode = 2;
});
