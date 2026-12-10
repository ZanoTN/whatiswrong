class AddAdminAndPreferencesToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :admin, :boolean, default: false, null: false
    add_column :users, :language, :string
    add_column :users, :theme, :string

    # The existing (first) user becomes the administrator
    reversible do |dir|
      dir.up { execute "UPDATE users SET admin = TRUE WHERE id = (SELECT MIN(id) FROM users)" }
    end
  end
end
