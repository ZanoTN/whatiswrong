module ApplicationHelper
  # Stroke icons (Tabler style), drawn with the current text color
  ICONS = {
    messages: '<path d="M8 9h8M8 13h6"/><path d="M18 4a3 3 0 0 1 3 3v8a3 3 0 0 1-3 3h-5l-5 3v-3H6a3 3 0 0 1-3-3V7a3 3 0 0 1 3-3z"/>',
    apps: '<rect x="3" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="3" width="7" height="7" rx="1.5"/><rect x="3" y="14" width="7" height="7" rx="1.5"/><rect x="14" y="14" width="7" height="7" rx="1.5"/>',
    settings: '<circle cx="12" cy="12" r="3"/><path d="M12 2v3M12 19v3M4.9 4.9l2.1 2.1M17 17l2.1 2.1M2 12h3M19 12h3M4.9 19.1L7 17M17 7l2.1-2.1"/>',
    terminal: '<path d="M4 4h16v16H4z"/><path d="M8 9l3 3-3 3M13 15h3"/>',
    external: '<path d="M14 4h6v6M20 4l-9 9M18 14v5a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1h5"/>',
    logout: '<path d="M15 12H4M8 8l-4 4 4 4M14 4h5a1 1 0 0 1 1 1v14a1 1 0 0 1-1 1h-5"/>',
    bell: '<path d="M6 16V11a6 6 0 0 1 12 0v5l2 2H4z"/><path d="M10 21h4"/>',
    chevron_up: '<path d="M7 15l5-5 5 5"/>',
    search: '<circle cx="10" cy="10" r="7"/><path d="M21 21l-6-6"/>'
  }.freeze

  def icon(name, size: 18)
    tag.svg(ICONS.fetch(name).html_safe, class: "icon", width: size, height: size, viewBox: "0 0 24 24",
            fill: "none", stroke: "currentColor", "stroke-width": 2, "stroke-linecap": "round",
            "stroke-linejoin": "round", "aria-hidden": true)
  end

  def current_controller_in_url?(controller_name)
    request.path.include?(controller_name)
  end

  def self.is_demo_version?
    ENV["DEMO_VERSION"] == "true"
  end

  def is_demo_version?
    ApplicationHelper.is_demo_version?
  end

  def format_datetime(datetime)
    ApplicationHelper.format_datetime(datetime)
  end

  def format_date(date)
    ApplicationHelper.format_date(date)
  end

  def format_json(string)
    ApplicationHelper.format_json(string)
  end

  def self.format_datetime(datetime)
    if datetime.nil?
      return ""
    end

    datetime.strftime("%d-%m-%Y %H:%M:%S (%Z)")
  end

  def self.format_date(date)
    if date.nil?
      return ""
    end

    date.strftime("%d %m %Y")
  end

  # Pretty-prints a JSON string; any other text is returned unchanged
  def self.format_json(string)
    return "" if string.blank?

    JSON.pretty_generate(JSON.parse(string), indent: "  ")
  rescue JSON::ParserError
    string
  end
end
