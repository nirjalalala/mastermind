class AddRoleToGames < ActiveRecord::Migration[8.0]
  def change
    # default: "guesser" so existing Phase 1 rows remain valid after the migration.
    add_column :games, :role, :string, default: "guesser", null: false
  end
end
