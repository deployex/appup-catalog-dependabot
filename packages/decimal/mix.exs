Code.require_file("../../mix/shared.exs", __DIR__)

defmodule AppupCatalogDependabot.Decimal.MixProject do
  use Mix.Project

  def project, do: AppupCatalogDependabot.Shared.project({:decimal, "== 3.2.0"})
  def application, do: AppupCatalogDependabot.Shared.application()
end
