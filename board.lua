local _dir = debug.getinfo(1, "S").source:sub(2):match("(.*[/\\])") or "./"
local function lrequire_common(name)
    local key = _dir .. "common/" .. name
    if not package.loaded[key] then
        package.loaded[key] = assert(loadfile(_dir .. "common/" .. name .. ".lua"))()
    end
    return package.loaded[key]
end

local grid_utils       = lrequire_common("sudoku_grid_utils")
local puzzle_generator = lrequire_common("puzzle_generator")
local BaseBoard        = lrequire_common("base_board")

local emptyGrid        = grid_utils.emptyGrid
local emptyNotes       = grid_utils.emptyNotes
local emptyMarkerGrid  = grid_utils.emptyMarkerGrid
local copyGrid         = grid_utils.copyGrid
local copyNotes        = grid_utils.copyNotes

local generateSolvedBoard = puzzle_generator.generateSolvedBoard
local createPuzzle        = puzzle_generator.createPuzzle

local DEFAULT_DIFFICULTY = "medium"
local N = 9

-- Odd-even sudoku: classic 9x9 rules, and some cells are marked: a grey
-- square holds an even digit, a circle an odd one. The marks are read off
-- the solution (MARKS cells drawn at random) and given to the generator as
-- cell constraints (logic_solver.lua, "Cell constraints"), so it digs out
-- clues the marks make unnecessary: the puzzle needs them, and has a single
-- solution only with them.
local MARKS = 30

local EVEN_MASK, ODD_MASK = 0, 0
do
    local m = 1   -- bit of digit d, kept an integer
    for d = 1, N do
        if d % 2 == 0 then EVEN_MASK = EVEN_MASK + m else ODD_MASK = ODD_MASK + m end
        m = m * 2
    end
end

-- Marks as a string of 81 characters, row by row: "e" even, "o" odd, "."
-- unmarked.
local function emptyMarks()
    return string.rep(".", N * N)
end

local function marksFrom(solution, randInt)
    local cells = {}
    for i = 1, N * N do cells[i] = i end
    for i = #cells, 2, -1 do
        local j = randInt(i)
        cells[i], cells[j] = cells[j], cells[i]
    end
    local out = {}
    for i = 1, N * N do out[i] = "." end
    for k = 1, MARKS do
        local idx = cells[k]
        local r, c = math.floor((idx - 1) / N) + 1, (idx - 1) % N + 1
        out[idx] = solution[r][c] % 2 == 0 and "e" or "o"
    end
    return table.concat(out)
end

local function validMarks(s)
    return type(s) == "string" and #s == N * N and not s:find("[^eo%.]")
end

local OddEvenBoard = setmetatable({}, { __index = BaseBoard })
OddEvenBoard.__index = OddEvenBoard

function OddEvenBoard:new()
    local board = {
        n               = N,
        box_rows        = 3,
        box_cols        = 3,
        grid_id         = "9x9",
        marks           = emptyMarks(),
        puzzle          = emptyGrid(N),
        solution        = emptyGrid(N),
        user            = emptyGrid(N),
        conflicts       = emptyGrid(N),
        notes           = emptyNotes(N),
        wrong_marks     = emptyMarkerGrid(N),
        selected        = { row = 1, col = 1 },
        difficulty      = DEFAULT_DIFFICULTY,
        reveal_solution = false,
        undo_stack      = {},
    }
    setmetatable(board, self)
    board:recalcConflicts()
    return board
end

-- "e", "o" or nil for the cell (row, col).
function OddEvenBoard:getMark(row, col)
    local ch = self.marks:sub((row - 1) * N + col, (row - 1) * N + col)
    if ch == "." then return nil end
    return ch
end

-- The marks as logic_solver cell constraints (cached per marks string).
function OddEvenBoard:getConstraints()
    if self._cons_key ~= self.marks then
        local allowed = {}
        for idx = 1, N * N do
            local ch = self.marks:sub(idx, idx)
            if ch == "e" then allowed[idx] = EVEN_MASK
            elseif ch == "o" then allowed[idx] = ODD_MASK end
        end
        self._cons, self._cons_key = { allowed = allowed }, self.marks
    end
    return self._cons
