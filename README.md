# AppupCatalogDependabot

Dependabot's own version-bump cadence drives Jellyfish into generating real candidate
appups for common Elixir libraries, continuously, with no human or model in the loop.

This app does nothing. Each tracked library lives in its own standalone project under
`packages/<library>/`, with its own `mix.exs`/`mix.lock` and no shared dependency state
with any other tracked library - purely so Dependabot tracks the pinned version in
isolation, and so Jellyfish has real compiled code to diff whenever it moves, with no
risk of one library's version requirements ever conflicting with another's.

## What this deliberately does *not* do

- No semantic validation, anywhere, ever - no authored fixture-app test, no model review
  of whether a generated appup is actually *safe*. What every workflow here checks is
  narrower and purely mechanical: that the generated appup actually *applies* - boots the
  old release for real, drives it through `release_handler` (unpack, relup, install,
  make_permanent), and confirms the node ends up on the new version without restarting. A
  mechanically functional appup can still be a semantically wrong one.

Signing and publishing, unlike semantic validation, are not blanket "never" - which
workflow ran decides that, and it is worth knowing upfront rather than assuming from one
run what another one does:

- `.github/workflows/appup-on-bump.yaml` (triggered by a Dependabot PR) only builds,
  verifies, and reports - a PR comment plus a build artifact, for a human to look at.
  Never signs anything, uploads anywhere, or touches a git tag.
- `.github/workflows/manual-appup.yaml` (an on-demand `workflow_dispatch`, see below)
  does the same build-verify-report by default, with its `versions` chain never
  touching real git history either way - the versions it builds exist only as
  throwaway commits inside the job's own checkout, never pushed anywhere. Setting its
  `publish` input turns that into a real publish too, on purpose: a client's node can
  be sitting on any version, including one the automatic net-diff pipeline below never
  captured on its own, and this is the on-demand path to sign and ship exactly the
  transition it needs - not a backdoor around review, a deliberate escape hatch for a
  case the fully automatic path cannot reach by construction.
- `.github/workflows/publish-recipes.yaml` (triggered by a push to `main`) is the
  only one that publishes automatically: it signs each real forward bump (Ed25519,
  `mix jellyfish.sign`) and uploads it to S3, advances the `last-published` tag it
  uses to track progress, and tags that individual bump `<app>-<from>-<to>` (e.g.
  `decimal-3.2.0-3.2.1`) - a separate, permanent marker per bump, independent of
  `last-published`. `manual-appup.yaml` with `publish=true` shares this exact
  signing/upload/tag logic (`.github/actions/collect-and-tag-bumps`,
  `.github/actions/sign-and-upload-to-s3`), not a second copy of it.

