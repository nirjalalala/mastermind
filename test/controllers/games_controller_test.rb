require "test_helper"

class GamesControllerTest < ActionDispatch::IntegrationTest
  # ---- new ----

  test "GET /games/new returns 200" do
    get new_game_path
    assert_response :success
  end

  # ---- create (guesser role) ----

  test "POST /games with role=guesser creates a game and redirects" do
    assert_difference("Game.count", 1) do
      post games_path, params: { role: "guesser" }
    end
    assert_redirected_to game_path(Game.last)
    assert_equal "guesser", Game.last.role
  end

  # ---- create (setter role) ----

  test "POST /games with role=setter and valid code creates a game" do
    assert_difference("Game.count", 1) do
      post games_path, params: {
        role: "setter",
        secret: { peg_0: "red", peg_1: "green", peg_2: "blue", peg_3: "yellow" }
      }
    end
    assert_redirected_to game_path(Game.last)
    assert_equal "setter", Game.last.role
    assert_equal "red,green,blue,yellow", Game.last.secret_code
  end

  test "POST /games with role=setter and invalid code redirects back to new" do
    assert_no_difference("Game.count") do
      post games_path, params: {
        role: "setter",
        secret: { peg_0: "notacolor", peg_1: "green", peg_2: "blue", peg_3: "yellow" }
      }
    end
    assert_redirected_to new_game_path
  end

  # ---- show ----

  test "GET /games/:id returns 200" do
    game = Game.create!(role: "guesser")
    get game_path(game)
    assert_response :success
  end

  # ---- update (guesser role — human submits guess) ----

  test "PATCH /games/:id with valid guess redirects back to board" do
    game = Game.create!(role: "guesser")
    patch game_path(game), params: {
      guess: { peg_0: "red", peg_1: "green", peg_2: "blue", peg_3: "yellow" }
    }
    assert_redirected_to game_path(game)
    assert_equal 1, game.reload.guesses.length
  end

  test "PATCH /games/:id with invalid guess re-renders board" do
    game = Game.create!(role: "guesser")
    patch game_path(game), params: {
      guess: { peg_0: "notacolor", peg_1: "green", peg_2: "blue", peg_3: "yellow" }
    }
    assert_response :unprocessable_entity
  end

  # ---- update (setter role — trigger computer guess) ----

  test "PATCH /games/:id on setter game triggers computer guess" do
    game = Game.create!(role: "setter", secret_code: "red,green,blue,yellow")
    patch game_path(game)
    assert_redirected_to game_path(game)
    assert_equal 1, game.reload.guesses.length
  end
end
