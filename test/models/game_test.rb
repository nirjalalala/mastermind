require "test_helper"

class GameTest < ActiveSupport::TestCase
  # setup runs before every test in this class.
  # It creates a fresh game so each test starts from a known state.
  setup do
    @game = Game.create!
  end

  test "starts with playing status" do
    assert @game.playing?
  end

  test "has a valid secret code" do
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
    # Cheat: we know the secret, so we pass it in directly.
    @game.submit_guess(@game.secret)
    assert @game.won?
  end

  test "status becomes lost after 12 wrong guesses" do
    # Use a guess that can't possibly be correct 12 times in a row.
    # We pick colors that differ from at least one peg in any secret.
    wrong = Code.new(%w[red red red red])
    # Override the secret to guarantee this guess never wins.
    @game.update!(secret_code: "blue,blue,blue,blue")

    Game::MAX_TURNS.times { @game.submit_guess(wrong) }
    assert @game.lost?
  end

  test "submit_guess returns feedback hash" do
    feedback = @game.submit_guess(Code.new(%w[red red red red]))
    assert_includes feedback.keys, :exact
    assert_includes feedback.keys, :color
  end
end
