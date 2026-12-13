Code.require_file("../../mix/shared.exs", __DIR__)

defmodule AppupCatalogDependabot.Bandit.MixProject do
  use Mix.Project

  def project, do: AppupCatalogDependabot.Shared.project({:bandit, "== 1.13.0"})
  def application, do: AppupCatalogDependabot.Shared.application()
end
