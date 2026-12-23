///|
test "parse headings H1 to H3" {
  let blocks = @wxmd.parse_markdown("# Title\n## Section\n### Sub")
  assert_eq(blocks.length(), 3)
  assert_true(blocks[0] is @wxmd.Heading(1, _))
  assert_true(blocks[1] is @wxmd.Heading(2, _))
  assert_true(blocks[2] is @wxmd.Heading(3, _))
}

///|
test "parse inline bold italic strike and code" {
  let inlines = @wxmd.parse_inlines(
    "**粗体** *斜体* ~~删除~~ `moon test`",
  )
  let html = @wxmd.compile_with_theme(
    "**粗体** *斜体* ~~删除~~ `moon test`", "classic",
  )
  assert_true(inlines.length() >= 4)
  assert_true(html.contains("<strong style="))
  assert_true(html.contains("<em style="))
  assert_true(html.contains("<del style="))
  assert_true(html.contains("<code style="))
}

///|
test "external links deduplicate into WeChat footnotes" {
  let md = "访问 [MoonBit 官网](https://www.moonbitlang.cn) 和 [文档](https://docs.moonbitlang.com)，再次引用 [官网](https://www.moonbitlang.cn)。"
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(html.contains("[1]"))
  assert_true(html.contains("[2]"))
  assert_true(!html.contains("[3]"))
  assert_true(html.contains("参考链接"))
  assert_true(html.contains("https://www.moonbitlang.cn"))
  assert_true(html.contains("https://docs.moonbitlang.com"))
}

///|
test "disable footnotes renders inline anchor tags" {
  let md = "访问 [MoonBit](https://www.moonbitlang.cn)"
  let opts : @wxmd.RenderOptions = {
    ..@wxmd.RenderOptions::default(),
    convert_links_to_footnotes: false,
  }
  let html = @wxmd.compile_wechat(md, opts)
  assert_true(html.contains("<a href=\"https://www.moonbitlang.cn\""))
  assert_true(!html.contains("参考链接"))
}

///|
test "block dangerous javascript URLs and escape raw HTML" {
  let md = "点击 [危险链接](javascript:alert(1)) 以及 <script>alert(1)</script>"
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(!html.contains("javascript:alert"))
  assert_true(!html.contains("<script>"))
  assert_true(html.contains("&lt;script&gt;"))
}

///|
test "fenced code block highlights MoonBit syntax with inline styles" {
  let md = "```moonbit\n// greeting\npub fn hello() -> String {\n  \"hi\"\n}\n```"
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(html.contains("MOONBIT") || html.contains("moonbit"))
  assert_true(html.contains("<span style=\"color:#f472b6;\">pub</span>"))
  assert_true(html.contains("<span style=\"color:#f472b6;\">fn</span>"))
  assert_true(html.contains("<span style=\"color:#38bdf8;\">String</span>"))
  assert_true(
    html.contains("<span style=\"color:#94a3b8;\">// greeting</span>"),
  )
}

///|
test "GFM table with alignments renders inline border styles" {
  let md = "| 模块 | 语言 | 状态 |\n|:---|:---:|---:|\n| wxmd | MoonBit | 100% |"
  let html = @wxmd.compile_with_theme(md, "emerald")
  assert_true(html.contains("<table style="))
  assert_true(html.contains("text-align:left;"))
  assert_true(html.contains("text-align:center;"))
  assert_true(html.contains("text-align:right;"))
  assert_true(html.contains("MoonBit"))
}

///|
test "GitHub callout box renders tip styling" {
  let md = "> [!TIP]\n> 粘贴到微信公众号后台会自动保留全部内联样式。"
  let blocks = @wxmd.parse_markdown(md)
  assert_eq(blocks.length(), 1)
  assert_true(blocks[0] is @wxmd.Callout(@wxmd.Tip, _))
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(html.contains("提示 TIP"))
  assert_true(html.contains("#059669"))
}

///|
test "bullet ordered and task lists render cleanly" {
  let md = "- 项目 A\n- 项目 B\n\n1. 第一步\n2. 第二步\n\n- [x] 已完成\n- [ ] 待办"
  let html = @wxmd.compile_with_theme(md, "ink")
  assert_true(html.contains("<ul style="))
  assert_true(html.contains("<ol style="))
  assert_true(html.contains("&#9745;"))
  assert_true(html.contains("&#9744;"))
}

///|
test "image renders figure with caption" {
  let md = "![架构示意图](https://example.com/arch.png)"
  let html = @wxmd.compile_with_theme(md, "amber")
  assert_true(html.contains("<figure style="))
  assert_true(html.contains("<figcaption style="))
  assert_true(html.contains("架构示意图"))
}

///|
test "theme lookup falls back to classic for unknown id" {
  let unknown = @wxmd.get_theme("nonexistent")
  assert_eq(unknown.id, "classic")
  assert_eq(@wxmd.builtin_themes().length(), 4)
}

///|
test "WeChat compatibility linter detects common pitfalls" {
  let md = "##### 太深的标题\n\n<script>bad()</script>\n\n![](http://example.com/a.png)\n\n```\nlet x = 1\n```"
  let diags = @wxmd.lint_wechat(md)
  let mut has_wx002 = false
  let mut has_wx003 = false
  let mut has_wx004 = false
  let mut has_wx006 = false
  let mut has_wx007 = false
  for d in diags {
    match d.code {
      "WX002" => has_wx002 = true
      "WX003" => has_wx003 = true
      "WX004" => has_wx004 = true
      "WX006" => has_wx006 = true
      "WX007" => has_wx007 = true
      _ => ()
    }
  }
  assert_true(has_wx002)
  assert_true(has_wx003)
  assert_true(has_wx004)
  assert_true(has_wx006)
  assert_true(has_wx007)
}

///|
test "linter ignores HTML tags safely quoted inside inline code" {
  let md = "微信公众号会过滤 `<style>` 和 `<script>` 标签。"
  let diags = @wxmd.lint_wechat(md)
  assert_eq(diags.length(), 0)
}

///|
test "article statistics count CJK English headings and code blocks" {
  let md = "# 标题\n\n这是 MoonBit 测试文本。\n\n```moonbit\nlet a = 1\n```"
  let stats = @wxmd.analyze_article(md)
  assert_eq(stats.headings, 1)
  assert_eq(stats.code_blocks, 1)
  assert_true(stats.cjk_chars >= 8)
  assert_true(stats.english_words >= 3)
  assert_eq(stats.read_minutes, 1)
}

///|
test "JS export JSON helpers return valid JSON structures" {
  let themes_json = @wxmd.list_themes_json()
  assert_true(themes_json.has_prefix("["))
  assert_true(themes_json.contains("\"classic\""))
  assert_true(themes_json.contains("\"emerald\""))
  let stats_json = @wxmd.analyze_json("# 你好 MoonBit")
  assert_true(stats_json.contains("\"headings\":1"))
  let lint_json = @wxmd.lint_json("<style>body{}</style>")
  assert_true(lint_json.contains("\"WX003\""))
}
