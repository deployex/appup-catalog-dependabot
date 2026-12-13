# Compares two mix.lock files and reports every dependency whose pinned
# version differs between them.
#
# Usage: elixir scripts/diff_lock.exs <old mix.lock> <new mix.lock>
#
# mix.lock is valid Elixir source (a literal map), the same way Mix itself
# reads it - see Mix.Dep.Lock.read/1 - so Code.eval_file/1 is the correct way
# to parse it, not a regex. Elixir warns that mix.lock's `"name": {...}`
# entries are "quoted keywords" (atom keys, not string keys): harmless, and
# why the caller should redirect stderr.
#
# Not every dependency is pinned by Hex version - jellyfish itself is pinned
# via `github:`/`ref:` in mix.exs, so its mix.lock entry is `{:git, url,
# sha, [...]}`, not `{:hex, name, version, ...}`. Treating elem(dep, 2) as a
# version string unconditionally crashes Version.compare/2 the moment such
# a ref changes - so every non-:hex entry is reported separately, as OTHER,
# with no attempt at a semver comparison.
#
# Prints one line per changed dependency:
#   BUMP <name> <old_version> <new_version>        - ordinary forward bump
#   DOWNGRADE <name> <old_version> <new_version>   - new_version < old_version
#   ADDED <name> <new_version>                      - new dependency, no old pin
#   OTHER <name> <note>                             - changed, but not pinned
#                                                      by Hex version (a
#                                                      :git/:path/etc. pin) -
#                                                      no semver to compare
#
# A caller deciding what to publish should treat ADDED and OTHER the same as
# a downgrade: skip it. There is no "old release" to build and hot-upgrade
# into a library that was not present in the old release at all (ADDED), and
# no semver direction to reason about for a dependency with no Hex version
# at all (OTHER).

old_path = Enum.at(System.argv(), 0)
new_path = Enum.at(System.argv(), 1)

read_lock = fn path ->
  {deps, _bindings} = Code.eval_file(path)
  Map.new(deps, fn {name, dep} -> {name, dep} end)
end

old_deps = read_lock.(old_path)
new_deps = read_lock.(new_path)

hex_version = fn
  dep when elem(dep, 0) == :hex -> {:ok, elem(dep, 2)}
  _dep -> :error
end

changed =
  new_deps
  |> Enum.flat_map(fn {name, new_dep} ->
    case Map.fetch(old_deps, name) do
      {:ok, ^new_dep} -> []
      {:ok, old_dep} -> [{name, old_dep, new_dep}]
      :error -> [{name, nil, new_dep}]
    end
  end)
  |> Enum.sort()

for {name, old_dep, new_dep} <- changed do
  case {old_dep && hex_version.(old_dep), hex_version.(new_dep)} do
    {nil, {:ok, new_version}} ->
      IO.puts("ADDED #{name} #{new_version}")

    {{:ok, old_version}, {:ok, new_version}} ->
      if Version.compare(new_version, old_version) == :lt do
        IO.puts("DOWNGRADE #{name} #{old_version} #{new_version}")
      else
        IO.puts("BUMP #{name} #{old_version} #{new_version}")
      end

    _ ->
      IO.puts(
        "OTHER #{name} not Hex-versioned (a :git/:path/etc. pin) - no semver to compare, review manually"
      )
  end
end
