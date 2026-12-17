defmodule AppupCatalogDependabot.TelemetryMetricsPrometheusCore.MixProject do
  use Mix.Project

  # Fully self-contained on purpose, no Code.require_file reaching into a
  # shared file outside this directory - Dependabot's own Hex updater
  # fetches only the files inside the one `directory:` it is scanning, and
  # errors out ("file not found") the moment a mix.exs tries to require
  # anything from outside it, even via a relative `../../` path that a
  # plain `mix compile` resolves without issue.

  def project do
    [
      app: :appup_catalog_dependabot,
      version: "0.1.0",
      elixir: "~> 1.19",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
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

  defp deps do
    [
      {:jellyfish, "~> 1.1"},
      {:telemetry_metrics_prometheus_core, "== 1.2.1"}
    ]
  end
end
