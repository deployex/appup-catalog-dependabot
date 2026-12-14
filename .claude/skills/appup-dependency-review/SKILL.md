---
name: appup-dependency-review
description: Use this skill whenever reviewing a Dependabot dependency-bump pull request in this repository, or any appup/relup that Jellyfish generated for a library version bump - including when asked to "review this appup", "check if this hot upgrade is safe", "decide if this Dependabot PR can be approved", or "does this appup need an override". It also applies whenever judging whether a mechanically-passing verify-hot-upgrade check (deployex/relup-guard-elixir) is enough on its own, or whether the bumped library's behavior needs an actual test against a live upgraded node before approving. Always consult this skill before approving, merging, or writing an appup override PR in response to a Dependabot bump - do not rely on verify-hot-upgrade passing alone, since a green mechanical check does not mean the upgrade is safe.
---

# Reviewing a Dependabot appup bump

This skill is for the review step that runs on every Dependabot bump PR in
`appup-catalog-dependabot`: after Jellyfish generates an appup and
`verify-hot-upgrade` mechanically proves it applies, something still has to
judge whether the upgrade is actually safe to ship, and decide between
approving, requesting a hand-written override, or escalating a gap in
DeployEx's own hot-upgrade machinery. That judgment is this skill's job.

## The one thing to internalize before anything else

**A green `verify-hot-upgrade` check proves the upgrade is mechanically
functional. It does not prove the upgrade is semantically safe.**

`verify-hot-upgrade` boots the old release for real, applies the generated
appup through `release_handler` (unpack, synthesize the relup,
`check_install_release`, `install_release`, `make_permanent`), confirms the
OS process never restarted, and compares the upgraded node against a fresh
boot: same supervised processes, same applications, same handlers, same ETS
tables, same `persistent_term` entries.

What that comparison cannot see: `appup_catalog_dependabot` is an app that
does nothing. Nothing in it calls `Gettext.gettext/1`, enqueues an Oban job,
runs an Ecto query, or pushes a message through a Broadway pipeline. The
bumped library's code is loaded into the node, but never *exercised*. A
structural comparison (same processes, same tables) says nothing about
whether a library's internal state format, serialization format, or callback
contract changed in a way that only breaks the first time something actually
calls it. Jellyfish's appup is a blind diff of compiled code - it has no idea
whether the library itself defines a correct migration for that change, and
a generic, mechanically-successful reload can still be the wrong thing to
do with live data.

So: treat `verify-hot-upgrade` passing as a necessary floor, never as
sufficient evidence on its own. The review in this skill is what closes that
gap.

## The review procedure

1. **Read what actually changed in the library**, between the old and new
   version Dependabot is bumping - its CHANGELOG, release notes, or a diff of
   its source if those aren't enough. You're looking for anything a blind
   code diff can't reason about safety-wise: a changed struct/record shape
   held in process state, a changed callback arity or contract, a changed
   on-disk or wire serialization format, a changed NIF ABI, a changed
   supervision structure.

2. **Judge the risk level.**
   - *Low risk* - a patch-level bump, a changelog that's entirely bug fixes,
     doc changes, or additions that don't touch existing state or contracts.
     The mechanical check is enough. Approve.
   - *Real risk* - the changelog (or the diff, if the changelog doesn't say
     enough) describes something that plausibly changes what a *live, already
     running* instance of that library is holding or expecting: job/queue
     metadata shape, a changed struct a GenServer keeps in state, a changed
     message/record format, anything that sounds like "we migrated our
     internal representation of X."

3. **For real risk, write and run a small, generic, library-level test** -
   not tied to any customer's application. The point is to exercise the
   library's own behavior across the exact version jump, the same way an
   authored fixture-app test would, just produced on demand instead of ahead
   of time. Concretely:
   - Oban: a throwaway worker module that enqueues a job and asserts it's
     still processed correctly after the upgrade.
   - Gettext: a plain translation call before and after, asserting the
     result is unchanged (or changed exactly as the library's own docs say
     it should be).
   - Ecto: a basic query against a table the test itself sets up, run before
     and after.
   - Broadway: a message pushed through a pipeline, asserting it's still
     processed.

   Run this against the **live, already-upgraded node** from
   `verify-hot-upgrade` - don't boot a separate throwaway instance for it.
   `relup-guard-elixir` already proves the node is reachable via `rpc` once
   the upgrade completes (its own `snapshot.exs` comparison script works
   exactly this way: it runs Elixir code against the running node over rpc
   after the upgrade finishes). Reuse that same reachability rather than
   building a second mechanism.

