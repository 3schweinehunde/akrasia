defmodule AkrasiaWeb.Admin.ExceptionNotificationControllerTest do
  @moduledoc "The admin button that raises a test error for the error mails (#73)."
  use AkrasiaWeb.ConnCase, async: true

  import Akrasia.AccountsFixtures

  @path "/admin/exception-notification"

  test "guests are sent to the login", %{conn: conn} do
    assert redirected_to(post(conn, @path)) == ~p"/users/log-in"
  end

  test "users who are not admins are sent home", %{conn: conn} do
    conn = log_in_user(conn, user_fixture())
    assert redirected_to(post(conn, @path)) == ~p"/"
  end

  test "an admin gets the test error", %{conn: conn} do
    conn = log_in_user(conn, admin_user_fixture())

    assert_raise RuntimeError, ~r/Test of the error mail/, fn -> post(conn, @path) end
  end
end
