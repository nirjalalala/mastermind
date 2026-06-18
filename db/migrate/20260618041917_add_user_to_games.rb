class AddUserToGames < ActiveRecord::Migration[8.0]
  def change
    # null: true — games can exist without an owner (guest play, or pre-auth rows).
    # The foreign key still ensures any user_id that IS set points to a real user.
    add_reference :games, :user, null: true, foreign_key: true
  end
end
