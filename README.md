# AppupCatalogDependabot

A mechanical-only test: can Dependabot's own version-bump cadence drive Jellyfish into
generating real candidate appups for common Elixir libraries, continuously, with no
human or model in the loop?

This app does nothing. It exists purely so Dependabot tracks the versions of the
libraries pinned in `mix.exs`, and so Jellyfish has real compiled code to diff whenever
one of them moves.

## What this deliberately does *not* do

- No signing - nothing here produces a trusted artifact.
- No validation - no authored fixture-app test, no model review of whether the
  generated appup is actually safe.
- No publishing - nothing gets uploaded anywhere. Generated appups are posted as a PR
  comment and a build artifact, for a human to look at, and nothing else.

This tests one narrow question in isolation: does the *mechanical* half of catalog
bootstrapping work at all. The *trust* half - verified recipes, blocked verdicts,
partial notes for app-side review - is design only right now, written up in
[deployex/deployex#450](https://github.com/deployex/deployex/issues/450) ("Recipe
catalog: storage and distribution" and "Verdicts inside the recipe: safe, blocked,
partial"). Nothing here is wired to that yet.

## How it works

1. `.github/dependabot.yml` watches the `mix` ecosystem weekly and opens one PR per
   library that has a newer version.
2. `.github/workflows/appup-on-bump.yaml` triggers on a Dependabot PR and:
   - Checks out the PR's base commit (the old version), builds and releases it - this
     seeds the "previous release" Jellyfish's `GenAppup` diffs against.
   - Checks out the PR's head commit (the new version) without wiping that build,
     builds and releases again - this is the actual diff step, and it's where the
     appup gets generated.
   - Posts whatever Jellyfish generated as a PR comment, and uploads it as a build
     artifact. Nothing more happens.

Verified locally before relying on CI to prove it: pinning `gettext` at `1.0.0`,
releasing, bumping to `1.0.2`, and releasing again produced a real appup
(`rel/appups/gettext/1.0.0_to_1.0.2.appup`) - confirming the seed-then-rebuild mechanism
actually works before trusting Dependabot and CI to exercise it on a schedule.

## Tracked libraries

Pinned a few versions behind latest on purpose (exact `==` requirements), so Dependabot
has a real, concrete bump to propose for each one: `phoenix`, `ecto`, `oban`,
`broadway`, `jason`, `finch`, `req`, `plug`, `bandit`, `telemetry_metrics`, `gettext`.
`jason` is the one exception - pinned at latest, since `ecto >= 3.14` requires
`decimal ~> 3.0`, which only `jason >= 1.4.5` satisfies.
