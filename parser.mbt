///|
fn chars_slice(chars : Array[Char], start : Int32, end : Int32) -> String {
  let buf = StringBuilder()
  let mut i = start
  while i < end && i < chars.length() {
    buf.write_char(chars[i])
    i = i + 1
  }
  buf.to_string()
}

///|
fn is_ws(c : Char) -> Bool {
  c == ' ' || c == '\t' || c == '\r'
}

///|
fn trim_str(s : String) -> String {
  let chars = s.to_array()
  let mut start = 0
  let mut end = chars.length()
  while start < end && is_ws(chars[start]) {
    start = start + 1
  }
  while end > start && is_ws(chars[end - 1]) {
    end = end - 1
  }
  chars_slice(chars, start, end)
}

///|
fn count_indent(s : String) -> Int32 {
  let chars = s.to_array()
  let mut spaces = 0
  for c in chars {
    if c == ' ' {
      spaces = spaces + 1
    } else if c == '\t' {
      spaces = spaces + 2
    } else {
      break
    }
  }
  spaces
}

///|
fn trim_start_spaces(s : String) -> String {
  let chars = s.to_array()
  let mut start = 0
  while start < chars.length() && (chars[start] == ' ' || chars[start] == '\t') {
    start = start + 1
  }
  chars_slice(chars, start, chars.length())
}

///|
fn to_lower_ascii(s : String) -> String {
  let buf = StringBuilder()
  for c in s.to_array() {
    if c >= 'A' && c <= 'Z' {
      buf.write_char((c.to_int() + 32).unsafe_to_char())
    } else {
      buf.write_char(c)
    }
  }
  buf.to_string()
}

///|
fn strip_quotes(s : String) -> String {
  let t = trim_str(s)
  let chars = t.to_array()
  if chars.length() >= 2 &&
    (
      (chars[0] == '"' && chars[chars.length() - 1] == '"') ||
      (chars[0] == '\'' && chars[chars.length() - 1] == '\'')
    ) {
    chars_slice(chars, 1, chars.length() - 1)
  } else {
    t
  }
}

///|
fn split_lines(input : String) -> Array[String] {
  let chars = input.to_array()
  let lines : Array[String] = []
  let buf = StringBuilder()
  let mut i = 0
  while i < chars.length() {
    let c = chars[i]
    if c == '\r' {
      if i + 1 < chars.length() && chars[i + 1] == '\n' {
        i = i + 1
      }
      lines.push(buf.to_string())
      buf.reset()
    } else if c == '\n' {
      lines.push(buf.to_string())
      buf.reset()
    } else {
      buf.write_char(c)
    }
    i = i + 1
  }
  lines.push(buf.to_string())
  lines
}

///|
fn is_digit(c : Char) -> Bool {
  c >= '0' && c <= '9'
}

///|
fn is_divider_line(trimmed : String) -> Bool {
  let chars = trimmed.to_array()
  if chars.length() < 3 {
    return false
  }
  let marker = chars[0]
  if marker != '-' && marker != '*' && marker != '_' {
    return false
  }
  let mut count = 0
  for c in chars {
    if c == marker {
      count = count + 1
    } else if c != ' ' {
      return false
    }
  }
  count >= 3
}

///|
fn is_toc_marker(trimmed : String) -> Bool {
  let t = to_lower_ascii(trim_str(trimmed))
  t == "[toc]" || t == "[[toc]]"
}

///|
fn parse_heading_line(trimmed : String) -> (Int32, String)? {
  let chars = trimmed.to_array()
  let mut level = 0
  while level < chars.length() && level < 6 && chars[level] == '#' {
    level = level + 1
  }
  if level == 0 || level >= chars.length() || chars[level] != ' ' {
    return None
  }
  let mut end = chars.length()
  while end > level && chars[end - 1] == ' ' {
    end = end - 1
  }
  // Strip optional closing ATX hashes (e.g. `## Title ##`)
  let mut hash_end = end
  while hash_end > level + 1 && chars[hash_end - 1] == '#' {
    hash_end = hash_end - 1
  }
  if hash_end < end && (hash_end == level + 1 || chars[hash_end - 1] == ' ') {
    end = hash_end
  }
  let content = trim_str(chars_slice(chars, level + 1, end))
  Some((level, content))
}

