import Config

# Prod runs like pan: a release (`bin/akrasia start`) from a systemd unit,
# behind nginx (TLS there), with a pid file. Akrasia.Repo, the endpoint's
# secret_key_base and the mailer password are env-var driven, see
# config/runtime.exs.

config :akrasia, AkrasiaWeb.Endpoint,
  # IPv6 any address (dual stack), as before with Cowboy's :inet6
  http: [ip: {0, 0, 0, 0, 0, 0, 0, 0}, port: 9999],
  url: [scheme: "https", host: "akrasia.informatom.com", port: 443],
  cache_static_manifest: "priv/static/cache_manifest.json",
  server: true,
  root: ".",
  check_origin: ["https://akrasia.informatom.com"],
  version: Mix.Project.config()[:version]

# Enforce the Content-Security-Policy (AkrasiaWeb.ContentSecurityPolicy, #70);
# dev and test only report violations. Revert: remove this line.
config :akrasia, :csp_enforce, true

# Supervision tree (read by Akrasia.Application, like pan)
config :akrasia, :children, [
  AkrasiaWeb.Telemetry,
  Akrasia.Repo,
  {Phoenix.PubSub, name: Akrasia.PubSub},
  {Akrasia.RateLimit, clean_period: :timer.minutes(1)},
  AkrasiaWeb.Endpoint,
  {PidFile.Worker, file: "akrasia.pid"}
]

# Akrasia.Mailer (SMTP relay with login) is configured in config/runtime.exs

# The SMTP adapter needs no API client
config :swoosh, :api_client, false

# Disable Swoosh Local Memory Storage
config :swoosh, local: false

# Errors are mailed to the admin (Akrasia.ExceptionNotification, #73, added
# in Akrasia.Application)
config :akrasia, :logger, [
  {:handler, :exception_notification, Akrasia.ExceptionNotification, %{level: :error}}
]

# Do not print debug messages in production
config :logger, level: :info
