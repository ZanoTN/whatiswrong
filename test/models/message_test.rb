# == Schema Information
#
# Table name: messages
#
#  id                        :bigint           not null, primary key
#  backtrace                 :text
#  context                   :text
#  fingerprint               :string
#  level                     :string           not null
#  message                   :string           not null
#  notification_window_start :boolean          default(FALSE), not null
#  occurred_at               :datetime         not null
#  readed_at                 :datetime
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  app_id                    :bigint           not null
#
# Indexes
#
#  index_messages_on_app_id                      (app_id)
#  index_messages_on_fingerprint_and_created_at  (fingerprint,created_at)
#
# Foreign Keys
#
#  fk_rails_...  (app_id => apps.id)
#
require "test_helper"

class MessageTest < ActiveSupport::TestCase
  # test "the truth" do
  #   assert true
  # end

  test "stores backtrace and context encrypted" do
    message = Message.create!(app: App.system_app, level: "error", message: "boom", backtrace: [ "a.rb:1" ].to_json, context: { password: "secret" }.to_json)
    raw = Message.connection.select_one("SELECT backtrace, context FROM messages WHERE id = #{message.id}")

    assert_equal %(["a.rb:1"]), message.reload.backtrace
    assert_equal %({"password":"secret"}), message.context
    assert ActiveRecord::Encryption.encryptor.encrypted?(raw["backtrace"])
    assert_not_includes raw["context"], "secret"
  end

  test "filtered_context hides sensitive keys, nested and in arrays" do
    message = Message.new(context: { user_id: 1, password: "hunter2", headers: { api_key: "abc" }, items: [ { token: "t" } ] }.to_json)
    filtered = JSON.parse(message.filtered_context)

    assert_equal 1, filtered["user_id"]
    assert_equal "[FILTERED]", filtered["password"]
    assert_equal "[FILTERED]", filtered.dig("headers", "api_key")
    assert_equal "[FILTERED]", filtered.dig("items", 0, "token")
  end

  test "filtered_context returns a non-JSON context as it is" do
    assert_equal "user 42", Message.new(context: "user 42").filtered_context
    assert_equal "", Message.new.filtered_context
  end
end
