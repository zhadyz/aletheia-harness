# Aletheia Pipeline Log

Task: Meta-evaluation — Is this harness an optimal implementation of its source research?
Mode: Review
Started: 2026-03-29

## Phase 1: Research Collection
- Read all 7 project files (README.md, SKILL.md, evaluator.md, planner.md, full-pipeline-example.md, install.sh, .gitignore)
- Fetched 5 source articles:
  - Aletheia main paper (arxiv.org/abs/2602.10177) — HTML version with full content
  - Aletheia FirstProof companion (arxiv.org/abs/2602.21201) — HTML version with Appendix A verification prompt
  - Rajasekaran harness design blog post — Full content retrieved
  - "Building Effective Agents" (Anthropic) — Full content retrieved
  - "Effective harnesses for long-running agents" (Anthropic) — Full content retrieved
- Also checked DeepMind GitHub repo (github.com/google-deepmind/superhuman/tree/main/aletheia) — Contains mathematical outputs, not standalone prompt files

## Phase 2: Blind Pre-Analysis
- Spawned independent subagent with NO access to harness code
- Subagent received only: research summaries from all 4 sources
- Subagent produced: 9 requirements for optimal implementation, 8 common implementation mistakes, 6 research conflicts and resolutions, 5 risk factors for blind pre-analysis

## Phase 3: Evaluation
- Compared actual implementation against source articles and blind pre-analysis
- Graded across 4 dimensions: faithfulness to Aletheia, faithfulness to Anthropic, novel contribution quality, overall design
- Verdict: **FIXABLE** (2 critical, 4 major, 2 minor issues)

## Key Findings
- Core synthesis is sound and well-attributed
- Two critical gaps: no few-shot evaluator calibration, WRONG-not-terminal
- Major gap: CoT decoupling only partial (subagent for pre-analysis but not full evaluation)
- Context management based on V1 approach, not V2
- Blind pre-analysis is a good idea with implementation flaws (too implementation-focused, not in full subagent)

## Phase 4: Revision
All 8 issues addressed:

1. **[Critical] Few-shot calibration** → Added 3 concrete examples (CORRECT, FIXABLE, WRONG) to evaluator.md with realistic scoring breakdowns
2. **[Critical] WRONG not terminal** → WRONG now stops the pipeline. Added dedicated WRONG and ABSTENTION sections to SKILL.md
3. **[Major] Partial CoT decoupling** → All 4 evaluation steps now run in the subagent, not just Step 1
4. **[Major] V1 context management** → Updated to reflect V2 findings (trust native coherence, resets as fallback only)
5. **[Major] No abstention path** → Added abstention triggers and behavior (WRONG verdict, 3 failed iterations, capability limit)
6. **[Major] Pre-analysis too implementation-focused** → Reframed to behavioral expectations ("what should the code DO" not "how should it be structured")
7. **[Minor] All-markdown artifacts** → Added evaluation.json as optional structured output alongside markdown
8. **[Minor] Criteria not shared with generator** → Added quality targets to Generator phase

Additional improvements:
- Fleshed out review mode with concrete workflow
- Fleshed out architect mode with concrete deliverables
- Added "structure bias" to evaluator failure patterns
- Updated full-pipeline-example.md to show behavioral pre-analysis and subagent evaluation
- Updated README.md to reflect all changes
- Copied updated files to ~/.claude/skills/aletheia/

Files modified: SKILL.md, evaluator.md, README.md, full-pipeline-example.md

## Iteration 2: Claude Code Optimization + Teammates

Addressed Claude Code-specific issues and teammate integration:

1. **Evaluator now runs as a teammate, not a subagent** — Teammates are independent Claude Code sessions with MCP access (including claude-in-chrome on macOS/Linux). True CoT decoupling with browser testing capability.
2. **Windows fallback documented** — Known bug (anthropics/claude-code#30499) prevents chrome MCP on Windows teammates. Main agent collects browser evidence, teammate evaluates from files. Fallback drops automatically when bug is fixed.
3. **Cost guidance reframed for subscription** — Constraint is rate limits, not dollars. Removed API pricing framing.
4. **Environment section added** — Documents teammate vs subagent capabilities, MCP access, context compaction, file paths.
5. **Teammate spawning instructions** — Explicit Agent tool parameters (name, team_name) and what to inline in the prompt.
6. **Browser evidence collection** — Step 2a for Windows frontend tasks: main agent = camera (factual capture), teammate = judge (evaluation).
7. **Dual-path browser testing** — macOS/Linux: teammate uses chrome directly. Windows: reads evidence files.

Files modified: SKILL.md, README.md
Files installed: ~/.claude/skills/aletheia/ (SKILL.md, evaluator.md, planner.md)
Settings verified: CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS already enabled
