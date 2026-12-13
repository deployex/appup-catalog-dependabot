Code.require_file("../../mix/shared.exs", __DIR__)

defmodule AppupCatalogDependabot.TelemetryMetrics.MixProject do
  use Mix.Project

  def project, do: AppupCatalogDependabot.Shared.project({:telemetry_metrics, "== 1.2.0"})
  def application, do: AppupCatalogDependabot.Shared.application()
end
