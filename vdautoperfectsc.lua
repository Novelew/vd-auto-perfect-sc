local plr = game:GetService("Players").LocalPlayer
local PlayerGui = plr:WaitForChild("PlayerGui")
local json = game:HttpGet("https://offsets.ntgetwritewatch.workers.dev/offsets.json")
local FrameRotation = tonumber(json:match('"FrameRotation"%s*:%s*"([^"]-)"'))
local LOWER_SUCCESS = 104
local UPPER_SUCCESS = 114
local UPPER_NEUTRAL = 159
local FULL_CIRCLE = 360
local function norm(angle)
    angle = angle % FULL_CIRCLE
    return angle < 0 and angle + FULL_CIRCLE or angle
end
local mem_read = memory_read
while true do
    local prompt = PlayerGui:FindFirstChild("SkillCheckPromptGui")
    if prompt then
        local check = prompt.Check
        local rot = norm(mem_read("float", check.Line.Address + FrameRotation))
        local goal = norm(mem_read("float", check.Goal.Address + FrameRotation))
        local lower = (LOWER_SUCCESS + goal) % FULL_CIRCLE
        local upper = (UPPER_SUCCESS + goal) % FULL_CIRCLE
        local neutral = (UPPER_NEUTRAL + goal) % FULL_CIRCLE
        if rot >= lower and rot <= upper then
            keypress(32)
        end
    end
    task.wait()
end
