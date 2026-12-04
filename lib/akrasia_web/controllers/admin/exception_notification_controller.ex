defmodule AkrasiaWeb.Admin.ExceptionNotificationController do
  @moduledoc """
  Raises on purpose, so an admin can check that error mails
  (`Akrasia.ExceptionNotification`, #73) arrive. Like pan's
  `MaintenanceController.exception_notification/2`. The button is in the
  user menu of the admin layout.
  """
  use AkrasiaWeb, :controller

  def create(_conn, _params) do
    raise "Test of the error mail (button in the admin area)"
  end
end
