require "rails_helper"

RSpec.describe Gateway::SyncChargers do
  let(:redis) { Redis.new(url: Rails.configuration.x.redis_url) }

  before { redis.flushdb }

  def stored = redis.hgetall(described_class::KEY)

  it "copies the hash, never the password, when a charger is added or given a new one" do
    charger = create(:charger, identity: "KR-12", password: "first-password")

    expect(BCrypt::Password.new(stored.fetch("KR-12"))).to eq("first-password")

    charger.update!(password: "second-password")

    expect(BCrypt::Password.new(stored.fetch("KR-12"))).to eq("second-password")
  end

  it "drops the old ID after a rename" do
    charger = create(:charger, identity: "KR-12")

    charger.update!(identity: "KR-99")

    expect(stored.keys).to eq([ "KR-99" ])
  end

  it "keeps the saved charger and reports failure when Redis is down" do
    allow(Rails.configuration.x).to receive(:redis_url).and_return("redis://127.0.0.1:1/0")

    charger = create(:charger, identity: "KR-12")

    expect(charger).to be_persisted
    expect(described_class.call).to be(false)
  end
end
