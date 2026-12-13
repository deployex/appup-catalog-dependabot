Code.require_file("../../mix/shared.exs", __DIR__)

defmodule AppupCatalogDependabot.Oban.MixProject do
  use Mix.Project

  def project, do: AppupCatalogDependabot.Shared.project({:oban, "== 2.23.0"})
  def application, do: AppupCatalogDependabot.Shared.application()
end
