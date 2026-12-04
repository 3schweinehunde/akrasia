defmodule AkrasiaWeb.UserSessionRateLimitTest do
  # changes application env (rate limit settings)
  use AkrasiaWeb.ConnCase, async: false

  import Akrasia.AccountsFixtures

  setup %{conn: conn} do
    previous = Application.get_env(:akrasia, Akrasia.RateLimit)
    Application.put_env(:akrasia, Akrasia.RateLimit, login_limit: 2)
    on_exit(fn -> Application.put_env(:akrasia, Akrasia.RateLimit, previous) end)

    user = set_password(user_fixture())
    %{conn: with_new_ip(conn), user: user}
  end

  # a client IP of its own, so other tests don't count against the limit
  defp with_new_ip(conn) do
    put_req_header(
      conn,
      "x-real-ip",
      "10.1.#{:rand.uniform(250)}.#{System.unique_integer([:positive])}"
    )
  end

  defp log_in(conn, email, password) do
    post(conn, ~p"/users/log-in", %{"user" => %{"email" => email, "password" => password}})
  end

  test "after too many failed logins even the right password is refused", %{
    conn: conn,
    user: user
  } do
    for _ <- 1..2 do
      conn = log_in(conn, user.email, "wrong password")
      assert Phoenix.Flash.get(conn.assigns.flash, :error) == "Invalid email or password"
    end

    conn = log_in(conn, user.email, valid_user_password())

    assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Too many failed login attempts"
    assert Phoenix.Flash.get(conn.assigns.flash, :email) == user.email
    assert redirected_to(conn) == ~p"/users/log-in"
    refute get_session(conn, :user_token)
  end

  test "successful logins don't count", %{conn: conn, user: user} do
    for _ <- 1..3 do
      conn = log_in(conn, user.email, valid_user_password())
      assert get_session(conn, :user_token)
    end
  end

  test "other IPs are not affected", %{conn: conn, user: user} do
    for _ <- 1..2, do: log_in(conn, user.email, "wrong password")

    conn = conn |> recycle() |> with_new_ip() |> log_in(user.email, valid_user_password())

    assert get_session(conn, :user_token)
  end

  test "a password change works from a rate limited IP", %{conn: conn, user: user} do
    for _ <- 1..2, do: log_in(conn, user.email, "wrong password")
    new_password = "new valid password"

    conn =
      conn
      |> log_in_user(user)
      |> post(~p"/users/update-password", %{
        "user" => %{
          "email" => user.email,
          "password" => new_password,
          "password_confirmation" => new_password
        }
      })

    assert redirected_to(conn) == ~p"/users/settings"
    assert get_session(conn, :user_token)
    assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Password updated successfully"
  end
end
