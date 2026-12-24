///|
fn json_escape(s : String) -> String {
  let buf = StringBuilder()
  buf.write_char('"')
  for c in s.to_array() {
    match c {
      '"' => buf.write_string("\\\"")
      '\\' => buf.write_string("\\\\")
      '\n' => buf.write_string("\\n")
      '\r' => buf.write_string("\\r")
      '\t' => buf.write_string("\\t")
      _ =>
        if c.to_int() < 32 {
          let hex = "0123456789abcdef".to_array()
          buf.write_string("\\u00")
          buf.write_char(hex[c.to_int() / 16])
          buf.write_char(hex[c.to_int() % 16])
        } else {
          buf.write_char(c)
        }
    }
  }
  buf.write_char('"')
  buf.to_string()
}

///|
/// JS export (v0.1 compatible): compile Markdown into WeChat-compatible inline-CSS HTML.
#export_name("render_wechat_html")
pub fn render_wechat_html(
  markdown : String,
  theme_id : String,
  footnotes : Bool,
  mac_header : Bool,
  font_size : Int32,
) -> String {
  render_wechat_html_v2(
    markdown, theme_id, "", footnotes, mac_header, false, false, false, font_size,
  )
}

///|
/// JS export (v0.2): full-featured WeChat inline-CSS compiler with custom accent, TOC, meta bar, and CJK spacing.
#export_name("render_wechat_html_v2")
pub fn render_wechat_html_v2(
  markdown : String,
  theme_id : String,
  custom_accent : String,
  footnotes : Bool,
  mac_header : Bool,
  include_toc : Bool,
  show_reading_meta : Bool,
  auto_cjk_spacing : Bool,
  font_size : Int32,
) -> String {
  let clamped_size = if font_size < 13 {
    13
  } else if font_size > 20 {
    20
  } else {
    font_size
  }
  compile_wechat(markdown, {
    theme_id,
    custom_accent,
    convert_links_to_footnotes: footnotes,
    show_mac_code_header: mac_header,
    include_toc,
    show_reading_meta,
    auto_cjk_spacing,
    font_size: clamped_size,
    line_height: "1.8",
  })
}

///|
/// JS export: return all built-in themes metadata as JSON.
#export_name("list_themes_json")
pub fn list_themes_json() -> String {
  let themes = builtin_themes()
  let buf = StringBuilder()
  buf.write_char('[')
  for i in 0..<themes.length() {
    if i > 0 {
      buf.write_char(',')
    }
    let t = themes[i]
    buf.write_string("{\"id\":")
    buf.write_string(json_escape(t.id))
    buf.write_string(",\"name\":")
    buf.write_string(json_escape(t.name))
    buf.write_string(",\"description\":")
    buf.write_string(json_escape(t.description))
    buf.write_string(",\"accent\":")
    buf.write_string(json_escape(t.accent))
    buf.write_char('}')
  }
  buf.write_char(']')
  buf.to_string()
}

///|
/// JS export: return article statistics as JSON.
#export_name("analyze_json")
pub fn analyze_json(markdown : String) -> String {
  stats_json(analyze_article(markdown))
}

///|
fn stats_json(s : ArticleStats) -> String {
  let buf = StringBuilder()
  buf.write_string("{\"cjk_chars\":")
  buf.write_string(s.cjk_chars.to_string())
  buf.write_string(",\"english_words\":")
  buf.write_string(s.english_words.to_string())
  buf.write_string(",\"total_words\":")
  buf.write_string(s.total_words.to_string())
  buf.write_string(",\"read_minutes\":")
  buf.write_string(s.read_minutes.to_string())
  buf.write_string(",\"headings\":")
  buf.write_string(s.headings.to_string())
  buf.write_string(",\"code_blocks\":")
  buf.write_string(s.code_blocks.to_string())
  buf.write_string(",\"links\":")
  buf.write_string(s.links.to_string())
  buf.write_string(",\"images\":")
  buf.write_string(s.images.to_string())
  buf.write_char('}')
  buf.to_string()
}

///|
/// JS export: return WeChat compatibility diagnostics as JSON array.
#export_name("lint_json")
pub fn lint_json(markdown : String) -> String {
  diagnostics_json(lint_wechat(markdown))
}

///|
fn diagnostics_json(diags : Array[Diagnostic]) -> String {
  let buf = StringBuilder()
  buf.write_char('[')
  for i in 0..<diags.length() {
    if i > 0 {
      buf.write_char(',')
    }
    let d = diags[i]
    buf.write_string("{\"level\":")
    buf.write_string(json_escape(d.level))
    buf.write_string(",\"code\":")
    buf.write_string(json_escape(d.code))
    buf.write_string(",\"line\":")
    buf.write_string(d.line.to_string())
    buf.write_string(",\"message\":")
    buf.write_string(json_escape(d.message))
    buf.write_char('}')
  }
  buf.write_char(']')
  buf.to_string()
}

///|
/// Share the source map and parsed document between diagnostics and statistics.
#export_name("inspect_article_json")
pub fn inspect_article_json(markdown : String) -> String {
  let resources = []
  let doc = parse_with_resources(markdown, Some(resources))
  let stats = analyze_parsed(markdown, doc)
  let diagnostics = lint_parsed(markdown, doc, resources, stats)
  "{\"stats\":" +
  stats_json(stats) +
  ",\"diagnostics\":" +
  diagnostics_json(diagnostics) +
  "}"
}
