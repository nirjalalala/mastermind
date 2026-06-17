# ComputerPlayer encapsulates the AI guessing strategy for Phase 2.
#
# It receives the full guess history and returns a Code for the next guess.
#
# Strategy (uses per-position "result" feedback stored with each computer guess):
#   1. First guess is random.
#   2. On each subsequent guess:
#      a. LOCK  — positions that were :exact keep the same color.
#      b. CARRY — colors that were :color must appear again, but NOT in the
#                 same position where they were wrong (forbidden position).
#      c. FILL  — remaining positions get a random color, avoiding any color
#                 that is forbidden at that specific position.
#
# This is a modified-rules strategy: we record which specific positions matched
# (not just the aggregate count) so the computer can act on that information.
class ComputerPlayer
  def next_guess(guess_history)
    return Code.random if guess_history.empty?

    last        = guess_history.last
    last_pegs   = last["pegs"]
    last_result = last["result"]

    locked   = {}  # position => color to lock in
    must_use = []  # [color, forbidden_position] — color that must appear, but not here

    last_result.each_with_index do |status, i|
      case status
      when "exact" then locked[i]  = last_pegs[i]
      when "color"  then must_use << [last_pegs[i], i]
      end
    end

    build_guess(locked, must_use)
  end

  private

  def build_guess(locked, must_use)
    new_pegs       = Array.new(Code::LENGTH)
    free_positions = (0...Code::LENGTH).reject { |i| locked.key?(i) }

    # Step 1: lock exact colors back into their same positions.
    locked.each { |pos, color| new_pegs[pos] = color }

    # Step 2: place each "carry" color somewhere in a free position,
    # preferring positions where it wasn't already proven wrong.
    must_use.each do |color, forbidden_pos|
      available = free_positions.select { |i| new_pegs[i].nil? }
      break if available.empty?

      preferred = available.reject { |i| i == forbidden_pos }
      chosen    = preferred.any? ? preferred.sample : available.sample

      new_pegs[chosen] = color
      free_positions.delete(chosen)
    end

    # Build a lookup: which colors are forbidden at each remaining free position.
    # This prevents the random fill from accidentally placing a carry-color
    # back in its known-wrong slot.
    forbidden_at = Hash.new { |h, k| h[k] = [] }
    must_use.each { |color, pos| forbidden_at[pos] << color }

    # Step 3: fill remaining empty positions with a random color,
    # retrying if the random pick happens to be a forbidden color for that slot.
    new_pegs.each_with_index do |peg, i|
      next unless peg.nil?

      forbidden = forbidden_at[i]
      candidates = Code::COLORS.reject { |c| forbidden.include?(c) }
      # If every color is somehow forbidden (edge case), fall back to any color.
      new_pegs[i] = (candidates.any? ? candidates : Code::COLORS).sample
    end

    Code.new(new_pegs)
  end
end
