# wxmd · 微信公众号 Markdown 排版与发布检查库

[在线排版](https://allmlhy.github.io/wxmd/) · [示例文章](examples/article.md) · [实测报告](docs/REAL_WORLD_REPORT.md) · [演示与验收](docs/DEMO.md)

wxmd 用 MoonBit 将 Markdown 编译为带内联样式的 HTML，并按行提示可能影响公众号发布的问题。生成 HTML、代码着色和检查文稿都无需浏览器 DOM。网页和命令行共用同一套核心。

例如，`**[示例代码]()**` 在文章中看起来像一个加粗标题，却没有链接地址。wxmd 会用 **WX008** 标出所在行。我们在 [MoonBit 课程 README 第 37、38 行](https://github.com/moonbitlang/moonbit-course/blob/8613d5eb78f1451cb3cac040b57571d0782fe927/README.md#L37-L38)复现了两处空链接。

![wxmd 工作台中的 Markdown、内联代码高亮与共用脚注编号](docs/playground.png)

## 在浏览器中使用

1. 打开[工作台](https://allmlhy.github.io/wxmd/)，粘贴文章或打开本地 UTF-8 Markdown 文件。草稿自动保存在当前浏览器。
2. 选择主题和字号，切换到手机视图。点击检查提示可选中对应源码行。主题 JSON 可以保存和恢复内置主题、主色与字号。
3. 复制富文本，粘贴到公众号草稿箱。保存后重新打开，复核表格、代码、图片与脚注。390px 预览只模拟宽度，编辑器保存时仍可能调整样式。

## 使用命令行

需要 MoonBit 工具链和 Node.js 20 或更高版本，无需安装 npm 依赖。在仓库根目录运行以下命令。

```sh
moon build --target js --release
node scripts/wxmd.mjs examples/article.md --theme ink -o article.html
node scripts/wxmd.mjs examples -o dist
node scripts/wxmd.mjs --lint examples
node scripts/wxmd.mjs --lint examples --json
```

单文件省略 `-o` 时 HTML 写入标准输出。目录转换递归处理 `.md` 和 `.markdown`，保留子目录结构。为避免覆盖，输出文件已存在或多个输入对应同一文件时将报错。批处理前请指定新的输出目录。

将 `node scripts/wxmd.mjs --lint <文件或目录>` 加入 CI。没有 error 时退出码为 0，包括只有 warning 或 info 的情况。检测到 error 返回 1，参数或读写错误返回 2。加 `--json` 可得到包含文件名与诊断列表的数组。

## 复用 MoonBit 库

本仓库的 [cmd/main](cmd/main/main.mbt) 是一个可运行的下游包示例，执行 `moon run cmd/main` 即可查看结果。文件和目录读写由上面的 Node.js CLI 处理。当前可在源码树中按 [moon.pkg 示例](cmd/main/moon.pkg) 导入 `Allmlhy/wxmd`。

```mbt nocheck
///|
fn main {
  let md = "## 资料\n\n**[示例代码]()**"
  let html = @wxmd.compile_with_theme(md, "classic")
  println(html)
  for issue in @wxmd.lint_wechat(md) {
    println("\{issue.code} · 第 \{issue.line} 行 · \{issue.message}")
  }
}
```

如需自定义设置，将 `RenderOptions::default()` 的副本传给 `compile_wechat`。完整接口见 [pkg.generated.mbti](pkg.generated.mbti)。

构建后也可从 JavaScript 调用。合并接口 `inspect_article_json` 为统计和诊断共享一次文档解析。

```js
import { render_wechat_html, inspect_article_json } from './_build/js/release/build/wxmd.js'

const md = '## 资料\n\n**[示例代码]()**'
const html = render_wechat_html(md, 'classic', true, true, 15)
const { stats, diagnostics } = JSON.parse(inspect_article_json(md))
console.log(html, stats, diagnostics)
```

## 支持范围

- **Markdown** 支持标题、常用行内样式、围栏代码、引用、嵌套列表、GFM 表格、任务列表和删除线。扩展包含提示块、`==高亮==`、`[TOC]`、Frontmatter 单行标题、作者、日期与摘要。复杂 YAML、完整 GFM 和文档构建指令超出当前支持范围。
- **链接与图片** 支持行内、完整引用、折叠和简写引用，以及尖括号和常见裸 HTTP(S) 链接。启用脚注后，按解析所得 URL 字符串去重。相对链接保留原路径，不会自动上传图片或补全仓库地址。
- **样式与代码** 支持 classic、emerald、ink、amber、violet、rose 六套主题和自定义主色。内置 MoonBit、Rust、JS/TS、Python、Go、SQL、Bash、JSON 等语言的基础词法高亮。
- **输入边界** 原始 HTML 会被转义，对部分危险链接协议有基本过滤。体检不会访问网址判断是否在线。预览中的外部图片由浏览器加载，导入前请留意图片来源。

| 规则 | 检查项 |
| --- | --- |
| WX001 / WX002 | 代码行超过 72 个字符 / 代码块缺少语言 |
| WX003 / WX004 | 正文中的特定 HTML 标签 / H5 或 H6 标题 |
| WX005 / WX006 / WX007 | 图片地址为空 / HTTP 图片 / 缺少图片说明 |
| WX008 / WX009 | 空链接 / 估算字数达到 600 且缺少 H2、H3 |
| WX010 / WX011 | 引用定义缺失 / 图片缺少完整网络地址 |

## 开发与验证

```sh
moon check --deny-warn
moon test --target js
moon test --target wasm
moon test --target wasm-gc
npm test
npm run benchmark
```

v0.4.0 包含 68 个常规 MoonBit 测试、12 个快照测试，以及 5 个 Node.js 集成测试。实测脚本需要网络，使用固定版本的 6 份文档。Windows 下可执行 `.\serve.ps1` 启动本地预览，需安装 Python。

## 参考与许可

编辑器交互思路参考了 [doocs/md](https://github.com/doocs/md)（WTFPL）和 [mdnice/markdown-nice](https://github.com/mdnice/markdown-nice)（GPL-3.0），未复用其源码。解析器、内联渲染、词法高亮和发布检查均使用 MoonBit 独立实现。项目采用 [Apache-2.0](LICENSE) 协议。
