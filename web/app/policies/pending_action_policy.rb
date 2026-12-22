# Admins and operators answer the AI's requests.
class PendingActionPolicy < ApplicationPolicy
  def approve? = !!(user&.admin? || user&.operator?)
  def decline? = approve?
end
