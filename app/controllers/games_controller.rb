# Controllers are thin — they receive HTTP requests, call domain methods, and redirect/render.
# No game logic lives here; all of it is in Game, Code, and ComputerPlayer.
class GamesController < ApplicationController
  # GET /games/new
  def new
  end

  # POST /games
  # Handles both roles from the two forms on the new page.
  def create
    role = params[:role]

    if role == "setter"
      # Human is setting the code — read it from the form params.
      secret_code = build_code_from_params(:secret)

      unless secret_code.valid?
        flash[:alert] = "Invalid secret code — pick exactly 4 valid colors."
        return redirect_to new_game_path
      end

      @game = Game.new(role: "setter", secret_code: secret_code.to_s)
    else
      # Computer sets the code — role defaults to "guesser".
      @game = Game.new(role: "guesser")
    end

    @game.save!
    redirect_to @game
  end

  # GET /games/:id
  def show
    @game = Game.find(params[:id])
  end

  # PATCH /games/:id
  # For guesser role: the human submitted a guess.
  # For setter role:  the human clicked "Make computer guess".
  def update
    @game = Game.find(params[:id])

    unless @game.playing?
      redirect_to @game and return
    end

    if @game.setter?
      # Computer's turn — no form params needed, just advance the game.
      @game.computer_turn!
      redirect_to @game
    else
      # Human's turn.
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

  # Reads 4 color dropdowns from form params under the given key.
  # build_code_from_params(:guess)  → reads params[:guess][:peg_0..3]
  # build_code_from_params(:secret) → reads params[:secret][:peg_0..3]
  def build_code_from_params(key)
    pegs = (0...Code::LENGTH).map { |i| params.dig(key, "peg_#{i}").to_s.strip }
    Code.new(pegs)
  end
end
