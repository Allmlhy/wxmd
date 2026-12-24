///|
priv struct FootnoteEntry {
  index : Int32
  label : String
  url : String
}

///|
priv struct TocEntry {
  level : Int32
  title : String
}

///|
priv struct RenderContext {
  theme : Theme
  opts : RenderOptions
  footnotes : Array[FootnoteEntry]
  toc_entries : Array[TocEntry]
}

///|
fn is_safe_url(url : String) -> Bool {
  let trimmed = trim_str(url)
  if trimmed == "" {
    return false
  }
  for c in trimmed.to_array() {
    if c.to_int() < 32 {
      return false
    }
  }
  let lower = to_lower_ascii(trimmed)
  if lower.has_prefix("javascript:") ||
    lower.has_prefix("vbscript:") ||
    (lower.has_prefix("data:") && !lower.has_prefix("data:image/")) {
    return false
  }
  true
}

///|
fn is_external_url(url : String) -> Bool {
  let lower = to_lower_ascii(url)
  lower.has_prefix("http://") || lower.has_prefix("https://")
}

///|
fn is_cjk(c : Char) -> Bool {
  let code = c.to_int()
  (code >= 0x4E00 && code <= 0x9FFF) || (code >= 0x3400 && code <= 0x4DBF)
}

///|
fn is_ascii_alnum(c : Char) -> Bool {
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9')
}

///|
/// Insert a single space between adjacent CJK characters and ASCII alphanumerics.
pub fn apply_cjk_spacing(s : String) -> String {
  let chars = s.to_array()
  if chars.length() < 2 {
    return s
  }
  let buf = StringBuilder()
  for i in 0..<chars.length() {
    let cur = chars[i]
    buf.write_char(cur)
    if i + 1 < chars.length() {
      let next = chars[i + 1]
      if (is_cjk(cur) && is_ascii_alnum(next)) ||
        (is_ascii_alnum(cur) && is_cjk(next)) {
        buf.write_char(' ')
      }
    }
  }
  buf.to_string()
}

///|
fn register_footnote(
  ctx : RenderContext,
  label : String,
  url : String,
) -> Int32 {
  for entry in ctx.footnotes {
    if entry.url == url {
      return entry.index
    }
  }
  let idx = ctx.footnotes.length() + 1
  ctx.footnotes.push({ index: idx, label, url, })
  idx
}

///|
fn plain_text_of_inlines(inlines : Array[Inline]) -> String {
  let buf = StringBuilder()
  for node in inlines {
    match node {
      Text(s) | Code(s) => buf.write_string(s)
      Bold(cs) | Italic(cs) | Strike(cs) | Highlight(cs) =>
        buf.write_string(plain_text_of_inlines(cs))
      Link(label, _) => buf.write_string(label)
      Image(alt, _) => buf.write_string(alt)
      HardBreak => buf.write_char(' ')
    }
  }
  buf.to_string()
}

///|
fn collect_toc(blocks : Array[Block], out : Array[TocEntry]) -> Unit {
  for b in blocks {
    match b {
      Heading(level, inlines) =>
        if level >= 1 && level <= 3 {
          out.push({ level, title: trim_str(plain_text_of_inlines(inlines)), })
        }
      _ => ()
    }
  }
}

///|
fn render_toc_box(ctx : RenderContext, buf : StringBuilder) -> Unit {
  if ctx.toc_entries.length() == 0 {
    return
  }
  let t = ctx.theme
  buf.write_string(
    "<section style=\"margin:0 0 20px;padding:14px 16px;background:",
  )
  buf.write_string(t.quote_bg)
  buf.write_string(";border:1px solid ")
  buf.write_string(t.border_color)
  buf.write_string(";border-radius:8px;\">")
  buf.write_string(
    "<p style=\"margin:0 0 8px;font-size:13px;font-weight:700;color:",
  )
  buf.write_string(t.accent)
  buf.write_string(";letter-spacing:0.04em;\">文章目录</p>")
  for entry in ctx.toc_entries {
    let indent = (entry.level - 1) * 14
    let weight = if entry.level == 1 { "700" } else { "500" }
    buf.write_string("<p style=\"margin:3px 0;padding-left:")
    buf.write_string(indent.to_string())
    buf.write_string("px;font-size:13px;line-height:1.6;font-weight:")
    buf.write_string(weight)
    buf.write_string(";color:")
    buf.write_string(t.text_color)
    buf.write_string(";\"><span style=\"color:")
    buf.write_string(t.accent)
    buf.write_string(";margin-right:6px;\">&#8226;</span>")
    buf.write_string(escape_html(entry.title))
    buf.write_string("</p>")
  }
  buf.write_string("</section>")
}

