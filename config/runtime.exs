import Config

# config/runtime.exs is executed for all environments, after compilation and
# before the system starts. Secrets and other environment-specific runtime
# values belong here (#9); compile-time configuration does not.

if config_env() == :dev do
  # Reload browser tabs when matching files change.
  config :akrasia, AkrasiaWeb.Endpoint,
    live_reload: [
      web_console_logger: true,
      patterns: [
        ~r"priv/static/(?!uploads/).*\.(js|css|png|jpeg|jpg|gif|svg)$"E,
        ~r"priv/gettext/.*\.po$"E,
        ~r"lib/akrasia_web/router\.ex$"E,
        ~r"lib/akrasia_web/(controllers|live|components)/.*\.(ex|heex)$"E
      ]
    ]
end

if config_env() == :prod do
  # Same environment variables as before the upgrade, so the server setup
  # does not change.
  database_url =
    System.get_env("DATABASE_URL") ||
      raise """
      environment variable DATABASE_URL is missing.
      For example: ecto://USER:PASS@HOST/DATABASE
      """

  config :akrasia, Akrasia.Repo,
    url: database_url,
    pool_size: String.to_integer(System.get_env("POOL_SIZE") || "10")

  secret_key_base =
    System.get_env("SECRET_KEY_BASE") ||
      raise """
      environment variable SECRET_KEY_BASE is missing.
      You can generate one by calling: mix phx.gen.secret
      """

  config :akrasia, AkrasiaWeb.Endpoint, secret_key_base: secret_key_base

  # Mail goes through pan's relay with pan's account (#74), SMTPS on 465;
  # the server has no SMTP server of its own on port 25. The relay must
  # allow the account to send as noreply@akrasia.informatom.com (#75).
  # Certificate verification is off, as in pan (#76).
  mailer_password =
    System.get_env("AKRASIA_MAILER_PASSWORD") ||
      raise "environment variable AKRASIA_MAILER_PASSWORD is missing"

  config :akrasia, Akrasia.Mailer,
    adapter: Swoosh.Adapters.SMTP,
    relay: System.get_env("AKRASIA_MAILER_RELAY", "box.mittenin.at"),
    username: System.get_env("AKRASIA_MAILER_USERNAME", "robot@informatom.com"),
    password: mailer_password,
    ssl: true,
    sockopts: [verify: :verify_none],
    tls: :never,
    auth: :always,
    port: 465,
    retries: 0,
    no_mx_lookups: true
end