///|
fn parse_fence_open(trimmed : String) -> (Char, Int32, String)? {
  let chars = trimmed.to_array()
  if chars.length() < 3 {
    return None
  }
  let marker = chars[0]
  if marker != '`' && marker != '~' {
    return None
  }
  let mut count = 0
  while count < chars.length() && chars[count] == marker {
    count = count + 1
  }
  if count < 3 {
    return None
  }
  let lang = trim_str(chars_slice(chars, count, chars.length()))
  Some((marker, count, lang))
}

///|
fn is_fence_close(trimmed : String, marker : Char, min_count : Int32) -> Bool {
  let chars = trimmed.to_array()
  if chars.length() < min_count {
    return false
  }
  let mut count = 0
  while count < chars.length() && chars[count] == marker {
    count = count + 1
  }
  if count < min_count {
    return false
  }
  let mut i = count
  while i < chars.length() {
    if !is_ws(chars[i]) {
      return false
    }
    i = i + 1
  }
  true
}

///|
fn parse_task_item_line(trimmed : String) -> (Bool, String)? {
  let chars = trimmed.to_array()
  if chars.length() < 6 {
    return None
  }
  if (chars[0] == '-' || chars[0] == '*' || chars[0] == '+') &&
    chars[1] == ' ' &&
    chars[2] == '[' &&
    (chars[3] == ' ' || chars[3] == 'x' || chars[3] == 'X') &&
    chars[4] == ']' &&
    chars[5] == ' ' {
    let checked = chars[3] == 'x' || chars[3] == 'X'
    Some((checked, trim_str(chars_slice(chars, 6, chars.length()))))
  } else {
    None
  }
}

///|
fn parse_bullet_line(trimmed : String) -> String? {
  let chars = trimmed.to_array()
  if chars.length() >= 2 &&
    (chars[0] == '-' || chars[0] == '*' || chars[0] == '+') &&
    chars[1] == ' ' {
    Some(trim_str(chars_slice(chars, 2, chars.length())))
  } else {
    None
  }
}

///|
fn parse_ordered_line(trimmed : String) -> String? {
  let chars = trimmed.to_array()
  let mut i = 0
  while i < chars.length() && is_digit(chars[i]) {
    i = i + 1
  }
  if i == 0 || i + 1 >= chars.length() {
    return None
  }
  if (chars[i] == '.' || chars[i] == ')') && chars[i + 1] == ' ' {
    Some(trim_str(chars_slice(chars, i + 2, chars.length())))
  } else {
    None
  }
}

///|
fn is_blockquote_line(trimmed : String) -> Bool {
  let chars = trimmed.to_array()
  chars.length() > 0 && chars[0] == '>'
}

///|
fn strip_blockquote_prefix(trimmed : String) -> String {
  let chars = trimmed.to_array()
  if chars.length() == 0 || chars[0] != '>' {
    return trimmed
  }
  if chars.length() >= 2 && chars[1] == ' ' {
    chars_slice(chars, 2, chars.length())
  } else {
    chars_slice(chars, 1, chars.length())
  }
}

///|
fn split_table_cells(line : String) -> Array[String] {
  let trimmed = trim_str(line)
  let chars = trimmed.to_array()
  let mut start = 0
  let mut end = chars.length()
  if start < end && chars[start] == '|' {
    start = start + 1
  }
  if end > start && chars[end - 1] == '|' {
    end = end - 1
  }
  let cells : Array[String] = []
  let buf = StringBuilder()
  let mut i = start
  while i < end {
    if chars[i] == '\\' && i + 1 < end && chars[i + 1] == '|' {
      buf.write_char('|')
      i = i + 2
    } else if chars[i] == '|' {
      cells.push(trim_str(buf.to_string()))
      buf.reset()
      i = i + 1
    } else {
      buf.write_char(chars[i])
      i = i + 1
    }
  }
  cells.push(trim_str(buf.to_string()))
  cells
}