///|
fn render_frontmatter_header(
  theme : Theme,
  fm : Frontmatter,
  buf : StringBuilder,
) -> Unit {
  if fm.title == "" && fm.author == "" && fm.date == "" && fm.summary == "" {
    return
  }
  buf.write_string(
    "<section style=\"margin:0 0 20px;padding:16px 18px;background:",
  )
  buf.write_string(theme.accent_soft)
  buf.write_string(";border-radius:10px;border-left:4px solid ")
  buf.write_string(theme.accent)
  buf.write_string(";\">")
  if fm.title != "" {
    buf.write_string(
      "<p style=\"margin:0 0 6px;font-size:20px;font-weight:700;color:",
    )
    buf.write_string(theme.heading_color)
    buf.write_string(";line-height:1.4;\">")
    buf.write_string(escape_html(fm.title))
    buf.write_string("</p>")
  }
  if fm.author != "" || fm.date != "" {
    buf.write_string("<p style=\"margin:0 0 6px;font-size:12px;color:")
    buf.write_string(theme.muted_color)
    buf.write_string(";\">")
    if fm.author != "" {
      buf.write_string("作者：")
      buf.write_string(escape_html(fm.author))
    }
    if fm.author != "" && fm.date != "" {
      buf.write_string(" &middot; ")
    }
    if fm.date != "" {
      buf.write_string(escape_html(fm.date))
    }
    buf.write_string("</p>")
  }
  if fm.summary != "" {
    buf.write_string(
      "<p style=\"margin:4px 0 0;font-size:13px;line-height:1.65;color:",
    )
    buf.write_string(theme.text_color)
    buf.write_string(";\">")
    buf.write_string(escape_html(fm.summary))
    buf.write_string("</p>")
  }
  buf.write_string("</section>")
}

///|
fn render_reading_meta_bar(
  theme : Theme,
  stats : ArticleStats,
  buf : StringBuilder,
) -> Unit {
  buf.write_string(
    "<section style=\"margin:0 0 18px;padding:8px 12px;background:",
  )
  buf.write_string(theme.quote_bg)
  buf.write_string(";border-radius:6px;font-size:12px;color:")
  buf.write_string(theme.muted_color)
  buf.write_string(";\">全文约 <strong style=\"color:")
  buf.write_string(theme.heading_color)
  buf.write_string(";\">")
  buf.write_string(stats.total_words.to_string())
  buf.write_string("</strong> 字 &middot; 预计阅读 <strong style=\"color:")
  buf.write_string(theme.accent)
  buf.write_string(";\">")
  buf.write_string(stats.read_minutes.to_string())
  buf.write_string("</strong> 分钟</section>")
}

