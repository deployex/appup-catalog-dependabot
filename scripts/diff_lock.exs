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
# Prints one line per changed dependency:
#   BUMP <name> <old_version> <new_version>        - ordinary forward bump
#   DOWNGRADE <name> <old_version> <new_version>   - new_version < old_version
#   ADDED <name> <new_version>                      - new dependency, no old pin
#
# A caller deciding what to publish should treat ADDED the same as a
# downgrade: skip it. There is no "old release" to build and hot-upgrade
# into a library that was not present in the old release at all, so there
# is nothing for Jellyfish to generate an appup against.

old_path = Enum.at(System.argv(), 0)
new_path = Enum.at(System.argv(), 1)

read_lock = fn path ->
  {deps, _bindings} = Code.eval_file(path)
  Map.new(deps, fn {name, dep} -> {name, elem(dep, 2)} end)
end

old_deps = read_lock.(old_path)
new_deps = read_lock.(new_path)

changed =
  new_deps
  |> Enum.flat_map(fn {name, new_version} ->
    case Map.fetch(old_deps, name) do
      {:ok, ^new_version} -> []
      {:ok, old_version} -> [{name, old_version, new_version}]
      :error -> [{name, nil, new_version}]
    end
  end)
  |> Enum.sort()

for {name, old_version, new_version} <- changed do
  cond do
    is_nil(old_version) ->
      IO.puts("ADDED #{name} #{new_version}")

    Version.compare(new_version, old_version) == :lt ->
      IO.puts("DOWNGRADE #{name} #{old_version} #{new_version}")

    true ->
      IO.puts("BUMP #{name} #{old_version} #{new_version}")
  end
end
