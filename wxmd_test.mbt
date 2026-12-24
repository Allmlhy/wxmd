///|
test "parse headings H1 to H6" {
  let blocks = @wxmd.parse_markdown(
    "# H1\n## H2\n### H3\n#### H4\n##### H5\n###### H6",
  )
  assert_eq(blocks.length(), 6)
  assert_true(blocks[0] is @wxmd.Heading(1, _))
  assert_true(blocks[1] is @wxmd.Heading(2, _))
  assert_true(blocks[2] is @wxmd.Heading(3, _))
  assert_true(blocks[3] is @wxmd.Heading(4, _))
  assert_true(blocks[4] is @wxmd.Heading(5, _))
  assert_true(blocks[5] is @wxmd.Heading(6, _))
}

///|
test "ATX headings strip optional closing hashes and require space" {
  let blocks = @wxmd.parse_markdown("## 标题居中 ##\n#not-a-heading")
  assert_eq(blocks.length(), 2)
  assert_true(blocks[0] is @wxmd.Heading(2, _))
  assert_true(blocks[1] is @wxmd.Paragraph(_))
  let html = @wxmd.compile_with_theme("## 标题居中 ##", "classic")
  assert_true(html.contains("标题居中"))
  assert_true(!html.contains("##"))
}

///|
test "empty and whitespace-only markdown compiles safely" {
  assert_eq(@wxmd.parse_markdown("").length(), 0)
  assert_eq(@wxmd.parse_markdown("   \n\r\n\t  ").length(), 0)
  let html = @wxmd.compile_with_theme("", "classic")
  assert_true(html.has_prefix("<section style="))
  assert_true(html.has_suffix("</section>"))
}

