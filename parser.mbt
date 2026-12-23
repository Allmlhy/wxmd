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
fn trim_start_spaces(s : String) -> String {
  let chars = s.to_array()
  let mut start = 0
  while start < chars.length() && (chars[start] == ' ' || chars[start] == '\t') {
    start = start + 1
  }
  chars_slice(chars, start, chars.length())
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
  if is_divider_line(trimmed) {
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
/// Parse inline Markdown elements (bold, italic, strike, code, links, images).
pub fn parse_inlines(text : String) -> Array[Inline] {
  let chars = text.to_array()
  let len = chars.length()
  let out : Array[Inline] = []
  let text_buf = StringBuilder()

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

    // Inline code: `...`
    if c == '`' {
      let mut j = i + 1
      while j < len && chars[j] != '`' {
        j = j + 1
      }
      if j < len {
        flush_text()
        out.push(Code(chars_slice(chars, i + 1, j)))
        i = j + 1
        continue
      }
    }

    // Image: ![alt](url)
    if c == '!' && i + 1 < len && chars[i + 1] == '[' {
      let mut close_bracket = i + 2
      while close_bracket < len && chars[close_bracket] != ']' {
        close_bracket = close_bracket + 1
      }
      if close_bracket + 1 < len && chars[close_bracket + 1] == '(' {
        let mut close_paren = close_bracket + 2
        while close_paren < len && chars[close_paren] != ')' {
          close_paren = close_paren + 1
        }
        if close_paren < len {
          flush_text()
          let alt = chars_slice(chars, i + 2, close_bracket)
          let url = trim_str(chars_slice(chars, close_bracket + 2, close_paren))
          out.push(Image(alt, url))
          i = close_paren + 1
          continue
        }
      }
    }

    // Link: [label](url)
    if c == '[' {
      let mut close_bracket = i + 1
      while close_bracket < len && chars[close_bracket] != ']' {
        close_bracket = close_bracket + 1
      }
      if close_bracket + 1 < len && chars[close_bracket + 1] == '(' {
        let mut close_paren = close_bracket + 2
        while close_paren < len && chars[close_paren] != ')' {
          close_paren = close_paren + 1
        }
        if close_paren < len {
          flush_text()
          let label = chars_slice(chars, i + 1, close_bracket)
          let url = trim_str(chars_slice(chars, close_bracket + 2, close_paren))
          out.push(Link(label, url))
          i = close_paren + 1
          continue
        }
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
        out.push(Bold(parse_inlines(inner)))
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
        out.push(Strike(parse_inlines(inner)))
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
        out.push(Italic(parse_inlines(inner)))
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
/// Parse a Markdown document into structured block AST nodes.
pub fn parse_markdown(input : String) -> Array[Block] {
  let lines = split_lines(input)
  let blocks : Array[Block] = []
  let mut i = 0

  while i < lines.length() {
    let trimmed = trim_start_spaces(lines[i])

    // Skip blank lines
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

    // Heading
    if parse_heading_line(trimmed) is Some((level, content)) {
      blocks.push(Heading(level, parse_inlines(content)))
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
          headers.push(parse_inlines(cell))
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
            parsed_row.push(parse_inlines(cell))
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
      while i < lines.length() &&
            is_blockquote_line(trim_start_spaces(lines[i])) {
        inner_lines.push(strip_blockquote_prefix(trim_start_spaces(lines[i])))
        i = i + 1
      }
      if inner_lines.length() > 0 {
        if parse_callout_marker(inner_lines[0]) is Some(kind) {
          let body_buf = StringBuilder()
          for idx in 1..<inner_lines.length() {
            if idx > 1 {
              body_buf.write_char('\n')
            }
            body_buf.write_string(inner_lines[idx])
          }
          blocks.push(Callout(kind, parse_markdown(body_buf.to_string())))
          continue
        }
      }
      let joined = StringBuilder()
      for idx in 0..<inner_lines.length() {
        if idx > 0 {
          joined.write_char('\n')
        }
        joined.write_string(inner_lines[idx])
      }
      blocks.push(Blockquote(parse_markdown(joined.to_string())))
      continue
    }

    // Task list
    if parse_task_item_line(trimmed) is Some(_) {
      let items : Array[TaskItem] = []
      while i < lines.length() {
        if parse_task_item_line(trim_start_spaces(lines[i]))
          is Some((checked, content)) {
          items.push({ checked, content: parse_inlines(content), })
          i = i + 1
        } else {
          break
        }
      }
      blocks.push(TaskList(items))
      continue
    }

    // Unordered bullet list
    if parse_bullet_line(trimmed) is Some(_) {
      let items : Array[Array[Inline]] = []
      while i < lines.length() {
        let cur = trim_start_spaces(lines[i])
        if parse_task_item_line(cur) is Some(_) {
          break
        }
        if parse_bullet_line(cur) is Some(content) {
          items.push(parse_inlines(content))
          i = i + 1
        } else {
          break
        }
      }
      blocks.push(BulletList(items))
      continue
    }

    // Ordered list
    if parse_ordered_line(trimmed) is Some(_) {
      let items : Array[Array[Inline]] = []
      while i < lines.length() {
        if parse_ordered_line(trim_start_spaces(lines[i])) is Some(content) {
          items.push(parse_inlines(content))
          i = i + 1
        } else {
          break
        }
      }
      blocks.push(OrderedList(items))
      continue
    }

    // Paragraph: collect contiguous non-block lines
    let para_buf = StringBuilder()
    let mut first_line = true
    while i < lines.length() {
      let cur = trim_start_spaces(lines[i])
      if cur == "" || (!first_line && is_block_start(lines, i)) {
        break
      }
      if !first_line {
        para_buf.write_char(' ')
      }
      para_buf.write_string(cur)
      first_line = false
      i = i + 1
    }
    blocks.push(Paragraph(parse_inlines(para_buf.to_string())))
  }

  blocks
}
