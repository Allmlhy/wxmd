# wxmd v0.4.0 实测报告

将 6 份固定版本的 MoonBit 文档源码转换为内联 HTML，并检查可能影响发布的内容。[课程 README 第 37、38 行](https://github.com/moonbitlang/moonbit-course/blob/8613d5eb78f1451cb3cac040b57571d0782fe927/README.md#L37-L38)的两个样例代码链接缺少地址，WX008 均定位到了对应行。这个案例适合检验文档发布前的自动检查是否有效。

## 复现方法

在仓库根目录运行 `npm run benchmark`。也可以分步运行。

```sh
moon build --target js --release
node scripts/benchmark.mjs
```

[脚本](../scripts/benchmark.mjs)按提交下载表中各份原文并核对 SHA-256 前缀，只将 Markdown 当作编译输入。需要离线复跑时，设置环境变量 `WXMD_DOCS_DIR`，按 `仓库名/文件路径` 放入同版本文件，保留原始编码与换行。

- 实测环境为 Windows、Moon 0.1.20261218、Node.js 20.18.0，使用 release JS。使用 classic 主题、15px 字号，开启脚注、代码头、目录、阅读信息和中英文间距。
- 输入和 HTML 均按 UTF-8 字节计。标题包含 H1。链接统计按节点计入重复、相对和空链接，与文末去重脚注数不同。
- 每项先预热 1 次，再取 11 次中位数。编译列测量 `render_wechat_html_v2`，统计与体检列测量 `inspect_article_json` 及 JSON 解码。计时不含下载、DOM 绘制和公众号粘贴。耗时受硬件及运行时影响。

## 实测结果

| 固定版本输入 | 输入 B | HTML B | 标题 | 围栏块 | 链接 | 体检 | 编译 ms | 统计与体检 ms |
|---|---:|---:|---:|---:|---:|---|---:|---:|
| [moonbit-docs/README-zh.md](https://github.com/moonbitlang/moonbit-docs/blob/3646e7ec1a4c81ec2b786b0cc0cefc88bb1b2965/README-zh.md) | 603 | 4532 | 2 | 0 | 4 | 无 | 0.52 | 0.35 |
| [moonbit-docs/moonbit-tour/README-zh.md](https://github.com/moonbitlang/moonbit-docs/blob/3646e7ec1a4c81ec2b786b0cc0cefc88bb1b2965/moonbit-tour/README-zh.md) | 1287 | 10102 | 6 | 2 | 4 | 无 | 0.52 | 0.49 |
| [moonbit-compiler/README.zh.md](https://github.com/moonbitlang/moonbit-compiler/blob/d4ada10d212b5376f7f8bf49cd2fbaa275a395df/README.zh.md) | 4757 | 17736 | 8 | 2 | 15 | WX002 × 1，WX001 × 2 | 1.43 | 1.37 |
| [moonbit-course/README.md](https://github.com/moonbitlang/moonbit-course/blob/8613d5eb78f1451cb3cac040b57571d0782fe927/README.md) | 10459 | 46757 | 11 | 0 | 75 | WX008 × 2 | 2.95 | 2.89 |
| [moonbit-docs/next/language/packages.md](https://github.com/moonbitlang/moonbit-docs/blob/3646e7ec1a4c81ec2b786b0cc0cefc88bb1b2965/next/language/packages.md) | 13922 | 59103 | 16 | 19 | 19 | WX001 × 5 | 7.06 | 5.62 |
| [moonbit-docs/next/language/fundamentals.md](https://github.com/moonbitlang/moonbit-docs/blob/3646e7ec1a4c81ec2b786b0cc0cefc88bb1b2965/next/language/fundamentals.md) | 96030 | 513707 | 80 | 222 | 36 | WX001 × 12 | 35.34 | 40.98 |

## 结果边界

- 编译器 README 的 WX002 位于第 34 行，WX001 位于第 45、62 行。课程文档中的两处空链接可用 `node scripts/wxmd.mjs --lint README.md` 复现，输入须为表中固定版本的课程文件。
- Fundamentals 中 222 个围栏块含 194 个 `{literalinclude}`、19 个参见或提示指令、1 个 `{code-block}` 和 8 个直接标注为 `moonbit` 的围栏。wxmd 不会读取这些指令引用的外部源码，围栏数不能用来推断实际高亮的源码数。
- 文档站 README 中 4 个链接有 3 个为相对路径，仅 1 个 HTTP(S) 链接生成脚注。导入开源仓库文档后仍需复核相对资源。
- 这组数据验证了源码处理和诊断能力。微信草稿箱保存及手机端呈现另见[验收步骤](DEMO.md)。
