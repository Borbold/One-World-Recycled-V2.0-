local gen = require("src.general")
local wbaseMod = require("wBase_src.wbase_module")

local function safeGetGUID(obj)
    return obj and obj.getGUID()
end
function UpdateSave()
    self.script_state = JSON.encode({
        ["aBagGUID"] = safeGetGUID(aBag), ["mBagGUID"] = safeGetGUID(mBag),
        ["vBaseGUID"] = safeGetGUID(vBase), ["wBaseGUID"] = safeGetGUID(wBase),
        ["tZoneGUID"] = safeGetGUID(tZone),
        ["OWEnable"] = OWEnable, ["mapIsBuild"] = mapIsBuild, ["tBag"] = tBag,
        ["baseVGUID"] = baseVGUID, ["baseWGUID"] = baseWGUID,
        ["toggleMapBuild"] = toggleMapBuild, ["toggleZoneSpawn"] = toggleZoneSpawn,
        ["isLiftObjects"] = isLiftObjects, ["isStandartSize"] = isStandartSize
    })
end

local function angularDistance(a, b)
    local d = math.abs(a - b) % 360
    return d > 180 and (360 - d) or d
end
local function calculateRotationDirection()
    r2 = (angularDistance(self.getRotation().y, 180) <= 90) and -1 or 1
end
local function nearestAxisRotation(currentY)
    return angularDistance(currentY, 0) <= angularDistance(currentY, 180) and 0 or 180
end
local function rotBase()
    local rotation = r90 == 0 and {0, r1, r3} or {r3, 90, r1}
    vBase.setRotation(rotation)
    if wpx == nil or wpx == wBase.getDescription() then
        wBase.setRotation(rotation)
        wbaseMod.SetLinks()
    end
end
local function ContinueUnit()
    gen.setObjectsInteractable({objects={self, mBag, aBag, vBase, wBase}, isInteractable=false, isLocked=true})
    vBaseOn = true reStart()
    broadcastToAll("Continue ONE WORLD...", CONFIG.UI_COLORS.YELLOW)
    currentBase = aBase.getGUID()
    local name = ""
    name, _, _, r1, r3, pxy, r90, lnk = ParceData(wBase.getDescription())
    self.UI.setAttribute("mainPanel", "active", true)
    calculateRotationDirection()
    broadcastToAll("Running Version: "..self.getDescription(), CONFIG.UI_COLORS.YELLOW)
    gen.SetUIText(name)
    rotBase() Wait.time(|| SetUI(), 0.1)
end
function onLoad(savedData)
    local loadedData = JSON.decode(savedData or "")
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
    lnk, ss, prs = "", "", ""
    sizeVPlate, sizeWPlate = 25, 1.85
    wpx, pxy, nl, linkToMap, activeEdit = nil, nil, nil, nil, nil
    treeMap = {}
    currentBase = "x"
    firstChangeTZone = false
    if OWEnable then Wait.time(|| ContinueUnit(), 1) end
    CONFIG = JSON.decode(gen.getConfig())
    wbaseMod.init(self)
end

local function OWSpawnObject(_type, _pos, _rot, _scale)
    return spawnObject({type = _type, position = _pos, rotation = _rot, scale = _scale})
end

local function PutVariable()
    calculateRotationDirection()
    if vBaseOn then vBase.interactable = false end

    tZone.setName("_OW_tZone")

    Wait.condition(function()
        local wBRot = wBase.getRotation()
        if wBRot[1] > 170 then r1 = 180 end
        if wBRot[3] > 170 then r3 = 180 end
        local desc = wBase.getDescription()
        if desc != "" and getObjectFromGUID(desc) then
            aBase = getObjectFromGUID(desc)
            _, _, _, r1, r3, pxy, r90, lnk = ParceData(desc)
        end
        if vBaseOn then
            wBase.interactable = false
        end
    end,
    function() return wBase ~= nil end)

    Wait.time(function() gen.SetUIText() SetUI() end, 0.1)
end
local function RecreateObjects(allObj)
    reStart()
    if not tZone then
        local posZone = self.getPosition() + {x=0, y=self.getBoundsNormalized().size.y, z=0}
        tZone = OWSpawnObject("ScriptingTrigger", posZone, self.getRotation(), self.getBoundsNormalized().size)
    end
    Wait.time(|| PutVariable(), 0.2)
