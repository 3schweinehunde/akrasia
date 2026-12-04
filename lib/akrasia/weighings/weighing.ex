defmodule Akrasia.Weighings.Weighing do
  @moduledoc """
  One weighing of a user: date and weight (kg), optionally abdominal girth
  (cm) and body fat (adipose, %).

  `changeset/2` never casts `user_id`; `Akrasia.Weighings` sets it from the
  caller's scope. Only `admin_changeset/3` (admin pages) casts it.
  """
  use Ecto.Schema
  import Ecto.Changeset

  schema "weighings" do
    field :date, :date
    field :weight, :decimal
    field :abdominal_girth, :integer
    field :adipose, :decimal

    belongs_to :user, Akrasia.Accounts.User

    timestamps()
  end

  @doc false
  def changeset(weighing, attrs) do
    weighing
    |> cast(attrs, [:date, :weight, :abdominal_girth, :adipose])
    |> validate_required([:date, :weight])
    |> validate_number(:weight, greater_than: 0, less_than: 500)
    |> validate_number(:abdominal_girth, greater_than: 0, less_than: 500)
    |> validate_number(:adipose, greater_than_or_equal_to: 0, less_than: 100)
  end

  @doc """
  The changeset of the admin pages (Backpex, #46): like `changeset/2`, but
  admins choose the user. The third argument is Backpex's metadata.
  """
  def admin_changeset(weighing, attrs, _metadata \\ []) do
    weighing
    |> changeset(attrs)
    |> cast(attrs, [:user_id])
    |> validate_required([:user_id])
    |> assoc_constraint(:user)
  end
end
