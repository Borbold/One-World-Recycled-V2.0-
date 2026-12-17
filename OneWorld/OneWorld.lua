local gen = require("src.general")
local wbaseMod = require("wBase_src.wBase_module")
local mBagMod = require("mBag_src.mBag_module")
local utils = require("src.utils")
local helpers = require("src.helpers")
local baseOps = require("src.base_ops")
local coreOps = require("src.core_ops")

---@type Object|nil
aBag = nil
---@type Object|nil
mBag = nil
---@type Object|nil
vBase = nil
---@type Object|nil
wBase = nil
---@type Object|nil
tZone = nil
---@type Object|nil
aBase = nil
---@type Object|nil
iBag = nil

---@type number
r1 = 0
---@type number
r2 = 0
---@type number
r3 = 0
---@type number
r90 = 0
---@type number
sizeVPlate = 25
---@type number
sizeWPlate = 1.85

---@type boolean
OWEnable = false
---@type boolean
mapIsBuild = false
---@type boolean
tBag = false
---@type boolean
toggleMapBuild = false
---@type boolean
toggleZoneSpawn = false
---@type boolean
isLiftObjects = false
---@type boolean
isStandartSize = false
---@type boolean
vBaseOn = false
---@type boolean
firstChangeTZone = false

---@type string
currentBase = "x"
---@type string
ss = ""
---@type string
prs = ""
---@type string
lnk = ""
---@type string
baseVGUID = ""
---@type string
baseWGUID = ""
---@type string|nil
wpx = nil
---@type string|nil
pxy = nil
---@type string|nil
nl = nil
---@type string|nil
linkToMap = nil
---@type any
activeEdit = nil

---@type table
treeMap = {}
---@type table
CONFIG = {}
---@type any
_ = nil

function onLoad(savedData)
    local loadedData = JSON.decode((savedData and savedData ~= "") and savedData or "{}")
    baseVGUID =         loadedData and loadedData.baseVGUID or ""
    baseWGUID =         loadedData and loadedData.baseWGUID or ""
    OWEnable =          loadedData and loadedData.OWEnable or false
    mapIsBuild =        loadedData and loadedData.mapIsBuild or false
    tBag =              loadedData and loadedData.tBag or false
    aBag =              loadedData and loadedData.aBagGUID and getObjectFromGUID(loadedData.aBagGUID)
    mBag =              loadedData and loadedData.mBagGUID and getObjectFromGUID(loadedData.mBagGUID)
    vBase =             loadedData and loadedData.vBaseGUID and getObjectFromGUID(loadedData.vBaseGUID)
    wBase =             loadedData and loadedData.wBaseGUID and getObjectFromGUID(loadedData.wBaseGUID)
    tZone =             loadedData and loadedData.tZoneGUID and getObjectFromGUID(loadedData.tZoneGUID)
    toggleMapBuild =    loadedData and loadedData.toggleMapBuild or false
    toggleZoneSpawn =   loadedData and loadedData.toggleZoneSpawn or false
    isLiftObjects =     loadedData and loadedData.isLiftObjects or false
    isStandartSize =    loadedData and loadedData.isStandartSize or false
    if wBase then aBase = getObjectFromGUID(wBase.getDescription()) end

    r1, r2, r3, r90 = 0, 0, 0, 0
    lnk = ""
    ss = loadedData and loadedData.ss or ""
    prs = loadedData and loadedData.prs or ""
    mBag_cloneActiveBagGUID = loadedData and loadedData.cloneBagGUID or nil
    sizeVPlate, sizeWPlate = 25, 1.85
    wpx, pxy, nl, linkToMap, activeEdit = nil, nil, nil, nil, nil
    treeMap = {}
    currentBase = "x"
    firstChangeTZone = false
    if OWEnable then Wait.time(function() coreOps.ContinueUnit() end, 1) end
    CONFIG = JSON.decode(gen.getConfig())
    wbaseMod.init(self)
    mBagMod.init()
end

