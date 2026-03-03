class CreateTransfers < ActiveRecord::Migration[7.2]
  def change
    create_table :transfers do |t|
      t.timestamps
    end
    def change
      create_table :transfers do |t|
        t.references :from_wallet, null: false, foreign_key: { to_table: :wallets }
        t.references :to_wallet,   null: false, foreign_key: { to_table: :wallets }
        t.decimal :amount, null: false
        t.string :idempotency_key, null: false
        t.integer :status, null: false, default: 0  # 0:pending, 1:completed, 2:failed
  
        t.timestamps
      end
  
      add_index :transfers, [:from_wallet_id, :idempotency_key], unique: true
      add_index :transfers, :to_wallet_id
    end
  end
end
