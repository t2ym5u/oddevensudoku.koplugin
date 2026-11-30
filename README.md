# oddevensudoku.koplugin

An odd-even Sudoku plugin for [KOReader](https://github.com/koreader/koreader).

## Screenshot

![Screenshot](images/oddevensudoku.png)

## Rules

Classic 9×9 Sudoku rules, and some cells are marked: a grey square holds an
even digit, a ring an odd one. The marks are part of the puzzle: fewer digits
are given than in a classic Sudoku, and the grid has a single solution only
with them.

## Features

- **Four difficulty levels** — about 37, 28, 22 and 16 given digits; every
  puzzle is solved by reasoning alone, the marks included (sudoku-common's
  logic solver reads them), never by guessing
- **Hint** — names the row, column or box that is about to give, then the
  technique, then fills the cell
- **Check** flags a digit of the wrong parity on a marked cell
- **Notes**, **Undo**, **Show solution**, **auto-save**

## Installation

1. Download `oddevensudoku.koplugin.zip` from the [latest release](../../releases/latest).
2. Extract it into KOReader's `plugins/` directory.
3. Restart KOReader.
4. Open the menu → **Tools** → **Games** → **Sudoku** → **Odd-Even Sudoku**.
