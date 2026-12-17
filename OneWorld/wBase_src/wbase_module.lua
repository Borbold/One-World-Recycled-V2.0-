-- wBase_module: coliziuni pe placa mica (wBase), import de harti si linkuri.
-- [SIGUR] "OWx_" = sac exportat; "SBx_" = token baza noua; "SET_" = set de import.
local M = {}

local gen = require("wBase_src.general")
local collisionObj = nil
local UIscale = {w = 450, h = 270}
local hub = nil

function M.init(hubObj)
    hub = hubObj
end

-- Pune pe wBase un script care trimite coliziunile direct la hub (fara Global)
function M.attachScript(wb)
    if not wb or not hub then return end
    local src = string.format([[
function onCollisionEnter(info)
    local hub = getObjectFromGUID("%s")
    if hub and info and info.collision_object then
        hub.call("WBase_OnCollision", {reg = self, col = info.collision_object})
    end
end
]], hub.getGUID())
    if wb.getLuaScript() ~= src then
        wb.setLuaScript(src)
    end
end

local function parseLinks()
    local out = {}
    local t = hub.getVar("lnk")
    if not t or t == "" then return out end
    for entry in t:gmatch("[^,]+") do
        local x, z, sX, sY, guid = entry:match(
            "^%(([%d%.%-]+);([%d%.%-]+)%)%(([%d%.%-]+);([%d%.%-]+)%)@(%w+)$")
        if guid then table.insert(out, {x = x, z = z, sX = sX, sY = sY, guid = guid}) end
    end
    return out
end

function M.SetLinks()
    local wBase = hub.getVar("wBase")
    local lnk = hub.getVar("lnk")
    if not wBase or lnk == nil then return end

    local CONFIG = hub.getVar("CONFIG")
    local r90 = hub.getVar("r90")
    local rotZ = 0
    if r90 == 1 then
        rotZ = ((wBase.getRotation().y == 270 and wBase.getRotation().z == 180) or (wBase.getRotation().y == 90 and wBase.getRotation().z == 180)) and -1 or 1
    else
        rotZ = wBase.getRotation().z == 0 and 1 or -1
    end

    local xmlTable = {
        {
            tag = "Panel",
            attributes = {
                scale = 1.85 / wBase.getScale().x .. " 1 " .. 1.85 / wBase.getScale().z,
                position = "0 0 " .. (-6 * rotZ),
                width = rotZ == 1 and tostring(UIscale.w) or tostring(UIscale.h),
                height = rotZ == 1 and tostring(UIscale.h) or tostring(UIscale.w),
                rotation = "0 " .. wBase.getRotation().z .. " 0"
            },
            children = {}
        }
    }

    if wBase.getDescription() == "" then return end
    Wait.time(function()
        local curWBase = hub.getVar("wBase")
        if not curWBase then return end
        for i, l in ipairs(parseLinks()) do
            table.insert(xmlTable[1].children, {
                tag = "Button",
                attributes = {
                    id = "link" .. i,
                    image = CONFIG.IMAGE_ASSETS.UI_LINK,
                    width = l.sX,
                    height = l.sY,
                    offsetXY = l.x .. " " .. l.z,
                    onClick = hub.getGUID() .. "/WBase_ButtonLink"
                }
            })
        end
        curWBase.UI.setXmlTable(xmlTable)
    end, 0.1)
end

function M.MakeLink()
    local wBase = hub.getVar("wBase")
    if not wBase then return end
    local CONFIG = hub.getVar("CONFIG")
    local r2 = hub.getVar("r2")
    local pos = wBase.getPosition() + {x = -5.5 * r2, y = 2.5, z = 0}
    local p = {
        type = "Custom_Token",
        position = {pos[1], pos[2], pos[3]},
        rotation = {0, 90, 0},
        scale = {0.07, 0.1, 0.07},
        callback_owner = hub,
        callback = "WBase_cbMLink"
    }
    Wait.time(function()
        spawnObject(p).setCustomObject({image = CONFIG.IMAGE_ASSETS.UI_LINK, thickness = 0.01})
    end, 0.1)
end

function M.cbMLink(linkBase)
    local nl = hub.getVar("nl")
    linkBase.setDescription(nl)
    local bn = hub.call("ParceData", nl)
    linkBase.setName(bn)
    hub.setVar("nl", nil)
    linkBase.setLuaScript(gen.getSciptLinkPlate())
    linkBase.setGMNotes(hub.getGUID()) linkBase.registerCollisions(false)
end

