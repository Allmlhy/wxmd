# wxmd — 微信公众号 Markdown 排版编译器（纯 MoonBit）

**wxmd** 是一个纯 MoonBit 实现的微信公众号 Markdown → 内联样式 HTML 编译器、发布前兼容性体检工具与零依赖浏览器实时排版工作台。

## 核心能力（v0.2）

- **纯 MoonBit Markdown 解析器**：支持 YAML Frontmatter、标题（H1–H6）、段落、加粗/斜体/删除线/`==重点高亮==`、行内代码、代码块、引用、GitHub Callout（`[!NOTE]`/`[!TIP]`/`[!WARNING]`/`[!IMPORTANT]`）、多级嵌套无序/有序列表、任务列表、GFM 对齐表格、引用式链接 `[文][id]`、自动链接 `<https://...>`、`[TOC]` 目录、图片图注与分割线。
- **100% 内联样式编译**：所有 HTML 节点直接编译为内联 `style="..."`，无需外部 `<style>`，直接复制粘贴到微信公众号后台不丢样式。
- **外链自动转文末脚注**：自动收集正文外部链接、按 URL 去重编号，并在文末生成规范的「参考链接」区块。
- **纯 MoonBit 词法语法高亮**：支持 MoonBit、Rust、JS/TS、Python、Go、SQL、Bash、JSON，直接输出带内联颜色的 `<span>`。
- **6 套内置主题 + 自定义主色**：极简蓝（`classic`）、翠绿清新（`emerald`）、墨韵书卷（`ink`）、暖橙活力（`amber`）、极客暗紫（`violet`）、典雅莓红（`rose`），支持自定义 Hex 强调色、可选文章目录、顶部阅读信息栏与中英文自动间距。
- **微信发布前体检（WX001–WX010）**：自动检测超长代码行、未标注语言代码块、微信会过滤的 `<script>`/`<style>`/`<iframe>`、过深标题层级、非 HTTPS 图片链接、缺失 alt 文本、空链接、长文缺小标题与缺失引用定义。
- **网页实时预览工作台**：零前端构建依赖，支持实时预览 / 内联 HTML 源码切换、手机 390px / 桌面视口切换、自定义取色器、自动草稿保存、导出 `.html` 以及「一键复制到公众号」。

## 本地运行与验收

```powershell
# 1. 代码格式化、接口生成与零警告检查
moon fmt
moon info
moon check --deny-warn

# 2. 运行多后端单元测试套件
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
├── ast.mbt          # Markdown AST、Frontmatter、诊断与文章统计类型
├── parser.mbt       # 纯 MoonBit GFM Markdown 块级/行内/引用/嵌套列表解析器
├── theme.mbt        # 6 套微信公众号内联样式主题、Hex 校验与渲染配置
├── highlight.mbt    # 纯 MoonBit 代码词法高亮器（内联样式输出）
├── renderer.mbt     # 微信内联 HTML 编译器、TOC、脚注去重、中英文间距与 WX001–WX010 体检
├── exports.mbt      # JS ESM 导出接口（v0.1 兼容 + v0.2 全功能）
├── wxmd_test.mbt    # 黑盒单元测试套件（28 个核心测试用例）
├── cmd/main/        # CLI 命令行演示入口
└── web/index.html   # 零依赖网页实时排版、源码查看与一键复制工作台
```

## 参考与许可

本项目受开源社区微信公众号排版工具（如 [doocs/md](https://github.com/doocs/md) 与 [markdown-nice](https://github.com/markdown-nice/markdown-nice)）的设计理念启发，核心解析器、内联编译器与语法高亮引擎均使用 MoonBit 从零独立实现。

基于 [Apache-2.0](LICENSE) 协议开源。
