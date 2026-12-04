import Config

# Only in tests, remove the complexity from the password hashing algorithm
config :bcrypt_elixir, :log_rounds, 1

# Configure your database
#
# The MIX_TEST_PARTITION environment variable can be used
# to provide built-in test partitioning in CI environment.
# Run `mix help test` for more information.
config :akrasia, Akrasia.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "akrasia_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :akrasia, AkrasiaWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "RiaHoxGAWsdCKEkUm5MJAWlqIjX2Mx11zIlEaFycnktemsE0OjueMO7ui9UvLOHe",
  server: false

# Supervision tree (read by Akrasia.Application, like pan)
config :akrasia, :children, [
  AkrasiaWeb.Telemetry,
  Akrasia.Repo,
  {Phoenix.PubSub, name: Akrasia.PubSub},
  {Akrasia.RateLimit, clean_period: :timer.minutes(1)},
  AkrasiaWeb.Endpoint
]

# Bot filter (#31) and rate limit (#33) would reject the quick, repeated
# sign-ups of the test suite; their own tests set them explicitly.
config :akrasia, :signup_min_seconds, 0
config :akrasia, Akrasia.RateLimit, mail_limit: 1000, login_limit: 1000

# In test we don't send emails
config :akrasia, Akrasia.Mailer, adapter: Swoosh.Adapters.Test

# Disable swoosh api client as it is only required for production adapters
config :swoosh, :api_client, false

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Enable helpful, but potentially expensive runtime checks
config :phoenix_live_view,
  enable_expensive_runtime_checks: true

# Sort query params output of verified routes for robust url comparisons
config :phoenix,
  sort_verified_routes_query_params: true