end

-- Classic conflicts, plus a digit of the wrong parity on a marked cell.
function OddEvenBoard:recalcConflicts()
    BaseBoard.recalcConflicts(self)
    for r = 1, N do
        for c = 1, N do
            local v = self:getWorkingValue(r, c)
            local m = self:getMark(r, c)
            if v ~= 0 and m and ((m == "e") ~= (v % 2 == 0)) then
                self.conflicts[r][c] = true
            end
        end
    end
end

function OddEvenBoard:serialize()
    return {
        n               = N,
        box_rows        = self.box_rows,
        box_cols        = self.box_cols,
        grid_id         = self.grid_id,
        marks           = self.marks,
        puzzle          = copyGrid(self.puzzle, N),
        solution        = copyGrid(self.solution, N),
        user            = copyGrid(self.user, N),
        notes           = copyNotes(self.notes, N),
        wrong_marks     = copyGrid(self.wrong_marks, N),
        selected        = { row = self.selected.row, col = self.selected.col },
        difficulty      = self.difficulty,
        reveal_solution = self.reveal_solution,
    }
end

function OddEvenBoard:load(state)
    if not state or not state.puzzle or not state.solution or not state.user then
        return false
    end
    if not validMarks(state.marks) then return false end
    self.n        = N
    self.box_rows = 3
    self.box_cols = 3
    self.grid_id  = "9x9"
    self.marks    = state.marks
    self.puzzle      = copyGrid(state.puzzle, N)
    self.solution    = copyGrid(state.solution, N)
    self.user        = copyGrid(state.user, N)
    self.notes       = copyNotes(state.notes, N)
    self.wrong_marks = state.wrong_marks and copyGrid(state.wrong_marks, N) or emptyMarkerGrid(N)
    self.conflicts   = emptyGrid(N)
    self.difficulty  = state.difficulty or DEFAULT_DIFFICULTY
    self.undo_stack  = {}
    if state.selected then
        self.selected = {
            row = math.max(1, math.min(N, state.selected.row or 1)),
            col = math.max(1, math.min(N, state.selected.col or 1)),
        }
    else
        self.selected = { row = 1, col = 1 }
    end
    self.reveal_solution = state.reveal_solution or false
    self:recalcConflicts()
    return true
end

function OddEvenBoard:generate(difficulty, randInt, on_progress)
    randInt = randInt or math.random
    self.difficulty = difficulty or self.difficulty or DEFAULT_DIFFICULTY
    local solution = generateSolvedBoard(N, 3, 3, nil, randInt)
    self.marks = marksFrom(solution, randInt)
    local puzzle = createPuzzle(solution, self.difficulty, N, 3, 3, nil, randInt,
                                on_progress, self:getConstraints())
    self.puzzle          = puzzle
    self.solution        = solution
    self.user            = emptyGrid(N)
    self.notes           = emptyNotes(N)
    self.wrong_marks     = emptyMarkerGrid(N)
    self.selected        = { row = 1, col = 1 }
    self.reveal_solution = false
    self.undo_stack      = {}
    self:recalcConflicts()
end

function OddEvenBoard:isGiven(row, col)
    return self.puzzle[row][col] ~= 0
end

function OddEvenBoard:getWorkingValue(row, col)
    local given = self.puzzle[row][col]
    if given ~= 0 then return given end
    return self.user[row][col]
end

function OddEvenBoard:getDisplayValue(row, col)
    if self.reveal_solution then
        return self.solution[row][col], self:isGiven(row, col)
    end
    if self:isGiven(row, col) then
        return self.puzzle[row][col], true
    end
    local value = self.user[row][col]
    if value == 0 then return nil end
    return value, false
end

function OddEvenBoard:clearUndoHistory()
    self.undo_stack = {}
end

function OddEvenBoard:isConflict(row, col)
    return self.conflicts[row][col]
end

return {
    OddEvenBoard       = OddEvenBoard,
    DEFAULT_DIFFICULTY = DEFAULT_DIFFICULTY,
    MARKS              = MARKS,
}
