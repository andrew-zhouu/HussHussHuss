---
area: playtesting
status: idea
updated: 2026-11-23
---
# Evaluation Criteria

How a piece of visual work gets judged before it replaces what is there.

> [!tip] Proposal, not yet agreed
> The gates below are a draft for Andrew to confirm or change. The first one (do no harm) reflects rules he has already set; the rest turn his stated goals into checks.

## Gate 1: it breaks nothing

Already the rule for every change.

- [ ] The game builds from a clean checkout and boots with a clean console.
- [ ] The scripted playtest (`tools/playtest.js`) passes.
- [ ] Gameplay numbers are unchanged, or the change is deliberate, simulated and logged. See [[Balancing]].
- [ ] The old behaviour is still available until the new one has passed the other gates.

## Gate 2: it is ours to ship

- [ ] Original or properly licensed, with a line in `assets/SOURCES.md`.
- [ ] The editable source is in the repository.
- [ ] No third-party artwork was committed along the way.

## Gate 3: it costs what we can afford

- [ ] Script cost measured before and after with the `perf` command, in the same place, with the same crowd on screen.
- [ ] Part and instance counts noted before and after.
- [ ] Checked on a real phone before anything is called done.

> [!question] Open question
> We have no agreed budget. The only numbers so far are script cost in Studio; see [[Playtest Log]]. A target frame rate on a named low-end phone needs choosing.

## Gate 4: it is better, by the standard for its kind

- [ ] Passes the checklist for its kind in [[Animation Quality Standards]].
- [ ] Compared side by side with the baseline in [[Baseline Screenshots]].
- [ ] Seen in motion by a person. Stills do not approve animation. See [[Visual Verification]].

## Gate 5: it serves the joke

The question behind every pillar in [[Game Vision]]:

- [ ] Does the lonely court still feel lonely and the party still feel like the place to be?
- [ ] Is the show-off more worth recording than before?
- [ ] Is the crowd's change of heart clearer and funnier?
- [ ] Would a new player still reach a first show-off in about a minute?

## When the phase is done

> [!question] Open question
> What "the overhaul is finished" means has not been defined. A possible form: each of the five priorities in [[Development Priorities]] has passed all gates for an agreed scope, and a first-time player's first two minutes have been watched by someone who has never seen the game.

## Recording the result

Write a [[Playtest Entry]] in [[Playtest Log]] naming the gates passed and how, and update [[Verification Status]]. If a gate was skipped, say so and why.

## Related

- [[Animation Quality Standards]]
- [[Verification Status]]
- [[Development Priorities]]
