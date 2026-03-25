class CreateUsers < ActiveRecord::Migration[7.0]
  def change
    create_table :dbdoc_engine_users do |t|
      t.string :username, null: false, comment: "Username for authentication"
      t.string :password_digest, null: false, comment: "Hashed password (bcrypt)"
      t.string :role, null: false, default: "user", comment: "Role: user, admin, superadmin"

      t.timestamps
    end

    add_index :dbdoc_engine_users, :username, unique: true, name: "index_dbdoc_engine_users_on_username"
    add_index :dbdoc_engine_users, :role, name: "index_dbdoc_engine_users_on_role"
  end
end
