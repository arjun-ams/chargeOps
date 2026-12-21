# Default rules: every signed-in member of staff may read, only admins may change.
class ApplicationPolicy
  attr_reader :user, :record

  def initialize(user, record)
    @user = user
    @record = record
  end

  def index? = user.present?
  def show? = index?
  def create? = !!user&.admin?
  def new? = create?
  def update? = create?
  def edit? = update?
  def destroy? = false
end
