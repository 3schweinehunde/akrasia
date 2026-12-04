defmodule AkrasiaWeb.PageHTML do
  @moduledoc """
  Pages rendered by PageController: home, imprint and privacy.

  The imprint and privacy texts are legal content and are not translated
  through gettext: their German versions are the `*_de` templates (#83),
  chosen by PageController.
  """
  use AkrasiaWeb, :html

  embed_templates "page_html/*"
end
