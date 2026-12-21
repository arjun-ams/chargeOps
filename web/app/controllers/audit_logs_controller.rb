class AuditLogsController < ApplicationController
  PER_PAGE = 50

  def index
    authorize AuditLog
    logs = AuditLog.includes(:user).order(id: :desc)
    logs = logs.where(id: ...params[:before].to_i) if params[:before].present?
    @logs = logs.limit(PER_PAGE).to_a
    @older = @logs.last.id if @logs.size == PER_PAGE
  end
end
