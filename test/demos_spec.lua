local t = require "ttymap.test"

-- The scene's airliner is that of ttymap's flight plugin, plugin.tps, which ttymap.pack
-- fetches, so `ttymap test` does not load it: TTYMAP_PLUGINS names ttymap's plugins/lua.
local function setup()
    local dir = os.getenv("TTYMAP_PLUGINS")
    assert(dir, "set TTYMAP_PLUGINS to the plugins/lua directory of a ttymap checkout")
    package.path = dir .. "/?.lua;" .. dir .. "/?/init.lua;" .. package.path
    require("plugin.demos").setup()
end

-- Models are not on the test screen, so count the ones on the map.
local function watch_models()
    local live = {}
    local add = ttymap.map.add_model
    -- The test wraps ttymap's own add_model.
    ---@diagnostic disable-next-line: duplicate-set-field
    ttymap.map.add_model = function(spec)
        local h, m = add(spec), {}
        function m.set(_, pose) return h:set(pose) end
        function m.remove()
            live[m] = nil
            return h:remove()
        end
        live[m] = true
        return m
    end
    return function()
        local n = 0
        for _ in pairs(live) do
            n = n + 1
        end
        return n
    end
end

-- How far the camera stands from Haneda's runway 34L, in km.
local function km_from_haneda()
    local cam = ttymap.map.camera()
    local dx = (cam.lon - 139.7856) * 111.32 * math.cos(math.rad(35.5366))
    local dy = (cam.lat - 35.5366) * 111.32
    return math.sqrt(dx * dx + dy * dy)
end

local function play() t.keys(":", "Demos", "Enter", "Haneda", "Enter") end

describe("demos", function()
    it("lists the Haneda approach", function()
        setup()
        t.keys(":", "Demos", "Enter")
        assert(t.screen():find("Haneda approach", 1, true), "no Haneda approach in Demos")
    end)

    it("plays the Haneda approach over Tokyo Bay", function()
        setup()
        local models = watch_models()
        play()
        assert(t.screen():find("Demo: Haneda approach (Esc stops)", 1, true), "no notice that it plays")
        t.step(60, 0.5) -- 30 s, on the base leg
        local cam = ttymap.map.camera()
        assert(cam.mode == "3d" and cam.driver == "follow", "the scene does not hold the camera")
        assert(km_from_haneda() < 25, ("the camera is %.0f km from Haneda"):format(km_from_haneda()))
        assert(t.screen():find("Haneda 34L  alt  766 m  hdg 060", 1, true), "no altitude line for the base leg")
        assert(models() == 1, "no airliner on the map")
    end)

    it("Esc stops it and hands the camera back", function()
        setup()
        local models = watch_models()
        play()
        t.step(60, 0.5)
        t.keys("Esc")
        assert(t.screen():find("Demo: Haneda approach ended", 1, true), "no notice that it ended")
        local cam = ttymap.map.camera()
        assert(cam.driver == "user" and cam.alt == false, "the camera was not handed back")
        assert(models() == 0, "the airliner stayed on the map")
        t.step(2)
        assert(not t.screen():find("Haneda 34L", 1, true), "the altitude line stayed")
    end)

    it("lands on the runway and ends by itself", function()
        setup()
        local models = watch_models()
        play()
        t.step(470, 0.5) -- 235 s, rolling out
        assert(km_from_haneda() < 1, ("the camera is %.1f km from the runway"):format(km_from_haneda()))
        assert(t.screen():find("Haneda 34L  alt    6 m  hdg 330", 1, true), "not on the runway")
        t.step(20, 0.5)
        assert(t.screen():find("Demo: Haneda approach ended", 1, true), "it did not end")
        assert(models() == 0, "the airliner stayed on the map")
    end)
end)
