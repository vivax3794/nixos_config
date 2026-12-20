---
name: docs-reader-test
description: Use to test standalone docs (a book, README, guide or CLI reference) by having docs-only agents predict how the tool behaves and plan real use, then checking their predictions against the code. Use after a substantial docs change, before a release, or when the user asks to review or test docs. Not for code comments.
---

# Docs reader test

Agents that see only the docs show what a reader will conclude from them. Ask for predictions and plans, not a review. A review comes back as style notes, while predictions show where the reader's mental model diverges from what the code does. Each mismatch is a gap in the docs, or a bug.

## Setup

- **Only the docs.** Give the agent the docs directory and forbid everything else: source, tests, examples elsewhere in the repo, git history, the web. State the rule explicitly. Pass no conversation context and none of your own explanations, or the agent fills gaps with what you know.
- **A user's point of view.** Give it a realistic situation ("you maintain a medium-sized Rust workspace on GitHub"), not "you are a docs reviewer".
- **Ask it to label every claim** as *stated in the docs* (with the sentence it relied on), *inferred*, or *guess, docs silent*. The labels are what make the result useful.
- **Run both agents below in parallel.** They find different things.

## Agent 1: cold use

Give it only a goal ("move this project's CI to the tool"). Ask it to:
1. Write the config, pipeline or commands it would actually use.
2. Describe what it expects to happen over the life of the project, in situations it picks itself.
3. List what it would rely on the tool to do, and what it would test before trusting it.

Don't list any situations to cover. A scenario hints at what matters. A bare goal shows what the reader assumes when nothing prompts it, and where a confident plan breaks silently. This agent usually finds the worst problems, often in setup, before the reader ever reaches the deep chapters.

## Agent 2: edge cases

1. **Before** launching it, write down the scenarios and your expected answers, checked against the code. Writing them later lets the agent's answers shape what you count as correct.
2. Pick questions a real user would ask even with perfect docs, and favour ones the docs may not cover: moving or upgrading things, failures, interactions between options, limits.
3. Ask for a prediction for each scenario, with its label and a confidence.
4. End with an open question: what was ambiguous, or seemed to contradict another part of the docs? The best findings often come from here.

## Checking the results

Check each prediction against the code and cite `file:line`. Your own memory of how the tool behaves is the thing under test, so don't check against that. Agent output stays unverified until you have checked it.

Rank what you find:
1. **A confident plan that fails silently.** A real user ships it and never notices. Fix it first.
2. **A wrong answer labelled stated or inferred.** The docs mislead.
3. **A guess the reader needed.** A gap. Users will test it or ask, so it costs them less.
4. **Inconsistencies and polish,** such as mismatched signatures. Collect them, but don't lead with them.

Correct predictions need no action. Point out where they rested on a single sentence, so it isn't cut in a later edit.

## Limits

- Asked for issues, an agent always finds some. Most of the output should be "this matches", so judge each finding by whether a real user would hit it.
- Findings caused by the sandbox are noise. A user can click a link that the agent can't, so treat missing content from linked pages with care. The framing that steered the reader away from the link is still a real finding.
- Agents read everything closely, and humans skim. A fact buried in a paragraph passes this test but may still be missed by real readers.

## Reporting

Lead with silent failures, then misleading text, then gaps. Summarise the rest. Say which predictions you checked against the code and which you couldn't.
