-- Pass "up" to open Exposé or "down" to activate the selected window.
local distance = 300
local commit_ratio = 0.1
local flick_speed = 400 -- pixels per second
local flick_max_age = 80 -- milliseconds since the last update
return function(direction)
  assert(direction == "up" or direction == "down", "Expected an up or down gesture")
  local sign = direction == "up" and -1 or 1
  local kind = direction == "up" and "opening" or "closing"
  local travel, last_time, speed, instant_speed

  local function send(message)
    hl.dispatch(hl.dsp.event("expose.window-overview:" .. kind .. "-swipe:" .. message))
  end

  local function velocity_field(value)
    local progress_per_second = value / distance
    return math.floor(1000 * math.max(-6, math.min(6, progress_per_second)))
  end

  return {
    start = function(event)
      travel = 0
      last_time = event.time_ms
      speed = 0
      instant_speed = 0
      send("start")
    end,
    update = function(event)
      local delta = sign * event.delta.y
      local elapsed = event.time_ms - last_time
      if elapsed > 0 then
        instant_speed = delta * 1000 / elapsed
        speed = speed + (instant_speed - speed) * (1 - math.exp(-elapsed / 45))
      end
      last_time = event.time_ms
      travel = math.max(0, math.min(distance, travel + delta))
      send(math.floor(1000 * travel / distance) .. ":" .. velocity_field(speed))
    end,
    finish = function(event)
      local recent = event.time_ms - last_time <= flick_max_age
      local flicked = travel > 0 and recent and instant_speed >= flick_speed
      local outcome = "cancel"
      local release_speed = recent and not event.cancelled and speed or 0
      if not event.cancelled then
        if flicked then
          outcome = "flick"
          -- A short flick can finish before the velocity filter catches up.
          release_speed = math.max(speed, instant_speed)
        elseif travel >= distance * commit_ratio then
          outcome = "commit"
        end
      end
      send(outcome .. ":" .. velocity_field(release_speed))
    end,
  }
end
