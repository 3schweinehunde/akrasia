defmodule Akrasia.Repo.Migrations.AddWeighingsUserIdIndex do
  @moduledoc """
  Re-adds the index on weighings.user_id (#40), dropped in 2021 by
  RemoveIndex (#7). Every user page filters weighings by user_id.
  """
  use Ecto.Migration

  def change do
    create index(:weighings, [:user_id])
  end
end
