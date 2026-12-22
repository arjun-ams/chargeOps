require "rails_helper"

RSpec.describe Morbis::Card do
  let!(:charger) { create(:charger, identity: "KR-12") }

  def card(result) = described_class.from("fault_history", { charger: "KR-12", faults: [], went_offline: [] }.merge(result))

  it "lists drops beside faults and links to the charger" do
    built = card(went_offline: [ "2026-12-22T01:42:44+05:30" ])

    expect(built["rows"].sole.last).to eq("Went offline")
    expect(built["path"]).to eq("/chargers/#{charger.id}")
  end

  it "still links to the charger when nothing happened" do
    expect(card({})).to include("source" => "KR-12", "rows" => [ [ "—", "—", "None in this time" ] ])
  end
end
