[
  import_deps: [:backpex, :ecto, :phoenix],
  inputs: [".claude.exs", "*.{ex,exs}", "priv/*/seeds.exs", "{config,lib,test}/**/*.{ex,exs}"],
  subdirectories: ["priv/*/migrations"]
]
