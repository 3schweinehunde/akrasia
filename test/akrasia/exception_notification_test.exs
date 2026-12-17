defmodule Akrasia.ExceptionNotificationTest do
  use ExUnit.Case, async: true

  alias Akrasia.ExceptionNotification

  setup do
    {:ok, config} = ExceptionNotification.adding_handler(%{level: :error})
    %{config: config}
  end

  defp event(message, meta \\ %{}) do
    %{
      level: :error,
      msg: {:string, message},
      meta: Map.merge(%{time: :logger.timestamp(), gl: Process.group_leader()}, meta)
    }
  end

  # the mail is sent from a Task, Swoosh's test adapter reports to its caller
  test "an error is mailed", %{config: config} do
    assert :ok = ExceptionNotification.log(event("Something broke"), config)

    assert_receive {:email, %Swoosh.Email{} = email}, 1000
    assert email.subject =~ ~r/^Akrasia - .+ - Error Notification$/
    assert email.to == [{"", "noreply@akrasia.informatom.com"}]
    assert email.from == {"Akrasia", "noreply@akrasia.informatom.com"}
    assert email.text_body =~ "[error] Something broke"
  end

  test "errors from sending a mail are not mailed again", %{config: config} do
    # what deliver/1 marks the mail process with
    Process.put(:akrasia_exception_notification_sending, true)
    ExceptionNotification.log(event("relay said no"), config)
    refute_receive {:email, _}, 200
  end

  test "malformed requests rejected by Bandit are not mailed (#118)", %{config: config} do
    meta = %{domain: [:elixir, :bandit], mfa: {Bandit.Logger, :maybe_log_protocol_error, 4}}
    message = "** (Bandit.HTTPError) Unable to obtain host and port: No host header"
    ExceptionNotification.log(event(message, meta), config)
    refute_receive {:email, _}, 200
  end

  test "other errors logged by Bandit are mailed", %{config: config} do
    meta = %{domain: [:elixir, :bandit], mfa: {Bandit.Pipeline, :handle_error, 7}}
    ExceptionNotification.log(event("** (RuntimeError) boom", meta), config)
    assert_receive {:email, %Swoosh.Email{}}, 1000
  end

  test "a broken event doesn't raise, :logger would drop the handler", %{config: config} do
    assert :ok = ExceptionNotification.log(%{meta: %{}, msg: :nonsense}, config)
  end
end
