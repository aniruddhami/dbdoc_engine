if defined?(DbdocEngine::User)
  user_class = DbdocEngine::User
else
  puts "Error: DbdocEngine::User model not found. Seeds cannot be loaded."
  return
end

puts "Clearing existing #{user_class.name} records..."
user_class.destroy_all

users = [
  { username: "user", role: "user", password: "password123" },
  { username: "admin", role: "admin", password: "password123" },
  { username: "superadmin", role: "superadmin", password: "password123" }
]

puts "Creating users..."
users.each do |user_data|
  user = user_class.create!(
    username: user_data[:username],
    role: user_data[:role],
    password: user_data[:password],
    password_confirmation: user_data[:password]
  )
  puts "  Created #{user.role}: #{user.username}"
end

puts "DbdocEngine seed completed. Created #{user_class.count} users."
