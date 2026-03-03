require 'rails_helper'

RSpec.describe "Api::V1::Transfers", type: :request do
  let(:from_wallet) { Wallet.create!(balance: 100.50) }
  let(:to_wallet)   { Wallet.create!(balance: 50.25) }
  let(:valid_params) do
    {
      from_wallet_id: from_wallet.id,
      to_wallet_id: to_wallet.id,
      amount: 30.75,
      idempotency_key: "unique-key-123"
    }
  end

  describe "POST /api/v1/transfers" do
    context "with valid parameters" do
      it "creates a transfer and updates balances" do
        expect {
          post "/api/v1/transfers", params: valid_params
        }.to change(Transfer, :count).by(1)

        expect(response).to have_http_status(:created)

        json = response.parsed_body
        expect(json["from_wallet_id"]).to eq(from_wallet.id)
        expect(json["to_wallet_id"]).to eq(to_wallet.id)
        expect(json["amount"]).to eq("30.75") # JSON returns as string
        expect(json["status"]).to eq("completed")
        expect(json["idempotency_key"]).to eq("unique-key-123")

        # Check balances updated
        expect(from_wallet.reload.balance).to eq(69.75)
        expect(to_wallet.reload.balance).to eq(81.00)
      end
    end

    context "with insufficient balance" do
      before { valid_params[:amount] = 200.00 }

      it "returns error and does not create transfer" do
        expect {
          post "/api/v1/transfers", params: valid_params
        }.not_to change(Transfer, :count)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body["error"]).to eq("Insufficient balance")

        # Balances unchanged
        expect(from_wallet.reload.balance).to eq(100.50)
        expect(to_wallet.reload.balance).to eq(50.25)
      end
    end

    context "with same source and destination wallet" do
      before { valid_params[:to_wallet_id] = from_wallet.id }

      it "returns error" do
        post "/api/v1/transfers", params: valid_params

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body["error"]).to eq("Source and destination wallets must be different")
        expect(Transfer.count).to eq(0)
      end
    end

    context "with invalid amount" do
      it "rejects zero amount" do
        valid_params[:amount] = 0
        post "/api/v1/transfers", params: valid_params
        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body["error"]).to eq("Amount must be greater than 0")
      end

      it "rejects negative amount" do
        valid_params[:amount] = -10
        post "/api/v1/transfers", params: valid_params
        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body["error"]).to eq("Amount must be greater than 0")
      end
    end

    context "with non-existent wallet" do
      it "returns error when from_wallet not found" do
        valid_params[:from_wallet_id] = 9999
        post "/api/v1/transfers", params: valid_params
        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body["error"]).to eq("One or both wallets not found")
      end

      it "returns error when to_wallet not found" do
        valid_params[:to_wallet_id] = 9999
        post "/api/v1/transfers", params: valid_params
        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body["error"]).to eq("One or both wallets not found")
      end
    end

    context "idempotency" do
      it "returns same transfer for duplicate idempotency key" do
        # First request
        post "/api/v1/transfers", params: valid_params
        expect(response).to have_http_status(:created)
        first_id = response.parsed_body["id"]

        # Second request with same key
        post "/api/v1/transfers", params: valid_params
        expect(response).to have_http_status(:ok) # or :created? We'll use :ok for existing
        second_id = response.parsed_body["id"]

        expect(second_id).to eq(first_id)
        expect(Transfer.count).to eq(1) # No new record
      end

      it "allows different idempotency keys for same wallets" do
        post "/api/v1/transfers", params: valid_params
        expect(Transfer.count).to eq(1)

        # Different key, same wallets
        valid_params[:idempotency_key] = "another-key"
        post "/api/v1/transfers", params: valid_params
        expect(Transfer.count).to eq(2)
      end
    end
  end
end