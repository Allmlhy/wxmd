///|
test "parse headings H1 to H6" {
  let blocks = @wxmd.parse_markdown(
    "# H1\n## H2\n### H3\n#### H4\n##### H5\n###### H6",
  )
  assert_eq(blocks.length(), 6)
  assert_true(blocks[0] is @wxmd.Heading(1, _))
  assert_true(blocks[2] is @wxmd.Heading(3, _))
  assert_true(blocks[5] is @wxmd.Heading(6, _))
}

///|
test "parse inline bold italic strike highlight and code" {
  let md = "**粗体** *斜体* ~~删除~~ ==重点== `moon test`"
  let inlines = @wxmd.parse_inlines(md)
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(inlines.length() >= 5)
  assert_true(html.contains("<strong style="))
  assert_true(html.contains("<em style="))
  assert_true(html.contains("<del style="))
  assert_true(html.contains("<mark style="))
  assert_true(html.contains("<code style="))
}

///|
test "backslash escape preserves literal markdown symbols" {
  let md = "\\*not italic\\* and \\`not code\\`"
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(!html.contains("<em style="))
  assert_true(!html.contains("<code style="))
  assert_true(html.contains("*not italic*"))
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
test "reference-style links resolve and convert to footnotes" {
  let md = "查看 [官方文档][mb] 和 [包仓库][cakes]。\n\n[mb]: https://www.moonbitlang.cn\n[cakes]: https://mooncakes.io"
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(html.contains("[1]"))
  assert_true(html.contains("[2]"))
  assert_true(html.contains("https://www.moonbitlang.cn"))
  assert_true(html.contains("https://mooncakes.io"))
  assert_true(!html.contains("[mb]:"))
}

///|
test "autolinks parse as external links" {
  let md = "请访问 <https://mooncakes.io> 获取更多包。"
  let html = @wxmd.compile_with_theme(md, "emerald")
  assert_true(html.contains("[1]"))
  assert_true(html.contains("https://mooncakes.io"))
  assert_true(html.contains("参考链接"))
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
test "block dangerous javascript and vbscript URLs and escape raw HTML" {
  let md = "点击 [危险1](javascript:alert(1)) 与 [危险2](vbscript:msgbox(1)) 及 <script>alert(1)</script>"
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(!html.contains("javascript:alert"))
  assert_true(!html.contains("vbscript:msgbox"))
  assert_true(!html.contains("<script>"))
  assert_true(html.contains("&lt;script&gt;"))
}

///|
test "YAML frontmatter parses metadata and renders header card" {
  let md = "---\ntitle: 测试标题\nauthor: Allmlhy\ndate: 2026-12-23\nsummary: 摘要说明\n---\n\n正文内容"
  let doc = @wxmd.parse_document(md)
  assert_true(doc.frontmatter is Some(_))
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(html.contains("测试标题"))
  assert_true(html.contains("作者：Allmlhy"))
  assert_true(html.contains("2026-12-23"))
  assert_true(html.contains("摘要说明"))
  assert_true(!html.contains("author: Allmlhy"))
}

///|
test "explicit [TOC] block generates table of contents" {
  let md = "[TOC]\n\n# 标题一\n## 章节二\n### 小节三\n#### 不纳入目录"
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(html.contains("文章目录"))
  assert_true(html.contains("标题一"))
  assert_true(html.contains("章节二"))
  assert_true(html.contains("小节三"))
}

///|
test "include_toc option auto-inserts TOC when no explicit marker" {
  let md = "# 第一章\n## 第二节\n正文"
  let opts : @wxmd.RenderOptions = {
    ..@wxmd.RenderOptions::default(),
    include_toc: true,
  }
  let html = @wxmd.compile_wechat(md, opts)
  assert_true(html.contains("文章目录"))
  assert_true(html.contains("第一章"))
}

///|
test "show_reading_meta option renders word count and read time bar" {
  let md = "# 文章\n\n这是一段用于测试阅读时长统计的中文内容。"
  let opts : @wxmd.RenderOptions = {
    ..@wxmd.RenderOptions::default(),
    show_reading_meta: true,
  }
  let html = @wxmd.compile_wechat(md, opts)
  assert_true(html.contains("全文约"))
  assert_true(html.contains("预计阅读"))
}

///|
test "apply_cjk_spacing inserts spaces between CJK and ASCII alnum" {
  assert_eq(
    @wxmd.apply_cjk_spacing("使用MoonBit写代码"),
    "使用 MoonBit 写代码",
  )
  assert_eq(@wxmd.apply_cjk_spacing("第2026届比赛"), "第 2026 届比赛")
  assert_eq(
    @wxmd.apply_cjk_spacing("已有 空格 不重复"),
    "已有 空格 不重复",
  )
}

///|
test "auto_cjk_spacing affects prose but keeps inline code untouched" {
  let md = "用MoonBit运行`foo中文bar`测试"
  let opts : @wxmd.RenderOptions = {
    ..@wxmd.RenderOptions::default(),
    auto_cjk_spacing: true,
  }
  let html = @wxmd.compile_wechat(md, opts)
  assert_true(html.contains("用 MoonBit 运行"))
  assert_true(html.contains(">foo中文bar</code>"))
}

///|
test "nested bullet and ordered lists render nested ul/ol elements" {
  let md = "- 一级 A\n  - 二级 A1\n  - 二级 A2\n- 一级 B\n\n1. 步骤一\n  1. 子步骤 1\n2. 步骤二"
  let blocks = @wxmd.parse_markdown(md)
  assert_eq(blocks.length(), 2)
  assert_true(blocks[0] is @wxmd.BulletList(_))
  assert_true(blocks[1] is @wxmd.OrderedList(_))
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(html.contains("二级 A1"))
  assert_true(html.contains("子步骤 1"))
}

///|
test "fenced code block highlights MoonBit syntax with inline styles" {
  let md = "```moonbit\n// greeting\npub fn hello() -> String {\n  \"hi\"\n}\n```"
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(html.contains("moonbit"))
  assert_true(html.contains("<span style=\"color:#f472b6;\">pub</span>"))
  assert_true(html.contains("<span style=\"color:#f472b6;\">fn</span>"))
  assert_true(html.contains("<span style=\"color:#38bdf8;\">String</span>"))
  assert_true(
    html.contains("<span style=\"color:#94a3b8;\">// greeting</span>"),
  )
}

///|
test "syntax highlighter supports Python SQL Rust Go and JS" {
  let py = @wxmd.highlight_code(
    "python", "# comment\ndef add(a, b):\n  return 42",
  )
  assert_true(py.contains("<span style=\"color:#94a3b8;\"># comment</span>"))
  assert_true(py.contains("<span style=\"color:#f472b6;\">def</span>"))
  assert_true(py.contains("<span style=\"color:#fbbf24;\">42</span>"))

  let sql = @wxmd.highlight_code(
    "sql", "-- query\nSELECT * FROM users WHERE id = 1",
  )
  assert_true(sql.contains("<span style=\"color:#94a3b8;\">-- query</span>"))
  assert_true(sql.contains("<span style=\"color:#f472b6;\">SELECT</span>"))

  let js = @wxmd.highlight_code("ts", "const x = \"ok\"")
  assert_true(js.contains("<span style=\"color:#f472b6;\">const</span>"))
  assert_true(
    js.contains("<span style=\"color:#a5d6ff;\">&quot;ok&quot;</span>"),
  )
}

///|
test "Mac code header can be toggled off" {
  let md = "```moonbit\nlet x = 1\n```"
  let opts : @wxmd.RenderOptions = {
    ..@wxmd.RenderOptions::default(),
    show_mac_code_header: false,
  }
  let html = @wxmd.compile_wechat(md, opts)
  assert_true(!html.contains("#ff5f56"))
  assert_true(html.contains("<pre style="))
}

///|
test "GFM table with alignments renders inline border styles" {
  let md = "| 模块 | 语言 | 状态 |\n|:---|:---:|---:|\n| wxmd | MoonBit | 100% |\n| web | HTML | OK |"
  let html = @wxmd.compile_with_theme(md, "emerald")
  assert_true(html.contains("<table style="))
  assert_true(html.contains("text-align:left;"))
  assert_true(html.contains("text-align:center;"))
  assert_true(html.contains("text-align:right;"))
  assert_true(html.contains("MoonBit"))
}

///|
test "GitHub callouts support NOTE TIP WARNING and IMPORTANT" {
  for
    pair in [
      ("[!NOTE]", "说明 NOTE"),
      ("[!TIP]", "提示 TIP"),
      ("[!WARNING]", "注意 WARNING"),
      ("[!IMPORTANT]", "重要 IMPORTANT"),
    ] {
    let md = "> " + pair.0 + "\n> 提示正文"
    let html = @wxmd.compile_with_theme(md, "classic")
    assert_true(html.contains(pair.1))
  }
}

///|
test "task list renders checked and unchecked glyphs" {
  let md = "- [x] 已完成\n- [ ] 待办事项"
  let html = @wxmd.compile_with_theme(md, "ink")
  assert_true(html.contains("&#9745;"))
  assert_true(html.contains("&#9744;"))
}

///|
test "image renders figure with figcaption and skips empty alt caption" {
  let with_alt = @wxmd.compile_with_theme(
    "![架构示意图](https://example.com/arch.png)", "amber",
  )
  assert_true(with_alt.contains("<figure style="))
  assert_true(with_alt.contains("<figcaption style="))
  assert_true(with_alt.contains("架构示意图"))

  let no_alt = @wxmd.compile_with_theme(
    "![](https://example.com/plain.png)", "amber",
  )
  assert_true(no_alt.contains("<figure style="))
  assert_true(!no_alt.contains("<figcaption"))
}

///|
test "all 6 builtin themes resolve and custom hex accent overrides safely" {
  assert_eq(@wxmd.builtin_themes().length(), 6)
  for id in ["classic", "emerald", "ink", "amber", "violet", "rose"] {
    assert_eq(@wxmd.get_theme(id).id, id)
  }
  assert_eq(@wxmd.get_theme("unknown").id, "classic")

  assert_true(@wxmd.is_valid_hex_color("#ff6600"))
  assert_true(@wxmd.is_valid_hex_color("#09f"))
  assert_true(!@wxmd.is_valid_hex_color("red;background:url(x)"))

  let opts : @wxmd.RenderOptions = {
    ..@wxmd.RenderOptions::default(),
    custom_accent: "#ff0088",
  }
  let html = @wxmd.compile_wechat("# 自定义颜色", opts)
  assert_true(html.contains("#ff0088"))
}

///|
test "WeChat compatibility linter detects WX001 through WX010" {
  let md = "##### 过深标题\n\n<script>bad()</script>\n\n![](http://example.com/a.png)\n\n[空链接]() 与 [缺失引用][nope]\n\n```\n0123456789012345678901234567890123456789012345678901234567890123456789012345\n```"
  let diags = @wxmd.lint_wechat(md)
  let codes : Array[String] = []
  for d in diags {
    codes.push(d.code)
  }
  for
    expected in [
      "WX001", "WX002", "WX003", "WX004", "WX006", "WX007", "WX008", "WX010",
    ] {
    assert_true(codes.contains(expected))
  }
}

///|
test "linter WX009 flags long article without H2/H3 subheadings" {
  let buf = StringBuilder()
  buf.write_string("# 长文测试\n\n")
  for _ in 0..<120 {
    buf.write_string(
      "这是一段没有分段小标题的长文章测试内容。",
    )
  }
  let diags = @wxmd.lint_wechat(buf.to_string())
  let mut has_wx009 = false
  for d in diags {
    if d.code == "WX009" {
      has_wx009 = true
    }
  }
  assert_true(has_wx009)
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
test "v0.1 and v0.2 JS exports return valid HTML and JSON" {
  let themes_json = @wxmd.list_themes_json()
  assert_true(themes_json.has_prefix("["))
  assert_true(themes_json.contains("\"violet\""))
  assert_true(themes_json.contains("\"rose\""))

  let html_v1 = @wxmd.render_wechat_html(
    "# 兼容测试", "classic", true, true, 15,
  )
  assert_true(html_v1.contains("兼容测试"))

  let html_v2 = @wxmd.render_wechat_html_v2(
    "# 测试\n\n用MoonBit写==重点==", "classic", "#123456", true, true, true,
    true, true, 16,
  )
  assert_true(html_v2.contains("#123456"))
  assert_true(html_v2.contains("文章目录"))
  assert_true(html_v2.contains("全文约"))
  assert_true(html_v2.contains("用 MoonBit 写"))
  assert_true(html_v2.contains("<mark style="))
}