///|
test "CRLF Windows line endings parse identically to LF" {
  let lf = @wxmd.parse_markdown("# A\n\nPara\n\n- item 1\n- item 2")
  let crlf = @wxmd.parse_markdown("# A\r\n\r\nPara\r\n\r\n- item 1\r\n- item 2")
  assert_eq(lf, crlf)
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
test "nested inline styles bold inside highlight and italic inside bold" {
  let md = "==**高亮加粗**== 与 **粗体中的 *斜体* 文字**"
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(html.contains("<mark style="))
  assert_true(html.contains("<strong style="))
  assert_true(html.contains("<em style="))
  assert_true(html.contains("高亮加粗"))
}

///|
test "double-backtick inline code preserves inner single backticks" {
  let md = "在行内展示 `` `code` `` 语法。"
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(html.contains(">`code`</code>"))
}

///|
test "unclosed emphasis markers degrade gracefully to plain text" {
  let h1 = @wxmd.compile_with_theme("未闭合的 *星号", "classic")
  let h2 = @wxmd.compile_with_theme("未闭合的 **双星号", "classic")
  let h3 = @wxmd.compile_with_theme("未闭合的 ==高亮", "classic")
  assert_true(h1.contains("*星号") && !h1.contains("<em "))
  assert_true(h2.contains("**双星号") && !h2.contains("<strong "))
  assert_true(h3.contains("==高亮") && !h3.contains("<mark "))
}

///|
test "backslash escape preserves literal markdown symbols" {
  let md = "\\*not italic\\* and \\`not code\\` and \\[literal\\]"
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(!html.contains("<em style="))
  assert_true(!html.contains("<code style="))
  assert_true(html.contains("*not italic*"))
  assert_true(html.contains("[literal]"))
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
test "reference-style links resolve case-insensitively and hide definitions" {
  let md = "查看 [官方文档][MB] 和 [包仓库][cakes]。\n\n[mb]: https://www.moonbitlang.cn\n[CAKES]: https://mooncakes.io"
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(html.contains("[1]"))
  assert_true(html.contains("[2]"))
  assert_true(html.contains("https://www.moonbitlang.cn"))
  assert_true(html.contains("https://mooncakes.io"))
  assert_true(!html.contains("[mb]:"))
}

///|
test "collapsed reference links [MoonBit][] resolve properly" {
  let md = "试试 [MoonBit][] 语言。\n\n[moonbit]: https://www.moonbitlang.cn"
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(html.contains("[1]"))
  assert_true(html.contains("https://www.moonbitlang.cn"))
}

///|
test "shortcut reference links [MoonBit] resolve like official MoonBit README" {
  let md = "这里是 [MoonBit] 与 [文档]，未定义的 [普通方括号] 保持原样。\n\n[Moonbit]: https://www.moonbitlang.cn\n[文档]: https://docs.moonbitlang.com/zh-cn/"
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(html.contains("[1]"))
  assert_true(html.contains("[2]"))
  assert_true(html.contains("[普通方括号]"))
  assert_true(html.contains("https://www.moonbitlang.cn"))
  assert_true(html.contains("https://docs.moonbitlang.com/zh-cn/"))
}

///|
test "links with balanced parentheses inside URLs parse completely" {
  let md = "参考 [Markdown 维基](https://en.wikipedia.org/wiki/Markdown_(markup))。"
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(html.contains("https://en.wikipedia.org/wiki/Markdown_(markup)"))
  assert_true(html.contains("[1]"))
}

///|
test "autolinks parse as external links and deduplicate with inline links" {
  let md = "请访问 <https://mooncakes.io> 以及 [包仓库](https://mooncakes.io)。"
  let html = @wxmd.compile_with_theme(md, "emerald")
  assert_true(html.contains("[1]"))
  assert_true(!html.contains("[2]"))
  assert_true(html.contains("https://mooncakes.io"))
}

///|
test "relative links do not become external footnotes" {
  let md = "查看 [本地文档](./guide.md)"
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(html.contains("<a href=\"./guide.md\""))
  assert_true(!html.contains("参考链接"))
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
test "block dangerous javascript vbscript and data:text/html URLs" {
  let md = "[x1](javascript:alert(1)) [x2](vbscript:msgbox(1)) [x3](data:text/html,<script>1</script>) <script>alert(1)</script>"
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(!html.contains("javascript:alert"))
  assert_true(!html.contains("vbscript:msgbox"))
  assert_true(!html.contains("data:text/html"))
  assert_true(!html.contains("<script>"))
  assert_true(html.contains("&lt;script&gt;"))
}

///|
test "allow safe data:image/ URIs in images" {
  let md = "![inline pixel](data:image/png;base64,iVBORw0KGgo=)"
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(html.contains("data:image/png;base64,iVBORw0KGgo="))
  assert_true(html.contains("<img src="))
}

///|
test "YAML frontmatter parses metadata and renders header card" {
  let md = "---\ntitle: \"测试标题\"\nauthor: 'Allmlhy'\ndate: 2026-12-23\ndescription: 摘要别名\n---\n\n正文内容"
  let doc = @wxmd.parse_document(md)
  assert_true(doc.frontmatter is Some(_))
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(html.contains("测试标题"))
  assert_true(html.contains("作者：Allmlhy"))
  assert_true(html.contains("2026-12-23"))
  assert_true(html.contains("摘要别名"))
  assert_true(!html.contains("author:"))
}

///|
test "leading horizontal rule without YAML keys is not treated as frontmatter" {
  let md = "---\n\n# 正常标题"
  let doc = @wxmd.parse_document(md)
  assert_true(doc.frontmatter is None)
  assert_true(doc.blocks[0] is @wxmd.Divider)
}

///|
test "explicit [TOC] and [[TOC]] blocks generate table of contents" {
  let md = "[TOC]\n\n# 标题一\n## 章节二\n### 小节三\n#### 不纳入目录"
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(html.contains("文章目录"))
  assert_true(html.contains("标题一"))
  assert_true(html.contains("章节二"))
  assert_true(html.contains("小节三"))
  assert_true(@wxmd.parse_markdown("[[TOC]]")[0] is @wxmd.Toc)
}

///|
test "include_toc option avoids duplicating explicit [TOC] block" {
  let md = "[TOC]\n\n# 第一章\n## 第二节"
  let opts : @wxmd.RenderOptions = {
    ..@wxmd.RenderOptions::default(),
    include_toc: true,
  }
  let html = @wxmd.compile_wechat(md, opts)
  // Only one TOC header should appear
  let parts = html.split("文章目录").collect()
  assert_eq(parts.length(), 2)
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
test "apply_cjk_spacing handles mixed CJK numbers and punctuation" {
  assert_eq(
    @wxmd.apply_cjk_spacing("使用MoonBit写代码"),
    "使用 MoonBit 写代码",
  )
  assert_eq(@wxmd.apply_cjk_spacing("第2026届比赛"), "第 2026 届比赛")
  assert_eq(
    @wxmd.apply_cjk_spacing("已有 空格 不重复"),
    "已有 空格 不重复",
  )
  assert_eq(@wxmd.apply_cjk_spacing("中文，标点。"), "中文，标点。")
  assert_eq(@wxmd.apply_cjk_spacing("a"), "a")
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
test "nested bullet and ordered lists support multi-level indentation" {
  let md = "- 一级 A\n  - 二级 A1\n    - 三级 A1a\n  - 二级 A2\n- 一级 B\n\n1. 步骤一\n  1. 子步骤 1\n2. 步骤二"
  let blocks = @wxmd.parse_markdown(md)
  assert_eq(blocks.length(), 2)
  assert_true(blocks[0] is @wxmd.BulletList(_))
  assert_true(blocks[1] is @wxmd.OrderedList(_))
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(html.contains("二级 A1"))
  assert_true(html.contains("三级 A1a"))
  assert_true(html.contains("子步骤 1"))
}

///|
test "bullet list supports dash star and plus markers" {
  let md = "* 项一\n+ 项二\n- 项三"
  let blocks = @wxmd.parse_markdown(md)
  assert_eq(blocks.length(), 1)
  match blocks[0] {
    @wxmd.BulletList(items) => assert_eq(items.length(), 3)
    _ => assert_true(false)
  }
}

///|
test "tilde fences and 4-backtick fences containing triple backticks" {
  let md = "~~~~markdown\n```moonbit\nlet x = 1\n```\n~~~~"
  let blocks = @wxmd.parse_markdown(md)
  assert_eq(blocks.length(), 1)
  match blocks[0] {
    @wxmd.CodeBlock(lang, code) => {
      assert_eq(lang, "markdown")
      assert_true(code.contains("```moonbit"))
    }
    _ => assert_true(false)
  }
}

///|
test "MoonBit doc fence attributes like moonbit nocheck show clean header badge" {
  let md = "```moonbit nocheck\npub fn demo() -> Unit { () }\n```"
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(html.contains(">moonbit</span>"))
  assert_true(!html.contains("nocheck"))
  assert_true(html.contains("<span style=\"color:#f472b6;\">pub</span>"))
}

///|
test "fenced code block highlights MoonBit syntax and escapes HTML generics" {
  let md = "```moonbit\n// greeting\npub fn hello(xs : Array[Int]) -> Bool {\n  xs.length() < 10 && xs.length() > 0\n}\n```"
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(html.contains("<span style=\"color:#f472b6;\">pub</span>"))
  assert_true(html.contains("<span style=\"color:#38bdf8;\">Array</span>"))
  assert_true(html.contains("&lt;"))
  assert_true(html.contains("&amp;&amp;"))
  assert_true(html.contains("&gt;"))
}

///|
test "syntax highlighter supports Rust Go Python JS SQL Bash and JSON" {
  let rs = @wxmd.highlight_code("rust", "pub async fn run() -> bool { true }")
  assert_true(rs.contains("<span style=\"color:#f472b6;\">async</span>"))

  let go = @wxmd.highlight_code("go", "func main() { defer cleanup() }")
  assert_true(go.contains("<span style=\"color:#f472b6;\">func</span>"))
  assert_true(go.contains("<span style=\"color:#f472b6;\">defer</span>"))

  let py = @wxmd.highlight_code("py", "# note\ndef add(a, b):\n  return 42")
  assert_true(py.contains("<span style=\"color:#94a3b8;\"># note</span>"))
  assert_true(py.contains("<span style=\"color:#f472b6;\">def</span>"))
  assert_true(py.contains("<span style=\"color:#fbbf24;\">42</span>"))

  let sql = @wxmd.highlight_code(
    "sql", "-- query\nSELECT * FROM t WHERE id = 1",
  )
  assert_true(sql.contains("<span style=\"color:#94a3b8;\">-- query</span>"))
  assert_true(sql.contains("<span style=\"color:#f472b6;\">SELECT</span>"))

  let sh = @wxmd.highlight_code("bash", "# run\nmoon test && git status")
  assert_true(sh.contains("<span style=\"color:#f472b6;\">moon</span>"))
  assert_true(sh.contains("<span style=\"color:#f472b6;\">git</span>"))

  let json = @wxmd.highlight_code("json", "{\"ok\": true, \"n\": 3}")
  assert_true(json.contains("<span style=\"color:#f472b6;\">true</span>"))
  assert_true(json.contains("<span style=\"color:#fbbf24;\">3</span>"))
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
test "GFM table handles alignments escaped pipes and inline styles" {
  let md = "| 表达式 | 对齐 | 说明 |\n|:---|:---:|---:|\n| `a \\| b` | **居中** | 100% |"
  let html = @wxmd.compile_with_theme(md, "emerald")
  assert_true(html.contains("<table style="))
  assert_true(html.contains("text-align:left;"))
  assert_true(html.contains("text-align:center;"))
  assert_true(html.contains("text-align:right;"))
  assert_true(html.contains("a | b"))
  assert_true(html.contains("<strong style="))
}

///|
test "multi-paragraph blockquote and nested list inside blockquote" {
  let md = "> 第一段引用\n>\n> - 引用列表 A\n> - 引用列表 B"
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(html.contains("<blockquote style="))
  assert_true(html.contains("第一段引用"))
  assert_true(html.contains("<ul style="))
  assert_true(html.contains("引用列表 A"))
}

///|
test "GitHub callouts support uppercase and lowercase markers" {
  for
    pair in [
      ("[!NOTE]", "说明 NOTE"),
      ("[!tip]", "提示 TIP"),
      ("[!WARNING]", "注意 WARNING"),
      ("[!important]", "重要 IMPORTANT"),
    ] {
    let md = "> " + pair.0 + "\n> 提示正文"
    let html = @wxmd.compile_with_theme(md, "classic")
    assert_true(html.contains(pair.1))
  }
}

///|
test "task list renders checked uppercase X and unchecked glyphs" {
  let md = "- [x] 小写完成\n- [X] 大写完成\n- [ ] 待办事项"
  let html = @wxmd.compile_with_theme(md, "ink")
  assert_true(html.contains("&#9745;"))
  assert_true(html.contains("&#9744;"))
  assert_true(html.contains("大写完成"))
}

///|
test "divider supports dashes stars and underscores" {
  for d in ["---", "***", "___", "- - -"] {
    let blocks = @wxmd.parse_markdown(d)
    assert_eq(blocks.length(), 1)
    assert_true(blocks[0] is @wxmd.Divider)
  }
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
test "all 6 builtin themes resolve and custom hex accent rejects CSS injection" {
  assert_eq(@wxmd.builtin_themes().length(), 6)
  for id in ["classic", "emerald", "ink", "amber", "violet", "rose"] {
    assert_eq(@wxmd.get_theme(id).id, id)
  }
  assert_eq(@wxmd.get_theme("unknown").id, "classic")

  assert_true(@wxmd.is_valid_hex_color("#ff6600"))
  assert_true(@wxmd.is_valid_hex_color("#09f"))
  assert_true(!@wxmd.is_valid_hex_color("red;background:url(x)"))
  assert_true(!@wxmd.is_valid_hex_color("#12345"))
  assert_true(!@wxmd.is_valid_hex_color("#gggggg"))

  let injected : @wxmd.RenderOptions = {
    ..@wxmd.RenderOptions::default(),
    custom_accent: "#fff;color:red",
  }
  let safe_html = @wxmd.compile_wechat("# 安全回退", injected)
  assert_true(!safe_html.contains(";color:red"))
  assert_true(safe_html.contains("#2563eb"))
}

///|
test "custom valid hex accent overrides heading border and inline code color" {
  let opts : @wxmd.RenderOptions = {
    ..@wxmd.RenderOptions::default(),
    custom_accent: "#ff0088",
  }
  let html = @wxmd.compile_wechat("# 自定义颜色\n\n`code`", opts)
  assert_true(html.contains("#ff0088"))
}

///|
test "linter WX001 flags code lines longer than 72 chars" {
  let md = "```moonbit\nlet a = \"012345678901234567890123456789012345678901234567890123456789012345\"\n```"
  let diags = @wxmd.lint_wechat(md)
  assert_eq(diags.length(), 1)
  assert_eq(diags[0].code, "WX001")
  assert_eq(diags[0].line, 2)
}

///|
test "linter WX002 flags unlabeled fenced code blocks" {
  let md = "```\nlet x = 1\n```"
  let diags = @wxmd.lint_wechat(md)
  assert_eq(diags.length(), 1)
  assert_eq(diags[0].code, "WX002")
}

///|
test "linter WX003 flags script style and iframe tags outside code" {
  let md = "<script>1</script>\n<style>a{}</style>\n<iframe src=\"x\"></iframe>"
  let diags = @wxmd.lint_wechat(md)
  assert_eq(diags.length(), 3)
  assert_eq(diags[0].code, "WX003")
  assert_eq(diags[1].code, "WX003")
  assert_eq(diags[2].code, "WX003")
}

///|
test "linter WX004 flags H5 and H6 headings" {
  let diags = @wxmd.lint_wechat("##### H5\n###### H6")
  assert_eq(diags.length(), 2)
  assert_eq(diags[0].code, "WX004")
  assert_eq(diags[1].code, "WX004")
}

///|
test "linter WX005 WX006 WX007 validate image links and alt text" {
  let d1 = @wxmd.lint_wechat("![封面]()")
  assert_eq(d1.length(), 1)
  assert_eq(d1[0].code, "WX005")

  let d2 = @wxmd.lint_wechat("![](http://example.com/a.png)")
  assert_eq(d2.length(), 2)
  assert_eq(d2[0].code, "WX006")
  assert_eq(d2[1].code, "WX007")
}

///|
test "linter WX008 flags empty link URLs" {
  let diags = @wxmd.lint_wechat("| 13 | [13 样例代码]() |")
  assert_eq(diags.length(), 1)
  assert_eq(diags[0].code, "WX008")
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
test "linter WX010 flags missing reference link definitions" {
  let diags = @wxmd.lint_wechat("请看 [未定义引用][missing_id]。")
  assert_eq(diags.length(), 1)
  assert_eq(diags[0].code, "WX010")
  assert_true(diags[0].message.contains("missing_id"))
}

///|
test "linter ignores HTML tags safely quoted inside inline code" {
  let md = "微信公众号会过滤 `<style>`、`<script>` 和 `<iframe>` 标签。"
  let diags = @wxmd.lint_wechat(md)
  assert_eq(diags.length(), 0)
}

///|
test "linter skips frontmatter delimiter lines cleanly" {
  let md = "---\ntitle: 正常文章\nauthor: Allmlhy\n---\n\n## 章节\n\n正文。"
  let diags = @wxmd.lint_wechat(md)
  assert_eq(diags.length(), 0)
}

///|
test "article statistics count CJK English headings code links and images" {
  let md = "# 标题\n\n这是 MoonBit 测试文本，见 [官网](https://www.moonbitlang.cn) 与 ![图](https://a.com/1.png)。\n\n```moonbit\nlet a = 1\n```"
  let stats = @wxmd.analyze_article(md)
  assert_eq(stats.headings, 1)
  assert_eq(stats.code_blocks, 1)
  assert_eq(stats.links, 1)
  assert_eq(stats.images, 1)
  assert_true(stats.cjk_chars >= 12)
  assert_true(stats.english_words >= 4)
  assert_eq(stats.read_minutes, 1)
}

///|
test "empty article statistics report zero reading time" {
  let stats = @wxmd.analyze_article("")
  assert_eq(stats.total_words, 0)
  assert_eq(stats.read_minutes, 0)
}

///|
test "JS exports clamp font sizes and escape JSON special chars" {
  let small = @wxmd.render_wechat_html("# A\n\nbody", "classic", true, true, 5)
  assert_true(small.contains("font-size:13px;"))
  let large = @wxmd.render_wechat_html("# A\n\nbody", "classic", true, true, 99)
  assert_true(large.contains("font-size:20px;"))

  let lint_json = @wxmd.lint_json("引用 [x][bad\"id\\test]")
  assert_true(lint_json.contains("\\\""))
  assert_true(lint_json.contains("\\\\"))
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

///|
test "nested and styled links are diagnosed once" {
  let d = @wxmd.lint_wechat(
    "**[示例]()** 和 ==~~[空]()~~==\n\n*![图](http://a.cn/x)*",
  )
  assert_eq(d.length(), 3)
  assert_eq(d[0].code, "WX008")
  assert_eq(d[1].code, "WX008")
  assert_eq(d[2].code, "WX006")
  assert_eq(d[2].line, 3)
}

///|
test "paragraph offsets preserve missing reference lines across emoji and CRLF" {
  let md = "😀 第一行\r\n第二行\r\n[点我][missing]"
  assert_eq(@wxmd.parse_document(md).missing_refs[0].0, 3)
  assert_eq(@wxmd.lint_wechat(md)[0].line, 3)
}

///|
test "multi-line bold and removed definitions preserve resource lines" {
  let md = "前言\n[id]: https://example.org\n**第一行\n[空]() [文][missing]**"
  let d = @wxmd.lint_wechat(md)
  assert_eq(d.length(), 2)
  assert_eq(d[0].line, 4)
  assert_eq(d[1].line, 4)
}

///|
test "quoted list and table diagnostics are in source order" {
  let md = "> [说明][none]\n\n- [空]()\n  - ![图](../a.png)\n\n|项目|\n|---|\n|[地址]()|"
  let d = @wxmd.lint_wechat(md)
  assert_eq(d.length(), 4)
  assert_eq(d[0].line, 1)
  assert_eq(d[1].line, 3)
  assert_eq(d[2].line, 4)
  assert_eq(d[3].line, 8)
}

///|
test "reference images resolve definitions and keep the usage line" {
  let md = "正文\n![封面][pic]\n\n[pic]: http://example.org/p.png \"题图\""
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_true(html.contains("<img src=\"http://example.org/p.png\""))
  assert_true(!html.contains("参考链接"))
  let d = @wxmd.lint_wechat(md)
  assert_eq(d.length(), 1)
  assert_eq(d[0].code, "WX006")
  assert_eq(d[0].line, 2)
}

///|
test "shortcut and collapsed image references" {
  let md = "![图][] ![图]\n\n[图]: https://example.org/a.png"
  assert_eq(@wxmd.analyze_article(md).images, 2)
  assert_eq(@wxmd.analyze_article(md).links, 0)
}

///|
test "missing reference image reports only one WX010" {
  let d = @wxmd.lint_wechat("![图][missing]")
  assert_eq(d.length(), 1)
  assert_eq(d[0].code, "WX010")
}

///|
test "WX011 warns on local images but accepts hosted and embedded ones" {
  let d = @wxmd.lint_wechat(
    "![图](./a.png) ![图](https://a.cn/x) ![图](data:image/png;base64,AA==)",
  )
  assert_eq(d.length(), 1)
  assert_eq(d[0].code, "WX011")
}

///|
test "inline and fenced examples do not create resource warnings" {
  assert_eq(
    @wxmd.lint_wechat("`[空]()`\n\n~~~md\n![图片](local.png)\n~~~").length(),
    0,
  )
}

///|
test "bare URL punctuation and optional link titles share a footnote" {
  let md = "参考：https://example.org/a_(b)。[参考](https://example.org/a_(b) \"题目\")"
  let html = @wxmd.compile_with_theme(md, "classic")
  assert_eq(@wxmd.analyze_article(md).links, 2)
  assert_true(html.contains("[1]"))
  assert_true(!html.contains("[2]"))
  assert_true(!html.contains("题目"))
}

///|
test "bare URL ignores code and embedded words" {
  let md = "`https://a.cn` xhttps://a.cn (https://a.cn)."
  assert_eq(@wxmd.analyze_article(md).links, 1)
}

///|
test "combined diagnostics match individual exports" {
  let md = "## 文章\n\n**[示例]()**"
  let expected = "{\"stats\":" +
    @wxmd.analyze_json(md) +
    ",\"diagnostics\":" +
    @wxmd.lint_json(md) +
    "}"
  assert_eq(@wxmd.inspect_article_json(md), expected)
}
