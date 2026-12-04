defmodule AkrasiaWeb.Format do
  @moduledoc """
  Dates and numbers in the current Gettext locale (#84): German shows
  "04.12.2026" and "82,5", English stays with "2026-12-04" and "82.5".
  Form inputs aren't formatted here: the browser shows them in its own
  locale. The chart formats the same way in assets/js/bmi_chart.js.
  """

  def date(%Date{} = date), do: date(date, locale())

  def date(%Date{} = date, "de"), do: Calendar.strftime(date, "%d.%m.%Y")
  def date(%Date{} = date, _locale), do: Date.to_iso8601(date)

  @doc "A decimal or integer for display; nil stays nil (empty cell)."
  def number(value), do: number(value, locale())

  def number(nil, _locale), do: nil
  def number(value, "de"), do: value |> number("en") |> String.replace(".", ",")
  def number(%Decimal{} = value, _locale), do: Decimal.to_string(value, :normal)
  def number(value, _locale) when is_integer(value), do: Integer.to_string(value)

  defp locale, do: Gettext.get_locale(AkrasiaWeb.Gettext)
end
