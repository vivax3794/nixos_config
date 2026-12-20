---
name: writing-for-readers
description: Use when writing or editing code comments, docs, READMEs, commit messages, CLI help, UI text, tooltips, tutorials or store copy. Keeps text written for its future reader instead of for the current conversation.
---

# Writing for readers

Text outlives the conversation that produced it. Write for someone who never saw the chat, has the code or UI in front of them, and wants to get something done.

## Keep the conversation out of the artifact

The most common failure is chat context leaking into files. Before writing, separate what the reader needs from what only made sense in this session.

Never put in comments, docs or UI text:

- **Justifications of your choices.** `// Using a HashMap for O(1) lookups` defends a decision to the reviewer. Reasons for a change go in the commit message or PR description.
- **Change narration.** `// Fixed: now handles empty input`, `// Updated to use the new API`. Meaningless to anyone who wasn't there.
- **Reassurance about fixed problems.** "Won't overwrite your existing config", "no longer leaks file handles". Describing the absence of a bug only makes sense to someone who saw the bug, and it plants the worry in everyone else.
- **Answers to objections nobody raised.** `// Note: this clone is intentional`, "This is safe because...", "This isn't a limitation, it's a design choice". Inventing a doubt in order to dismiss it draws attention to exactly what you wanted the reader to skip. Keep such a note only where a real reader would get it wrong, and then give the reason: `// must clone: the guard is dropped before use, see #142`.
- **Paths not taken.** Don't document that an approach doesn't work because it failed during implementation. It may have failed for an unrelated reason, so the comment can be false. Only warn against an approach if a competent reader would plausibly reach for it, and only if you know why it fails.
- **The change request in third person.** If the user asked "make the retry limit configurable and default it lower", the docs should describe the option and its default, not read as that diff ("The retry limit is now configurable and defaults to a lower value").
- **Your own confusions.** Distinctions you had to work out while implementing, such as which hash is the key and which is the content, are rarely ones the reader trips on. Explaining them hands the reader your learning curve.

Tell words to check for: *now, no longer, instead of, without having to, automatically, by itself, always, won't, don't worry*. Each one means something only relative to a previous state or a worry. Also *note that, intentional, safe, important, crucial, key insight*, which usually mark an imagined objection or a dramatic reveal. Not every hit is wrong; most are worth a second look.

## Code comments

Comment only what the code can't say: invariants, non-obvious why, workarounds for external bugs (with a link if possible), and constraints that would be easy to violate. Don't restate what the code does, and don't narrate steps (`// Now we parse the header`). Don't docstring self-explanatory functions.

## Docs

- Order by what the reader needs at that moment, not by how the system works internally or the order things happen. The most important fact goes first, not at the end of a narrative.
- State facts so they can be scanned. "Default: 30 s. Max: 300 s." beats a sentence about how the timeout is applied.
- Use the reader's vocabulary, not the data model's. "Files changed since the last build", not "entries whose hash diverges from the manifest".
- Describe outcomes and decisions, not mechanisms. "Use the nightly channel if you need a fix before the next release", not the release pipeline behind it.
- Exact numbers and limits are valuable. Prose descriptions of things the reader can see are not.
- Anchor to what the reader already knows. "Roughly the same caching assumptions as docker" replaces a paragraph of explanation and tells the reader which intuitions carry over.
- Give the real reason behind a design choice, and the related behaviour it explains. Reasons let readers predict the cases the docs don't cover.
- Read the whole page or chapter first, and don't restate what another section already covers.

## UI text, tooltips, CLI help and game text

- **If the user can observe it, it doesn't need text.** Text is for what's hidden: costs, limits, maxima, rules with delayed or ambiguous feedback. "Changing this later is free" and "max 6 per project" earn their place. "The list updates when you add an item" doesn't.
- **Write for the moment it's read.** A tooltip on a button answers whether to press it: what it does, what it costs, whether it can be undone. Operating instructions belong where the thing is used.
- **Don't restate the label.** "Delete: deletes the item", `--verbose    Enable verbose output`, a "Settings" header with "Configure your settings" under it. An empty subtitle is better than a tautology. Not every slot needs filling.
- **Don't explain affordances.** If it looks clickable, don't say "click to edit".
- **Don't mention what the UI already enforces.** "Requires admin" on a button only admins can see is read only by admins.
- **The one sentence carrying a real rule must be unambiguous.** Reread it as someone who doesn't know the answer. "Syncs when idle" has several readings (idle app, idle machine, no pending edits); "Syncs after 5 minutes without edits" has one.
- **Prefer UI over text** for numbers: a counter like "Seats (3/10)" beats a sentence about seat limits.

## Style patterns to avoid

- **The fixed template.** Feature, then edge case or implementation detail, then use case, applied at every scale. Choose the shape from the content. Most things need one of those, and which one varies. Some need none.
- **Punchline closers.** A short aphoristic sentence ending every paragraph ("Staying online is the hard part."). Use it rarely, where it says something.
- **"Not X, but Y" contrasts** unless they correct a real, likely misconception.
- **Compression instead of selection.** Three facts in one sentence joined by colons, semicolons and dashes. Cut facts instead, or use two plain sentences.
- **Jargon from the implementation** ("hydrate", "reconcile", "tombstoned") in user-facing text.
- **Fake-casual voice** ("just pop in your key and you're off") that doesn't match the surrounding text.
- **Reflexive hedging.** "Can", "may" and "might" on statements of fact or intent change the meaning. "As far as your pipeline can observe" is far stricter than "observes", and "the path can hold different files" makes the intended behaviour sound like an accident.
- **Uniform density.** If everything gets explained, nothing stands out. Most text should be bare; the rare surprising rule gets a sentence.

## Process

1. When writing user-facing text after implementing the feature, consciously drop implementation context. Better: write it in a separate pass from a description or screenshot of what the user sees, not from the code.
2. For each clause, ask: what would the reader get wrong without it? If nothing, cut it.
3. Do a deletion pass at the end. Good text is mostly what was left out.
4. For substantial changes to standalone docs, test them with the `docs-reader-test` skill.
