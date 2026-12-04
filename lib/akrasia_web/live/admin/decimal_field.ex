defmodule AkrasiaWeb.Admin.DecimalField do
  @config_schema [
    step: [
      doc: "The step attribute of the number input, e.g. \"0.1\".",
      type: :string,
      default: "any"
    ]
  ]

  @moduledoc """
  A Backpex field for decimal columns (weight, height, target, body fat).

  `Backpex.Fields.Number` renders `<input type="number">` without a step, so
  browsers reject decimals such as 80.5. This field adds the `step` option.

  #{NimbleOptions.docs(@config_schema)}
  """
  use Backpex.Field, config_schema: @config_schema

  @impl Backpex.Field
  def render_value(assigns) do
    ~H"""
    <p class={@live_action in [:index, :resource_action] && "truncate"}>
      {HTML.pretty_value(@value)}
    </p>
    """
  end

  @impl Backpex.Field
  def render_form(assigns) do
    ~H"""
    <div>
      <Layout.field_container>
        <:label :if={not @hide_label} align={Backpex.Field.align_label(@field_options, assigns)}>
          <Layout.input_label for={@form[@name]} text={@field_options[:label]} />
        </:label>
        <BackpexForm.input
          type="number"
          step={@field_options[:step]}
          field={@form[@name]}
          translate_error_fun={Backpex.Field.translate_error_fun(@field_options, assigns)}
          help_text={Backpex.Field.help_text(@field_options, assigns)}
          readonly={@readonly}
          aria-labelledby={Map.get(assigns, :aria_labelledby)}
        />
      </Layout.field_container>
    </div>
    """
  end
end
