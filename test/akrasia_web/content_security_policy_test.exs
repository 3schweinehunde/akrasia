defmodule AkrasiaWeb.ContentSecurityPolicyTest do
  @moduledoc "The Content-Security-Policy of browser pages (#70)."
  # not async: one test sets the global :csp_enforce
  use AkrasiaWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias AkrasiaWeb.ContentSecurityPolicy

  test "pages get a report-only policy with the request's nonce", %{conn: conn} do
    conn = get(conn, ~p"/")
    nonce = conn.assigns.csp_nonce

    [policy] = get_resp_header(conn, "content-security-policy-report-only")
    assert policy =~ "script-src 'self' 'nonce-#{nonce}';"
    refute policy =~ "unsafe-eval"
    assert policy =~ "object-src 'none'"
  end

  test "the theme script in the root layout carries the nonce", %{conn: conn} do
    conn = get(conn, ~p"/users/log-in")

    assert html_response(conn, 200) =~ ~s|<script nonce="#{conn.assigns.csp_nonce}">|
  end

  test "LiveViews render the nonce too", %{conn: conn} do
    conn = log_in_user(conn, Akrasia.AccountsFixtures.user_fixture())
    conn = get(conn, ~p"/diagram")

    assert html_response(conn, 200) =~ ~s|<script nonce="#{conn.assigns.csp_nonce}">|
    assert {:ok, _view, _html} = live(conn)
  end

  test "every request gets a new nonce" do
    first = get(build_conn(), ~p"/").assigns.csp_nonce
    second = get(build_conn(), ~p"/").assigns.csp_nonce

    assert first != second
  end

  test "is enforced when :csp_enforce is set" do
    Application.put_env(:akrasia, :csp_enforce, true)
    on_exit(fn -> Application.delete_env(:akrasia, :csp_enforce) end)

    conn = ContentSecurityPolicy.call(build_conn(), [])

    assert [_policy] = get_resp_header(conn, "content-security-policy")
    assert get_resp_header(conn, "content-security-policy-report-only") == []
  end
end
