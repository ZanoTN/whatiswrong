class MessagesController < ApplicationController
  # Filters accepted from the list form and from links (dashboard, apps, detail page)
  SEARCH_FIELDS = %i[
    app_id_eq level_eq readed_at_null occurred_at_gteq occurred_at_lteq_end_of_day
    message_or_backtrace_or_context_i_cont s
  ].freeze

  def index
    @apps = App.order(:name)
    @search = message_search
    @search.sorts = "occurred_at desc" if @search.sorts.empty?
    @messages = @search.result.includes(:app).page(params[:page]).per(25)
  end

  def show
    @message = Message.find_by(id: params[:id])
    if @message.nil?
      redirect_to messages_path, alert: t("custom.message.message.message_not_found")
      return
    end

    @message.update(readed_at: Time.current) if @message.readed_at.nil?

    @back_url = back_to_list_url
    @similar_count = Message.where(app_id: @message.app_id, message: @message.message, occurred_at: 30.days.ago..).count
  end

  def mark_as_unread
    message = Message.find_by(id: params[:id])
    if message
      message.update(readed_at: nil)
      redirect_to messages_path, notice: t("custom.message.message.marked_as_unread")
    else
      redirect_to messages_path, alert: t("custom.message.message.message_not_found")
    end
  end

  # Marks as read every unread message matching the current filters
  def mark_as_read
    count = message_search.result.unscope(:order).where(readed_at: nil).update_all(readed_at: Time.current)
    redirect_to messages_path(q: search_params.presence), notice: t("custom.message.message.marked_as_read", count: count)
  end

  private

  # Ransack filters (q[...]); blank values are dropped
  def search_params
    q = params[:q]
    return {} unless q.respond_to?(:permit)

    q.permit(*SEARCH_FIELDS).to_h.compact_blank
  end

  def message_search
    Message.ransack(search_params)
  end

  # The list the user came from, with its filters; the plain list otherwise
  def back_to_list_url
    referer = URI.parse(request.referer.to_s)
    referer.path == messages_path ? referer.request_uri : messages_path
  rescue URI::InvalidURIError
    messages_path
  end
end
