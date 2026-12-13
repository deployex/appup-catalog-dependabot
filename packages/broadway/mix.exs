Code.require_file("../../mix/shared.exs", __DIR__)

defmodule AppupCatalogDependabot.Broadway.MixProject do
  use Mix.Project

  def project, do: AppupCatalogDependabot.Shared.project({:broadway, "== 1.2.0"})
  def application, do: AppupCatalogDependabot.Shared.application()
end
