# Domain Docs

How the engineering skills should consume this repo's domain documentation.

## Before exploring, read these

- `CONTEXT.md` at the repo root (the project glossary)
- `docs/adr/`: read ADRs that touch the area you are about to work in

If any of these files don't exist, proceed silently. Don't flag their absence; they are created lazily when terms or decisions actually get resolved.

## Use the glossary's vocabulary

When your output names a domain concept (in a ticket title, a proposal, a test name), use the term as defined in `CONTEXT.md`. Don't drift to synonyms the glossary avoids.

## Flag ADR conflicts

If your output contradicts an existing ADR, surface it explicitly rather than silently overriding it.
