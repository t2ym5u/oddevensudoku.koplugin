# Changelog

All notable changes to this project will be documented in this file.

## [1.0.1] - 2026-12-09

### Changed
- Picks up sudoku-common 1.15.0: a Records screen (puzzles solved, best
  times, streaks), Daily Challenge solves counted, and the shared Display
  setting (larger digits, thicker lines, controls on the left in landscape).

## [1.0.0] - 2026-11-30

### Added
- First release: 9×9 Sudoku with 30 cells marked even (grey square) or
  odd (ring). The marks are cell constraints of sudoku-common's solver, so
  the generator digs out the clues they make unnecessary: four levels from
  about 37 to 16 given digits, all solved by reasoning alone. Hint, notes,
  undo, check (wrong parity flagged), show solution, auto-save.
- Needs sudoku-common 1.13.0 (cell constraints).