///|
fn parse_table_separator(line : String) -> Array[TableAlign]? {
  if !line.contains("|") {
    return None
  }
  let cells = split_table_cells(line)
  if cells.length() == 0 {
    return None
  }
  let aligns : Array[TableAlign] = []
  for cell in cells {
    let chars = cell.to_array()
    if chars.length() == 0 {
      return None
    }
    let left_colon = chars[0] == ':'
    let right_colon = chars[chars.length() - 1] == ':'
    let mut dash_count = 0
    for idx in 0..<chars.length() {
      let c = chars[idx]
      if c == '-' {
        dash_count = dash_count + 1
      } else if c == ':' && (idx == 0 || idx == chars.length() - 1) {
        continue
      } else {
        return None
      }
    }
    if dash_count == 0 {
      return None
    }
    if left_colon && right_colon {
      aligns.push(Center)
    } else if right_colon {
      aligns.push(Right)
    } else {
      aligns.push(Left)
    }
  }
  Some(aligns)
}

///|
fn parse_callout_marker(first_line : String) -> CalloutKind? {
  let upper = trim_str(first_line)
  if upper == "[!NOTE]" || upper == "[!note]" {
    Some(Note)
  } else if upper == "[!TIP]" || upper == "[!tip]" {
    Some(Tip)
  } else if upper == "[!WARNING]" || upper == "[!warning]" {
    Some(Warning)
  } else if upper == "[!IMPORTANT]" || upper == "[!important]" {
    Some(Important)
  } else {
    None
  }
}

///|
// Strip optional quoted titles before URL comparison and rendering.
fn link_destination(raw : String) -> String {
  let value = trim_str(raw)
  let cs = value.to_array()
  let n = cs.length()
  for j in 1..<n {
    if is_ws(cs[j - 1]) &&
      (cs[j] == '"' || cs[j] == '\'') &&
      j + 1 < n &&
      cs[n - 1] == cs[j] {
      return link_destination(chars_slice(cs, 0, j))
    }
  }
  if n >= 2 && cs[0] == '<' && cs[n - 1] == '>' {
    return chars_slice(cs, 1, n - 1)
  }
  value
}

///|
/// Parse a Markdown link reference definition line: `[id]: https://example.com`
fn parse_ref_def_line(trimmed : String) -> (String, String)? {
  let chars = trimmed.to_array()
  if chars.length() < 5 || chars[0] != '[' {
    return None
  }
  let mut close = 1
  while close < chars.length() && chars[close] != ']' {
    if chars[close] == '[' {
      return None
    }
    close = close + 1
  }
  if close <= 1 || close + 1 >= chars.length() || chars[close + 1] != ':' {
    return None
  }
  let id = to_lower_ascii(trim_str(chars_slice(chars, 1, close)))
  let url = link_destination(chars_slice(chars, close + 2, chars.length()))
  if id == "" || url == "" {
    return None
  }
  Some((id, url))
}

///|
fn lookup_ref(refs : Array[(String, String)], key : String) -> String? {
  let norm = to_lower_ascii(trim_str(key))
  for entry in refs {
    if entry.0 == norm {
      return Some(entry.1)
    }
  }
  None
}

///|
/// Parse optional YAML frontmatter (`--- ... ---`) at the very start of lines.
fn parse_frontmatter(lines : Array[String]) -> (Frontmatter?, Int32) {
  if lines.length() < 3 || trim_str(lines[0]) != "---" {
    return (None, 0)
  }
  let mut end_idx = -1
  for i in 1..<lines.length() {
    let t = trim_str(lines[i])
    if t == "---" || t == "..." {
      end_idx = i
      break
    }
  }
  if end_idx < 0 {
    return (None, 0)
  }

  let mut title = ""
  let mut author = ""
  let mut date = ""
  let mut theme = ""
  let mut summary = ""
  let mut has_any = false

  for i in 1..<end_idx {
    let line = trim_str(lines[i])
    let chars = line.to_array()
    let mut colon = -1
    for j in 0..<chars.length() {
      if chars[j] == ':' {
        colon = j
        break
      }
    }
    if colon > 0 {
      let key = to_lower_ascii(trim_str(chars_slice(chars, 0, colon)))
      let val = strip_quotes(chars_slice(chars, colon + 1, chars.length()))
      match key {
        "title" => {
          title = val
          has_any = true
        }
        "author" => {
          author = val
          has_any = true
        }
        "date" => {
          date = val
          has_any = true
        }
        "theme" => {
          theme = val
          has_any = true
        }
        "summary" | "description" => {
          summary = val
          has_any = true
        }
        _ => ()
      }
    }
  }

  if !has_any {
    return (None, 0)
  }
  (Some({ title, author, date, theme, summary, }), end_idx + 1)
}

