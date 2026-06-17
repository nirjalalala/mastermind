require "test_helper"

class ComputerPlayerTest < ActiveSupport::TestCase
  setup do
    @player = ComputerPlayer.new
  end

  # ---- Basic contract (must still hold from Phase 2) ----

  test "first guess is a valid code" do
    assert @player.next_guess([]).valid?
  end

  test "subsequent guess is a valid code" do
    history = [one_turn(pegs: %w[red green blue yellow], result: %w[exact color miss miss])]
    assert @player.next_guess(history).valid?
  end

  # ---- Phase 2 behaviour: single-turn constraints ----

  test "locks an exact position from the last guess" do
    history = [one_turn(pegs: %w[red green blue yellow], result: %w[exact miss miss miss])]
    10.times do
      assert_equal "red", @player.next_guess(history).pegs[0],
        "position 0 confirmed exact → must stay red"
    end
  end

  test "carries a color-match color to a non-forbidden position" do
    history = [one_turn(pegs: %w[red green blue yellow], result: %w[miss color miss miss])]
    10.times do
      guess = @player.next_guess(history)
      assert_includes guess.pegs, "green",     "green confirmed present → must appear"
      refute_equal    "green", guess.pegs[1],  "green was :color at pos 1 → must move"
    end
  end

  # ---- Phase 3 behaviour: multi-turn constraint accumulation ----

  # Absent colors must never be used, even if they appeared in many turns.
  test "never uses a color confirmed absent across multiple turns" do
    history = [
      one_turn(pegs: %w[purple purple orange orange], result: %w[miss miss miss miss]),
      one_turn(pegs: %w[purple orange red green],     result: %w[miss miss exact color])
    ]
    # purple and orange appeared in both turns and always scored :miss.
    # red scored :exact at pos 2, green scored :color at pos 3.
    # So absent = [purple, orange].
    20.times do
      guess = @player.next_guess(history)
      refute_includes guess.pegs, "purple", "purple is absent — must never appear"
      refute_includes guess.pegs, "orange", "orange is absent — must never appear"
    end
  end

  # The locked set must include ALL exact positions from history, not just the last turn.
  test "accumulates locked positions from multiple turns" do
    history = [
      # Turn 1: position 0 confirmed exact.
      one_turn(pegs: %w[red green blue yellow], result: %w[exact miss miss miss]),
      # Turn 2: position 2 confirmed exact (different guess, different locked pos).
      one_turn(pegs: %w[orange purple blue red],  result: %w[miss miss exact miss])
    ]
    10.times do
      guess = @player.next_guess(history)
      assert_equal "red",  guess.pegs[0], "pos 0 locked as red from turn 1"
      assert_equal "blue", guess.pegs[2], "pos 2 locked as blue from turn 2"
    end
  end

  # Forbidden positions for a color must accumulate across turns.
  test "accumulates forbidden positions across multiple turns" do
    history = [
      # Turn 1: green is :color at position 1.
      one_turn(pegs: %w[red green blue yellow],  result: %w[miss color miss miss]),
      # Turn 2: green is :color at position 3 (still wrong).
      one_turn(pegs: %w[red blue yellow green],  result: %w[miss miss miss color])
    ]
    # green is confirmed present, forbidden at [1, 3].
    # Only valid positions left: 0 and 2.
    20.times do
      guess = @player.next_guess(history)
      assert_includes guess.pegs, "green",         "green confirmed present → must appear"
      refute_equal "green", guess.pegs[1],         "green forbidden at pos 1 (turn 1)"
      refute_equal "green", guess.pegs[3],         "green forbidden at pos 3 (turn 2)"
    end
  end

  # A color that was :miss in one turn but :exact in another must NOT be absent.
  test "does not mark a color absent if it was later confirmed present" do
    history = [
      # Turn 1: red scored :miss.
      one_turn(pegs: %w[red green blue yellow],  result: %w[miss miss miss miss]),
      # Turn 2: red scored :exact at position 2.
      one_turn(pegs: %w[orange purple red green], result: %w[miss miss exact miss])
    ]
    10.times do
      guess = @player.next_guess(history)
      assert_equal "red", guess.pegs[2], "red is :exact at pos 2 → must stay locked"
    end
  end

  private

  # Helper: builds a single guess-history entry in the format Game stores them.
  def one_turn(pegs:, result:)
    { "pegs" => pegs, "exact" => result.count("exact"), "color" => result.count("color"), "result" => result }
  end
end
