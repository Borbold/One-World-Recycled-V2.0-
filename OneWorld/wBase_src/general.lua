local general = {}

function general.getSciptLinkPlate()
     return [[
lh, pCol, sX, sY = nil, nil, nil, nil
function onDropped()
    local selfScale = self.getScale()
    sX, sY = math.ceil(selfScale.x*180), math.ceil(selfScale.z*180)
end
function onPickedUp()
    pCol = self.held_by_color
    if math.abs(Player[pCol].lift_height - 0.03) > 0.005 then
        lh = Player[pCol].lift_height
    end
    Player[pCol].lift_height = 0.03
end
local function returnLiftHeight()
    if pCol and lh then
        Player[pCol].lift_height = lh
        pCol, lh = nil, nil
    end
end
function onCollisionEnter() returnLiftHeight() end
function onDestroy() returnLiftHeight() end
]]
end

local function round(num)
    local mult = 10 ^ 2
    return math.ceil(num * mult) / mult
end

function general.setNewLink(data)
    local wBase = data.oneWorld.getVar("wBase")
    local r90 = data.oneWorld.getVar("r90")

    local basePos = wBase.getPosition()
    local dropPos = data.collisionObj.getPosition()
    local baseSize = wBase.getBoundsNormalized().size

    local normX = (dropPos.x - basePos.x) / baseSize.x
    local normZ = (dropPos.z - basePos.z) / baseSize.z

    local panelW = (r90 == 1) and 270 or 450
    local panelH = (r90 == 1) and 450 or 270

    local x, y = 0, 0
    if r90 == 1 then
        x = round(-normZ * panelW)
        y = round(normX * panelH)
    else
        x = round(normX * panelW)
        y = round(normZ * panelH)
    end

    local tScale = data.collisionObj.getScale()
    local sX = math.ceil(tScale.x * 180)
    local sY = math.ceil(tScale.z * 180)

    local lnk = data.oneWorld.getVar("lnk")
    lnk = (lnk ~= nil and lnk ~= "") and (lnk .. ",") or ""
    local newLnk = string.format("%s(%.2f;%.2f)(%.2f;%.2f)@%s", lnk, x, y, sX, sY, data.collisionObj.getDescription())
    data.oneWorld.setVar("lnk", newLnk)
end

function general.SetUIText(data)
    local oneWorldUI, aBase, pxy, treeMap = data[2].UI, data[2].getVar("aBase"), data[2].getVar("pxy"), data[2].getVar("treeMap")
    local uiText = data[1] ~= nil and data[1] or "One World"
    oneWorldUI.setAttribute("mTxt", "text", uiText)
    local name = data[2].call("ParceData", treeMap[treeMap[0]])
    if not aBase or uiText == name then
        oneWorldUI.setAttribute("mTxt", "textColor", "White")
    elseif pxy then
        oneWorldUI.setAttribute("mTxt", "textColor", "Green")
    else
        oneWorldUI.setAttribute("mTxt", "textColor", "Grey")
    end
end

return general
