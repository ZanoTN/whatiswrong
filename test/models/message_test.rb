# == Schema Information
#
# Table name: messages
#
#  id          :bigint           not null, primary key
#  backtrace   :text
#  context     :text
#  level       :string           not null
#  message     :string           not null
#  occurred_at :datetime         not null
#  readed_at   :datetime
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  app_id      :bigint           not null
#
# Indexes
#
#  index_messages_on_app_id  (app_id)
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
end
