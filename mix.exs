defmodule AppupCatalogDependabot.MixProject do
  use Mix.Project

  def project do
    [
      app: :appup_catalog_dependabot,
      version: "0.1.0",
      elixir: "~> 1.16",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      releases: [
        appup_catalog_dependabot: [
          steps: [:assemble, &Jellyfish.generate/1, :tar]
        ]
      ]
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  #
  # :sasl is required for release_handler, which relup-guard-elixir drives to actually
  # perform a hot upgrade against a running node, not just generate an appup file.
  def application do
    [
      extra_applications: [:logger, :sasl]
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  #
  # Pinned a few versions behind latest on purpose, with exact (==) requirements, so
  # Dependabot has a real, concrete bump to propose for each one - these libraries are
  # never actually used by this app, they exist purely so Jellyfish has something real
  # to diff whenever one of them moves.
  defp deps do
    [
      # Pinned to the branch that adds Jellyfish.Releases.RecipeProvider, not yet
      # merged. Switch to a Hex version requirement once that ships a release.
      {:jellyfish, github: "deployex/jellyfish", ref: "a674f39d12bc40fc697ffbb4d69c52c48f5a19bf"},
      {:phoenix, "== 1.8.14"},
      {:ecto, "== 3.14.1"},
      {:oban, "== 2.23.0"},
      {:broadway, "== 1.2.0"},
      # Pinned at latest, not a few behind like the others: ecto >= 3.14 requires
      # decimal ~> 3.0, which only jason >= 1.4.5 is compatible with.
      {:jason, "== 1.4.5"},
      {:finch, "== 0.23.0"},
      {:req, "== 0.7.2"},
      {:plug, "== 1.19.5"},
      {:bandit, "== 1.13.0"},
      {:telemetry_metrics, "== 1.2.0"},
      {:gettext, "== 1.0.0"},
      # These four are transitive dependencies of the libraries above (hpax/mint come
      # in via bandit/finch, decimal via ecto, websock via bandit) - Dependabot never
      # proposes a bump for a dependency that isn't listed directly in mix.exs, even
      # with `allow: dependency-type: indirect` set, so they're pinned here explicitly
      # too, a version behind, the same way as the rest.
      {:decimal, "== 3.2.0"},
      {:hpax, "== 1.1.0"},
      {:mint, "== 1.11.0"},
      {:websock, "== 0.5.3"},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:mix_audit, "~> 2.1", only: [:dev, :test], runtime: false}
    ]
  end
end