///|
fn render_inlines(
  ctx : RenderContext,
  inlines : Array[Inline],
  buf : StringBuilder,
) -> Unit {
  let t = ctx.theme
  for node in inlines {
    match node {
      Text(s) => {
        let content = if ctx.opts.auto_cjk_spacing {
          apply_cjk_spacing(s)
        } else {
          s
        }
        buf.write_string(escape_html(content))
      }
      Bold(children) => {
        buf.write_string("<strong style=\"font-weight:700;color:")
        buf.write_string(t.heading_color)
        buf.write_string(";\">")
        render_inlines(ctx, children, buf)
        buf.write_string("</strong>")
      }
      Italic(children) => {
        buf.write_string("<em style=\"font-style:italic;color:")
        buf.write_string(t.text_color)
        buf.write_string(";\">")
        render_inlines(ctx, children, buf)
        buf.write_string("</em>")
      }
      Strike(children) => {
        buf.write_string("<del style=\"text-decoration:line-through;color:")
        buf.write_string(t.muted_color)
        buf.write_string(";\">")
        render_inlines(ctx, children, buf)
        buf.write_string("</del>")
      }
      Highlight(children) => {
        buf.write_string("<mark style=\"background:")
        buf.write_string(t.highlight_bg)
        buf.write_string(";color:")
        buf.write_string(t.highlight_text)
        buf.write_string(";padding:1px 5px;border-radius:3px;\">")
        render_inlines(ctx, children, buf)
        buf.write_string("</mark>")
      }
      Code(s) => {
        buf.write_string("<code style=\"font-family:")
        buf.write_string(t.mono_font)
        buf.write_string(
          ";font-size:0.9em;padding:2px 6px;margin:0 2px;border-radius:4px;background:",
        )
        buf.write_string(t.inline_code_bg)
        buf.write_string(";color:")
        buf.write_string(t.inline_code_text)
        buf.write_string(";\">")
        buf.write_string(escape_html(s))
        buf.write_string("</code>")
      }
      Link(label, url) =>
        if !is_safe_url(url) {
          buf.write_string(escape_html(label))
        } else if ctx.opts.convert_links_to_footnotes && is_external_url(url) {
          let idx = register_footnote(ctx, label, url)
          buf.write_string("<span style=\"color:")
          buf.write_string(t.accent)
          buf.write_string(";border-bottom:1px solid ")
          buf.write_string(t.accent)
          buf.write_string(";padding-bottom:1px;\">")
          buf.write_string(escape_html(label))
          buf.write_string("</span><sup style=\"color:")
          buf.write_string(t.accent)
          buf.write_string(
            ";font-size:11px;font-weight:600;margin-left:2px;\">[",
          )
          buf.write_string(idx.to_string())
          buf.write_string("]</sup>")
        } else {
          buf.write_string("<a href=\"")
          buf.write_string(escape_html(url))
          buf.write_string("\" style=\"color:")
          buf.write_string(t.accent)
          buf.write_string(";text-decoration:none;border-bottom:1px solid ")
          buf.write_string(t.accent)
          buf.write_string(";\">")
          buf.write_string(escape_html(label))
          buf.write_string("</a>")
        }
      Image(alt, url) =>
        if is_safe_url(url) {
          buf.write_string(
            "<figure style=\"margin:16px 0;text-align:center;\">",
          )
          buf.write_string("<img src=\"")
          buf.write_string(escape_html(url))
          buf.write_string("\" alt=\"")
          buf.write_string(escape_html(alt))
          buf.write_string(
            "\" style=\"max-width:100%;height:auto;border-radius:8px;display:block;margin:0 auto;\" />",
          )
          if trim_str(alt) != "" {
            buf.write_string(
              "<figcaption style=\"margin-top:8px;font-size:13px;color:",
            )
            buf.write_string(t.muted_color)
            buf.write_string(";\">")
            buf.write_string(escape_html(alt))
            buf.write_string("</figcaption>")
          }
          buf.write_string("</figure>")
        }
      HardBreak => buf.write_string("<br />")
    }
  }
}

///|
fn align_to_css(align : TableAlign) -> String {
  match align {
    Left => "left"
    Center => "center"
    Right => "right"
  }
}

///|
fn callout_meta(kind : CalloutKind) -> (String, String, String) {
  match kind {
    Note => ("说明 NOTE", "#2563eb", "#eff6ff")
    Tip => ("提示 TIP", "#059669", "#ecfdf5")
    Warning => ("注意 WARNING", "#d97706", "#fffbeb")
    Important => ("重要 IMPORTANT", "#7c3aed", "#f5f3ff")
  }
}

