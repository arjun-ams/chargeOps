# Who did what. Rows are added, never changed.
class AuditLog < ApplicationRecord
  SOURCES = %w[ console ai system ].freeze
  HIDDEN = %w[ password_digest created_at updated_at ].freeze

  belongs_to :user, optional: true

  validates :source, inclusion: { in: SOURCES }
  validates :action, presence: true

  def self.changes_in(record) = record.saved_changes.except(*HIDDEN)

  def self.record!(action:, subject:, actor: Current.user, source: "console", details: {})
    create!(user: actor, source:, action:, subject_type: subject.class.name, subject_id: subject.id, details: details.merge(name: subject.audit_label))
  end

  def readonly?
    persisted?
  end
end
