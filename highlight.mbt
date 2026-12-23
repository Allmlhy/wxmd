///|
fn is_ident_start(c : Char) -> Bool {
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c == '_'
}

///|
fn is_ident_char(c : Char) -> Bool {
  is_ident_start(c) || (c >= '0' && c <= '9')
}

///|
fn is_upper_ident(word : String) -> Bool {
  let chars = word.to_array()
  chars.length() > 0 && chars[0] >= 'A' && chars[0] <= 'Z'
}

///|
fn is_keyword(lang : String, word : String) -> Bool {
  match lang {
    "moonbit" | "mbt" =>
      match word {
        "fn"
        | "pub"
        | "let"
        | "mut"
        | "struct"
        | "enum"
        | "type"
        | "trait"
        | "impl"
        | "if"
        | "else"
        | "match"
        | "while"
        | "for"
        | "in"
        | "return"
        | "break"
        | "continue"
        | "test"
        | "derive"
        | "true"
        | "false"
        | "is"
        | "as"
        | "try"
        | "catch"
        | "raise"
        | "priv"
        | "const" => true
        _ => false
      }
    "rust" | "rs" =>
      match word {
        "fn"
        | "pub"
        | "let"
        | "mut"
        | "struct"
        | "enum"
        | "trait"
        | "impl"
        | "if"
        | "else"
        | "match"
        | "while"
        | "for"
        | "in"
        | "return"
        | "use"
        | "mod"
        | "true"
        | "false"
        | "async"
        | "await"
        | "const" => true
        _ => false
      }
    "js" | "ts" | "javascript" | "typescript" =>
      match word {
        "function"
        | "const"
        | "let"
        | "var"
        | "if"
        | "else"
        | "for"
        | "while"
        | "return"
        | "import"
        | "export"
        | "from"
        | "class"
        | "interface"
        | "type"
        | "async"
        | "await"
        | "new"
        | "true"
        | "false"
        | "null"
        | "undefined" => true
        _ => false
      }
    "python" | "py" =>
      match word {
        "def"
        | "class"
        | "if"
        | "elif"
        | "else"
        | "for"
        | "while"
        | "in"
        | "return"
        | "import"
        | "from"
        | "as"
        | "with"
        | "try"
        | "except"
        | "True"
        | "False"
        | "None"
        | "async"
        | "await" => true
        _ => false
      }
    "go" =>
      match word {
        "func"
        | "package"
        | "import"
        | "var"
        | "const"
        | "type"
        | "struct"
        | "interface"
        | "if"
        | "else"
        | "for"
        | "range"
        | "return"
        | "go"
        | "defer"
        | "true"
        | "false"
        | "nil" => true
        _ => false
      }
    "sql" =>
      match word {
        "SELECT"
        | "FROM"
        | "WHERE"
        | "JOIN"
        | "LEFT"
        | "RIGHT"
        | "INNER"
        | "ON"
        | "GROUP"
        | "BY"
        | "ORDER"
        | "LIMIT"
        | "INSERT"
        | "INTO"
        | "VALUES"
        | "UPDATE"
        | "SET"
        | "DELETE"
        | "CREATE"
        | "TABLE"
        | "AS"
        | "AND"
        | "OR"
        | "select"
        | "from"
        | "where" => true
        _ => false
      }
    "bash" | "sh" | "powershell" | "ps1" =>
      match word {
        "if"
        | "then"
        | "else"
        | "fi"
        | "for"
        | "do"
        | "done"
        | "while"
        | "export"
        | "echo"
        | "cd"
        | "moon"
        | "git"
        | "npm"
        | "python" => true
        _ => false
      }
    "json" =>
      match word {
        "true" | "false" | "null" => true
        _ => false
      }
    _ => false
  }
}

///|
fn normalize_lang(lang : String) -> String {
  let chars = trim_str(lang).to_array()
  let buf = StringBuilder()
  for c in chars {
    if c >= 'A' && c <= 'Z' {
      buf.write_char((c.to_int() + 32).unsafe_to_char())
    } else if c == ' ' || c == '\t' {
      break
    } else {
      buf.write_char(c)
    }
  }
  buf.to_string()
}

///|
fn escape_html_char(buf : StringBuilder, c : Char) -> Unit {
  match c {
    '&' => buf.write_string("&amp;")
    '<' => buf.write_string("&lt;")
    '>' => buf.write_string("&gt;")
    '"' => buf.write_string("&quot;")
    '\'' => buf.write_string("&#39;")
    _ => buf.write_char(c)
  }
}

///|
fn escape_html(s : String) -> String {
  let buf = StringBuilder()
  for c in s.to_array() {
    escape_html_char(buf, c)
  }
  buf.to_string()
}

///|
fn write_span(buf : StringBuilder, color : String, text : String) -> Unit {
  buf.write_string("<span style=\"color:")
  buf.write_string(color)
  buf.write_string(";\">")
  buf.write_string(escape_html(text))
  buf.write_string("</span>")
}

///|
/// Highlight source code into inline-styled HTML spans (WeChat-compatible, no CSS classes).
pub fn highlight_code(lang_raw : String, code : String) -> String {
  let lang = normalize_lang(lang_raw)
  let chars = code.to_array()
  let len = chars.length()
  let buf = StringBuilder()
  let hash_comment = lang == "python" ||
    lang == "py" ||
    lang == "bash" ||
    lang == "sh" ||
    lang == "powershell" ||
    lang == "ps1"

  let mut i = 0
  while i < len {
    let c = chars[i]

    // Line comment: // ...
    if c == '/' && i + 1 < len && chars[i + 1] == '/' {
      let start = i
      while i < len && chars[i] != '\n' {
        i = i + 1
      }
      write_span(buf, "#94a3b8", chars_slice(chars, start, i))
      continue
    }

    // Hash line comment for Python / Shell
    if hash_comment && c == '#' {
      let start = i
      while i < len && chars[i] != '\n' {
        i = i + 1
      }
      write_span(buf, "#94a3b8", chars_slice(chars, start, i))
      continue
    }

    // SQL line comment: -- ...
    if lang == "sql" && c == '-' && i + 1 < len && chars[i + 1] == '-' {
      let start = i
      while i < len && chars[i] != '\n' {
        i = i + 1
      }
      write_span(buf, "#94a3b8", chars_slice(chars, start, i))
      continue
    }

    // String literal: "..." or '...'
    if c == '"' || c == '\'' {
      let quote = c
      let start = i
      i = i + 1
      while i < len && chars[i] != quote && chars[i] != '\n' {
        if chars[i] == '\\' && i + 1 < len {
          i = i + 2
        } else {
          i = i + 1
        }
      }
      if i < len && chars[i] == quote {
        i = i + 1
      }
      write_span(buf, "#a5d6ff", chars_slice(chars, start, i))
      continue
    }

    // Numeric literal
    if is_digit(c) {
      let start = i
      while i < len &&
            (is_digit(chars[i]) || chars[i] == '.' || chars[i] == '_') {
        i = i + 1
      }
      write_span(buf, "#fbbf24", chars_slice(chars, start, i))
      continue
    }

    // Identifiers, keywords, and type names
    if is_ident_start(c) {
      let start = i
      while i < len && is_ident_char(chars[i]) {
        i = i + 1
      }
      let word = chars_slice(chars, start, i)
      if is_keyword(lang, word) {
        write_span(buf, "#f472b6", word)
      } else if is_upper_ident(word) && lang != "sql" {
        write_span(buf, "#38bdf8", word)
      } else {
        buf.write_string(escape_html(word))
      }
      continue
    }

    escape_html_char(buf, c)
    i = i + 1
  }

  buf.to_string()
}
