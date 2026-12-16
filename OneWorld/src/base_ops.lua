local gen = require("src.general")
local utils = require("src.utils")
local wbaseMod = require("wBase_src.wBase_module")

local baseOps = {}

function baseOps.calculateRotationDirection()
    r2 = (utils.angularDistance(self.getRotation().y, 180) <= 90) and -1 or 1
end

function baseOps.rotBase()
    if not vBase or not wBase then return end
    local rotation = r90 == 0 and {0, r1, r3} or {r3, 90, r1}
    vBase.setRotation(rotation)
    if wpx == nil or wpx == wBase.getDescription() then
        wBase.setRotation(rotation)
        wbaseMod.SetLinks()
    end
end

function baseOps.FitBase(base)
    if isPVw() or not aBase or activeEdit or not base then return end
    local sc = base.getScale()
    if sc.x <= 0 or sc.z <= 0 then return end
    sc.x, sc.z = gen.round(sizeWPlate), gen.round(sizeWPlate)
    sc.y = 1
    JotBase(string.format("{%.2f;%d;%.2f}", sc.x, 1, sc.z))
    base.setScale(sc)
end

function baseOps.mvPoint()
    if treeMap[-1] < 2 then
        treeMap[-1] = treeMap[0]
    end
    if treeMap[-1] > treeMap[0] then
        treeMap[-1] = 2
    end
    local name = ParceData(treeMap[treeMap[-1]])
    gen.SetUIText(name)
    Wait.time(function() SetUI() end, 0.1)
    if aBase and treeMap[-1] == treeMap[0] then
        self.UI.setAttribute("mTxt", "textColor", "#b15959")
    end
end

function baseOps.ClearNoInteract()
    for word in prs:gmatch("%-%-([^,\n]+)") do
        local obj = getObjectFromGUID(word)
        if obj then obj.interactable = true end
    end
end

return baseOps