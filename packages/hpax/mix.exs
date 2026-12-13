Code.require_file("../../mix/shared.exs", __DIR__)

defmodule AppupCatalogDependabot.Hpax.MixProject do
  use Mix.Project

  def project, do: AppupCatalogDependabot.Shared.project({:hpax, "== 1.1.0"})
  def application, do: AppupCatalogDependabot.Shared.application()
end