This covers only the *mechanical* half of catalog bootstrapping: whether a generated
appup actually applies. The *trust* half - verified recipes, blocked verdicts,
partial notes for app-side review - is design only right now, written up in
[deployex/deployex#450](https://github.com/deployex/deployex/issues/450) ("Recipe
catalog: storage and distribution" and "Verdicts inside the recipe: safe, blocked,
partial"). Nothing here is wired to that yet.

## How it works

![Generate and verify appup for Dependabot bump](docs/appup-on-bump.svg)

1. `.github/dependabot.yml` has one entry per `packages/<library>/` project, each
   watching only its own `mix.exs`/`mix.lock` - a Dependabot PR here always touches
   exactly one isolated package, never a shared manifest with other libraries'
   version constraints in it.
2. `.github/workflows/appup-on-bump.yaml` triggers on a Dependabot PR and runs two
   independent jobs, both gated to `github.actor == 'dependabot[bot]'`. Both start by
   working out which single `packages/<library>/` directory the PR touches
   (`scripts/which_package_changed.sh`), then build and verify only inside it:
   - `generate-appup`: checks out the PR's base commit (the old version), builds and
     releases that one package - this seeds the "previous release" Jellyfish's
     `GenAppup` diffs against. Then checks out the PR's head commit (the new version)
     without wiping that build, and builds and releases again - this is the actual
     diff step, and it's where the appup gets generated. Whatever Jellyfish generated
     is posted as a PR comment and uploaded as a build artifact.
   - `verify-hot-upgrade`: boots the old release as a real daemon and applies the
     generated appup against it for real, via
     [`deployex/relup-guard-elixir`](https://github.com/deployex/relup-guard-elixir) -
     unpack, synthesize the relup, `check_install_release`, `install_release`,
     `make_permanent` - then confirms the node actually ended up on the new version
     without its OS process restarting. This is the validation step: it does not know
     or care whether the upgrade was semantically correct, only whether it actually
     went through against a live node.

To test a specific library/version jump on demand - before it lands as a real
Dependabot PR, to re-run one that failed, or to walk through a chain of versions a
library moved through in one day - trigger `.github/workflows/manual-appup.yaml`
(`workflow_dispatch`) instead of waiting: `gh workflow run manual-appup.yaml -f
library=<name> -f versions=<v1>,<v2>,...`. It splits the version list into consecutive
hops and runs the identical build-verify pipeline above for each one independently,
scoped to that one package, with no PR and - by default - no other side effects; see
"What this deliberately does not do" above for exactly what it does and does not
touch by default, and for its opt-in `publish` input.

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

Each of these is its own standalone project under `packages/<name>/`, pinned a version
or two behind latest on purpose (exact `==` requirement), so Dependabot has a real,
concrete bump to propose for each one, fully independent of every other package's own
pin.
46 tracked, alphabetically: `bandit`, `briefly`, `broadway`, `configparser_ex`,
`db_connection`, `decimal`, `ecto`, `ecto_sql`, `erlexec`, `ex_acme`, `ex_aws`,
`ex_aws_s3`, `finch`, `gettext`, `goth`, `hpax`, `idna`, `jason`, `jose`, `mime`,
`mint`, `nimble_options`, `nimble_pool`, `oban`, `oban_met`, `oban_web`, `observer_web`,
`phoenix`, `phoenix_html`, `phoenix_live_view`, `phoenix_pubsub`, `phoenix_template`,
`plug`, `plug_crypto`, `postgrex`, `req`, `swoosh`, `telemetry`, `telemetry_metrics`,
`telemetry_metrics_prometheus_core`, `telemetry_poller`, `websock`, `websock_adapter`,
`x509`, `yamerl`, `yaml_elixir`.

15 of these are not top-level application dependencies in any real project - they're
transitive dependencies of some of the others: `decimal` (via `ecto`), `hpax` (via
`bandit`/`finch`), `mint` (via `finch`), `websock` (via `bandit`), `db_connection` (via
`postgrex`/`ecto_sql`), `idna` (via `swoosh`), `mime` (via `plug`/`phoenix` and most of
the others that speak HTTP), `nimble_options` (via `finch`/`req`/`broadway`),
`nimble_pool` (via `finch`/`req`), `oban_met` (via `oban_web`), `phoenix_html` (via
`phoenix_live_view`), `phoenix_template` (via `phoenix`/`phoenix_live_view`),
`telemetry` (pulled in by nearly every other package here), `websock_adapter` (via
`phoenix`), and `yamerl` (via `yaml_elixir`).
Dependabot only ever proposes a bump for something listed directly in a `mix.exs` it
watches - its `allow: dependency-type: indirect/all` setting has no effect for Hex
projects
([dependabot-core#16907](https://github.com/dependabot/dependabot-core/issues/16907)) -
so each of these 14 gets its own package here specifically so its own version bumps are
exercised too, not just whatever its parent's requirement happens to resolve to.

Each `packages/<library>/mix.exs` is fully self-contained - deliberately not sharing a
helper file the way they once did, since Dependabot's own Hex updater only fetches
files inside the one `directory:` it is scanning, and errors out the moment a `mix.exs`
tries to reach outside it, even via a relative path a plain `mix compile` resolves
without issue.