///|
fn is_block_start(lines : Array[String], idx : Int32) -> Bool {
  let trimmed = trim_start_spaces(lines[idx])
  if trimmed == "" {
    return true
  }
  if parse_heading_line(trimmed) is Some(_) {
    return true
  }
  if parse_fence_open(trimmed) is Some(_) {
    return true
  }
  if is_divider_line(trimmed) || is_toc_marker(trimmed) {
    return true
  }
  if is_blockquote_line(trimmed) {
    return true
  }
  if parse_task_item_line(trimmed) is Some(_) {
    return true
  }
  if parse_bullet_line(trimmed) is Some(_) {
    return true
  }
  if parse_ordered_line(trimmed) is Some(_) {
    return true
  }
  if idx + 1 < lines.length() &&
    trimmed.contains("|") &&
    parse_table_separator(trim_start_spaces(lines[idx + 1])) is Some(_) {
    return true
  }
  false
}

///|
/// Find closing `)` for a Markdown URL, supporting balanced inner parentheses
/// such as `https://en.wikipedia.org/wiki/Markdown_(markup)`.
fn find_url_close_paren(chars : Array[Char], start : Int32) -> Int32 {
  let len = chars.length()
  let mut j = start
  let mut depth = 0
  while j < len {
    let ch = chars[j]
    if ch == '\\' && j + 1 < len {
      j = j + 2
      continue
    }
    if ch == '(' {
      depth = depth + 1
    } else if ch == ')' {
      if depth == 0 {
        return j
      }
      depth = depth - 1
    }
    j = j + 1
  }
  len
}

///|
// Conservative bare HTTP(S) detection for prose, including Chinese delimiters.
fn bare_url_end(cs : Array[Char], start : Int32) -> Int32 {
  let prefix = to_lower_ascii(chars_slice(cs, start, start + 8))
  let scheme = if prefix == "https://" {
    8
  } else if prefix.has_prefix("http://") {
    7
  } else {
    return start
  }
  let begin = start + scheme
  let mut end = begin
  let mut depth = 0
  while end < cs.length() {
    match cs[end] {
      ' '
      | '\n'
      | '\t'
      | '\r'
      | '<'
      | '>'
      | '"'
      | '\''
      | ']'
      | '`'
      | '，'
      | '。'
      | '、'
      | '！'
      | '？'
      | '；'
      | '：'
      | '）'
      | '】'
      | '”' => break
      '(' => depth = depth + 1
      ')' => if depth == 0 { break } else { depth = depth - 1 }
      _ => ()
    }
    end = end + 1
  }
  while end > begin {
    match cs[end - 1] {
      '.' | ',' | '!' | '?' | ':' | ';' => end = end - 1
      _ => break
    }
  }
  if end == begin {
    start
  } else {
    end
  }
}

///|
// Keep source locations private so public AST nodes remain compatible.
priv struct ParseContext {
  refs : Array[(String, String)]
  missing_refs : Array[(Int32, String)]
  resources : Array[(Int32, Inline)]?
}

///|
fn parse_line(
  text : String,
  ctx : ParseContext,
  line_no : Int32,
) -> Array[Inline] {
  parse_span(text, ctx, fn(_) { line_no })
}

