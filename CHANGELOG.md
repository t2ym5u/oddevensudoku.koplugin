# Changelog

All notable changes to this project will be documented in this file.

## [1.0.0] - 2026-11-30

### Added
- First release: 9×9 Sudoku with 30 cells marked even (grey square) or
  odd (ring). The marks are cell constraints of sudoku-common's solver, so
  the generator digs out the clues they make unnecessary: four levels from
  about 37 to 16 given digits, all solved by reasoning alone. Hint, notes,
  undo, check (wrong parity flagged), show solution, auto-save.
- Needs sudoku-common 1.13.0 (cell constraints).
