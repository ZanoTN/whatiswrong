# Switch from Devise to Rails built-in authentication.
# Existing users are NOT migrated: the first visit after upgrade shows the registration page.
class ReplaceDeviseUsersWithRailsAuthentication < ActiveRecord::Migration[8.1]
  def up
    drop_table :users

    create_table :users do |t|
      t.string :username, null: false
      t.string :password_digest, null: false
      t.timestamps
    end
    add_index :users, :username, unique: true

    create_table :sessions do |t|
      t.references :user, null: false, foreign_key: true
      t.string :ip_address
      t.string :user_agent
      t.timestamps
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
