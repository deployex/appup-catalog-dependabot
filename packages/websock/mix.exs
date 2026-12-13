Code.require_file("../../mix/shared.exs", __DIR__)

defmodule AppupCatalogDependabot.Websock.MixProject do
  use Mix.Project

  def project, do: AppupCatalogDependabot.Shared.project({:websock, "== 0.5.3"})
  def application, do: AppupCatalogDependabot.Shared.application()
end
