defmodule AkrasiaWeb.FormatTest do
  @moduledoc "Dates and numbers in the page language (#84)."
  use ExUnit.Case, async: true

  alias AkrasiaWeb.Format

  test "dates" do
    assert Format.date(~D[2026-12-04], "de") == "04.12.2026"
    assert Format.date(~D[2026-12-04], "en") == "2026-12-04"
  end

  test "numbers" do
    assert Format.number(Decimal.new("82.5"), "de") == "82,5"
    assert Format.number(Decimal.new("82.5"), "en") == "82.5"
    assert Format.number(Decimal.new("1E2"), "en") == "100"
    assert Format.number(95, "de") == "95"
    assert Format.number(nil, "de") == nil
  end

  test "without a locale argument, the Gettext locale decides" do
    Gettext.put_locale(AkrasiaWeb.Gettext, "de")
    assert Format.date(~D[2026-12-04]) == "04.12.2026"
    assert Format.number(Decimal.new("82.5")) == "82,5"
  end
end
