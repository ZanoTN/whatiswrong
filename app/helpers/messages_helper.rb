module MessagesHelper
  # CSS classes of the badge for a message level; accepts a Message or a level name
  def level_class(message_or_level)
    level = message_or_level.respond_to?(:level) ? message_or_level.level : message_or_level.to_s
    "badge #{level.in?(%w[error warning]) ? level : "info"}"
  end
end