///|
fn render_blocks(
  ctx : RenderContext,
  blocks : Array[Block],
  buf : StringBuilder,
) -> Unit {
  let t = ctx.theme
  let fs = ctx.opts.font_size
  let lh = ctx.opts.line_height

  for block in blocks {
    match block {
      Heading(level, inlines) =>
        match level {
          1 => {
            buf.write_string("<h1 style=\"font-size:")
            buf.write_string((fs + 7).to_string())
            buf.write_string("px;font-weight:700;line-height:1.4;color:")
            buf.write_string(t.heading_color)
            buf.write_string(
              ";margin:24px 0 14px;padding-bottom:8px;border-bottom:2px solid ",
            )
            buf.write_string(t.accent)
            buf.write_string(";\">")
            render_inlines(ctx, inlines, buf)
            buf.write_string("</h1>")
          }
          2 => {
            buf.write_string("<h2 style=\"font-size:")
            buf.write_string((fs + 4).to_string())
            buf.write_string("px;font-weight:700;line-height:1.4;color:")
            buf.write_string(t.heading_color)
            buf.write_string(
              ";margin:22px 0 12px;padding-left:10px;border-left:4px solid ",
            )
            buf.write_string(t.accent)
            buf.write_string(";\">")
            render_inlines(ctx, inlines, buf)
            buf.write_string("</h2>")
          }
          3 => {
            buf.write_string("<h3 style=\"font-size:")
            buf.write_string((fs + 2).to_string())
            buf.write_string("px;font-weight:700;line-height:1.45;color:")
            buf.write_string(t.accent)
            buf.write_string(";margin:18px 0 10px;\">")
            render_inlines(ctx, inlines, buf)
            buf.write_string("</h3>")
          }
          _ => {
            buf.write_string("<h4 style=\"font-size:")
            buf.write_string((fs + 1).to_string())
            buf.write_string("px;font-weight:700;line-height:1.5;color:")
            buf.write_string(t.heading_color)
            buf.write_string(";margin:14px 0 8px;\">")
            render_inlines(ctx, inlines, buf)
            buf.write_string("</h4>")
          }
        }
      Paragraph(inlines) => {
        buf.write_string("<p style=\"font-size:")
        buf.write_string(fs.to_string())
        buf.write_string("px;line-height:")
        buf.write_string(lh)
        buf.write_string(";color:")
        buf.write_string(t.text_color)
        buf.write_string(
          ";margin:0 0 14px;letter-spacing:0.02em;word-break:break-word;\">",
        )
        render_inlines(ctx, inlines, buf)
        buf.write_string("</p>")
      }
      CodeBlock(lang, code) => {
        buf.write_string(
          "<section style=\"margin:16px 0;border-radius:8px;overflow:hidden;background:",
        )
        buf.write_string(t.code_bg)
        buf.write_string(";\">")
        if ctx.opts.show_mac_code_header {
          let norm = normalize_lang(lang)
          let label = if norm == "" { "code" } else { norm }
          buf.write_string(
            "<section style=\"display:flex;align-items:center;justify-content:space-between;padding:8px 12px;background:rgba(255,255,255,0.06);border-bottom:1px solid rgba(255,255,255,0.08);\">",
          )
          buf.write_string(
            "<span style=\"font-size:12px;letter-spacing:4px;\"><span style=\"color:#ff5f56;\">&#9679;</span><span style=\"color:#ffbd2e;\">&#9679;</span><span style=\"color:#27c93f;\">&#9679;</span></span>",
          )
          buf.write_string("<span style=\"font-family:")
          buf.write_string(t.mono_font)
          buf.write_string(
            ";font-size:11px;color:#94a3b8;text-transform:uppercase;\">",
          )
          buf.write_string(escape_html(label))
          buf.write_string("</span></section>")
        }
        buf.write_string(
          "<pre style=\"margin:0;padding:14px 16px;overflow-x:auto;font-family:",
        )
        buf.write_string(t.mono_font)
        buf.write_string(";font-size:13px;line-height:1.65;color:")
        buf.write_string(t.code_text)
        buf.write_string(";white-space:pre;\"><code>")
        buf.write_string(highlight_code(lang, code))
        buf.write_string("</code></pre></section>")
      }
      Blockquote(inner) => {
        buf.write_string(
          "<blockquote style=\"margin:16px 0;padding:12px 16px;background:",
        )
        buf.write_string(t.quote_bg)
        buf.write_string(";border-left:4px solid ")
        buf.write_string(t.accent)
        buf.write_string(";border-radius:0 6px 6px 0;color:")
        buf.write_string(t.muted_color)
        buf.write_string(";\">")
        render_blocks(ctx, inner, buf)
        buf.write_string("</blockquote>")
      }
      Callout(kind, inner) => {
        let (title, accent_color, bg_color) = callout_meta(kind)
        buf.write_string(
          "<section style=\"margin:16px 0;padding:12px 16px;background:",
        )
        buf.write_string(bg_color)
        buf.write_string(";border-left:4px solid ")
        buf.write_string(accent_color)
        buf.write_string(";border-radius:0 8px 8px 0;\">")
        buf.write_string(
          "<p style=\"margin:0 0 8px;font-size:13px;font-weight:700;color:",
        )
        buf.write_string(accent_color)
        buf.write_string(";\">")
        buf.write_string(title)
        buf.write_string("</p>")
        render_blocks(ctx, inner, buf)
        buf.write_string("</section>")
      }
      BulletList(items) => {
        buf.write_string(
          "<ul style=\"margin:4px 0 12px;padding-left:22px;color:",
        )
        buf.write_string(t.text_color)
        buf.write_string(";\">")
        for item in items {
          buf.write_string("<li style=\"font-size:")
          buf.write_string(fs.to_string())
          buf.write_string("px;line-height:")
          buf.write_string(lh)
          buf.write_string(";margin:4px 0;\">")
          render_inlines(ctx, item.content, buf)
          if item.children.length() > 0 {
            render_blocks(ctx, item.children, buf)
          }
          buf.write_string("</li>")
        }
        buf.write_string("</ul>")
      }
      OrderedList(items) => {
        buf.write_string(
          "<ol style=\"margin:4px 0 12px;padding-left:22px;color:",
        )
        buf.write_string(t.text_color)
        buf.write_string(";\">")
        for item in items {
          buf.write_string("<li style=\"font-size:")
          buf.write_string(fs.to_string())
          buf.write_string("px;line-height:")
          buf.write_string(lh)
          buf.write_string(";margin:4px 0;\">")
          render_inlines(ctx, item.content, buf)
          if item.children.length() > 0 {
            render_blocks(ctx, item.children, buf)
          }
          buf.write_string("</li>")
        }
        buf.write_string("</ol>")
      }
      TaskList(items) => {
        buf.write_string(
          "<ul style=\"margin:0 0 14px;padding-left:4px;list-style:none;color:",
        )
        buf.write_string(t.text_color)
        buf.write_string(";\">")
        for item in items {
          let mark = if item.checked { "&#9745;" } else { "&#9744;" }
          let mark_color = if item.checked { t.accent } else { t.muted_color }
          buf.write_string("<li style=\"font-size:")
          buf.write_string(fs.to_string())
          buf.write_string("px;line-height:")
          buf.write_string(lh)
          buf.write_string(";margin:5px 0;\"><span style=\"color:")
          buf.write_string(mark_color)
          buf.write_string(";margin-right:8px;font-weight:700;\">")
          buf.write_string(mark)
          buf.write_string("</span>")
          render_inlines(ctx, item.content, buf)
          buf.write_string("</li>")
        }
        buf.write_string("</ul>")
      }
      Table(headers, aligns, rows) => {
        buf.write_string("<section style=\"margin:16px 0;overflow-x:auto;\">")
        buf.write_string(
          "<table style=\"width:100%;border-collapse:collapse;font-size:14px;line-height:1.6;\"><thead><tr>",
        )
        for col in 0..<headers.length() {
          let align = if col < aligns.length() {
            align_to_css(aligns[col])
          } else {
            "left"
          }
          buf.write_string("<th style=\"padding:8px 12px;text-align:")
          buf.write_string(align)
          buf.write_string(";background:")
          buf.write_string(t.table_header_bg)
          buf.write_string(";color:")
          buf.write_string(t.heading_color)
          buf.write_string(";font-weight:700;border:1px solid ")
          buf.write_string(t.border_color)
          buf.write_string(";\">")
          render_inlines(ctx, headers[col], buf)
          buf.write_string("</th>")
        }
        buf.write_string("</tr></thead><tbody>")
        for row_idx in 0..<rows.length() {
          let row = rows[row_idx]
          let row_bg = if row_idx % 2 == 1 { t.quote_bg } else { "#ffffff" }
          buf.write_string("<tr style=\"background:")
          buf.write_string(row_bg)
          buf.write_string(";\">")
          for col in 0..<row.length() {
            let align = if col < aligns.length() {
              align_to_css(aligns[col])
            } else {
              "left"
            }
            buf.write_string("<td style=\"padding:8px 12px;text-align:")
            buf.write_string(align)
            buf.write_string(";color:")
            buf.write_string(t.text_color)
            buf.write_string(";border:1px solid ")
            buf.write_string(t.border_color)
            buf.write_string(";\">")
            render_inlines(ctx, row[col], buf)
            buf.write_string("</td>")
          }
          buf.write_string("</tr>")
        }
        buf.write_string("</tbody></table></section>")
      }
      Toc => render_toc_box(ctx, buf)
      Divider => {
        buf.write_string("<hr style=\"border:none;border-top:1px solid ")
        buf.write_string(t.border_color)
        buf.write_string(";margin:22px 0;\" />")
      }
    }
  }
}

