Code.require_file("../../mix/shared.exs", __DIR__)

defmodule AppupCatalogDependabot.Plug.MixProject do
  use Mix.Project

  def project, do: AppupCatalogDependabot.Shared.project({:plug, "== 1.19.5"})
  def application, do: AppupCatalogDependabot.Shared.application()
end
