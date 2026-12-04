defmodule AkrasiaWeb.ContentSecurityPolicy do
  @moduledoc """
  Sets the Content-Security-Policy for browser pages (#70, modelled on pan),
  with a fresh nonce per request in `conn.assigns.csp_nonce`: the theme
  script in root.html.heex and the Live Dashboard's inline script use it.

  Sent as `content-security-policy-report-only` while
  `config :akrasia, :csp_enforce` isn't true (dev, test): the browser then
  only logs violations to its console. Dev must stay report-only, Tidewave's
  toolbar loads scripts from tidewave.ai. Prod enforces it
  (config/prod.exs).

  - `script-src`: our bundle and nonce'd inline scripts only, no
    `'unsafe-eval'` (neither LiveView nor ECharts nor Backpex need it).
  - `style-src 'unsafe-inline'`: LiveView, topbar, ECharts and Backpex set
    `style` attributes; a nonce would disable `'unsafe-inline'`, so there is
    none.
  - `img-src data:`: the heroicons are CSS masks with data: URLs.
  """
  import Plug.Conn

  def init(opts), do: opts

  def call(conn, _opts) do
    nonce = 18 |> :crypto.strong_rand_bytes() |> Base.encode64()

    conn
    |> assign(:csp_nonce, nonce)
    |> put_resp_header(header(), policy(nonce))
  end

  defp header do
    if Application.get_env(:akrasia, :csp_enforce, false),
      do: "content-security-policy",
      else: "content-security-policy-report-only"
  end

  defp policy(nonce) do
    Enum.join(
      [
        "default-src 'self'",
        "script-src 'self' 'nonce-#{nonce}'",
        "style-src 'self' 'unsafe-inline'",
        "img-src 'self' data:",
        "connect-src 'self'",
        "font-src 'self' data:",
        "object-src 'none'",
        "base-uri 'self'",
        "form-action 'self'",
        "frame-ancestors 'self'"
      ],
      "; "
    )
  end
end
