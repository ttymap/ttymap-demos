-- plugin.demos — scripted scenes for ttymap's 3D view. `:` *Demos* lists
-- them: Enter plays one, or stops it if it plays. A scene moves its own
-- things and the camera; Esc, or any key that moves the map, stops it
-- and hands the camera back.
--
-- A scene is a module in `plugin.demos.scenes` named in SCENES, which
-- returns a table:
--
--   name      its row in *Demos*
--   duration  seconds it lasts
--   start()   puts its things on the map and returns its state
--   step(state, t, frame)
--             moves them to `t` seconds in and returns the camera for
--             that moment, as `ttymap.map.set_camera` takes it
--   stop(state)
--             takes its things off the map

local M = {}

local SCENES = { "haneda_approach" }

-- Where the camera goes once a scene lets go of it: back on the ground
-- under where it stood, with the map's own lens.
local RELEASE = { alt = false, zoom = 16, fov = 45, roll = 0 }

local playing = nil

-- `yielded` when another camera move ended the scene: the follower's
-- release has already set the camera, before that move.
local function stop(yielded)
    local s = playing
    if not s then return end
    playing = nil
    s.tick:remove()
    s.esc:remove()
    s.scene.stop(s.state)
    if s.follower:active() then s.follower:stop() end
    if not yielded then ttymap.map.set_camera(RELEASE) end
    ttymap.notify("Demo: " .. s.scene.name .. " ended")
end

local function play(scene)
    stop()
    -- The follower holds the zoom too, so that a zoom key ends the scene.
    local s = { scene = scene, state = scene.start(), t = 0, zoom = ttymap.map.camera().zoom }
    s.follower = ttymap.map.follow({
        on_cancel = function() stop(true) end,
        release = RELEASE,
    })
    s.esc = ttymap.register_keybind({
        id = "demos_stop",
        key = "Esc",
        label = "Demos: stop the scene",
        invoke = function() stop() end,
    })
    s.tick = ttymap.on_tick(function(frame, dt)
        s.t = s.t + dt
        if s.t >= scene.duration then return stop() end
        local cam = scene.step(s.state, s.t, frame)
        cam.mode, cam.zoom = "3d", s.zoom
        s.follower:set(cam)
    end)
    playing = s
    ttymap.notify("Demo: " .. scene.name .. " (Esc stops)")
end

local function open()
    local all = {}
    for i, name in ipairs(SCENES) do
        all[i] = require("plugin.demos.scenes." .. name)
    end
    local rows = all
    ttymap.palette.open({
        prompt = "demo> ",
        filter = function(query)
            query = query:lower()
            rows = {}
            for _, scene in ipairs(all) do
                if scene.name:lower():find(query, 1, true) then rows[#rows + 1] = scene end
            end
        end,
        items = function()
            local out = {}
            for i, scene in ipairs(rows) do
                out[i] = { label = scene.name, hint = playing and playing.scene == scene and "playing" or "" }
            end
            return out
        end,
        execute = function(idx)
            local scene = rows[idx]
            if not scene then return end
            if playing and playing.scene == scene then
                stop()
            else
                play(scene)
            end
        end,
    })
end

function M.setup() ttymap.register_palette_command({ label = "Demos", invoke = open }) end

return M
