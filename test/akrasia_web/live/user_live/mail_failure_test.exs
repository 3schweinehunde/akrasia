defmodule AkrasiaWeb.UserLive.MailFailureTest do
  @moduledoc """
  What people see when a mail can't be sent, and that it is logged as an
  error, which Akrasia.ExceptionNotification mails in prod (#73). Not async:
  the mailer config is global.
  """
  use AkrasiaWeb.ConnCase, async: false

  import ExUnit.CaptureLog
  import Phoenix.LiveViewTest
  import Akrasia.AccountsFixtures

  # call after the user fixtures: they send a mail to get a login token
  defp fail_mails do
    config = Application.fetch_env!(:akrasia, Akrasia.Mailer)
    Application.put_env(:akrasia, Akrasia.Mailer, adapter: Akrasia.FailingMailAdapter)
    on_exit(fn -> Application.put_env(:akrasia, Akrasia.Mailer, config) end)
  end

  test "registration: the account exists, the person is told to ask for a link later", %{
    conn: conn
  } do
    fail_mails()
    {:ok, lv, _html} = live(conn, ~p"/users/register")
    email = unique_user_email()

    log =
      capture_log(fn ->
        {:ok, _lv, html} =
          form(lv, "#registration_form", user: valid_user_attributes(email: email))
          |> render_submit()
          |> follow_redirect(conn, ~p"/users/log-in")

        assert html =~ "the email could not be sent"
      end)

    assert log =~ "[error] Mail to #{email} (Confirmation instructions) could not be sent"
    assert log =~ ":relay_unreachable"
    assert Akrasia.Accounts.get_user_by_email(email)
  end

  test "login link: the same answer as when it was sent", %{conn: conn} do
    user = user_fixture()
    fail_mails()
    {:ok, lv, _html} = live(conn, ~p"/users/log-in")

    log =
      capture_log(fn ->
        {:ok, _lv, html} =
          form(lv, "#login_form_magic", user: %{email: user.email})
          |> render_submit()
          |> follow_redirect(conn, ~p"/users/log-in")

        assert html =~ "If your email is in our system"
      end)

    assert log =~ "[error] Mail to #{user.email} (Log in instructions) could not be sent"
  end

  test "email change: the person is told it wasn't sent", %{conn: conn} do
    conn = log_in_user(conn, user_fixture())
    fail_mails()
    new_email = unique_user_email()
    {:ok, lv, _html} = live(conn, ~p"/users/settings")

    log =
      capture_log(fn ->
        result =
          lv
          |> form("#email_form", %{"user" => %{"email" => new_email}})
          |> render_submit()

        assert result =~ "The email could not be sent"
        refute result =~ "A link to confirm your email"
      end)

    assert log =~ "[error] Mail to #{new_email} (Update email instructions) could not be sent"
  end
end
