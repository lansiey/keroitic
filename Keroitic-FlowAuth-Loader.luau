-- Kero Hub | FlowAuth Loader (KeroXavSound intro + racing key UI)
-- Executes the official FlowAuth loader only after key verification succeeds.

local LOADER_URL = "https://flowauth.net/v1/loaders/Keroitics.lua"
local ASSET_BASE_URL = "https://raw.githubusercontent.com/lansiey/keroitic/main/assets/kero-intro/"
local ASSET_DIR = "KeroIntro"
local KEY_FILE = "Kromede-FlowAuth-Key.txt"
local GUI_NAME = "KeroFlowAuthLoader"

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")

local localPlayer = Players.LocalPlayer
while not localPlayer do
    task.wait(0.05)
    localPlayer = Players.LocalPlayer
end

local root = localPlayer:WaitForChild("PlayerGui", 10)
assert(root, "Kero Hub: PlayerGui unavailable")

local existing = root:FindFirstChild(GUI_NAME)
if existing then existing:Destroy() end

local oldPreview = root:FindFirstChild("KeroAODPreview")
if oldPreview then oldPreview:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = GUI_NAME
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 999999
gui.Parent = root

local getAsset = getcustomasset or getsynasset

local function ensureDir()
    if type(isfolder) == "function" and type(makefolder) == "function" then
        local ok, exists = pcall(isfolder, ASSET_DIR)
        if not ok or not exists then
            pcall(makefolder, ASSET_DIR)
        end
    elseif type(makefolder) == "function" then
        pcall(makefolder, ASSET_DIR)
    end
end

