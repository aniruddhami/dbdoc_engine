# app/models/concerns/soft_deletable.rb
module DbdocEngine::Concerns::SoftDeletable
  extend ActiveSupport::Concern

  included do
    scope :without_deleted, -> { where(deleted_at: nil) }
    scope :with_deleted, -> { unscope(where: :deleted_at) }
    scope :only_deleted, -> { unscope(where: :deleted_at).where.not(deleted_at: nil) }
  end

  def deleted?
    deleted_at.present?
  end

  def soft_delete
    update(deleted_at: Time.current)
  end

  def restore
    update(deleted_at: nil)
  end

  def self.soft_delete_all
    update_all(deleted_at: Time.current)
  end

  def self.restore_all
    update_all(deleted_at: nil)
  end
end
