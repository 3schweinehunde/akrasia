defmodule Akrasia.Repo.Migrations.RemoveUsersInvitationLimit do
  @moduledoc """
  Drops the unused column users.invitation_limit (#41, #15). Its values are
  lost, which the user accepted (#56); a rollback brings back an empty
  column.
  """
  use Ecto.Migration

  def change do
    alter table(:users) do
      remove :invitation_limit, :integer
    end
  end
end