///|
fn render_footnotes_section(ctx : RenderContext, buf : StringBuilder) -> Unit {
  if ctx.footnotes.length() == 0 {
    return
  }
  let t = ctx.theme
  buf.write_string(
    "<section style=\"margin-top:28px;padding-top:14px;border-top:1px dashed ",
  )
  buf.write_string(t.border_color)
  buf.write_string(";\">")
  buf.write_string("<p style=\"font-size:14px;font-weight:700;color:")
  buf.write_string(t.heading_color)
  buf.write_string(";margin:0 0 10px;\">参考链接</p>")
  for entry in ctx.footnotes {
    buf.write_string("<p style=\"font-size:12px;line-height:1.7;color:")
    buf.write_string(t.muted_color)
    buf.write_string(";margin:0 0 6px;word-break:break-all;\">")
    buf.write_string("<span style=\"color:")
    buf.write_string(t.accent)
    buf.write_string(";font-weight:700;margin-right:6px;\">[")
    buf.write_string(entry.index.to_string())
    buf.write_string("]</span>")
    buf.write_string(escape_html(entry.label))
    buf.write_string("：")
    buf.write_string(escape_html(entry.url))
    buf.write_string("</p>")
  }
  buf.write_string("</section>")
}

///|
fn has_explicit_toc(blocks : Array[Block]) -> Bool {
  for b in blocks {
    if b is Toc {
      return true
    }
  }
  false
}

