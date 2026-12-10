# Demo data (DEMO_VERSION=true): wipes the database and fills it with applications, messages,
# notifications and their delivery history, as the application would have produced them.
class DemoService
  USERNAME = "demo_user"
  PASSWORD = "demo_password"

  APP_NAMES = [
    "Billing API", "Customer Portal", "Mobile Backend", "Inventory Service",
    "Payments Worker", "Admin Dashboard", "Reports Exporter", "Search Indexer"
  ].freeze

  ERROR_MESSAGES = [
    "NoMethodError: undefined method `each' for nil:NilClass",
    "ArgumentError: wrong number of arguments (given 2, expected 1)",
    "ActiveRecord::RecordNotFound: Couldn't find User with 'id'=42",
    "ActiveRecord::RecordInvalid: Validation failed: Email has already been taken",
    "ActiveRecord::StatementInvalid: PG::UndefinedTable: ERROR: relation \"widgets\" does not exist",
    "ActionView::Template::Error: undefined method `title' for nil:NilClass",
    "ActionController::RoutingError: No route matches [GET] \"/api/v1/unknown\"",
    "ActionDispatch::Http::Parameters::ParseError: unexpected token at '{bad json'",
    "Redis::CannotConnectError: Error connecting to Redis on localhost:6379 (ECONNREFUSED)",
    "Net::ReadTimeout: Net::ReadTimeout with #<TCPSocket:(closed)>"
  ].freeze

  WARNING_MESSAGES = [
    "Slow query: SELECT \"orders\".* FROM \"orders\" took 2.4s",
    "Payment provider responded in 8.1s (threshold 5s)",
    "Retrying job ExportReportJob (attempt 3 of 5)",
    "Disk usage at 85% on /var/lib/data",
    "Deprecated API version v1 called by client mobile-ios/3.2.0",
    "Cache miss rate above 40% in the last 10 minutes"
  ].freeze

  INFO_MESSAGES = [
    "Deploy completed: version 2.14.0",
    "Nightly import finished: 12,480 records",
    "User password reset requested",
    "Scheduled maintenance started",
    "Search index rebuilt in 42s",
    "New customer signed up from the landing page"
  ].freeze

  DELIVERY_ERRORS = {
    "telegram" => [
      "Failed to send Telegram notification: 429 - {\"ok\":false,\"error_code\":429,\"description\":\"Too Many Requests: retry after 35\"}",
      "Failed to open TCP connection to api.telegram.org:443 (execution expired)"
    ],
    "discord" => [
      "Failed to send Discord notification: 404 - {\"message\": \"Unknown Webhook\", \"code\": 10015}"
    ],
    "slack" => [
      "Failed to send Slack notification: 404 - no_service"
    ],
    "webhook" => [
      "Failed to send Webhook notification: 503 - Service Unavailable"
    ],
    "email" => [
      "Net::OpenTimeout: execution expired",
      "Net::SMTPAuthenticationError: 535 5.7.8 Authentication credentials invalid"
    ]
  }.freeze

  def self.run
    puts "Starting demo data generation..."
    clean_all_database
    generate_demo_data
    puts "Demo data generation complete."
  end

  private

  def self.clean_all_database
    puts "Cleaning database..."

    NotificationDelivery.delete_all
    NotificationWindow.delete_all
    AppNotification.delete_all
    MessageRead.delete_all
    Message.delete_all
    Notification.delete_all
    App.delete_all
    # delete_all: destroy would keep the last administrator
    Session.delete_all
    User.delete_all
    Setting.delete_all

    puts "Database cleaned."
  end

  def self.generate_demo_data
    Setting.generate_default
    user = User.create!(username: USERNAME, password: PASSWORD, admin: true)
    App.system_app

    apps = APP_NAMES.map { |name| App.create!(name: name) }
    generate_notifications(apps)
    apps.each { |app| generate_messages(app, user) }
    simulate_notifications
  end

  # One notification per service, plus an inactive one
  def self.generate_notifications(apps)
    Notification.create!(
      name: "Ops Telegram", service: "telegram", all_apps: true,
      chat_id: "-1001234567890", bot_token: "123456:demo-token"
    )
    Notification.create!(
      name: "Dev Discord", service: "discord", level_warning: true,
      webhook_url: "https://discord.example.com/api/webhooks/demo", apps: apps.first(3)
    )
    Notification.create!(
      name: "Team Email", service: "email",
      smtp_host: "smtp.example.com", smtp_port: "587", smtp_security: "starttls",
      email_from: "whatiswrong@example.com", email_to: "dev@example.com, ops@example.com", apps: apps.last(2)
    )
    Notification.create!(
      name: "Support Slack", service: "slack",
      webhook_url: "https://slack.example.com/services/demo", apps: apps.first(2)
    )
    Notification.create!(
      name: "Automation Webhook", service: "webhook",
      webhook_url: "https://hooks.example.com/demo", apps: apps.last(1)
    )
    Notification.create!(
      name: "Old Telegram", service: "telegram", active: false, all_apps: true,
      chat_id: "-1009876543210", bot_token: "654321:demo-token"
    )
  end

  # Scattered messages over the last 30 days, plus bursts of the same error repeated within minutes
  def self.generate_messages(app, user)
    reads = []

    rand(70..110).times do
      level = %w[info warning error error error].sample
      create_message(app, level, random_message(level), Faker::Time.between(from: 30.days.ago, to: Time.current), user, reads)
    end

    rand(2..4).times do
      text = ERROR_MESSAGES.sample
      time = Faker::Time.between(from: 30.days.ago, to: 1.hour.ago)
      rand(3..14).times do
        create_message(app, "error", text, time, user, reads)
        time += rand(30..240).seconds
      end
    end

    MessageRead.insert_all(reads) if reads.any?

    app.update_columns(last_used_at: app.messages.maximum(:created_at))
  end

  # Old messages are mostly read by the user: the reads are collected in reads
  def self.create_message(app, level, text, time, user, reads)
    message = Message.create!(
      app: app, level: level, message: text,
      context: random_context, backtrace: (random_backtrace if level == "error"),
      occurred_at: time, created_at: time, updated_at: time,
      skip_notifications: true
    )

    if time < 2.days.ago && rand < 0.85
      read_at = time + rand(1..600).minutes
      reads << { user_id: user.id, message_id: message.id, created_at: read_at, updated_at: read_at }
    end
  end

  # Does what SendNotificationsJob and SendRepeatedNotificationsJob would have done when the messages
  # arrived: records the deliveries (with some failures)
  def self.simulate_notifications
    targets = Hash.new { |hash, app_id| hash[app_id] = Notification.active.for_app(App.find(app_id)).to_a }

    Message.order(:created_at, :id).group_by(&:fingerprint).each_value do |messages|
      targets[messages.first.app_id].select { |notification| notification.level_enabled?(messages.first.level) }.each do |notification|
        notification_windows(messages).each do |first, repeats|
          create_delivery(notification, first, 0, first.created_at + rand(1..5).seconds)
          next if repeats.empty?

          summary_at = first.created_at + Rails.configuration.x.notification_window
          if summary_at <= Time.current
            create_delivery(notification, repeats.last, repeats.size, summary_at + rand(1..5).seconds)
          else
            # Window still open: the summary is sent when it ends
            window = notification.windows.create!(message: first, ends_at: summary_at)
            SendRepeatedNotificationsJob.set(wait_until: summary_at).perform_later(window.id)
          end
        end
      end
    end
  end

  # [first message, repetitions] of each window, for messages of the same error in chronological order
  def self.notification_windows(messages)
    messages.each_with_object([]) do |message, windows|
      if windows.any? && message.created_at < windows.last[0].created_at + Rails.configuration.x.notification_window
        windows.last[1] << message
      else
        windows << [ message, [] ]
      end
    end
  end

  # The Discord webhook has been broken for the last two days; elsewhere a few random failures
  def self.create_delivery(notification, message, repeat_count, time)
    failed = (notification.discord? && time > 2.days.ago) || rand < 0.04

    notification.deliveries.create!(
      message: message, notification_name: notification.name, service: notification.service,
      repeat_count: repeat_count, status: (failed ? :failed : :sent),
      error: (DELIVERY_ERRORS[notification.service].sample if failed),
      created_at: time, updated_at: time
    )
  end

  def self.random_message(level)
    case level
    when "error" then ERROR_MESSAGES.sample
    when "warning" then WARNING_MESSAGES.sample
    else INFO_MESSAGES.sample
    end
  end

  def self.random_context
    JSON.generate({
      user_id: rand(1..1000),
      session_id: Faker::Alphanumeric.alphanumeric(number: 10),
      token: Faker::Alphanumeric.alphanumeric(number: 30),
      feature_flag: %w[new_ui beta_feature dark_mode].sample
    })
  end

  def self.random_backtrace
    Array.new(rand(10..20)) do
      format(
        "%s:%d:in `%s'",
        Faker::File.file_name(dir: "app/#{%w[controllers models services].sample}", ext: "rb"),
        rand(10..300),
        Faker::Lorem.word
      )
    end.join("\n")
  end
end
