defmodule Akrasia.FailingMailAdapter do
  @moduledoc "A Swoosh adapter whose every send fails, for the tests of failed sends (#73)."
  use Swoosh.Adapter

  @impl true
  def deliver(_email, _config), do: {:error, :relay_unreachable}
end
