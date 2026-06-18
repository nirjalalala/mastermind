# Game is an ActiveRecord model — it maps directly to the "games" table in the database.
# Each row represents one game session. It owns:
#   - the secret code (set by the computer OR the human, depending on role)
#   - every guess made so far (by the human OR the computer)
#   - the current status and role
#
# Two roles:
#   "guesser" — computer sets the secret; human submits guesses via submit_guess()
#   "setter"  — human sets the secret; computer guesses via computer_turn!()
class Game < ApplicationRecord
  MAX_TURNS = 12

  # optional: true — guests can play without an account.
  # When a logged-in user creates a game, user_id is set in the controller.
  belongs_to :user, optional: true

  serialize :guesses, coder: JSON, default: []

  validates :secret_code, presence: true
  validates :status, inclusion: { in: %w[playing won lost] }
  validates :role,   inclusion: { in: %w[guesser setter] }

  # before_validation on: :create runs BEFORE Rails checks validations,
  # only on the very first save. This ensures secret_code and status exist
  # before validation rejects them as blank.
  before_validation :set_defaults, on: :create

  # --- Public interface ---

  def secret
    Code.from_s(secret_code)
  end

  # Accepts a Code object, scores it, stores the result, and advances game state.
  # Used by both the human (guesser role) and the computer (setter role).
  #
  # For computer turns we also store per-position detailed feedback so the
  # ComputerPlayer can use it to build a smarter next guess.
  def submit_guess(guess_code, detailed: false)
    feedback = secret.score(guess_code)

    entry = {
      "pegs"  => guess_code.pegs,
      "exact" => feedback[:exact],
      "color" => feedback[:color]
    }

    # Store per-position feedback when the computer is guessing.
    # We serialize the symbols to strings because JSON doesn't have symbols.
    entry["result"] = secret.score_detailed(guess_code).map(&:to_s) if detailed

    guesses << entry

    if feedback[:exact] == Code::LENGTH
      self.status = "won"
    elsif guesses.length >= MAX_TURNS
      self.status = "lost"
    end

    save!
    feedback
  end

  # Makes the computer take one guess turn (setter role only).
  # Instantiates a fresh ComputerPlayer, asks it for a guess, then submits it.
  # Detailed feedback is stored so the next call can build on it.
  def computer_turn!
    guess_code = ComputerPlayer.new.next_guess(guesses)
    submit_guess(guess_code, detailed: true)
  end

  # --- Predicates ---

  def playing?  = status == "playing"
  def won?      = status == "won"
  def lost?     = status == "lost"
  def guesser?  = role == "guesser"
  def setter?   = role == "setter"
  def turns_left = MAX_TURNS - guesses.length

  private

  def set_defaults
    self.status = "playing"
    # Only auto-generate the secret when the computer is setting the code.
    # When the human is setter, secret_code comes from the form params.
    self.secret_code ||= Code.random.to_s if guesser?
  end
end
