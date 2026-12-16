local gen = require("src.general")
local wbaseMod = require("wBase_src.wBase_module")
local helpers = require("src.helpers")
local baseOps = require("src.base_ops")
local utils = require("src.utils")

local coreOps = {}

function coreOps.UpdateSave()
    self.script_state = JSON.encode({
        ["aBagGUID"] = utils.safeGetGUID(aBag), ["mBagGUID"] = utils.safeGetGUID(mBag),
        ["vBaseGUID"] = utils.safeGetGUID(vBase), ["wBaseGUID"] = utils.safeGetGUID(wBase),
        ["tZoneGUID"] = utils.safeGetGUID(tZone),
        ["OWEnable"] = OWEnable, ["mapIsBuild"] = mapIsBuild, ["tBag"] = tBag,
        ["baseVGUID"] = baseVGUID, ["baseWGUID"] = baseWGUID,
        ["toggleMapBuild"] = toggleMapBuild, ["toggleZoneSpawn"] = toggleZoneSpawn,
        ["isLiftObjects"] = isLiftObjects, ["isStandartSize"] = isStandartSize
    })
end

function coreOps.ContinueUnit()
    if not aBase or not wBase or not vBase then return end
    gen.setObjectsInteractable({objects={self, mBag, aBag, vBase, wBase}, isInteractable=false, isLocked=true})
    vBaseOn = true
    coreOps.reStart()
    broadcastToAll("Continue ONE WORLD...", CONFIG.UI_COLORS.YELLOW)
    currentBase = aBase.getGUID()
    local name = ""
    name, _, _, r1, r3, pxy, r90, lnk = coreOps.ParceData(wBase.getDescription())
    self.UI.setAttribute("mainPanel", "active", true)
    baseOps.calculateRotationDirection()
    broadcastToAll("Running Version: "..self.getDescription(), CONFIG.UI_COLORS.YELLOW)
    gen.SetUIText(name)
    baseOps.rotBase()
    Wait.time(function() coreOps.SetUI() end, 0.1)
end

function coreOps.OWSpawnObject(_type, _pos, _rot, _scale)
    return spawnObject({type = _type, position = _pos, rotation = _rot, scale = _scale})
end

function coreOps.PutVariable()
    if not tZone or not vBase or not wBase then return end
    baseOps.calculateRotationDirection()
    if vBaseOn then vBase.interactable = false end

    tZone.setName("_OW_tZone")

    Wait.condition(function()
        if not wBase then return end
        local wBRot = wBase.getRotation()
        if wBRot[1] > 170 then r1 = 180 end
        if wBRot[3] > 170 then r3 = 180 end
        local desc = wBase.getDescription()
        if desc ~= "" and getObjectFromGUID(desc) then
            aBase = getObjectFromGUID(desc)
            _, _, _, r1, r3, pxy, r90, lnk = coreOps.ParceData(desc)
        end
        if vBaseOn then
            wBase.interactable = false
        end
    end,
    function() return wBase ~= nil end)

    Wait.time(function() gen.SetUIText() coreOps.SetUI() end, 0.1)
end

function coreOps.RecreateObjects(allObj)
    coreOps.reStart()
    if not tZone then
        local posZone = self.getPosition() + {x=0, y=self.getBoundsNormalized().size.y, z=0}
        tZone = coreOps.OWSpawnObject("ScriptingTrigger", posZone, self.getRotation(), self.getBoundsNormalized().size)
    end
    Wait.time(function() coreOps.PutVariable() end, 0.2)
end

function coreOps.CreateStartBags()
    if not mBag then
        cbNMBag()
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

