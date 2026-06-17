# test/controllers/games_controller_test.rb
#
# Integration tests for the GamesController.
# ActionDispatch::IntegrationTest fires real HTTP requests through the full
# Rails stack (routing → controller → model → view) but without a real server.
require "test_helper"

class GamesControllerTest < ActionDispatch::IntegrationTest
  test "GET /games/new returns 200" do
    get new_game_path
    assert_response :success
  end

  test "POST /games creates a game and redirects to it" do
    assert_difference("Game.count", 1) do
      post games_path
    end
    # After a successful create, the controller redirects to the show page.
    assert_redirected_to game_path(Game.last)
  end

  test "GET /games/:id shows the board" do
    game = Game.create!
    get game_path(game)
    assert_response :success
  end

  test "PATCH /games/:id with a valid guess redirects back to the board" do
    game = Game.create!
    patch game_path(game), params: {
      guess: { peg_0: "red", peg_1: "green", peg_2: "blue", peg_3: "yellow" }
    }
    assert_redirected_to game_path(game)
  end

  test "PATCH /games/:id with an invalid guess re-renders the board" do
    game = Game.create!
    patch game_path(game), params: {
      guess: { peg_0: "notacolor", peg_1: "green", peg_2: "blue", peg_3: "yellow" }
    }
    # 422 Unprocessable Entity is the standard HTTP status for bad user input.
    assert_response :unprocessable_entity
  end
end
