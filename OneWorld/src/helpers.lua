local helpers = {}

function helpers.positionObject(obj, position, scale, smooth)
    if not obj then return end
    obj.setScale(scale)
    if smooth then
        obj.setPositionSmooth(position)
    else
        obj.setPosition(position)
    end
end

function helpers.positionObjectsForMode(selfPos, isEnabled)
    local mBagScale = isEnabled and {0, 0, 0} or {1, 1, 1}
    local aBagScale = isEnabled and {0, 0, 0} or {1, 1, 1}
    local vBaseScale = isEnabled and {sizeVPlate, 1, sizeVPlate} or {0.5, 1, 0.5}
    local wBaseScale = isEnabled and {sizeWPlate, 1, sizeWPlate} or {0.5, 1, 0.5}

    local mBagPos = isEnabled and {selfPos[1] - 3, selfPos[2] + 5, selfPos[3]} or {selfPos[1] - 3, selfPos[2] + 3, selfPos[3]}
    local aBagPos = isEnabled and {selfPos[1], selfPos[2] + 5, selfPos[3]} or {selfPos[1], selfPos[2] + 3, selfPos[3]}
    local vBasePos = isEnabled and {0, CONFIG.POSITIONS.VBASE_ENABLED_Y, 0} or {selfPos[1] + 3, selfPos[2] + 3, selfPos[3] - 1}
    local enableWPos = {selfPos[1], selfPos[2] + CONFIG.POSITIONS.WBASE_OFFSET_Y, selfPos[3] - CONFIG.POSITIONS.WBASE_OFFSET_Z_FACTOR * r2}
    local wBasePos = isEnabled and enableWPos or {selfPos[1] + 3, selfPos[2] + 3, selfPos[3] + 1}

    helpers.positionObject(mBag, mBagPos, mBagScale, not isEnabled)
    helpers.positionObject(aBag, aBagPos, aBagScale, not isEnabled)
    helpers.positionObject(vBase, vBasePos, vBaseScale, not isEnabled)
    helpers.positionObject(wBase, wBasePos, wBaseScale, not isEnabled)
end

function helpers.CheckInteractable()
    if not tBag then return false end
    for word in prs:gmatch("%-%-([^,\n]+)") do
        local getObj = getObjectFromGUID(word)
        if getObj and not getObj.interactable then return true end
    end
    return false
end

function helpers.RollBack(guid)
    local n = 0
    for i = 2, treeMap[0] do if(treeMap[i] == guid) then n = i break end end
    if n == 0 then treeMap[0] = treeMap[0] + 1
    else for i = n, treeMap[0] do treeMap[i] = treeMap[i + 1] end end
    treeMap[treeMap[0]] = guid treeMap[-1] = treeMap[0]
end

function helpers.getBaseInfoCustomTokenCreate(selfObj, offset)
    local rotY = math.rad(selfObj.getRotation().y)
    local selfPos = selfObj.getPosition() + {x=3*math.cos(rotY) - math.sin(rotY), y=2.5, z=math.cos(rotY) - 3*math.sin(rotY) - offset}
    return rotY, selfPos, selfObj.getRotation(), {0.5, 1, 0.5}
end

return helpers