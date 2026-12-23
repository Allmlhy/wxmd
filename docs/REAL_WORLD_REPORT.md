# wxmd v0.3 真实文档实测报告（MoonBit 官方中文与语言文档）

为验证 **wxmd** 在真实复杂技术文档下的解析完整度、编译性能与微信公众号发布体检价值，我们使用 `moon build --target js --release` 编译产物，直接对 **6 份 MoonBit 官方 GitHub 仓库文档**（覆盖中文课程主页、中文编译器说明、新手指南及 96 KB 语言基础长文）进行了端到端实测。

## 一、实测环境与命令

- **工具链**：`moon 0.1.20261218`（`--target js --release`）
- **运行环境**：Node.js v20.18.0（热身 1 次后计时）
- **编译配置**：`theme = classic`，同时开启 **外链自动转文末脚注**、**Mac 代码头**、**文章目录 TOC**、**阅读信息栏**、**中英文自动间距**

## 二、编译性能与体检汇总表

| 官方文档来源 | 原文大小 | 输出内联 HTML | 编译耗时 | 字数 | 标题 | 代码块 | 链接 | 体检发现 |
|:---|---:|---:|---:|---:|---:|---:|---:|:---|
| [`moonbit-docs/README-zh.md`](https://github.com/moonbitlang/moonbit-docs/blob/main/README-zh.md) | 408 B | 4.0 KB | **0.35 ms** | 124 | 1 | 0 | 4 | 无告警 |
| [`moonbit-docs/moonbit-tour/README-zh.md`](https://github.com/moonbitlang/moonbit-docs/blob/main/moonbit-tour/README-zh.md) | 770 B | 9.3 KB | **0.76 ms** | 305 | 5 | 2 | 4 | 无告警 |
| [`moonbit-compiler/README.zh.md`](https://github.com/moonbitlang/moonbit-compiler/blob/main/README.zh.md) | 3.2 KB | 16.0 KB | **2.51 ms** | 1,067 | 8 | 2 | 15 | 1×`WX002`, 2×`WX001` |
| [`moonbit-course/README.md`](https://github.com/moonbitlang/moonbit-course/blob/main/README.md) | 7.8 KB | 42.5 KB | **10.48 ms** | 1,832 | 10 | 0 | 74 | **2×`WX008`（真实空链接）** |
| [`moonbit-docs/next/language/packages.md`](https://github.com/moonbitlang/moonbit-docs/blob/main/next/language/packages.md) | 13.9 KB | 58.8 KB | **11.82 ms** | 2,118 | 15 | 19 | 19 | 5×`WX001` |
| [`moonbit-docs/next/language/fundamentals.md`](https://github.com/moonbitlang/moonbit-docs/blob/main/next/language/fundamentals.md) | 96.0 KB | 513.5 KB | **59.34 ms** | 13,885 | 79 | 222 | 36 | 12×`WX001` |

## 三、实测中抓出的真实问题与引擎改进

1. **在官方文档里抓出真实可修复问题**：
   - `moonbitlang/moonbit-course/README.md` 第 37、38 行表格中存在两处尚未填写地址的空链接（`[13 神经网络 样例代码]()` 与 `[14 堆栈虚拟机 样例代码]()`），被 `WX008` 精准定位；
   - `moonbitlang/moonbit-compiler/README.zh.md` 第 34 行存在未标注语言的代码围栏（`WX002`），第 45、62 行命令超过 72 字符，在手机端微信阅读易出现横向滚动条（`WX001`）。
2. **由真实文档驱动的 v0.3 解析器增强**：
   - `moonbit-compiler/README.zh.md` 大量使用大小写混合的**简写引用链接**（如 `[MoonBit]` 对应文末 `[Moonbit]: https://www.moonbitlang.cn`），v0.3 已完整支持该语法，使该文档解析出的有效链接数从 10 提升至 15 并自动去重生成脚注；
   - `fundamentals.md` 中的围栏代码块带有 `moonbit nocheck` 等附加属性，v0.3 在 Mac 代码块标题栏中自动归一化语言名（仅展示 `MOONBIT`），同时保持语法高亮正常生效。
3. **性能表现**：
   - 常规公众号文章（1,000–3,000 字）编译耗时在 **0.5–11 ms** 之间，浏览器端每次按键实时编译无任何卡顿；
   - 96 KB 含 222 个代码块的超长语言手册也仅需 **59.34 ms** 即可完成全部解析、语法高亮与内联样式编译。
