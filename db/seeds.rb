# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

if Setting.count.zero?
  puts "Creating default Settings record..."
  Setting.generate_default
end

# Provision the first admin out of band so a fresh deployment cannot be claimed by its first visitor.
if User.count.zero?
  admin_username = ENV["ADMIN_USERNAME"].to_s.strip
  admin_password = ENV["ADMIN_PASSWORD"].to_s

  if admin_username.present? && admin_password.present?
    puts "Creating admin user..."
    User.create!(username: admin_username, password: admin_password, password_confirmation: admin_password)
  elsif Rails.env.production? && ENV["ALLOW_FIRST_USER_REGISTRATION"] != "true"
    raise "No admin user: set ADMIN_USERNAME and ADMIN_PASSWORD, or ALLOW_FIRST_USER_REGISTRATION=true."
  end
end

# Creates the system app if missing
App.system_app

if ENV["DEMO_VERSION"] == "true"
  DemoService.run
end

ApplicationVersionService.set_image_version
ApplicationVersionService.set_online_image_version