end
local function CreateStartBags()
    if not mBag then
        WebRequest.get("https://raw.githubusercontent.com/Borbold/Fallout_System/refs/heads/main/OneWorld/MBag.lua", self, "cbNMBag")
    end
    local selfPos = self.getPosition()
    if not aBag then
        aBag = spawnObject({
            type = "Bag",
            position = {selfPos[1], selfPos[2] + 2.5, selfPos[3]},
            callback_owner = self, callback = "cbNABag"
        })
    end
end
local function FindNeedObjects(allObj)
    local logS = ""
    for _,obj in ipairs(allObj) do
        if(obj.getDescription() == CONFIG.OBJECT_NAMES.MBAG) then mBag = obj
        elseif(obj.getDescription():find(CONFIG.OBJECT_NAMES.ABAG)) then aBag = obj
        elseif(obj.getName() == CONFIG.OBJECT_NAMES.WBASE) then wBase = obj end
    end
    if not mBag or not aBag then
        logS = logS.."Missing bags. Zone Object Bag and(or) Base Token Bag."
        CreateStartBags()
    end
    if not vBase then
        logS = logS.." Missing Hub View Token."
        NewVBase()
    end
    if not wBase then
        logS = logS.." Missing Hub World Token."
        NewWBase()
    end
    if logS != "" then
        broadcastToAll(logS, CONFIG.UI_COLORS.YELLOW)
        return false
    end
    return true
