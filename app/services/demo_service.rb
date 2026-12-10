# Replaces every record with demo data. Destructive: only for demo and development databases.
class DemoService
  USERNAME = "demo_user"
  PASSWORD = "demo_password"
  HISTORY = 30.days

  # message count is the traffic of each app over the whole history
  APPS = {
    "Online Shop" => 220,
    "Payment Gateway" => 140,
    "Mobile API" => 180,
    "Customer Portal" => 90,
    "Warehouse Sync" => 70,
    "Newsletter Worker" => 40
  }.freeze

  LEVEL_WEIGHTS = (%w[ info ] * 5 + %w[ warning ] * 3 + %w[ error ] * 2).freeze

  MESSAGES = {
    "info" => [
      "Deploy completed successfully",
      "Nightly backup finished in 42s",
      "Cache warmed up: 1250 keys",
      "Scheduled report sent to 18 recipients",
      "Import finished: 3482 rows processed",
      "Worker restarted after configuration change"
    ],
    "warning" => [
      "Slow query detected: SELECT * FROM orders took 4.8s",
      "Memory usage above 85% on web-1",
      "Payment provider responded in 7200ms",
      "Rate limit almost reached: 950/1000 requests per minute",
      "SSL certificate expires in 12 days",
      "Retrying job SendInvoiceJob (attempt 3 of 5)",
      "Disk usage above 80% on volume /data"
    ],
    "error" => [
      "NoMethodError: undefined method 'total' for nil",
      "ArgumentError: wrong number of arguments (given 2, expected 1)",
      "ActiveRecord::RecordNotFound: Couldn't find Order with 'id'=4821",
      "ActiveRecord::RecordInvalid: Validation failed: Email has already been taken",
      "ActiveRecord::StatementInvalid: PG::UndefinedColumn: ERROR: column orders.discount does not exist",
      "ActiveRecord::ConnectionTimeoutError: could not obtain a connection from the pool within 5.000 seconds",
      "ActionView::Template::Error: undefined method 'title' for nil",
      "Net::ReadTimeout: Net::ReadTimeout with #<TCPSocket:(closed)>",
      "Errno::ECONNREFUSED: Connection refused - connect(2) for 127.0.0.1:6379",
      "JSON::ParserError: unexpected character: '<html>' at line 1 column 1"
    ]
  }.freeze

  BACKTRACE = [
    "app/services/checkout_service.rb:48:in 'CheckoutService#call'",
    "app/models/order.rb:112:in 'Order#recalculate_total'",
    "app/controllers/orders_controller.rb:27:in 'OrdersController#create'",
    "app/jobs/send_invoice_job.rb:9:in 'SendInvoiceJob#perform'",
    "app/services/payment_client.rb:73:in 'PaymentClient#charge'",
    "app/views/orders/show.html.erb:14"
  ].freeze

  def self.run
    puts "Starting demo data generation..."

    ApplicationRecord.transaction do
      clean_all_database
      generate_demo_data
    end

    puts "Demo data generation complete. Login: #{USERNAME} / #{PASSWORD}"
  end

  def self.clean_all_database
    puts "Cleaning database..."

    # Children first, delete_all to stay fast with many messages
    [ Message, AppNotification, Notification, App, Session, User, Setting ].each(&:delete_all)

    puts "Database cleaned."
  end

  def self.generate_demo_data
    puts "Generating demo data..."

    Setting.generate_default
    User.create!(username: USERNAME, password: PASSWORD)
    create_notifications

    App.system_app
    APPS.each { |name, count| create_messages(App.create!(name: name), count) }

    configure_app_notifications
  end

  # Inactive on purpose: the credentials are fake, nothing must be sent
  def self.create_notifications
    Notification.create!(name: "Team Telegram", service: "telegram", active: false,
      chat_id: "-1000000000000", bot_token: "000000:demo-token")
    Notification.create!(name: "Ops Discord", service: "discord", active: false,
      webhook_url: "https://discord.com/api/webhooks/000000/demo-token")
  end

  def self.configure_app_notifications
    AppNotification.update_all(level_error: true)
  end

  # insert_all skips the callbacks, so no notification job is enqueued
  def self.create_messages(app, count)
    rows = Array.new(count) { message_attributes(app) }

    Message.insert_all!(rows)
    app.update_column(:last_used_at, rows.pluck(:occurred_at).max)
  end

  def self.message_attributes(app)
    level = LEVEL_WEIGHTS.sample
    # Squared so that recent days have more messages than old ones
    occurred_at = Time.current - (rand**2 * HISTORY)

    {
      app_id: app.id,
      level: level,
      message: MESSAGES.fetch(level).sample,
      context: context,
      backtrace: (backtrace if level == "error"),
      occurred_at: occurred_at,
      # Old messages are already read, the last two days are still unread
      readed_at: (occurred_at + 1.hour if occurred_at < 2.days.ago),
      created_at: occurred_at,
      updated_at: occurred_at
    }
  end

  def self.context
    JSON.generate(
      user_id: rand(1..1000),
      request_id: SecureRandom.uuid,
      environment: "production",
      host: "web-#{rand(1..3)}",
      feature_flag: %w[ new_checkout beta_search dark_mode ].sample
    )
  end

  def self.backtrace
    BACKTRACE.sample(rand(3..BACKTRACE.size)).join("\n")
  end

  private_class_method :clean_all_database, :generate_demo_data, :create_notifications,
    :configure_app_notifications, :create_messages, :message_attributes, :context, :backtrace
end
