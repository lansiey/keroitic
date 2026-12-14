local UI_URL = "https://github.com/biggaboy212/Maclib/releases/latest/download/maclib.txt"
local LOADER_URL = "https://flowauth.net/v1/loaders/Keroitic.lua"
local REWARD_URL = "https://flowauth.net/reward/13352"
local KEY_FILE = "Keroitic-FlowAuth-Key.txt"

local function readSavedKey(): string?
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

local function saveKey(key: string): boolean
    if type(writefile) ~= "function" then
        return false
    end
    return pcall(function()
        writefile(KEY_FILE, key)
    end)
end

local function downloadChunk(url: string, name: string): (((...any) -> ...any)?, string?)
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

local uiChunk = downloadChunk(UI_URL, "=KeroiticKeyUI")
if not uiChunk then
    error("Keroitic: could not download or compile Maclib. Please try again.", 0)
end
local uiOK, MacLib = pcall(uiChunk)
if not uiOK or type(MacLib) ~= "table" then
    error("Keroitic: Maclib could not start.", 0)
end

local Window = MacLib:Window({
    Title = "Keroitic",
    Subtitle = "FlowAuth | Redeem your key",
    Size = UDim2.fromOffset(620, 400),
    DragStyle = 2,
    DisabledWindowControls = {},
    ShowUserInfo = false,
    Keybind = Enum.KeyCode.RightControl,
    AcrylicBlur = false,
})
local Tab = Window:TabGroup():Tab({ Name = "Redeem Key" })
local Section = Tab:Section({ Side = "Left" })
Section:Paragraph({
    Header = "Keroitic Access",
    Body = "Enter your key, then Redeem & Load. Successful keys are saved locally and tried once on the next run. Get Key copies the reward link.",
})

local busy = false
local loaded = false
local closed = false
local enteredKey = ""
local KeyInput = Section:Input({
    Name = "FlowAuth Key",
    Placeholder = "Paste your Keroitic key",
    AcceptedCharacters = "All",
    Callback = function(value)
        enteredKey = value
    end,
    onChanged = function(value)
        enteredKey = value
    end,
})
KeyInput.IgnoreConfig = true
local Status = Section:Label({ Text = "Ready. Enter your key to continue." })

local function status(message)
    if not closed then
        Status:UpdateName(message)
    end
end

local function fail(message)
    busy = false
    if closed then
        return
    end
    Window:SetState(true)
    status(message)
    Window:Notify({
        Title = "Keroitic",
        Description = message,
        Lifetime = 7,
    })
end

local LoadButton
local function redeemKey(value: string)
    if busy or loaded or closed then
        return
    end
    local key = value:match("^%s*(.-)%s*$")
    if not key or key == "" then
        status("Paste your Keroitic customer key first.")
        return
    end

    busy = true
    LoadButton:UpdateName("Loading...")
    status("Downloading Keroitic's official loader...")
    -- A separate task keeps the button callback responsive while HTTP yields.
    task.spawn(function()
        local chunk, reason = downloadChunk(LOADER_URL, "=KeroiticFlowAuth")
        if closed then
            key = nil
            return
        end
        if not chunk then
            key = nil
            fail(reason == "compile"
                and "The FlowAuth loader could not compile. Check executor support."
                or "Could not reach FlowAuth. Check your connection and try again.")
            LoadButton:UpdateName("Redeem & Load")
            return
        end

        -- Pass the key as the official loader's argument. Do not use admin APIs
        -- or a local key comparison: FlowAuth performs runtime authorization.
        status("FlowAuth is checking access and starting Keroitic...")
        enteredKey = ""
        KeyInput:UpdateText("")
        Window:SetState(false)
        local ok, result = pcall(chunk, key)
        if closed then
            key = nil
            return
        end
        if not ok or result == false then
            key = nil
            -- Never print the raw server/runtime error; it may contain a key.
            fail("Keroitic could not start. Check your key, expiry, device access, or executor support before retrying.")
            LoadButton:UpdateName("Redeem & Load")
            return
        end
        local saved = saveKey(key)
        key = nil
        if not saved then
            Window:Notify({
                Title = "Keroitic",
                Description = "Script loaded, but this executor could not save your key. Enter it again next time.",
                Lifetime = 7,
            })
        end
        loaded = true
        busy = false
        Window:Unload()
    end)
end

LoadButton = Section:Button({
    Name = "Redeem & Load",
    Callback = function()
        redeemKey(tostring(KeyInput:GetInput() or enteredKey))
    end,
})
local KeySection = Tab:Section({ Side = "Right" })
KeySection:Button({
    Name = "Get Key",
    Callback = function()
        if closed then
            return
        end
        local copied = false
        if type(setclipboard) == "function" then
            copied = pcall(setclipboard, REWARD_URL)
        end
        if copied then
            Window:Notify({
                Title = "Get Key",
                Description = "Reward link copied. Paste it into your browser to get a key.",
                Lifetime = 7,
            })
        else
            Window:Dialog({
                Title = "Get Key",
                Description = "Open this link in your browser:\n" .. REWARD_URL,
                Buttons = {{ Name = "OK" }},
            })
        end
    end,
})
Section:SubLabel({ Text = "Right Ctrl: show/hide. Keys are saved in your executor workspace." })
Window.onUnloaded(function()
    closed = true
    enteredKey = ""
end)
Tab:Select()

-- One automatic attempt per loader run. Errors return to manual entry;
-- there is no automatic retry loop and a failed attempt never overwrites a key.
local savedKey = readSavedKey()
if savedKey then
    redeemKey(savedKey)
    savedKey = nil
end


