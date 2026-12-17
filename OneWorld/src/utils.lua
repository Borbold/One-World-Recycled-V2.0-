local utils = {}

function utils.safeGetGUID(obj)
    return obj and obj.getGUID()
end

function utils.angularDistance(a, b)
    local d = math.abs(a - b) % 360
    return d > 180 and (360 - d) or d
end

function utils.nearestAxisRotation(currentY)
    return utils.angularDistance(currentY, 0) <= utils.angularDistance(currentY, 180) and 0 or 180
end

function utils.FitImageToLimits(imgWidth, imgHeight, limitW, limitH, r90)
    if imgWidth == 0 or imgHeight == 0 or limitW == 0 or limitH == 0 then
        return {width = 0, height = 0}
    end
    local effWidth = (r90 == 0) and imgWidth or imgHeight
    local effHeight = (r90 == 0) and imgHeight or imgWidth
    local scale = math.min(limitW / effWidth, limitH / effHeight)
    return {width = effWidth * scale, height = effHeight * scale}
end

local unpackable
function utils.shouldPackItem(item, config)
    if not unpackable and config then
        unpackable = {Table = true, Table_Custom = true}
        for _, n in ipairs(config.NO_PACK_NAMES or {}) do unpackable[n] = true end
    end
    if not config then return true end
    local isNotVBase = item.getName() ~= config.OBJECT_NAMES.VBASE
    local isNotSpecialType = not string.find("FogOfWarTrigger@ScriptingTrigger@3DText", item.name, 1, true)
    local isNotTaggedNoPack = not item.hasTag("noPack")
    return isNotVBase and isNotSpecialType and isNotTaggedNoPack and not (unpackable and unpackable[item.name])
end

return utils