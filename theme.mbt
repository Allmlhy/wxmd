///|
/// Visual theme palette for WeChat inline-CSS rendering.
#derive(Eq, Debug)
pub struct Theme {
  id : String
  name : String
  description : String
  accent : String
  accent_soft : String
  text_color : String
  muted_color : String
  heading_color : String
  border_color : String
  quote_bg : String
  code_bg : String
  code_text : String
  inline_code_bg : String
  inline_code_text : String
  table_header_bg : String
  highlight_bg : String
  highlight_text : String
  font_family : String
  mono_font : String
}

///|
/// Compiler options controlling inline-CSS output and WeChat-specific features.
#derive(Eq, Debug)
pub(all) struct RenderOptions {
  theme_id : String
  custom_accent : String
  convert_links_to_footnotes : Bool
  show_mac_code_header : Bool
  include_toc : Bool
  show_reading_meta : Bool
  auto_cjk_spacing : Bool
  font_size : Int32
  line_height : String
}

///|
/// Default rendering options optimized for WeChat Official Account reading.
pub fn RenderOptions::default() -> RenderOptions {
  {
    theme_id: "classic",
    custom_accent: "",
    convert_links_to_footnotes: true,
    show_mac_code_header: true,
    include_toc: false,
    show_reading_meta: false,
    auto_cjk_spacing: false,
    font_size: 15,
    line_height: "1.8",
  }
}

///|
fn is_hex_digit(c : Char) -> Bool {
  (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')
}

///|
/// Validate a CSS `#RGB` or `#RRGGBB` hex color string.
pub fn is_valid_hex_color(color : String) -> Bool {
  let chars = trim_str(color).to_array()
  if chars.length() != 4 && chars.length() != 7 {
    return false
  }
  if chars[0] != '#' {
    return false
  }
  for i in 1..<chars.length() {
    if !is_hex_digit(chars[i]) {
      return false
    }
  }
  true
}

///|
/// Apply a validated custom hex accent color to a base theme.
pub fn apply_custom_accent(theme : Theme, custom_accent : String) -> Theme {
  let trimmed = trim_str(custom_accent)
  if !is_valid_hex_color(trimmed) {
    return theme
  }
  { ..theme, accent: trimmed, inline_code_text: trimmed, }
}

///|
/// Return all 6 built-in WeChat themes.
pub fn builtin_themes() -> Array[Theme] {
  let sans = "-apple-system, BlinkMacSystemFont, 'PingFang SC', 'Hiragino Sans GB', 'Microsoft YaHei', sans-serif"
  let serif = "'Songti SC', 'Noto Serif SC', 'STSong', Georgia, serif"
  let mono = "Menlo, Monaco, Consolas, 'Courier New', monospace"
  [
    {
      id: "classic",
      name: "极简蓝",
      description: "清爽现代，适合技术教程、开源项目与工程复盘",
      accent: "#2563eb",
      accent_soft: "#eff6ff",
      text_color: "#262626",
      muted_color: "#64748b",
      heading_color: "#0f172a",
      border_color: "#e2e8f0",
      quote_bg: "#f8fafc",
      code_bg: "#1e293b",
      code_text: "#e2e8f0",
      inline_code_bg: "#eff6ff",
      inline_code_text: "#1d4ed8",
      table_header_bg: "#f1f5f9",
      highlight_bg: "#fef08a",
      highlight_text: "#1e293b",
      font_family: sans,
      mono_font: mono,
    },
    {
      id: "emerald",
      name: "翠绿清新",
      description: "微信原生气质，适合日常科普、效率工具与公众号推文",
      accent: "#07c160",
      accent_soft: "#ecfdf5",
      text_color: "#2c3e50",
      muted_color: "#6b7280",
      heading_color: "#111827",
      border_color: "#d1fae5",
      quote_bg: "#f0fdf4",
      code_bg: "#1f2937",
      code_text: "#f3f4f6",
      inline_code_bg: "#ecfdf5",
      inline_code_text: "#047857",
      table_header_bg: "#ecfdf5",
      highlight_bg: "#bbf7d0",
      highlight_text: "#14532d",
      font_family: sans,
      mono_font: mono,
    },
    {
      id: "ink",
      name: "墨韵书卷",
      description: "沉稳衬线风，适合深度长文、书评与人文随笔",
      accent: "#7c2d12",
      accent_soft: "#fff7ed",
      text_color: "#292524",
      muted_color: "#78716c",
      heading_color: "#1c1917",
      border_color: "#e7e5e4",
      quote_bg: "#fafaf9",
      code_bg: "#292524",
      code_text: "#f5f5f4",
      inline_code_bg: "#f5f5f4",
      inline_code_text: "#9a3412",
      table_header_bg: "#f5f5f4",
      highlight_bg: "#fde68a",
      highlight_text: "#451a03",
      font_family: serif,
      mono_font: mono,
    },
    {
      id: "amber",
      name: "暖橙活力",
      description: "明快醒目，适合产品更新日志、活动宣发与周报总结",
      accent: "#ea580c",
      accent_soft: "#fff7ed",
      text_color: "#27272a",
      muted_color: "#71717a",
      heading_color: "#18181b",
      border_color: "#fed7aa",
      quote_bg: "#fffbeb",
      code_bg: "#18181b",
      code_text: "#f4f4f5",
      inline_code_bg: "#ffedd5",
      inline_code_text: "#c2410c",
      table_header_bg: "#fff7ed",
      highlight_bg: "#fed7aa",
      highlight_text: "#7c2d12",
      font_family: sans,
      mono_font: mono,
    },
    {
      id: "violet",
      name: "极客暗紫",
      description: "高辨识度科技感，适合 AI 前沿、算法解读与硬核架构",
      accent: "#7c3aed",
      accent_soft: "#f5f3ff",
      text_color: "#1e1b4b",
      muted_color: "#6b7280",
      heading_color: "#0f172a",
      border_color: "#ddd6fe",
      quote_bg: "#f5f3ff",
      code_bg: "#1e1b4b",
      code_text: "#ede9fe",
      inline_code_bg: "#ede9fe",
      inline_code_text: "#6d28d9",
      table_header_bg: "#f5f3ff",
      highlight_bg: "#e9d5ff",
      highlight_text: "#3b0764",
      font_family: sans,
      mono_font: mono,
    },
    {
      id: "rose",
      name: "典雅莓红",
      description: "精致杂志感，适合设计分享、人物访谈与精选合集",
      accent: "#e11d48",
      accent_soft: "#fff1f2",
      text_color: "#27272a",
      muted_color: "#71717a",
      heading_color: "#18181b",
      border_color: "#fecdd3",
      quote_bg: "#fff1f2",
      code_bg: "#1f2937",
      code_text: "#f9fafb",
      inline_code_bg: "#ffe4e6",
      inline_code_text: "#be123c",
      table_header_bg: "#fff1f2",
      highlight_bg: "#fecdd3",
      highlight_text: "#881337",
      font_family: sans,
      mono_font: mono,
    },
  ]
}

///|
/// Look up a theme by id, falling back to `classic` if unknown.
pub fn get_theme(id : String) -> Theme {
  let themes = builtin_themes()
  for t in themes {
    if t.id == id {
      return t
    }
  }
  themes[0]
}
