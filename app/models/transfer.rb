class Transfer < ApplicationRecord
  belongs_to :from_wallet, class_name: 'Wallet'
  belongs_to :to_wallet,   class_name: 'Wallet'

  enum status: { pending: 0, completed: 1, failed: 2 }

  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :idempotency_key, presence: true, uniqueness: { scope: :from_wallet_id }
  validate :wallets_must_be_different
  validate :sufficient_balance, if: -> { from_wallet && amount.present? }

  private

  def wallets_must_be_different
    if from_wallet_id == to_wallet_id
      errors.add(:base, "Source and destination wallets must be different")
    end
  end

  def sufficient_balance
    if from_wallet.balance < amount
      errors.add(:base, "Insufficient balance")
    end
  end
end
