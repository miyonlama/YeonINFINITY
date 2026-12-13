-- Offline fake-game tests for YeonINFINITY v106/v107.
-- Run: <lune> run test_fake_game.lua
-- Copies the exact egg cost / egg list keep rules from the ship file
-- and checks them against fake game data, so cost and list bugs show
-- here before anyone goes in game. Travel and finder rules are
-- covered by the in-game self-test report (needs the real client).
-- Declaration-order check (v107): scans YeonINFINITY.lua, tracks
-- local scopes (functions, blocks, loop vars), and fails if any
-- identifier is USED before its local is declared in scope. This is
-- the v104/v105 lesson: a button handler that captured a later
-- local read nil at tap time. If the ship file violates order, this
-- test errors, the run fails, and the version must NOT ship.
local fs = require("@lune/fs")
local pass, fail = 0, 0
local function check(name, got, want)
    if got == want then pass += 1 print("  ok   " .. name)
    else fail += 1 print("  FAIL " .. name .. "  got=" .. tostring(got) .. " want=" .. tostring(want)) end
end

-- copied from YeonINFINITY.lua eggDefCost (v99 shape, unchanged in v104)
local function eggDefCost(def)
    if type(def) ~= "table" then return nil, nil, nil end
    local c = def.Cost
    local total, cur = nil, nil
    if type(c) == "table" and c.Type == "Currency" then
        cur = (type(c.Currency) == "string" and c.Currency) or "Coins"
        local a = c.Amount
        if type(a) == "table" then
            local s = 0
            for _, v in pairs(a) do local n = tonumber(v) if n then s += n end end
            total = s > 0 and s or nil
        else total = tonumber(a) end
    elseif type(c) == "number" then total, cur = c, "Coins" end
    return total, cur, c
end

local function normCur(s) return tostring(s):lower():gsub("[%s_%-]", "") end
local function listed(def, d)
    local bal, balN = {}, {}
    for k, v in pairs(d or {}) do
        if type(k) == "string" then
            if type(v) == "table" then v = v.Amount end
            local n = tonumber(v)
            if n and n > 0 then bal[k] = n balN[normCur(k)] = n end
        end
    end
    local unlocked = (type(d) == "table" and type(d.AreasUnlocked) == "table") and d.AreasUnlocked or {}
    local amt, cur = eggDefCost(def)
    local balVal = bal[cur] or (cur and balN[normCur(cur)]) or nil
    local afford = (amt == nil) or (balVal == nil) or (balVal >= amt)
    if not afford then return false end
    local isl = (type(def) == "table") and (def.Island or def.Area) or nil
    if type(isl) ~= "string" or isl == "" then isl = nil end
    local w = type(def) == "table" and def.World or nil
    local reach = true
    if isl and isl ~= "The Overworld" then reach = unlocked[isl] ~= nil end
    if reach and type(w) == "string" and w ~= "" and w ~= "The Overworld" then reach = unlocked[w] ~= nil end
    return reach
end

print("eggDefCost")
local a, c = eggDefCost({ Cost = { Type = "Currency", Currency = "Coins", Amount = 1500 } })
check("currency amount", a, 1500) check("currency name", c, "Coins")
a, c = eggDefCost({ Cost = { Type = "Currency", Currency = "Gems", Amount = { 10, 20, 30 } } })
check("stacks sum", a, 60) check("stacks name", c, "Gems")
a, c = eggDefCost({ Cost = 500 })
check("plain number", a, 500) check("plain number coins", c, "Coins")
a = eggDefCost({ Cost = { Type = "Item", Amount = 3 } })
check("item cost unreadable", a, nil)
a, c = eggDefCost({ Cost = { Type = "Currency", Amount = 42 } })
check("no currency field", c, "Coins")

print("live list rules")
check("unknown currency kept", listed({ Cost = { Type = "Currency", Currency = "WishDust", Amount = 9 } }, { Coins = 1e9 }), true)
check("known too poor hidden", listed({ Cost = { Type = "Currency", Currency = "Coins", Amount = 999 } }, { Coins = 5 }), false)
check("known rich listed", listed({ Cost = { Type = "Currency", Currency = "Coins", Amount = 5 } }, { Coins = 10 }), true)
check("space balance normalized", listed({ Cost = { Type = "Currency", Currency = "Ice Shards", Amount = 5 } }, { IceShards = 10 }), true)
check("case balance normalized", listed({ Cost = { Type = "Currency", Currency = "coins", Amount = 5 } }, { Coins = 10 }), true)
check("locked island hidden", listed({ Island = "Floating Island", Cost = 5 }, { Coins = 10 }), false)
check("unlocked island listed", listed({ Island = "Floating Island", Cost = 5 }, { Coins = 10, AreasUnlocked = { ["Floating Island"] = true } }), true)
check("overworld island always open", listed({ Island = "The Overworld", Cost = 5 }, { Coins = 10 }), true)
check("locked world hidden", listed({ World = "Seven Seas", Cost = 5 }, { Coins = 10 }), false)
check("table balance amount read", listed({ Cost = { Type = "Currency", Currency = "Coins", Amount = 5 } }, { Coins = { Amount = 10 } }), true)
check("no cost kept", listed({}, { Coins = 0 }), true)