function coreOps.FindNeedObjects(allObj)
    local logS = ""
    for _, obj in ipairs(allObj) do
        if(obj.getDescription() == CONFIG.OBJECT_NAMES.MBAG) then mBag = obj
        elseif(obj.getDescription():find(CONFIG.OBJECT_NAMES.ABAG)) then aBag = obj
        elseif(obj.getName() == CONFIG.OBJECT_NAMES.WBASE) then wBase = obj end
    end
    if not mBag or not aBag then
        logS = logS.."Missing bags. Zone Object Bag and(or) Base Token Bag."
        coreOps.CreateStartBags()
    end
    if not vBase then
        logS = logS.." Missing Hub View Token."
        NewVBase()
    end
    if not wBase then
        logS = logS.." Missing Hub World Token."
        NewWBase()
    end
    if logS ~= "" then
        broadcastToAll(logS, CONFIG.UI_COLORS.YELLOW)
        return false
    end
    return true
end

function coreOps.InitUnit(allObj)
    if(not coreOps.FindNeedObjects(allObj)) then return false end
    if not mBag or not aBag then return false end
    coreOps.RecreateObjects(allObj)
    local logStr = ""
    if mBag.getName() == CONFIG.BAG_NAMES.DEFAULT or aBag.getName() == CONFIG.BAG_NAMES.DEFAULT then logStr = logStr.." ReName Your Bags." end
    if mBag.getName() ~= aBag.getName() then logStr = logStr.." Unmatched Bag Names." end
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

