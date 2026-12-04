defmodule AkrasiaWeb.UserLive.AccountDeletionTest do
  @moduledoc "Deleting one's own account on the settings page (#100)."
  use AkrasiaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Akrasia.AccountsFixtures

  alias Akrasia.Accounts
  alias Akrasia.Accounts.User
  alias Akrasia.Repo

  setup %{conn: conn} do
    user = user_fixture()
    %{conn: log_in_user(conn, user), user: user}
  end

  describe "settings page" do
    test "the button works only once the email is typed in", %{conn: conn, user: user} do
      {:ok, lv, _html} = live(conn, ~p"/users/settings")

      assert has_element?(lv, "#delete_account_form button[disabled]")

      lv
      |> form("#delete_account_form", account: %{email: "wrong@example.com"})
      |> render_change()

      assert has_element?(lv, "#delete_account_form button[disabled]")

      lv |> form("#delete_account_form", account: %{email: user.email}) |> render_change()
      refute has_element?(lv, "#delete_account_form button[disabled]")
    end

    test "a matching email submits the form to the controller", %{conn: conn, user: user} do
      {:ok, lv, _html} = live(conn, ~p"/users/settings")

      form = form(lv, "#delete_account_form", account: %{email: user.email})
      render_submit(form)

      conn = follow_trigger_action(form, conn)
      assert redirected_to(conn) == ~p"/"
      refute Repo.get(User, user.id)
    end

    test "a wrong email doesn't submit", %{conn: conn, user: user} do
      {:ok, lv, _html} = live(conn, ~p"/users/settings")

      lv
      |> form("#delete_account_form", account: %{email: "wrong@example.com"})
      |> render_submit()

      refute lv |> element("#delete_account_form") |> render() =~ ~s(phx-trigger-action="true")
      assert Repo.get(User, user.id)
    end
  end

  describe "POST /users/delete-account" do
    test "deletes the account, logs out and disconnects all sessions", %{conn: conn, user: user} do
      other_session = Accounts.generate_user_session_token(user)
      AkrasiaWeb.Endpoint.subscribe("users_sessions:#{Base.url_encode64(other_session)}")

      conn = post(conn, ~p"/users/delete-account", %{"account" => %{"email" => user.email}})

      assert redirected_to(conn) == ~p"/"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "have been deleted"
      refute get_session(conn, :user_token)
      refute Repo.get(User, user.id)
      assert_receive %Phoenix.Socket.Broadcast{event: "disconnect"}

      # the old session no longer logs in
      conn = conn |> recycle() |> get(~p"/diagram")
      assert redirected_to(conn) == ~p"/users/log-in"
    end

    test "a wrong email deletes nothing", %{conn: conn, user: user} do
      conn = post(conn, ~p"/users/delete-account", %{"account" => %{"email" => "x@example.com"}})

      assert redirected_to(conn) == ~p"/users/settings"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "doesn't match"
      assert Repo.get(User, user.id)
    end

    # the page opens within 10 minutes of the login, its actions work for 20
    # (Accounts.sudo_mode?/2, as for the password change)
    test "without sudo mode it deletes nothing", %{user: user} do
      conn =
        build_conn()
        |> log_in_user(user,
          token_authenticated_at: NaiveDateTime.add(NaiveDateTime.utc_now(:second), -21, :minute)
        )
        |> post(~p"/users/delete-account", %{"account" => %{"email" => user.email}})

      assert redirected_to(conn) == ~p"/users/settings"
      assert Repo.get(User, user.id)
    end

    test "guests are sent to the login" do
      conn = post(build_conn(), ~p"/users/delete-account", %{"account" => %{"email" => "x"}})
      assert redirected_to(conn) == ~p"/users/log-in"
    end
  end
end
