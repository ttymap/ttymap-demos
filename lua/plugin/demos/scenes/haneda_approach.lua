-- demos.scenes.haneda_approach — an airliner's approach into Haneda
-- RWY 34L: a base leg, a 3°/s left turn onto a 12 km final, a 3° glide
-- slope at 75 m/s, and the roll-out on the runway. The camera cuts
-- between a few places along the way.

local geo = require("ttymap.geo")

local RWY = { lon = 139.7856418, lat = 35.5366291, course = 330.2, elev = 6 }
local SPEED, FINAL, GLIDE = 75, 12000, 3
local TURN_RATE, BASE_T, ROLL_T = 3, 40, 12
local TURN_T = 90 / TURN_RATE
local FINAL_T = FINAL / SPEED
local BANK, BANK_T = 25, 2
local LEVEL = 760
local TOUCHDOWN = BASE_T + TURN_T + FINAL_T
-- Wingtip to wingtip of the airliner, metres.
local SPAN = 34

local function move(lon, lat, bearing, metres)
    local p = geo.destination({ lon = lon, lat = lat }, bearing, metres)
    return p.lon, p.lat
end

-- The aircraft `t` seconds in: lon, lat, alt (metres above the sea),
-- heading, pitch, roll.
local function pose(t)
    local f_lon, f_lat = move(RWY.lon, RWY.lat, RWY.course + 180, FINAL)
    local radius = SPEED / math.rad(TURN_RATE)
    local p = { pitch = -GLIDE, roll = 0 }
    local to_go
    if t >= TOUCHDOWN then
        local s = t - TOUCHDOWN
        -- Slowing evenly to a stop on the runway.
        local d = SPEED * s - SPEED / (2 * ROLL_T) * s * s
        p.lon, p.lat = move(RWY.lon, RWY.lat, RWY.course, d)
        p.heading, p.alt, p.pitch = RWY.course, RWY.elev, 0
        return p
    elseif t >= BASE_T + TURN_T then
        local s = (t - BASE_T - TURN_T) * SPEED
        p.lon, p.lat = move(f_lon, f_lat, RWY.course, s)
        p.heading, to_go = RWY.course, FINAL - s
    else
        -- The turn's center lies left of where the final starts.
        local c_lon, c_lat = move(f_lon, f_lat, RWY.course - 90, radius)
        if t >= BASE_T then
            local a = (t - BASE_T) * TURN_RATE
            p.lon, p.lat = move(c_lon, c_lat, RWY.course + 180 - a, radius)
            p.heading = RWY.course + 90 - a
            -- It rolls into the turn and out of it over BANK_T seconds.
            p.roll = -BANK * math.min(1, (t - BASE_T) / BANK_T, (BASE_T + TURN_T - t) / BANK_T)
        else
            local b_lon, b_lat = move(c_lon, c_lat, RWY.course + 180, radius)
            p.lon, p.lat = move(b_lon, b_lat, RWY.course - 90, (BASE_T - t) * SPEED)
            p.heading = RWY.course + 90
        end
        to_go = FINAL + (BASE_T + TURN_T - t) * SPEED
    end
    p.heading = p.heading % 360
    local above = to_go * math.tan(math.rad(GLIDE))
    p.alt = RWY.elev + math.min(above, LEVEL)
    if above > LEVEL then p.pitch = 0 end
    return p
end

-- A camera `back` m behind the aircraft, `right` m to its right and `up`
-- m above it, facing a point `ahead` m in front of it.
local function chase(p, back, right, up, ahead)
    local lon, lat = move(p.lon, p.lat, p.heading + 180, back)
    lon, lat = move(lon, lat, p.heading + 90, right)
    local a_lon, a_lat = move(p.lon, p.lat, p.heading, ahead)
    return {
        lon = lon,
        lat = lat,
        alt = p.alt + up,
        sea = true,
        eye = true,
        look_at = { lon = a_lon, lat = a_lat, alt = p.alt + 4 },
    }
end

-- Beside the runway, past where the aircraft touches down.
local SPOT = {}
SPOT.lon, SPOT.lat = move(RWY.lon, RWY.lat, RWY.course, 350)
SPOT.lon, SPOT.lat = move(SPOT.lon, SPOT.lat, RWY.course + 90, 110)
SPOT.alt = RWY.elev + 5

-- The camera's places, each until its second: `{ until, fn(p) -> camera }`.
local SHOTS = {
    -- Off its right quarter on the base leg.
    {
        30,
        function(p)
            local cam = chase(p, 110, 90, 25, 0)
            cam.fov = 50
            return cam
        end,
    },
    -- Behind it through the turn, banking with it.
    {
        BASE_T + TURN_T + 10,
        function(p)
            local cam = chase(p, 116, 0, 31, 40)
            cam.fov, cam.roll = 45, p.roll * 0.6
            return cam
        end,
    },
    -- Over its tail down the final, the runway ahead.
    {
        TOUCHDOWN - 75,
        function(p)
            local cam = chase(p, 80, 0, 20, 100)
            cam.fov = 60
            return cam
        end,
    },
    -- Behind it on short final.
    {
        TOUCHDOWN - 18,
        function(p)
            local cam = chase(p, 116, 0, 31, 40)
            cam.fov = 45
            return cam
        end,
    },
    -- From beside the runway, a long lens that widens as it comes: it
    -- touches down, passes and rolls out.
    {
        math.huge,
        function(p)
            local d = geo.distance(SPOT, p)
            local fov = math.deg(2 * math.atan(SPAN * 5 / (2 * d)))
            return {
                lon = SPOT.lon,
                lat = SPOT.lat,
                alt = SPOT.alt,
                sea = true,
                eye = true,
                look_at = { lon = p.lon, lat = p.lat, alt = p.alt + 4 },
                fov = math.max(15, math.min(60, fov)),
                roll = 0,
            }
        end,
    },
}

local M = { name = "Haneda approach", duration = TOUCHDOWN + ROLL_T }

function M.start()
    local airliner = require("plugin.tps.aircraft.airliner")
    local model = pose(0)
    model.segments, model.faces, model.face_colors = airliner.shape, airliner.faces, airliner.face_colors
    model.color, model.sea = airliner.color, true
    return { model = ttymap.map.add_model(model) }
end

function M.step(s, t, frame)
    local p = pose(t)
    s.model:set(p)
    frame:text_anchored(
        "bottom-left",
        1,
        string.format("Haneda 34L  alt %4.0f m  hdg %03.0f", p.alt, p.heading),
        "accent"
    )
    for _, shot in ipairs(SHOTS) do
        if t < shot[1] then return shot[2](p) end
    end
end

function M.stop(s) s.model:remove() end

return M
