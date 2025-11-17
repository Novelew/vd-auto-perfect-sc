-- Cache everything upfront
local plr = game:GetService("Players").LocalPlayer
local PlayerGui = plr:WaitForChild("PlayerGui")

-- Parse offsets once
local json = game:HttpGet("https://offsets.ntgetwritewatch.workers.dev/offsets.json")
local FrameRotation = tonumber(json:match('"FrameRotation"%s*:%s*"([^"]-)"'))

-- Pre-calculate constants
local LOWER_SUCCESS = 104
local UPPER_SUCCESS = 114
local UPPER_NEUTRAL = 159
local FULL_CIRCLE = 360

-- Inline normalization for maximum speed
local function norm(angle)
    angle = angle % FULL_CIRCLE
    return angle < 0 and angle + FULL_CIRCLE or angle
end

-- Cache memory read function
local mem_read = memory_read

-- Main loop with minimal overhead
local lastPrompt = nil
while true do
    local prompt = PlayerGui:FindFirstChild("SkillCheckPromptGui")
    
    if prompt then
        local check = prompt.Check
        local rot = norm(mem_read("float", check.Line.Address + FrameRotation))
        local goal = norm(mem_read("float", check.Goal.Address + FrameRotation))
        
        -- Inline range calculations
        local lower = (LOWER_SUCCESS + goal) % FULL_CIRCLE
        local upper = (UPPER_SUCCESS + goal) % FULL_CIRCLE
        
        if rot >= lower and rot <= upper then
            keypress(32)
        end
        
        lastPrompt = prompt
        task.wait(0.05)
    else
        -- No prompt active, check less frequently
        if lastPrompt then
            lastPrompt = nil
        end
        task.wait(0.1)
    end
end
