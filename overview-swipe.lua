-- Pass "up" to open Exposé or "down" to activate the selected window.
local distance = 300
local commit_ratio = 0.1
local flick_speed = 400 -- pixels per second
local flick_max_age = 80 -- milliseconds since the last update
return function(direction)
  assert(direction == "up" or direction == "down", "Expected an up or down gesture")
  local sign = direction == "up" and -1 or 1
  local kind = direction == "up" and "opening" or "closing"
  local travel, last_time, speed

  local function send(message)
    hl.dispatch(hl.dsp.event("expose.window-overview:" .. kind .. "-swipe:" .. message))
  end

  return {
    start = function(event)
      travel = 0
      last_time = event.time_ms
      speed = 0
      send("start")
    end,
    update = function(event)
      local delta = sign * event.delta.y
      local elapsed = event.time_ms - last_time
      if elapsed > 0 then
        speed = delta * 1000 / elapsed
      end
      last_time = event.time_ms
      travel = math.max(0, math.min(distance, travel + delta))
      send(math.floor(1000 * travel / distance))
    end,
    finish = function(event)
      local flicked = travel > 0 and speed >= flick_speed and event.time_ms - last_time <= flick_max_age
      send(not event.cancelled and (travel >= distance * commit_ratio or flicked) and "commit" or "cancel")
    end,
  }
end
