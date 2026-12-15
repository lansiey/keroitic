-- This controller deliberately survives hub unload. No customer key is embedded in queued code.
local function startKeroAutoExecute(requested)
    local body=[==[
local requested=...
if not game:IsLoaded()then game.Loaded:Wait()end
local players=game:GetService("Players")
local player=players.LocalPlayer
while not player do task.wait(0.1);player=players.LocalPlayer end
local http=game:GetService("HttpService")
local prefFile="KeroHub/AutoExecute/"..player.UserId..".json"
local keyFile="Keroitic-FlowAuth-Key.txt"
local function preference()
    if type(readfile)~="function"then return nil end
    local ok,data=pcall(function()return http:JSONDecode(readfile(prefFile))end)
    if ok and type(data)=="table"and data.Version==1 and type(data.Enabled)=="boolean"then return data.Enabled end
end
local enabled=preference();if enabled==nil then enabled=requested==true end
local previous=shared.KeroHubAutoExecute
if previous and previous.Version==2 and previous.DataModel==game then
    previous:SetEnabled(enabled)
    if RUN_HUB and enabled then previous:LoadHub()end
    return previous
end
if previous and previous.Disconnect then previous:Disconnect()end
local control={Version=2,DataModel=game,Enabled=enabled,Queued=false,Loading=false,Connections={}}
shared.KeroHubAutoExecute=control
local function queueApi()
    return queue_on_teleport or queue_on_tp or queueontp or queueonteleport or(type(syn)=="table"and syn.queue_on_teleport)
end
function control:Arm()
    if not self.Enabled or self.Queued then return self.Queued end
    local queue=queueApi()
    if type(queue)~="function"then self.LastError="Executor has no teleport queue API";return false end
    local source="local RUN_HUB=true\nlocal BOOT_BODY="..string.format("%q",BOOT_BODY).."\n"..BOOT_BODY
    local ok=pcall(queue,source)
    if ok then self.Queued=true;self.LastError=nil else self.LastError="Could not queue the next teleport"end
    return ok
end
function control:SetEnabled(value)
    self.Enabled=value==true
    if type(writefile)=="function"then pcall(writefile,prefFile,http:JSONEncode({Version=1,Enabled=self.Enabled}))end
    if self.Enabled then self:Arm()end
end
function control:LoadHub()
    if not self.Enabled or self.Loading then return end
    local hub=shared.KeroHubActive
    if hub and hub.Alive and hub.Ready then return true end
    self.Loading=true
    local ok,key=pcall(function()return readfile(keyFile):match("^%s*(.-)%s*$")end)
    if not ok or not key or key==""then
        self.LastError="Saved FlowAuth key missing; run the keyed Auto Execute loader once"
        self.Loading=false;warn("KeroHub Auto Execute: "..self.LastError);return false
    end
    for attempt=1,3 do
        if not self.Enabled or preference()==false then break end
        local downloaded,source=pcall(function()return game:HttpGet("https://flowauth.net/v1/loaders/Keroitics.lua?t="..os.time())end)
        if downloaded and type(source)=="string"then
            local chunk=loadstring(source)
            if chunk then
                local loaded,result=pcall(chunk,key)
                if loaded and result~=false then
                    local deadline=os.clock()+15
                    repeat
                        hub=shared.KeroHubActive
                        if hub and hub.Alive and hub.Ready then self.Loading=false;self.LastError=nil;key=nil;return true end
                        task.wait(0.2)
                    until os.clock()>=deadline or not self.Enabled
                end
            end
        end
        task.wait(attempt)
    end
    key=nil;self.Loading=false;self.LastError="Hub did not reach Ready; next-hop bootstrap remains queued"
    warn("KeroHub Auto Execute: "..self.LastError);return false
end
function control:Disconnect()
    for _,connection in ipairs(self.Connections)do pcall(function()connection:Disconnect()end)end
    self.Connections={}
end
table.insert(control.Connections,player.OnTeleport:Connect(function()control:Arm()end))
table.insert(control.Connections,game:GetService("TeleportService").TeleportInitFailed:Connect(function(who)
    if who==player then control.Queued=false;control:Arm()end
end))
control:SetEnabled(enabled)
-- Re-arm before contacting FlowAuth, even if authentication or hub startup later fails.
if RUN_HUB and enabled then control:LoadHub()end
return control
]==]
    local source="local RUN_HUB=false\nlocal BOOT_BODY="..string.format("%q",body).."\n"..body
    return assert(loadstring(source,"=KeroHubAutoExecute"))(requested)
end

local key=...
assert(type(key)=="string"and key:match("%S"),"Pass your FlowAuth key to this loader")
assert(type(writefile)=="function"and type(readfile)=="function","Auto Execute requires executor file APIs")
writefile("Keroitic-FlowAuth-Key.txt",key)
key=nil
local controller=startKeroAutoExecute(true)
controller:SetEnabled(true)
return controller:LoadHub()
