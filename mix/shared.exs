defmodule AppupCatalogDependabot.Shared do
  @moduledoc false

  # Every package under packages/<library>/ is a standalone Mix project whose only
  # purpose is to pair Jellyfish with exactly one tracked dependency, in isolation
  # from every other tracked library - no shared mix.lock, so no cross-library
  # version coupling to manage (the kind that blocked ecto_sql from moving
  # independently of ecto's own exact pin, before this split). This module holds
  # everything those 15 mix.exs files would otherwise duplicate; each one only
  # supplies its own tracked dependency.

  def project(dep) do
    [
      app: :appup_catalog_dependabot,
      version: "0.1.0",
      elixir: "~> 1.16",
      start_permanent: Mix.env() == :prod,
      deps: [jellyfish_dep(), dep],
      releases: [
        appup_catalog_dependabot: [
          steps: [:assemble, &Jellyfish.generate/1, :tar]
        ]
      ]
    ]
  end

  def application do
    [extra_applications: [:logger, :sasl]]
  end

  # Pinned to the branch that adds Jellyfish.Releases.RecipeProvider, not yet
  # merged. Switch to a Hex version requirement once that ships a release.
  defp jellyfish_dep do
    {:jellyfish, github: "deployex/jellyfish", ref: "a674f39d12bc40fc697ffbb4d69c52c48f5a19bf"}
  end
end
