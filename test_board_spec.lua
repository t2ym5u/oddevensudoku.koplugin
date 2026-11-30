local DIR = debug.getinfo(1, "S").source:sub(2):match("(.*[/\\])") or "./"

package.preload["gettext"] = function()
    return setmetatable({}, { __call = function(_, s) return s end })
end
package.path = DIR .. "common/?.lua;" .. DIR .. "?.lua;" .. package.path

describe("Odd-even sudoku", function()
    local Mod, Board, LS

    setup(function()
        Mod = assert(loadfile(DIR .. "board.lua"))()
        Board = Mod.OddEvenBoard
        LS = require("logic_solver")
    end)

    local function newBoard(level, seed)
        math.randomseed(seed)
        local b = Board:new()
        b:generate(level, math.random)
        return b
    end

    it("marks MARKS cells, each with the parity of its solution digit", function()
        local b = newBoard("medium", 1)
        local k = 0
        for r = 1, 9 do
            for c = 1, 9 do
                local m = b:getMark(r, c)
                if m then
                    k = k + 1
                    assert.are.equal(m == "e", b.solution[r][c] % 2 == 0)
                end
            end
        end
        assert.are.equal(Mod.MARKS, k)
    end)

    it("the puzzle needs the marks: deducible with them, not without", function()
        local needed = 0
        for seed = 1, 4 do
            local b = newBoard("hard", seed)
            local with = LS.solve(b.puzzle, 9, 3, 3, nil, { cons = b:getConstraints() })
            assert.is_true(with.solved)
            local without = LS.solve(b.puzzle, 9, 3, 3, nil, {})
            if not without.solved then needed = needed + 1 end
        end
        assert.is_true(needed >= 3)
    end)

    it("hints reason with the marks", function()
        local b = newBoard("hard", 2)
        local guard = 0
        while guard < 81 do
            local step = LS.nextPlacement(b:getWorkingGrid(), 9, 3, 3, nil, { cons = b:getConstraints() })
            if not step then break end
            local p = step.placements[1]
            assert.are.equal(b.solution[p.r][p.c], p.digit)
            b.user[p.r][p.c] = p.digit
            guard = guard + 1
        end
        assert.are.equal(0, b:getRemainingCells())
    end)

    it("flags a digit of the wrong parity on a marked cell", function()
        local b = newBoard("easy", 3)
        for r = 1, 9 do
            for c = 1, 9 do
                local m = b:getMark(r, c)
                if m and b.puzzle[r][c] == 0 then
                    b.user[r][c] = (m == "e") and 1 or 2
                    b:recalcConflicts()
                    assert.is_true(b:isConflict(r, c))
                    return
                end
            end
        end
    end)

    it("round-trips the marks; refuses a save without them", function()
        local b = newBoard("easy", 4)
        local b2 = Board:new()
        assert.is_true(b2:load(b:serialize()))
        assert.are.equal(b.marks, b2.marks)
        local data = b:serialize()
        data.marks = nil
        assert.is_false(Board:new():load(data))
    end)
end)