-- ── RPC → core_ops ──
-- Обёртки нужны: core_ops регистрирует string-callback'и на self, а MBag/VBase/WBase
-- дергают часть этих имён через call(). Без глобалов на этом объекте они не найдутся.
function UpdateSave() coreOps.UpdateSave() end
function SetUI() coreOps.SetUI() end
function reStart(what) coreOps.reStart(what) end
function TogleEnable() coreOps.TogleEnable() end
function InitUnit(allObj) return coreOps.InitUnit(allObj) end
function ParceData(guid) return coreOps.ParceData(guid) end
function JotBase(wScaleBase, vScaleBase) coreOps.JotBase(wScaleBase, vScaleBase) end
function NoBase() coreOps.NoBase() end
function GetBase(guid) coreOps.GetBase(guid) end
function cbGetBase(base) coreOps.cbGetBase(base) end
function cbTObj() coreOps.cbTObj() end
function PutBase(guid) coreOps.PutBase(guid) end
function CbImport() coreOps.CbImport() end
function isPVw() return coreOps.isPVw() end

function ClearSet(keepBase, delete)
    ButtonPack(delete, nil, nil, keepBase)
end

-- ===================== BUTOANE =====================
function EnableOneWorld(_, _, id)
    if(aBag == null) then aBag = nil end
    if(mBag == null) then mBag = nil end
    if(vBase == null) then vBase = nil end
    if(wBase == null) then wBase = nil end

    if(self.UI.getAttribute(id, "text") == "Init") then
        OWEnable = true
        local posZone = self.getPosition() + {x=0, y=self.getScale().y*1.65, z=0}
        local locZone = spawnObject({
            type = "ScriptingTrigger", position = posZone,
            rotation = self.getRotation(), scale = self.getBoundsNormalized().size + {x=0, y=3, z=0}
        })
        Wait.condition(function()
            if(InitUnit(locZone.getObjects())) then
                Wait.time(function() TogleEnable() end, 0.2)
            end
            locZone.destruct()
        end, function() return #locZone.getObjects() > 0 end,
        1, function()
            if(InitUnit(getAllObjects())) then
                Wait.time(function() TogleEnable() end, 0.2)
            end
            locZone.destruct()
        end)
    else
        TogleEnable()
    end
end

function SelectMap()
    if mapIsBuild then broadcastToAll("Pack or Clear map", {0.94, 0.65, 0.02}) return end
    if activeEdit then EditMode() return end
    if not vBaseOn then broadcastToAll("Press Init first.", CONFIG.UI_COLORS.YELLOW) return end
    if not aBase then broadcastToAll("No map loaded. Use Next/Last or See all.", CONFIG.UI_COLORS.YELLOW) return end
    if linkToMap then GetBase(linkToMap) linkToMap = nil Wait.time(function() SetUI() end, 0.1) return end

    local idx = treeMap[-1]
    if idx == nil then
        broadcastToAll("Map not initialized yet", CONFIG.UI_COLORS.YELLOW)
        return
    end
    if idx ~= treeMap[0] then
        local guid = treeMap[idx]
        if guid then
            GetBase(guid)
        else
            broadcastToAll("Invalid map entry", CONFIG.UI_COLORS.YELLOW)
        end
    end
    if treeMap[-1] ~= treeMap[0] then GetBase(treeMap[treeMap[-1]]) end
end

function EditMenu(_, _, id)
    if(self.UI.getAttribute(id, "text") == "←") then
        self.UI.setAttribute(id, "text", "→")
        self.UI.setAttribute("editMenuPanel", "active", true)
    else
        self.UI.setAttribute(id, "text", "←")
        self.UI.setAttribute("editMenuPanel", "active", false)
    end
end

function ButtonVert() if isPVw() then return end if aBase then r3 = 180 - r3 baseOps.rotBase() JotBase() end end
function ButtonHorz() if isPVw() then return end if aBase then r1 = 180 - r1 baseOps.rotBase() JotBase() end end

function SettingSizeBase()
    self.UI.setAttribute("settingSizes", "active",
        self.UI.getAttribute("settingSizes", "active") == "false" and "true" or "false")
end