local function ensureAsset(fileName)
    if type(isfile) == "function" then
        local okRoot, inRoot = pcall(isfile, fileName)
        if okRoot and inRoot then
            return fileName
        end
        local subPath = ASSET_DIR .. "/" .. fileName
        local okSub, inSub = pcall(isfile, subPath)
        if okSub and inSub then
            return subPath
        end
    end

    assert(type(writefile) == "function", "Executor missing writefile for intro assets")
    ensureDir()
    local targetPath = ASSET_DIR .. "/" .. fileName
    local ok, data = pcall(function()
        return game:HttpGet(ASSET_BASE_URL .. fileName)
    end)
    assert(ok and type(data) == "string" and #data > 0, "Failed to download " .. fileName)
    writefile(targetPath, data)
    return targetPath
end

local function prefetchAssets(fileNames, concurrency)
    local results = {}
    local errors = {}
    local index = 0
    local completed = 0
    local total = #fileNames
    local workers = math.min(concurrency or 5, total)

    for _ = 1, workers do
        task.spawn(function()
            while true do
                index += 1
                local i = index
                if i > total or not gui.Parent then
                    break
                end
                local name = fileNames[i]
                local ok, path = pcall(ensureAsset, name)
                if ok then
                    results[i] = path
                else
                    errors[i] = path
                end
                completed += 1
            end
        end)
    end

    local deadline = os.clock() + 30
    while completed < total and gui.Parent and os.clock() < deadline do
        task.wait(0.05)
    end
    return results, errors
end

local function readSavedKey()
    if type(readfile) ~= "function" then
        return nil
    end
    local ok, value = pcall(readfile, KEY_FILE)
    if ok and type(value) == "string" then
        local key = value:match("^%s*(.-)%s*$")
        if key and key ~= "" then
            return key
        end
    end
    return nil
end

local function saveKey(key)
    if type(writefile) ~= "function" then
        return false
    end
    return pcall(function()
        writefile(KEY_FILE, key)
    end)
end

local function downloadChunk(url, name)
    local downloaded, source = pcall(function()
        return game:HttpGet(url)
    end)
    if not downloaded or type(source) ~= "string" or source == "" then
        return nil, "download"
    end
    local compiled, chunk = pcall(function()
        return loadstring(source, name)
    end)
    if not compiled or type(chunk) ~= "function" then
        return nil, "compile"
    end
    return chunk, nil
end

local function playIntro()
    assert(getAsset, "getcustomasset unavailable")

    -- Download banner in the background while intro sheets prepare
    task.spawn(function()
        pcall(ensureAsset, "KeroRacingV1.png")
    end)

    local sheetNames = {}
    for i = 1, 20 do
        sheetNames[i] = "KeroXav1_" .. i .. ".jpg"
    end

    local audioPath
    local audioDone = false
    task.spawn(function()
        local ok, path = pcall(ensureAsset, "KeroXav4.ogg")
        if ok then audioPath = path end
        audioDone = true
    end)

    local sheetPaths, sheetErrors = prefetchAssets(sheetNames, 5)
    local audioDeadline = os.clock() + 1.5
    while not audioDone and gui.Parent and os.clock() < audioDeadline do
        task.wait(0.02)
    end
    if not gui.Parent then return "cancelled" end
    for i = 1, 20 do
        assert(sheetPaths[i], tostring(sheetErrors[i] or ("Missing sheet " .. i)))
    end

    local bg = Instance.new("TextButton")
    bg.AnchorPoint = Vector2.new(0.5, 0.5)
    bg.Position = UDim2.fromScale(0.5, 0.5)
    local function resize()
        local screen = gui.AbsoluteSize
        local unit = math.floor(math.min(28, screen.X * 0.78 / 16, screen.Y * 0.48 / 9))
        bg.Size = UDim2.fromOffset(unit * 16, unit * 9)
    end
    local sizing = gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    bg.Destroying:Connect(function() sizing:Disconnect() end)
    resize()

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 16)
    corner.Parent = bg
    bg.Text = ""
    bg.AutoButtonColor = false
    bg.BackgroundColor3 = Color3.new()
    bg.BackgroundTransparency = 1
    bg.Active = false
    bg.Interactable = false
    bg.Parent = gui

    local sound
    if audioPath then
        local audioOK, reason = pcall(function()
            sound = Instance.new("Sound")
            sound.Volume = 0.35
            sound.SoundId = getAsset(audioPath)
            sound.Parent = gui
        end)
        if not audioOK then
            warn("[Kero] audio error:", reason)
            sound = nil
        end
    end

    local images = {}
    for i = 1, 20 do
        local img = Instance.new("ImageLabel")
        img.BackgroundTransparency = 1
        img.AnchorPoint = Vector2.new(0.5, 0.5)
        img.Position = UDim2.fromScale(0.5, 0.5)
        img.Size = UDim2.fromScale(1, 1)
        img.ScaleType = Enum.ScaleType.Fit
        img.ImageRectSize = Vector2.new(512, 288)
        img.ImageTransparency = 0.999
        img.Image = getAsset(sheetPaths[i])
        corner:Clone().Parent = img
        img.Parent = bg
        images[i] = img
    end

    task.spawn(function()
        pcall(function() ContentProvider:PreloadAsync(images) end)
    end)

    local deadline = os.clock() + 6
    for i, img in ipairs(images) do
        while not img.IsLoaded do
            if not gui.Parent then return "cancelled" end
            assert(os.clock() < deadline, "Timeout loading sheet " .. i)
            task.wait()
        end
    end

    if not gui.Parent then return "cancelled" end
    bg.Interactable = true
    bg.Active = true

    local skip = false
    bg.Activated:Connect(function() skip = true end)

    local limit = os.clock() + 1
    while sound and not sound.IsLoaded and gui.Parent and not skip and os.clock() < limit do
        task.wait()
    end
    if not gui.Parent or skip then
        if sound then pcall(function() sound:Stop() end) end
        return "skipped"
    end

    if sound and sound.IsLoaded then
        sound:Play()
    else
        warn("[Kero] audio unavailable")
    end

    local render = RunService.RenderStepped
    local start = os.clock()
    local last, count = -1, 0
    while gui.Parent and not skip do
        local t = os.clock() - start
        if t >= 4 then
            if sound then
                pcall(function() sound:Stop() end)
            end
            return "loaded 20/20, displayed " .. count .. "/120"
        end
        local n = math.min(119, math.floor(t * 30))
        local idx = math.floor(n / 6) + 1
        if n ~= last then
            images[idx].ImageRectOffset = Vector2.new((n % 2) * 512, math.floor((n % 6) / 2) * 288)
            last, count = n, count + 1
        end
        local fade = math.clamp(math.max(1 - t / 0.14, (t - 3.82) / 0.18), 0, 1)
        bg.BackgroundTransparency = 1
        for i, img in ipairs(images) do
            img.ImageTransparency = i == idx and fade or 1
        end
        render:Wait()
    end

    if sound then pcall(function() sound:Stop() end) end
    return "skipped"
end

