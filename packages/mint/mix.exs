Code.require_file("../../mix/shared.exs", __DIR__)

defmodule AppupCatalogDependabot.Mint.MixProject do
  use Mix.Project

  def project, do: AppupCatalogDependabot.Shared.project({:mint, "== 1.11.0"})
  def application, do: AppupCatalogDependabot.Shared.application()
end
