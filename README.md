# Aletheia Harness

A Claude Code skill for multi-agent coding pipelines, built on research from Google DeepMind and Anthropic.

> "The space of interesting harness combinations doesn't shrink as models improve. Instead, it moves."
> — Prithvi Rajasekaran, Anthropic Labs

---

## Author

**Abdul Bari** — CS (AI/ML), San Francisco State University.

In early 2026, two research groups published work on the same problem within weeks of each other. DeepMind's Aletheia team was building agents for autonomous math research. Anthropic's Labs team was building agents for long-running software engineering. Neither group was aware of the other's work, but they landed on the same core finding: if you separate the agent that writes code from the agent that judges it, the results improve more than any other single intervention.

What caught my attention was that each team also discovered techniques the other missed. Aletheia's verifier is decoupled from the generator's chain-of-thought, so it can't be led down the same reasoning path that produced a flawed solution. Anthropic's evaluator grades against concrete criteria and actually runs the code, clicking through live applications. But Aletheia had no planner (math problems arrive pre-specified), and Anthropic's evaluator shares the same agent context as the generator (no chain-of-thought decoupling).

This project combines both, and adds one thing of its own: **blind pre-analysis**. Before the evaluator sees any generated code, it reasons about what the correct approach should be. Aletheia decoupled the verifier from the generator's reasoning; this goes a step further and decouples it from the solution itself. The evaluator forms expectations first, then compares. That's not from either paper. That's mine.

The result is a Planner → Generator → Evaluator → Reviser pipeline that neither team built individually.

---

## The Problem

Models are bad at judging their own work. This isn't a skill issue that scales away with better models; it's structural. When you ask an agent to evaluate code it just wrote, it tends to praise it. Rajasekaran put it plainly: agents "tend to respond by confidently praising the work, even when, to a human observer, the quality is obviously mediocre."

The other failure modes are familiar to anyone who's used agentic coding tools. Models lose coherence on long tasks. They stub features and move on. They solve the easy version of the problem instead of the one you asked for. These patterns persist across model generations.

The question worth asking isn't whether the next model will be better at single-pass generation (it will), but whether you can get more out of it by structuring the workflow around its blind spots.

---

## Research Basis

### Aletheia — Google DeepMind (February 2026)

