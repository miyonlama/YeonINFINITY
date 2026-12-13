-- Offline fake-game tests for YeonINFINITY v104.
-- Run: <lune> run test_fake_game.lua
-- Copies the exact egg cost / egg list keep rules from the ship file
-- and checks them against fake game data, so cost and list bugs show
-- here before anyone goes in game. Travel and finder rules are
-- covered by the in-game self-test report (needs the real client).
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

print(("RESULT %d pass, %d fail"):format(pass, fail))
if fail > 0 then error("fake-game tests failed") end
