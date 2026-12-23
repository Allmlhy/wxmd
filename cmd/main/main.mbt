///|
/// CLI demo: compile a sample Markdown article into WeChat inline-CSS HTML
/// and print article statistics + WeChat pre-publish diagnostics.
fn main {
  let sample =
    #|# 用 MoonBit 打造微信公众号排版编译器
    #|
    #|微信公众号后台会过滤 `<style>` 标签与外部链接。**wxmd** 用纯 MoonBit 将 Markdown 编译为 100% 内联样式 HTML。
    #|
    #|> [!TIP]
    #|> 推荐访问 [MoonBit 官网](https://www.moonbitlang.cn) 与 [mooncakes.io](https://mooncakes.io) 了解更多。
    #|
    #|```moonbit
    #|pub fn greet(name : String) -> String {
    #|  "Hello, " + name
    #|}
    #|```
    #|
    #|| 功能 | 状态 |
    #||:---|:---:|
    #|| 内联样式编译 | 已完成 |
    #|| 外链自动转脚注 | 已完成 |

  let html = @wxmd.compile_with_theme(sample, "classic")
  let stats = @wxmd.analyze_article(sample)
  let diags = @wxmd.lint_wechat(sample)

  println("=== wxmd CLI Demo ===")
  println(
    "Stats: total_words=\{stats.total_words}, read_minutes=\{stats.read_minutes}, headings=\{stats.headings}, code_blocks=\{stats.code_blocks}, links=\{stats.links}",
  )
  println("Diagnostics count: \{diags.length()}")
  println("Compiled HTML length: \{html.length()} chars")
  println("--- HTML Preview (first 300 chars) ---")
  let chars = html.to_array()
  let preview = StringBuilder()
  let limit = if chars.length() < 300 { chars.length() } else { 300 }
  for i in 0..<limit {
    preview.write_char(chars[i])
  }
  println(preview.to_string())
}
