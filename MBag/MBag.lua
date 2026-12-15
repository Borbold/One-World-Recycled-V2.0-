local gen = require("src.general")

function UpdateSave()
    self.script_state = JSON.encode({
        ["cloneActiveBagGUID"] = cloneActiveBag and cloneActiveBag.getGUID(),
        ["ss"] = ss, ["prs"] = prs
    })
end

function onLoad(savedData)
    local loadedData = JSON.decode(savedData or "")
    if loadedData then
        prs = loadedData.prs or ""
        ss = loadedData.ss or ""
        cloneActiveBag = loadedData.cloneActiveBagGUID and getObjectFromGUID(loadedData.cloneActiveBagGUID)
    end

    activeBag = nil
    oneWorld = getObjectFromGUID(self.getGMNotes())
    if (prs and prs ~= "") or (ss and ss ~= "") then
        Wait.condition(
            function()
                if oneWorld.getVar("tBag") then
                    if prs ~= "" then oneWorld.setVar("prs", prs) end
                    if ss ~= "" then oneWorld.setVar("ss", ss) end
                else
                    prs, ss = "", ""
                end
            end,
            function() return oneWorld ~= nil end
        )
    end
    Wait.condition(function() vBase = oneWorld.getVar("vBase") end, function() return oneWorld.getVar("vBase") ~= nil end)
end

-- Build --
local CHUNK_SIZE = 10
local chunkGen = 0

function CreateBagBuild(bag)
    vBase = oneWorld.getVar("vBase")
    bag.lock() activeBag = bag
    cloneActiveBag = activeBag.clone()
    cloneActiveBag.setColorTint({0.713, 0.247, 0.313, 0.2})
    cloneActiveBag.setName("Copy build map")
    local posSpawn = oneWorld.getVar("wBase").getPosition()
    cloneActiveBag.setPosition({posSpawn.x, posSpawn.y - 5, posSpawn.z})
    Build()
end
-- Обрабатывает total элементов порциями по CHUNK_SIZE, по одной порции за кадр.
-- Новая цепочка отменяет предыдущую через chunkGen.
local function runInChunks(task, total, onDone)
    if total < 1 then onDone() return end
    chunkGen = chunkGen + 1
    local gen, index = chunkGen, 1
    local function step()
        if gen ~= chunkGen then return end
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

local function EndBuild()
    oneWorld.setVar("prs", prs)
    oneWorld.setVar("ss", ss)
    broadcastToAll("Finished Building.", {0.943, 0.745, 0.14})
    if activeBag then
        activeBag.destruct()
        activeBag = nil
    end
    UpdateSave()
    Wait.time(|| oneWorld.call("SetUI"), 0.1)
end
local function PutObjectsBuild(objectsString, index)
    local objectWords = gen.parseStringInWords({pString=objectsString[index],rStr="[^,]+"})
    local t = {
        guid = objectWords[1]:sub(3),
        position = {x=tonumber(objectWords[2]), y=tonumber(objectWords[3]), z=tonumber(objectWords[4])},
        rotation = {x=tonumber(objectWords[5]), y=tonumber(objectWords[6]), z=tonumber(objectWords[7])},
        callback = "UnderPack", callback_owner = self, smooth = false
    } activeBag.takeObject(t).setLock(objectWords[8] == "1")
    return index + 1
end
function Build()
    prs = oneWorld.getVar("aBase").getLuaScript()
    if prs == "" or #activeBag.getObjects() == 0 then EndBuild() return end
    ss = ""
    local objectsString = gen.parseStringInWords({pString=prs, rStr="[^\n]+"})
    if(oneWorld.getVar("toggleMapBuild")) then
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
function UnderPack(obj)
    ss = ss..obj.guid..","
    if(obj.hasTag("noInteract")) then obj.interactable = false else obj.interactable = true end
end
----------

-- Clear --
local function EndClear()
    self.putObject(cloneActiveBag) cloneActiveBag = nil
    oneWorld.call("JotBase")
    prs = "" oneWorld.setVar("prs", "")
    ss = "" oneWorld.setVar("ss", ss)
    broadcastToAll("Clearing Complete.", {0.943, 0.745, 0.14})
    Wait.condition(
        function() oneWorld.call("SetUI") end,
        function() return not tBag end
    )
    UpdateSave()