///|
/// Compile Markdown into WeChat-ready inline-CSS HTML with full options.
pub fn compile_wechat(markdown : String, opts : RenderOptions) -> String {
  let doc = parse_document(markdown)
  let base_theme = get_theme(opts.theme_id)
  let theme = apply_custom_accent(base_theme, opts.custom_accent)
  let toc_entries : Array[TocEntry] = []
  collect_toc(doc.blocks, toc_entries)
  let ctx : RenderContext = { theme, opts, footnotes: [], toc_entries, }
  let buf = StringBuilder()

  buf.write_string("<section style=\"font-family:")
  buf.write_string(theme.font_family)
  buf.write_string(";color:")
  buf.write_string(theme.text_color)
  buf.write_string(";padding:4px 2px;\">")

  if doc.frontmatter is Some(fm) {
    render_frontmatter_header(theme, fm, buf)
  }
  if opts.show_reading_meta {
    render_reading_meta_bar(theme, analyze_parsed(markdown, doc), buf)
  }
  if opts.include_toc && !has_explicit_toc(doc.blocks) {
    render_toc_box(ctx, buf)
  }

  render_blocks(ctx, doc.blocks, buf)
  render_footnotes_section(ctx, buf)
  buf.write_string("</section>")
  buf.to_string()
}

