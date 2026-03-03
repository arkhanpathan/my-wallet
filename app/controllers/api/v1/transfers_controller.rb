# app/controllers/api/v1/transfers_controller.rb
class Api::V1::TransfersController < ApplicationController
  def create
    result = TransferService.call(transfer_params)

    status = result.http_status
    if result.success?
      render json: result.transfer, status: status
    else
      render json: { error: result.error }, status: status
    end
  end

  private

  def transfer_params
    params.permit(:from_wallet_id, :to_wallet_id, :amount, :idempotency_key)
  end
end