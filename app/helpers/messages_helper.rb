module MessagesHelper
  # Highlighted context with the values of sensitive keys (config.filter_parameters) replaced by
  # [FILTERED]: display only, the database keeps the original
  def highlight_context(context)
    return "" if context.blank?

    # Wrapped so that top-level arrays (of objects) are filtered too
    filtered = context_filter.filter("context" => JSON.parse(context))["context"]
    highlight_code(JSON.pretty_generate(filtered), :json)
  rescue JSON::ParserError
    context
  end

  # CSS classes of the badge for a message level; accepts a Message or a level name
  def level_class(message_or_level)
    level = message_or_level.respond_to?(:level) ? message_or_level.level : message_or_level.to_s
    "badge #{level.in?(%w[error warning]) ? level : "info"}"
  end

  private
    def context_filter
      @context_filter ||= ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)
    end
end
