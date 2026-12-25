local seeds={{id="gold",b={65,139,79,16,3,207,133,201,126,26,73,139,71,8}},{id="craft",b={95,16,139,195,72,139,92,36,64,72,139,116,36,72,72,139,124,36,80}},{id="items",b={65,41,80,16,68,139,226}},{id="weight",b={243,15,89,193,243,15,88,248,73,139}}}
local M={}
local function slot(ctx,i) return ctx.fixture.modules[1].dataAddress+0x100+i*0x100 end
local function named(ctx,name) for i,s in ipairs(seeds) do if s.id==name then return slot(ctx,i) end end end
local function cave(at) return at+5+readInteger(at+1,true) end
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b)) end
function M.setup(ctx)
 for i,s in ipairs(seeds) do writeBytes(slot(ctx,i),s.b) end
end
function M.restored(ctx)
 for i,s in ipairs(seeds) do local b=readBytes(slot(ctx,i),#s.b,true);for j,x in ipairs(s.b) do eq(b[j],x) end end
end
function M.seedPointer(ctx)
 local who=named(ctx,"identity")
 local actor=ctx.fixture.modules[1].dataAddress+0x5000
 writeQword(cave(who)+0x800+3*8,actor)
 writeInteger(actor+0xB11,10)
end
function M.added(ctx) eq(readInteger(ctx.fixture.modules[1].dataAddress+0x5000+0xB11),11) end
function M.removed(ctx) eq(readInteger(ctx.fixture.modules[1].dataAddress+0x5000+0xB11),9) end
function M.seedGold(ctx)
 local at=named(ctx,"gold"); local ptr=ctx.fixture.modules[1].dataAddress+0x5000
 writeQword(cave(at)+0x800,ptr)
 writeInteger(ptr+0x10,10)
end
function M.gold(ctx) eq(readInteger(ctx.fixture.modules[1].dataAddress+0x5010),5500) end
function M.check_unlimited_items(ctx) assert(readBytes(slot(ctx,3)+0,1,true)[1]~=65) end
function M.check_unlimited_weight(ctx) assert(readBytes(slot(ctx,4)+0,1,true)[1]~=243) end
function M.check_easy_crafting(ctx) assert(readBytes(slot(ctx,2)+4,1,true)[1]~=72) end

return M