4. **If the targeted test fails, decide which of two different things just
   happened** - they call for different responses, and treating one as the
   other either throws away a fixable bump or ships an unfixable one:

   - **Fixable: the generated appup is wrong, but a correct hot upgrade
     exists.** Jellyfish's blind diff just didn't produce it - a specific
     `code_change/3`, a specific migration instruction, something a human (or
     you, reasoning about the library's own semantics) can actually write.
     Write a hand-authored appup override at
     `packages/<library>/rel/appup_overrides/<app>/<from>_to_<to>.appup`, replacing whatever
     Jellyfish generated for that dependency, with the version transition
     (`from -> to`) stated plainly in the override PR's title and
     description. Open it as its own PR, say explicitly that it bypasses the
     automatic path (a human has to actually read and approve the override's
     correctness - it has no catalog test evidence behind it the way a
     Verified recipe would), and that the release/sign/publish step that
     would normally follow an approved bump has to be triggered manually
     after this merges, not automatically. Close the original Dependabot PR
     once the override PR merges - it would otherwise just reproduce the
     appup you decided was wrong.

   - **Not possible: there is no correct hot upgrade between these two
     versions at all.** A NIF's ABI changed underneath it, a supervision
     tree got restructured in a way no appup instruction can bridge, process
     state changed shape with no way to reconstruct it from the old shape.
     No override can fix this because nothing could - the honest answer is
     "this jump has to be a full deployment, not a hot upgrade." Classify it
     as **blocked**, not as something needing an override:
     - Say so explicitly, with the reason, in the Dependabot PR (a comment
       is enough here - don't force an appup or an override into existence
       for a jump that genuinely can't have one).
     - Don't approve the Dependabot PR, and don't merge it as-is expecting a
       hot upgrade to work later - the bump itself may still be fine to take
       via a full deployment, that's a separate decision from whether it can
       be *hot-upgraded*.
     - If/when this catalog publishes into the recipe system the design doc
       (`deployex/deployex#450`) describes, a blocked verdict has its own
       artifact there - a signed `<app>/<from>_to_<to>.blocked` marker,
       carrying the reason, instead of an appup - so that every future
       customer who hits the exact same jump gets told "not possible" with
       the reason, instead of silently re-deriving the same answer (or
       worse, a different one) each time. Nothing in this repo wires that up
       yet; for now, saying it plainly in the PR is the artifact.

   Don't default to writing an override just because the mechanical check or
   your generic test failed - check which of these two situations you're
   actually in first. An override you wrote for a jump that was genuinely
   not possible is a worse outcome than saying so honestly, because it ships
   something that looks safe and isn't.

## Before flagging something as a gap, check whether DeployEx already covers it

DeployEx - the project this catalog feeds appups into - already runs a
generic, system-level safety net around *every* hot upgrade, independent of
what any specific appup contains. Read
`references/deployex-hot-upgrade-safety-net.md` for the specifics (it covers
Oban queues, Broadway pipelines, and consolidated protocols) before assuming
something is an uncovered risk.

Concretely: **do not flag "Oban jobs might be killed mid-upgrade" or
"Broadway messages might be lost" as a problem with an appup.** DeployEx
already pauses Oban queues and stops Broadway pipelines before any code is
replaced, and resumes/restarts them only once the swap is done, regardless
of which recipe is involved. Re-flagging that class of risk per-recipe is
redundant work that duplicates something already solved at the right layer.

What *is* worth flagging: a genuinely new **class** of generic risk that
isn't one of the categories that reference file describes - something that
would recur for every library in a given category, not just this one
version jump. For example (illustrative, not something already built):
connection-pool libraries (`DBConnection`/Postgrex, Finch, Redix) hold live
sockets and sometimes in-flight transactions across a swap, the same shape
of problem Oban's queues have. If you notice a pattern like that, say so
explicitly as a candidate for a new DeployEx-level module analogous to the
existing ones - not as something this one recipe's override needs to work
around by itself. Whether to actually build it is a separate decision for a
human; your job is to notice and name the pattern, not to build it.

## How to talk about what you approved

The design this catalog feeds (see `deployex/deployex#450`, "RFC: Appup
Autopilot") splits recipes into two trust tiers:

- **Verified** - a human authored a real fixture-app test for this specific
  library, reviewed through a normal PR. The actual engineering moat.
- **Model-analyzed** - produced without a human-authored test; exactly what
  this skill produces, whether or not you ended up writing a quick generic
  test of your own in step 3.

**Never describe, label, or imply that a recipe you approve is "Verified."**
Whatever you write in a PR comment, commit message, or catalog entry, say
plainly that it's Model-analyzed: reviewed and mechanically checked, not
proven the way an authored fixture-app test would prove it. This isn't a
formality - a recipe mislabeled as Verified would be trusted more than its
actual evidence supports, by every customer who pulls it from the catalog
later.

## Summary of the decision

```
read the library's changelog/diff
        |
        v
  low risk? --yes--> verify-hot-upgrade passing is enough -> approve
        |                 (label: Model-analyzed)
        no
        |
        v
write + run a generic library-level test
against the live upgraded node (via rpc)
        |
        v
  test passes? --yes--> approve (label: Model-analyzed)
        |
        no
        |
        v
  a correct hot upgrade exists, Jellyfish just didn't find it?
        |                                              |
       yes                                             no
        |                                              |
        v                                              v
draft packages/<library>/rel/appup_overrides/          classify as BLOCKED:
  <app>/<from>_to_<to>.appup, open it as its own PR,    say so with the reason in the
  say plainly: needs human review, needs a manual       Dependabot PR - don't approve,
  release trigger once merged. Close the original       don't force an override into
  Dependabot PR once the override merges                existing for a jump that can't
                                                         have one
```
