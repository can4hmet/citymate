# graphify
- **graphify** (`.claude/skills/graphify/SKILL.md`) - any input to knowledge graph. Trigger: `/graphify`
When the user types `/graphify`, use the installed graphify skill or instructions before doing anything else.

# CityMate agent pipeline
- **dispatching-citymate-agents** (`.claude/skills/dispatching-citymate-agents/SKILL.md`) — any request to build, fix, or change something in the CityMate app.
Before planning or editing code for such a request, use the installed dispatching-citymate-agents skill to route the work through planner → ui-agent (if UI-facing) → builder → reviewer, instead of implementing it inline.
