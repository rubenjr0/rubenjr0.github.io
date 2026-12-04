+++
title = "Internal Decisions"
description = "Fine-tuning thinking LLMs (1.7B–8B) to query themselves as single-pass decision models mid-trace, cutting reply tokens by 23–56%."
date = "2026-12-03"
weight = 0
[taxonomies]
tags = ["machine learning", "llm", "finetuning"]
[extra]
local_image = "images/internal-decisions.png"
+++

Thinking LLMs often waste tokens second-guessing themselves inside `<think>` blocks. **Internal Decisions** adds six special tokens and fine-tunes small reasoning models (LFM3-1.7B, MiniCPM5-2B, and IBM Granite 4.2 8B) to stop rambling and ask themselves a structured [System One](https://docs.typesafe.ai/concepts/system-one) question (`[noul]`, `[choice]`, or `[score]`) resolved in a single forward pass.

Across three model families (1.7B to 8B), internal decisions cut reply tokens by **23% to 56%** while keeping accuracy within 1.7 points of the control arm, and also boost standalone one-pass decision skill on LFM3-1.7B by **2.5×** on Decision Index 0.3.

Read the full write-up in the [blog post](/blog/internal-decisions/), or check out the code, `just` recipes, and figures in the [repository](https://git.rubenjr0.eu/rubenjr0/internal-decisions).
