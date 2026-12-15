local general = {}

function general.getConfig()
    return JSON.encode({
        OBJECT_NAMES = {
            VBASE = "_OW_vBase",
            WBASE = "_OW_wBase",
            MBAG = "_OW_mBaG",
            ABAG = "_OW_aBaG"
        },
        BAG_NAMES = {
            DEFAULT = "Same_Name_Here",
        },
        NO_PACK_NAMES = { "Table", "Table_Custom" },
        ZONE_PREFIX = "SBx_",
        UI_COLORS = {
            YELLOW = {0.94, 0.75, 0.14},
            GRAY = {0.7, 0.7, 0.7},
            GREEN = {0.29, 0.62, 0.12}
        },
        POSITIONS = {
            VBASE_ENABLED_Y = 0.91,
            WBASE_OFFSET_Y = 0.11,
            WBASE_OFFSET_Z_FACTOR = 0.77
        },
        IMAGE_ASSETS = {
            DEFAULT_BASE = self.UI.getCustomAssets()[4].url,
            NEW_MAP_TOKEN = self.UI.getCustomAssets()[7].url,
            UI_LINK = self.UI.getCustomAssets()[6].url
        }
    })
end

function general.split(info)
    local result = {}
    for part in info.inputString:gmatch("[^"..info.separator.."]+") do
        table.insert(result, part)
    end
    return result
end

function general.round(num)
    local mult = 10 ^ 2
    return math.ceil(num * mult) / mult
end

function general.setObjectsInteractable(data)
    for _, obj in ipairs(data.objects) do
        if obj then
            obj.interactable = data.isInteractable
            if data.isLocked then
                obj.lock()
            else
                obj.unlock()
            end
        end
    end
end

function general.SetUIText(text)
    local oneWorldUI, aBase, pxy, treeMap = self.UI, self.getVar("aBase"), self.getVar("pxy"), self.getVar("treeMap")
    local uiText = text ~= nil and text or "One World"
    oneWorldUI.setAttribute("mTxt", "text", uiText)
    local name = ParceData(treeMap[treeMap[0]])
    if not aBase or uiText == name then
        oneWorldUI.setAttribute("mTxt", "textColor", "White")
    elseif pxy then
        oneWorldUI.setAttribute("mTxt", "textColor", "Green")
    else
        oneWorldUI.setAttribute("mTxt", "textColor", "Grey")
    end
end

return general
