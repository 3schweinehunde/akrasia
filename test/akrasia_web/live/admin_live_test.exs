defmodule AkrasiaWeb.AdminLiveTest do
  @moduledoc "The Backpex admin pages for users and weighings (#46, #16)."
  use AkrasiaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Akrasia.AccountsFixtures
  import Akrasia.WeighingsFixtures

  alias Akrasia.Accounts.Scope
  alias Akrasia.Accounts.User
  alias Akrasia.Repo
  alias Akrasia.Weighings.Weighing
  alias AkrasiaWeb.Admin.UserLive
  alias AkrasiaWeb.Admin.WeighingLive
  alias AkrasiaWeb.Router
  alias Backpex.Testing

  @admin_paths ["/admin/users", "/admin/users/new", "/admin/weighings", "/admin/weighings/new"]

  describe "access (#5)" do
    test "guests are sent to the login", %{conn: conn} do
      for path <- @admin_paths do
        assert redirected_to(get(conn, path)) == ~p"/users/log-in"
      end

      assert redirected_to(post(conn, "/admin/backpex_preferences", %{})) == ~p"/users/log-in"
    end

    test "users who are not admins are sent home", %{conn: conn} do
      conn = log_in_user(conn, user_fixture())

      for path <- @admin_paths do
        assert redirected_to(get(conn, path)) == ~p"/"
        assert {:error, {:redirect, %{to: "/"}}} = live(conn, path)
      end

      other = user_fixture()
      assert redirected_to(get(conn, "/admin/users/#{other.id}/edit")) == ~p"/"
      assert redirected_to(post(conn, "/admin/backpex_preferences", %{})) == ~p"/"
    end

    test "a user who lost the admin flag can't mount the pages any more", %{conn: conn} do
      admin = admin_user_fixture()
      conn = log_in_user(conn, admin)
      assert {:ok, _view, _html} = live(conn, ~p"/admin/users")

      admin |> Ecto.Changeset.change(admin: false) |> Repo.update!()
      assert {:error, {:redirect, %{to: "/"}}} = live(conn, ~p"/admin/users")
    end
  end

  describe "users" do
    setup %{conn: conn} do
      admin = admin_user_fixture(%{name: "Ada Admin"})
      %{conn: log_in_user(conn, admin), admin: admin}
    end

    test "lists users and the admin layout", %{conn: conn} do
      user = user_fixture(%{name: "Bert Listed"})

      {:ok, view, html} = live(conn, Testing.path(Router, UserLive, :index))

      assert html =~ "Bert Listed"
      assert html =~ user.email
      assert html =~ "Akrasia Admin"
      assert has_element?(view, ~s|a[href="/users/log-out"][data-method="delete"]|)
    end

    test "creates a user without a password", %{conn: conn} do
      {:ok, view, _html} = live(conn, Testing.path(Router, UserLive, :new))

      Testing.submit_form(view, %{email: "new@example.com", name: "Nina New", height: "172"})

      assert {_path, _flash} = assert_redirect(view)
      user = Repo.get_by!(User, email: "new@example.com")
      assert user.name == "Nina New"
      assert Decimal.equal?(user.height, 172)
      assert user.hashed_password == nil
      refute user.admin
    end

    test "edits a user without changing the email", %{conn: conn} do
      user = user_fixture(%{name: "Old Name"})

      {:ok, view, _html} = live(conn, Testing.path(Router, UserLive, :edit, user))

      Testing.submit_form(view, %{name: "New Name", target: "75.5", admin: "true"})

      assert {_path, _flash} = assert_redirect(view)
      user = Repo.get!(User, user.id)
      assert user.name == "New Name"
      assert Decimal.equal?(user.target, Decimal.new("75.5"))
      assert user.admin
    end

    test "rejects an email that is taken", %{conn: conn, admin: admin} do
      user = user_fixture()

      {:ok, view, _html} = live(conn, Testing.path(Router, UserLive, :edit, user))

      html =
        view
        |> form("#resource-form", change: %{email: admin.email})
        |> render_submit(%{"save-type" => "save"})

      assert html =~ "has already been taken"
      assert Repo.get!(User, user.id).email == user.email
    end

    test "deleting a user deletes their weighings (#39)", %{conn: conn} do
      user = profile_user_fixture()
      weighing = weighing_fixture(Scope.for_user(user))

      {:ok, view, _html} = live(conn, Testing.path(Router, UserLive, :index))

      view
      |> Testing.click_item_action(:delete, user)
      |> Testing.confirm_item_action()

      refute Repo.get(User, user.id)
      refute Repo.get(Weighing, weighing.id)
    end
  end

  describe "weighings" do
    setup %{conn: conn} do
      %{conn: log_in_user(conn, admin_user_fixture())}
    end

    test "lists the weighings of all users", %{conn: conn} do
      anna = profile_user_fixture(%{name: "Anna"})
      bert = profile_user_fixture(%{name: "Bert"})
      weighing_fixture(Scope.for_user(anna), %{weight: "61.3"})
      weighing_fixture(Scope.for_user(bert), %{weight: "88.8"})

      {:ok, _view, html} = live(conn, Testing.path(Router, WeighingLive, :index))

      assert html =~ "61.3"
      assert html =~ "88.8"
    end

    test "creates a weighing for any user, with decimals", %{conn: conn} do
      user = profile_user_fixture()

      {:ok, view, _html} = live(conn, Testing.path(Router, WeighingLive, :new))
      assert has_element?(view, ~s|input[name="change[weight]"][step="0.1"]|)

      Testing.submit_form(view, %{
        user_id: user.id,
        date: "2026-12-01",
        weight: "80.5",
        adipose: "21.4"
      })

      assert {_path, _flash} = assert_redirect(view)
      weighing = Repo.get_by!(Weighing, user_id: user.id)
      assert weighing.date == ~D[2026-12-01]
      assert Decimal.equal?(weighing.weight, Decimal.new("80.5"))
      assert Decimal.equal?(weighing.adipose, Decimal.new("21.4"))
    end

    test "requires a user", %{conn: conn} do
      {:ok, view, _html} = live(conn, Testing.path(Router, WeighingLive, :new))

      html =
        view
        |> form("#resource-form", change: %{date: "2026-12-01", weight: "80"})
        |> render_submit(%{"save-type" => "save"})

      assert html =~ "can&#39;t be blank"
      assert Repo.aggregate(Weighing, :count) == 0
    end
  end
end
