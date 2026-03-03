class CreateWallets < ActiveRecord::Migration[7.2]
  def change
    create_table :wallets do |t|
      t.decimal :balance, precision: 12, scale: 2, null: false, default: 0.0
      t.timestamps
    end
  end
end
