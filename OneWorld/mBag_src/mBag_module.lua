local gen = require("mBag_src.general")
local mainGen = require("src.general")

local mBagMod = {}

local activeBag, cloneActiveBag
local CHUNK_SIZE = 10
local chunkGen = 0

function mBagMod.init()
    cloneActiveBag = self.getVar("mBag_cloneActiveBagGUID") and getObjectFromGUID(self.getVar("mBag_cloneActiveBagGUID"))
    activeBag = nil
    if (prs and prs ~= "") or (ss and ss ~= "") then
        Wait.condition(
            function()
                if tBag then
                    if prs ~= "" then self.setVar("prs", prs) end
                    if ss ~= "" then self.setVar("ss", ss) end
                else
                    prs, ss = "", ""
                end
            end,
            function() return true end
        )
    end
end

function mBagMod.UpdateSave()
    self.setVar("mBag_cloneActiveBagGUID", cloneActiveBag and cloneActiveBag.getGUID())
end

local function runInChunks(task, total, onDone)
    if total < 1 then onDone() return end
    chunkGen = chunkGen + 1
    local genL, index = chunkGen, 1
    local function step()
        if genL ~= chunkGen then return end
        local last = math.min(index + CHUNK_SIZE - 1, total)
        while index <= last do
            task(index)
            index = index + 1
        end
        if index > total then onDone() return end
        if (index - 1) % 5000 == 0 then
            print(("[OneWorld] %d / %d"):format(index - 1, total))
        end
        Wait.frames(step, 1)
    end
    step()
end

function mBagMod.CreateBagBuild(bag)
    bag.lock() activeBag = bag
    cloneActiveBag = activeBag.clone()
    cloneActiveBag.setColorTint({0.713, 0.247, 0.313, 0.2})
    cloneActiveBag.setName("Copy build map")
    local posSpawn = wBase.getPosition()
    cloneActiveBag.setPosition({posSpawn.x, posSpawn.y - 5, posSpawn.z})
    mBagMod.Build()
end

local function EndBuild()
    self.setVar("prs", prs)
    self.setVar("ss", ss)
    broadcastToAll("Finished Building.", {0.943, 0.745, 0.14})
    if activeBag then
        activeBag.destruct()
        activeBag = nil
    end
    mBagMod.UpdateSave()
    Wait.time(|| SetUI(), 0.1)
end

local function PutObjectsBuild(objectsString, index)
    local objectWords = gen.parseStringInWords({pString=objectsString[index],rStr="[^,]+"})
    local t = {
        guid = objectWords[1]:sub(3),
        position = {x=tonumber(objectWords[2]), y=tonumber(objectWords[3]), z=tonumber(objectWords[4])},
        rotation = {x=tonumber(objectWords[5]), y=tonumber(objectWords[6]), z=tonumber(objectWords[7])},
        callback = "UnderPack", callback_owner = self, smooth = false
    }
    local taken = activeBag.takeObject(t)
    if taken then taken.setLock(objectWords[8] == "1") end
    return index + 1
end

function mBagMod.Build()
    prs = aBase.getLuaScript()
    if prs == "" or #activeBag.getObjects() == 0 then EndBuild() return end
    ss = ""
    local objectsString = gen.parseStringInWords({pString=prs, rStr="[^\n]+"})
    if #objectsString == 0 then EndBuild() return end
    if(toggleMapBuild) then
        runInChunks(
            function(i) PutObjectsBuild(objectsString, i) end,
            #objectsString,
            function() Wait.time(|| EndBuild(), 0.2) end
        )
    else
        local index = 1
        Wait.condition(
            function() Wait.time(|| EndBuild(), 0.2) end,
            function()
                if #objectsString == 1 and index == 2 then return true end
                index = PutObjectsBuild(objectsString, index)
                return index > #objectsString
            end
        )
    end
end

function mBagMod.UnderPack(obj)
    ss = ss..obj.guid..","
    if(obj.hasTag("noInteract")) then obj.interactable = false else obj.interactable = true end
end

local function EndClear()
    mBag.putObject(cloneActiveBag) cloneActiveBag = nil
    JotBase()
    prs = "" self.setVar("prs", "")
    ss = "" self.setVar("ss", ss)
    broadcastToAll("Clearing Complete.", {0.943, 0.745, 0.14})
    Wait.condition(
        function() SetUI() end,
        function() return not tBag end
    )
    mBagMod.UpdateSave()
end

