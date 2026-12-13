# AppupCatalogDependabot

A mechanical-only test: can Dependabot's own version-bump cadence drive Jellyfish into
generating real candidate appups for common Elixir libraries, continuously, with no
human or model in the loop?

This app does nothing. It exists purely so Dependabot tracks the versions of the
libraries pinned in `mix.exs`, and so Jellyfish has real compiled code to diff whenever
one of them moves.

## What this deliberately does *not* do

- No signing - nothing here produces a trusted artifact.
- No semantic validation - no authored fixture-app test, no model review of whether the
  generated appup is actually *safe*. What is checked is narrower and purely mechanical:
  that the generated appup actually *applies* - boots the old release for real, drives it
  through `release_handler` (unpack, relup, install, make_permanent), and confirms the
  node ends up on the new version without restarting. A mechanically functional appup can
  still be a semantically wrong one.
- No publishing - nothing gets uploaded anywhere. Generated appups are posted as a PR
  comment and a build artifact, for a human to look at, and nothing else.

This tests one narrow question in isolation: does the *mechanical* half of catalog
bootstrapping work at all. The *trust* half - verified recipes, blocked verdicts,
partial notes for app-side review - is design only right now, written up in
[deployex/deployex#450](https://github.com/deployex/deployex/issues/450) ("Recipe
catalog: storage and distribution" and "Verdicts inside the recipe: safe, blocked,
partial"). Nothing here is wired to that yet.

## How it works

![Generate and verify appup for Dependabot bump](docs/appup-on-bump.svg)

1. `.github/dependabot.yml` watches the `mix` ecosystem weekly and opens one PR per
   library that has a newer version.
2. `.github/workflows/appup-on-bump.yaml` triggers on a Dependabot PR and runs two
   independent jobs, both gated to `github.actor == 'dependabot[bot]'`:
   - `generate-appup`: checks out the PR's base commit (the old version), builds and
     releases it - this seeds the "previous release" Jellyfish's `GenAppup` diffs
     against. Then checks out the PR's head commit (the new version) without wiping
     that build, and builds and releases again - this is the actual diff step, and
     it's where the appup gets generated. Whatever Jellyfish generated is posted as a
     PR comment and uploaded as a build artifact.
   - `verify-hot-upgrade`: boots the old release as a real daemon and applies the
     generated appup against it for real, via
     [`deployex/relup-guard-elixir`](https://github.com/deployex/relup-guard-elixir) -
     unpack, synthesize the relup, `check_install_release`, `install_release`,
     `make_permanent` - then confirms the node actually ended up on the new version
     without its OS process restarting. This is the validation step: it does not know
     or care whether the upgrade was semantically correct, only whether it actually
     went through against a live node.

Verified locally before relying on CI to prove either job: pinning `gettext` at
`1.0.0`, releasing, bumping to `1.0.2`, and releasing again produced a real appup
(`rel/appups/gettext/1.0.0_to_1.0.2.appup`), confirming the seed-then-rebuild mechanism
works.
Then, for `verify-hot-upgrade`: booting that old release and running the same
unpack/relup/install/make_permanent sequence `relup-guard-elixir` drives in CI against
it locally, which completed with `RELUP_GUARD_OK`, an unchanged OS pid, and a fresh-boot
comparison with zero differences - confirming the appup Jellyfish generated is not just
present but functional, before trusting Dependabot and CI to exercise both on a
schedule.

## Tracked libraries

Pinned a few versions behind latest on purpose (exact `==` requirements), so Dependabot
has a real, concrete bump to propose for each one: `phoenix`, `ecto`, `oban`,
`broadway`, `jason`, `finch`, `req`, `plug`, `bandit`, `telemetry_metrics`, `gettext`.
`jason` is the one exception - pinned at latest, since `ecto >= 3.14` requires
`decimal ~> 3.0`, which only `jason >= 1.4.5` satisfies.
