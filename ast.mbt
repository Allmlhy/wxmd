///|
/// Inline Markdown AST nodes.
#derive(Eq, Debug)
pub enum Inline {
  Text(String)
  Bold(Array[Inline])
  Italic(Array[Inline])
  Strike(Array[Inline])
  Highlight(Array[Inline])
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
/// List item supporting nested sub-lists.
#derive(Eq, Debug)
pub struct ListItem {
  content : Array[Inline]
  children : Array[Block]
}

///|
/// Optional YAML frontmatter metadata at the top of a Markdown file.
#derive(Eq, Debug)
pub struct Frontmatter {
  title : String
  author : String
  date : String
  theme : String
  summary : String
}

///|
/// Parsed document combining optional frontmatter, blocks, and unresolved refs.
#derive(Eq, Debug)
pub struct Document {
  frontmatter : Frontmatter?
  blocks : Array[Block]
  missing_refs : Array[(Int32, String)]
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
  BulletList(Array[ListItem])
  OrderedList(Array[ListItem])
  TaskList(Array[TaskItem])
  Table(Array[Array[Inline]], Array[TableAlign], Array[Array[Array[Inline]]])
  Toc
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
