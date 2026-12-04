defmodule AkrasiaWeb.Admin.UserLive do
  @moduledoc """
  Admin page for users (#46): list, search, sort, create, edit, delete.

  Admins can't set passwords; a user created here logs in by magic link.
  Deleting a user also deletes their weighings and tokens (foreign keys with
  ON DELETE CASCADE, #39).
  """
  alias Akrasia.Accounts.User
  alias AkrasiaWeb.Admin.DecimalField

  use Backpex.LiveResource,
    adapter_config: [
      schema: User,
      repo: Akrasia.Repo,
      update_changeset: &User.admin_changeset/3,
      create_changeset: &User.admin_changeset/3
    ],
    init_order: %{by: :name, direction: :asc}

  @impl Backpex.LiveResource
  def layout(_assigns), do: {AkrasiaWeb.Layouts, :admin}

  @impl Backpex.LiveResource
  def singular_name, do: "User"

  @impl Backpex.LiveResource
  def plural_name, do: "Users"

  @impl Backpex.LiveResource
  def fields do
    [
      name: %{module: Backpex.Fields.Text, label: "Name", searchable: true},
      email: %{module: Backpex.Fields.Email, label: "Email", searchable: true},
      height: %{module: DecimalField, label: "Height (cm)", step: "1"},
      target: %{module: DecimalField, label: "Target (kg)", step: "0.1"},
      public: %{module: Backpex.Fields.Boolean, label: "Public"},
      admin: %{module: Backpex.Fields.Boolean, label: "Admin"},
      confirmed_at: %{module: Backpex.Fields.DateTime, label: "Confirmed at"},
      inserted_at: %{
        module: Backpex.Fields.DateTime,
        label: "Signed up",
        only: [:index, :show]
      }
    ]
  end
end
