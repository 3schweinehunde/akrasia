defmodule AkrasiaWeb.LocaleTest do
  @moduledoc "Choosing the interface language (#28, #79-#81)."
  use AkrasiaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Akrasia.AccountsFixtures
  import Akrasia.WeighingsFixtures

  alias Akrasia.Accounts
  alias Akrasia.Accounts.Scope
  alias AkrasiaWeb.Locale

  defp run_plug(conn) do
    conn
    |> init_test_session(%{})
    |> Locale.call(Locale.init([]))
  end

  # the toggle button marked as the current language
  defp active_locale(html) do
    [_, locale] =
      Regex.run(~r/data-locale-choice="(\w+)"[^>]*aria-pressed="true"/s, html)

    locale
  end

  describe "the plug" do
    test "defaults to English without cookie or Accept-Language", %{conn: conn} do
      conn = run_plug(conn)

      assert conn.assigns.locale == "en"
      assert get_session(conn, "locale") == "en"
      assert Gettext.get_locale(AkrasiaWeb.Gettext) == "en"
    end

    test "picks the supported language with the highest quality", %{conn: conn} do
      conn =
        conn
        |> put_req_header("accept-language", "fr-FR,fr;q=0.9,de-AT;q=0.8,en;q=0.5")
        |> run_plug()

      assert conn.assigns.locale == "de"
      assert get_session(conn, "locale") == "de"
      assert Gettext.get_locale(AkrasiaWeb.Gettext) == "de"
    end

    test "ignores languages with quality 0 and broken quality values", %{conn: conn} do
      conn =
        conn
        |> put_req_header("accept-language", "de;q=0, en;q=nonsense, it")
        |> run_plug()

      assert conn.assigns.locale == "en"
    end

    test "the cookie wins over Accept-Language", %{conn: conn} do
      conn =
        conn
        |> put_req_header("accept-language", "en")
        |> put_req_cookie("locale", "de")
        |> run_plug()

      assert conn.assigns.locale == "de"
    end

    test "an unsupported cookie value is ignored", %{conn: conn} do
      conn =
        conn
        |> put_req_header("accept-language", "de")
        |> put_req_cookie("locale", "xx")
        |> run_plug()

      assert conn.assigns.locale == "de"
    end

    test "the user's setting wins over cookie and Accept-Language", %{conn: conn} do
      user = user_fixture() |> set_locale("de")

      conn =
        conn
        |> put_req_header("accept-language", "en")
        |> put_req_cookie("locale", "en")
        |> assign(:current_scope, Scope.for_user(user))
        |> run_plug()

      assert conn.assigns.locale == "de"
    end

    test "a user without a setting gets the cookie's language", %{conn: conn} do
      conn =
        conn
        |> put_req_cookie("locale", "de")
        |> assign(:current_scope, Scope.for_user(user_fixture()))
        |> run_plug()

      assert conn.assigns.locale == "de"
    end
  end

  describe "pages" do
    test "the root layout's lang attribute follows the locale", %{conn: conn} do
      html =
        conn
        |> put_req_header("accept-language", "de")
        |> get(~p"/")
        |> html_response(200)

      assert html =~ ~r/<html[^>]* lang="de"/
      assert active_locale(html) == "de"
    end

    test "LiveViews get the locale from the session", %{conn: conn} do
      {:ok, _lv, html} =
        conn
        |> put_req_cookie("locale", "de")
        |> live(~p"/users/log-in")

      assert active_locale(html) == "de"
    end

    test "logged-in pages use the user's setting", %{conn: conn} do
      user = user_fixture() |> set_locale("de")
      {:ok, _lv, html} = conn |> log_in_user(user) |> live(~p"/diagram")

      assert active_locale(html) == "de"
    end

    test "admin pages stay English and show no switcher (#81)", %{conn: conn} do
      admin = admin_user_fixture() |> set_locale("de")
      conn = log_in_user(conn, admin)

      assert get(conn, ~p"/admin/users") |> html_response(200) =~ ~r/<html[^>]* lang="en"/

      {:ok, _lv, html} = live(conn, ~p"/admin/users")
      refute html =~ "data-locale-choice"
    end
  end

  describe "POST /locale" do
    test "sets the cookie for visitors", %{conn: conn} do
      conn = post(conn, ~p"/locale", locale: "de")

      assert response(conn, 204)
      assert %{value: "de", max_age: max_age} = conn.resp_cookies["locale"]
      assert max_age > 0
    end

    test "saves the setting of logged-in users", %{conn: conn} do
      user = user_fixture()
      conn = conn |> log_in_user(user) |> post(~p"/locale", locale: "de")

      assert response(conn, 204)
      assert conn.resp_cookies["locale"].value == "de"
      assert Accounts.get_user!(user.id).locale == "de"
    end

    test "refuses unsupported languages", %{conn: conn} do
      user = user_fixture()
      conn = log_in_user(conn, user)

      assert conn |> post(~p"/locale", locale: "xx") |> response(400)
      assert conn |> post(~p"/locale", %{}) |> response(400)
      assert Accounts.get_user!(user.id).locale == nil
    end
  end

  describe "sign-up" do
    test "saves the page language as the user's setting", %{conn: conn} do
      {:ok, lv, _html} =
        conn
        |> put_req_header("accept-language", "de")
        |> live(~p"/users/register")

      email = unique_user_email()

      lv
      |> form("#registration_form", user: valid_user_attributes(email: email))
      |> render_submit()

      assert Accounts.get_user_by_email(email).locale == "de"
    end
  end

  describe "German (#28 step 2)" do
    setup %{conn: conn} do
      %{conn: put_req_cookie(conn, "locale", "de")}
    end

    test "pages are translated", %{conn: conn} do
      html = conn |> get(~p"/") |> html_response(200)

      assert html =~ "BMI-Monitor"
      assert html =~ "Registrieren"
    end

    test "validation errors are translated, our own ones too", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/register")

      html =
        lv
        |> element("#registration_form")
        |> render_change(user: %{"email" => "with spaces", "name" => ""})

      assert html =~ "muss ein @-Zeichen enthalten"
      assert html =~ "darf nicht leer sein"
    end

    test "dates and numbers in German (#84)", %{conn: conn} do
      user = profile_user_fixture()

      weighing_fixture(Scope.for_user(user), %{
        date: ~D[2026-12-04],
        weight: "82.5",
        adipose: "21.3"
      })

      conn = log_in_user(conn, user)

      {:ok, _lv, html} = live(conn, ~p"/weighings")
      assert html =~ "04.12.2026"
      assert html =~ "82,5"
      assert html =~ "21,3"

      {:ok, _lv, html} = live(conn, ~p"/diagram")
      assert html =~ "04.12.2026: 82,5 kg"
      assert html =~ ~s(data-locale="de")
    end

    test "mails go out in the page language (#82)", %{conn: conn} do
      user = user_fixture()
      {:ok, lv, _html} = live(conn, ~p"/users/log-in")

      lv
      |> form("#login_form_magic", user: %{email: user.email})
      |> render_submit()

      # user_fixture's own confirmation mail (English) comes first
      assert_received {:email, %{subject: "Ihr Anmeldelink", text_body: body}}
      assert body =~ "Sie können sich über diesen Link anmelden"
    end
  end

  defp set_locale(user, locale) do
    {:ok, user} = Accounts.update_user_locale(user, locale)
    user
  end
end
