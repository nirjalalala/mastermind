# Controllers are the middlemen between the browser and our domain objects.
# Rule: keep controllers thin. They should only:
#   1. Receive the HTTP request
#   2. Call the appropriate model/domain method
#   3. Redirect or render a view
# No game logic lives here — that all lives in Game and Code.
class GamesController < ApplicationController
  # GET /games/new
  # Just renders the "Start a new game" page. No logic needed.
  def new
  end

  # POST /games
  # Creates a new Game row. The secret code and status are set automatically
  # by the before_create callback in Game — the controller doesn't need to
  # know anything about that.
  def create
    @game = Game.new
    @game.save!
    # redirect_to sends the browser to GET /games/:id (the show action).
    # Without this redirect the browser would stay on /games after POST,
    # which would re-submit the form on refresh (the "Post/Redirect/Get" pattern).
    redirect_to @game
  end

  # GET /games/:id
  # Loads the game from the database and renders the board.
  # @game is set as an instance variable (@ prefix) so the view can access it.
  def show
    @game = Game.find(params[:id])
  end

  # PATCH /games/:id
  # Receives a guess from the form, validates it, and advances the game.
  def update
    @game = Game.find(params[:id])

    # Guard: ignore submissions if the game is already over.
    unless @game.playing?
      redirect_to @game and return
    end

    guess_code = build_guess_from_params

    if guess_code.valid?
      @game.submit_guess(guess_code)
      redirect_to @game
    else
      # If the guess was invalid (wrong color name, wrong length), re-render
      # the show view with an error message.
      flash.now[:alert] = "Invalid guess — pick exactly 4 valid colors."
      render :show, status: :unprocessable_entity
    end
  end

  private

  # Reads the four color dropdowns from the form and assembles a Code object.
  # params[:guess] will be { "peg_0" => "red", "peg_1" => "blue", ... }
  def build_guess_from_params
    pegs = (0...Code::LENGTH).map { |i| params.dig(:guess, "peg_#{i}").to_s.strip }
    Code.new(pegs)
  end
end
