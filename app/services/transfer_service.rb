# app/services/transfer_service.rb
class TransferService
  attr_reader :transfer, :error, :http_status

  def self.call(params)
    new(params).call
  end

  def initialize(params)
    @params = params
    @success = false
  end

  def call
    existing = find_existing_transfer
    return success_response(existing, 200) if existing

    validation_error = validate
    return error_response(validation_error, 422) if validation_error

    perform_transfer

    success_response(@transfer)
  rescue ActiveRecord::RecordNotFound => e
    error_response(e.message, 422)
  rescue ActiveRecord::RecordInvalid => e
    error_response(e.record.errors.full_messages.join(", "), 422)
  rescue StandardError => e
    # Log unexpected errors here in real app
    error_response("Internal server error", 500)
  end

  def success?
    @success
  end

  private

  attr_reader :params

  def find_existing_transfer
    Transfer.find_by(
      from_wallet_id: params[:from_wallet_id],
      idempotency_key: params[:idempotency_key]
    )
  end

  def validate
    amount = params[:amount].to_d
    return "Amount must be greater than 0" if amount <= 0
    return "Source and destination wallets must be different" if params[:from_wallet_id] == params[:to_wallet_id]

    @from_wallet = Wallet.find(params[:from_wallet_id])
    @to_wallet = Wallet.find(params[:to_wallet_id])
    nil
  rescue ActiveRecord::RecordNotFound
    "One or both wallets not found"
  end

  def perform_transfer
    amount = params[:amount].to_d

    Wallet.transaction do
      wallets = [@from_wallet, @to_wallet].sort_by(&:id)
      wallets.each(&:lock!)

      @transfer = Transfer.create!(
        from_wallet: @from_wallet,
        to_wallet: @to_wallet,
        amount: amount,
        idempotency_key: params[:idempotency_key],
        status: :pending
      )

      @from_wallet.update!(balance: @from_wallet.balance - amount)
      @to_wallet.update!(balance: @to_wallet.balance + amount)

      @transfer.update!(status: :completed)
    end
  rescue => e
    @transfer&.update(status: :failed) if @transfer&.persisted?
    raise e
  end

  def success_response(transfer, status=201)
    @transfer = transfer
    @success = true
    @http_status = status
    self
  end

  def error_response(message, status)
    @error = message
    @http_status = status
    @success = false
    self
  end
end