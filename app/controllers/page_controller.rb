class PageController < ApplicationController
  allow_unauthenticated_access only: :api_docs_markdown
  LEVELS = %w[error warning info].freeze

  # Dashboard periods: length and size of the chart buckets
  PERIODS = {
    "24h" => { length: 24.hours, bucket: :hour },
    "7d" => { length: 7.days, bucket: :day },
    "30d" => { length: 30.days, bucket: :day }
  }.freeze
  DEFAULT_PERIOD = "7d"

  def confirm_logout
    render "layouts/_confirm_logout"
  end

  def index
    @period = PERIODS.key?(params[:period]) ? params[:period] : DEFAULT_PERIOD
    period = PERIODS[@period]

    @start_time = period_start(period)
    recent = Message.where(occurred_at: @start_time..)
    previous = Message.where(occurred_at: (@start_time - period[:length])...@start_time)

    level_counts = recent.group(:level).count
    @stats = {
      errors: level_counts["error"].to_i,
      previous_errors: previous.where(level: "error").count,
      warnings: level_counts["warning"].to_i,
      unread: Message.unread_by(Current.user).count,
      active_apps: recent.distinct.count(:app_id),
      total_apps: App.count
    }

    @messages_filter = { occurred_at_gteq: @start_time.to_date.iso8601 }
    @graph_data = timeline_counts(recent, period)
    @top_apps = top_apps(recent)
    @top_errors = top_errors(recent)
  end

  def api_docs
    @key = params[:key]
    @app_url = request.base_url
  end

  # Public, so that coding assistants can read it; never contains an API key
  def api_docs_markdown
    render :api_docs, formats: :md
  end

  private

  # Start of the first bucket, so that the current hour/day is the last one
  def period_start(period)
    buckets = (period[:length] / 1.public_send(period[:bucket])).to_i
    (Time.current - (buckets - 1).public_send(period[:bucket])).public_send("beginning_of_#{period[:bucket]}")
  end

  def series_labels
    LEVELS.index_with { |level| t("activerecord.attributes.notification.level_#{level}") }
  end

  # One GROUP BY query; buckets without messages are filled with zero.
  def timeline_counts(scope, period)
    bucket = period[:bucket]
    counts = scope.group(Arel.sql(bucket_sql(bucket)), :level).count
                  .transform_keys { |time, level| [ cast_time(time).to_i, level ] }
    times = []
    time = @start_time
    while time <= Time.current
      times << time
      time += 1.public_send(bucket)
    end

    {
      bucket: bucket,
      labels: times.map { |t| bucket == :day ? t.to_date.iso8601 : t.utc.iso8601 },
      names: series_labels,
      series: LEVELS.index_with { |level| times.map { |t| counts[[ t.to_i, level ]] || 0 } }
    }
  end

  # Top apps by error count (then total), with their count per level
  def top_apps(scope, limit: 8)
    counts = scope.group(:app_id, :level).count
    totals = counts.each_with_object(Hash.new(0)) { |((app_id, _), n), acc| acc[app_id] += n }
    top_ids = totals.sort_by { |id, n| [ -(counts[[ id, "error" ]] || 0), -n ] }.first(limit).map(&:first)
    names = App.where(id: top_ids).pluck(:id, :name).to_h

    top_ids.map do |id|
      { app_id: id, name: names[id], counts: LEVELS.index_with { |level| counts[[ id, level ]].to_i } }
    end
  end

  # Most frequent errors, grouped by app and text
  def top_errors(scope, limit: 8)
    rows = scope.where(level: "error").group(:app_id, :message)
                .order(Arel.sql("COUNT(*) DESC"), Arel.sql("MAX(occurred_at) DESC")).limit(limit)
                .pluck(:app_id, :message, Arel.sql("COUNT(*)"), Arel.sql("MAX(occurred_at)"))
    names = App.where(id: rows.map(&:first)).pluck(:id, :name).to_h

    rows.map do |app_id, message, count, last_at|
      { app_id: app_id, app_name: names[app_id], message: message, count: count, last_at: cast_time(last_at) }
    end
  end

  # Start of the hour/day of occurred_at, in SQL (PostgreSQL or SQLite)
  def bucket_sql(bucket)
    if Message.connection.adapter_name.match?(/sqlite/i)
      format = bucket == :day ? "%Y-%m-%d 00:00:00" : "%Y-%m-%d %H:00:00"
      "strftime('#{format}', occurred_at)"
    else
      "DATE_TRUNC('#{bucket}', occurred_at)"
    end
  end

  # SQLite returns computed datetimes (strftime, MAX) as strings
  def cast_time(value)
    Message.type_for_attribute(:occurred_at).cast(value)
  end
end
