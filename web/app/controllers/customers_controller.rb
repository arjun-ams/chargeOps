class CustomersController < ApplicationController
  def index
    authorize Customer
    @customers = Customer.includes(:id_tags).order(:name)
  end

  def show
    @customer = authorize Customer.includes(:id_tags).find(params[:id])
    @totals = Billing::CustomerTotals.call(@customer.id)
    @page = ChargingSessions::Search.call(customer_id: @customer.id, before: params[:before])
  end

  def new
    @customer = authorize Customer.new
  end

  def create
    @customer = authorize Customer.new(customer_params)

    if Records::Save.call(@customer, action: "customer.created")
      redirect_to @customer, notice: "#{@customer.name} added."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
    @customer = authorize Customer.find(params[:id])
  end

  def update
    @customer = authorize Customer.find(params[:id])
    @customer.assign_attributes(customer_params)

    if Records::Save.call(@customer, action: "customer.updated")
      redirect_to @customer, notice: "Saved."
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def customer_params
    params.expect(customer: %i[ name email phone ])
  end
end
