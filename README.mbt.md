# wxmd — 微信公众号 Markdown 排版编译器（纯 MoonBit）

**在线体验（GitHub Pages）**：<https://allmlhy.github.io/wxmd/>

**wxmd** 是一个纯 MoonBit 实现的微信公众号 Markdown → 内联样式 HTML 编译器、发布前兼容性体检工具与零依赖浏览器实时排版工作台。

## 核心能力（v0.3）

- **纯 MoonBit Markdown 解析器**：支持 YAML Frontmatter、标题（H1–H6，兼容尾部 `#`）、段落、加粗/斜体/删除线/`==重点高亮==`、单/双反引号行内代码、代码块（支持 ` ``` ` 与 `~~~` 及 `moonbit nocheck` 属性归一化）、引用、GitHub Callout（`[!NOTE]`/`[!TIP]`/`[!WARNING]`/`[!IMPORTANT]`）、多级嵌套无序/有序列表、任务列表、GFM 对齐表格（支持转义 `\|`）、完整/折叠/简写引用式链接（`[文][id]` / `[id][]` / `[MoonBit]`）、URL 括号配对、自动链接 `<https://...>`、`[TOC]` 目录、图片图注与分割线。
- **100% 内联样式编译**：所有 HTML 节点直接编译为内联 `style="..."`，无需外部 `<style>`，直接复制粘贴到微信公众号后台不丢样式；自动拦截 `javascript:`、`vbscript:` 与 `data:text/html` 协议。
- **外链自动转文末脚注**：自动收集正文外部链接、按 URL 去重编号，并在文末生成规范的「参考链接」区块。
- **纯 MoonBit 词法语法高亮**：支持 MoonBit、Rust、JS/TS、Python、Go、SQL、Bash、JSON，直接输出带内联颜色的 `<span>`。
- **6 套内置主题 + 自定义主色**：极简蓝（`classic`）、翠绿清新（`emerald`）、墨韵书卷（`ink`）、暖橙活力（`amber`）、极客暗紫（`violet`）、典雅莓红（`rose`），支持安全校验后的自定义 Hex 强调色、可选文章目录、顶部阅读信息栏与中英文自动间距。
- **微信发布前体检（WX001–WX010）**：自动检测超长代码行、未标注语言代码块、微信会过滤的 `<script>`/`<style>`/`<iframe>`、过深标题层级、非 HTTPS 图片链接、缺失 alt 文本、空链接、长文缺小标题与缺失引用定义。
- **零依赖网页工作台**：支持实时预览 / 内联 HTML 源码切换、手机 390px / 桌面视口切换、自定义取色器、体检样例一键加载、自动草稿保存、导出 `.html` 以及「一键复制到公众号」。

## MoonBit 官方文档实测数据

我们使用 `--target js --release` 产物对 **6 份 MoonBit 官方仓库真实文档**进行了端到端编译与体检（详见 [真实文档实测报告](docs/REAL_WORLD_REPORT.md)）：

| 官方文档 | 原文大小 | 输出 HTML | 编译耗时 | 代码块 | 链接 | 体检发现 |
|:---|---:|---:|---:|---:|---:|:---|
| `moonbit-docs/README-zh.md` | 408 B | 4.0 KB | **0.35 ms** | 0 | 4 | 无告警 |
| `moonbit-tour/README-zh.md` | 770 B | 9.3 KB | **0.76 ms** | 2 | 4 | 无告警 |
| `moonbit-compiler/README.zh.md` | 3.2 KB | 16.0 KB | **2.51 ms** | 2 | 15 | 1×`WX002`, 2×`WX001` |
| `moonbit-course/README.md` | 7.8 KB | 42.5 KB | **10.48 ms** | 0 | 74 | 2×`WX008`（真实空链接） |
| `moonbit-docs/packages.md` | 13.9 KB | 58.8 KB | **11.82 ms** | 19 | 19 | 5×`WX001` |
| `moonbit-docs/fundamentals.md` | 96.0 KB | 513.5 KB | **59.34 ms** | 222 | 36 | 12×`WX001` |

## 本地运行与验收

```powershell
# 1. 代码格式化、接口生成与零警告检查
moon fmt
moon info
moon check --deny-warn

# 2. 运行多后端单元测试与快照测试（共 68 个用例：56 单元测试 + 12 快照测试）
moon test --target js
moon test --target wasm
moon test --target wasm-gc

# 3. 运行命令行示例
moon run cmd/main

# 4. 启动本地网页工作台（访问 http://localhost:8080/web/）
.\serve.ps1
```

## 项目结构

```text
wxmd/
├── ast.mbt                    # Markdown AST、Frontmatter、诊断与文章统计类型
├── parser.mbt                 # 纯 MoonBit GFM Markdown 块级/行内/引用/嵌套列表解析器
├── theme.mbt                  # 6 套微信公众号内联样式主题、Hex 校验与渲染配置
├── highlight.mbt              # 纯 MoonBit 代码词法高亮器（内联样式输出）
├── renderer.mbt               # 微信内联 HTML 编译器、TOC、脚注去重、中英文间距与 WX001–WX010 体检
├── exports.mbt                # JS ESM 导出接口（v0.1 兼容 + v0.2/v0.3 全功能）
├── wxmd_test.mbt              # 黑盒单元测试套件（56 个用例）
├── wxmd_snapshot_test.mbt     # MoonBit 原生 inspect / debug_inspect 快照测试（12 个用例）
├── cmd/main/                  # CLI 命令行演示入口
├── web/index.html             # 零依赖网页实时排版、源码查看与一键复制工作台
├── docs/REAL_WORLD_REPORT.md  # MoonBit 官方文档实测与性能报告
└── .github/workflows/         # CI 跨平台检查 + GitHub Pages 自动部署
```

## 参考与许可

本项目受开源社区微信公众号排版工具（如 [doocs/md](https://github.com/doocs/md) 与 [markdown-nice](https://github.com/markdown-nice/markdown-nice)）的设计理念启发，核心解析器、内联编译器与语法高亮引擎均使用 MoonBit 从零独立实现。

基于 [Apache-2.0](LICENSE) 协议开源。
