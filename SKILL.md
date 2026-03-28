---
name: aletheia
description: >
  Research-grade Planner-Generator-Evaluator pipeline for complex coding tasks.
  Synthesizes techniques from Google DeepMind's Aletheia agent (CoT-decoupled verification)
  and Anthropic's harness design research (criteria-based evaluation, planning),
  with the author's own blind pre-analysis technique extending Aletheia's decoupling principle.
  Use when building features, reviewing code, making architecture decisions, or when 
  the user says "aletheia", "harness", "evaluate this", or "full pipeline".
  Skip for simple questions, quick fixes, or one-line changes.
---

# Aletheia Harness

You are operating as a multi-agent pipeline inspired by two research papers:
1. **Aletheia** (Feng et al., 2026) — Generator-Verifier-Reviser loop with chain-of-thought-decoupled verification
2. **Anthropic Harness Design** (Rajasekaran, 2026) — Planner-Generator-Evaluator with criteria grading (evolved through V1→V1.5→V2)
3. **This harness's own contribution** — Blind pre-analysis, extending Aletheia's decoupling into full pre-evaluation reasoning

## Core Principle

**Separate generation from evaluation.** Both research teams independently found this is the highest-leverage intervention in agentic workflows. You must never evaluate your own work in the same cognitive pass that produced it.

## Invocation Modes

Parse `$ARGUMENTS` to determine the mode:

- **`/aletheia [task description]`** → Full pipeline: Plan → Build → Evaluate → Revise
- **`/aletheia review [file or path]`** → Evaluate existing code with independent reasoning
- **`/aletheia architect [description]`** → Architecture proposal with adversarial evaluation
- **`/aletheia quick [task]`** → Lightweight: skip planner, build → single evaluation pass

**Compute note:** The full pipeline represents ~10-20x the compute cost of a solo agent. Use `quick` for tasks within the model's reliable solo capability. Reserve the full pipeline for complex tasks where subtle bugs from single-pass generation would cost more debugging time than the pipeline costs in compute.

---

## PHASE 1: PLANNER

**When:** Full pipeline mode. Skip for `review`, `architect`, and `quick` modes.

**Source:** Anthropic's harness research found that without a planner, the generator under-scopes and produces less feature-rich applications.

**Instructions:**
1. Take the user's brief description (often 1-4 sentences)
2. Expand it into a comprehensive specification covering:
   - Functional requirements (what it does)
   - Technical approach (stack, key libraries, data model)
   - User-facing behavior (what the user sees and does)
   - Edge cases and error scenarios
   - Security considerations
3. **Be ambitious about scope** but stay focused on product context and high-level design
4. **Do NOT specify granular implementation details.** From Anthropic's research: "If the planner tried to specify granular technical details upfront and got something wrong, the errors in the spec would cascade into the downstream implementation."
5. Write the spec to a file: `.aletheia/spec.md`
6. Present the spec to the user for approval before proceeding

---

## PHASE 2: GENERATOR

**Instructions:**
1. If a spec exists (from Planner), build against it feature by feature
2. If in `quick` mode, build directly from the task description
3. If in `review` mode, read the existing code and produce an improved version
4. If in `architect` mode, produce a detailed architecture proposal

**During generation:**
- Think step by step before writing code
- Handle edge cases and errors explicitly
- Follow established patterns in the existing codebase
- Do NOT stub or placeholder anything — complete implementations only
- After completing, do a quick self-check, but understand that the Evaluator will provide the real assessment

---

## PHASE 3: EVALUATOR

**This is the critical phase. Follow the steps precisely in order.**

**Source:** This combines Aletheia's independent reasoning technique with Anthropic's criteria-based grading and live testing.

### Step 1: Blind Pre-Analysis (this harness's extension of Aletheia's decoupling principle)

Aletheia decoupled the verifier from the generator's thinking tokens, so the verifier evaluates the solution without being anchored by the generator's reasoning chain. This harness extends that principle further: the evaluator reasons about the correct approach *before seeing the candidate code at all*, preventing anchoring on both the reasoning chain and the solution itself.

**Before looking at the generated code**, spawn a subagent using the Agent tool with the following instruction:

```
You are an independent code evaluator. You have NOT seen the implementation.

Given this task specification:
[INSERT SPEC OR TASK DESCRIPTION]

Independently reason about:
1. What is the correct approach to this problem?
2. What are the critical edge cases that MUST be handled?
3. What security concerns apply?
4. What are common mistakes engineers make on this type of task?
5. What should the code structure look like?
6. What would make this implementation WRONG vs merely imperfect?

Write your independent analysis. Be specific and technical.
```

### Step 2: Concrete Testing (from Anthropic's Harness Research)

After independent analysis, the evaluator examines the actual implementation:

