Code.require_file("../../mix/shared.exs", __DIR__)

defmodule AppupCatalogDependabot.Finch.MixProject do
  use Mix.Project

  def project, do: AppupCatalogDependabot.Shared.project({:finch, "== 0.23.0"})
  def application, do: AppupCatalogDependabot.Shared.application()
end
