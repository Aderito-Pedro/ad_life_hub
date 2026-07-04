class AuditLog < ApplicationRecord
  belongs_to :user, optional: true
  belongs_to :auditable, polymorphic: true, optional: true

  validates :action, presence: true

  # Registo de auditoria imutável — sem updated_at (ver migração) e sem
  # permitir alterações depois de criado.
  before_update { raise ActiveRecord::ReadOnlyRecord }
end
