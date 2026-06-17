# ComputerPlayer — Phase 3: constraint-accumulating strategy.
#
# Phase 2 only looked at the LAST guess. Phase 3 walks the ENTIRE history on
# every turn and extracts three constraint sets before building a guess:
#
#   locked       — positions confirmed exact across ALL turns. These never change.
#   must_use     — colors confirmed present in the secret (ever scored :exact or
#                  :color) but not yet placed via a locked position.
#   absent       — colors that were guessed in some turn but NEVER scored :exact
#                  or :color. These are definitely not in the secret.
#   forbidden_at — for each color in must_use, all positions where it was proven
#                  wrong (:color result) across ALL turns.
#
# The guess is built in three steps:
#   1. Restore all locked positions.
#   2. Place must_use colors in free slots, avoiding their forbidden positions.
#   3. Fill remaining slots with non-absent colors.
#
# Limitation: duplicate colors in the secret are not tracked perfectly.
# (e.g. if the secret has two reds, the strategy treats red as a single presence.)
# This is acceptable for a learning project; a perfect solver (Knuth's algorithm)
# would require tracking minimum color counts, which adds significant complexity.
class ComputerPlayer
  def next_guess(guess_history)
    return Code.random if guess_history.empty?

    constraints = build_constraints(guess_history)
    build_guess(constraints)
  end

  private

  # Walk every past guess and accumulate everything we have learned.
  # Returns a constraints hash used by build_guess.
  def build_constraints(guess_history)
    locked       = {}                               # position => confirmed color
    forbidden_at = Hash.new { |h, k| h[k] = [] }  # color    => [wrong positions]
    ever_present = Set.new   # colors scored :exact or :color at least once
    ever_guessed = Set.new   # every color that has appeared in any guess

    guess_history.each do |entry|
      pegs   = entry["pegs"]
      result = entry["result"]

      pegs.each { |color| ever_guessed.add(color) }

      result.each_with_index do |status, i|
        color = pegs[i]
        case status
        when "exact"
          locked[i] = color
          ever_present.add(color)
        when "color"
          # Track each forbidden position once — no need to duplicate.
          forbidden_at[color] << i unless forbidden_at[color].include?(i)
          ever_present.add(color)
        end
        # :miss — color will land in `absent` below if never confirmed present.
      end
    end

    # A color is absent if it was tried but never confirmed to be in the secret.
    absent = (ever_guessed - ever_present).to_a

    # must_use: confirmed-present colors not already satisfied by a locked position.
    # Array subtraction removes every matching element, but ever_present is a Set
    # so no duplicates — this correctly leaves colors still needing placement.
    must_use = ever_present.to_a - locked.values

    { locked: locked, must_use: must_use, absent: absent, forbidden_at: forbidden_at }
  end

  # Build the next guess from the accumulated constraints.
  def build_guess(constraints)
    locked       = constraints[:locked]
    must_use     = constraints[:must_use]
    absent       = constraints[:absent]
    forbidden_at = constraints[:forbidden_at]

    new_pegs       = Array.new(Code::LENGTH)
    free_positions = (0...Code::LENGTH).reject { |i| locked.key?(i) }

    # Step 1: restore all confirmed-exact positions from the full history.
    locked.each { |pos, color| new_pegs[pos] = color }

    # Step 2: place each must_use color into a free slot.
    # Prefer a slot where we haven't already proven the color is wrong.
    must_use.each do |color|
      available = free_positions.select { |i| new_pegs[i].nil? }
      break if available.empty?

      preferred = available.reject { |i| forbidden_at[color].include?(i) }
      chosen    = (preferred.any? ? preferred : available).sample

      new_pegs[chosen] = color
      free_positions.delete(chosen)
    end

    # Step 3: fill any remaining empty positions.
    # Only draw from colors NOT in absent — we know those aren't in the secret.
    good_colors = Code::COLORS - absent
    good_colors = Code::COLORS if good_colors.empty?  # safety fallback

    new_pegs.each_with_index do |peg, i|
      next unless peg.nil?

      # Also avoid placing a must_use color back in a slot where it's forbidden.
      forbidden_here = forbidden_at.each_with_object([]) do |(color, positions), list|
        list << color if positions.include?(i)
      end

      candidates  = good_colors - forbidden_here
      new_pegs[i] = (candidates.any? ? candidates : good_colors).sample
    end

    Code.new(new_pegs)
  end
end
