defmodule Akrasia.Repo.Migrations.DeleteWeighingsWithUser do
  @moduledoc """
  Deleting a user deletes their weighings (#39). Before, the foreign key had
  no ON DELETE, so deleting a user with weighings failed (#6).
  """
  use Ecto.Migration

  def change do
    alter table(:weighings) do
      modify :user_id, references(:users, on_delete: :delete_all),
        from: references(:users, on_delete: :nothing)
    end
  end
end
