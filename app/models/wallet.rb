class Wallet < ApplicationRecord
  has_many :sent_transfers, class_name: 'Transfer', foreign_key: 'from_wallet_id'
  has_many :received_transfers, class_name: 'Transfer', foreign_key: 'to_wallet_id'

  validates :balance, numericality: { greater_than_or_equal_to: 0 }

end
