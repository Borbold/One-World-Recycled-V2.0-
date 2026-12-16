local hub = nil

function onLoad()
    hub = getObjectFromGUID("55c90c")
end

function onObjectCollisionEnter(registered_object, info)
    if hub then
        hub.call("WBase_OnCollision", {
            reg = info.collision_object,
            col = registered_object
        })
    end
end