///|
fn parse_span(
  text : String,
  ctx : ParseContext,
  line_at : (Int32) -> Int32,
) -> Array[Inline] {
  let chars = text.to_array()
  let len = chars.length()
  let out : Array[Inline] = []
  let text_buf = StringBuilder()

  let add_resource = fn(node : Inline, offset : Int32) {
    out.push(node)
    if ctx.resources is Some(items) {
      items.push((line_at(offset), node))
    }
  }
  let flush_text = fn() {
    let s = text_buf.to_string()
    if s != "" {
      out.push(Text(s))
      text_buf.reset()
    }
  }

  let mut i = 0
  while i < len {
    let c = chars[i]

    // Explicit line break
    if c == '\n' {
      flush_text()
      out.push(HardBreak)
      i = i + 1
      continue
    }

    // Backslash escape
    if c == '\\' && i + 1 < len {
      text_buf.write_char(chars[i + 1])
      i = i + 2
      continue
    }

    // Inline code: ``...`` or `...`
    if c == '`' {
      let mut ticks = 0
      while i + ticks < len && chars[i + ticks] == '`' {
        ticks = ticks + 1
      }
      let mut j = i + ticks
      let mut found = -1
      while j + ticks <= len {
        let mut matched = true
        for k in 0..<ticks {
          if chars[j + k] != '`' {
            matched = false
            break
          }
        }
        if matched &&
          (j == i + ticks || chars[j - 1] != '`') &&
          (j + ticks == len || chars[j + ticks] != '`') {
          found = j
          break
        }
        j = j + 1
      }
      if found >= 0 {
        flush_text()
        let raw = chars_slice(chars, i + ticks, found)
        let code_text = if ticks > 1 { trim_str(raw) } else { raw }
        out.push(Code(code_text))
        i = found + ticks
        continue
      }
    }

    // Autolink: <https://...> or <http://...>
    if c == '<' {
      let mut j = i + 1
      while j < len && chars[j] != '>' && !is_ws(chars[j]) {
        j = j + 1
      }
      if j < len && chars[j] == '>' {
        let candidate = chars_slice(chars, i + 1, j)
        let lower = to_lower_ascii(candidate)
        if lower.has_prefix("https://") || lower.has_prefix("http://") {
          flush_text()
          add_resource(Link(candidate, candidate), i)
          i = j + 1
          continue
        }
      }
    }

    if (c == 'h' || c == 'H') &&
      (
        i == 0 ||
        is_ws(chars[i - 1]) ||
        is_cjk(chars[i - 1]) ||
        chars[i - 1] == '(' ||
        chars[i - 1] == '（' ||
        chars[i - 1] == '：'
      ) {
      let end = bare_url_end(chars, i)
      if end > i {
        let url = chars_slice(chars, i, end)
        flush_text()
        add_resource(Link(url, url), i)
        i = end
        continue
      }
    }

    // Links and images share inline, full, collapsed and shortcut forms.
    let image = c == '!' && i + 1 < len && chars[i + 1] == '['
    if image || c == '[' {
      let start = if image { i + 2 } else { i + 1 }
      let mut close = start
      while close < len && chars[close] != ']' {
        close = close + 1
      }
      if close < len {
        let label = chars_slice(chars, start, close)
        let mut end = close + 1
        let mut target = None
        if end < len && chars[end] == '(' {
          let paren = find_url_close_paren(chars, end + 1)
          if paren < len {
            target = Some(link_destination(chars_slice(chars, end + 1, paren)))
            end = paren + 1
          }
        } else if end < len && chars[end] == '[' {
          let mut last = end + 1
          while last < len && chars[last] != ']' {
            last = last + 1
          }
          if last < len {
            let key = chars_slice(chars, end + 1, last)
            let id = if trim_str(key) == "" { label } else { key }
            target = lookup_ref(ctx.refs, id)
            end = last + 1
            if target is None {
              ctx.missing_refs.push((line_at(i), id))
              text_buf.write_string(chars_slice(chars, i, end))
              i = end
              continue
            }
          }
        } else if label != "" {
          target = lookup_ref(ctx.refs, label)
        }
        if target is Some(url) {
          flush_text()
          add_resource(
            if image {
              Image(label, url)
            } else {
              Link(label, url)
            },
            i,
          )
          i = end
          continue
        }
      }
    }

    // Highlight: ==...==
    if c == '=' && i + 1 < len && chars[i + 1] == '=' {
      let mut j = i + 2
      while j + 1 < len && !(chars[j] == '=' && chars[j + 1] == '=') {
        j = j + 1
      }
      if j + 1 < len && j > i + 2 {
        flush_text()
        let inner = chars_slice(chars, i + 2, j)
        out.push(
          Highlight(parse_span(inner, ctx, fn(pos) { line_at(i + 2 + pos) })),
        )
        i = j + 2
        continue
      }
    }

    // Bold: **...**
    if c == '*' && i + 1 < len && chars[i + 1] == '*' {
      let mut j = i + 2
      while j + 1 < len && !(chars[j] == '*' && chars[j + 1] == '*') {
        j = j + 1
      }
      if j + 1 < len && j > i + 2 {
        flush_text()
        let inner = chars_slice(chars, i + 2, j)
        out.push(Bold(parse_span(inner, ctx, fn(pos) { line_at(i + 2 + pos) })))
        i = j + 2
        continue
      }
    }

    // Strikethrough: ~~...~~
    if c == '~' && i + 1 < len && chars[i + 1] == '~' {
      let mut j = i + 2
      while j + 1 < len && !(chars[j] == '~' && chars[j + 1] == '~') {
        j = j + 1
      }
      if j + 1 < len && j > i + 2 {
        flush_text()
        let inner = chars_slice(chars, i + 2, j)
        out.push(
          Strike(parse_span(inner, ctx, fn(pos) { line_at(i + 2 + pos) })),
        )
        i = j + 2
        continue
      }
    }

    // Italic: *...*
    if c == '*' {
      let mut j = i + 1
      while j < len && chars[j] != '*' {
        j = j + 1
      }
      if j < len && j > i + 1 {
        flush_text()
        let inner = chars_slice(chars, i + 1, j)
        out.push(
          Italic(parse_span(inner, ctx, fn(pos) { line_at(i + 1 + pos) })),
        )
        i = j + 1
        continue
      }
    }

    text_buf.write_char(c)
    i = i + 1
  }

  flush_text()
  out
}

