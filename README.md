# Mastermind

A Ruby on Rails implementation of the classic Mastermind board game. Built as a learning project covering OOP design, Rails MVC, user authentication, and PostgreSQL deployment.

**Live app**: https://mastermind-production-9369.up.railway.app/

---

## Game Rules

- Crack a secret 4-peg code made from 6 colors (red, green, blue, yellow, orange, purple). Duplicates allowed.
- After each guess you get two counts: **exact** (right color, right position) and **color** (right color, wrong position).
- Win by getting 4 exacts within 12 turns.
- Play as the **guesser** (computer sets the code) or the **setter** (you set the code, computer guesses).

---

## Features

- Phase 1 — Computer sets a random secret code; human guesses with feedback each turn
- Phase 2 — Role selection: human guesser or human setter with computer guesser
- Phase 3 — Smart computer strategy: keeps exact-match pegs, reuses misplaced colors in new positions
- Phase 4 — User accounts (sign up / log in) and a public leaderboard ranked by fewest guesses

---

## Local Development

**Requirements**: Ruby 3.4.6, Bundler, SQLite3

```bash
git clone https://github.com/nirjalalala/mastermind.git
cd mastermind
bundle install
rails db:create db:migrate
rails server
```

Open http://localhost:3000.

**Run tests:**
```bash
bundle exec rails test
```

---

## Architecture

| Class | Responsibility |
|---|---|
| `Game` | Active Record model — owns secret code, all guesses, turn count, status |
| `Code` | Value object — array of 4 color symbols, pure `score` method returns `{ exact:, color: }` |
| `HumanPlayer` | Validates and parses a guess string into a `Code` |
| `ComputerPlayer` | AI guesser with swappable strategy (`RandomStrategy` / `SmartStrategy`) |

Controllers are thin: instantiate domain objects, call one method, pass result to the view. All game logic lives in models.

---

## Deployment

Deployed on [Railway](https://railway.app) with [Neon.tech](https://neon.tech) PostgreSQL. See `DEPLOY.md` (gitignored, shared separately) for secrets and full deployment notes.

**Stack**: Rails 8 · Puma · PostgreSQL · Railway · Neon.tech
