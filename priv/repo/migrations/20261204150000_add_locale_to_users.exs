defmodule Akrasia.Repo.Migrations.AddLocaleToUsers do
  @moduledoc """
  The interface language a user chose (#28, #79): "en" or "de". NULL means
  no choice yet; then the "locale" cookie or the browser's Accept-Language
  header decides (AkrasiaWeb.Locale).
  """
  use Ecto.Migration

  def change do
    alter table(:users) do
      add :locale, :string
    end
  end
end