///|
/// Parse inline Markdown elements (bold, italic, strike, highlight, code, links, images, autolinks).
pub fn parse_inlines(text : String) -> Array[Inline] {
  parse_line(text, { refs: [], missing_refs: [], resources: None, }, 1)
}

///|
fn parse_blocks_from_lines(
  lines : Array[String],
  line_numbers : Array[Int32],
  ctx : ParseContext,
) -> Array[Block] {
  let blocks : Array[Block] = []
  let mut i = 0

  while i < lines.length() {
    let trimmed = trim_start_spaces(lines[i])
    let cur_line_no = line_numbers[i]

    if trimmed == "" {
      i = i + 1
      continue
    }

    // Fenced code block
    if parse_fence_open(trimmed) is Some((marker, min_count, lang)) {
      let code_buf = StringBuilder()
      i = i + 1
      let mut first = true
      while i < lines.length() {
        let cur_trim = trim_start_spaces(lines[i])
        if is_fence_close(cur_trim, marker, min_count) {
          i = i + 1
          break
        }
        if !first {
          code_buf.write_char('\n')
        }
        code_buf.write_string(lines[i])
        first = false
        i = i + 1
      }
      blocks.push(CodeBlock(lang, code_buf.to_string()))
      continue
    }

    // Explicit [TOC] block
    if is_toc_marker(trimmed) {
      blocks.push(Toc)
      i = i + 1
      continue
    }

    // Heading
    if parse_heading_line(trimmed) is Some((level, content)) {
      blocks.push(Heading(level, parse_line(content, ctx, cur_line_no)))
      i = i + 1
      continue
    }

    // Divider
    if is_divider_line(trimmed) {
      blocks.push(Divider)
      i = i + 1
      continue
    }

    // GFM Table
    if i + 1 < lines.length() && trimmed.contains("|") {
      if parse_table_separator(trim_start_spaces(lines[i + 1])) is Some(aligns) {
        let header_cells = split_table_cells(trimmed)
        let headers : Array[Array[Inline]] = []
        for cell in header_cells {
          headers.push(parse_line(cell, ctx, cur_line_no))
        }
        let rows : Array[Array[Array[Inline]]] = []
        i = i + 2
        while i < lines.length() {
          let row_line = trim_start_spaces(lines[i])
          if row_line == "" || !row_line.contains("|") {
            break
          }
          let raw_cells = split_table_cells(row_line)
          let parsed_row : Array[Array[Inline]] = []
          for cell in raw_cells {
            parsed_row.push(parse_line(cell, ctx, line_numbers[i]))
          }
          rows.push(parsed_row)
          i = i + 1
        }
        blocks.push(Table(headers, aligns, rows))
        continue
      }
    }

    // Blockquote & GitHub Callout
    if is_blockquote_line(trimmed) {
      let inner_lines : Array[String] = []
      let inner_nums : Array[Int32] = []
      while i < lines.length() &&
            is_blockquote_line(trim_start_spaces(lines[i])) {
        inner_lines.push(strip_blockquote_prefix(trim_start_spaces(lines[i])))
        inner_nums.push(line_numbers[i])
        i = i + 1
      }
      if inner_lines.length() > 0 {
        if parse_callout_marker(inner_lines[0]) is Some(kind) {
          let body_lines : Array[String] = []
          let body_nums : Array[Int32] = []
          for idx in 1..<inner_lines.length() {
            body_lines.push(inner_lines[idx])
            body_nums.push(inner_nums[idx])
          }
          blocks.push(
            Callout(kind, parse_blocks_from_lines(body_lines, body_nums, ctx)),
          )
          continue
        }
      }
      blocks.push(
        Blockquote(parse_blocks_from_lines(inner_lines, inner_nums, ctx)),
      )
      continue
    }

    // Task list
    if parse_task_item_line(trimmed) is Some(_) {
      let items : Array[TaskItem] = []
      while i < lines.length() {
        if parse_task_item_line(trim_start_spaces(lines[i]))
          is Some((checked, content)) {
          items.push({
            checked,
            content: parse_line(content, ctx, line_numbers[i]),
          })
          i = i + 1
        } else {
          break
        }
      }
      blocks.push(TaskList(items))
      continue
    }

    // Unordered bullet list (supports nested indented lists)
    if parse_bullet_line(trimmed) is Some(_) {
      let base_indent = count_indent(lines[i])
      let items : Array[ListItem] = []
      while i < lines.length() {
        let cur_indent = count_indent(lines[i])
        let cur = trim_start_spaces(lines[i])
        if cur == "" || cur_indent < base_indent {
          break
        }
        if cur_indent == base_indent {
          if parse_task_item_line(cur) is Some(_) {
            break
          }
          if parse_bullet_line(cur) is Some(content) {
            let item_line = line_numbers[i]
            i = i + 1
            let sub_lines : Array[String] = []
            let sub_nums : Array[Int32] = []
            while i < lines.length() {
              let sub_trimmed = trim_start_spaces(lines[i])
              if sub_trimmed == "" {
                break
              }
              if count_indent(lines[i]) > base_indent {
                sub_lines.push(lines[i])
                sub_nums.push(line_numbers[i])
                i = i + 1
              } else {
                break
              }
            }
            let children = if sub_lines.length() > 0 {
              parse_blocks_from_lines(sub_lines, sub_nums, ctx)
            } else {
              []
            }
            items.push({
              content: parse_line(content, ctx, item_line),
              children,
            })
          } else {
            break
          }
        } else {
          break
        }
      }
      blocks.push(BulletList(items))
      continue
    }

    // Ordered list (supports nested indented lists)
    if parse_ordered_line(trimmed) is Some(_) {
      let base_indent = count_indent(lines[i])
      let items : Array[ListItem] = []
      while i < lines.length() {
        let cur_indent = count_indent(lines[i])
        let cur = trim_start_spaces(lines[i])
        if cur == "" || cur_indent < base_indent {
          break
        }
        if cur_indent == base_indent {
          if parse_ordered_line(cur) is Some(content) {
            let item_line = line_numbers[i]
            i = i + 1
            let sub_lines : Array[String] = []
            let sub_nums : Array[Int32] = []
            while i < lines.length() {
              let sub_trimmed = trim_start_spaces(lines[i])
              if sub_trimmed == "" {
                break
              }
              if count_indent(lines[i]) > base_indent {
                sub_lines.push(lines[i])
                sub_nums.push(line_numbers[i])
                i = i + 1
              } else {
                break
              }
            }
            let children = if sub_lines.length() > 0 {
              parse_blocks_from_lines(sub_lines, sub_nums, ctx)
            } else {
              []
            }
            items.push({
              content: parse_line(content, ctx, item_line),
              children,
            })
          } else {
            break
          }
        } else {
          break
        }
      }
      blocks.push(OrderedList(items))
      continue
    }

    // Paragraph
    let para_buf = StringBuilder()
    // Keep offsets in Unicode scalar values, like parse_span's Char array.
    let starts : Array[(Int32, Int32)] = []
    let mut offset = 0
    while i < lines.length() {
      let cur = trim_start_spaces(lines[i])
      if cur == "" || (starts.length() > 0 && is_block_start(lines, i)) {
        break
      }
      if starts.length() > 0 {
        para_buf.write_char(' ')
        offset = offset + 1
      }
      starts.push((offset, line_numbers[i]))
      para_buf.write_string(cur)
      offset = offset + cur.to_array().length()
      i = i + 1
    }
    let line_at = fn(pos : Int32) {
      let mut lo = 0
      let mut hi = starts.length()
      while lo + 1 < hi {
        let mid = (lo + hi) / 2
        if starts[mid].0 <= pos {
          lo = mid
        } else {
          hi = mid
        }
      }
      starts[lo].1
    }
    blocks.push(Paragraph(parse_span(para_buf.to_string(), ctx, line_at)))
  }

  blocks
}

