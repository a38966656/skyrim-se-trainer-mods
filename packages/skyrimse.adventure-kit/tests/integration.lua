local seeds = {
  { id = "identity", b = { 72, 139, 1, 255, 144, 128, 3, 0, 0, 72, 133, 192, 116, 35, 72 } },
  { id = "damage",   b = { 243, 15, 17, 52, 175, 72, 139, 203, 243, 15, 92, 241 } },
  { id = "perks",    b = { 15, 182, 128, 17, 11, 0, 0 } },
  { id = "speed",    b = { 243, 15, 16, 150, 140, 0, 0, 0, 15, 40, 194, 243, 65, 15, 89, 194 } },
  { id = "shout",    b = { 72, 139, 65, 16, 72, 133, 192, 116, 5, 243, 15, 17, 72, 24, 195 } },
  { id = "souls",    b = { 243, 15, 16, 65, 4, 243, 15, 88, 1, 243, 15, 88, 65, 8, 195 } },
  { id = "beast",    b = { 72, 133, 237, 116, 11, 243, 72, 15, 44, 125, 52, 59, 199, 15, 66, 248 } },
  { id = "fall_a",   b = { 15, 40, 240, 15, 87, 201, 15, 47, 241, 118, 16, 72, 131, 1, 0, 51, 192 } },
  { id = "jump_a",   b = { 15, 17, 143, 144, 0, 0, 0, 255, 80, 16, 243, 15, 16 } },
}
local M = {}
local function slot(ctx, i) return ctx.fixture.modules[1].dataAddress + 0x100 + i * 0x100 end
local function named(ctx, name) for i, s in ipairs(seeds) do if s.id == name then return slot(ctx, i) end end end
local function cave(at) return at + 5 + readInteger(at + 1, true) end
local function eq(a, b) assert(a == b, tostring(a) .. " ~= " .. tostring(b)) end
local function near(a, b) assert(math.abs(a - b) < 0.01, tostring(a) .. " !~ " .. tostring(b)) end

function M.setup(ctx)
  for i, s in ipairs(seeds) do writeBytes(slot(ctx, i), s.b) end
end

function M.restored(ctx)
  for i, s in ipairs(seeds) do
    local b = readBytes(slot(ctx, i), #s.b, true)
    for j, x in ipairs(s.b) do eq(b[j], x) end
  end
end

function M.seedPointer(ctx)
  local who = named(ctx, "identity")
  local actor = ctx.fixture.modules[1].dataAddress + 0x5000
  local stats = ctx.fixture.modules[1].dataAddress + 0x7000
  writeQword(cave(who) + 0x800 + 3 * 8, actor)
  writeQword(cave(who) + 0x800 + 6 * 8, stats)
  writeBytes(actor + 0xB11, 10)
  writeFloat(stats + 0x50, 100.0)
  writeFloat(stats + 0x54, 100.0)
  writeFloat(stats + 0x58, 100.0)
end

function M.added(ctx) eq(readBytes(ctx.fixture.modules[1].dataAddress + 0x5000 + 0xB11, 1, true)[1], 11) end
function M.removed(ctx) eq(readBytes(ctx.fixture.modules[1].dataAddress + 0x5000 + 0xB11, 1, true)[1], 9) end
function M.perks_42(ctx) eq(readBytes(ctx.fixture.modules[1].dataAddress + 0x5000 + 0xB11, 1, true)[1], 42) end
function M.stats_updated(ctx)
  local stats = ctx.fixture.modules[1].dataAddress + 0x7000
  near(readFloat(stats + 0x50), 1500.0)
  near(readFloat(stats + 0x54), 800.0)
  near(readFloat(stats + 0x58), 600.0)
end

function M.check_unlimited_health_1(ctx) eq(readInteger(cave(named(ctx, "damage")) + 0x800 + 0), 1) end
function M.check_unlimited_health_0(ctx) eq(readInteger(cave(named(ctx, "damage")) + 0x800 + 0), 0) end
function M.check_unlimited_stamina_1(ctx) eq(readInteger(cave(named(ctx, "damage")) + 0x800 + 8), 1) end
function M.check_unlimited_stamina_0(ctx) eq(readInteger(cave(named(ctx, "damage")) + 0x800 + 8), 0) end
function M.check_unlimited_mana_1(ctx) eq(readInteger(cave(named(ctx, "damage")) + 0x800 + 16), 1) end
function M.check_unlimited_mana_0(ctx) eq(readInteger(cave(named(ctx, "damage")) + 0x800 + 16), 0) end
function M.check_one_hit_kill_1(ctx) eq(readInteger(cave(named(ctx, "damage")) + 0x800 + 24), 1) end
function M.check_one_hit_kill_0(ctx) eq(readInteger(cave(named(ctx, "damage")) + 0x800 + 24), 0) end
function M.check_unlimited_perks(ctx) assert(readBytes(named(ctx, "perks"), 1, true)[1] ~= 15) end
function M.check_super_speed(ctx)
  assert(readBytes(named(ctx, "speed"), 1, true)[1] == 0xE9)
  near(readFloat(cave(named(ctx, "speed")) + 0x800), 4.0)
end
function M.check_move_mult(ctx)
  assert(readBytes(named(ctx, "speed"), 1, true)[1] == 0xE9)
  near(readFloat(cave(named(ctx, "speed")) + 0x800), 3.5)
end
function M.check_speed_off(ctx) eq(readBytes(named(ctx, "speed"), 1, true)[1], 243) end
function M.check_fall_on(ctx) eq(readBytes(named(ctx, "fall_a"), 1, true)[1], 0xE9) end
function M.check_fall_off(ctx) eq(readBytes(named(ctx, "fall_a"), 1, true)[1], 15) end
function M.check_jump_on(ctx)
  eq(readBytes(named(ctx, "jump_a"), 1, true)[1], 0xE9)
  near(readFloat(cave(named(ctx, "jump_a")) + 0x800), 2.5)
end
function M.check_jump_off(ctx) eq(readBytes(named(ctx, "jump_a"), 1, true)[1], 15) end
function M.check_game_speed_2(ctx) near(speed.get(), 2.0) end
function M.check_game_speed_1(ctx) near(speed.get(), 1.0) end
function M.check_instant_shout(ctx) assert(readBytes(named(ctx, "shout"), 1, true)[1] ~= 72) end
function M.check_unlimited_dragon_souls(ctx) assert(readBytes(named(ctx, "souls"), 1, true)[1] ~= 243) end

function M.runShout(ctx)
  local object = ctx.fixture.modules[1].dataAddress + 0x6000
  local state = object + 0x100
  writeQword(object + 0x10, state)
  writeFloat(state + 0x18, 50)
  local result, err = executeCodeEx(0, 1000, named(ctx, "shout"), object)
  assert(result ~= nil, tostring(err))
  eq(readFloat(state + 0x18), 0)
end

function M.runSouls(ctx)
  local base = ctx.fixture.modules[1].dataAddress + 0x6000
  writeQword(cave(named(ctx, "identity")) + 0x800 + 4 * 8, base)
  writeFloat(base + 0x20, 1)
  writeFloat(base + 0x24, 0)
  writeFloat(base + 0x28, 0)
  local result, err = executeCodeEx(0, 1000, named(ctx, "souls"), base + 0x20)
  assert(result ~= nil, tostring(err))
  eq(readFloat(base + 0x20), 999)
end

return M
