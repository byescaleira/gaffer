# 0001. Record decisions in ADRs

- **Status:** Accepted
- **Date:** 2026-11-23
- **Change:** none

## Context

Gaffer was born from the `byescaleira-workspace` plugin template, which brought a single `docs/decisions.md` in chronological order. In a single file, decisions get mixed, grow long and do not say which ones still hold; agents without context have to read everything to find the current rule. The repository follows SPDD: each change has its analysis and REASONS Canvas in `spdd/`, which say what the code does and why in that change; a decision that holds beyond one change needs its own place, stable and with a status.

## Decision

- Record each decision on architecture, data, dependencies, platform, monetization or audit exception in an ADR at `docs/adr/NNNN-<titulo>.md`, from the template [0000-template.md](0000-template.md), and add the line to the [index](README.md).
- One ADR per decision, short, in English, title included. Until 2026-12-10 they were written in pt-BR; those were translated.
- An accepted ADR is not rewritten: when the decision changes, a new ADR supersedes it and the old one gets the status **Superseded by NNNN**.
- `docs/decisions.md` stays as the history of what was decided before this ADR and receives no new entries.

## Consequences

- Each decision has a stable link, citable in analyses, canvases (Approach section), commits and reviews.
- The status of each decision (Proposed, Accepted, Superseded) is explicit; the ADR is born Proposed with the canvas and becomes Accepted with the canvas's ok.
- Every change with a decision that holds beyond it includes the ADR in the same commit; the review against the canvas (`spdd-code-review`) checks this.

## Alternatives considered

- **Keep only `docs/decisions.md`:** simple, but it mixes live and superseded decisions and grows without an index.
- **Decisions only in commit messages or canvases:** they stay tied to one change, disappear from the path of whoever reads the code and have no status.
