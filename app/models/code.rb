# Represents a 4-peg Mastermind code (either the secret or a guess).
# This is a plain Ruby object — no database, no inheritance.
class Code
  COLORS = %w[red green blue yellow orange purple].freeze
  LENGTH = 4

  attr_reader :pegs

  def initialize(pegs)
    @pegs = pegs.map(&:to_s)
  end

  # Builds a random code for the computer to use as the secret.
  def self.random
    new(Array.new(LENGTH) { COLORS.sample })
  end

  # Builds a Code from a comma-separated string ("red,blue,red,green").
  def self.from_s(str)
    new(str.split(","))
  end

  def to_s
    @pegs.join(",")
  end

  def valid?
    @pegs.length == LENGTH && @pegs.all? { |p| COLORS.include?(p) }
  end

  # Returns how well +guess+ matches this (secret) code.
  # { exact: n, color: n }
  #
  # Algorithm:
  #   1. Exact matches are counted first and removed from consideration.
  #   2. Remaining secret pegs are compared against remaining guess pegs
  #      for color-only matches — each peg is used at most once.
  def score(guess)
    secret_remaining = []
    guess_remaining  = []

    exact = 0
    @pegs.each_with_index do |secret_peg, i|
      if secret_peg == guess.pegs[i]
        exact += 1
      else
        secret_remaining << secret_peg
        guess_remaining  << guess.pegs[i]
      end
    end

    # Count color matches without double-counting.
    color = 0
    guess_remaining.each do |peg|
      idx = secret_remaining.index(peg)
      if idx
        color += 1
        secret_remaining.delete_at(idx)
      end
    end

    { exact: exact, color: color }
  end

  # Returns per-position feedback as an array of symbols.
  # e.g. [:exact, :miss, :color, :exact]
  #
  # This is used exclusively for the computer-guesser mode (modified rules).
  # Telling the computer WHICH positions were exact — not just how many — lets it
  # lock those positions in on the next guess, which is the core of the smart strategy.
  # A human player never sees this level of detail; they only see the counts from score().
  def score_detailed(guess)
    result           = Array.new(LENGTH, :miss)
    secret_remaining = []
    free_positions   = []  # positions that weren't exact

    # First pass: mark exact positions.
    @pegs.each_with_index do |secret_peg, i|
      if secret_peg == guess.pegs[i]
        result[i] = :exact
      else
        secret_remaining << secret_peg
        free_positions   << i
      end
    end

    # Second pass: among the non-exact positions, find color matches.
    free_positions.each do |i|
      idx = secret_remaining.index(guess.pegs[i])
      if idx
        result[i] = :color
        secret_remaining.delete_at(idx)  # consume so it can't match twice
      end
    end

    result
  end
end
