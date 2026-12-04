defmodule Akrasia.RateLimit do
  @moduledoc """
  Rate limiting with Hammer (ETS backend, fixed window), #33.

  Limits per client IP:

  - the requests that make akrasia send an email (sign-up, magic link), so
    bots can't use akrasia to mail strangers' addresses (#33); default 5 per
    10 minutes,
  - failed password logins, against password guessing (#59); default 5 per
    5 minutes. Only failures count, so people sharing an IP don't lock each
    other out by logging in.

  Started in the supervision tree (config :akrasia, :children).

  The limits are configurable (`config :akrasia, Akrasia.RateLimit,
  mail_limit: n, login_limit: n`) so the test suite can register many users.
  """
  use Hammer, backend: :ets

  @mail_window :timer.minutes(10)
  @default_mail_limit 5

  @login_window :timer.minutes(5)
  @default_login_limit 5

  @doc """
  Counts one email-sending request for the given client IP.

  Returns `:ok` while the IP is below the limit, `:error` afterwards.
  """
  def mail_request(ip) when is_binary(ip) do
    case hit("mail:" <> ip, @mail_window, mail_limit()) do
      {:allow, _count} -> :ok
      {:deny, _retry_after} -> :error
    end
  end

  @doc """
  Whether the given client IP may try a password login: `false` once it has
  had too many failed logins in the current window.
  """
  def login_allowed?(ip) when is_binary(ip) do
    get("login:" <> ip, @login_window) < limit(:login_limit, @default_login_limit)
  end

  @doc """
  Counts one failed password login for the given client IP.
  """
  def login_failed(ip) when is_binary(ip) do
    inc("login:" <> ip, @login_window)
    :ok
  end

  defp mail_limit, do: limit(:mail_limit, @default_mail_limit)

  defp limit(key, default) do
    :akrasia
    |> Application.get_env(__MODULE__, [])
    |> Keyword.get(key, default)
  end
end