///|
/// Parse a full Markdown document including optional YAML frontmatter and reference links.
pub fn parse_document(input : String) -> Document {
  parse_with_resources(input, None)
}

///|
fn parse_with_resources(
  input : String,
  resources : Array[(Int32, Inline)]?,
) -> Document {
  let raw_lines = split_lines(input)
  let (frontmatter, body_start) = parse_frontmatter(raw_lines)

  // First pass (outside code fences): collect reference link definitions
  let refs : Array[(String, String)] = []
  let body_lines : Array[String] = []
  let body_nums : Array[Int32] = []
  let mut in_fence = false
  let mut fence_marker = '`'
  let mut fence_count = 3

  for idx in body_start..<raw_lines.length() {
    let line = raw_lines[idx]
    let trimmed = trim_start_spaces(line)
    if in_fence {
      if is_fence_close(trimmed, fence_marker, fence_count) {
        in_fence = false
      }
      body_lines.push(line)
      body_nums.push(idx + 1)
      continue
    }
    if parse_fence_open(trimmed) is Some((m, cnt, _)) {
      in_fence = true
      fence_marker = m
      fence_count = cnt
      body_lines.push(line)
      body_nums.push(idx + 1)
      continue
    }
    if parse_ref_def_line(trimmed) is Some((id, url)) {
      refs.push((id, url))
      continue
    }
    body_lines.push(line)
    body_nums.push(idx + 1)
  }

  let missing_refs : Array[(Int32, String)] = []
  let blocks = parse_blocks_from_lines(body_lines, body_nums, {
    refs,
    missing_refs,
    resources,
  })
  { frontmatter, blocks, missing_refs, }
}

///|
/// Parse Markdown into block AST nodes (convenience wrapper over `parse_document`).
pub fn parse_markdown(input : String) -> Array[Block] {
  parse_document(input).blocks
}
