Code.require_file("../../mix/shared.exs", __DIR__)

defmodule AppupCatalogDependabot.Phoenix.MixProject do
  use Mix.Project

  def project, do: AppupCatalogDependabot.Shared.project({:phoenix, "== 1.8.14"})
  def application, do: AppupCatalogDependabot.Shared.application()
end
