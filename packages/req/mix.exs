Code.require_file("../../mix/shared.exs", __DIR__)

defmodule AppupCatalogDependabot.Req.MixProject do
  use Mix.Project

  def project, do: AppupCatalogDependabot.Shared.project({:req, "== 0.7.2"})
  def application, do: AppupCatalogDependabot.Shared.application()
end
