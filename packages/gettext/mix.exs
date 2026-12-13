Code.require_file("../../mix/shared.exs", __DIR__)

defmodule AppupCatalogDependabot.Gettext.MixProject do
  use Mix.Project

  def project, do: AppupCatalogDependabot.Shared.project({:gettext, "== 1.0.0"})
  def application, do: AppupCatalogDependabot.Shared.application()
end
