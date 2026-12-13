# Used by "mix format" for everything that isn't one of the standalone projects
# under packages/ - each of those has its own .formatter.exs, since `mix format`
# only looks in the current directory, not any parent.
[
  inputs: ["mix/*.exs", "scripts/*.exs"]
]
