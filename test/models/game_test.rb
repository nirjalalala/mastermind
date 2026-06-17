require "test_helper"

class GameTest < ActiveSupport::TestCase
  # ---- Guesser role (Phase 1 behaviour, still must work) ----

  setup do
    @game = Game.create!(role: "guesser")
  end

  test "starts with playing status" do
    assert @game.playing?
  end

  test "guesser game auto-generates a valid secret code" do
    assert @game.secret.valid?
  end

  test "starts with no guesses" do
    assert_empty @game.guesses
  end

  test "records a guess after submission" do
    @game.submit_guess(Code.new(%w[red red red red]))
    assert_equal 1, @game.guesses.length
  end

  test "status becomes won when guess matches secret" do
    @game.submit_guess(@game.secret)
    assert @game.won?
  end

  test "status becomes lost after 12 wrong guesses" do
    wrong = Code.new(%w[red red red red])
    @game.update!(secret_code: "blue,blue,blue,blue")
    Game::MAX_TURNS.times { @game.submit_guess(wrong) }
    assert @game.lost?
  end

  test "submit_guess returns feedback hash" do
    feedback = @game.submit_guess(Code.new(%w[red red red red]))
    assert_includes feedback.keys, :exact
    assert_includes feedback.keys, :color
  end

  # ---- Setter role (Phase 2) ----

  test "setter game accepts a human-provided secret code" do
    game = Game.create!(role: "setter", secret_code: "red,green,blue,yellow")
    assert_equal %w[red green blue yellow], game.secret.pegs
  end

  test "computer_turn! adds one guess to a setter game" do
    game = Game.create!(role: "setter", secret_code: "red,green,blue,yellow")
    game.computer_turn!
    assert_equal 1, game.guesses.length
  end

  test "computer_turn! stores detailed per-position result" do
    game = Game.create!(role: "setter", secret_code: "red,green,blue,yellow")
    game.computer_turn!
    assert_includes game.guesses.first.keys, "result"
    assert_equal Code::LENGTH, game.guesses.first["result"].length
  end

  test "setter game is won when computer guesses correctly" do
    game = Game.create!(role: "setter", secret_code: "red,green,blue,yellow")
    # submit_guess with detailed: true simulates what computer_turn! does,
    # but we control the guess directly so the test is deterministic.
    game.submit_guess(Code.new(%w[red green blue yellow]), detailed: true)
    assert game.won?
  end
end
