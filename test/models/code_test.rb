# test/models/code_test.rb
#
# Unit tests for Code — the pure logic class.
# Because Code has no database dependency, these tests run fast
# and don't need fixtures or database setup.
require "test_helper"

class CodeTest < ActiveSupport::TestCase
  # --- valid? ---

  test "valid when 4 known colors" do
    assert Code.new(%w[red green blue yellow]).valid?
  end

  test "invalid when fewer than 4 pegs" do
    refute Code.new(%w[red green blue]).valid?
  end

  test "invalid when unknown color name" do
    refute Code.new(%w[red green blue pink]).valid?
  end

  test "valid with duplicate colors" do
    # Mastermind allows repeats — this must not be treated as invalid.
    assert Code.new(%w[red red red red]).valid?
  end

  # --- Code.random ---

  test "random produces a valid code" do
    assert Code.random.valid?
  end

  # --- score: exact matches ---

  test "all four exact" do
    secret = Code.new(%w[red green blue yellow])
    guess  = Code.new(%w[red green blue yellow])
    assert_equal({ exact: 4, color: 0 }, secret.score(guess))
  end

  test "zero exact, zero color" do
    secret = Code.new(%w[red red red red])
    guess  = Code.new(%w[blue blue blue blue])
    assert_equal({ exact: 0, color: 0 }, secret.score(guess))
  end

  test "one exact match" do
    secret = Code.new(%w[red green blue yellow])
    guess  = Code.new(%w[red orange orange orange])
    assert_equal({ exact: 1, color: 0 }, secret.score(guess))
  end

  # --- score: color (misplaced) matches ---

  test "one color match, no exact" do
    secret = Code.new(%w[red green blue yellow])
    guess  = Code.new(%w[green orange orange orange])
    assert_equal({ exact: 0, color: 1 }, secret.score(guess))
  end

  test "mix of exact and color" do
    secret = Code.new(%w[red green blue yellow])
    guess  = Code.new(%w[red blue green yellow])
    # red   → exact (position 0 matches)
    # yellow → exact (position 3 matches)
    # blue   → color (right color, wrong spot)
    # green  → color (right color, wrong spot)
    assert_equal({ exact: 2, color: 2 }, secret.score(guess))
  end

  # --- No double-counting ---
  # This is the trickiest edge case: if the secret has one "red" and the
  # guess has two "red"s (in wrong positions), only ONE color point is awarded.

  test "no double counting of color matches" do
    secret = Code.new(%w[red blue blue blue])
    guess  = Code.new(%w[blue red red red])
    # blue at pos 0 in guess → color match (secret has blue at pos 1,2,3 — one used)
    # red at pos 1 in guess  → color match (secret has red at pos 0 — used)
    # red at pos 2 in guess  → no match (secret's red already used)
    # red at pos 3 in guess  → no match
    assert_equal({ exact: 0, color: 2 }, secret.score(guess))
  end

  test "no double counting when secret has duplicates" do
    secret = Code.new(%w[red red blue green])
    guess  = Code.new(%w[red orange orange orange])
    # First red is exact. The second red in the secret is unmatched
    # but the guess has no more reds to match it — so color = 0.
    assert_equal({ exact: 1, color: 0 }, secret.score(guess))
  end

  # --- from_s / to_s round-trip ---

  test "round-trips through string serialization" do
    original = Code.new(%w[red green blue yellow])
    restored = Code.from_s(original.to_s)
    assert_equal original.pegs, restored.pegs
  end

  # --- score_detailed ---

  test "score_detailed: all exact" do
    secret = Code.new(%w[red green blue yellow])
    guess  = Code.new(%w[red green blue yellow])
    assert_equal [:exact, :exact, :exact, :exact], secret.score_detailed(guess)
  end

  test "score_detailed: all miss" do
    secret = Code.new(%w[red red red red])
    guess  = Code.new(%w[blue blue blue blue])
    assert_equal [:miss, :miss, :miss, :miss], secret.score_detailed(guess)
  end

  test "score_detailed: mix of exact, color, miss" do
    secret = Code.new(%w[red green blue yellow])
    guess  = Code.new(%w[red blue orange green])
    # pos 0: red == red  → :exact
    # pos 1: green vs blue — blue is in secret at pos 2 → :color
    # pos 2: blue vs orange — orange not in remaining secret → :miss
    # pos 3: yellow vs green — green is in secret (pos 1, unmatched) → :color
    assert_equal [:exact, :color, :miss, :color], secret.score_detailed(guess)
  end

  test "score_detailed result counts match aggregate score" do
    # Whatever score_detailed returns, the count of :exact/:color
    # must equal what score() returns for the same pair.
    secret = Code.new(%w[red green blue yellow])
    guess  = Code.new(%w[blue red yellow green])
    detail = secret.score_detailed(guess)
    agg    = secret.score(guess)
    assert_equal agg[:exact], detail.count(:exact)
    assert_equal agg[:color], detail.count(:color)
  end
end
