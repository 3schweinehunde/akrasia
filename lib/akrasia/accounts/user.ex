defmodule Akrasia.Accounts.User do
  use Ecto.Schema
  import Ecto.Changeset
  # dgettext_noop: our own validation messages are extracted into the errors
  # domain and translated when shown, like Ecto's (#28)
  use Gettext, backend: AkrasiaWeb.Gettext

  schema "users" do
    field :email, :string
    field :password, :string, virtual: true, redact: true
    field :hashed_password, :string, redact: true
    field :confirmed_at, :naive_datetime
    field :authenticated_at, :naive_datetime, virtual: true

    # akrasia profile: name is shown to others in the diagram's comparator
    # list, height (cm) is needed for the BMI, public users can be compared
    # with, target is the user's target weight (kg)
    field :name, :string
    field :height, :decimal
    field :public, :boolean, default: false
    field :target, :decimal
    # set by admins only (Backpex), never cast from user input
    field :admin, :boolean, default: false
    # interface language, "en" or "de"; nil = not chosen yet (#28, #79)
    field :locale, :string

    timestamps()
  end

  @doc """
  A user changeset for registering: email, name and the locale (the page
  language at sign-up, set by the registration page, #79).

  Takes the same options as `email_changeset/3`.
  """
  def registration_changeset(user, attrs, opts \\ []) do
    user
    |> email_changeset(attrs, opts)
    |> cast(attrs, [:name, :locale])
    |> validate_name()
    |> validate_inclusion(:locale, AkrasiaWeb.Locale.locales())
  end

  @doc """
  A user changeset for the interface language chosen in the EN/DE switcher
  (#80).
  """
  def locale_changeset(user, attrs) do
    user
    |> cast(attrs, [:locale])
    |> validate_required([:locale])
    |> validate_inclusion(:locale, AkrasiaWeb.Locale.locales())
  end

  @doc """
  A user changeset for the profile in the settings: name, height, public,
  target. `admin` is deliberately not castable.
  """
  def profile_changeset(user, attrs) do
    user
    |> cast(attrs, [:name, :height, :public, :target])
    |> validate_name()
    |> validate_number(:height, greater_than: 50, less_than: 300)
    |> validate_number(:target, greater_than: 20, less_than: 500)
  end

  @doc """
  The changeset of the admin pages (Backpex, #46) for creating and editing
  users: the profile fields plus email, admin and confirmed_at. No password:
  new users log in by magic link. The third argument is Backpex's metadata.
  """
  def admin_changeset(user, attrs, _metadata \\ []) do
    user
    |> profile_changeset(attrs)
    |> cast(attrs, [:email, :admin, :confirmed_at])
    # admins may save a user without changing the email, so the uniqueness
    # check runs here instead of in validate_email/2
    |> validate_email(validate_unique: false)
    |> unsafe_validate_unique(:email, Akrasia.Repo)
    |> unique_constraint(:email)
  end

  defp validate_name(changeset) do
    changeset
    |> update_change(:name, &(&1 && String.trim(&1)))
    |> validate_required([:name])
    |> validate_length(:name, max: 160)
  end

  @doc """
  A user changeset for registering or changing the email.

  It requires the email to change otherwise an error is added.

  ## Options

    * `:validate_unique` - Set to false if you don't want to validate the
      uniqueness of the email, useful when displaying live validations.
      Defaults to `true`.
  """
  def email_changeset(user, attrs, opts \\ []) do
    user
    |> cast(attrs, [:email])
    |> validate_email(opts)
  end

  defp validate_email(changeset, opts) do
    changeset =
      changeset
      |> validate_required([:email])
      |> validate_format(:email, ~r/^[^@,;\s]+@[^@,;\s]+$/,
        message: dgettext_noop("errors", "must have the @ sign and no spaces")
      )
      |> validate_length(:email, max: 160)

    if Keyword.get(opts, :validate_unique, true) do
      changeset
      |> unsafe_validate_unique(:email, Akrasia.Repo)
      |> unique_constraint(:email)
      |> validate_email_changed()
    else
      changeset
    end
  end

  defp validate_email_changed(changeset) do
    if get_field(changeset, :email) && get_change(changeset, :email) == nil do
      add_error(changeset, :email, dgettext_noop("errors", "did not change"))
    else
      changeset
    end
  end

  @doc """
  A user changeset for changing the password.

  It is important to validate the length of the password, as long passwords may
  be very expensive to hash for certain algorithms.

  ## Options

    * `:hash_password` - Hashes the password so it can be stored securely
      in the database and ensures the password field is cleared to prevent
      leaks in the logs. If password hashing is not needed and clearing the
      password field is not desired (like when using this changeset for
      validations on a LiveView form), this option can be set to `false`.
      Defaults to `true`.
  """
  def password_changeset(user, attrs, opts \\ []) do
    user
    |> cast(attrs, [:password])
    |> validate_confirmation(:password,
      message: dgettext_noop("errors", "does not match password")
    )
    |> validate_password(opts)
  end

  defp validate_password(changeset, opts) do
    changeset
    |> validate_required([:password])
    |> validate_length(:password, min: 12, max: 72)
    # Examples of additional password validation:
    # |> validate_format(:password, ~r/[a-z]/, message: "at least one lower case character")
    # |> validate_format(:password, ~r/[A-Z]/, message: "at least one upper case character")
    # |> validate_format(:password, ~r/[!?@#$%^&*_0-9]/, message: "at least one digit or punctuation character")
    |> maybe_hash_password(opts)
  end

  defp maybe_hash_password(changeset, opts) do
    hash_password? = Keyword.get(opts, :hash_password, true)
    password = get_change(changeset, :password)

    if hash_password? && password && changeset.valid? do
      changeset
      # If using Bcrypt, then further validate it is at most 72 bytes long
      |> validate_length(:password, max: 72, count: :bytes)
      # Hashing could be done with `Ecto.Changeset.prepare_changes/2`, but that
      # would keep the database transaction open longer and hurt performance.
      |> put_change(:hashed_password, Bcrypt.hash_pwd_salt(password))
      |> delete_change(:password)
    else
      changeset
    end
  end

  @doc """
  Confirms the account by setting `confirmed_at`.
  """
  def confirm_changeset(user) do
    now = NaiveDateTime.utc_now(:second)
    change(user, confirmed_at: now)
  end

  @doc """
  Verifies the password.

  If there is no user or the user doesn't have a password, we call
  `Bcrypt.no_user_verify/0` to avoid timing attacks.
  """
  def valid_password?(%Akrasia.Accounts.User{hashed_password: hashed_password}, password)
      when is_binary(hashed_password) and byte_size(password) > 0 do
    Bcrypt.verify_pass(password, hashed_password)
  end

  def valid_password?(_, _) do
    Bcrypt.no_user_verify()
    false
  end
end