function ButtonParent()
    if not vBaseOn or not aBase or not wBase or not vBase then return end
    local v, f, logInfo = {}, nil, "Ending Parent View..."
    if pxy then
        if wpx then
            if wpx == wBase.getDescription() then
                pxy = nil f = 1 v.image = aBase.getCustomObject().image
            end
            wpx = nil
        else
            pxy = nil f = 1 v.image = aBase.getCustomObject().image
        end
    else
        if wpx then
            v.image = aBase.getCustomObject().image
            _, _, _, r1, r3, pxy, r90, lnk = ParceData(aBase.getGUID())
            pxy, wpx = nil, nil
            gen.SetUIText() wBase.setCustomObject(v) wBase.reload() cbTObj()
        else
            if tBag then
                broadcastToAll("Pack or Clear Zone to Enter Parent View.", CONFIG.UI_COLORS.YELLOW)
                return
            end
            v.image = aBase.getCustomObject().image
            pxy, logInfo = true, "Entering Parent View..."
            wpx = wBase.getDescription()
        end
    end
    if f then
        JotBase() vBase.setCustomObject(v) vBase.reload() cbTObj()
    end
    broadcastToAll(logInfo, CONFIG.UI_COLORS.GREEN)
    SetUI()
end

function ButtonHome()
    if(activeEdit) then return end
    if wpx then
        wpx = nil GetBase(treeMap[1])
        return
    end
    if not vBaseOn then return end
    linkToMap = nil Wait.time(function() SetUI() end, 0.1)
    if treeMap[0] < 2 or not aBase then
        if treeMap[1] then
            GetBase(treeMap[1])
        end
        return
    end
    treeMap[-1] = treeMap[-1] + 1
    baseOps.mvPoint()
end

function ButtonBack()
    if activeEdit then return end
    if wpx then wpx = nil GetBase(treeMap[1]) return end
    if not vBaseOn then return end
    linkToMap = nil Wait.time(function() SetUI() end, 0.1)
    if treeMap[0] < 3 then ButtonHome() return end
    if not aBase then GetBase(treeMap[treeMap[0]]) return end
    treeMap[-1] = treeMap[-1] - 1
    baseOps.mvPoint()
end

function ButtonBuild()
    if activeEdit then return end
    if not vBaseOn or not aBase or not tZone or not mBag then
        broadcastToAll("Load a map first.", CONFIG.UI_COLORS.YELLOW)
        return
    end
    if aBase.getDescription() == "" then return end
    if ss ~= "" or prs ~= "" then
        broadcastToAll("The Current Zone is Busy...", CONFIG.UI_COLORS.YELLOW)
        return
    end
    if #tZone.getObjects() > 0 then
        for _, item in ipairs(tZone.getObjects()) do
            if isLiftObjects and item.getName() ~= CONFIG.OBJECT_NAMES.VBASE and
                    not item.hasTag("noInteract") and not item.hasTag("noLift") then
                local iPos = item.getPosition()
                item.setPosition({iPos[1], tZone.getBoundsNormalized().size.y, iPos[3]})
            end
        end
    end
    broadcastToAll("Recalling Zone Objects...", CONFIG.UI_COLORS.YELLOW)
    tBag = true
    mBag.takeObject({
        smooth = false, guid = aBase.getDescription(), position = {-2, -46, 7},
        callback = "CreateBagBuild", callback_owner = self
    })
    mapIsBuild = true
    coreOps.UpdateSave()
end

function ClearNoInteract()
    baseOps.ClearNoInteract()
end