function coreOps.TogleEnable()
    if activeEdit then EditMode() return end
    if not aBag then return end
    if treeMap[1] ~= string.sub(aBag.getDescription(), 10) then coreOps.reStart() end

    local selfPos = self.getPosition()
    if not vBaseOn then
        local targetY = utils.nearestAxisRotation(self.getRotation().y)
        self.setRotation({x = 0, y = targetY, z = 0})
        Wait.time(function()
            self.UI.setAttribute("mainPanel", "active", true)
            baseOps.calculateRotationDirection()
            gen.setObjectsInteractable({objects={self, mBag, aBag, vBase, wBase}, isInteractable=false, isLocked=true})
            helpers.positionObjectsForMode(selfPos, true)
            broadcastToAll("Running Version: "..self.getDescription(), CONFIG.UI_COLORS.YELLOW)
            vBaseOn = true
            gen.SetUIText()
            r1, r3, r90 = 0, 0, 0
            baseOps.rotBase()
            Wait.time(function() coreOps.SetUI() end, 0.1)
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
        helpers.positionObjectsForMode(selfPos, false)
        self.setPositionSmooth({selfPos[1], selfPos[2] + 0.1, selfPos[3]})
        wpx = nil
        coreOps.reStart(self.UI.getAttribute("b1", "text"))
        Wait.time(function() coreOps.SetUI() end, 0.1)
        return
    end
    if tBag then ClearSet("true")
    else coreOps.NoBase() end
    Wait.time(function() coreOps.SetUI() end, 0.1)
end

function coreOps.reStart(what)
    if not aBag then return end
    treeMap = {}
    treeMap[1] = string.sub(aBag.getDescription(), 10)
    treeMap[0] = 1
    if treeMap[1] == "" then treeMap[1] = nil treeMap[0] = 0 end
    treeMap[-1] = treeMap[0]

    local selfPos, selfRot, selfBSize = self.getPosition() - {x=0, y=5, z=0}, self.getRotation(), self.getBoundsNormalized().size + {x=0, y=10, z=0}
    local zoneForSBx = coreOps.OWSpawnObject("ScriptingTrigger", selfPos, selfRot, selfBSize)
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
                if vBaseOn and wBase and zoneObj[i].guid == wBase.getDescription() then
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
    coreOps.UpdateSave()
end

function coreOps.SetUI()
    self.UI.setAttribute("b5", "active", aBase and true or false)
    self.UI.setAttribute("b1", "text", not vBaseOn and "Init" or (wBase and wBase.getDescription() == "") and "END" or "CLR")
    self.UI.setAttribute("b6", "text", (wpx or pxy) and "*" or "")
    self.UI.setAttribute("b11", "text", toggleMapBuild and "F" or "S")
    self.UI.setAttribute("b12", "text", toggleZoneSpawn and "C" or "S")
    self.UI.setAttribute("b13", "text", isLiftObjects and "L" or "NL")
    self.UI.setAttribute("b14", "text", isStandartSize and "O" or "N")
    for i = 1, 8 do
        self.UI.setAttribute("EMP"..i, "active", aBase and (i <= 6) or not aBase and (i >= 7))
    end
    self.UI.setAttribute("b9", "active",
        aBase and aBase.getLuaScript() ~= "" and not pxy and string.sub(aBase.getName(), 5) == self.UI.getAttribute("mTxt", "text") and not tBag or false
    )
    self.UI.setAttribute("b10", "active", helpers.CheckInteractable())
    self.UI.setAttribute("EMP1", "text", linkToMap and "unLink" or "Link")
    coreOps.UpdateSave()
end

local LIMIT_W = 9.01
local LIMIT_H = 5.35
local SQUARE_TOLERANCE = 0.15

function coreOps.cbTObj()
    wBase = getObjectFromGUID(baseWGUID)
    vBase = getObjectFromGUID(baseVGUID)
    if not wBase or not vBase then return end
    wBase.interactable = false
    vBase.interactable = false
    Wait.condition(
        function()
            if not wBase or not vBase then return end
            local baseSize = wBase.getBoundsNormalized().size
            if nl then wbaseMod.MakeLink() end
            r90 = baseSize.z > baseSize.x * 1.05 and 1 or 0
            local sc = wBase.getScale()
            local limitX, limitZ = LIMIT_W, LIMIT_H
            if r90 == 1 then limitX, limitZ = limitZ, limitX end
            if sc.x > limitX or sc.z > limitZ
                or math.abs(sc.x / sc.z - 1) > SQUARE_TOLERANCE then
                baseOps.FitBase(wBase)
            end
            baseOps.rotBase()
            local sizeZone = {vBase.getBoundsNormalized().size.x, 10, vBase.getBoundsNormalized().size.z}
            local posZone = vBase.getPosition() + {x=0, y=5.09, z=0}
            if tZone and (toggleZoneSpawn or not firstChangeTZone) then
                tZone.setPosition(posZone) tZone.setScale(sizeZone) tZone.setRotation(vBase.getRotation())
                firstChangeTZone = true
            end
        end,
        function() return wBase and wBase.getBoundsNormalized().size.x > 0 end
    )
end

function coreOps.JotBase(wScaleBase, vScaleBase)
    if not aBag or not wBase or not aBase or not vBase then return end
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

function coreOps.NoBase()
    if not wBase or not vBase then return end
    r1, r3, r90 = 0, 0, 0
    aBase, lnk = nil, ""
    wpx, pxy = nil, nil
    wBase.setDescription("")
    wBase.setScale({sizeWPlate, 1, sizeWPlate})
    vBase.setScale({sizeVPlate, 1, sizeVPlate})
    local c = {image = CONFIG.IMAGE_ASSETS.DEFAULT_BASE}
    vBase.setCustomObject(c) vBase.reload()
    wBase.setCustomObject(c) wBase.reload()
    gen.SetUIText()
    coreOps.cbTObj()
end

function coreOps.GetBase(bGuid)
    if not wBase or not aBag then return end
    linkToMap = nil
    if not vBaseOn or bGuid == wBase.getDescription() then return end
    if tBag then ClearSet() end
    wBase.setDescription("")
    local preLNK = lnk
    _, _, _, r1, r3, pxy, r90, lnk = coreOps.ParceData(bGuid)
    aBase = nil
    if pxy and not wpx then
        wpx = bGuid
        broadcastToAll("Entering Parent View...", CONFIG.UI_COLORS.GREEN)
    elseif(wpx) then lnk = preLNK end
    if getObjectFromGUID(bGuid) then coreOps.cbGetBase(getObjectFromGUID(bGuid)) return end

    aBag.takeObject({
        guid = bGuid, position = {0, -3, 0}, rotation = {0, 0, 0},
        smooth = false, callback = "cbGetBase", callback_owner = self
    })
    coreOps.UpdateSave()
end

function coreOps.cbGetBase(base)
    if not base or not wBase or not vBase then return end
    local scalewBase, scalevBase = {}, {}
    _, scalewBase, scalevBase = coreOps.ParceData(base.getGUID())
    local locPos = self.getPosition()
    base.setPosition({locPos.x, locPos.y - 0.5, locPos.z}) base.lock() base.interactable = false aBase = base
    wBase.setDescription(base.getGUID())
    local selfPos = self.getPosition()
    wBase.setPosition({selfPos[1], selfPos[2] + 0.05, selfPos[3] - (CONFIG.POSITIONS.WBASE_OFFSET_Z_FACTOR * r2)})
    helpers.RollBack(base.getGUID())
    local setImage = ""
    if wpx and wpx ~= wBase.getDescription() then
        setImage = base.getCustomObject().image
    else
        wBase.setCustomObject({image = base.getCustomObject().image}) wBase.setScale(scalewBase) wBase.reload()
        if pxy then
            local wpxObj = getObjectFromGUID(wpx)
            if wpxObj then setImage = wpxObj.getCustomObject().image end
        else
            setImage = base.getCustomObject().image
        end
    end
    vBase.setCustomObject({image=setImage}) vBase.setScale(scalevBase) vBase.reload()
    gen.SetUIText(base.getName():sub(5)) coreOps.SetUI() coreOps.cbTObj()
end

function coreOps.isPVw()
    if wpx then broadcastToAll("Action Canceled While in Parent View.", CONFIG.UI_COLORS.YELLOW) return true end
end

function coreOps.ParceData(bGuid)
    if not aBag then return end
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

local function cbPutBase()
    nl = currentBase
    coreOps.GetBase(currentBase)
    currentBase = nil
end

function coreOps.PutBase(guid)
    if not guid then return end
    aBase = getObjectFromGUID(guid)
    if not aBase then return end
    coreOps.JotBase()
    aBase.setLuaScript("") aBase.setDescription("")
    if wBase then wBase.setDescription("") end
    if not treeMap[1] then treeMap[1] = guid aBag.setDescription("_OW_aBaG_"..treeMap[1]) treeMap[0] = 1 end
    currentBase = guid
    broadcastToAll("Packing Base...", CONFIG.UI_COLORS.YELLOW)
    Wait.time(function() cbPutBase() end, 0.2)
end

function coreOps.CbImport()
    if not aBase or not iBag or not aBag or not mBag then return end
    local selfPos = self.getPosition() + {x=-5.5*r2, y=4, z=0}
    aBase.setPosition(selfPos)
    local bagName = string.sub(iBag.getName(), 5)
    local desc = iBag.getDescription()
    aBase.setName(CONFIG.ZONE_PREFIX..bagName)
    print(bagName)
    if not desc:find("},{") then
        local sizeMap = isStandartSize and "{18.0;1.0;18.0}" or "{25.0;1.0;25.0}"
        desc = desc:sub(1, 6)..",{1.85;1;1.85},"..sizeMap..",0,0,2,0"
        iBag.setDescription(desc)
    end
    local scr = aBag.getLuaScript()
    scr = scr.."\n--"..aBase.getGUID()..","..string.sub(aBase.getName(), 5)..string.sub(desc, 7)..",".."\n"
    aBag.setLuaScript(scr)
    iBag.setDescription("") iBag.setName("") aBase.setDescription(iBag.guid)
    if currentBase then
        local curObj = getObjectFromGUID(currentBase)
        if curObj then
            local inner = getObjectFromGUID(curObj.getDescription())
            if inner then inner.destruct() end
            curObj.destruct()
        end
    end
    currentBase = nil
    broadcastToAll("Import Complete.", CONFIG.UI_COLORS.YELLOW)
    nl = aBase.getGUID()
    wbaseMod.MakeLink()
    aBase.unlock() aBag.putObject(aBase) aBase = nil iBag.unlock() mBag.putObject(iBag) iBag = nil
end

return coreOps