local CONFIG = {
    SUCCESS_LOWER_OFFSET = 104,
    SUCCESS_UPPER_OFFSET = 114,
    NEUTRAL_UPPER_OFFSET = 159,
    LOOP_DELAY = 0,
    DEBUG_MODE = false,
    KEYPRESS_DEBOUNCE = 0.2,
    SPACEBAR_KEY = 32,
}
local STATE = {
    running = true,
    lastKeyPress = 0,
    offsetsLoaded = false,
    frameRotationOffset = nil,
}
local function fetchOffsets()
    print("[Skill Check] Fetching memory offsets...")
    local success, result = pcall(function()
        local response = game:HttpGet("https://offsets.ntgetwritewatch.workers.dev/offsets.json")
        local offsets = {}
        for key, value in response:gmatch('"([^"]-)"%s*:%s*"([^"]-)"') do
            offsets[key] = value
        end
        return offsets
    end)
    if success and result then
        print("[Skill Check] Offsets loaded successfully")
        return result
    else
        warn("[Skill Check] Failed to fetch offsets:", result)
        return nil
    end
end
local function hexToNumber(hex)
    return tonumber(hex, 16)
end
local function normalizeAngle(angle)
    angle = angle % 360
    if angle < 0 then
        angle = angle + 360
    end
    return angle
end
local function getAngleDifference(angle1, angle2)
    angle1 = normalizeAngle(angle1)
    angle2 = normalizeAngle(angle2)
    local diff = math.abs(angle1 - angle2)
    if diff > 180 then
        diff = 360 - diff
    end
    return diff
end
local function isRotationInRange(rotation, lower, upper)
    rotation = normalizeAngle(rotation)
    lower = normalizeAngle(lower)
    upper = normalizeAngle(upper)
    if lower > upper then
        return rotation >= lower or rotation <= upper
    else
        return rotation >= lower and rotation <= upper
    end
end
local function getCurrentTime()
    local success, time = pcall(function() return os.clock() end)
    if success then return time end
    success, time = pcall(function() return os.time() end)
    if success then return time end
    return nil
end
local function pressKeyDebounced(keyCode)
    local currentTime = getCurrentTime()
    if not currentTime then
        keypress(keyCode)
        keyrelease(keyCode)
        return true
    end
    if currentTime - STATE.lastKeyPress >= CONFIG.KEYPRESS_DEBOUNCE then
        keypress(keyCode)
        keyrelease(keyCode)
        STATE.lastKeyPress = currentTime
        return true
    end
    return false
end
local function initialize()
    print("[Skill Check] Initializing auto skill check...")
    local offsets = fetchOffsets()
    if not offsets or not offsets["FrameRotation"] then
        warn("[Skill Check] Failed to get FrameRotation offset, aborting...")
        return false
    end
    STATE.frameRotationOffset = hexToNumber(offsets["FrameRotation"])
    if not STATE.frameRotationOffset then
        warn("[Skill Check] Failed to parse FrameRotation offset")
        return false
    end
    STATE.offsetsLoaded = true
    print("[Skill Check] Initialization complete")
    print("[Skill Check] FrameRotation offset:", string.format("0x%X", STATE.frameRotationOffset))
    return true
end
local function processSkillCheck(checkPrompt)
    if not checkPrompt or not checkPrompt.Check then
        return
    end
    local check = checkPrompt.Check
    if not check.Line or not check.Goal then
        return
    end
    local lineAddress = check.Line.Address
    local goalAddress = check.Goal.Address
    
    if not lineAddress or not goalAddress then
        return
    end
    local success, rotation = pcall(memory_read, "float", lineAddress + STATE.frameRotationOffset)
    if not success then
        if CONFIG.DEBUG_MODE then
            warn("[Skill Check] Failed to read line rotation")
        end
        return
    end
    local success2, goalRotation = pcall(memory_read, "float", goalAddress + STATE.frameRotationOffset)
    if not success2 then
        if CONFIG.DEBUG_MODE then
            warn("[Skill Check] Failed to read goal rotation")
        end
        return
    end
    rotation = normalizeAngle(rotation)
    goalRotation = normalizeAngle(goalRotation)
    local successLower = normalizeAngle(goalRotation + CONFIG.SUCCESS_LOWER_OFFSET)
    local successUpper = normalizeAngle(goalRotation + CONFIG.SUCCESS_UPPER_OFFSET)
    local neutralUpper = normalizeAngle(goalRotation + CONFIG.NEUTRAL_UPPER_OFFSET)
    if isRotationInRange(rotation, successLower, successUpper) then
        if pressKeyDebounced(CONFIG.SPACEBAR_KEY) then
            print(string.format("[Skill Check] SUCCESS! Rotation: %.1f° | Goal: %.1f°", rotation, goalRotation))
        end
    elseif isRotationInRange(rotation, successUpper, neutralUpper) then
        if CONFIG.DEBUG_MODE then
            print(string.format("[Skill Check] Neutral zone - Rotation: %.1f° | Goal: %.1f°", rotation, goalRotation))
        end
    end
end
local function mainLoop()
    local player = game:GetService("Players").LocalPlayer
    if not player then
        warn("[Skill Check] LocalPlayer not found")
        return
    end
    local playerGui = player:FindFirstChild("PlayerGui")
    if not playerGui then
        warn("[Skill Check] PlayerGui not found")
        return
    end
    print("[Skill Check] Starting main loop...")
    print("[Skill Check] Waiting for skill checks...")
    while STATE.running do
        local checkPrompt = playerGui:FindFirstChild("SkillCheckPromptGui")
        if checkPrompt then
            local success, err = pcall(processSkillCheck, checkPrompt)
            if not success and CONFIG.DEBUG_MODE then
                warn("[Skill Check] Error processing skill check:", err)
            end
        end
        if CONFIG.LOOP_DELAY > 0 then
            task.wait(CONFIG.LOOP_DELAY)
        else
            task.wait()
        end
    end
end
local function main()
    print("=================================")
    print("VD Auto Perfect Skill Check")
    print("=================================")
    if not initialize() then
        warn("[Skill Check] Initialization failed, script will not run")
        return
    end
    local success, err = pcall(mainLoop)
    if not success then
        warn("[Skill Check] Error in main loop:", err)
    end
end
main()