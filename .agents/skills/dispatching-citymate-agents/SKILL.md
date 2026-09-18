---
name: dispatching-citymate-agents
description: Use when the user asks to build, add, fix, or change anything in the CityMate Flutter app — a screen, a feature, a bug, a widget, an animation, or a Supabase/backend change — before planning or writing any code directly.
---

# Dispatching CityMate Agents

## Overview

CityMate has six specialist agents built for this exact repo: **planner**,
**ui-agent**, **builder** and **reviewer** form the main chain, plus two that
sit outside it — **supabase-agent** (schema, RLS, migrations) and **data-agent**
(sourcing, licensing and cleaning real-world data: business listings, transit
feeds, boundaries). Nothing calls them
automatically — the main agent has to actually dispatch them. Left alone, the
natural failure is doing the work directly instead: faster in the moment, but
it skips the plan, the design brief, and the quality/security gate docs/urun-gereksinimleri.md §1
requires for every change. That failure is not hypothetical — it is what
happens by default without this skill loaded.

The Codex copies under `.codex/agents/*.toml` are **generated** by
`tools/agents/sync_codex_agents.py` from the Claude-side Markdown definitions,
which are the single source. Edit the Markdown, re-run the script; never edit a
generated TOML directly, or the two tools drift apart and one of them quietly
works from a stale brief. This skill file's own Codex copy is generated the
same way.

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

## Cost discipline

Each subagent dispatch starts cold — no memory of this conversation, no
memory of what an earlier dispatch this same session already found. That
cold start is routinely 100K-300K tokens per call once the subagent's own
exploration is counted, and every stage in a 4-stage pipeline pays it
separately. A session running this pipeline stage-by-stage on every request,
every fix, and every follow-up fix burns through rate limits fast — this is
not hypothetical, it is what actually happened in this project's own
sessions. Two rules follow from that, and they apply on top of everything
below, not instead of it:

- **Batch.** Don't dispatch one builder call per finding. If a review comes
  back with three findings for the same area, fix all three in one follow-up
  dispatch (or one `SendMessage` back to the same agent), not three.
- **Match agent cost to change risk**, per the tiers below — a docs edit and
  a Supabase RLS policy do not warrant the same review depth, and treating
  them identically is not extra safety, it is waste that produces no extra
  correctness.

## The Pipeline

Run one agent at a time, in this order. Each one's output is the next one's
input — do not start a later stage on the raw request instead of the prior
stage's output.

1. **planner** — always first for anything past the skip-list above. Takes
   the raw request, returns a plan plus the "bitti tanımı" (§1.6) checklist.
   If the plan needs a UI decision and that decision is small/obvious from
   the plan itself (a copy string, an icon choice already narrowed to one
   real option, a spacing value from an existing token table), let planner
   make the call directly and skip a separate ui-agent dispatch — reserve a
   standalone ui-agent call for decisions that genuinely need §1.3's
   three-reference research (a new layout, a new interaction pattern, a
   visual hierarchy call with no obvious answer).
2. **ui-agent** — only when the plan flags a real design decision per above.
   Takes the plan, returns a component brief for builder to implement from.
3. **builder** — takes the plan (and the brief, if one exists). Writes tests
   first, then code, per its own TDD-scope rules.
4. **reviewer** — depth scales with risk, not with habit. See the tiers
   below. Any CRITICAL or HIGH finding still blocks the change regardless of
   which tier produced it.

| Step | Agent | Input | Output | Skip when |
|---|---|---|---|---|
| 1 | planner | request, docs/urun-gereksinimleri.md | plan + checklist | never |
| 2 | ui-agent | plan | component brief | change isn't UI-facing, or the call is small enough for planner to make directly |
| 3 | builder | plan (+ brief) | tests + code | never |
| 4 | reviewer | diff, plan (+ brief) | findings | never — but see tiers below for how deep |

**Backend-only changes** (a Supabase migration, an RLS policy, a repository
method with no UI change) skip ui-agent the same way a non-UI change does.
planner still plans it; **supabase-agent** owns schema/RLS/migrations where
builder owns the Flutter side, and the two hand off explicitly (supabase-agent
names the app-side change its migration implies; builder implements it).

**Data-ingestion work** (sourcing business listings, transit feeds or
boundaries; writing or changing a pipeline under `tools/`; anything with a
licence question attached) goes to **data-agent** instead of builder. It owns
the provenance ledger (`docs/veri-kaynaklari.md`) and the licence gate — a
dataset that lands in this repo without a ledger entry is a problem nobody
notices until it is expensive. If the data needs a table to live in,
data-agent defines the shape and supabase-agent writes the schema and RLS.

### Review tiers — pick one, say which one you picked

A reviewer dispatch is not free, and "independently re-verify everything"
is the single most expensive instruction you can hand it. Reserve that
instruction for the tier that actually needs it.

| Tier | When | What review looks like |
|---|---|---|
| **Full independent** | Data-integrity-critical (a generator script, a bundled asset pipeline, geometry/schema math), auth/security/payment code, anything touching RLS or a Supabase migration | Full reviewer dispatch, explicitly told to re-run generators/re-derive numbers independently rather than trust the diff's own claims — this tier is where that cost is worth paying |
| **Standard** | User-facing UI/UX changes, widget behavior, navigation, anything with real correctness risk but no re-derivable ground truth to check against | Reviewer dispatch, but reading and reasoning over the diff — no instruction to independently re-run things builder already ran and reported, unless something in the diff looks specifically suspicious |
| **Self-check** | Docs, comments, single-file mechanical changes, config/tooling that isn't security-relevant, a change you (the orchestrator) can read the whole diff of in under a minute | You read `git diff` yourself and say so. No reviewer dispatch. |

When unsure which tier, round up one tier, not all the way to Full
independent by default — that default is exactly the habit this section
exists to break.

## Common Mistakes

- **Doing the change directly because it "will be faster."** This is the
  exact rationalization the pipeline exists to catch — it is faster and
  un-planned, un-designed, and un-reviewed.
- **Calling builder on the raw request.** builder's own rules take planner's
  plan as input, not the user's message.
- **Defaulting every review to Full independent.** That tier's cost is
  justified for data-integrity/security work, not for a copy change or a
  spacing tweak — match the tier to the risk, per the table above.
- **Treating "no CRITICAL findings" as done.** HIGH findings still block the
  next release per reviewer.md's own severity table — read what it actually
  returned rather than rounding it down to pass/fail.
- **One dispatch per finding.** Collect related fixes and send them back
  together.

## After the Pipeline

Report what each stage produced — plan summary, brief summary if there was
one, files touched, reviewer's verdict — not just the final diff. The user is
trusting that the pipeline ran, which the diff alone does not show.
