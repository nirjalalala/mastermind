class AddUsernameToUsers < ActiveRecord::Migration[8.0]
  def change
    add_column :users, :username, :string, null: false, default: ""
    # Unique index so two users can't share a name. The DB enforces this as a
    # safety net even if the model validation is somehow bypassed.
    add_index :users, :username, unique: true
  end
end
