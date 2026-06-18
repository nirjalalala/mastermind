# Controllers are thin — they receive HTTP requests, call domain methods, and redirect/render.
# No game logic lives here; all of it is in Game, Code, and ComputerPlayer.
class GamesController < ApplicationController
  # allow_unauthenticated_access skips the require_authentication before_action
  # for these actions — guests can play without an account.
  allow_unauthenticated_access only: [:new, :create, :show, :update, :leaderboard]

  # GET /games/new
  def new
  end

  # GET /leaderboard
  # Shows the top 20 fastest wins. Only games tied to a user account appear here.
  # guests' games are private and never show up in the public leaderboard.
  def leaderboard
    # includes(:user) avoids N+1 queries — loads all associated users in one SQL JOIN.
    @top_games = Game
      .where(status: "won", role: "guesser")
      .where.not(user_id: nil)
      .includes(:user)
      .order("json_array_length(guesses::json) ASC")
      .limit(20)
  end

  # POST /games
  # Handles both roles from the two forms on the new page.
  def create
    role = params[:role]

    if role == "setter"
      secret_code = build_code_from_params(:secret)

      unless secret_code.valid?
        flash[:alert] = "Invalid secret code — pick exactly 4 valid colors."
        return redirect_to new_game_path
      end

      @game = Game.new(role: "setter", secret_code: secret_code.to_s)
    else
      @game = Game.new(role: "guesser")
    end

    # Current.user is nil for guests — the association is optional so this is fine.
    @game.user = Current.user
    @game.save!
    redirect_to @game
  end

  # GET /games/:id
  def show
    @game = Game.find(params[:id])
  end

  # PATCH /games/:id
  def update
    @game = Game.find(params[:id])

    unless @game.playing?
      redirect_to @game and return
    end

    if @game.setter?
      @game.computer_turn!
      redirect_to @game
    else
      guess_code = build_code_from_params(:guess)

      if guess_code.valid?
        @game.submit_guess(guess_code)
        redirect_to @game
      else
        flash.now[:alert] = "Invalid guess — pick exactly 4 valid colors."
        render :show, status: :unprocessable_entity
      end
    end
  end

  private

  def build_code_from_params(key)
    pegs = (0...Code::LENGTH).map { |i| params.dig(key, "peg_#{i}").to_s.strip }
    Code.new(pegs)
  end
end
