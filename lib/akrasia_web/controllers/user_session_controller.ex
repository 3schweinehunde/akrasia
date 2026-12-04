defmodule AkrasiaWeb.UserSessionController do
  use AkrasiaWeb, :controller

  alias Akrasia.Accounts
  alias Akrasia.RateLimit
  alias AkrasiaWeb.ClientIP
  alias AkrasiaWeb.UserAuth

  def create(conn, %{"_action" => "confirmed"} = params) do
    create(conn, params, gettext("User confirmed successfully."))
  end

  def create(conn, params) do
    create(conn, params, gettext("Welcome back!"))
  end

  # magic link login
  defp create(conn, %{"user" => %{"token" => token} = user_params}, info) do
    case Accounts.login_user_by_magic_link(token) do
      {:ok, {user, tokens_to_disconnect}} ->
        UserAuth.disconnect_sessions(tokens_to_disconnect)

        conn
        |> put_flash(:info, info)
        |> UserAuth.log_in_user(user, user_params)

      _ ->
        conn
        |> put_flash(:error, gettext("The link is invalid or it has expired."))
        |> redirect(to: ~p"/users/log-in")
    end
  end

  # email + password login, failed attempts are rate limited per client IP (#59)
  defp create(conn, %{"user" => user_params}, info) do
    %{"email" => email, "password" => password} = user_params
    ip = ClientIP.from_conn(conn)

    cond do
      not RateLimit.login_allowed?(ip) ->
        conn
        |> put_flash(
          :error,
          gettext("Too many failed login attempts. Please try again in a few minutes.")
        )
        |> put_flash(:email, String.slice(email, 0, 160))
        |> redirect(to: ~p"/users/log-in")

      user = Accounts.get_user_by_email_and_password(email, password) ->
        conn
        |> put_flash(:info, info)
        |> UserAuth.log_in_user(user, user_params)

      true ->
        RateLimit.login_failed(ip)

        # In order to prevent user enumeration attacks, don't disclose whether the email is registered.
        conn
        |> put_flash(:error, gettext("Invalid email or password"))
        |> put_flash(:email, String.slice(email, 0, 160))
        |> redirect(to: ~p"/users/log-in")
    end
  end

  # Logs the user in with the new password directly instead of through
  # create/3, so a password change works even when the IP is rate limited.
  def update_password(conn, %{"user" => user_params}) do
    user = conn.assigns.current_scope.user
    true = Accounts.sudo_mode?(user)
    {:ok, {user, expired_tokens}} = Accounts.update_user_password(user, user_params)

    # disconnect all existing LiveViews with old sessions
    UserAuth.disconnect_sessions(expired_tokens)

    conn
    |> put_session(:user_return_to, ~p"/users/settings")
    |> put_flash(:info, gettext("Password updated successfully!"))
    |> UserAuth.log_in_user(user, user_params)
  end

  # Deleting the account (#100): the settings page checks the email first and
  # then submits here, because only a controller can clear the session cookie.
  def delete_account(conn, %{"account" => %{"email" => email}}) do
    user = conn.assigns.current_scope.user

    cond do
      # the sudo mode ran out on the open page: the settings page asks to log in
      not Accounts.sudo_mode?(user) ->
        redirect(conn, to: ~p"/users/settings")

      not Accounts.account_deletion_confirmed?(user, email) ->
        conn
        |> put_flash(:error, gettext("The email address doesn't match your account."))
        |> redirect(to: ~p"/users/settings")

      true ->
        {:ok, {_user, tokens}} = Accounts.delete_user(user)

        # disconnect the LiveViews of all their sessions, on every device
        UserAuth.disconnect_sessions(tokens)

        conn
        |> put_flash(:info, gettext("Your account and all your weighings have been deleted."))
        |> UserAuth.log_out_user()
    end
  end

  def delete(conn, _params) do
    conn
    |> put_flash(:info, gettext("Logged out successfully."))
    |> UserAuth.log_out_user()
  end
end
