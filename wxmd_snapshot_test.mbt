///|
test "snapshot: parse_inlines rich formatting AST" {
  let inlines = @wxmd.parse_inlines(
    "**粗体** *斜体* ==高亮== `code` [官网](https://www.moonbitlang.cn)",
  )
  debug_inspect(
    inlines,
    content=(
      #|[
      #|  Bold([Text("粗体")]),
      #|  Text(" "),
      #|  Italic([Text("斜体")]),
      #|  Text(" "),
      #|  Highlight([Text("高亮")]),
      #|  Text(" "),
      #|  Code("code"),
      #|  Text(" "),
      #|  Link("官网", "https://www.moonbitlang.cn"),
      #|]
    ),
  )
}

///|
test "snapshot: parse_document frontmatter and shortcut refs" {
  let md =
    #|---
    #|title: 实战演示
    #|author: Allmlhy
    #|---
    #|
    #|欢迎访问 [MoonBit]！
    #|
    #|[Moonbit]: https://www.moonbitlang.cn
  debug_inspect(
    @wxmd.parse_document(md),
    content=(
      #|{
      #|  frontmatter: Some({ title: "实战演示", author: "Allmlhy", date: "", theme: "", summary: "" }),
      #|  blocks: [
      #|    Paragraph(
      #|      [
      #|        Text("欢迎访问 "),
      #|        Link("MoonBit", "https://www.moonbitlang.cn"),
      #|        Text("！"),
      #|      ],
      #|    ),
      #|  ],
      #|  missing_refs: [],
      #|}
    ),
  )
}

///|
test "snapshot: parse_markdown nested list AST" {
  let md =
    #|- 主项
    #|  - 子项 A
    #|  - 子项 B
  debug_inspect(
    @wxmd.parse_markdown(md),
    content=(
      #|[
      #|  BulletList(
      #|    [
      #|      {
      #|        content: [Text("主项")],
      #|        children: [
      #|          BulletList(
      #|            [
      #|              { content: [Text("子项 A")], children: [] },
      #|              { content: [Text("子项 B")], children: [] },
      #|            ],
      #|          ),
      #|        ],
      #|      },
      #|    ],
      #|  ),
      #|]
    ),
  )
}

///|
test "snapshot: highlight_code MoonBit inline spans" {
  let code =
    #|// demo
    #|pub fn add(x : Int, y : Int) -> Int { x + y }
  inspect(
    @wxmd.highlight_code("moonbit", code),
    content=(
      #|<span style="color:#94a3b8;">// demo</span>
      #|<span style="color:#f472b6;">pub</span> <span style="color:#f472b6;">fn</span> add(x : <span style="color:#38bdf8;">Int</span>, y : <span style="color:#38bdf8;">Int</span>) -&gt; <span style="color:#38bdf8;">Int</span> { x + y }
    ),
  )
}

///|
test "snapshot: highlight_code Python inline spans" {
  let code =
    #|# demo
    #|def f(x): return "ok"
  inspect(
    @wxmd.highlight_code("python", code),
    content=(
      #|<span style="color:#94a3b8;"># demo</span>
      #|<span style="color:#f472b6;">def</span> f(x): <span style="color:#f472b6;">return</span> <span style="color:#a5d6ff;">&quot;ok&quot;</span>
    ),
  )
}

///|
test "snapshot: compile_wechat heading paragraph and footnote HTML" {
  let md =
    #|## 小节
    #|
    #|阅读 [MoonBit 官网](https://www.moonbitlang.cn)。
  inspect(
    @wxmd.compile_with_theme(md, "emerald"),
    content=(
      #|<section style="font-family:-apple-system, BlinkMacSystemFont, 'PingFang SC', 'Hiragino Sans GB', 'Microsoft YaHei', sans-serif;color:#2c3e50;padding:4px 2px;"><h2 style="font-size:19px;font-weight:700;line-height:1.4;color:#111827;margin:22px 0 12px;padding-left:10px;border-left:4px solid #07c160;">小节</h2><p style="font-size:15px;line-height:1.8;color:#2c3e50;margin:0 0 14px;letter-spacing:0.02em;word-break:break-word;">阅读 <span style="color:#07c160;border-bottom:1px solid #07c160;padding-bottom:1px;">MoonBit 官网</span><sup style="color:#07c160;font-size:11px;font-weight:600;margin-left:2px;">[1]</sup>。</p><section style="margin-top:28px;padding-top:14px;border-top:1px dashed #d1fae5;"><p style="font-size:14px;font-weight:700;color:#111827;margin:0 0 10px;">参考链接</p><p style="font-size:12px;line-height:1.7;color:#6b7280;margin:0 0 6px;word-break:break-all;"><span style="color:#07c160;font-weight:700;margin-right:6px;">[1]</span>MoonBit 官网：https://www.moonbitlang.cn</p></section></section>
    ),
  )
}

///|
test "snapshot: compile_wechat callout box HTML" {
  let md =
    #|> [!TIP]
    #|> 粘贴到公众号保留全部内联样式。
  inspect(
    @wxmd.compile_with_theme(md, "classic"),
    content=(
      #|<section style="font-family:-apple-system, BlinkMacSystemFont, 'PingFang SC', 'Hiragino Sans GB', 'Microsoft YaHei', sans-serif;color:#262626;padding:4px 2px;"><section style="margin:16px 0;padding:12px 16px;background:#ecfdf5;border-left:4px solid #059669;border-radius:0 8px 8px 0;"><p style="margin:0 0 8px;font-size:13px;font-weight:700;color:#059669;">提示 TIP</p><p style="font-size:15px;line-height:1.8;color:#262626;margin:0 0 14px;letter-spacing:0.02em;word-break:break-word;">粘贴到公众号保留全部内联样式。</p></section></section>
    ),
  )
}

