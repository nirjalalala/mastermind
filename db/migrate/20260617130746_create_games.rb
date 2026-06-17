class CreateGames < ActiveRecord::Migration[8.0]
  def change
    create_table :games do |t|
      t.string :secret_code
      t.text :guesses
      t.string :status

      t.timestamps
    end
  end
end