end
local function InitUnit(allObj)
    if(not FindNeedObjects(allObj)) then return false end
    RecreateObjects(allObj)
    local logStr = ""
    if mBag.getName() == CONFIG.BAG_NAMES.DEFAULT or aBag.getName() == CONFIG.BAG_NAMES.DEFAULT then logStr = logStr.." ReName Your Bags." end
    if mBag.getName() != aBag.getName() then logStr = logStr.." Unmatched Bag Names." end
    if(#logStr > 0) then broadcastToAll(logStr, CONFIG.UI_COLORS.YELLOW) return false end
    if(currentBase) then
        local selfPos = aBag.getPosition()
        if selfPos[2] < -10 then vBaseOn = true
        else vBaseOn = false end
        broadcastToAll("(LOCK or continue from save)", CONFIG.UI_COLORS.GRAY)
        broadcastToAll("Initializing ONE WORLD...", CONFIG.UI_COLORS.YELLOW)
        currentBase = nil
    end
    return true
end

local function positionObject(obj, position, scale, smooth)
    if not obj then return end

    obj.setScale(scale)
    if smooth then
        obj.setPositionSmooth(position)
    else
        obj.setPosition(position)
    end
end
local function positionObjectsForMode(selfPos, isEnabled)
    local mBagScale = isEnabled and {0, 0, 0} or {1, 1, 1}
    local aBagScale = isEnabled and {0, 0, 0} or {1, 1, 1}
    local vBaseScale = isEnabled and {sizeVPlate, 1, sizeVPlate} or {0.5, 1, 0.5}
    local wBaseScale = isEnabled and {sizeWPlate, 1, sizeWPlate} or {0.5, 1, 0.5}

    local mBagPos = isEnabled and {selfPos[1] - 3, selfPos[2] + 5, selfPos[3]} or {selfPos[1] - 3, selfPos[2] + 3, selfPos[3]}
    local aBagPos = isEnabled and {selfPos[1], selfPos[2] + 5, selfPos[3]} or {selfPos[1], selfPos[2] + 3, selfPos[3]}
    local vBasePos = isEnabled and {0, CONFIG.POSITIONS.VBASE_ENABLED_Y, 0} or {selfPos[1] + 3, selfPos[2] + 3, selfPos[3] - 1}
    local enableWPos = {selfPos[1], selfPos[2] + CONFIG.POSITIONS.WBASE_OFFSET_Y, selfPos[3] - CONFIG.POSITIONS.WBASE_OFFSET_Z_FACTOR * r2}
    local wBasePos = isEnabled and enableWPos or {selfPos[1] + 3, selfPos[2] + 3, selfPos[3] + 1}

    positionObject(mBag, mBagPos, mBagScale, not isEnabled)
    positionObject(aBag, aBagPos, aBagScale, not isEnabled)
    positionObject(vBase, vBasePos, vBaseScale, not isEnabled)
    positionObject(wBase, wBasePos, wBaseScale, not isEnabled)
end
function TogleEnable()
    if activeEdit then EditMode() return end
    if treeMap[1] != string.sub(aBag.getDescription(), 10) then reStart() end

    local selfPos = self.getPosition()
    if not vBaseOn then
        local targetY = nearestAxisRotation(self.getRotation().y)
        self.setRotation({x = 0, y = targetY, z = 0})
        Wait.time(function()
            self.UI.setAttribute("mainPanel", "active", true)
            calculateRotationDirection()
            gen.setObjectsInteractable({objects={self, mBag, aBag, vBase, wBase}, isInteractable=false, isLocked=true})
            positionObjectsForMode(selfPos, true)
            broadcastToAll("Running Version: "..self.getDescription(), CONFIG.UI_COLORS.YELLOW)
            vBaseOn = true gen.SetUIText()
            r1, r3, r90 = 0, 0, 0
            rotBase() Wait.time(|| SetUI(), 0.1)
        end, 0.25)
        return
    end
    if not aBase then
        OWEnable = false
        self.UI.setAttribute("mainPanel", "active", false)
        self.UI.setAttribute("b2", "text", "←")
        self.UI.setAttribute("editMenuPanel", "active", false)
        vBaseOn = false
        gen.setObjectsInteractable({objects={self, mBag, aBag, vBase, wBase}, isInteractable=true, isLocked=false})
        positionObjectsForMode(selfPos, false)
        self.setPositionSmooth({selfPos[1], selfPos[2] + 0.1, selfPos[3]})
        wpx = nil
        reStart(self.UI.getAttribute("b1", "text")) Wait.time(|| SetUI(), 0.1)
        return
    end
    if tBag then ClearSet("true")
    else NoBase() end
    Wait.time(|| SetUI(), 0.1)
end

function reStart(what)
    treeMap = {} treeMap[1] = string.sub(aBag.getDescription(), 10) treeMap[0] = 1
    if treeMap[1] == "" then treeMap[1] = nil treeMap[0] = 0 end
    treeMap[-1] = treeMap[0]

    local selfPos, selfRot, selfBSize = self.getPosition() - {x=0, y=5, z=0}, self.getRotation(), self.getBoundsNormalized().size + {x=0, y=10, z=0}
    local zoneForSBx = OWSpawnObject("ScriptingTrigger", selfPos, selfRot, selfBSize)
    Wait.condition(function()
    local zoneObj = zoneForSBx.getObjects()
    for i = 1, #zoneObj do
        if zoneObj[i].getName():find(CONFIG.ZONE_PREFIX) then
        if(what == "END") then
            Wait.time(function()
                if(tZone) then tZone.destruct() tZone = nil firstChangeTZone = false end
                aBag.putObject(zoneObj[i])
            end, 1)
        end
            if vBaseOn and zoneObj[i].guid == wBase.getDescription() then
                if zoneObj[i].guid == treeMap[1] then
                    treeMap[2] = treeMap[1] treeMap[0] = 2 treeMap[-1] = 2
                else
                    treeMap[2] = treeMap[1] treeMap[3] = zoneObj[i].guid treeMap[0] = 3 treeMap[-1] = 3
                end
            end
        end
    end
    zoneForSBx.destruct()
    end, function() return #zoneForSBx.getObjects() > 0 end)
    UpdateSave()
end

local function CheckInteractable()
    if not tBag then return false end
    for word in prs:gmatch("%-%-([^,\n]+)") do
        local getObj = getObjectFromGUID(word)
        if getObj and not getObj.interactable then return true end
    end
end
function SetUI()
    self.UI.setAttribute("b5", "active", aBase and true or false)
    self.UI.setAttribute("b1", "text", not vBaseOn and "Init" or wBase.getDescription() == "" and "END" or "CLR")
    self.UI.setAttribute("b6", "text", (wpx or pxy) and "*" or "")
    self.UI.setAttribute("b11", "text", toggleMapBuild and "F" or "S")
    self.UI.setAttribute("b12", "text", toggleZoneSpawn and "C" or "S")
    self.UI.setAttribute("b13", "text", isLiftObjects and "L" or "NL")
    self.UI.setAttribute("b14", "text", isStandartSize and "O" or "N")
    for i = 1, 8 do
        self.UI.setAttribute("EMP"..i, "active", aBase and (i <= 6) or not aBase and (i >= 7))
    end
    self.UI.setAttribute("b9", "active",
        aBase and aBase.getLuaScript() != "" and not pxy and string.sub(aBase.getName(), 5) == self.UI.getAttribute("mTxt", "text") and not tBag or false
    )
    self.UI.setAttribute("b10", "active", CheckInteractable())
    self.UI.setAttribute("EMP1", "text", linkToMap and "unLink" or "Link")
    UpdateSave()
end

local function FitImageToLimits(imgWidth, imgHeight, limitW, limitH, r90)
    -- Защита от деления на ноль
    if imgWidth == 0 or imgHeight == 0 or limitW == 0 or limitH == 0 then
        return {width = 0, height = 0}
    end
    -- Учитываем поворот: если r90 == 1, эффективные ширина и высота меняются местами
    local effWidth = (r90 == 0) and imgWidth or imgHeight
    local effHeight = (r90 == 0) and imgHeight or imgWidth
    -- Вычисляем коэффициент масштабирования, чтобы вписать в лимиты
    local scale = math.min(limitW / effWidth, limitH / effHeight)
    -- Новые размеры после масштабирования
    local newWidth = effWidth * scale
    local newHeight = effHeight * scale
    return {width = newWidth, height = newHeight}
end
-- Плита хаба квадратная: панель ссылок инсетится по глубине, но арт не сжимается в полосу
local LIMIT_W = 9.01
local LIMIT_H = 5.35
local SQUARE_TOLERANCE = 0.15

-- Всё в локальных осях плиты: getScale/setScale локальные,
-- getBoundsNormalized() мировые и на повёрнутой плите даёт транспозицию.
local function FitBase(base)
    if isPVw() or not aBase or activeEdit then return end
    local sc = base.getScale()
    if sc.x <= 0 or sc.z <= 0 then return end
    sc.x, sc.z = gen.round(sizeWPlate), gen.round(sizeWPlate)
    sc.y = 1
    JotBase(string.format("{%.2f;%d;%.2f}", sc.x, 1, sc.z))
    base.setScale(sc)
end
local function cbTObj()
    wBase = getObjectFromGUID(baseWGUID) wBase.interactable = false
    vBase = getObjectFromGUID(baseVGUID) vBase.interactable = false
    Wait.condition(
        function()
            local baseSize = wBase.getBoundsNormalized().size
            if nl then wbaseMod.MakeLink() end
            r90 = baseSize.z > baseSize.x*1.05 and 1 or 0
            local sc = wBase.getScale()
            local limitX, limitZ = LIMIT_W, LIMIT_H
            if r90 == 1 then limitX, limitZ = limitZ, limitX end
            if sc.x > limitX or sc.z > limitZ
                or math.abs(sc.x / sc.z - 1) > SQUARE_TOLERANCE then
                FitBase(wBase)
            end
            rotBase()
            local sizeZone = {vBase.getBoundsNormalized().size.x, 10, vBase.getBoundsNormalized().size.z}
            local posZone = vBase.getPosition() + {x=0, y=5.09, z=0}
            if toggleZoneSpawn or not firstChangeTZone then
                tZone.setPosition(posZone) tZone.setScale(sizeZone) tZone.setRotation(vBase.getRotation())
                firstChangeTZone = true
            end
        end,
        function() return wBase.getBoundsNormalized().size.x > 0 end
    )
end

function ClearSet(keepBase, delete)
    ButtonPack(delete, nil, nil, keepBase)
end

function JotBase(wScaleBase, vScaleBase)
    local scr, locS = aBag.getLuaScript(), ""
    local findGUID = "-"..wBase.getDescription()..","
    for strok in scr:gmatch("[^\n]+") do
        if(not strok:find(findGUID)) then
            locS = locS..strok.."\n"
        end
    end
    local name = aBase.getName():sub(5)
    local strWScale = wScaleBase and wScaleBase or string.format("{%.2f;%d;%.2f}", wBase.getScale().x, 1, wBase.getScale().z)
    local strVScale = vScaleBase and vScaleBase or string.format("{%.2f;%d;%.2f}", vBase.getScale().x, 1, vBase.getScale().z)
    local parentFlag = pxy and 8 or 2
    aBag.setLuaScript(
        locS..string.format("--%s,%s,%s,%s,%s,%s,%s,%s,%s",
        aBase.getGUID(), name, strWScale, strVScale, r1, r3, parentFlag, r90, (lnk ~= nil and lnk ~= "" and lnk.."," or ""))
    )
end

function NoBase()
    r1, r3, r90 = 0, 0, 0
    aBase, lnk = nil, ""
    wpx, pxy = nil, nil
    wBase.setDescription("") wBase.setScale({sizeWPlate, 1, sizeWPlate})
    vBase.setScale({sizeVPlate, 1, sizeVPlate})
    local c = {image = CONFIG.IMAGE_ASSETS.DEFAULT_BASE}
    vBase.setCustomObject(c) vBase.reload()
    wBase.setCustomObject(c) wBase.reload()
    gen.SetUIText() cbTObj()
end

function GetBase(bGuid)
    linkToMap = nil
    if not vBaseOn or bGuid == wBase.getDescription() then return end
    if tBag then ClearSet() end
    wBase.setDescription("")
    local preLNK = lnk
    _, _, _, r1, r3, pxy, r90, lnk = ParceData(bGuid)
    aBase = nil
    if pxy and not wpx then
        wpx = bGuid
        broadcastToAll("Entering Parent View...", CONFIG.UI_COLORS.GREEN)
    elseif(wpx) then lnk = preLNK end
    if getObjectFromGUID(bGuid) then cbGetBase(getObjectFromGUID(bGuid)) return end

    aBag.takeObject({
        guid = bGuid, position = {0, -3, 0}, rotation = {0, 0, 0},
        smooth = false, callback = "cbGetBase", callback_owner = self
    })
    UpdateSave()
end
local function RollBack(guid)
    local n = 0
    for i = 2, treeMap[0] do if(treeMap[i] == guid) then n = i break end end
    if n == 0 then treeMap[0] = treeMap[0] + 1
    else for i = n, treeMap[0] do treeMap[i] = treeMap[i + 1] end end
    treeMap[treeMap[0]] = guid treeMap[-1] = treeMap[0]
end
function cbGetBase(base)
    local scalewBase, scalevBase = {}, {}
    _, scalewBase, scalevBase = ParceData(base.getGUID())
    local locPos = self.getPosition()
    base.setPosition({locPos.x, locPos.y - 0.5, locPos.z}) base.lock() base.interactable = false aBase = base
    wBase.setDescription(base.getGUID())
    local selfPos = self.getPosition()
    wBase.setPosition({selfPos[1], selfPos[2] + 0.05, selfPos[3] - (CONFIG.POSITIONS.WBASE_OFFSET_Z_FACTOR * r2)})
    RollBack(base.getGUID())
    local setImage = ""
    if wpx and wpx != wBase.getDescription() then
        setImage = base.getCustomObject().image
    else
        wBase.setCustomObject({image = base.getCustomObject().image}) wBase.setScale(scalewBase) wBase.reload()
        if pxy then
            setImage = getObjectFromGUID(wpx).getCustomObject().image
        else
            setImage = base.getCustomObject().image
        end
    end
    vBase.setCustomObject({image=setImage}) vBase.setScale(scalevBase) vBase.reload()
    gen.SetUIText(base.getName():sub(5)) SetUI() cbTObj()
end

function isPVw() if wpx then broadcastToAll("Action Canceled While in Parent View.", CONFIG.UI_COLORS.YELLOW) return true end end

function ParceData(bGuid)
    if not bGuid or bGuid == "" then return end
    local script = aBag.getLuaScript()
    local pos = string.find(script, "-"..bGuid..",", 1, true)
    if not pos then if vBaseOn then broadcastToAll("No base map.", CONFIG.UI_COLORS.YELLOW) end return end
    local startIndex = string.find(script, ",", pos, true)
    if not startIndex then if vBaseOn then broadcastToAll("No base map.", CONFIG.UI_COLORS.YELLOW) end return end

    local endIndex = script:find("\n", startIndex) or 0
    local rawData = script:sub(startIndex, endIndex - 1)
    local parsedData = {name="",scalewBase={},scalevBase={},rotationX=0,rotationZ=0,type=0,r90=0,lnk=""}
    local parts = gen.split({inputString=rawData,separator=","})
    parsedData["name"] = parts[1]
    local scalePart = gen.split({inputString=parts[2],separator="{};"})
    parsedData["scalewBase"] = {
        ["x"] = tonumber(scalePart[1]),
        ["y"] = tonumber(scalePart[2]),
        ["z"] = tonumber(scalePart[3])
    }
    local visualAreaPart = gen.split({inputString=parts[3],separator="{};"})
    parsedData["scalevBase"] = {
        ["x"] = tonumber(visualAreaPart[1]),
        ["y"] = tonumber(visualAreaPart[2]),
        ["z"] = tonumber(visualAreaPart[3])
    }
    parsedData["rotationX"] = tonumber(parts[4])
    parsedData["rotationZ"] = tonumber(parts[5])
    parsedData["type"] = tonumber(parts[6])
    parsedData["r90"] = tonumber(parts[7])
    parsedData["lnk"] = table.concat(parts, ",", 8)
    if parsedData.type == 0 then
        parsedData.type = 8
    elseif parsedData.type == 1 or parsedData.type == 2 then
        parsedData.type = nil
    end
    if wpx and wpx ~= bGuid then
        parsedData.type = nil
    end
    return parsedData["name"], parsedData["scalewBase"], parsedData["scalevBase"],
        parsedData["rotationX"], parsedData["rotationZ"], parsedData["type"], parsedData["r90"], parsedData["lnk"]
end

local function mvPoint()
    if treeMap[-1] < 2 then
        treeMap[-1] = treeMap[0]
    end
    if treeMap[-1] > treeMap[0] then
        treeMap[-1] = 2
    end
    local name = ParceData(treeMap[treeMap[-1]])
    gen.SetUIText(name)
    Wait.time(|| SetUI(), 0.1)
    if aBase and treeMap[-1] == treeMap[0] then
        self.UI.setAttribute("mTxt", "textColor", "#b15959")
    end
end

function CbImport()
    local selfPos = self.getPosition() + {x=-5.5*r2, y=4, z=0}
    aBase.setPosition(selfPos)
    local bagName = string.sub(iBag.getName(), 5)
    local desc = iBag.getDescription() aBase.setName(CONFIG.ZONE_PREFIX..bagName)
    print(bagName)
    if not desc:find("},{") then
        local sizeMap = isStandartSize and "{18.0;1.0;18.0}" or "{25.0;1.0;25.0}"
        desc = desc:sub(1, 6)..",{1.85;1;1.85},"..sizeMap..",0,0,2,0"
        iBag.setDescription(desc)
    end
    local scr = aBag.getLuaScript()
    scr = scr.."\n--"..aBase.getGUID()..","..string.sub(aBase.getName(), 5)..string.sub(desc, 7)..",".."\n" aBag.setLuaScript(scr)
    iBag.setDescription("") iBag.setName("") aBase.setDescription(iBag.guid)
    getObjectFromGUID(getObjectFromGUID(currentBase).getDescription()).destruct() getObjectFromGUID(currentBase).destruct() currentBase = nil
    broadcastToAll("Import Complete.", CONFIG.UI_COLORS.YELLOW) nl = aBase.getGUID() wbaseMod.MakeLink()
    aBase.unlock() aBag.putObject(aBase) aBase = nil iBag.unlock() mBag.putObject(iBag) iBag = nil
end

local function cbPutBase()
    nl = currentBase
    GetBase(currentBase)
    currentBase = nil
end
function PutBase(guid)
    aBase = getObjectFromGUID(guid) JotBase()
    aBase.setLuaScript("") aBase.setDescription("") wBase.setDescription("")
    if not treeMap[1] then treeMap[1] = guid aBag.setDescription("_OW_aBaG_"..treeMap[1]) treeMap[0] = 1 end
    currentBase = guid broadcastToAll("Packing Base...", CONFIG.UI_COLORS.YELLOW)
    Wait.time(|| cbPutBase(), 0.2)
end

--- Buttons ---
function EnableOneWorld(_, _, id)
    if(aBag == null) then aBag = nil end if(mBag == null) then mBag = nil end
    if(vBase == null) then vBase = nil end if(wBase == null) then wBase = nil end

    if(self.UI.getAttribute(id, "text") == "Init") then
        OWEnable = true
        local posZone = self.getPosition() + {x=0, y=self.getScale().y*1.65, z=0}
        local locZone = spawnObject({
            type = "ScriptingTrigger", position = posZone,
            rotation = self.getRotation(), scale = self.getBoundsNormalized().size + {x=0, y=3, z=0}
        })
        Wait.condition(function()
            if(InitUnit(locZone.getObjects())) then
                Wait.time(|| TogleEnable(), 0.2)
            end
            locZone.destruct()
        end, function() return #locZone.getObjects() > 0 end,
        1, function()
            if(InitUnit(getAllObjects())) then
                Wait.time(|| TogleEnable(), 0.2)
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
    if not vBaseOn or not aBase then return end
    if linkToMap then GetBase(linkToMap) linkToMap = nil Wait.time(|| SetUI(), 0.1) return end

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
    if treeMap[-1] != treeMap[0] then GetBase(treeMap[treeMap[-1]]) end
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

function ButtonVert() if isPVw() then return end if aBase then r3 = 180 - r3 rotBase() JotBase() end end
function ButtonHorz() if isPVw() then return end if aBase then r1 = 180 - r1 rotBase() JotBase() end end

function SettingSizeBase()
    self.UI.setAttribute("settingSizes", "active",
        self.UI.getAttribute("settingSizes", "active") == "false" and "true" or "false")
end

function ButtonParent()
    if not vBaseOn or not aBase then return end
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
    linkToMap = nil Wait.time(|| SetUI(), 0.1)
    if treeMap[0] < 2 or not aBase then
        if treeMap[1] then
            GetBase(treeMap[1])
        end
        return
    end
    treeMap[-1] = treeMap[-1] + 1
    mvPoint()
end

function ButtonBack()
    if activeEdit then return end
    if wpx then wpx = nil GetBase(treeMap[1]) return end
    if not vBaseOn then return end
    linkToMap = nil Wait.time(|| SetUI(), 0.1)
    if treeMap[0] < 3 then ButtonHome() return end
    if not aBase then GetBase(treeMap[treeMap[0]]) return end
    treeMap[-1] = treeMap[-1] - 1
    mvPoint()
end

function ButtonBuild()
    if activeEdit then return end
    if currentBase then if string.sub(currentBase, 1, 3) == "xv." then newCode() return end end
    if not vBaseOn or not aBase then return end
    if aBase.getDescription() == "" then return end
    if ss != "" or prs != "" then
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
        callback = "CreateBagBuild", callback_owner = mBag
    })
    mapIsBuild = true
    UpdateSave()
end

function ClearNoInteract()
    for word in prs:gmatch("%-%-([^,\n]+)") do
        getObjectFromGUID(word).interactable = true
    end
end

function ButtonLink()
    if isPVw() then return end
    if not vBaseOn or not aBase then return end
    if linkToMap and treeMap[-1] == treeMap[0] and string.sub(aBase.getName(), 5) != self.UI.getAttribute("mTxt", "text") then
        local tLnk = {}
        for word in lnk:gmatch("[^,]+") do if(not word:find(linkToMap)) then table.insert(tLnk, word) end end
        lnk = ""
        for i,v in ipairs(tLnk) do lnk = lnk..v if(i ~= #tLnk) then lnk = lnk.."," end end
        nl = linkToMap
        linkToMap = nil
        gen.SetUIText(aBase.getName():sub(5))
        JotBase()
        wbaseMod.SetLinks()
        Wait.time(|| SetUI(), 0.1)
    else
        nl = aBase.getGUID()
    end
    wbaseMod.MakeLink()
    linkToMap = nil
end

local function unpackableSet()
    local s = {Table = true, Table_Custom = true}
    for _, n in ipairs(CONFIG.NO_PACK_NAMES or {}) do s[n] = true end
    return s
end
local unpackable
local function shouldPackItem(item)
    unpackable = unpackable or unpackableSet()
    local isNotVBase = item.getName() ~= CONFIG.OBJECT_NAMES.VBASE
    local isNotSpecialType = not string.find("FogOfWarTrigger@ScriptingTrigger@3DText", item.name)
    local isNotTaggedNoPack = not item.hasTag("noPack")
    return isNotVBase and isNotSpecialType and isNotTaggedNoPack and not unpackable[item.name]
end
function ButtonPack(player, _, _, keepBase)
    if isPVw() then return end
    if not vBaseOn or not aBase then return end

    local preLoad = ""
    if player then
        ss = ""
        local iPos, iGuid, iLock, iRot
        local boundSizedTZone = tZone.getBoundsNormalized().size
        for _, item in ipairs(tZone.getObjects()) do
            iLock, iGuid, iPos = item.getLock() and 1 or 0, item.getGUID(), item.getPosition()
            if shouldPackItem(item) then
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
            mBag.call("DoClear")
        else
            spawnObject({
                type = "Bag", position = {0, 4, 0},
                callback_owner = mBag, callback = "DoPack"
            })
        end
        mapIsBuild = false
        UpdateSave()
    else
        broadcastToAll("(to empty a zone, use Delete)", CONFIG.UI_COLORS.GRAY)
        broadcastToAll("No Objects Found in Zone.", CONFIG.UI_COLORS.YELLOW)
    end
end

function ButtonDelete()
    if isPVw() then return  end
    if not vBaseOn or not aBase then return end
    if aBase.getLuaScript() != "" and not tBag then broadcastToAll("Deploy Zone to Delete.", CONFIG.UI_COLORS.YELLOW)  return end
    if tBag then
        currentBase = aBase.getGUID()
        ClearSet(nil, true) wBase.setDescription("")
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
    Wait.time(|| SetUI(), 0.1)
end

function EditMode()
    if isPVw() then return end
    if not vBaseOn or wBase.getDescription() == "" then return end
    aBase = getObjectFromGUID(wBase.getDescription())
    if tBag then broadcastToAll("Pack or Clear Zone before Edit.", CONFIG.UI_COLORS.YELLOW)  return end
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
    aBase.unlock()
    aBag.putObject(aBase)
    aBase = nil
end

function ButtonExport()
    if isPVw() then return  end
    if not vBaseOn or not aBase then return end
    if not tBag then broadcastToAll("Deploy Zone to Export.", CONFIG.UI_COLORS.YELLOW) return end
    broadcastToAll("Bagging Export...", CONFIG.UI_COLORS.YELLOW)
    iBag = spawnObject({
        type = "Bag", position = self.getPosition()+{x=10,y=1,z=0},
        callback_owner = mBag, callback = "Export"
    })
end

function ButtonSeeAll()
    if not vBaseOn then return end
    broadcastToAll("Use the One World Logo.", CONFIG.UI_COLORS.YELLOW)
    if aBase then treeMap = {} treeMap[-1] = 1 treeMap[0] = 1 treeMap[1] = aBase.getGUID() return end
    local scr, tWords = aBag.getLuaScript(), {}
    for strok in scr:gmatch("[^\n]+") do
        for word in strok:gmatch("[^,]+") do
            if(#word > 3) then table.insert(tWords, word:sub(3)) end
            break
        end
    end
    treeMap = {} treeMap[-1] = 2 treeMap[0] = #tWords + 1 treeMap[1] = tWords[1]
    for i,v in ipairs(tWords) do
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
        UpdateSave()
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
        UpdateSave()
    end, 0.1)
end
--- Input ---
--- Callback functions ---
function cbNABase(base)
    local selfPos = self.getPosition() + {x=-5.8*r2, y=3, z=0}
    base.setScale({0.5, 1, 0.5}) base.setName("SBx_Name of Zone")
    base.setPosition(selfPos) base.registerCollisions(false)
end

function cbNMBag(request)
    local selfPos, rotY = self.getPosition(), math.rad(self.getRotation().y)
    mBag = spawnObject({
        type = "Bag",
        position = {selfPos[1] - 3*math.cos(rotY), selfPos[2] + 2.5, selfPos[3] + 3*math.sin(rotY)}
    })
    mBag.setGMNotes(self.getGUID()) mBag.setLuaScript(request.text)
    mBag.setDescription(CONFIG.OBJECT_NAMES.MBAG) mBag.setName(CONFIG.BAG_NAMES.DEFAULT) mBag.setColorTint({0.71, 0.25, 0.31})
    mBag.setPositionSmooth({selfPos[1] - 3*math.cos(rotY), selfPos[2] + 1.5, selfPos[3] + 3*math.sin(rotY)})
end

function cbNABag(bag)
    bag.setDescription(CONFIG.OBJECT_NAMES.ABAG) bag.setName(CONFIG.BAG_NAMES.DEFAULT) bag.setColorTint({0.71, 0.25, 0.31})
    local selfPos = self.getPosition()
    bag.setPositionSmooth({selfPos[1], selfPos[2] + 1.5, selfPos[3]})
end

local function getBaseInfoCustomTokenCreate(offset)
    local rotY = math.rad(self.getRotation().y)
    local selfPos = self.getPosition() + {x=3*math.cos(rotY) - math.sin(rotY), y=2.5, z=math.cos(rotY) - 3*math.sin(rotY) - offset}
    return rotY, selfPos, self.getRotation(), {0.5, 1, 0.5}
end

function NewWBase()
    local rotY, selfPos, selfRot, nSize = getBaseInfoCustomTokenCreate(0)
    wBase = OWSpawnObject("Custom_Token", selfPos, selfRot, nSize) wBase.setGMNotes(self.getGUID())
    wBase.setCustomObject({image = CONFIG.IMAGE_ASSETS.DEFAULT_BASE, thickness = 0.1})
    wBase.setName(CONFIG.OBJECT_NAMES.WBASE)
    baseWGUID = wBase.getGUID()
end

function NewVBase()
    local rotY, selfPos, selfRot, nSize = getBaseInfoCustomTokenCreate(2)
    vBase = OWSpawnObject("Custom_Token", selfPos, selfRot, nSize) vBase.setGMNotes(self.getGUID())
    vBase.setCustomObject({image = CONFIG.IMAGE_ASSETS.DEFAULT_BASE, thickness = 0.1})
    vBase.setName(CONFIG.OBJECT_NAMES.VBASE)
    baseVGUID = vBase.getGUID()
end
--- Callback functions ---
function toggleBuildMap()
    toggleMapBuild = not toggleMapBuild
    Wait.time(|| SetUI(), 0.1)
end
function toggleSpawnZone()
    toggleZoneSpawn = not toggleZoneSpawn
    Wait.time(|| SetUI(), 0.1)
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
