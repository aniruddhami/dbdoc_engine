module DbdocEngine
  class User < ApplicationRecord
    self.table_name = "dbdoc_engine_users"
    has_secure_password

    validates :username, presence: true, uniqueness: true
    validates :role, presence: true, inclusion: { in: %w[user admin superadmin] }

    def admin?
      role == "admin"
    end

    def superadmin?
      role == "superadmin"
    end

    def admin_or_higher?
      admin? || superadmin?
    end
  end
end
