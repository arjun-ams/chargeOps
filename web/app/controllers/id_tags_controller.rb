class IdTagsController < ApplicationController
  def create
    authorize IdTag
    customer = Customer.find(params[:customer_id])
    tag = IdTag.new(customer:, code: params.expect(id_tag: [ :code ])[:code])

    if Records::Save.call(tag, action: "id_tag.created")
      redirect_to customer, notice: "Card #{tag.code} added."
    else
      redirect_to customer, alert: tag.errors.full_messages.to_sentence
    end
  end

  def update
    tag = authorize IdTag.find(params[:id])
    tag.status = params.expect(id_tag: [ :status ])[:status]
    done = Records::Save.call(tag, action: tag.status == "blocked" ? "id_tag.blocked" : "id_tag.unblocked")

    redirect_to customer_path(tag.customer_id), (done ? { notice: "Card #{tag.code} is now #{tag.status}." } : { alert: tag.errors.full_messages.to_sentence })
  end
end
