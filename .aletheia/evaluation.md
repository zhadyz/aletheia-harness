# Aletheia Harness — Meta-Evaluation

**Task:** Evaluate whether this harness is an optimal implementation of the research it synthesizes.
**Mode:** Review (evaluating existing design against source articles)
**Date:** 2026-03-29

---

## Blind Pre-Analysis Summary

Before examining the implementation, an independent subagent identified what an optimal synthesis would require:

1. True CoT decoupling via separate agent invocations (not same conversation)
2. JSON for inter-phase communication artifacts
3. Few-shot examples in the evaluator prompt
4. Criteria-based scores mapped to CORRECT/FIXABLE/WRONG via thresholds
5. WRONG as terminal (no revision)
6. Revision capped at 1-2 cycles
7. Actual test execution in the evaluation phase
8. Blind pre-analysis as behavioral checklist, not alternative design
9. Abstention as a first-class output
10. Plan at "what not how" level of specificity

---

## Criteria Grading

### Faithfulness to Aletheia (DeepMind) — MARGINAL

**What it gets right:**
- Three-verdict system (CORRECT/FIXABLE/WRONG) directly from the paper
- CoT decoupling implemented via the Agent tool (subagent for evaluator)
- Revision loop after FIXABLE verdict
- Transparency via logging to `.aletheia/`

**What it gets wrong or diverges on:**

| Issue | Severity | Detail |
|-------|----------|--------|
| WRONG is not terminal | **Critical** | The harness treats WRONG the same as FIXABLE in Phase 4: "if verdict is FIXABLE or WRONG" → revision. In Aletheia, WRONG means "fundamentally flawed, relies on invalid logic, or cannot be salvaged without complete rewrite." The system does NOT attempt revision — it details fatal flaws and stops. This is a deliberate design choice in Aletheia, not an oversight. |
| No abstention capability | **Major** | A key Aletheia feature: the system outputs "No solution found" when it can't solve a problem. This is what gave Aletheia >82% conditional accuracy — it knows when it doesn't know. The harness has no equivalent. After 3 failed iterations, it presents "the best version with remaining issues." This is the opposite of abstention. |
| 3-iteration cap vs Aletheia's 1 pass | **Minor** | The harness acknowledges this divergence ("Published Aletheia artifacts demonstrate at most one revision pass"). The 3-iteration cap is a reasonable parameter to choose, but it represents a hypothesis, not a research finding. |
| Subagent only for pre-analysis, not full evaluation | **Major** | The SKILL.md spawns a subagent for Step 1 (blind pre-analysis) but Steps 2-4 (concrete testing, criteria grading, verdict) appear to run in the main agent context. The main agent already generated the code in Phase 2. This means the evaluator IS anchored on the generated code and the generator's reasoning for the actual grading pass. For full decoupling (as Aletheia intended), the ENTIRE evaluation should run in a subagent. |

### Faithfulness to Anthropic Harness Research (Rajasekaran) — MARGINAL

**What it gets right:**
- Planner phase that expands scope without over-specifying implementation
- "Don't specify granular technical details" directly quoted from Rajasekaran
- Criteria-based grading adapted for general software (from frontend-specific)
- Live testing emphasis ("Run the code. Execute it.")
- Sprint contracts correctly noted as historical (dropped in V2)
- Evaluator calibration guidance with failure pattern taxonomy
- Cost awareness (10-20x multiplier documented)
- "Every component encodes an assumption" principle cited

**What it gets wrong or diverges on:**

| Issue | Severity | Detail |
|-------|----------|--------|
| No few-shot examples in evaluator | **Critical** | Rajasekaran was emphatic: "I calibrated the evaluator using few-shot examples with detailed score breakdowns." The harness discusses calibration conceptually and identifies failure patterns to watch for, but includes zero actual few-shot examples. This is the single most impactful omission. Rajasekaran said "Out of the box, Claude is a poor QA agent" — the few-shot examples are what made it a good one. |
| Context management reflects V1, not V2 | **Major** | The harness instructs context resets with handoff files at ~80% capacity. But Rajasekaran's V2 explicitly dropped context resets: "Opus 4.5 largely removed [context anxiety] on its own, so I was able to drop context resets from this harness entirely." The harness is implementing V1's approach for a V2-era model. |
| Markdown for all inter-agent artifacts | **Minor** | The "Effective harnesses" article found JSON preferred over markdown: "the model is less likely to inappropriately change or overwrite JSON files compared to Markdown files." The harness uses markdown for spec, evaluation, and log. Not a dealbreaker, but a known suboptimal choice. |
| Missing: Criteria shape generator behavior | **Minor** | Rajasekaran found that evaluation criteria improved generation quality even before any evaluator feedback: "Even on the first iteration, outputs were noticeably better than a baseline with no prompting at all, suggesting the criteria and associated language themselves steered the model." The harness puts criteria only in the evaluator phase, not the generator phase. Sharing criteria with the generator could improve first-pass quality. |