function ButtonLink()
    if isPVw() then return end
    if not vBaseOn or not aBase then return end
    if linkToMap and treeMap[-1] == treeMap[0] and string.sub(aBase.getName(), 5) ~= self.UI.getAttribute("mTxt", "text") then
        local tLnk = {}
        for word in lnk:gmatch("[^,]+") do if(not word:find(linkToMap)) then table.insert(tLnk, word) end end
        lnk = ""
        for i, v in ipairs(tLnk) do lnk = lnk..v if(i ~= #tLnk) then lnk = lnk.."," end end
        nl = linkToMap
        linkToMap = nil
        gen.SetUIText(aBase.getName():sub(5))
        JotBase()
        wbaseMod.SetLinks()
        Wait.time(function() SetUI() end, 0.1)
    else
        nl = aBase.getGUID()
    end
    wbaseMod.MakeLink()
    linkToMap = nil
end

function ButtonPack(player, _, _, keepBase)
    if isPVw() then return end
    if not vBaseOn or not aBase or not tZone then return end

    local preLoad = ""
    if player then
        ss = ""
        local iPos, iGuid, iLock, iRot
        for _, item in ipairs(tZone.getObjects()) do
            iLock, iGuid, iPos = item.getLock() and 1 or 0, item.getGUID(), item.getPosition()
            if utils.shouldPackItem(item, CONFIG) then
                ss = ss..item.guid..","
                iRot = item.getRotation()
                preLoad = preLoad.."--"..iGuid..","..iPos[1]..","..iPos[2]..","..iPos[3]..","..iRot[1]..","..iRot[2]..","..iRot[3]..","..iLock.."\n"
            end
        end
    end
    if #ss > 0 then
        tBag = false
        if(player) then
            aBase.setLuaScript(preLoad)
        end
        broadcastToAll("Packing Zone...", CONFIG.UI_COLORS.YELLOW)
        if(keepBase) then
            mBagMod.DoClear()
        else
            spawnObject({
                type = "Bag", position = {0, 4, 0},
                callback_owner = self, callback = "DoPack"
            })
        end
        mapIsBuild = false
        coreOps.UpdateSave()
    else
        broadcastToAll("(to empty a zone, use Delete)", CONFIG.UI_COLORS.GRAY)
        broadcastToAll("No Objects Found in Zone.", CONFIG.UI_COLORS.YELLOW)
    end
end

function ButtonDelete()
    if isPVw() then return end
    if not vBaseOn or not aBase or not aBag then return end
    if aBase.getLuaScript() ~= "" and not tBag then broadcastToAll("Deploy Zone to Delete.", CONFIG.UI_COLORS.YELLOW) return end
    if tBag then
        currentBase = aBase.getGUID()
        ClearSet(nil, true)
        if wBase then wBase.setDescription("") end
        aBase.setLuaScript("")
        broadcastToAll("Packing Base...", CONFIG.UI_COLORS.YELLOW)
    else
        local guid = aBase.getGUID()
        if guid == treeMap[1] then broadcastToAll("Can't Delete Home, Edit Art Instead.", CONFIG.UI_COLORS.YELLOW) return end
        local scr = aBag.getLuaScript()
        treeMap[treeMap[0]] = nil
        treeMap[0] = treeMap[0] - 1
        local newS = ""
        for str in scr:gmatch("[^\n]+") do
            if(str:find("-"..guid..",") == nil) then
                if(str:find(guid) == nil) then
                    newS = newS..str.."\n"
                else
                    for word in str:gmatch("[^,]+") do
                        if(word:find(guid) == nil) then
                            newS = newS..word..","
                        end
                    end
                    newS = newS.."\n"
                end
            end
        end
        aBag.setLuaScript(newS)
        aBase.destruct()
        NoBase()
    end
    Wait.time(function() gen.SetUIText() SetUI() end, 0.1)
end

function ButtonCopy()
    if(isPVw()) then return end
    if(not vBaseOn or not aBase) then return end
    aBase = aBase.clone({position = {6, -28, 6}})
    broadcastToAll("...Copy Complete.", CONFIG.UI_COLORS.YELLOW)
    local selfPos = self.getPosition() + {x=-5.7*r2, y=2.5, z=0}
    aBase.setRotation({0, 90, 0})
    aBase.setPosition(selfPos) aBase.setLuaScript("") aBase.setDescription("")
    aBase.setName("SBx_Copy_"..string.sub(aBase.getName(), 5))
    aBase.unlock() gen.SetUIText()
    Wait.time(function() SetUI() end, 0.1)
end

function EditMode()
    if isPVw() then return end
    if not vBaseOn or not wBase or wBase.getDescription() == "" then return end
    aBase = getObjectFromGUID(wBase.getDescription())
    if not aBase then return end
    if tBag then broadcastToAll("Pack or Clear Zone before Edit.", CONFIG.UI_COLORS.YELLOW) return end
    if not activeEdit then
        activeEdit = 1
        local selfPos = self.getPosition() + {x=0, y=3, z=4.7*r2}
        broadcastToAll("Alter this Token: Name, Custom Art or Tint.", CONFIG.UI_COLORS.YELLOW)
        self.UI.setAttribute("mTxt", "text", "Exit Edit Mode")
        self.UI.setAttribute("mTxt", "textColor", "#f1b531")
        aBase.interactable = true aBase.unlock() aBase.setRotation({0, 0, 0})
        aBase.setPosition(selfPos)
    else
        JotBase() StowBase() NoBase() activeEdit = nil
        broadcastToAll("Packing Base...", CONFIG.UI_COLORS.YELLOW)
        Wait.time(function() gen.SetUIText() SetUI() end, 0.1)
    end
end

function StowBase()
    if not aBase or not aBag then return end
    aBase.unlock()
    aBag.putObject(aBase)
    aBase = nil
end

function ButtonExport()
    if isPVw() then return end
    if not vBaseOn or not aBase then return end
    if not tBag then broadcastToAll("Deploy Zone to Export.", CONFIG.UI_COLORS.YELLOW) return end
    broadcastToAll("Bagging Export...", CONFIG.UI_COLORS.YELLOW)
    iBag = spawnObject({
        type = "Bag", position = self.getPosition()+{x=10,y=1,z=0},
        callback_owner = self, callback = "Export"
    })
end

function ButtonSeeAll()
    if not vBaseOn then return end
    broadcastToAll("Use the One World Logo.", CONFIG.UI_COLORS.YELLOW)
    if aBase then treeMap = {} treeMap[-1] = 1 treeMap[0] = 1 treeMap[1] = aBase.getGUID() return end
    if not aBag then return end
    local scr, tWords = aBag.getLuaScript(), {}
    for strok in scr:gmatch("[^\n]+") do
        for word in strok:gmatch("[^,]+") do
            if(#word > 3) then table.insert(tWords, word:sub(3)) end
            break
        end
    end
    treeMap = {} treeMap[-1] = 2 treeMap[0] = #tWords + 1 treeMap[1] = tWords[1]
    for i, v in ipairs(tWords) do
        treeMap[i + 1] = v
    end
end

function ButtonNew()
    spawnObject({
        type = "Custom_Token", position = {0, -23, 0}, rotation = {0, 90, 0},
        callback_owner = self, callback = "cbNABase"
    }).setCustomObject({image = CONFIG.IMAGE_ASSETS.NEW_MAP_TOKEN, thickness = 0.1})
end

function TMBaseSize()
    if not wBase then return end
    local baseSize = wBase.getBoundsNormalized().size
    local xInp = r90 == 0 and (9.01/baseSize.x)*18 or (5.35/baseSize.x)*18
    local zInp = r90 == 0 and (5.35/baseSize.z)*18 or (9.01/baseSize.z)*18
    local id = "vBase"
    self.UI.setAttribute(id.."X", "text", xInp)
    self.UI.setAttribute(id.."Z", "text", zInp)
    Wait.time(function()
        local strScale = string.format("{%s;1;%s}", self.UI.getAttribute(id.."X", "text"), self.UI.getAttribute(id.."Z", "text"))
        JotBase(nil, strScale)
        broadcastToAll("{en}Update the base to confirm the changes{ru}Обновите базу для подтверждения изменений", CONFIG.UI_COLORS.YELLOW)
        self.UI.setAttribute("b1", "text", "UPD")
        coreOps.UpdateSave()
    end, 0.1)
end

function toggleLiftObjects()
    isLiftObjects = not isLiftObjects
    SetUI()
end

function toggleSizeMap()
    isStandartSize = not isStandartSize
    SetUI()
end
--- Buttons ---
--- Input ---
function ChangeSettingSize(player, input, id)
    self.UI.setAttribute(id, "text", input)
    id = id:sub(1, #id - 1)
    Wait.time(function()
        local strScale = string.format("{%s;1;%s}", self.UI.getAttribute(id.."X", "text"), self.UI.getAttribute(id.."Z", "text"))
        if(id:find("wBase")) then JotBase(strScale) end
        if(id:find("vBase")) then JotBase(nil, strScale) end
        broadcastToAll("{en}Update the base to confirm the changes{ru}Обновите базу для подтверждения изменений", CONFIG.UI_COLORS.YELLOW)
        self.UI.setAttribute("b1", "text", "UPD")
        coreOps.UpdateSave()
    end, 0.1)
end
--- Input ---
-- ===================== CALLBACK-URI =====================
function cbNABase(base)
    if not base then return end
    local selfPos = self.getPosition() + {x=-5.8*r2, y=3, z=0}
    base.setScale({0.5, 1, 0.5}) base.setName("SBx_Name of Zone")
    base.setPosition(selfPos) base.registerCollisions(false)
end

function cbNMBag()
    local selfPos, rotY = self.getPosition(), math.rad(self.getRotation().y)
    mBag = spawnObject({
        type = "Bag",
        position = {selfPos[1] - 3*math.cos(rotY), selfPos[2] + 2.5, selfPos[3] + 3*math.sin(rotY)}
    })
    if not mBag then return end
    mBag.setDescription(CONFIG.OBJECT_NAMES.MBAG) mBag.setName(CONFIG.BAG_NAMES.DEFAULT) mBag.setColorTint({0.71, 0.25, 0.31})
    mBag.setPositionSmooth({selfPos[1] - 3*math.cos(rotY), selfPos[2] + 1.5, selfPos[3] + 3*math.sin(rotY)})
end

function cbNABag(bag)
    if not bag then return end
    bag.setDescription(CONFIG.OBJECT_NAMES.ABAG) bag.setName(CONFIG.BAG_NAMES.DEFAULT) bag.setColorTint({0.71, 0.25, 0.31})
    local selfPos = self.getPosition()
    bag.setPositionSmooth({selfPos[1], selfPos[2] + 1.5, selfPos[3]})
end

function NewWBase()
    local rotY, selfPos, selfRot, nSize = helpers.getBaseInfoCustomTokenCreate(self, 0)
    wBase = coreOps.OWSpawnObject("Custom_Token", selfPos, selfRot, nSize)
    if not wBase then return end
    wBase.setCustomObject({image = CONFIG.IMAGE_ASSETS.DEFAULT_BASE, thickness = 0.1})
    wBase.setName(CONFIG.OBJECT_NAMES.WBASE)
    baseWGUID = wBase.getGUID()
    wbaseMod.attachScript(wBase)
end

function NewVBase()
    local rotY, selfPos, selfRot, nSize = helpers.getBaseInfoCustomTokenCreate(self, 2)
    vBase = coreOps.OWSpawnObject("Custom_Token", selfPos, selfRot, nSize)
    if not vBase then return end
    vBase.setCustomObject({image = CONFIG.IMAGE_ASSETS.DEFAULT_BASE, thickness = 0.1})
    vBase.setName(CONFIG.OBJECT_NAMES.VBASE)
    baseVGUID = vBase.getGUID()
end
--- Callback functions ---
function toggleBuildMap()
    toggleMapBuild = not toggleMapBuild
    Wait.time(function() SetUI() end, 0.1)
end

function toggleSpawnZone()
    toggleZoneSpawn = not toggleZoneSpawn
    Wait.time(function() SetUI() end, 0.1)
end

function WBase_OnCollision(data)
    wbaseMod.onCollisionEnter(data.reg, {collision_object = data.col})
end

function WBase_ButtonLink(player, value, id)
    wbaseMod.ButtonLink(player, value, id)
end

function WBase_cbMLink(base)
    wbaseMod.cbMLink(base)
end

function WBase_cbCTBase(base)
    wbaseMod.cbCTBase(base)
end

function CreateBagBuild(bag)
    mBagMod.CreateBagBuild(bag)
end

function DoPack(spawnedBag)
    mBagMod.DoPack(spawnedBag)
end

function Export(bag)
    mBagMod.Export(bag)
end

function PreImport(obj)
    mBagMod.PreImport(obj)
end

function UnderPack(obj)
    mBagMod.UnderPack(obj)
end