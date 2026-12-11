---
description: Implement a plan file written by the plan agent
agent: build
---

Implement the plan in `$ARGUMENTS`. Read it first; it is your full task description and was written for you.

- Your context is small. Don't read files up front: work one step at a time, and read only what that step needs, just before you change it.
- Read the line ranges the plan points to, with `offset` and `limit`, not whole files. If you need to find something, `grep` for it first and then read around the match.
- Follow the steps in order and run the verification commands they give after each step.
- If a step turns out to be wrong or the code differs from what the plan describes, stop and ask with the `question` tool instead of improvising.
- When everything is done and verified, summarize what changed and anything the plan got wrong.
