# 02 · context-cost — 估算 Agent Skill 的上下文开销

## 用途

Agent Skills 用「渐进式披露」加载内容：`SKILL.md` 的 YAML frontmatter（name +
description）对**每一个** skill 都常驻上下文，是无论用不用都要付的固定税；正文
markdown 只在 skill 被激活时才进上下文。这个脚本把两者的字节数分开算出来，让你
在装一堆 skill 之前先看到账单价。

- L1 = frontmatter 字节（常驻税）
- L2 = 正文 markdown 字节（按需付费）
- token 数用 `ceil(bytes / 4)` 粗估，不是真分词器

## 用法

```sh
sh bin/cost.sh tests/fixtures/demo/SKILL.md     # 单个文件
sh bin/cost.sh tests/fixtures/tree              # 扫一棵目录树，每个 SKILL.md 一行
```

输出为制表符分隔、无表头：
`path  total  L1_bytes  L2_bytes  L1_tokens  L2_tokens`

退出码：`0` 正常；`1` 没找到 SKILL.md 或文件缺 frontmatter；`2` 用法错误（无参数 / 路径不存在）。

依赖：POSIX sh + awk + find（在 mawk 1.3.4 上测过）。

## 验证

```sh
cd 02-context-cost && sh tests/verify.sh
```

## 已知限制

- token 估算是 `bytes/4` 的粗略启发式，偏保守，不等于真实 tokenizer 结果。
- 只统计 frontmatter 与正文，不统计被正文引用的资源文件。