local function showKeyUI()
    local function make(kind, parent, props)
        local obj = Instance.new(kind)
        for k, v in pairs(props) do obj[k] = v end
        obj.Parent = parent
        return obj
    end

    local px, rgb = UDim2.fromOffset, Color3.fromRGB
    local gold = rgb(255, 232, 24)
    local ink = rgb(13, 15, 20)
    local white = rgb(252, 253, 255)
    local borderIdle = rgb(96, 100, 109)
    local errorRed = rgb(255, 86, 86)
    local okGreen = rgb(94, 234, 148)

    local holder = make("Frame", gui, {
        BackgroundTransparency = 1,
        Size = px(480, 314),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
    })
    local scale = make("UIScale", holder, { Scale = 1 })
    local function fit()
        scale.Scale = math.min(1, gui.AbsoluteSize.X / 524, gui.AbsoluteSize.Y / 360)
    end
    fit()
    local resizeConn = gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    holder.Destroying:Connect(function() resizeConn:Disconnect() end)

    local bannerImage = ""
    if getAsset then
        local okBanner, bannerPath = pcall(ensureAsset, "KeroRacingV1.png")
        if okBanner and bannerPath then
            local okId, assetId = pcall(getAsset, bannerPath)
            if okId and assetId then
                bannerImage = assetId
            end
        end
    end

    local art = make("ImageLabel", holder, {
        BackgroundTransparency = 1,
        Size = px(480, 230),
        Image = bannerImage,
        ScaleType = Enum.ScaleType.Fit,
    })

    local bar = make("Frame", holder, {
        Position = px(29, 231),
        Size = px(422, 58),
        BackgroundColor3 = ink,
        BorderSizePixel = 0,
    })
    local function round(obj, n)
        make("UICorner", obj, { CornerRadius = UDim.new(0, n) })
    end
    round(bar, 12)
    local edge = make("UIStroke", bar, { Color = borderIdle, Thickness = 1.4 })

    for i = 0, 2 do
        make("Frame", bar, {
            Position = px(17 + i * 6, 20),
            Size = px(3, 18),
            Rotation = 19,
            BackgroundColor3 = gold,
            BorderSizePixel = 0,
        })
    end

    local input = make("TextBox", bar, {
        Position = px(46, 0),
        Size = px(248, 58),
        BackgroundTransparency = 1,
        Text = "",
        ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left,
        Font = Enum.Font.GothamMedium,
        TextSize = 16,
        TextColor3 = white,
        PlaceholderText = "Enter your key",
        PlaceholderColor3 = rgb(170, 175, 187),
        ClipsDescendants = true,
    })

    local function button(parent, pos, size, label, color, bgColor)
        local b = make("TextButton", parent, {
            Position = pos,
            Size = size,
            Text = label,
            Font = Enum.Font.GothamBlack,
            TextSize = 15,
            TextColor3 = color,
            BackgroundColor3 = bgColor,
            BorderSizePixel = 0,
            AutoButtonColor = true,
        })
        round(b, 8)
        return b
    end

    local go = button(bar, px(304, 7), px(111, 44), "VERIFY  »", ink, gold)
    local close = button(holder, px(451, -8), px(32, 32), "×", white, ink)
    close.TextSize = 23
    close.UICorner.CornerRadius = UDim.new(1, 0)

    local status = make("TextLabel", holder, {
        Position = px(30, 296),
        Size = px(420, 20),
        BackgroundTransparency = 1,
        Text = "KERO HUB   /   FLOWAUTH",
        TextColor3 = white,
        TextStrokeTransparency = 0.15,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
    })

    local busy = false
    local closed = false
    local loaded = false

    local function setStatus(text, color, strokeColor)
        if closed or not gui.Parent then return end
        status.Text = text
        status.TextColor3 = color or white
        if strokeColor then
            edge.Color = strokeColor
        end
    end

    local function unlock(buttonText)
        busy = false
        if closed or not gui.Parent then return end
        go.Text = buttonText or "VERIFY  »"
        go.Active = true
        go.AutoButtonColor = true
        input.TextEditable = true
    end

    local function submit(overrideKey, isSaved)
        if busy or closed or loaded or not gui.Parent then
            return
        end
        local raw = overrideKey ~= nil and tostring(overrideKey) or input.Text
        local key = raw:match("^%s*(.-)%s*$")
        if not key or key == "" then
            setStatus("Enter a key first", gold, gold)
            input:CaptureFocus()
            return
        end

        busy = true
        go.Text = "CHECKING"
        go.Active = false
        go.AutoButtonColor = false
        input.TextEditable = false
        setStatus(isSaved and "Checking saved key with FlowAuth..." or "Verifying key with FlowAuth...", gold, gold)

        local function formatAuthError(err)
            if err == false or err == nil then
                return isSaved and "Saved key is wrong or expired · Cannot be redeemed" or "Wrong key · Cannot be redeemed"
            end
            local msg = tostring(err):gsub("^.-:%d+:%s*", "")
            local lower = msg:lower()
            local code = msg:match("%[FlowAuthError:([%w_:-]+)%]")
            if code == "hwid_mismatch" or lower:find("hwid", 1, true) or lower:find("another device", 1, true) or lower:find("wrong device", 1, true) then
                return "Wrong HWID · Reset HWID on FlowAuth"
            elseif code == "device_limit" or code == "max_devices" or lower:find("device limit", 1, true) then
                return "Wrong HWID · Device limit reached"
            elseif code == "invalid_key" or lower:find("key is invalid", 1, true) or lower:find("invalid key", 1, true) then
                return isSaved and "Saved key is wrong or expired · Cannot be redeemed" or "Wrong key · Cannot be redeemed"
            elseif code == "premium_required" or lower:find("premium_required", 1, true) then
                return "Premium key required for this script"
            elseif code == "key_expired" or code == "expired" or lower:find("expired", 1, true) then
                return isSaved and "Saved key expired · Get a new key" or "Key expired · Get a new key"
            elseif code == "key_paused" or code == "paused" then
                return "Key is paused"
            elseif code == "key_blacklisted" or code == "blacklisted" or code == "key_revoked" or code == "revoked" then
                return "Key is revoked or blacklisted"
            elseif code == "unsupported_game" or code == "script_not_found" or code == "game_not_supported" or code == "no_script_for_game" then
                return "Unsupported game for Kero Hub"
            elseif code == "invalid_auth_proof" then
                return "Auth verification failed · Try again"
            elseif msg:find("FlowAuth runtime download failed", 1, true) then
                return "Could not reach FlowAuth · Check connection"
            elseif msg:find("FlowAuth runtime compilation failed", 1, true) then
                return "FlowAuth runtime failed to compile · Try again"
            end
            local clean = msg:gsub("^FlowAuth:%s*", ""):gsub("^%[FlowAuthError:[^%]]+%]%s*", ""):match("^[^\r\n]+") or msg
            if #clean > 72 then clean = clean:sub(1, 69) .. "..." end
            return clean ~= "" and clean or (isSaved and "Saved key check failed" or "Verification failed")
        end

        task.spawn(function()
            local chunk, reason = downloadChunk(LOADER_URL, "=KromedeFlowAuth")
            if closed or not gui.Parent then
                key = nil
                return
            end
            if not chunk then
                key = nil
                unlock("VERIFY  »")
                if reason == "compile" then
                    setStatus("FlowAuth loader failed to compile", errorRed, errorRed)
                else
                    setStatus("Could not reach FlowAuth · Check connection", errorRed, errorRed)
                end
                return
            end

            local genv = type(getgenv) == "function" and getgenv() or nil
            local prevGenv = genv and genv.script_key or nil
            local prevGlobal = _G.script_key
            if genv then pcall(function() genv.script_key = key end) end
            _G.script_key = key

            -- Pass the key to FlowAuth's official loader for server-side verification.
            local ok, result = pcall(chunk, key)
            if closed or not gui.Parent then
                key = nil
                return
            end

            if not ok or result == false then
                if genv then pcall(function() genv.script_key = prevGenv end) end
                _G.script_key = prevGlobal
                key = nil
                unlock("VERIFY  »")
                setStatus(formatAuthError(ok and false or result), errorRed, errorRed)
                return
            end

            local saved = saveKey(key)
            key = nil
            loaded = true
            busy = false
            input.Text = ""
            if saved then
                setStatus("Key verified · Launching Kero Hub...", okGreen, okGreen)
            else
                setStatus("Key verified · Launch OK (key not saved)", okGreen, okGreen)
            end
            task.wait(0.35)
            if gui.Parent then
                gui:Destroy()
            end
        end)
    end

    close.Activated:Connect(function()
        closed = true
        gui:Destroy()
    end)

    input.Focused:Connect(function()
        if not busy then
            edge.Color = gold
        end
    end)

    input.FocusLost:Connect(function(enterPressed)
        if not busy then
            edge.Color = borderIdle
            if enterPressed then
                submit()
            end
        end
    end)

    go.Activated:Connect(function()
        submit()
    end)

    if bannerImage ~= "" then
        local deadline = os.clock() + 5
        while gui.Parent and not art.IsLoaded and os.clock() < deadline do
            task.wait()
        end
    end

    -- One automatic attempt if a key was previously saved.
    local savedKey = readSavedKey()
    if savedKey and gui.Parent and not closed then
        submit(savedKey, true)
        savedKey = nil
    end
end

local ok, result = pcall(playIntro)
if not gui.Parent then return end
if not ok then
    warn("[Kero Xav]", result)
else
    print("[Kero Xav]", result)
end

gui:ClearAllChildren()
local ready, err = pcall(showKeyUI)
if not ready then
    gui:Destroy()
    warn("[Kero KeyUI]", err)
end
