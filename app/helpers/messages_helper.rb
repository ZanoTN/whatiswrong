module MessagesHelper
  # Backtraces often arrive as a JSON array of frames: show one frame per line
  def format_backtrace(backtrace)
    return "" if backtrace.blank?

    parsed = JSON.parse(backtrace)
    parsed.is_a?(Array) ? parsed.join("\n") : JSON.pretty_generate(parsed)
  rescue JSON::ParserError
    backtrace
  end

  # CSS classes of the badge for a message level; accepts a Message or a level name
  def level_class(message_or_level)
    level = message_or_level.respond_to?(:level) ? message_or_level.level : message_or_level.to_s
    "badge #{level.in?(%w[error warning]) ? level : "info"}"
  end
end