///|
/// Convenience helper to compile Markdown with a built-in theme id and default options.
pub fn compile_with_theme(markdown : String, theme_id : String) -> String {
  let defaults = RenderOptions::default()
  compile_wechat(markdown, { ..defaults, theme_id, })
}

///|
fn count_inlines_stats(
  inlines : Array[Inline],
  links : Ref[Int32],
  images : Ref[Int32],
) -> Unit {
  for node in inlines {
    match node {
      Bold(cs) | Italic(cs) | Strike(cs) | Highlight(cs) =>
        count_inlines_stats(cs, links, images)
      Link(_, _) => links.val = links.val + 1
      Image(_, _) => images.val = images.val + 1
      _ => ()
    }
  }
}

///|
fn count_blocks_stats(
  blocks : Array[Block],
  headings : Ref[Int32],
  code_blocks : Ref[Int32],
  links : Ref[Int32],
  images : Ref[Int32],
) -> Unit {
  for b in blocks {
    match b {
      Heading(_, inlines) => {
        headings.val = headings.val + 1
        count_inlines_stats(inlines, links, images)
      }
      Paragraph(inlines) => count_inlines_stats(inlines, links, images)
      CodeBlock(_, _) => code_blocks.val = code_blocks.val + 1
      Blockquote(inner) | Callout(_, inner) =>
        count_blocks_stats(inner, headings, code_blocks, links, images)
      BulletList(items) | OrderedList(items) =>
        for item in items {
          count_inlines_stats(item.content, links, images)
          if item.children.length() > 0 {
            count_blocks_stats(
              item.children,
              headings,
              code_blocks,
              links,
              images,
            )
          }
        }
      TaskList(items) =>
        for item in items {
          count_inlines_stats(item.content, links, images)
        }
      Table(headers, _, rows) => {
        for h in headers {
          count_inlines_stats(h, links, images)
        }
        for row in rows {
          for cell in row {
            count_inlines_stats(cell, links, images)
          }
        }
      }
      Toc | Divider => ()
    }
  }
}

///|
/// Compute reading time and structural statistics for a Markdown article.
pub fn analyze_article(markdown : String) -> ArticleStats {
  analyze_parsed(markdown, parse_document(markdown))
}

///|
fn analyze_parsed(markdown : String, doc : Document) -> ArticleStats {
  let chars = markdown.to_array()
  let mut cjk = 0
  let mut eng = 0
  let mut in_word = false

  for c in chars {
    if is_cjk(c) {
      cjk = cjk + 1
      in_word = false
    } else if is_ident_char(c) {
      if !in_word {
        eng = eng + 1
        in_word = true
      }
    } else {
      in_word = false
    }
  }

  let total = cjk + eng
  let minutes = if total == 0 { 0 } else { (total + 299) / 300 }
  let headings = Ref(0)
  let code_blocks = Ref(0)
  let links = Ref(0)
  let images = Ref(0)
  count_blocks_stats(doc.blocks, headings, code_blocks, links, images)

  {
    cjk_chars: cjk,
    english_words: eng,
    total_words: total,
    read_minutes: minutes,
    headings: headings.val,
    code_blocks: code_blocks.val,
    links: links.val,
    images: images.val,
  }
}

///|
fn strip_inline_code(line : String) -> String {
  let chars = line.to_array()
  let buf = StringBuilder()
  let mut i = 0
  let mut in_code = false
  while i < chars.length() {
    if chars[i] == '`' {
      in_code = !in_code
    } else if !in_code {
      buf.write_char(chars[i])
    }
    i = i + 1
  }
  buf.to_string()
}

///|
/// Run WeChat Official Account compatibility diagnostics (WX001–WX011) on raw Markdown.
pub fn lint_wechat(markdown : String) -> Array[Diagnostic] {
  let resources = []
  let doc = parse_with_resources(markdown, Some(resources))
  lint_parsed(markdown, doc, resources, analyze_parsed(markdown, doc))
}

