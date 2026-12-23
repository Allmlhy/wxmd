///|
/// Inline Markdown AST nodes.
#derive(Eq, Debug)
pub enum Inline {
  Text(String)
  Bold(Array[Inline])
  Italic(Array[Inline])
  Strike(Array[Inline])
  Code(String)
  Link(String, String)
  Image(String, String)
  HardBreak
}

///|
/// Alignment options for GFM table columns.
#derive(Eq, Debug)
pub enum TableAlign {
  Left
  Center
  Right
}

///|
/// Callout box styles (GitHub-flavored > [!NOTE] / [!TIP] / [!WARNING] / [!IMPORTANT]).
#derive(Eq, Debug)
pub enum CalloutKind {
  Note
  Tip
  Warning
  Important
}

///|
/// Task list item (- [x] done / - [ ] todo).
#derive(Eq, Debug)
pub struct TaskItem {
  checked : Bool
  content : Array[Inline]
}

///|
/// Block-level Markdown AST nodes.
#derive(Eq, Debug)
pub enum Block {
  Heading(Int32, Array[Inline])
  Paragraph(Array[Inline])
  CodeBlock(String, String)
  Blockquote(Array[Block])
  Callout(CalloutKind, Array[Block])
  BulletList(Array[Array[Inline]])
  OrderedList(Array[Array[Inline]])
  TaskList(Array[TaskItem])
  Table(Array[Array[Inline]], Array[TableAlign], Array[Array[Array[Inline]]])
  Divider
}

///|
/// Structured WeChat compatibility diagnostic entry.
#derive(Eq, Debug)
pub struct Diagnostic {
  level : String
  code : String
  line : Int32
  message : String
}

///|
/// Quantitative article metrics for writers.
#derive(Eq, Debug)
pub struct ArticleStats {
  cjk_chars : Int32
  english_words : Int32
  total_words : Int32
  read_minutes : Int32
  headings : Int32
  code_blocks : Int32
  links : Int32
  images : Int32
}
