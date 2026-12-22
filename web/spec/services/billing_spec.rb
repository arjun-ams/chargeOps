require "rails_helper"

RSpec.describe "Bills" do
  let(:customer) { create(:customer) }
  let(:finished) { { status: "completed", customer: customer, start_wh: 10_000, latest_wh: 22_500, end_wh: 22_500, ended_at: Time.current } }

  it "backfills finished sessions once, and only those that can be billed" do
    billed = create(:charging_session, **finished)
    create(:charging_session, **finished, end_wh: 9_000)
    create(:charging_session, status: "rejected", customer: nil)
    create(:charging_session, customer: customer)

    expect(Billing::Backfill.call).to eq(1)
    expect(Billing::Backfill.call).to eq(0)
    expect(Bill.sole).to have_attributes(charging_session_id: billed.id, total_paise: 24_500)
  end

  it "cannot be saved twice or with a total that does not add up" do
    session = create(:charging_session, **finished)
    bill = Billing::CreateBill.call(session)

    expect { Bill.insert!(bill.attributes.except("id")) }.to raise_error(ActiveRecord::RecordNotUnique)
    expect { bill.update_columns(total_paise: 1) }.to raise_error(ActiveRecord::StatementInvalid)
  end
end
