# A message read by a user (the read state is per user)
# == Schema Information
#
# Table name: message_reads
#
#  id         :bigint           not null, primary key
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  message_id :bigint           not null
#  user_id    :bigint           not null
#
# Indexes
#
#  index_message_reads_on_message_id              (message_id)
#  index_message_reads_on_user_id_and_message_id  (user_id,message_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (message_id => messages.id) ON DELETE => cascade
#  fk_rails_...  (user_id => users.id) ON DELETE => cascade
#
class MessageRead < ApplicationRecord
  belongs_to :user
  belongs_to :message
end
