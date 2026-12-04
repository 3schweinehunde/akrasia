defmodule AkrasiaWeb.UserLive.Settings do
  use AkrasiaWeb, :live_view

  on_mount {AkrasiaWeb.UserAuth, :require_sudo_mode}

  alias Akrasia.Accounts

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <div class="text-center">
        <.header>
          {gettext("Account Settings")}
          <:subtitle>{gettext("Manage your account email address and password settings")}</:subtitle>
        </.header>
      </div>

      <.form for={@email_form} id="email_form" phx-submit="update_email" phx-change="validate_email">
        <.input
          field={@email_form[:email]}
          type="email"
          label={gettext("Email")}
          autocomplete="username"
          spellcheck="false"
          required
        />
        <.button variant="primary" phx-disable-with={gettext("Changing...")}>{gettext("Change Email")}</.button>
      </.form>

      <div class="divider" />

      <.form
        for={@password_form}
        id="password_form"
        action={~p"/users/update-password"}
        method="post"
        phx-change="validate_password"
        phx-submit="update_password"
        phx-trigger-action={@trigger_submit}
      >
        <input
          name={@password_form[:email].name}
          type="hidden"
          id="hidden_user_email"
          spellcheck="false"
          value={@current_email}
        />
        <.input
          field={@password_form[:password]}
          type="password"
          label={gettext("New password")}
          autocomplete="new-password"
          spellcheck="false"
          required
        />
        <.input
          field={@password_form[:password_confirmation]}
          type="password"
          label={gettext("Confirm new password")}
          autocomplete="new-password"
          spellcheck="false"
        />
        <.button variant="primary" phx-disable-with={gettext("Saving...")}>
          {gettext("Save Password")}
        </.button>
      </.form>

      <div class="divider" />

      <%!-- #100: the button works only once the email is typed in, then the
           form is submitted to UserSessionController.delete_account --%>
      <.form
        for={@delete_form}
        id="delete_account_form"
        action={~p"/users/delete-account"}
        method="post"
        phx-change="validate_delete"
        phx-submit="delete_account"
        phx-trigger-action={@trigger_delete}
      >
        <h2 class="text-lg font-semibold">{gettext("Delete account")}</h2>
        <p class="mb-2 text-sm">
          {gettext(
            "This deletes your account and all your weighings. It cannot be undone. To confirm, enter your email address."
          )}
        </p>
        <.input
          field={@delete_form[:email]}
          type="email"
          label={gettext("Email")}
          autocomplete="off"
          spellcheck="false"
        />
        <.button
          class="btn btn-error"
          disabled={!@delete_confirmed?}
          phx-disable-with={gettext("Deleting...")}
        >
          <.icon name="hero-trash" class="size-5" /> {gettext("Delete account")}
        </.button>
      </.form>
    </Layouts.app>
    """
  end

  @impl true
  def mount(%{"token" => token}, _session, socket) do
    socket =
      case Accounts.update_user_email(socket.assigns.current_scope.user, token) do
        {:ok, _user} ->
          put_flash(socket, :info, gettext("Email changed successfully."))

        {:error, _} ->
          put_flash(socket, :error, gettext("Email change link is invalid or it has expired."))
      end

    {:ok, push_navigate(socket, to: ~p"/users/settings")}
  end

  def mount(_params, _session, socket) do
    user = socket.assigns.current_scope.user
    email_changeset = Accounts.change_user_email(user, %{}, validate_unique: false)
    password_changeset = Accounts.change_user_password(user, %{}, hash_password: false)

    socket =
      socket
      |> assign(:current_email, user.email)
      |> assign(:email_form, to_form(email_changeset))
      |> assign(:password_form, to_form(password_changeset))
      |> assign(:trigger_submit, false)
      |> assign(:delete_form, to_form(%{"email" => ""}, as: "account"))
      |> assign(:delete_confirmed?, false)
      |> assign(:trigger_delete, false)

    {:ok, socket}
  end

  @impl true
  def handle_event("validate_email", params, socket) do
    %{"user" => user_params} = params

    email_form =
      socket.assigns.current_scope.user
      |> Accounts.change_user_email(user_params, validate_unique: false)
      |> Map.put(:action, :validate)
      |> to_form()

    {:noreply, assign(socket, email_form: email_form)}
  end

  def handle_event("update_email", params, socket) do
    %{"user" => user_params} = params
    user = socket.assigns.current_scope.user
    true = Accounts.sudo_mode?(user)

    case Accounts.change_user_email(user, user_params) do
      %{valid?: true} = changeset ->
        case Accounts.deliver_user_update_email_instructions(
               Ecto.Changeset.apply_action!(changeset, :insert),
               user.email,
               &url(~p"/users/settings/confirm-email/#{&1}")
             ) do
          {:ok, _email} ->
            info =
              gettext("A link to confirm your email change has been sent to the new address.")

            {:noreply, socket |> put_flash(:info, info)}

          # logged by UserNotifier (#73)
          {:error, _reason} ->
            error = gettext("The email could not be sent. Please try again later.")
            {:noreply, socket |> put_flash(:error, error)}
        end

      changeset ->
        {:noreply, assign(socket, :email_form, to_form(changeset, action: :insert))}
    end
  end

  def handle_event("validate_password", params, socket) do
    %{"user" => user_params} = params

    password_form =
      socket.assigns.current_scope.user
      |> Accounts.change_user_password(user_params, hash_password: false)
      |> Map.put(:action, :validate)
      |> to_form()

    {:noreply, assign(socket, password_form: password_form)}
  end

  def handle_event("validate_delete", %{"account" => params}, socket) do
    confirmed? =
      Accounts.account_deletion_confirmed?(socket.assigns.current_scope.user, params["email"])

    {:noreply,
     assign(socket, delete_form: to_form(params, as: "account"), delete_confirmed?: confirmed?)}
  end

  def handle_event("delete_account", %{"account" => params}, socket) do
    user = socket.assigns.current_scope.user
    true = Accounts.sudo_mode?(user)

    if Accounts.account_deletion_confirmed?(user, params["email"]) do
      {:noreply,
       assign(socket, delete_form: to_form(params, as: "account"), trigger_delete: true)}
    else
      {:noreply,
       assign(socket, delete_form: to_form(params, as: "account"), delete_confirmed?: false)}
    end
  end

  def handle_event("update_password", params, socket) do
    %{"user" => user_params} = params
    user = socket.assigns.current_scope.user
    true = Accounts.sudo_mode?(user)

    case Accounts.change_user_password(user, user_params) do
      %{valid?: true} = changeset ->
        {:noreply, assign(socket, trigger_submit: true, password_form: to_form(changeset))}

      changeset ->
        {:noreply, assign(socket, password_form: to_form(changeset, action: :insert))}
    end
  end
end