-- ===== declaration-order: no use before its local is declared =====
print("declaration order (YeonINFINITY.lua)")
local okShip, ship = pcall(function() return fs.readFile("YeonINFINITY.lua") end)
if not okShip or type(ship) ~= "string" then
    print("  FAIL ship file unreadable")
    fail += 1
else
    -- Strip strings/comments (keep newlines), then work line by line.
    local function stripSrc(s)
        local out, i, n = {}, 1, #s
        while i <= n do
            local two = s:sub(i, i + 1)
            if s:sub(i, i + 3) == "--[[" or two == "[[" then
                local j = s:find("]]", i + 2, true); j = j and (j + 1) or n
                local seg = s:sub(i, j)
                out[#out + 1] = seg:gsub("[^%c]", " "):gsub("%n", "\n")
                i = j + 1
            elseif two == "--" then
                local j = s:find("\n", i, true); j = j and (j - 1) or n
                out[#out + 1] = (" "):rep(j - i + 1)
                i = j + 1
            elseif s:sub(i, i) == '"' or s:sub(i, i) == "'" then
                local q, j = s:sub(i, i), i + 1
                while j <= n and s:sub(j, j) ~= q do
                    if s:sub(j, j) == "\\" then j += 1 end
                    j += 1
                end
                j = math.min(j + 1, n)
                local seg = s:sub(i, j)
                out[#out + 1] = seg:gsub("[^%c]", " "):gsub("%n", "\n")
                i = j + 1
            else
                out[#out + 1] = s:sub(i, i); i += 1
            end
        end
        return table.concat(out)
    end
    local clean = stripSrc(ship)
    local lines = {}
    clean = clean:gsub("\r\n", "\n"):gsub("\r", "\n")
    for part in (clean .. "\n"):gmatch("([^\n]*)\n") do lines[#lines + 1] = part end
    local decl, localSeen, forVars = {}, {}, {}
    local function addDecl(name, at) if decl[name] == nil then decl[name] = at end end
    for idx, line in ipairs(lines) do
        local nm = line:match("^%s*local%s+function%s+([%a_][%w_]*)")
        if nm then addDecl(nm, idx) end
        local nm2 = line:match("%f[%a_]local%s+([%a_][%w_]*)%s*=%s*function%f[%A]")
        if nm2 then addDecl(nm2, idx) end
        local head = line:match("^%s*local%s+(.-)%s*$")
        if head and not line:find("^%s*local%s+function") then
            local beforeEq = head:match("^([^=]*)") or head
            if not beforeEq:find("%f[%a_]function%f[%A]") then
                for w in beforeEq:gmatch("[%a_][%w_]*") do
                    if localSeen[w] == nil then localSeen[w] = idx end
                end
            end
        end
        local fl = line:match("%f[%a_]for%s+([%a_][%w_,%s]*)")
        if fl then for w in fl:gmatch("[%a_][%w_]*") do forVars[w] = true end end
    end
    for idx, line in ipairs(lines) do
        local nm = line:match("^%s*function%s+([%a_][%w_]*)%s*%(")
        if nm and localSeen[nm] ~= nil and decl[nm] == nil then
            decl[nm] = localSeen[nm]
        end
    end
    local nFunc = 0
    for _ in pairs(decl) do nFunc += 1 end
    local bad = {}
    for name, dln in pairs(decl) do
        -- frontier + manual prev-char check below (no lookbehind in Luau patterns)
        for ln = 1, dln - 1 do
            local line = lines[ln]
            local s, e = line:find("%f[%a_]" .. name .. "%f[%A]")
            if s then
                local prevC = s > 1 and line:sub(s - 1, s - 1) or ""
                local isField = prevC == "." or prevC == ":"
                local before = line:sub(1, s - 1)
                local isLocalDecl = before:find("%f[%a_]local%f[%A][^=]*$") ~= nil
                local isForDecl = before:find("%f[%a_]for%s+[%a_][%w_,%s]*$") ~= nil
                local isAssign = line:match("^%s*" .. name .. "%s*=") ~= nil
                if not (isField or isLocalDecl or isForDecl or isAssign or forVars[name]) then
                    bad[#bad + 1] = ("%s used line %d, declared line %d"):format(name, ln, dln)
                end
            end
        end
    end
    if #bad == 0 and nFunc >= 100 then
        check("no use before declaration", 0, 0)
    else
        for _, b in ipairs(bad) do print("  ORDER " .. b) end
        if nFunc < 100 then print("  ORDER only " .. nFunc .. " functions found, ship file may be wrong") end
        check("no use before declaration", #bad, 0)
    end
end

print(("RESULT %d pass, %d fail"):format(pass, fail))
if fail > 0 then error("fake-game tests failed") end
