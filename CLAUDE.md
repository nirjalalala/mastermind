# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

A Ruby on Rails implementation of the classic **Mastermind** board game, built as a learning project. The code-breaker must guess a 4-peg secret code (chosen from 6 colors) within 12 turns. After each guess the game returns two counts: exact matches (right color, right position) and color matches (right color, wrong position).

## Development Phases

**Phase 1 — Computer sets code, human guesses.**
**Phase 2 — Player chooses role: human guesses OR human sets code and computer guesses.**
**Phase 3 — Computer guesser uses a smart strategy (not pure random): keep exact-match pegs, reuse misplaced colors in new positions next turn.**

Always commit working code at the end of each phase before starting the next.

## Game Rules Reference

- Code length: 4 pegs. Colors: 6 (e.g. red, green, blue, yellow, orange, purple). Duplicates allowed.
- Feedback per guess: `exact` (black peg) = right color + right position; `color` (white peg) = right color + wrong position. Pegs are not double-counted.
- Max turns: 12. Win = 4 exacts. Lose = turns exhausted without winning.

## Rails Commands

```bash
# First-time setup
bundle install
rails db:create db:migrate

# Development server
rails server          # http://localhost:3000

# Generate resources
rails generate model Game
rails generate controller Games
rails generate migration AddColumnToGames column:type

# Database
rails db:migrate
rails db:rollback     # undo last migration

# Tests
bundle exec rails test                  # all tests
bundle exec rails test test/models/     # model tests only
bundle exec rails test test/FILE:LINE   # single test

# Console (REPL with full Rails env)
rails console
```

## Planned Architecture

This project uses OOP with single-responsibility classes. Keep game logic out of controllers and views.

### Core domain objects (models or plain Ruby objects under `app/models/`)

| Class | Responsibility |
|---|---|
| `Game` | Owns game state: secret code, all guesses, turn count, status (`:playing`, `:won`, `:lost`). Active Record model persisted to DB. |
| `Code` | Value object: an array of 4 color symbols. Knows how to score itself against another `Code` (returns `{ exact:, color: }`). No DB table needed — serialized inside `Game`. |
| `HumanPlayer` | Wraps human input; validates and parses a guess string into a `Code`. |
| `ComputerPlayer` | Encapsulates AI guessing strategy. Accepts the full guess history and returns the next `Code`. Subclass or strategy object to keep phases clean. |

### OOP design rules to follow

- `Code#score(other_code)` is pure logic — no I/O, fully unit-testable.
- `ComputerPlayer` should be swappable (strategy pattern): a `RandomStrategy` for Phase 2 baseline and a `SmartStrategy` for Phase 3.
- Controllers are thin: instantiate domain objects, call one method, pass result to view. No game logic in controllers.
- Use Rails validations on `Game` for DB-level constraints; use `Code` for guess-level rules.

### Database schema (starting point)

```
games
  role         string   # "guesser" or "setter"
  secret_code  string   # serialized array, e.g. "red,blue,red,green"
  guesses      text     # serialized array of guess rows
  status       string   # "playing", "won", "lost"
  created_at / updated_at
```

### Routes

```ruby
resources :games, only: [:new, :create, :show, :update]
root to: "games#new"
```

`GET /games/new` — role selection + (if setter) code entry form  
`POST /games` — create game, redirect to show  
`GET /games/:id` — show board + guess form  
`PATCH /games/:id` — submit a guess, re-render board with feedback

## Code Style

- Follow standard Ruby style (2-space indent, snake_case methods/variables, CamelCase classes).
- Write comments that explain *why*, not *what* — especially for the scoring algorithm and AI strategy logic, which are non-obvious.
- Every public method on `Code`, `HumanPlayer`, and `ComputerPlayer` should have a corresponding unit test.
- Use Rails MiniTest (default); no need to add RSpec.
