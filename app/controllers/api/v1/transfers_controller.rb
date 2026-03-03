class Api::V1::TransfersController < ApplicationController
  def create
    result = TransferService.call(transfer_params)

    if result.success?
      render json: result.transfer, status: :created
    else
      render json: { error: result.error }, status: result.http_status
    end
  end

  private

  def transfer_params
    params.permit(:from_wallet_id, :to_wallet_id, :amount, :idempotency_key)
  end
end