**Paper:** [Towards Autonomous Mathematics Research](https://arxiv.org/abs/2602.10177)
**Authors:** Tony Feng, Trieu H. Trinh, et al.
**Code:** [github.com/google-deepmind/superhuman/tree/main/aletheia](https://github.com/google-deepmind/superhuman/tree/main/aletheia)

Aletheia is a math research agent built on Gemini Deep Think. It produced publication-grade mathematics, including a full research paper with zero human intervention. The architecture is a Generator → Verifier → Reviser loop in natural language.

The important thing about Aletheia's verifier is what it doesn't see. It receives the problem and the candidate solution, but never the generator's chain-of-thought. The reasoning tokens that led to the solution are stripped away. This matters because those tokens can be persuasive even when they're wrong. From the paper: "Decoupling a reasoning model's final output from its intermediate thinking tokens, and adding well-chosen prompt scaffolding, enables the model to recognize flaws it initially overlooked during generation."

The verification prompt (Appendix A of the FirstProof companion paper) instructs the evaluator to "rigorously evaluate a problem and candidate solution," looking for "logical fallacies, unstated assumptions, calculation errors, or lack of rigor." The verifier returns one of three verdicts: CORRECT, FIXABLE, or WRONG.

Key results:
- The Generate-Verify-Revise loop beat raw Deep Think at equivalent compute budgets
- On PhD-level problems, the agent only answered ~60% of questions but was right >82% of the time on those it attempted. It knows when it doesn't know.
- Structured verdicts forced clear decisions. No hedging.

### Harness Design for Long-Running Applications — Anthropic Labs (March 2026)

**Post:** [anthropic.com/engineering/harness-design-long-running-apps](https://www.anthropic.com/engineering/harness-design-long-running-apps)
**Author:** Prithvi Rajasekaran, Anthropic Labs

Anthropic's Labs team built a multi-agent architecture for full-stack application development, inspired by GANs. The architecture evolved through three versions:

- **V1 (frontend):** Generator + Evaluator. The evaluator used Playwright MCP to navigate live pages, take screenshots, and interact with the application before scoring. 5-15 iterations, about 4 hours per run.
- **V1.5 (full-stack):** Added a Planner. Introduced sprint contracts where the Generator and Evaluator negotiate what "done" means before each sprint.
- **V2 (Opus 4.6):** Dropped sprints entirely. The model sustains coherence well enough that sprint decomposition became overhead. Simplified to Planner + Generator + a single evaluation pass at the end.

The two techniques that matter most:

**Criteria-based evaluation.** Instead of asking "is this good?", the evaluator grades against specific dimensions: design quality, originality, craft, functionality. Each has a weight and a threshold. This turns a subjective judgment into something a model can do reliably. The criteria also shaped the generator's behavior before any evaluator feedback, just by being part of the system prompt.

**Adversarial separation.** "Tuning a standalone evaluator to be skeptical turns out to be far more tractable than making a generator critical of its own work."

Key results:
- Without the Planner, the generator under-scopes. Given a raw prompt, it builds less than it would if you spec'd the work first.
- The evaluator catches real bugs, but needs calibration. "Out of the box, Claude is a poor QA agent. In early runs, I watched it identify legitimate issues, then talk itself into deciding they weren't a big deal and approve the work anyway."
- The full harness costs about 10-20x a solo agent run (solo: ~20 min/$9 vs. full harness: ~6 hr/$200 on a retro game maker). Worth it for complex tasks. Not for simple ones.

---

## What This Harness Combines

Both teams found, independently, that separating generation from evaluation is the highest-leverage move. Beyond that, each discovered things the other didn't:

| Technique | Source | How it's used here |
|-----------|--------|-------------------|
| CoT-decoupled verification | DeepMind (Aletheia) | Evaluator is a separate agent, decoupled from the generator's reasoning |
| Blind pre-analysis | **This harness** (extending Aletheia) | Evaluator reasons about the correct approach *before* seeing any code |
| Structured verdicts (CORRECT / FIXABLE / WRONG) | DeepMind (Aletheia) | Forces clear decisions instead of vague feedback |
| Planner for spec expansion | Anthropic (V1.5+) | Short prompt becomes a full product spec before any code is written |
| Criteria-based grading | Anthropic | Concrete, weighted dimensions replace subjective quality judgments |
| Live application testing | Anthropic | Evaluator runs the code, not just reads it |
| Sprint contracts | Anthropic (V1.5 only; dropped in V2) | Historical. Replaced by single-pass evaluation. |
| Revision with specific feedback | DeepMind (Aletheia) | FIXABLE verdict triggers targeted fixes, not restarts |
| Logging | Both | Full pipeline trace preserved for tuning |

The novel piece is **blind pre-analysis**. Aletheia hides the generator's reasoning from the verifier. Anthropic doesn't decouple them at all. This harness hides the *entire solution* from the evaluator until it's formed its own expectations about what correct looks like. It's a stronger form of the same principle Aletheia identified: if you want honest evaluation, limit what the evaluator can anchor on.

The full evaluator sequence: blind pre-analysis → run and test the code → grade against criteria → structured verdict.

---

## Architecture

```
                    ┌─────────────┐
                    │   PLANNER   │  Expands task into full spec
                    └──────┬──────┘
                           │
                           ▼
                    ┌─────────────┐
              ┌────▶│  GENERATOR  │  Builds against the spec
              │     └──────┬──────┘
              │            │
              │            ▼
              │     ┌─────────────┐
              │     │  EVALUATOR  │  1. Blind pre-analysis
              │     │             │  2. Run and test the code
              │     │             │  3. Grade against criteria
              │     │             │  4. CORRECT / FIXABLE / WRONG
              │     └──────┬──────┘
              │            │
              │     ┌──────┴──────┐
              │     │             │
              │  FIXABLE       CORRECT ───▶ DONE
              │  or WRONG
              │     │
              └─────┘
```

### Agent Roles

**Planner** (from Anthropic)
- Takes a 1-4 sentence task description and expands it into a full specification
- Focuses on what the system should do, not how to implement every piece
- Rajasekaran found that over-specified plans cascade errors downstream: "If the planner tried to specify granular technical details upfront and got something wrong, the errors in the spec would cascade into the downstream implementation"

**Generator** (shared)
- Implements the spec feature by feature
- Does a quick self-check before handing off, but the real assessment comes from the Evaluator
- On revision: fixes specific issues from evaluator feedback without touching what already works

**Evaluator** (synthesis of both teams + this harness's blind pre-analysis)
- **Step 1, Blind Pre-Analysis:** Before looking at any code, reason about what the correct implementation should look like. What's the right approach? What are the edge cases? What mistakes are common for this kind of task? This is the harness's own technique, extending Aletheia's decoupling principle.
- **Step 2, Concrete Testing:** Run it. Execute tests, check types, lint. If it's a server, hit the endpoints. If it's a frontend, interact with it.
- **Step 3, Criteria Grading:** Score against weighted dimensions (see below).
- **Step 4, Verdict:** CORRECT, FIXABLE, or WRONG. If FIXABLE, each issue gets a severity, a location, and a fix direction.

### Evaluation Criteria

Adapted from Anthropic's framework, extended for general software:

| Criterion | Weight | What it checks |
|-----------|--------|---------------|
| **Correctness** | Critical | Does it solve the actual problem? Are all code paths valid? |
| **Completeness** | High | Every requirement addressed? No stubs or placeholders? |
| **Security** | High | Input validation, auth, injection prevention, data protection |
| **Resilience** | Medium | Error handling, edge cases, graceful degradation |
| **Code Quality** | Medium | Readable, maintainable, follows existing conventions |
| **Design Quality** | Medium (frontend only) | Coherent visual identity. No purple-gradient-over-white-card AI slop. |

FIXABLE means all Critical criteria pass but there are identifiable issues. WRONG means Critical criteria failed.

---

## Installation

### Global (all projects)

```bash
git clone https://github.com/zhadyz/aletheia-harness.git
mkdir -p ~/.claude/skills/aletheia
cp aletheia-harness/SKILL.md ~/.claude/skills/aletheia/SKILL.md
cp aletheia-harness/evaluator.md ~/.claude/skills/aletheia/evaluator.md
cp aletheia-harness/planner.md ~/.claude/skills/aletheia/planner.md
```

Or: `cd aletheia-harness && bash install.sh`

### Project-level

```bash
mkdir -p .claude/skills/aletheia
cp aletheia-harness/SKILL.md .claude/skills/aletheia/SKILL.md
cp aletheia-harness/evaluator.md .claude/skills/aletheia/evaluator.md
cp aletheia-harness/planner.md .claude/skills/aletheia/planner.md
```

---

## Usage

```
/aletheia Build a rate limiter middleware for Fastify using Redis with sliding window algorithm
/aletheia review src/routes/auth.ts
/aletheia architect Design a webhook processing system with retry logic and dead letter queues
/aletheia quick Fix the N+1 query in the user dashboard endpoint
```

`/aletheia` runs the full pipeline. `quick` skips the planner and does a single evaluation pass. `review` evaluates existing code. `architect` produces a design proposal with adversarial evaluation.

---

## Design Principles

**1. The generator will produce flawed output.** Plan for it. Both papers found this. The harness exists to catch errors, not prevent them.

**2. Evaluate blind, then evaluate concrete.** The evaluator forms expectations before it sees the code, then tests the code against reality. This two-phase approach catches both conceptual flaws (wrong approach) and implementation flaws (right approach, buggy execution).

**3. Grade against criteria, not feelings.** "Is this code good?" is not a question a model can answer reliably. "Does this handle auth token expiry?" is.

**4. Run the code.** Anthropic's evaluator caught critical bugs by clicking through the live application. Static review misses integration issues, broken wiring, and behavior that only shows up at runtime.

**5. Fix, don't restart.** FIXABLE means the approach is sound but there are specific problems. Fix those problems. Only WRONG triggers a rethink. Published Aletheia artifacts show at most one revision pass; the 3-iteration cap here is my own design choice.

**6. Every harness component is a bet against the model.** "Those assumptions are worth stress testing, both because they may be incorrect, and because they can quickly go stale as models improve." If the model gets good enough to not need a component, drop it.

**7. Log everything.** Both teams emphasized this. Aletheia published all prompts and outputs. Anthropic tuned their evaluator by reading its logs. The skill writes all phases to `.aletheia/` for the same reason.

---

## Tuning the Harness

This is meant to be modified. What works depends on the model, the task, and the domain.

**Use the full pipeline for:**
- Complex, multi-feature builds
- Ambiguous scope that benefits from spec expansion
- Production-critical code

**Skip the Planner for:**
- Tasks with clear, well-specified requirements
- Bug fixes where you already know the scope

**Skip the Evaluator for:**
- Simple, isolated functions
- Tasks well within the model's comfort zone
- When speed matters more than thoroughness

The full pipeline costs roughly 10-20x what a solo agent costs. Rajasekaran: "The evaluator is not a fixed yes-or-no decision. It is worth the cost when the task sits beyond what the current model does reliably solo."

### Evaluator Calibration

The evaluator prompt ships as a starting point. It needs tuning. Rajasekaran was direct about this: "Out of the box, Claude is a poor QA agent." His team went through multiple cycles of reading evaluator logs and adjusting the prompt before the evaluator produced reliable judgments.

Watch for these patterns in your `.aletheia/evaluation.md` outputs:
- **Rubber-stamping:** finds real issues, then approves anyway
- **Style over substance:** obsesses over naming conventions while missing logic bugs
- **False strictness:** fails code for criteria that don't apply to the task
- **Stub blindness:** gives CORRECT to code with TODO comments and empty function bodies

Read the evaluator's output after your first few runs. Adjust where it's wrong. This is iterative, not one-shot.

---

## Cost and Compute

Anthropic published numbers from their harness runs:

| Setup | Time | Cost |
|-------|------|------|
| Solo agent | ~20 min | ~$9 |
| Full harness (retro game maker) | ~6 hr | ~$200 |
| Full harness (browser DAW) | ~3 hr 50 min | ~$125 |

That's a 10-20x multiplier. The tradeoff: the full pipeline is worth it when a solo agent would produce output that's subtly broken in ways that cost you more time to debug than the pipeline costs to run. For straightforward tasks, just use the model directly.

---

## Context Management

On long pipeline runs, Claude can start wrapping up prematurely as the context window fills. Anthropic calls this "context anxiety." Their fix was context resets: clear the window entirely and resume from a structured handoff, rather than trying to summarize earlier content in place.

The harness writes state to `.aletheia/` at each phase. If a run approaches context limits, the current phase, outstanding issues, and remaining work are written to `.aletheia/handoff.md`. The pipeline resumes from a fresh context by reading that file.

---

## References

Feng, T., Trinh, T.H., Bingham, G., et al. (2026). "Towards Autonomous Mathematics Research." arXiv:2602.10177. [arxiv.org/abs/2602.10177](https://arxiv.org/abs/2602.10177)

Feng, T., et al. (2026). "Aletheia tackles FirstProof autonomously." arXiv:2602.21201. [arxiv.org/abs/2602.21201](https://arxiv.org/abs/2602.21201)

Rajasekaran, P. (2026). "Harness design for long-running application development." Anthropic Engineering Blog. [anthropic.com/engineering/harness-design-long-running-apps](https://www.anthropic.com/engineering/harness-design-long-running-apps)

Anthropic. (2025). "Building Effective Agents." [anthropic.com/research/building-effective-agents](https://www.anthropic.com/research/building-effective-agents). Describes the Evaluator-Optimizer workflow pattern, the direct ancestor of the evaluator loop used here.

Anthropic. (2025). "Effective harnesses for long-running agents." [anthropic.com/engineering/effective-harnesses-for-long-running-agents](https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents)

Google DeepMind. (2026). Aletheia prompts and outputs. [github.com/google-deepmind/superhuman/tree/main/aletheia](https://github.com/google-deepmind/superhuman/tree/main/aletheia)

---

## License

MIT

---

## Contributing

This is an open synthesis of published research. If you find techniques from other papers that fit the framework, open a PR with the research reference and proposed integration.
