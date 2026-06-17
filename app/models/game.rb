# Game is an ActiveRecord model — it maps directly to the "games" table in the database.
# Each row represents one game session. It owns:
#   - the secret code (set by the computer)
#   - every guess the player has made so far
#   - the current status of the game
#
# Game does NOT contain scoring logic — that belongs to Code.
# Game's job is to track state and enforce game rules (turn limit, win/lose).
class Game < ApplicationRecord
  MAX_TURNS = 12

  # serialize tells ActiveRecord to convert the guesses array to/from JSON
  # when reading and writing the database. The DB stores plain text; we get
  # a Ruby array of hashes in memory. The :default ensures a new game starts
  # with an empty array rather than nil.
  serialize :guesses, coder: JSON, default: []

  # Validations run automatically before save. If they fail, the save is
  # aborted and game.errors contains the messages.
  validates :secret_code, presence: true
  validates :status, inclusion: { in: %w[playing won lost] }

  # before_create runs once, right before the first INSERT into the database.
  # Here we generate a random secret code and set the initial status.
  # Note: secret_code is stored as a string ("red,blue,red,green") and
  # decoded back into a Code object via the secret method below.
  # before_validation on: :create runs BEFORE Rails checks validations,
  # only on the very first save (not on updates). This is important because
  # our validations require secret_code and status to be present — so we must
  # set them before validation, not after.
  before_validation :set_defaults, on: :create

  # --- Public interface ---

  # Returns the secret as a Code object (not the raw string).
  def secret
    Code.from_s(secret_code)
  end

  # Accepts a Code object, scores it against the secret, records the result,
  # and advances the game state.
  # Returns the feedback hash { exact:, color: } so the controller can pass
  # it to the view.
  def submit_guess(guess_code)
    feedback = secret.score(guess_code)

    # Store each guess as a hash: the peg colors + the feedback.
    # This is what we'll display in the board view.
    guesses << {
      "pegs"  => guess_code.pegs,
      "exact" => feedback[:exact],
      "color" => feedback[:color]
    }

    # Check win/lose AFTER appending so the view can show the final guess.
    if feedback[:exact] == Code::LENGTH
      self.status = "won"
    elsif guesses.length >= MAX_TURNS
      self.status = "lost"
    end

    save!   # persist everything immediately
    feedback
  end

  def playing?   = status == "playing"
  def won?       = status == "won"
  def lost?      = status == "lost"
  def turns_left = MAX_TURNS - guesses.length

  private

  def set_defaults
    self.secret_code = Code.random.to_s
    self.status      = "playing"
  end
end
