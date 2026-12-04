defmodule AkrasiaWeb.Admin.WeighingLive do
  @moduledoc """
  Admin page for the weighings of all users (#46): list, search, sort,
  create, edit, delete.
  """
  alias Akrasia.Weighings.Weighing
  alias AkrasiaWeb.Admin.DecimalField

  use Backpex.LiveResource,
    adapter_config: [
      schema: Weighing,
      repo: Akrasia.Repo,
      update_changeset: &Weighing.admin_changeset/3,
      create_changeset: &Weighing.admin_changeset/3
    ],
    init_order: %{by: :date, direction: :desc}

  @impl Backpex.LiveResource
  def layout(_assigns), do: {AkrasiaWeb.Layouts, :admin}

  @impl Backpex.LiveResource
  def singular_name, do: "Weighing"

  @impl Backpex.LiveResource
  def plural_name, do: "Weighings"

  @impl Backpex.LiveResource
  def fields do
    [
      user: %{
        module: Backpex.Fields.BelongsTo,
        label: "User",
        # names need not be unique, so the form's select shows the email
        display_field: :name,
        display_field_form: :email,
        live_resource: AkrasiaWeb.Admin.UserLive,
        # without a prompt the browser preselects the first user
        prompt: "Choose a user",
        searchable: true
      },
      date: %{module: Backpex.Fields.Date, label: "Date"},
      weight: %{module: DecimalField, label: "Weight (kg)", step: "0.1"},
      abdominal_girth: %{module: Backpex.Fields.Number, label: "Abdominal girth (cm)"},
      adipose: %{module: DecimalField, label: "Body fat (%)", step: "0.1"}
    ]
  end
end