function mBagMod.DoClear()
    if not cloneActiveBag then
        broadcastToAll("Clear failed: build copy missing. Use Pack instead.", {0.943, 0.745, 0.14})
        return
    end
    aBase.setDescription(cloneActiveBag.getGUID())
    local packGUID = gen.parseStringInWords({pString=ss, rStr="[^,]+"})
    local function clearOne(i)
        local obj = getObjectFromGUID(packGUID[i])
        if obj then obj.destruct() end
    end
    if(toggleMapBuild) then
        runInChunks(clearOne, #packGUID, function() Wait.time(|| EndClear(), 0.2) end)
    else
        local index = 1
        Wait.condition(
            function() Wait.time(|| EndClear(), 0.2) end,
            function()
                if index > #packGUID then return true end
                clearOne(index)
                index = index + 1
                return index > #packGUID
            end
        )
    end
end

local function EndPack(spawnedBag)
    mBag.putObject(spawnedBag)
    JotBase()
    StowBase() NoBase()
    Wait.time(|| mainGen.SetUIText(), 0.1)
    self.setVar("prs", "")
    ss = "" self.setVar("ss", ss)
    broadcastToAll("Packing Complete.", {0.943, 0.745, 0.14})
    Wait.condition(
        function() SetUI() end,
        function() return not tBag end
    )
    if(cloneActiveBag) then cloneActiveBag.destruct() cloneActiveBag = nil end
end

function mBagMod.DoPack(spawnedBag)
    aBase.setDescription(spawnedBag.getGUID())
    local packGUID = gen.parseStringInWords({pString=ss, rStr="[^,]+"})
    local function packOne(i)
        local obj = getObjectFromGUID(packGUID[i])
        if obj then
            spawnedBag.putObject(obj)
            ss = (ss:gsub(packGUID[i], "", 1))
        end
    end
    if(toggleMapBuild) then
        runInChunks(packOne, #packGUID, function() Wait.time(|| EndPack(spawnedBag), 0.2) end)
    else
        local index = 1
        Wait.condition(
            function() Wait.time(|| EndPack(spawnedBag), 0.2) end,
            function()
                if index > #packGUID then return true end
                packOne(index)
                index = index + 1
                return index > #packGUID
            end
        )
    end
end

function mBagMod.Export(bag)
    local eBase = aBase.clone({position = {-7, -23, -4}})
    bag.setName("OW"..string.sub(eBase.getName(), 3))
    local index = 1
    Wait.condition(function()
        local wSize = wBase.getScale()
        local vSize = vBase.getScale()
        local baseInfo = string.format(
            "%s,{%.2f;1.0;%.2f},{%.2f;1.0;%.2f},%d,%d,2,%d",
            eBase.getGUID(), wSize[1], wSize[3], vSize[1], vSize[3], r1, r3, r90
        )
        bag.setDescription(baseInfo) eBase.setDescription(bag.getGUID()) bag.putObject(eBase)
        iBag = nil
        Wait.time(|| SetUI(), 0.1)
    end,
    function()
        local objectsString, objectGUID = gen.parseStringInWords({pString=eBase.getLuaScript(),rStr="[^\n]+"}), ""
        if #objectsString == 0 or not objectsString[index] then return true end
        for w in objectsString[index]:gmatch("[^,]+") do
            objectGUID = w:sub(3)
            break
        end
        if getObjectFromGUID(objectGUID) then bag.putObject(getObjectFromGUID(objectGUID)) end
        index = index + 1
        return index > #objectsString
    end)
end

function mBagMod.PreImport(obj)
    if currentBase then
        local prefix = string.sub(currentBase, 1, 2)
        if prefix == "i_" or prefix == "c_" then
            local newGuid = string.sub(currentBase, 3)
            obj.setDescription(newGuid)
            local srcObj = getObjectFromGUID(newGuid)
            local src = srcObj and srcObj.getLuaScript() or ""
            if string.sub(src, -2) ~= "\r\n" then
                src = src .. "\r\n"
            end
            obj.setLuaScript(src)
        end
    end
    obj.lock()
    local t = {position = {3, -29, -7}}
    local srcBag = getObjectFromGUID(obj.getDescription())
    if not srcBag then
        broadcastToAll("Import failed: source bag not found.", {0.943, 0.745, 0.14})
        return
    end
    local nBag = srcBag.clone(t)
    nBag.setPosition({3, -39, -7})
    nBag.lock()
    iBag = nBag
    Wait.time(|| mBagMod.DoImport(obj.getGUID()), 0.2)
end

function mBagMod.DoImport(currentGUID)
    local t = {position = {0, -3, 0}}
    aBase = getObjectFromGUID(currentGUID).clone(t)
    currentBase = currentGUID
    Wait.time(|| CbImport(), 0.2)
end

return mBagMod