Code.require_file("../../mix/shared.exs", __DIR__)

defmodule AppupCatalogDependabot.Jason.MixProject do
  use Mix.Project

  def project, do: AppupCatalogDependabot.Shared.project({:jason, "== 1.4.4"})
  def application, do: AppupCatalogDependabot.Shared.application()
end