function M.ButtonLink(_, _, id)
    local linkId = tonumber(id:gsub("%D", ""), 10)
    if hub.getVar("mapIsBuild") then broadcastToAll("Pack map objects", {0.94, 0.65, 0.02}) return end
    if hub.getVar("activeEdit") then hub.call("EditMode") return end
    local link = parseLinks()[linkId]
    if not link then broadcastToAll("No link on this plate", {0.94, 0.65, 0.02}) return end
    local parsed = hub.call("ParceData", link.guid)
    if not parsed then broadcastToAll("Linked base not found in world", {0.94, 0.65, 0.02}) return end
    local name = string.sub(parsed, 1, 21)
    if name ~= hub.UI.getAttribute("mTxt", "text") then
        gen.SetUIText({name, hub})
        hub.setVar("linkToMap", link.guid)
        hub.call("SetUI")
    else
        hub.call("GetBase", link.guid)
    end
end

local function AddLink()
    local wBase = hub.getVar("wBase")
    if hub.call("isPVw") then collisionObj.destruct() return end
    if collisionObj.getDescription() == wBase.getDescription() then
        collisionObj.destruct()
        broadcastToAll("Link to Self or duplicate Link", {0.943, 0.745, 0.14})
        return
    end
    local locP = wBase.positionToLocal(collisionObj.getPosition())
    gen.setNewLink({oneWorld = hub, locP = locP, collisionObj = collisionObj, plateScale = wBase.getScale()})
    collisionObj.destruct()
    hub.call("JotBase")
    M.SetLinks()
end

local function NewBase()
    local scr = hub.getVar("aBag").getLuaScript()
    if scr:find(collisionObj.getGUID()) then
        broadcastToAll("Duplicate GUID.", {0.943, 0.745, 0.14})
    else
        hub.call("PutBase", collisionObj.getGUID())
    end
end

function M.cbCTBase(base)
    hub.setVar("currentBase", "c_" .. collisionObj.getGUID())
    collisionObj.setDescription(base.getGUID())
    base.setName("SBx_" .. string.sub(collisionObj.getName(), 5))
    hub.call("PreImport", base)
end

local function DoImport()
    local CONFIG = hub.getVar("CONFIG")
    if hub.getVar("aBag").getDescription() == "_OW_aBaG" then
        broadcastToAll("!! Can Not Import to an Empty World !!", {0.95, 0.95, 0.95})
        return
    end
    if string.sub(collisionObj.getName(), 1, 4) == "SET_" then
        collisionObj.setDescription("")
        for _, v in ipairs(collisionObj.getObjects()) do
            if v.name:find("SBx_") then
                hub.setVar("currentBase", "i_" .. collisionObj.getGUID())
                collisionObj.setDescription(v.guid)
                break
            end
        end
        if collisionObj.getDescription() == "" then
            broadcastToAll("Creating Hidden Base...", {0.943, 0.745, 0.14})
            spawnObject({type = "Custom_Token", position = {-10, -45, 0}, callback_owner = hub, callback = "WBase_cbCTBase"})
                .setCustomObject({image = CONFIG.IMAGE_ASSETS.UI_LINK, thickness = 0.1})
            return
        end
    end
    broadcastToAll("Importing Art...", {0.943, 0.745, 0.14})
    collisionObj.takeObject({
        position = {-10, -45, 0},
        guid = string.sub(collisionObj.getDescription(), 1, 6),
        callback = "PreImport",
        callback_owner = hub,
        smooth = false
    })
end

function M.onCollisionEnter(registered_object, info)
    local wBase = hub.getVar("wBase")
    local CONFIG = hub.getVar("CONFIG")
    if registered_object ~= wBase or not hub.getVar("vBaseOn") or collisionObj == info.collision_object then return end
    collisionObj = info.collision_object
    collisionObj.setName((collisionObj.getName():gsub(",", ";")))
    local g = string.sub(collisionObj.getName(), 1, 4)
    if wBase.getDescription() == "" and g == "SBx_" and collisionObj.name == "Custom_Token" then
        NewBase()
    elseif wBase.getDescription() == "" and (g == "OWx_" or g == "SET_") and collisionObj.name == "Bag" then
        DoImport()
    elseif wBase.getDescription() ~= "" and collisionObj.getCustomObject().image == CONFIG.IMAGE_ASSETS.UI_LINK then
        AddLink()
    else
        broadcastToAll("!! Clear Hub to Import !!", {0.95, 0.95, 0.95})
    end
end

return M