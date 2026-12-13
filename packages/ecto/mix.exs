Code.require_file("../../mix/shared.exs", __DIR__)

defmodule AppupCatalogDependabot.Ecto.MixProject do
  use Mix.Project

  def project, do: AppupCatalogDependabot.Shared.project({:ecto, "== 3.14.1"})
  def application, do: AppupCatalogDependabot.Shared.application()
end
