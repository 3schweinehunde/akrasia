defmodule AkrasiaWeb.PageController do
  use AkrasiaWeb, :controller

  def home(conn, _params), do: render(conn, :home)

  # imprint and privacy have their own routes instead of /page/:template (#45);
  # their German versions are separate templates (#83)
  def imprint(conn, _params), do: render(conn, legal_template(conn, :imprint, :imprint_de))

  def privacy(conn, _params), do: render(conn, legal_template(conn, :privacy, :privacy_de))

  defp legal_template(%{assigns: %{locale: "de"}}, _english, german), do: german
  defp legal_template(_conn, english, _german), do: english
end
