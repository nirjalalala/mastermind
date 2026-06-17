require "test_helper"

class ComputerPlayerTest < ActiveSupport::TestCase
  setup do
    @player = ComputerPlayer.new
  end

  test "first guess is a valid code" do
    guess = @player.next_guess([])
    assert guess.valid?
  end

  # When the last guess had exact matches, those positions must be locked.
  test "locks exact positions from previous guess" do
    history = [{
      "pegs"   => %w[red green blue yellow],
      "exact"  => 2,
      "color"  => 0,
      # Positions 0 and 2 were exact.
      "result" => %w[exact miss exact miss]
    }]

    # Run many times because the strategy has randomness in non-locked positions.
    10.times do
      guess = @player.next_guess(history)
      assert_equal "red",  guess.pegs[0], "position 0 must stay red (exact)"
      assert_equal "blue", guess.pegs[2], "position 2 must stay blue (exact)"
    end
  end

  # Colors marked :color must appear somewhere in the next guess.
  test "carries color-match colors forward" do
    history = [{
      "pegs"   => %w[red green blue yellow],
      "exact"  => 0,
      "color"  => 1,
      # Only position 1 (green) was a color match.
      "result" => %w[miss color miss miss]
    }]

    10.times do
      guess = @player.next_guess(history)
      assert_includes guess.pegs, "green", "green must appear somewhere (was a color match)"
      # Green must NOT be in position 1 again (it was wrong there).
      refute_equal "green", guess.pegs[1], "green should move from its old position"
    end
  end

  test "subsequent guess is still a valid code" do
    history = [{
      "pegs"   => %w[red green blue yellow],
      "exact"  => 1,
      "color"  => 1,
      "result" => %w[exact color miss miss]
    }]
    assert @player.next_guess(history).valid?
  end
end
