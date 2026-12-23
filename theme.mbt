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
  font_family : String
  mono_font : String
}

///|
/// Compiler options controlling inline-CSS output and WeChat-specific features.
#derive(Eq, Debug)
pub(all) struct RenderOptions {
  theme_id : String
  convert_links_to_footnotes : Bool
  show_mac_code_header : Bool
  font_size : Int32
  line_height : String
}

///|
/// Default rendering options optimized for WeChat Official Account reading.
pub fn RenderOptions::default() -> RenderOptions {
  {
    theme_id: "classic",
    convert_links_to_footnotes: true,
    show_mac_code_header: true,
    font_size: 15,
    line_height: "1.8",
  }
}

///|
/// Return all built-in WeChat themes.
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
