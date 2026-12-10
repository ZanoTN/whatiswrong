class MessagesController < ApplicationController
  # Filters accepted from the list form and from links (dashboard, apps, detail page)
  SEARCH_FIELDS = %i[
    app_id_eq level_eq unread occurred_at_gteq occurred_at_lteq_end_of_day
    message_i_cont s
  ].freeze

  def index
    @apps = App.order(:name)
    @search = message_search
    @search.sorts = "occurred_at desc" if @search.sorts.empty?
    @messages = @search.result.includes(:app).page(params[:page]).per(25)
    @read_ids = Current.user.message_reads.where(message_id: @messages.map(&:id)).pluck(:message_id).to_set
  end

  def show
    @message = Message.find_by(id: params[:id])
    if @message.nil?
      redirect_to messages_path, alert: t("custom.message.message.message_not_found")
      return
    end

    Current.user.message_reads.create_or_find_by!(message: @message)

    @back_url = back_to_list_url
    @similar_count = Message.where(app_id: @message.app_id, message: @message.message, occurred_at: 30.days.ago..).count
  end

  def mark_as_unread
    Current.user.message_reads.where(message_id: params[:id]).delete_all
    redirect_to messages_path, notice: t("custom.message.message.marked_as_unread")
  end

  # Marks as read every unread message matching the current filters
  def mark_as_read
    count = 0
    message_search.result.unscope(:order).unread_by(Current.user).in_batches(of: 1000) do |batch|
      count += MessageRead.insert_all(batch.ids.map { |id| { user_id: Current.user.id, message_id: id } }).length
    end
    redirect_to messages_path(q: search_params.presence), notice: t("custom.message.message.marked_as_read", count: count)
  end

  private

  # Ransack filters (q[...]); blank values are dropped
  def search_params
    params.fetch(:q, {}).permit(*SEARCH_FIELDS).to_h.compact_blank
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
