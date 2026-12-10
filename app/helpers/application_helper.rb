module ApplicationHelper
  # Stroke icons (Tabler style), drawn with the current text color
  ICONS = {
    messages: '<path d="M8 9h8M8 13h6"/><path d="M18 4a3 3 0 0 1 3 3v8a3 3 0 0 1-3 3h-5l-5 3v-3H6a3 3 0 0 1-3-3V7a3 3 0 0 1 3-3z"/>',
    apps: '<rect x="3" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="3" width="7" height="7" rx="1.5"/><rect x="3" y="14" width="7" height="7" rx="1.5"/><rect x="14" y="14" width="7" height="7" rx="1.5"/>',
    settings: '<circle cx="12" cy="12" r="3"/><path d="M12 2v3M12 19v3M4.9 4.9l2.1 2.1M17 17l2.1 2.1M2 12h3M19 12h3M4.9 19.1L7 17M17 7l2.1-2.1"/>',
    terminal: '<path d="M4 4h16v16H4z"/><path d="M8 9l3 3-3 3M13 15h3"/>',
    external: '<path d="M14 4h6v6M20 4l-9 9M18 14v5a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1h5"/>',
    logout: '<path d="M15 12H4M8 8l-4 4 4 4M14 4h5a1 1 0 0 1 1 1v14a1 1 0 0 1-1 1h-5"/>',
    users: '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20a6.5 6.5 0 0 1 13 0"/><path d="M16 4.5a3.5 3.5 0 0 1 0 7M18 14.5a6.5 6.5 0 0 1 3.5 5.5"/>',
    bell: '<path d="M6 16V11a6 6 0 0 1 12 0v5l2 2H4z"/><path d="M10 21h4"/>',
    chevron_up: '<path d="M7 15l5-5 5 5"/>',
    search: '<circle cx="10" cy="10" r="7"/><path d="M21 21l-6-6"/>',
    menu: '<path d="M4 6h16M4 12h16M4 18h16"/>'
  }.freeze

  def icon(name, size: 18)
    tag.svg(ICONS.fetch(name).html_safe, class: "icon", width: size, height: size, viewBox: "0 0 24 24",
            fill: "none", stroke: "currentColor", "stroke-width": 2, "stroke-linecap": "round",
            "stroke-linejoin": "round", "aria-hidden": true)
  end

  def text_direction
    %i[ar ur].include?(I18n.locale) ? "rtl" : "ltr"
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

  # Dates and times are shown only through these helpers, so that they look the same everywhere.
  # Outside the views (services, mailers) call them on ApplicationHelper.
  DATE_FORMAT = "%d %b %Y"
  TIME_FORMAT = "%H:%M:%S"

  def self.format_date(date)
    date ? I18n.l(date, format: DATE_FORMAT) : ""
  end

  def self.format_time(time)
    time&.strftime(TIME_FORMAT).to_s
  end

  def self.format_datetime(datetime)
    datetime ? I18n.l(datetime, format: "#{DATE_FORMAT} #{TIME_FORMAT} (%Z)") : ""
  end

  delegate :format_date, :format_time, :format_datetime, to: ApplicationHelper

  def time_ago(time)
    t("custom.message.time_ago", time: time_ago_in_words(time))
  end

  # Relative time, with the full date and time on hover
  def time_ago_tag(time)
    tag.time(time_ago(time), datetime: time.iso8601, title: format_datetime(time))
  end
end
