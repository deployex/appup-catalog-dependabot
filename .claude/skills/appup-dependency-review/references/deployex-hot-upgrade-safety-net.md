# DeployEx's own hot-upgrade safety net

DeployEx - the project this catalog's appups eventually ship to - doesn't
just install whatever relup `systools` produces. It patches every relup it
installs with its own generic instructions, before and after the appup's own
instructions run, regardless of which recipe or override is involved. These
live in `apps/deployer/lib/deployer/hot_upgrade/{jobs,pipelines,protocols}.ex`
in the `deployex` repo. Read the actual source there if you need the exact
mechanics - this file is a summary of what each one is *for*, so you can
recognize when a risk is already covered versus genuinely new.

## Jobs (Oban)

A hot upgrade purges the previous version of every module it loads. A job
still running inside one of those modules is killed outright - Oban records
it as a failed attempt and retries it, so nothing is permanently stuck, but
the job loses whatever work it had done.

DeployEx's `Jobs` instruction pair is inserted right after the relup's
`point_of_no_return`:

1. **Pause** - every Oban queue on that node stops picking up new jobs, and
   the instruction waits for running jobs to finish, up to the instance's
   `shutdown_grace_period` (15s default, 20s cap).
2. **Resume** - at the very end of the script, after everything else
   (including Pipelines, below) has run.

A job that's still running after the grace period keeps running - it's
only killed if the module it's inside of actually gets replaced. This is
the same shape of guarantee a normal graceful shutdown already gives Oban
jobs; the point is that a hot upgrade gets it too, not that it adds anything
stronger. **Don't flag "an Oban job might be killed or lose state mid-upgrade"
as a problem a recipe needs to solve - it's already handled here, for every
recipe, generically.**

## Pipelines (Broadway)

Same problem, different shape: a Broadway processor killed mid-message
loses that message. Worse for an at-least-once producer like RabbitMQ with a
low prefetch - the connection dies with the processor, the message stays
delivered-but-unacknowledged, and the consumer gets nothing else until a
restart.

DeployEx's `Pipelines` instruction pair, also right after
`point_of_no_return`:

1. **Stop** - every Broadway pipeline is stopped through its own supervisor
   (a graceful Broadway shutdown: in-flight messages finish, or requeue when
   the connection closes), waiting up to 30 seconds.
2. **Start** - at the very end, waiting up to 10 seconds for pipelines still
   mid-shutdown to restart once their supervisor gets to them.

**Don't flag "a Broadway message might be lost or double-processed
mid-upgrade" as a per-recipe problem either - same reasoning as Jobs.**

## Protocols

A different class of bug entirely, and easy to miss because nothing about
it looks related to appups at first: Elixir releases **consolidate**
protocols (recompiling each one with the full list of its implementations)
into `releases/<version>/consolidated/`, *outside* of any application. An
appup describes one application's code - so no appup, generated or
hand-written, ever covers a protocol implementation change. Left alone,
`release_handler` would load the new code but keep the *old* consolidated
protocols, and the first value that hits the gap (e.g. a struct that newly
derives `Jason.Encoder`) raises `Protocol.UndefinedError` - with nothing
failing earlier, and a plain restart making the symptom vanish, which is why
a full deployment never shows this bug at all.

DeployEx's `Protocols` instruction loads every consolidated protocol whose
code actually changed, right after the last module the script loads -
before anything resumes jobs or restarts pipelines, so whatever runs next
(a `code_change`, a resumed process, an appup's own `apply` instruction)
already sees the new protocols.

## What this means for a review

These three categories exist because DeployEx's maintainers already found
and fixed these exact classes of hot-upgrade bug, generically, once, instead
of leaving every future recipe to rediscover and work around them one at a
time. When reviewing a bump:

- If the risk you're looking at is "a running Oban job/queue," "a running
  Broadway pipeline," or "a newly-added protocol implementation" - it's
  covered. Don't ask for a recipe-level fix for it.
- If you notice a **new, recurring shape of risk** that isn't one of these
  three - something that would apply to *every* library in some category,
  not just this one version jump - that's worth naming explicitly as a
  candidate for a fourth module here, the same way Jobs/Pipelines/Protocols
  each cover one category. A plausible (not yet built) example: connection
  pools - `DBConnection`/Postgrex, Finch, Redix - holding live sockets or
  in-flight transactions across the swap, which is the same shape of
  problem Jobs solves for Oban. Whether to actually build that is a human
  decision; your job is to notice the pattern and say so, not to build it
  yourself as part of a single recipe's review.
