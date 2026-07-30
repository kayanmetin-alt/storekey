---
name: agent-health
description: >-
  Monitor AI agent health, rotate bloated agents, archive old versions, and
  transfer handoff knowledge. Use when starting a work slice, after a large
  audit, when an agent is bloated, or when the user mentions agent health,
  rotate, archive, or handoff.
---

# Agent Health & Lifecycle

## When to run
- Before starting a remediation slice
- After an audit returns many findings
- When an agent fails twice on the same task
- When the user asks about agent health / rotate

## Health signals → action

| Signal | Threshold | Action |
|--------|-----------|--------|
| Finding pile | >15 findings OR >1 PR slice | Rotate |
| Role breach | Implementer marks own work passed | Rotate + spawn independent-reviewer |
| Stuck | Same failure 2+ times | Archive, fresh agent + handoff |
| Scope creep | One agent owns multiple phases | Split |
| Context bloat | Long scattered session | Fresh agent + handoff |

Rotate does **not** need user approval. Code-risk breakpoints still follow the coordinator rule.

## Rotate procedure
1. Write handoff to `ops/agents/handoffs/<role>-vN-to-vN+1.md` using the template below.
2. Move prior notes to `ops/agents/archive/<role>-vN/`.
3. Update `ops/agents/roster.yaml`: old `archived`, new `active`.
4. Resume work with the new agent; pass handoff path in the prompt.

## Handoff template
```markdown
# Handoff: <role> vN → vN+1
## Mission
## Done
## Open tasks
## Decisions (do / don't)
## Touched files
## Risks / traps
## Evidence links
```

## Roster fields
`id`, `role`, `version`, `status` (active|idle|archived), `slice`, `notes`
