# Everyone manages their own tokens, and nobody else's.
class ApiTokenPolicy < ApplicationPolicy
  def create? = user.present?
  def destroy? = record.user_id == user&.id
end
