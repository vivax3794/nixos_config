---
name: annoyances-to-plan
description: Use when the user throws out annoyances, bugs, UX complaints or feature ideas while using or testing their project, often one after another and half-formed ("X is hard to see", "would be nice if...", "plan item: ..."), and when they later want to go through the collected items ("priority time", "what's next?"). Researches each one briefly and writes it into the project's plan file for a later session, without building it. Not for direct requests to fix or build something now.
---

# Annoyances to plan

The user uses the project and says what bothers them. You turn each remark into a note that a later session can build from without this chat. They stay in the flow of using the thing, and nothing they noticed gets lost. These remarks come from real use, so they find problems that reading the code doesn't.

## Note it or build it?

Note it. Build only when the user says so ("fix that", "go ahead", "do 3"). If a remark could be either, note it and offer to build it in one line. A serious bug, such as lost data, is worth recommending for right away.

A remark that arrives while you're on another task gets noted, then you return to that task.

## Handling a remark

1. **Look at the code briefly.** Find the cause of a bug, or what an idea would build on: which files, what data is already there, what is missing. A few searches, not an investigation. Stop when a later session would know where to start.
2. **Check the plan for an item that covers it.** Extend that one. Otherwise add a new item and link related ones, especially those that change the same code.
3. **Write the item** and commit it on its own, if the project's rules let you commit.
4. **Reply in a few plain sentences:** the cause, or what the plan is, and anything surprising. The user should be able to spot a misunderstanding from the reply alone, without opening the file.

When several remarks come in one message, every one gets an item or an answer.

When the user corrects or narrows a point, change the item itself, so it reads as if it had been right from the start. Check a correction about facts in the code too: say when they're right, and say so when the code disagrees.

## What an item contains

- **What the user ran into**, in their terms, with the date: the situation, what happened, what they expected. Quote a phrase when the wording carries the taste ("looks messy").
- **The cause**, or what has been ruled out.
- **A direction**, with file and function names. Leave out line numbers, which go stale.
- **Edge cases** and what must keep working.
- **Open choices** that are the user's to make, with your suggestion.
- **Decisions already made**, including rejected ideas and the user's reason, so nobody proposes them again.

Keep what you checked apart from what you assume. "`exile` holds only cards the player owns" and "probably sorted by owner, not checked" lead a later session to different work. Claims about a library or server that you didn't look up are assumptions.

Most items need 3 to 10 lines. A small one can be a single line.

Don't stop the user with questions at this stage. Put them in the item, and collect them in one list in the plan so they can be answered together later.

## The plan file

Use the project's existing plan or notes file and its format. If there is none, create `docs/PLAN.md`, and mention it in the project's `CLAUDE.md` so later sessions find it. A layout that works:

- **Overview:** items sorted by size and kind (quick wins, bugs, reworks), which items to do together because they share code, and the questions for the user.
- **Open items**, grouped by area. Each has a number that never changes or gets reused, because commits and other items refer to it. Keep the next free number at the top.
- **Design rules:** preferences that hold beyond one item. When the same taste shows up in a second remark, write it here.
- **To report:** bugs in dependencies or servers, with the evidence. Don't plan fragile workarounds for them, and don't file or draft reports unless asked.
- **Done:** a finished item shrinks to a line. The history is in version control.

## Going through the items

When the user wants to prioritize or start building:

- Describe items in words. The user doesn't remember what 48 was.
- Suggest an order, easy wins first unless something is urgent, and let the user set it.
- Before building, check that an old item still matches the code, and ask its open questions.
- Build one item per commit, then stop for the user to try it. New remarks during the review are noted the same way; a flaw in what you just built is fixed right away.
