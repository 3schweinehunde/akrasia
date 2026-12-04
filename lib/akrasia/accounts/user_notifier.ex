defmodule Akrasia.Accounts.UserNotifier do
  import Swoosh.Email
  use Gettext, backend: AkrasiaWeb.Gettext

  alias Akrasia.Accounts.User
  alias Akrasia.Mailer

  require Logger

  # Delivers the email using the application mailer. A failure is logged as
  # an error, so it arrives as an error mail (Akrasia.ExceptionNotification,
  # #73); the callers decide what the person sees.
  defp deliver(recipient, subject, body) do
    email =
      new()
      |> to(recipient)
      |> from({"Akrasia", "noreply@akrasia.informatom.com"})
      |> subject(subject)
      |> text_body(body)

    case Mailer.deliver(email) do
      {:ok, _metadata} ->
        {:ok, email}

      {:error, reason} = error ->
        Logger.error("Mail to #{recipient} (#{subject}) could not be sent: #{inspect(reason)}")
        error
    end
  end

  @doc """
  Deliver instructions to update a user email.
  """
  def deliver_update_email_instructions(user, url) do
    deliver(
      user.email,
      gettext("Update email instructions"),
      gettext(
        """
        Hi %{email},

        You can change your email by visiting the URL below:

        %{url}

        If you didn't request this change, please ignore this.
        """,
        email: user.email,
        url: url
      )
    )
  end

  @doc """
  Deliver instructions to log in with a magic link.
  """
  def deliver_login_instructions(user, url) do
    case user do
      %User{confirmed_at: nil} -> deliver_confirmation_instructions(user, url)
      _ -> deliver_magic_link_instructions(user, url)
    end
  end

  defp deliver_magic_link_instructions(user, url) do
    deliver(
      user.email,
      gettext("Log in instructions"),
      gettext(
        """
        Hi %{email},

        You can log into your account by visiting the URL below:

        %{url}

        If you didn't request this email, please ignore this.
        """,
        email: user.email,
        url: url
      )
    )
  end

  defp deliver_confirmation_instructions(user, url) do
    deliver(
      user.email,
      gettext("Confirmation instructions"),
      gettext(
        """
        Hi %{email},

        You can confirm your account by visiting the URL below:

        %{url}

        If you didn't create an account with us, please ignore this.
        """,
        email: user.email,
        url: url
      )
    )
  end
end