///|
test "snapshot: compile_wechat table HTML" {
  let md =
    #|| 列A | 列B |
    #||:---|---:|
    #|| 左 | 右 |
  inspect(
    @wxmd.compile_with_theme(md, "classic"),
    content=(
      #|<section style="font-family:-apple-system, BlinkMacSystemFont, 'PingFang SC', 'Hiragino Sans GB', 'Microsoft YaHei', sans-serif;color:#262626;padding:4px 2px;"><section style="margin:16px 0;overflow-x:auto;"><table style="width:100%;border-collapse:collapse;font-size:14px;line-height:1.6;"><thead><tr><th style="padding:8px 12px;text-align:left;background:#f1f5f9;color:#0f172a;font-weight:700;border:1px solid #e2e8f0;">列A</th><th style="padding:8px 12px;text-align:right;background:#f1f5f9;color:#0f172a;font-weight:700;border:1px solid #e2e8f0;">列B</th></tr></thead><tbody><tr style="background:#ffffff;"><td style="padding:8px 12px;text-align:left;color:#262626;border:1px solid #e2e8f0;">左</td><td style="padding:8px 12px;text-align:right;color:#262626;border:1px solid #e2e8f0;">右</td></tr></tbody></table></section></section>
    ),
  )
}

///|
test "snapshot: compile_wechat TOC and reading meta HTML" {
  let md =
    #|# 第一章
    #|## 第二节
    #|正文测试
  let opts : @wxmd.RenderOptions = {
    ..@wxmd.RenderOptions::default(),
    include_toc: true,
    show_reading_meta: true,
  }
  inspect(
    @wxmd.compile_wechat(md, opts),
    content=(
      #|<section style="font-family:-apple-system, BlinkMacSystemFont, 'PingFang SC', 'Hiragino Sans GB', 'Microsoft YaHei', sans-serif;color:#262626;padding:4px 2px;"><section style="margin:0 0 18px;padding:8px 12px;background:#f8fafc;border-radius:6px;font-size:12px;color:#64748b;">全文约 <strong style="color:#0f172a;">10</strong> 字 &middot; 预计阅读 <strong style="color:#2563eb;">1</strong> 分钟</section><section style="margin:0 0 20px;padding:14px 16px;background:#f8fafc;border:1px solid #e2e8f0;border-radius:8px;"><p style="margin:0 0 8px;font-size:13px;font-weight:700;color:#2563eb;letter-spacing:0.04em;">文章目录</p><p style="margin:3px 0;padding-left:0px;font-size:13px;line-height:1.6;font-weight:700;color:#262626;"><span style="color:#2563eb;margin-right:6px;">&#8226;</span>第一章</p><p style="margin:3px 0;padding-left:14px;font-size:13px;line-height:1.6;font-weight:500;color:#262626;"><span style="color:#2563eb;margin-right:6px;">&#8226;</span>第二节</p></section><h1 style="font-size:22px;font-weight:700;line-height:1.4;color:#0f172a;margin:24px 0 14px;padding-bottom:8px;border-bottom:2px solid #2563eb;">第一章</h1><h2 style="font-size:19px;font-weight:700;line-height:1.4;color:#0f172a;margin:22px 0 12px;padding-left:10px;border-left:4px solid #2563eb;">第二节</h2><p style="font-size:15px;line-height:1.8;color:#262626;margin:0 0 14px;letter-spacing:0.02em;word-break:break-word;">正文测试</p></section>
    ),
  )
}

///|
test "snapshot: lint_wechat structured diagnostics" {
  let md =
    #|##### 过深标题
    #|
    #|[空链接]()
  debug_inspect(
    @wxmd.lint_wechat(md),
    content=(
      #|[
      #|  {
      #|    level: "warning",
      #|    code: "WX004",
      #|    line: 1,
      #|    message: "使用了 H5/H6 过深层级标题，手机端不易区分层级，建议控制在 H1–H3",
      #|  },
      #|  { level: "error", code: "WX008", line: 3, message: "超链接地址为空" },
      #|]
    ),
  )
}

///|
test "snapshot: analyze_article metrics" {
  let md =
    #|# MoonBit 教程
    #|
    #|使用 MoonBit 编写代码。
    #|
    #|```moonbit
    #|let x = 1
    #|```
  debug_inspect(
    @wxmd.analyze_article(md),
    content=(
      #|{
      #|  cjk_chars: 8,
      #|  english_words: 6,
      #|  total_words: 14,
      #|  read_minutes: 1,
      #|  headings: 1,
      #|  code_blocks: 1,
      #|  links: 0,
      #|  images: 0,
      #|}
    ),
  )
}

///|
test "snapshot: list_themes_json output" {
  inspect(
    @wxmd.list_themes_json(),
    content=(
      #|[{"id":"classic","name":"极简蓝","description":"清爽现代，适合技术教程、开源项目与工程复盘","accent":"#2563eb"},{"id":"emerald","name":"翠绿清新","description":"微信原生气质，适合日常科普、效率工具与公众号推文","accent":"#07c160"},{"id":"ink","name":"墨韵书卷","description":"沉稳衬线风，适合深度长文、书评与人文随笔","accent":"#7c2d12"},{"id":"amber","name":"暖橙活力","description":"明快醒目，适合产品更新日志、活动宣发与周报总结","accent":"#ea580c"},{"id":"violet","name":"极客暗紫","description":"高辨识度科技感，适合 AI 前沿、算法解读与硬核架构","accent":"#7c3aed"},{"id":"rose","name":"典雅莓红","description":"精致杂志感，适合设计分享、人物访谈与精选合集","accent":"#e11d48"}]
    ),
  )
}
