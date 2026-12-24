///|
/// CLI demo: compile a rich v0.4 Markdown sample into WeChat inline-CSS HTML
/// and display theme inventory, article statistics, and WeChat diagnostics.
fn main {
  let sample =
    #|---
    #|title: 用 MoonBit 打造微信公众号排版编译器
    #|author: Allmlhy
    #|date: 2026-12-23
    #|summary: 纯 MoonBit 实现零依赖微信内联样式 HTML 编译器与发布体检工具。
    #|---
    #|
    #|[TOC]
    #|
    #|## 核心特性
    #|
    #|部分富文本编辑器可能过滤 `<style>` 标签。**wxmd v0.4** 支持 ==重点高亮==、多级嵌套列表与自动间距（例如MoonBit2026）。
    #|
    #|> [!TIP]
    #|> 推荐访问 [MoonBit 官网][mb] 与 <https://mooncakes.io>。
    #|
    #|- 多级列表支持
    #|  - 自动识别嵌套缩进
    #|  - 支持外链去重转文末脚注
    #|
    #|```moonbit
    #|pub fn greet(name : String) -> String {
    #|  "Hello, " + name
    #|}
    #|```
    #|
    #|[mb]: https://www.moonbitlang.cn

  let opts : @wxmd.RenderOptions = {
    ..@wxmd.RenderOptions::default(),
    theme_id: "violet",
    show_reading_meta: true,
    auto_cjk_spacing: true,
  }
  let html = @wxmd.compile_wechat(sample, opts)
  let stats = @wxmd.analyze_article(sample)
  let diags = @wxmd.lint_wechat(sample)
  let themes = @wxmd.builtin_themes()

  println("=== wxmd v0.4 CLI Demo ===")
  println("Built-in themes: \{themes.length()}")
  println(
    "Stats: total_words=\{stats.total_words}, read_minutes=\{stats.read_minutes}, headings=\{stats.headings}, code_blocks=\{stats.code_blocks}, links=\{stats.links}",
  )
  println("Diagnostics count: \{diags.length()}")
  println("Compiled HTML length: \{html.length()} chars")
}