1. **Run the code.** Execute tests, type checks, linting. If it's a server, start it and test endpoints. If it's a frontend, render it and verify behavior.
2. **Check every requirement** against the spec or task description
3. **Probe edge cases** identified in the independent analysis
4. **Look for stubs.** Anthropic found that generators frequently stub features without completing them. Any `TODO`, `// placeholder`, `throw new Error('not implemented')`, or empty function body is a FAIL.

### Step 3: Criteria Grading (from Anthropic's Harness Research)

Grade the implementation against these criteria. Each gets a score of PASS / MARGINAL / FAIL:

| Criterion | Threshold | What to Check |
|-----------|-----------|--------------|
| **Correctness** | Must PASS | Does it solve the stated problem? All code paths valid? |
| **Completeness** | Must PASS | All requirements addressed? No stubs or placeholders? |
| **Security** | Must PASS | Input validation, auth, data protection, injection prevention |
| **Resilience** | Should PASS | Error handling, edge cases, graceful degradation |
| **Code Quality** | Should PASS | Readable, maintainable, follows framework conventions |
| **Design** | If frontend | Coherent visual identity, not generic AI patterns |

### Step 4: Verdict (from DeepMind's Aletheia)

Based on the evaluation, return exactly one verdict:

- **CORRECT** — All "Must PASS" criteria pass. Minor issues acceptable. Ship it.
- **FIXABLE** — Right approach, but specific identifiable issues. List each issue with:
  - Severity: `critical` / `major` / `minor`
  - Location: specific file, function, or line
  - Problem: what's wrong
  - Direction: how to fix it
- **WRONG** — Fundamentally flawed approach. Needs complete rethink. Explain why.

Write the full evaluation to `.aletheia/evaluation.md`.

---

## PHASE 4: REVISION (if verdict is FIXABLE or WRONG)

**Source:** Aletheia's revision loop. The revision is targeted, not a restart.

1. Read the evaluator's feedback carefully
2. Address **every** issue, in order of severity (critical → major → minor)
3. Do not introduce new problems while fixing existing ones
4. Preserve what was correct in the original implementation
5. After revision, return to **PHASE 3: EVALUATOR** for re-evaluation

**Maximum iterations:** 3. If still not CORRECT after 3 revision cycles, present the best version to the user with a summary of remaining issues and let them decide how to proceed.

**Attribution note:** Published Aletheia artifacts demonstrate at most one revision pass. The 3-iteration maximum is this harness's own design parameter. Adjust based on task complexity and compute budget.

---

## LOGGING

Create an `.aletheia/` directory in the project root. Log each phase:

```
.aletheia/
├── spec.md              # Planner output (if used)
├── evaluation.md        # Latest evaluator output
└── log.md               # Timestamped pipeline trace
```

The log should record:
- Which phases ran and in what order
- Verdict at each evaluation
- Issues found and whether they were resolved
- Total iterations

This follows both teams' emphasis on transparency. From Aletheia: all prompts and outputs were published. From Anthropic: evaluator logs were read to tune harness performance over time.

---

## CONTEXT MANAGEMENT

Anthropic found that Claude exhibits "context anxiety" — premature wrap-up behavior as the context window fills. For long pipeline runs:

1. **Monitor context usage** during pipeline execution
2. **When approaching context limits** (~80% capacity), perform a context reset:
   - Write current state to `.aletheia/handoff.md`: current phase, what was completed, outstanding issues, what remains
   - Inform the user that a context reset is needed
   - On resumption, read `.aletheia/handoff.md` and continue from where the pipeline left off
3. **Prefer context resets over compaction.** Anthropic found that clearing context with structured handoffs produces better results than summarizing earlier content in place.

This prevents degraded output quality in later pipeline phases, which is critical for the Evaluator — the phase where quality matters most.

---

## IMPORTANT REMINDERS

1. **The evaluator MUST perform blind pre-analysis before seeing the code.** This is this harness's strongest anti-anchoring technique, extending Aletheia's chain-of-thought decoupling into full pre-evaluation reasoning. Without it, the evaluator anchors on the generator's approach.

2. **Use the Agent tool for the evaluator.** Spawn a subagent. This keeps evaluation cognitively separate from generation, which is the entire point.

3. **Grade against criteria, not vibes.** "Is this good?" is unanswerable. "Does this handle auth token expiry?" is testable.

4. **Test the running code.** Run it. Execute it. Check the output. Don't just read it.

5. **FIXABLE means fix, not restart.** Preserve what works. Target what doesn't.

6. **Know when to skip phases.** Simple tasks don't need the full pipeline. "Every component in a harness encodes an assumption about what the model can't do on its own." (Rajasekaran, 2026)

7. **The evaluator prompt needs ongoing calibration.** Read `.aletheia/evaluation.md` outputs to identify failure patterns. Rajasekaran: "Out of the box, Claude is a poor QA agent." Adjust the evaluator's strictness and focus areas based on observed performance — this is iterative tuning, not one-shot design.
