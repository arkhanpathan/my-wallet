require 'rails_helper'

RSpec.describe TransferService do
  let(:from_wallet) { Wallet.create!(balance: 100.50) }
  let(:to_wallet)   { Wallet.create!(balance: 50.25) }
  let(:params) do
    {
      from_wallet_id: from_wallet.id,
      to_wallet_id: to_wallet.id,
      amount: 30.75,
      idempotency_key: "test-key"
    }
  end

  describe ".call" do
    context "successful transfer" do
      it "returns success and updates balances" do
        result = described_class.call(params)

        expect(result.success?).to be true
        expect(result.transfer).to be_persisted
        expect(result.transfer.status).to eq("completed")
        expect(from_wallet.reload.balance).to eq(69.75)
        expect(to_wallet.reload.balance).to eq(81.00)
      end
    end

    context "insufficient balance" do
      before { params[:amount] = 200.00 }

      it "returns error and does not change balances" do
        result = described_class.call(params)

        expect(result.success?).to be false
        expect(result.error).to eq("Insufficient balance")
        expect(from_wallet.reload.balance).to eq(100.50)
        expect(to_wallet.reload.balance).to eq(50.25)
      end
    end

    context "invalid input" do
      it "returns error for same wallet" do
        params[:to_wallet_id] = from_wallet.id
        result = described_class.call(params)
        expect(result.error).to eq("Source and destination wallets must be different")
      end

      it "returns error for non-positive amount" do
        params[:amount] = 0
        result = described_class.call(params)
        expect(result.error).to eq("Amount must be greater than 0")
      end
    end

    context "idempotency" do
      it "returns existing transfer for duplicate key" do
        first = described_class.call(params)
        second = described_class.call(params)

        expect(second.transfer.id).to eq(first.transfer.id)
        expect(Transfer.count).to eq(1)
      end
    end
  end
end