+++
title = "Internal Decisions"
description = "Nothing to see here... yet."
+++

# Internal Decisions

Thinking LLMs can spend a long time "arguing with themselves" about things they kinda already know. If you watch a `<think>` block, the model often finds the answer early, then keeps going back and forth, burning tokens second-guessing itself before it lands on the same answer. In bad cases, this turns into a [doom loop](https://askzyro.com/blog/what-is-an-ai-doom-loop): the model circles the same thoughts and never moves on ([Circular Reasoning, 2026](https://arxiv.org/abs/2601.05693)).

I trained three small models (1.7B to 8B) to stop and ask themselves a quick question instead. They use 23% to 56% fewer tokens, with barely any degradation (accuracy stays within 2 points of the original).

## LLM-based decision models

A decision model does not write text. You give it some input and a question with fixed answers. It reads the probability of each answer in one forward pass and gives them back. This is fast, usually well under a second.

[System One](https://docs.typesafe.ai/concepts/system-one) is a common format for these questions. It has three types:

- `noul`: yes or no.
- `choice`: pick one option from a list.
- `score`: pick a level on an ordered scale (for example: low, medium, high).

Why are people using heavy LLMs as decision models (like [Clef](https://huggingface.co/Cloudflare/clef), built on [Qwen3.8 27B](https://huggingface.co/Qwen/Qwen3.8-27B)) when lighter classifiers (like [BERT](https://huggingface.co/google-bert/bert-base-uncased)) exist? Because of built-in knowledge. LLMs have a lot more information in them. That's partly why they are so big.

Still, loading a whole LLM into VRAM just to make decisions is a bit of a waste! Could we use them as *both* decision models and text-generation models?

## Two-in-one

What if you could load one set of weights into VRAM and use it as both a normal LLM and a decision model? I thought about this some time ago, and shortly after, the IBM Granite team released [Granite-Switch](https://huggingface.co/blog/ibm-granite/granite-switch-4-1), proving that, yes, it can be done!

Now take it one step further: what if the model could call *itself* as a decision model while it generates text?

Take a normal LLM, add a few special tokens, and fine-tune it on examples of when to use them. Now, when it would normally go back and forth, it stops writing prose and asks itself a quick System One question. The client reads the answer in a single forward pass, puts it back into the text, and the model keeps going.

## How it works

In many situations, a quick decision is all the model needs.

For example, if you ask: *"Our checkout page slows down every Monday morning. What's the likely cause, and what should we try first?"*

Normally, a thinking model rambles:

```text
<think>
Let's see... slow only on Mondays. Could it be a bad database query? Or
client-side JS? Wait, Mondays usually mean a traffic spike after the weekend.
Let me double-check if a cron job could cause this too... probably traffic.
Now, how should they fix it? We could rewrite the DB schema, scale up the
servers, or add caching. Rewriting the schema is too heavy. Scaling servers
works, or maybe caching is cheaper first... Let's weigh both...
</think>
```

All that back-and-forth can turn into two quick chained decisions:

```text
<think>
Checkout is slow only on Monday mornings.

[decide]
[choice] Likely cause?
A: Monday traffic spike
B: Weekend cron job
C: Slow DB query
[answer] A
[/decide]

[decide]
[choice] Best first fix for a traffic spike?
A: Add caching
B: Scale up servers
C: Rewrite DB schema
[answer] A
[/decide]
</think>
```

At `[answer]`, the client reads the probabilities of `A`, `B`, `C` in one pass, picks the top one, puts it back into the stream, and closes the block with `[/decide]`.

The model can fire a decision anywhere: mid-thinking to pick a path, during the reply, or at the end to lock in a final answer. It can use any of the three types: `[noul]`, `[choice]`, or `[score]`.

![How internal decisions work](../artifacts/figures/03_how_it_works.png)

*Diagram courtesy of Gemini 4 Neon. I suck at creating these.*

Here is a real example on MiniCPM5-2B, with an ARC-Challenge question it never saw in training: what must be the same for two atoms to both be copper?

![Real trace comparison on MiniCPM5-2B](../artifacts/pipeline_runs/openbmb--MiniCPM5-2B/eval/figures/02_real_trace_comparison.png)

From 1,136 tokens in 23.3s down to 96 tokens in 2.1s. Instead of "arguing with itself" about atoms and electrons, it just "consults itself" and picks the right answer right away!

## Pipeline

To train a base model to do this:

1. Take a base model and add 6 tokens for the decision tags (reusing unused vocab slots when the model has them).
2. Run it on training splits of standard benchmarks and save its thinking traces.
3. Have a teacher (a smarter model, or the model itself) review the traces and mark which parts could be replaced by decisions. The repo includes a `rewrite-deliberation` skill with the exact rules for this.
4. Fine-tune a LoRA on standalone decision data plus these new traces, then merge it into the base weights.

**Important:** the teacher does NOT correct mistakes. It only shows where the model could have used a decision to reach the same conclusion faster.

Then, once you have your final model, you can:

- Serve the merged model on stock vLLM with a small client wrapper that keeps decision blocks valid and picks the top answer at `[answer]`.
- Run the eval splits against a control arm (same model, with decisions blocked) to make sure the speedup comes from decisions and not fine-tuning drift.

The repo ships `just` recipes for every step. See [Reproducibility](#reproducibility) for the exact commands.

## Results

Across three model families (1.7B to 8B), internal decisions cut reply tokens by 23% to 56%. Accuracy stays within 1.7 points of the control arm. Most of the savings come from long, rambling traces:

| Model | Held-out Qs | Reply Tokens | Wall Time | Accuracy (vs. Control) | Broken Blocks |
| --- | ---: | ---: | ---: | --- | ---: |
| **LFM3-1.7B** | 300 | -39% to -56%* | -34% to -43%* | Flat | 0 / 881 |
| **MiniCPM5-2B** | 2,791 | -23% | -22% | -0.2pp (84.1% vs 84.3%) | 30 / 1,847 (1.6%)** |
| **Granite 4.2 8B** (8-bit) | 2,791 | -25% | -7% | -1.7pp (78.8% vs 80.5%) | 0 / 2,546 |

*\*LFM3-1.7B shows a range across the three benchmarks. The other rows are pooled.*

*\*\*On MiniCPM5-2B, 29 of the 30 broken blocks happened on GSM8K, where the model got too wordy inside option lines and hit the per-block token cap before `[answer]`. The client wrapper catches these and lets the model keep thinking normally.*

### LFM3-1.7B

I started with [`LiquidAI/LFM3-1.7B`](https://huggingface.co/LiquidAI/LFM3-1.7B). It is small, has a friendly license, and Liquid's own [`d1-2B`](https://huggingface.co/LiquidAI/d1-2B) decision model is built on this family, so it was a good base to test the idea.

Across 300 held-out questions (ARC-Challenge, MMLU-Pro, GSM8K), internal decisions cut tokens by 39% to 56% and wall time by 34% to 43%, with flat accuracy and 0 broken blocks across 881 decisions.

![LFM3-1.7B benchmark summary](../artifacts/figures/01_benchmark_summary.png)

Here is an unseen rating prompt where it fires `[score]` instead of second-guessing every option:

![LFM3-1.7B real trace comparison](../artifacts/figures/02_real_trace_comparison.png)

### MiniCPM5-2B

Next, I ran the same pipeline on [`openbmb/MiniCPM5-2B`](https://huggingface.co/openbmb/MiniCPM5-2B), another small reasoning model from a different family, to check if this generalizes beyond LFM3 on a larger eval set (2,791 held-out questions).

Accuracy stays flat (84.1% vs 84.3% control), while tokens drop 23% and wall time drops 22%.

![MiniCPM5-2B benchmark summary](../artifacts/pipeline_runs/openbmb--MiniCPM5-2B/eval/figures/01_benchmark_summary.png)

It fires 941 decisions mid-trace and 876 at the end. Most of the token savings come from long traces (it cuts 1k+ token traces by 28% to 31% and leaves short answers intact):

![MiniCPM5-2B token savings by trace length](../artifacts/pipeline_runs/openbmb--MiniCPM5-2B/eval/figures/03_length_savings.png)

On a small set of 20 rating prompts it has never seen, it uses `[score]` on 11.

### IBM Granite 4.2 8B

Finally, I wanted to see how this scales to a bigger model, and whether training in 8-bit (`--quant 8bit`) lets an 8B model fit on a 16 GB GPU. The full run on [`ibm-granite/granite-4.2-8b`](https://huggingface.co/ibm-granite/granite-4.2-8b) took ages, but it worked.

On the same 2,791 held-out questions, reply tokens drop 25% and wall time drops 7%, with 0 broken blocks across 2,546 decisions. Accuracy stays flat on ARC-Challenge (89.6% vs 90.1%) and MMLU-Pro (42.7% vs 42.3%), but drops on GSM8K (77.5% vs 80.7%; pooled 78.8% vs 80.5% control).

![Granite 4.2 8B benchmark summary](../artifacts/pipeline_runs/ibm-granite--granite-4.2-8b/eval/figures/01_benchmark_summary.png)

Same pattern on trace length: long traces (1k+ tokens) drop 33% to 39%.

![Granite 4.2 8B token savings by trace length](../artifacts/pipeline_runs/ibm-granite--granite-4.2-8b/eval/figures/03_length_savings.png)

It fires 1,470 decisions mid-trace and 1,076 at the end. On the same 20 rating prompts, it uses `[score]` on 18. Here is one of them (1,282 tokens in 49.2s down to 37 tokens in 1.8s):

![Granite 4.2 8B real trace comparison](../artifacts/pipeline_runs/ibm-granite--granite-4.2-8b/eval/figures/02_real_trace_comparison.png)

### Bonus: a better standalone decision model

Training also makes the model much better *as a plain decision model* (no thinking: one question in, one answer out). On a 2,000-request sample of the [Decision Index 0.3](https://huggingface.co/spaces/multimodalart/jev-decision-index) (36 benchmarks), LFM3-1.7B gets a 2.5x higher unweighted decision skill than the zero-shot base (7.0 to 17.6) and runs 1.3x faster. I only ran this test on LFM3-1.7B.

![LFM3-1.7B Decision Index 0.3 results](../artifacts/figures/04_decision_index.png)

### Caveats

- Most of the eval is multiple choice (ARC-Challenge, MMLU-Pro), which fits `[choice]` well. GSM8K (open-ended math) is the weak spot. Granite loses 3.2 points on it, and 29 of MiniCPM5-2B's 30 broken blocks happen there.
- Almost every decision is a `[choice]` (2,534 of 2,546 on Granite). `[noul]` and `[score]` are rare outside the rating prompts.

## Reproducibility

Everything runs through the repo's `just` recipes on a single 16 GB GPU.

If you run without `--teacher`, the pipeline pauses after it exports the base-model traces, so an agent can rewrite them with the `rewrite-deliberation` skill. Run the same command again to resume through training and eval.

```bash
# LFM3-1.7B
just pipeline --base LiquidAI/LFM3-1.7B --seed 42 --out artifacts/pipeline_runs/lfm3 --vllm --eval

# MiniCPM5-2B
just pipeline --base openbmb/MiniCPM5-2B --seed 42 --out artifacts/pipeline_runs/openbmb--MiniCPM5-2B --vllm --eval

# IBM Granite 4.2 8B
just pipeline --base ibm-granite/granite-4.2-8b --seed 42 --quant 8bit --paged-adamw8bit --out artifacts/pipeline_runs/ibm-granite--granite-4.2-8b --vllm --eval
```

- Seeds: all three models trained with seed `42`. The MiniCPM5-2B eval ran with seed `0`.
- Precision: LFM3-1.7B and MiniCPM5-2B trained in full precision. Granite 4.2 8B used `--quant 8bit` and `--paged-adamw8bit`.
- Trace annotation: Gemini 4 Neon rewrote the base-model training traces with the `rewrite-deliberation` skill (thinking set to `medium` for LFM3-1.7B and Granite 4.2 8B, and `xhigh` for MiniCPM5-2B).

## What's next

- Feed the decision's confidence back to the model along with the chosen answer (or gate early stops in the client when confidence is low). High confidence means "keep going", and low confidence could tell the model to slow down and double-check.
- Add an optional correction mode during annotation. Today the teacher never fixes mistakes. Letting it correct wrong decisions would distill the teacher's knowledge into the model and could make it smarter, but that starts to look like benchmaxxing, so I left it out for now.

The code, recipes, and figures are all in the [repo](https://git.rubenjr0.eu/rubenjr0/internal-decisions). If you try it on another model, I'd love to see your numbers.

## Links

- Code: [internal-decisions](https://git.rubenjr0.eu/rubenjr0/internal-decisions)
- Models: [LFM3-1.7B](https://huggingface.co/LiquidAI/LFM3-1.7B), [MiniCPM5-2B](https://huggingface.co/openbmb/MiniCPM5-2B), [Granite 4.2 8B](https://huggingface.co/ibm-granite/granite-4.2-8b)
- Decision models: [System One](https://docs.typesafe.ai/concepts/system-one), [Clef](https://huggingface.co/Cloudflare/clef), [Liquid d1-2B](https://huggingface.co/LiquidAI/d1-2B), [Granite-Switch](https://huggingface.co/blog/ibm-granite/granite-switch-4-1)
- Benchmark: [Decision Index](https://huggingface.co/spaces/multimodalart/jev-decision-index)
- Doom loops: [What is an AI doom loop?](https://askzyro.com/blog/what-is-an-ai-doom-loop), [Circular Reasoning: Understanding Self-Reinforcing Loops in Large Reasoning Models](https://arxiv.org/abs/2601.05693)
