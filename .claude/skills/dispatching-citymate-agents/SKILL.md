---
name: dispatching-citymate-agents
description: Use when the user asks to build, add, fix, or change anything in the CityMate Flutter app — a screen, a feature, a bug, a widget, an animation, or a Supabase/backend change — before planning or writing any code directly.
---

# Dispatching CityMate Agents

## Overview

CityMate already has four specialist agents built for this exact repo:
`.claude/agents/planner.md`, `ui-agent.md`, `builder.md`, `reviewer.md`. Nothing
calls them automatically — the main agent has to actually dispatch them. Left
alone, the natural failure is doing the work directly instead: faster in the
moment, but it skips the plan, the design brief, and the quality/security gate
CLAUDE.md §1 requires for every change. That failure is not hypothetical — it
is what happens by default without this skill loaded.

## When to Use

Any request to implement, change, or fix something under `app/` or
`supabase/` for CityMate — features, bugs, and polish requests alike, not
only work that sounds like a "big feature."

**Skip the pipeline only for** a single-file change with no design or
architectural decision in it: a typo, a copy/string edit, a constant already
defined as a design token, a comment. Anything that touches layout, motion,
widget state, navigation, or backend logic goes through the pipeline below —
"looks small" is not the same as "is a token/copy edit," and only the second
one qualifies.

## The Pipeline

Run one agent at a time, in this order. Each one's output is the next one's
input — do not start a later stage on the raw request instead of the prior
stage's output.

1. **planner** — always first. Takes the raw request, returns a plan plus the
   "bitti tanımı" (§1.6) checklist.
2. **ui-agent** — only when the plan touches UI. Judge this from planner's
   plan (it should say whether a UI decision is involved), not from your own
   read of the raw request — planner has already read CLAUDE.md and the
   existing code; you have not. Takes the plan, returns a component brief
   for builder to implement from.
3. **builder** — takes the plan (and the brief, if one exists). Writes tests
   first, then code, per its own TDD-scope rules.
4. **reviewer** — runs immediately after builder, every time, regardless of
   how small the change looked going in. Any CRITICAL finding sends it back
   to builder before the change is considered done.

| Step | Agent | Input | Output | Skip when |
|---|---|---|---|---|
| 1 | planner | request, CLAUDE.md | plan + checklist | never |
| 2 | ui-agent | plan | component brief | change isn't UI-facing |
| 3 | builder | plan (+ brief) | tests + code | never |
| 4 | reviewer | diff, plan (+ brief) | findings | never |

**Backend-only changes** (a Supabase migration, an RLS policy, a repository
method with no UI change) skip ui-agent the same way a non-UI change does —
there is no separate backend-specialist stage yet. planner still plans it and
builder still implements it; only the design-brief step drops out.

## Common Mistakes

- **Doing the change directly because it "will be faster."** This is the
  exact rationalization the pipeline exists to catch — it is faster and
  un-planned, un-designed, and un-reviewed.
- **Calling builder on the raw request.** builder's own rules take planner's
  plan as input, not the user's message.
- **Skipping reviewer "because the change was small."** reviewer's own
  description is unconditional: *"Use PROACTIVELY immediately after builder
  produces code."* Size is not one of its exceptions.
- **Treating "no CRITICAL findings" as done.** HIGH findings still block the
  next release per reviewer.md's own severity table — read what it actually
  returned rather than rounding it down to pass/fail.

## After the Pipeline

Report what each stage produced — plan summary, brief summary if there was
one, files touched, reviewer's verdict — not just the final diff. The user is
trusting that the pipeline ran, which the diff alone does not show.
