# Coach Chess

Coach Chess is an offline chess practice game built with Godot 4.3. It gives you an unlimited number of games against a lightweight local chess engine, with move-by-move grades and coaching prompts.

## What is here

- A playable 2D chessboard with legal move highlights, check, checkmate, stalemate, castling, en passant, automatic queen promotion, repetition and the 50-move draw rule.
- Ten selectable opponent strengths, from Starter to Max.
- Unlimited new games. No account, network connection, subscription, or daily game limit.
- Move feedback from Brilliant through Blunder, notation, a move list, board flip, and two board color themes.
- Thirteen coach choices: Coach David, Magnus Carlsen, Hikaru Nakamura, Levy Rozman, Danny Rensch, Anna Cramling, Alexandra Botez, Andrea Botez, Mittens, Dr. Wolf, Sloane, Ruben, and Calvin.

The coach names identify public Chess.com coach options. Coach Chess is an independent project and is not affiliated with Chess.com or the named coaches. Coach cards, artwork, descriptions, and feedback text here are original and do not use Chess.com images or voices. The list follows the coach options described by [Chess.com in 2025](https://www.chess.com/news/view/choose-your-coach-on-chesscom) and its [2026 coach announcement](https://www.chess.com/news/view/announcing-mittens-and-other-coaches).

## Play

Open the folder in Godot 4.3 or later and run the project. Select one of your white pieces, then click a highlighted square. The built-in opponent replies as Black. Pick a coach and use the level slider to adjust its strength. Promotion chooses a queen automatically.

The engine is a compact local search written for this game. Its strength labels are practice levels, not calibrated Elo ratings. Move grades come from shallow position analysis and can miss deep tactics, so use them as learning hints rather than official game adjudication.

## Windows build

The GitHub Actions workflow exports a Windows x64 executable named `Coach-Chess.exe` and uploads it as a workflow artifact. Main-branch builds also publish a prerelease download.

## Project files

- `scripts/chess_core.gd` — chess rules, legal moves, move notation, evaluation, and opponent search.
- `scripts/chess_app.gd` — board, coach selection, move feedback, and menus.
- `scripts/coach_roster.gd` — coach profile labels and original coaching text.
- `scenes/main.tscn` — game entry scene.
