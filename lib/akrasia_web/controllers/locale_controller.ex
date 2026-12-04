defmodule AkrasiaWeb.LocaleController do
  use AkrasiaWeb, :controller

  alias Akrasia.Accounts
  alias AkrasiaWeb.Locale

  @cookie_max_age 60 * 60 * 24 * 365

  # Called by the EN/DE switcher in the navbar (assets/js/language_toggle.js),
  # which reloads the page afterwards. Sets the cookie for everybody and the
  # setting for logged-in users (#28, #80).
  def update(conn, %{"locale" => locale}) when is_binary(locale) do
    if locale in Locale.locales() do
      save_user_locale(conn.assigns.current_scope, locale)

      conn
      |> put_resp_cookie(Locale.cookie(), locale, max_age: @cookie_max_age, same_site: "Lax")
      |> send_resp(:no_content, "")
    else
      send_resp(conn, :bad_request, "")
    end
  end

  def update(conn, _params), do: send_resp(conn, :bad_request, "")

  defp save_user_locale(%{user: %Accounts.User{} = user}, locale),
    do: {:ok, _user} = Accounts.update_user_locale(user, locale)

  defp save_user_locale(_no_user, _locale), do: :ok
end