///|
fn lint_parsed(
  markdown : String,
  doc : Document,
  resources : Array[(Int32, Inline)],
  stats : ArticleStats,
) -> Array[Diagnostic] {
  let lines = split_lines(markdown)
  let (_, body_start) = parse_frontmatter(lines)
  let diags : Array[Diagnostic] = []
  let mut in_fence = false
  let mut fence_marker = '`'
  let mut fence_count = 3
  let mut subheading_count = 0

  for idx in body_start..<lines.length() {
    let line_no = idx + 1
    let line = lines[idx]
    let trimmed = trim_start_spaces(line)

    if in_fence {
      if is_fence_close(trimmed, fence_marker, fence_count) {
        in_fence = false
      } else if line.to_array().length() > 72 {
        diags.push({
          level: "warning",
          code: "WX001",
          line: line_no,
          message: "代码行超过 72 字符，在手机端微信阅读时可能出现横向滚动条",
        })
      }
      continue
    }

    if parse_fence_open(trimmed) is Some((m, cnt, lang)) {
      in_fence = true
      fence_marker = m
      fence_count = cnt
      if lang == "" {
        diags.push({
          level: "info",
          code: "WX002",
          line: line_no,
          message: "代码块未标注语言名称，建议补充（如 ```moonbit）以启用语法高亮",
        })
      }
      continue
    }

    let outside_code = strip_inline_code(line)
    if outside_code.contains("<script") ||
      outside_code.contains("<style") ||
      outside_code.contains("<iframe") {
      diags.push({
        level: "error",
        code: "WX003",
        line: line_no,
        message: "检测到微信后台会自动过滤的 HTML 标签（script/style/iframe）",
      })
    }

    if parse_heading_line(trimmed) is Some((level, _)) {
      if level == 2 || level == 3 {
        subheading_count = subheading_count + 1
      }
      if level >= 5 {
        diags.push({
          level: "warning",
          code: "WX004",
          line: line_no,
          message: "使用了 H5/H6 过深层级标题，手机端不易区分层级，建议控制在 H1–H3",
        })
      }
    }
  }

  for resource in resources {
    let (line_no, node) = resource
    match node {
      Image(alt, url) => {
        if trim_str(url) == "" {
          diags.push({
            level: "error",
            code: "WX005",
            line: line_no,
            message: "图片链接为空，粘贴到公众号后将无法显示",
          })
        } else if to_lower_ascii(url).has_prefix("http://") {
          diags.push({
            level: "warning",
            code: "WX006",
            line: line_no,
            message: "图片使用非加密 http:// 地址，建议改为 https:// 以防公众号抓取失败",
          })
        } else if !is_external_url(url) &&
          !to_lower_ascii(url).has_prefix("data:image/") {
          diags.push({
            level: "warning",
            code: "WX011",
            line: line_no,
            message: "图片缺少完整的网络地址，建议上传后使用 HTTPS 链接",
          })
        }
        if trim_str(alt) == "" {
          diags.push({
            level: "info",
            code: "WX007",
            line: line_no,
            message: "图片缺少说明文字（alt），补充后可自动生成图注",
          })
        }
      }
      Link(_, url) =>
        if trim_str(url) == "" {
          diags.push({
            level: "error",
            code: "WX008",
            line: line_no,
            message: "超链接地址为空",
          })
        }
      _ => ()
    }
  }

  for missing in doc.missing_refs {
    diags.push({
      level: "error",
      code: "WX010",
      line: missing.0,
      message: "未找到引用式链接定义 [" + missing.1 + "]",
    })
  }

  if stats.total_words >= 600 && subheading_count == 0 {
    diags.push({
      level: "info",
      code: "WX009",
      line: 1,
      message: "全文超过 600 字且缺少二级/三级标题，建议分段加小标题提升手机阅读体验",
    })
  }

  diags.sort_by(fn(a, b) { a.line.compare(b.line) })
  diags
}