end
function DoClear()
    ss = oneWorld.getVar("ss")
    oneWorld.getVar("aBase").setDescription(cloneActiveBag.getGUID())
    local packGUID = gen.parseStringInWords({pString=ss, rStr="[^,]+"})
    local function clearOne(i)
        local obj = getObjectFromGUID(packGUID[i])
        if obj then obj.destruct() end
    end
    if(oneWorld.getVar("toggleMapBuild")) then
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
-- Clear --

-- Pack --
local function EndPack(mBag)
    self.putObject(mBag)
    oneWorld.call("JotBase")
    oneWorld.call("StowBase") oneWorld.call("NoBase")
    Wait.time(|| vBase.call("SetUIText"), 0.1)
    oneWorld.setVar("prs", "")
    ss = "" oneWorld.setVar("ss", ss)
    broadcastToAll("Packing Complete.", {0.943, 0.745, 0.14})
    Wait.condition(
        function() oneWorld.call("SetUI") end,
        function() return not tBag end
    )
    if(cloneActiveBag) then cloneActiveBag.destruct() cloneActiveBag = nil end
end
function DoPack(mBag)
    if not vBase or vBase == null then vBase = oneWorld.getVar("vBase") end
    ss = oneWorld.getVar("ss")
    oneWorld.getVar("aBase").setDescription(mBag.getGUID())
    local packGUID = gen.parseStringInWords({pString=ss, rStr="[^,]+"})
    local function packOne(i)
        local obj = getObjectFromGUID(packGUID[i])
        if obj then
            mBag.putObject(obj)
            ss = ss.gsub(packGUID[i], "", 1)
        end
    end
    if(oneWorld.getVar("toggleMapBuild")) then
        runInChunks(packOne, #packGUID, function() Wait.time(|| EndPack(mBag), 0.2) end)
    else
        local index = 1
        Wait.condition(
            function() Wait.time(|| EndPack(mBag), 0.2) end,
            function()
                if index > #packGUID then return true end
                packOne(index)
                index = index + 1
                return index > #packGUID
            end
        )
    end
end
----------

-- Export --
function Export(bag)
    local eBase = oneWorld.getVar("aBase").clone({position = {-7, -23, -4}})
    bag.setName("OW"..string.sub(eBase.getName(), 3))
    local index = 1
    Wait.condition(function()
        local wSize = oneWorld.getVar("wBase").getScale()
        local vSize = oneWorld.getVar("vBase").getScale()
        local baseInfo = string.format(
            "%s,{%.2f;1.0;%.2f},{%.2f;1.0;%.2f},%d,%d,2,%d",
            eBase.getGUID(), wSize[1], wSize[3], vSize[1], vSize[3], oneWorld.getVar("r1"), oneWorld.getVar("r3"), oneWorld.getVar("r90")
        )
        bag.setDescription(baseInfo) eBase.setDescription(bag.getGUID()) bag.putObject(eBase)
        oneWorld.setVar("iBag", nil)
        Wait.time(|| oneWorld.call("SetUI"), 0.1)
    end,
    function()
        local objectsString, objectGUID = gen.parseStringInWords({pString=eBase.getLuaScript(),rStr="[^\n]+"}), ""
        for w in objectsString[index]:gmatch("[^,]+") do
            objectGUID = w:sub(3)
            break
        end
        if getObjectFromGUID(objectGUID) then bag.putObject(getObjectFromGUID(objectGUID)) end
        index = index + 1
        return index > #objectsString
    end)
end
----------

-- Import --
function PreImport(obj)
    local currentBase = oneWorld.getVar("currentBase")
    if currentBase then
        local prefix = string.sub(currentBase, 1, 2)
        if prefix == "i_" or prefix == "c_" then
            local newGuid = string.sub(currentBase, 3)
            obj.setDescription(newGuid)
            local src = getObjectFromGUID(newGuid).getLuaScript()
            if string.sub(src, -2) ~= "\r\n" then
                src = src .. "\r\n"
            end
            obj.setLuaScript(src)
        end
    end
    obj.lock()
    local t = {position = {3, -29, -7}}
    local nBag = getObjectFromGUID(obj.getDescription()).clone(t)
    nBag.setPosition({3, -39, -7})
    nBag.lock()
    oneWorld.setVar("iBag", nBag)
    Wait.time(|| DoImport(obj.getGUID()), 0.2)
end
function DoImport(currentGUID)
    local t = {position = {0, -3, 0}}
    oneWorld.setVar("aBase", getObjectFromGUID(currentGUID).clone(t))
    oneWorld.setVar("currentBase", currentGUID)
    Wait.time(|| oneWorld.call("CbImport"), 0.2)
end
----------
