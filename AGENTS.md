# Resolvane — Agent Context

Read `CLAUDE.md` before working in this repository. It is the shared source of project architecture, conventions, and verification requirements. Also read applicable nested `CLAUDE.md` files when working in their directories; preserve the existing React/Vite and Node/Express architecture when generic guidance conflicts with the implementation.

Reusable skills live in `.agents/skills/`. Claude already links to these same skills from `.claude/skills/`; do not duplicate them. Consult relevant skill instructions when needed. Claude-specific settings and agent memory remain in `.claude/`.

For Terraform work, also read `infra/CLAUDE.md` and `infra/README.md`. They contain the current import checkpoint, resource ownership decisions, and the next learning step. Account-specific AWS inventory remains in the ignored `docs/AWS-INFRASTRUCTURE-HANDOVER.md`.