### Faithfulness to "Building Effective Agents" — PASS

- The harness correctly implements the Evaluator-Optimizer pattern
- Multiple invocation modes (full, quick, review, architect) align with "start simple, increase complexity only when needed"
- The compute note correctly says to use `quick` for tasks within reliable solo capability

### Novel Contribution: Blind Pre-Analysis — MARGINAL

**The concept is theoretically sound.** It extends Aletheia's principle (don't anchor on the reasoning) to a stronger claim (don't anchor on the solution either). This has precedent in judgment/decision-making research (Kahneman's "outside view").

**Implementation concerns:**

| Issue | Severity | Detail |
|-------|----------|--------|
| Pre-analysis prompt is implementation-focused, not behavioral | **Major** | The prompt asks: "What should the code structure look like?" This encourages the evaluator to form implementation expectations, creating the risk of penalizing valid alternative approaches. The pre-analysis should focus on behavioral expectations (what the code should DO) not structural expectations (how it should be organized). |
| Only Step 1 runs in subagent | **Major** | As noted above, only the blind pre-analysis runs in a subagent. The actual evaluation runs in the main agent's context, which already contains the generator's reasoning. This undermines the entire point of decoupling. |
| No empirical validation disclosed | **Minor** | The README honestly presents this as the author's contribution, not a research finding. Fair. But the technique ships as a mandatory step ("the evaluator MUST perform blind pre-analysis") without evidence that it improves outcomes. It could be tested by running the pipeline with and without pre-analysis and comparing evaluator accuracy. |

### Overall Design Quality — PASS

**What's good about the overall design:**
- Clean synthesis that correctly identifies what each research team contributed and what they missed
- The README is exceptionally well-written — clear attribution, honest about what's novel vs borrowed
- The architecture diagram accurately represents the pipeline
- Invocation modes are well-chosen (full, quick, review, architect)
- The calibration guidance in evaluator.md is practical and specific
- The example in full-pipeline-example.md is realistic and demonstrates real value (the evaluator catches a fixed-window vs sliding-window bug)

**What's missing from the overall design:**
- No mechanism for the user to provide feedback that updates the evaluator prompt (the calibration loop is described but not mechanized)
- No versioning of evaluator prompts (to track calibration changes over time)
- No way to share calibration improvements across projects

---

## Verdict: FIXABLE

The harness correctly identifies the core research insight (separate generation from evaluation) and makes a genuine, well-reasoned synthesis of two independent research programs. The README and documentation are excellent. The novel blind pre-analysis technique is theoretically sound.

However, there are specific, identifiable issues that prevent this from being an optimal implementation of the research:

### Issues

1. **[Critical]** `evaluator.md` — No few-shot calibration examples. Rajasekaran found this was load-bearing for evaluator reliability. The harness acknowledges the problem conceptually but ships without the solution.

2. **[Critical]** `SKILL.md:141-142` — WRONG verdict triggers revision. In Aletheia, WRONG is terminal. The system details fatal flaws and stops. Attempting to revise a fundamentally flawed solution was explicitly excluded from Aletheia's design.

3. **[Major]** `SKILL.md:85-101` — Only the blind pre-analysis runs in a subagent. Steps 2-4 of evaluation (testing, grading, verdict) run in the main context where the generator's reasoning is present. This breaks CoT decoupling for the actual evaluation. The ENTIRE evaluator (all 4 steps) should run in the subagent.

4. **[Major]** `SKILL.md:180-189` — Context management implements V1's context resets, but Rajasekaran's V2 dropped them for Opus 4.6. The harness should acknowledge that current models may not need this, or make it conditional.

5. **[Major]** `SKILL.md` — No abstention path. When the pipeline cannot produce a correct solution, it should be able to say so rather than delivering the least-bad attempt.

6. **[Major]** `evaluator.md:36` — Pre-analysis prompt asks "What should the code structure look like?" which anchors the evaluator on implementation expectations rather than behavioral expectations. Should be reframed as "What testable properties should the solution exhibit?"

7. **[Minor]** All inter-phase artifacts use markdown. JSON would be more robust per "Effective harnesses" research.

8. **[Minor]** Evaluation criteria not shared with generator phase. Rajasekaran found criteria alone improved first-pass quality.
