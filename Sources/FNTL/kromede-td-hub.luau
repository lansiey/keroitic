-- Kromede TD Hub | Five Nights TD Legacy | KeroMacLib
-- After a teleport it reloads the script from Kromede/AutoExecute/FNTLegacy.luau, workspace file, or loader-provided hook.
local HUB_FILE="kromede-td-hub.luau"
local LIBRARY_URL="https://raw.githubusercontent.com/lansiey/keroitic/main/KeroMacLib.luau"

local function createAutoExecute(C)
    local A={Queued=false}
    local CACHE_FILE,BOOT_FILE="Kromede/AutoExecute/FNTLegacy.luau","Kromede/AutoExecute/boot_fntd.luau"
    local function getQueueFn()
        local env=(type(getgenv)=="function"and getgenv())or(type(getfenv)=="function"and getfenv())or{}
        local sy=env.syn or(type(syn)=="table"and syn);local fl=env.fluxus or(type(fluxus)=="table"and fluxus);local dl=env.delta or(type(delta)=="table"and delta)
        return queue_on_teleport or queue_on_tp or queueontp or queueonteleport
            or env.queue_on_teleport or env.queue_on_tp or env.queueontp or env.queueonteleport
            or(type(sy)=="table"and sy.queue_on_teleport)or(type(fl)=="table"and fl.queue_on_teleport)or(type(dl)=="table"and dl.queue_on_teleport)
    end
    local boot=[==[
if not game:IsLoaded()then game.Loaded:Wait()end
if shared.KromedeHubBooted then return end;shared.KromedeHubBooted=true
local players=game:GetService("Players");while not players.LocalPlayer do task.wait(0.1)end
local config="Kromede/FNTLegacy/"..players.LocalPlayer.UserId.."/config.json"
local ok,saved=pcall(function()return game:GetService("HttpService"):JSONDecode(readfile(config))end)
if not ok or type(saved)~="table"or saved.AutoExecute==true or saved.AutoJoin==true or saved.MarketSnipe==true then
    game:GetService("ReplicatedStorage"):WaitForChild("Remotes",30)
    task.wait(1.5)
    if shared.KromedeActive and shared.KromedeActive.Alive then return end
    local env=(type(getgenv)=="function"and getgenv())or{}
    local src
    if type(readfile)=="function"then
        for _,p in ipairs({(env.__KROMEDE_AUTOEXEC_FILE or ""),"Kromede/AutoExecute/FNTLegacy.luau","kromede-td-hub.luau"})do
            if type(p)=="string"and p~=""and(type(isfile)~="function"or isfile(p))then
                local okR,s=pcall(readfile,p);if okR and type(s)=="string"and#s>0 then src=s;break end
            end
        end
    end
    if not src and type(env.__KROMEDE_AUTOEXEC_SOURCE)=="string"and#env.__KROMEDE_AUTOEXEC_SOURCE>0 then src=env.__KROMEDE_AUTOEXEC_SOURCE end
    if not src and type(env.__KROMEDE_AUTOEXEC_URL)=="string"and env.__KROMEDE_AUTOEXEC_URL~=""then
        local okH,body=pcall(function()return game:HttpGet(env.__KROMEDE_AUTOEXEC_URL)end);if okH and type(body)=="string"and#body>0 then src=body end
    end
    if src then assert(loadstring(src,"=FNTLegacy"))();return end
end
shared.KromedeHubBooted=nil
]==]
    local function cacheScript()
        if not C.FS then return false end
        if type(makefolder)=="function"then pcall(makefolder,"Kromede");pcall(makefolder,"Kromede/AutoExecute")end
        local env=(type(getgenv)=="function"and getgenv())or{}
        if type(env.__KROMEDE_AUTOEXEC_SOURCE)=="string"and#env.__KROMEDE_AUTOEXEC_SOURCE>0 then
            pcall(writefile,CACHE_FILE,env.__KROMEDE_AUTOEXEC_SOURCE);return true
        end
        for _,p in ipairs({(env.__KROMEDE_AUTOEXEC_FILE or ""),HUB_FILE})do
            if type(p)=="string"and p~=""and isfile(p)then
                local okR,s=pcall(readfile,p);if okR and type(s)=="string"and#s>0 then pcall(writefile,CACHE_FILE,s);return true end
            end
        end
        return isfile(CACHE_FILE)or(type(env.__KROMEDE_AUTOEXEC_URL)=="string"and env.__KROMEDE_AUTOEXEC_URL~="")
    end
    function A:Arm(force)
        if(self.Queued and not force)or not(C.S.AutoExecute or C.S.AutoJoin or C.S.MarketSnipe)then return self.Queued end
        self.LastError=nil
        local queue=getQueueFn()
        if type(queue)~="function"then self.LastError="Executor has no teleport queue API"
        elseif not cacheScript()then self.LastError="No local/cached script found in "..CACHE_FILE
        else
            local payload=boot
            if C.FS and pcall(writefile,BOOT_FILE,boot)and isfile(BOOT_FILE)then
                payload='if not game:IsLoaded()then game.Loaded:Wait()end;local ok,s=pcall(readfile,"'..BOOT_FILE..'");if ok and type(s)=="string"and #s>0 then local f=loadstring(s,"=KromedeBoot");if f then pcall(f)end end'
            end
            local ok,err=pcall(queue,payload);self.Queued=ok;if not ok then self.LastError=tostring(err)end
        end
        if self.LastError then C.Error("Auto execute",self.LastError)end
        return self.Queued
    end
    C.Connect(C.P.OnTeleport,function(state)
        if state==Enum.TeleportState.Started then A:Arm(true)end
    end)
    return A
end

local function installMacros(C)
    local H,S=C.H,C.S
    local M={Name="Macros",Logical={},Pending=0,PlayStep=0};C.Macro=M;H.Macro=M
    S.Record=false -- Recording is runtime state; never resume it from a saved toggle value.
    local function recordToggle(enabled)
        setthreadidentity(8)
        S.Record=enabled
        local previous=C.Sync;C.Sync=true
        if C.UI.Record then C.UI.Record:UpdateState(enabled)end
        C.Sync=previous
    end
    
    function M.Valid(m)
        if type(m)~="table"or m.Version~=1 or m.Universe~=10787596341 or m.Game~="Five Nights TD Legacy"or type(m.Name)~="string"or #m.Name>100
            or type(m.Key)~="string"or #m.Key>250 or type(m.Actions)~="table"or #m.Actions>20000 or type(m.Loadout)~="table"then return false end
        local seen,count={},0
        for k,a in pairs(m.Actions)do
            count+=1
            if type(k)~="number"or k%1~=0 or k<1 or k>#m.Actions or type(a)~="table"or not C.Finite(a.Time)or a.Time<0 or not C.Finite(a.Wave)or a.Wave<0 or type(a.Unit)~="string"then return false end
            if a.Kind=="Place"then
                if seen[a.Unit]or not C.Config.Towers[a.Type]or type(a.Position)~="table"or #a.Position~=3 or not C.Finite(a.Rotation)
                    or not C.Finite(a.Slot)or a.Slot%1~=0 or a.Slot<1 or a.Slot>20 then return false end
                for _,n in ipairs(a.Position)do if not C.Finite(n)then return false end end;seen[a.Unit]=true
            elseif a.Kind=="Upgrade"then
                if not seen[a.Unit]or not C.Finite(a.Level)or a.Level%1~=0 or a.Level<2 or a.Level>100 then return false end
            elseif a.Kind=="Target"then
                if not seen[a.Unit]or type(a.Target)~="string"or #a.Target>50 then return false end
            elseif a.Kind=="Sell"then if not seen[a.Unit]then return false end;seen[a.Unit]=nil
            else return false end
        end
        for _,a in ipairs(m.Actions)do if a.Kind=="Place"then local slot=m.Loadout[a.Slot]or m.Loadout[tostring(a.Slot)];if type(slot)~="table"or slot.Type~=a.Type then return false end end end
        return count==#m.Actions
    end
    M.WorkspaceFolder=C.Folder.."/macros"
    S.WorkspaceFileNames=type(S.WorkspaceFileNames)=="table"and S.WorkspaceFileNames or {}
    function M.FileStem(name)
        local stem=tostring(name):gsub('[%c<>:"/\\|?*]',"_"):gsub("^%s+",""):gsub("[%.%s]+$","")
        if stem==""then stem="Macro"end
        local base=(stem:match("^[^.]+")or stem):upper()
        if base=="CON"or base=="PRN"or base=="AUX"or base=="NUL"or base:match("^COM[1-9]$")or base:match("^LPT[1-9]$")then stem="_"..stem end
        return stem
    end
    local function equal(a,b)
        if type(a)~=type(b)then return false end
        if type(a)~="table"then return a==b end
        for k,v in pairs(a)do if k~="WorkspaceId"and not equal(v,b[k])then return false end end
        for k in pairs(b)do if k~="WorkspaceId"and a[k]==nil then return false end end
        return true
    end
    function M.RequireName(name,exceptId)
        assert(type(name)=="string","Enter a macro name")
        name=name:match("^%s*(.-)%s*$")
        assert(name~=""and #name<=100,"Enter a macro name of 1–100 characters")
        local stem=M.FileStem(name)
        for id,macro in pairs(S.Macros)do if id~=exceptId and type(macro.Name)=="string"then
            assert(macro.Name:match("^%s*(.-)%s*$"):lower()~=name:lower()and M.FileStem(macro.Name):lower()~=stem:lower(),"Macro name is already taken: "..name)
        end end
        local active=H.Recording
        assert(not active or active.Id==exceptId or M.FileStem(active.Name):lower()~=stem:lower(),"That macro name is being recorded")
        local path=M.WorkspaceFolder.."/"..stem..".json"
        if C.FS and isfile(path)then
            local owned=exceptId and(S.WorkspaceFileNames[exceptId]or ""):lower()==stem:lower()
            if not owned and exceptId and S.Macros[exceptId]then
                local ok,value=pcall(function()return C.HTTP:JSONDecode(readfile(path))end)
                owned=ok and equal(value,S.Macros[exceptId])
            end
            assert(owned,"A macro file already uses this name: "..name)
        end
        return name
    end
    function M.Snapshot(record)
        local snapshot={Version=record.Version,Game=record.Game,Universe=record.Universe,Name=record.Name,Key=record.Key,Loadout=C.Copy(record.Loadout),Actions=C.Copy(record.Actions)}
        table.sort(snapshot.Actions,function(a,b)return(a.Order or 0)<(b.Order or 0)end)
        for _,a in ipairs(snapshot.Actions)do a.Order=nil end
        return snapshot
    end
    local function ensureFolder(folder)
        if type(makefolder)~="function"or type(folder)~="string"or folder==""then return end
        local acc=""
        for part in folder:gmatch("[^/\\]+")do
            acc=acc==""and part or(acc.."/"..part)
            pcall(makefolder,acc)
        end
    end
    local function writeJSON(folder,stem,value)
        if not C.FS then return false,"Workspace file APIs unavailable"end
        if type(stem)~="string"or stem==""or M.FileStem(stem)~=stem then return false,"Invalid macro filename"end
        local path=folder.."/"..stem..".json"
        local ok,err=pcall(function()
            ensureFolder(folder)
            local raw=C.HTTP:JSONEncode(value)
            writefile(path,raw);assert(readfile(path)==raw,"Workspace final save verification failed")
        end)
        if not ok then H.Errors.MacroWorkspace=tostring(err)end
        return ok,ok and path or tostring(err)
    end
    function M.SaveWorkspace(id,macro,allowOverwrite)
        if not C.FS then return false,"Workspace file APIs unavailable"end
        local name
        if allowOverwrite then
            assert(type(macro.Name)=="string","Enter a macro name")
            name=macro.Name:match("^%s*(.-)%s*$")
            if name==""or #name>100 then H.Errors.MacroWorkspace="Invalid macro name";return false,"Invalid macro name"end
        else
            local valid,res=pcall(M.RequireName,macro.Name,id)
            if not valid then H.Errors.MacroWorkspace=tostring(res);return false,tostring(res)end
            name=res
        end
        local stem=M.FileStem(name);local old=S.WorkspaceFileNames[id]
        local ok,path=writeJSON(M.WorkspaceFolder,stem,macro)
        if not ok then return false,path end
        S.WorkspaceFileNames[id]=stem;C.Save()
        if type(delfile)=="function"then
            for _,legacy in ipairs({old or "",tostring(id)})do
                if legacy~=""and M.FileStem(legacy)==legacy and legacy:lower()~=stem:lower()then
                    local oldPath=M.WorkspaceFolder.."/"..legacy..".json"
                    if isfile(oldPath)then
                        local decoded,value=pcall(function()return C.HTTP:JSONDecode(readfile(oldPath))end)
                        if decoded and M.Valid(value)then pcall(delfile,oldPath)end
                    end
                end
            end
        end
        return true,path
    end
    function M.Checkpoint(record,reason)
        record.Id=record.Id or C.HTTP:GenerateGUID(false);M.LastRecord=record
        local draft={Version=1,RecordId=record.Id,Reason=reason,Pending=M.Pending,Invalid=record.Invalid==true,
            Macro=M.Snapshot(record),Requests=C.Copy(record.Requests or {})}
        S.RecordingDraft=draft
        C.Save();return draft
    end
    function M.SaveAllWorkspace()
        local count=0
        for id,macro in pairs(S.Macros)do if M.Valid(macro)then local ok=M.SaveWorkspace(id,macro);if ok then count+=1 end end end
        return count
    end
    function M.LoadWorkspace()
        assert(C.FS and type(listfiles)=="function","Workspace file listing is unavailable")
        local ok,files=pcall(listfiles,M.WorkspaceFolder);assert(ok,"Workspace macro folder is unavailable")
        local count=0;local chosen=S.Selected
        for _,path in ipairs(files)do
            local stem=path:gsub("\\","/"):match("/([^/]+)%.json$")
            if stem then
                local decoded,macro=pcall(function()return C.HTTP:JSONDecode(readfile(path))end)
                if decoded and M.Valid(macro)then
                    local exists=false;for _,saved in pairs(S.Macros)do if saved.Name:lower()==macro.Name:lower()then exists=true end end
                    if not exists then local id=C.HTTP:GenerateGUID(false);S.Macros[id]=macro;S.WorkspaceFileNames[id]=stem;count+=1 end
                else C.Window:Notify({Title="Macro skipped",Description=stem.." is old or damaged, record it again",Lifetime=6})end
            end
        end
        S.Selected=chosen;C.Save();M.Refresh();return count
    end
    local function selected()local m=S.Macros[S.Selected];assert(M.Valid(m),"Select a valid Legacy macro");return m end
    function M.Refresh()
        local options,lookup={},{};local chosen
        for id,m in pairs(S.Macros)do if M.Valid(m)then local label=m.Name;table.insert(options,label);lookup[label]=id;if S.Selected==id then chosen=label end end end
        table.sort(options);M.Labels=lookup
        if not chosen then chosen=options[1];S.Selected=chosen and lookup[chosen]or ""end
        if C.UI.Macro then C.Refresh(C.UI.Macro,#options>0 and options or {"No saved macros"},chosen)end
    end
    function M.Cancel()H.Serial+=1;H.Playing=false;M.PlayStep=0 end
    local function waitFor(fn,seconds,active)
        local untilTime=os.clock()+seconds
        repeat local value=fn();if value then return value end;if active and not active()then return end;task.wait(0.05)until os.clock()>=untilTime or not H.Alive
    end
    function M.StopRecord(reason)
        if M.Stopping then return end
        recordToggle(false)
        local record=H.Recording;if not record then C.Save();return end
        M.Stopping=true
        M.Checkpoint(record,reason or "Stopping")
        waitFor(function()return M.Pending==0 end,10)
        local snapshot=M.Snapshot(record)
        if M.Pending~=0 or record.Invalid or not M.Valid(snapshot)then
            M.Checkpoint(record,"Recovery required: pending or unconfirmed actions")
            H.Recording=nil;M.Stopping=false
            C.Error("Recording save","Recording retained in saved settings because some actions were not confirmed")
            return false
        end
        if #snapshot.Actions==0 then
            M.Checkpoint(record,"No accepted actions")
            H.Recording=nil;M.Stopping=false;C.Status("No accepted actions recorded; draft retained");return true
        end
        local id=record.Id
        local available,problem=pcall(M.RequireName,snapshot.Name,id)
        if not available then
            M.Checkpoint(record,"Name conflict: "..tostring(problem));H.Recording=nil;M.Stopping=false
            C.Error("Recording save",problem);return false
        end
        S.Macros[id]=snapshot;S.Selected=id
        local workspaceOK,path=M.SaveWorkspace(id,snapshot,true)
        S.RecordingDraft=nil
        local stateOK=C.Save()
        if stateOK==false then M.Checkpoint(record,"Settings save failed; macro JSON retained")end
        record.Finalized=true;H.Recording=nil;M.Stopping=false;M.LastRecord=record
        M.Refresh();C.Status("Saved "..snapshot.Name.." · "..#snapshot.Actions.." actions"..(workspaceOK and " · Macro JSON saved"or ""))
        if C.FS and not workspaceOK then C.Error("Macro workspace",path)end
        return stateOK~=false or workspaceOK
    end
    function M.Record()
        assert(not M.Stopping,"Wait for the recording to finish saving")
        if H.Recording then return M.StopRecord()end
        assert(C.IsMatch and C.GameKey(),"Enter a match after its map has loaded")
        assert(C.Attr("Phase")~="GameEnded","Start recording in a new match")
        assert(#C.Units()==0 and not H.Playing and M.Pending==0,"Start recording with an empty board and no pending actions")
        local chosen=S.Macros[S.Selected]
        assert(M.Valid(chosen),"Save a macro name and select it before recording")
        local name=M.RequireName(chosen.Name,S.Selected)
        M.Cancel();S.PlayMacro=false;C.Sync=true;C.UI.PlayMacro:UpdateState(false);C.Sync=false
        M.Logical={};M.Pending=0;M.Sequence=0
        if C.ObservedUnits then C.ObservedUnits={}end
        H.Recording={Version=1,Game="Five Nights TD Legacy",Universe=10787596341,Name=name,Key=C.GameKey(),Loadout=C.Loadout(),Actions={},Start=os.clock(),WaitingWave=C.Attr("Phase")=="GameWaiting"}
        H.Recording.Requests={};H.Recording.Id=S.Selected
        recordToggle(true)
        M.Checkpoint(H.Recording,"Recording started");C.Status("Recording accepted actions")
    end
    function C.OnUnitChanged(kind,unit,previous)
        local record=H.Recording
        if not record or M.Stopping then return end
        local function append(action)
            M.Sequence+=1;action.Order=M.Sequence;action.Time=os.clock()-record.Start;action.Wave=tonumber(C.Attr("Wave"))or 0
            table.insert(record.Actions,action);record.Requests[tostring(M.Sequence)]={Kind=action.Kind,Status="Confirmed"}
            M.Checkpoint(record,"Confirmed tower state")
        end
        local logical=M.Logical[unit.UID]
        if kind=="Place"and not logical then
            local slot
            for index,entry in pairs(record.Loadout)do if entry.Type==unit.Name then slot=tonumber(index);break end end
            if not slot then record.Invalid=true;M.Checkpoint(record,"Placed unit not in recorded loadout");return end
            logical="u"..tostring(M.Sequence+1);M.Logical[unit.UID]=logical
            local frame=C.ToMacroFrame and C.ToMacroFrame(unit.CFrame)or unit.CFrame
            local pos=frame.Position;local _,rotation=frame:ToOrientation()
            append({Kind="Place",Unit=logical,Type=unit.Name,Slot=slot,Position={pos.X,pos.Y,pos.Z},Rotation=rotation})
        elseif logical and kind=="Change"then
            if unit.Level>previous.Level then append({Kind="Upgrade",Unit=logical,Level=unit.Level})end
            if unit.TargetMode~=previous.TargetMode then append({Kind="Target",Unit=logical,Target=unit.TargetMode})end
        elseif logical and kind=="Sell"and not H.Result then
            append({Kind="Sell",Unit=logical});M.Logical[unit.UID]=nil
        end
    end
    function M.Compatible(recorded,current)
        return type(recorded)=="string"and recorded~=""and recorded==current
    end
    function M.Play()
        assert(C.IsMatch and not H.Recording and not H.Playing,"Enter a match and stop recording first")
        local m=selected();assert(#m.Actions>0,"Record actions into the selected macro first");assert(M.Compatible(m.Key,C.GameKey()),"Macro is assigned to another map, mode or difficulty")
        assert(#C.Units()==0,"Macro playback requires an empty board")
        local loadout=C.Loadout()
        for _,a in ipairs(m.Actions)do if a.Kind=="Place"then assert(loadout[a.Slot]and loadout[a.Slot].Type==a.Type,"Loadout mismatch at slot "..a.Slot)end end
        for slot,entry in pairs(m.Loadout)do
            local equipped=loadout[tonumber(slot)]
            if equipped and equipped.Type==entry.Type then
                if entry.Shiny~=nil then assert((equipped.Shiny==true)==(entry.Shiny==true),"Shiny loadout mismatch at slot "..slot)end
                if entry.Enchant~=nil and type(entry.Enchant)~="table"then assert(equipped.Enchant==entry.Enchant,"Enchantment mismatch at slot "..slot)end
            end
        end
        H.Serial+=1;local serial=H.Serial;H.Playing=true;M.LastMacro=m.Name;M.PlayStep=0
        M.PlayedRound=C.RoundKey()
        local key=C.GameKey();local round=C.RoundKey();local start=os.clock();local logical={}
        local function active()return H.Alive and S.PlayMacro and serial==H.Serial and C.GameKey()==key and C.RoundKey()==round and C.Attr("Phase")~="GameEnded"end
        local function pause(fn,seconds)local v=waitFor(fn,seconds,active);assert(v,active()and "Timed out waiting for confirmed game state"or "Playback cancelled");return v end
        local function cost(a)
            if a.Kind=="Place"then return C.Config.Towers[a.Type].Cost end
            if a.Kind=="Upgrade"then local u=C.Unit(logical[a.Unit]);return u and C.Cost(u)end
        end
        local ok,err=xpcall(function()
            for i,a in ipairs(m.Actions)do
                assert(active(),"Playback cancelled");M.PlayStep=i
                pause(function()
                    if not active()then return false end
                    if(S.ReplayModes.Wave or a.Kind=="Sell")and(tonumber(C.Attr("Wave"))or 0)<a.Wave then C.Status("Step "..i..": waiting for wave "..a.Wave);return false end
                    if S.ReplayModes.Time and os.clock()-start<a.Time then C.Status(string.format("Step %d: waiting for time (%.1fs)",i,math.max(0,a.Time-(os.clock()-start))));return false end
                    local price=cost(a)
                    if price and C.Cash()<price then C.Status("Step "..i..": waiting for cash "..price);return false end
                    return true
                end,1800)
                assert(active(),"Playback cancelled")
                local uid=logical[a.Unit]
                if a.Kind=="Place"then
                    local placement=C.ResolvePlacement and C.ResolvePlacement(a)or {Position=Vector3.new(table.unpack(a.Position)),Rotation=a.Rotation};local pos=placement.Position;local before={};for _,u in ipairs(C.Units())do before[u.UID]=true end
                    local unit
                    for attempt=1,3 do
                        assert(active(),"Playback cancelled")
                        local accepted,message=C.Call("UnitService","PlaceUnit",a.Type,placement,a.Slot)
                        unit=waitFor(function()for _,u in ipairs(C.Units())do if not before[u.UID]and C.Type(u)==a.Type and u.CFrame and(u.CFrame.Position-pos).Magnitude<0.2 then return u end end end,8,active)
                        if unit then break end
                        assert(accepted==false and not tostring(message):find("timed out",1,true),"Placement response ambiguous; stopped to prevent duplicate placement")
                        if attempt<3 then pause(function()return C.Cash()>=(cost(a)or 0)end,60)end
                    end
                    assert(unit,"Placement rejected after three attempts");logical[a.Unit]=unit.UID
                elseif a.Kind=="Upgrade"then
                    local u=C.Unit(uid);assert(u,"Recorded unit is missing")
                    for _=1,100 do
                        u=C.Unit(uid);assert(u,"Recorded unit is missing");if u.Level>=a.Level then break end
                        local oldLevel=u.Level;local price=C.Cost(u);assert(price,"Unit cannot reach recorded level")
                        pause(function()return C.Cash()>=price end,1800)
                        assert(active(),"Playback cancelled");C.Call("UnitService","UpgradeUnit",uid)
                        pause(function()local latest=C.Unit(uid);return latest and latest.Level>oldLevel end,8)
                    end
                elseif a.Kind=="Target"then
                    for _=1,20 do
                        local u=C.Unit(uid);assert(u,"Recorded unit is missing");if u.TargetMode==a.Target then break end
                        local previous=u.TargetMode;assert(active(),"Playback cancelled");C.Call("UnitService","ChangeTargetMode",uid)
                        pause(function()local latest=C.Unit(uid);return latest and latest.TargetMode~=previous end,8)
                    end
                    assert(C.Unit(uid).TargetMode==a.Target,"Could not reach target mode")
                elseif a.Kind=="Sell"then
                    assert(C.Unit(uid),"Recorded unit is missing");assert(active(),"Playback cancelled");C.Call("UnitService","DeleteUnit",uid)
                    pause(function()return not C.Unit(uid)end,8);logical[a.Unit]=nil
                end
                C.Status("Step "..i.."/"..#m.Actions.." · "..a.Kind.." confirmed")
            end
        end,debug.traceback)
        if serial==H.Serial then H.Playing=false;if ok then C.Status("Macro completed") else C.Error("Macro",err)end end
    end
    local sec=C.Section("Macro","Macro")
    C.Input(sec,"Macro Name","NewName","Name to save")
    function M.Create()
        assert(not H.Recording and not H.Playing,"Stop recording/playback before creating a macro")
        local name=M.RequireName(S.NewName)
        local id=C.HTTP:GenerateGUID(false)
        local macro={Version=1,Game="Five Nights TD Legacy",Universe=10787596341,Name=name,Key=C.GameKey()or "",Loadout={},Actions={}}
        S.Macros[id]=macro;S.Selected=id;C.Save();M.SaveWorkspace(id,macro);M.Refresh()
        C.Status("Saved "..name.."; turn Record macro on to record into it")
        return id
    end
    C.Button(sec,"Save Name","CreateMacro",M.Create)
    C.Drop(sec,"Select Macro","Macro",{"No saved macros"},function(label)S.Selected=M.Labels[label]or "";C.Save()end)
    C.Toggle(sec,"Record","Record",function(enabled)
        if enabled and C.IsMatch and not C.GameKey()then M.Armed=true;C.Status("Recording starts when the map loads");return end
        M.Armed=false
        if enabled then
            local ok,err=pcall(M.Record)
            if not ok then recordToggle(false);C.Save();error(err,0)end
        else M.StopRecord()end
    end)
    S.ReplayModes.Cash=true
    C.Multi(sec,"Playback condition","ReplayModes",{"Wave","Time"},false,function(modes)modes.Cash=true;C.Save()end)
    C.Toggle(sec,"Play Macro","PlayMacro",function(on)if not on then M.Cancel()else M.PlayedRound=nil end end)
    C.Label(sec,"MacroProgress","Idle")
    C.Button(sec,"Delete Selected Macro","Delete",function()M.Delete()end)
    local manage=C.Section("Macro","Import / Export","Right")
    function M.Delete()
        assert(not H.Playing and not H.Recording and not M.Stopping,"Stop playback and recording first")
        local macro=selected();local id=S.Selected
        if C.FS then
            local paths={}
            for _,stem in ipairs({M.FileStem(macro.Name),S.WorkspaceFileNames[id]or "",tostring(id)})do
                if stem~=""and M.FileStem(stem)==stem then paths[M.WorkspaceFolder.."/"..stem..".json"]=true end
            end
            for path in pairs(paths)do if isfile(path)then
                local ok,value=pcall(function()return C.HTTP:JSONDecode(readfile(path))end)
                assert(ok and M.Valid(value)and value.Name==macro.Name,"Macro file differs; original preserved: "..path)
                assert(type(delfile)=="function","Deleting macro files is unavailable")
                delfile(path);assert(not isfile(path),"Could not delete macro file: "..path)
            end end
        end
        S.Macros[id]=nil;S.WorkspaceFileNames[id]=nil
        for key,v in pairs(S.Mappings)do if v==id then S.Mappings[key]=nil end end
        S.Selected="";M.Refresh();assert(C.Save()~=false,"Macro settings could not be saved")
        C.Status("Deleted "..macro.Name)
    end
    C.Button(manage,"Export to Clipboard","Export",function()local m=selected();assert(type(setclipboard)=="function","Clipboard is unavailable");setclipboard(C.HTTP:JSONEncode(m));C.Status("Macro copied")end)
    C.Button(manage,"Export to Webhook","ExportWebhook",function()local m=selected();C.SendFile(M.FileStem(m.Name)..".json",C.HTTP:JSONEncode(m));C.Status("Macro sent; import link copied")end)
    function M.Import(raw)
        assert(type(raw)=="string"and #raw<5000000,"Import too large")
        local ok,m=pcall(function()return C.HTTP:JSONDecode(raw)end);assert(ok and type(m)=="table","That link or text is not a macro file")
        if m.Universe~=10787596341 or m.Game~="Five Nights TD Legacy"then error("Rejected: this macro is for "..tostring(m.Game or"an unknown game"):sub(1,60)..", not Five Nights TD Legacy",0)end
        assert(M.Valid(m),"Invalid or old-format macro")
        m.Name=M.RequireName(m.Name);local id=C.HTTP:GenerateGUID(false);S.Macros[id]=m;S.Selected=id;C.Save();M.SaveWorkspace(id,m);M.Refresh()
        C.Status("Imported "..m.Name)
    end
    C.Input(manage,"Import Link","ImportLink","[Kero]https://... or macro JSON",function(value)
        if value==""then return end
        C.Job("Import",function()
            local ok,err=pcall(function()
            if value:match("^%s*{")then M.Import(value)else
                local url=value:match("%[%a+%]%s*(https://[^%s\"'<>]+)")or value:match("https://cdn%.discordapp%.com/[^%s\"'<>]+")or value:match("https://media%.discordapp%.net/[^%s\"'<>]+")
                assert(url,"Paste a [Kero] link, a Discord file link or macro JSON");M.Import(game:HttpGet(url))
            end
            end)
            setthreadidentity(8);S.ImportLink="";C.UI.ImportLink:UpdateText("",true);C.Save()
            local text=ok and"Macro imported"or tostring(err):gsub("^.-:%d+: ","")
            if not ok then C.Status(text)end
            C.Window:Notify({Title=ok and"Import"or"Import rejected",Description=text,Lifetime=6})
        end)
    end)
    M.Refresh()
    if C.FS then M.SaveAllWorkspace();if type(listfiles)=="function"then local ok,err=pcall(M.LoadWorkspace);if not ok then H.Errors.MacroWorkspace=tostring(err)end end end
    function M.Tick()
        if not C.IsMatch then return end
        local phase=C.Attr("Phase");local round=C.RoundKey()
        if M.Armed and phase~="GameEnded"and phase~="GameWaiting"and C.GameKey()then M.Armed=false;C.Job("Start recording",function()local ok,err=pcall(M.Record);if not ok then recordToggle(false);error(err,0)end end)end
        if H.Recording and not M.Stopping and phase=="GameActive"and #H.Recording.Actions==0 and H.Recording.WaitingWave then
            H.Recording.Start=os.clock();H.Recording.WaitingWave=nil
        end
        if phase=="GameEnded"then if H.Recording and not M.Stopping then C.Job("Stop recording",M.StopRecord)end;if H.Playing then M.Cancel()end;return end
        if S.PlayMacro and not H.Playing and not H.Recording and round and M.PlayedRound~=round and phase and not table.find({"GameWaiting","GamePrep","GameEnded"},phase)and tonumber(C.Attr("Wave"))then
            M.PlayedRound=round;C.Job("Play macro",M.Play)
        end
        C.UI.MacroProgress:UpdateName(H.Playing and("Step "..M.PlayStep)or(H.Recording and string.format("Recording %d actions · %.1fs",#H.Recording.Actions,math.max(0,os.clock()-H.Recording.Start))or(M.Armed and "Armed · waiting for wave 1"or "Idle")))
    end
    return M
end

local function installAutoPlay(C)
    local H,S,A=C.H,C.S,C.Field
    local B={Name="Auto Play",Bad={},Rest={},Fails={},Income=0,Danger=false,Names={},Shown=""};C.Auto=B
    local MODES={AutoAI="AI",AutoSmart="Smart",AutoManual="Manual"}
    local KEYS={"AutoAI","AutoSmart","AutoManual","AutoOrder","AutoLast","AutoDistance","AutoWidth","AutoUpgrade","AutoUnits","AutoSpots"}
    local STEP,GAP,SPLASH=2,3,{AOE=1.6,Explosion=1.6}
    local function flat(a,b)local x,z=a.X-b.X,a.Z-b.Z;return x*x+z*z end
    local function spotKey(p)return math.round(p.X).."|"..math.round(p.Z)end
    local function now(text)if B.Shown~=text then B.Shown=text;setthreadidentity(8);C.UI.AutoNow:UpdateName(text)end end
    local function setup(name,slot)
        local u=S.AutoUnits[name];if type(u)~="table"then u={};S.AutoUnits[name]=u end
        for k,v in pairs({Use=true,Rank=slot or 1,Cap=10,Up=10,PlaceWave=0,UpWave=0})do if type(u[k])~=type(v)then u[k]=v end end;return u
    end
    local function mode()for key,name in pairs(MODES)do if S[key]then return name end end end
    -- Path samples and buildable spots, worked out once per map
    function B.Scan()
        local key=A.Key();if not key then return false end;if key==B.Key then return #B.Spots>0 end
        local lanes=A.Paths();if #lanes==0 then return false end
        B.Samples,B.Spots,B.Lanes,B.Bad={},{},lanes,{};local seen={}
        for l,points in ipairs(lanes)do
            local total=0;for i=2,#points do total+=(points[i]-points[i-1]).Magnitude end;local walked=0
            for i=2,#points do
                local a,b=points[i-1],points[i];local length=(b-a).Magnitude
                if length>0.01 then
                    local dir=(b-a).Unit;local side=Vector3.new(-dir.Z,0,dir.X)
                    for d=0,length,STEP do
                        local at=a+dir*d;local s={Pos=at,Dist=walked+d,Frac=(walked+d)/total,Lane=l};table.insert(B.Samples,s)
                        if #B.Samples%2==0 then for _,off in ipairs({3,5,7,9,12,-3,-5,-7,-9,-12})do
                            local p=at+side*off;local id=math.round(p.X/2).."|"..math.round(p.Z/2)
                            if not seen[id]then seen[id]=true;local ground=A.Ground(p);if ground then table.insert(B.Spots,{Pos=ground,Frac=s.Frac,Seen={}})end end
                        end end
                    end
                end
                walked+=length
            end
            lanes[l]={Points=points,Total=total}
        end
        B.Key=key;return #B.Spots>0
    end
    function B.At(lane,percent)
        local want,best=lane.Total*percent/100,lane.Points[1]
        for i=2,#lane.Points do local a,b=lane.Points[i-1],lane.Points[i];local len=(b-a).Magnitude;if want<=len then return a:Lerp(b,len>0 and want/len or 0)end;want-=len;best=b end;return best
    end
    -- Studs of path a tower reaches; ahead limits it to what the leading enemy still has to walk
    local function reach(pos,range,ahead)
        local n,r=0,range*range;for _,s in ipairs(B.Samples)do if(not ahead or(s.Lane==ahead.Lane and s.Dist>=ahead.Dist))and flat(s.Pos,pos)<=r then n+=STEP end end;return n
    end
    local function dps(slot,level)local st=slot.Levels[level];return st and(st.Damage or 0)/math.max(st.Cooldown or 1,0.05)*(SPLASH[slot.Type]or 1)or 0 end
    local function worth(slot,level,pos,covered,ahead)
        local st=slot.Levels[level]
        if st.DamageBoost then local sum=0;for _,u in ipairs(B.Units)do local o=B.ByName[u.Name];if o and not o.Boost and flat(u.Position,pos)<=st.Range^2 then sum+=dps(o,u.Level)*reach(u.Position,o.Levels[u.Level].Range,ahead)end end;return sum*(st.DamageBoost-1)+dps(slot,level)*(covered or reach(pos,st.Range,ahead))end
        return dps(slot,level)*(covered or reach(pos,st.Range,ahead))
    end
    local function free(slot,pos)return not B.Bad[spotKey(pos)]and A.Fits(slot,pos)end
    local function bestSpot(slot,ahead)
        local range=slot.Levels[1].Range;local best,top,covered;local early=B.Guards<2 and not ahead
        for _,spot in ipairs(B.Spots)do
            local n;if ahead then n=reach(spot.Pos,range,ahead)else n=spot.Seen[range];if not n then n=reach(spot.Pos,range);spot.Seen[range]=n end end
            local score=slot.Boost and worth(slot,1,spot.Pos,nil,ahead)or n*(early and 1+(1-spot.Frac)or 1)
            if slot.Farm then score=(slot.Boost and score or 0)+1/(1+n)end -- Money units leave the good spots free
            if score>0 and(not top or score>top)and free(slot,spot.Pos)then best,top,covered=spot.Pos,score,n end
        end;return best,covered
    end
    local function around(slot,anchor)
        if not anchor then return nil end
        for r=0,math.max(S.AutoWidth,GAP),GAP do local n=r==0 and 1 or math.floor(2*math.pi*r/GAP);for i=1,n do
            local t=i/n*2*math.pi;local ground=A.Ground(anchor+Vector3.new(math.cos(t)*r,0,math.sin(t)*r));if ground and free(slot,ground)then return ground end
        end end
    end
    function B.Spot(name)local map=S.AutoSpots[A.MapId()or ""];local p=map and map[name];return p and A.ToWorld(Vector3.new(p[1],p[2],p[3]))end
    local function anchor(slot)
        if S.AutoManual then return B.Spot(slot.Name)end
        local least,pick;for _,lane in ipairs(B.Lanes)do local at=B.At(lane,S.AutoDistance);local n=0;for _,u in ipairs(B.Units)do if flat(u.Position,at)<=S.AutoWidth^2 then n+=1 end end;if not least or n<least then least,pick=n,at end end;return pick
    end
    -- What may still be bought under the unit settings
    -- Money units: after two fighters, while the base is safe, and only if they earn double their cost before the last wave
    local function pays(slot,level,cost)
        local now,before=slot.Levels[level],slot.Levels[level-1];if not now or B.Guards<2 or B.Hurt or level==1 and(B.Count[slot.Name]or 0)>=B.Guards then return nil end
        local ratio=((now.Income or 0)-(before and before.Income or 0))*(B.MaxWave-B.Wave)/math.max(cost,1);return ratio>=2 and ratio or nil
    end
    local function canPlace(slot)
        local u=slot.Set;return u.Use and(not slot.Farm or pays(slot,1,slot.Cost))and B.Wave>=u.PlaceWave and(B.Count[slot.Name]or 0)<math.min(u.Cap,slot.Max)and(B.Rest[slot.Name]or 0)<os.clock()
    end
    local function topLevel(slot)return math.min(slot.Set.Up+1,#slot.Levels) end
    local function canUpgrade(slot,u)
        local cost=slot.Set.Use and B.Wave>=slot.Set.UpWave and u.Level<topLevel(slot)and(B.Rest[u.UID]or 0)<os.clock()and A.UpgradeCost(u)
        return cost and(not slot.Farm or pays(slot,u.Level+1,cost))and cost
    end
    local function place(slot,pos)return pos and {Kind="Place",Slot=slot,Pos=pos,Cost=slot.Cost,Text="Place "..slot.Label}end
    local function upgrade(slot,u,cost)return {Kind="Upgrade",Slot=slot,Unit=u,Cost=cost,Text="Upgrade "..slot.Label.." to "..u.Level+(A.LevelShift or 0)}end
    local function cheapest(slot)local best;for _,u in ipairs(B.Units)do if(not slot or u.Name==slot.Name)and B.ByName[u.Name]then local cost=canUpgrade(B.ByName[u.Name],u);if cost and(not best or cost<best.Cost)then best=upgrade(B.ByName[u.Name],u,cost)end end end;return best end
    local function ordered(spot,upgrades)
        local one=S.AutoOrder=="One at a Time"
        -- Smart and Manual (and the first 3 fighters of any mode) buy what they can afford in buy order, else save for the cheapest unit (or an upgrade under half its price)
        if not S.AutoAI or B.Guards<3 then
            local cash,low=A.Cash()
            -- With three fighters down and the base safe, hold cash for the first unit in the order if it is under a minute away
            if B.Guards>=3 and not B.Hurt then for _,slot in ipairs(B.Slots)do if canPlace(slot)then
                local goal=slot.Cost>cash and slot.Cost-cash<=B.Income*120 and place(slot,spot(slot));if goal and(goal.Text==B.Last or slot.Cost-cash<=B.Income*60)then return goal end;break
            end end end
            for _,slot in ipairs(B.Slots)do if canPlace(slot)and(slot.Cost<=cash or not low or slot.Cost<low.Cost)then
                local goal=place(slot,spot(slot));if goal then if goal.Cost<=cash then return goal end;low=goal end
            end end
            local up=upgrades and B.Guards>=3 and cheapest();if up and(not low or up.Cost*2<low.Cost)then low=up end;if low or not S.AutoAI then return low end
        end
        for _,slot in ipairs(B.Slots)do
            if canPlace(slot)then local goal=place(slot,spot(slot));if goal then return goal end end
            if one and upgrades then local goal=cheapest(slot);if goal then return goal end end
        end
        if upgrades then for _,slot in ipairs(B.Slots)do local goal=cheapest(slot);if goal then return goal end end end
    end
    -- Best damage x path covered per cash, looking up to three upgrades ahead
    local function valued(ahead)
        local best,extra;local cash=A.Cash()
        local function offer(goal,gain)
            if ahead and goal.Cost>cash then return end
            goal.Score=gain/(1+math.max(0,goal.Cost-cash)/math.max(B.Income,5)/25);if goal.Text==B.Last then goal.Score*=1.3 end;if B.Guards<3 and goal.Cost>cash then goal.Score*=0.1 end;if gain>0 and(not best or goal.Score>best.Score)then best=goal end
        end
        for _,slot in ipairs(B.Slots)do if canPlace(slot)and(not ahead or slot.Cost<=cash and not slot.Farm)then
            local pos,covered=bestSpot(slot,ahead)
            if pos and slot.Farm then offer(place(slot,pos),1e9*pays(slot,1,slot.Cost))elseif pos then
                local sum,gain=slot.Cost,worth(slot,1,pos,covered,ahead)/slot.Cost
                if not ahead then for k=2,math.min(4,topLevel(slot))do sum+=slot.Levels[k].Price or 0;gain=math.max(gain,worth(slot,k,pos)/sum)end end
                offer(place(slot,pos),gain);if not ahead and gain>0 and cash>=slot.Cost*20 and(not extra or slot.Cost>extra.Cost)then extra=place(slot,pos) end
            end
        end end
        for _,u in ipairs(B.Units)do local slot=B.ByName[u.Name];local cost=slot and canUpgrade(slot,u)
            if cost and slot.Farm then if not ahead then offer(upgrade(slot,u,cost),1e9*pays(slot,u.Level+1,cost))end
            elseif cost then
                local base,sum,gain=worth(slot,u.Level,u.Position,nil,ahead),0,0
                for k=u.Level+1,math.min(u.Level+(ahead and 1 or 3),topLevel(slot))do sum+=k==u.Level+1 and cost or slot.Levels[k].Price or 0;gain=math.max(gain,(worth(slot,k,u.Position,nil,ahead)-base)/math.max(sum,1))end
                offer(upgrade(slot,u,cost),gain)
            end
        end
        if best and extra and best.Cost>cash then extra.Text..=" (spare cash)";return extra end -- Pocket change while saving
        return best
    end
    -- The leading enemy whose health is more than the damage still ahead of it
    function B.Threat()
        local enemies=A.Enemies();table.sort(enemies,function(a,b)return a.Total-a.Dist<b.Total-b.Dist end);local health=0
        for i=1,math.min(#enemies,12)do local e=enemies[i];health+=e.Health
            if e.Dist>e.Total*0.4 then local damage=0;for _,u in ipairs(B.Units)do local slot=B.ByName[u.Name];if slot and slot.Levels[u.Level]then damage+=dps(slot,u.Level)*reach(u.Position,slot.Levels[u.Level].Range,e)/math.max(e.Speed,1)end end;if damage<health then return e end end
        end
    end
    function B.Think()
        if S.AutoAI then
            local threat=S.AutoLast and B.Threat();B.Danger=threat~=nil and threat~=false
            if threat then local goal=valued(threat);if goal then goal.Text="Last stand: "..goal.Text;return goal end end
            if S.AutoOrder=="Best Value"then return valued()end;return ordered(function(slot)return(bestSpot(slot))end,true)
        end
        B.Danger=false;return ordered(function(slot)return around(slot,anchor(slot))end,S.AutoUpgrade)
    end
    local function wait(test,seconds)local stop=os.clock()+seconds;repeat if test()then return true end;task.wait(0.1)until os.clock()>stop or not H.Alive;return false end
    function B.Act(goal)
        if goal.Kind=="Place"then
            local name=goal.Slot.Name;local before={};for _,u in ipairs(A.Units())do before[u.UID]=true end
            local ok,sent,why=pcall(A.Place,goal.Slot,goal.Pos)
            if ok and sent==false then why=tostring(why):lower();for word,rest in pairs({money=1,cash=1,afford=1,pending=1,limit=60,max=60})do if why:find(word,1,true)then B.Rest[name]=os.clock()+rest;return end end end
            if ok and sent~=false and wait(function()for _,u in ipairs(A.Units())do if not before[u.UID]and u.Name==name then return true end end end,4)then B.Fails[name]=0;return end
            B.Bad[spotKey(goal.Pos)]=true;B.Fails[name]=(B.Fails[name]or 0)+1;if B.Fails[name]>=4 then B.Fails[name]=0;B.Rest[name]=os.clock()+20 end
        else
            local uid,level=goal.Unit.UID,goal.Unit.Level;A.Upgrade(goal.Unit)
            if not wait(function()for _,u in ipairs(A.Units())do if u.UID==uid then return u.Level>level end end;return true end,4)then B.Rest[uid]=os.clock()+10 end
        end
    end
    function B.Read()
        B.Units,B.Wave,B.Slots,B.ByName,B.Count=A.Units(),A.Wave(),A.Slots(),{},{}
        B.MaxWave=A.MaxWave and A.MaxWave()or 30;B.Guards=0
        for _,slot in ipairs(B.Slots)do slot.Set=setup(slot.Name,slot.Slot);slot.Label=slot.Label or slot.Name;slot.Farm=slot.Levels[1].Income~=nil;slot.Boost=slot.Levels[1].DamageBoost~=nil;B.ByName[slot.Name]=slot end
        table.sort(B.Slots,function(a,b)if a.Set.Rank~=b.Set.Rank then return a.Set.Rank<b.Set.Rank end;return a.Slot<b.Slot end)
        for _,u in ipairs(B.Units)do B.Count[u.Name]=(B.Count[u.Name]or 0)+1;local slot=B.ByName[u.Name];if slot and not slot.Farm then B.Guards+=1 end end
        local hp=A.Base and A.Base();if hp and B.Hp and hp<B.Hp then B.HurtWave=B.Wave end;B.Hp=hp;B.Hurt=B.HurtWave~=nil and math.abs(B.Wave-B.HurtWave)<=1
        local cash,t=A.Cash(),os.clock();if B.Cash and cash>B.Cash then B.Earned=(B.Earned or 0)+cash-B.Cash end;B.Cash=cash
        B.Since=B.Since or t;if t-B.Since>=10 then local rate=(B.Earned or 0)/(t-B.Since);B.Income=B.Income>0 and B.Income*0.7+rate*0.3 or rate;B.Earned,B.Since=0,t end
    end
    -- Placing area and saved spots, only visible to you
    function B.Draw()
        if B.Marks then B.Marks:Destroy();B.Marks=nil end;if not S.AutoShow or not C.IsMatch or not B.Scan()then return end
        B.Read();B.Marks=Instance.new("Folder");B.Marks.Name="KromedeAutoPlay";B.Marks.Parent=workspace.CurrentCamera
        local function disc(pos,radius,color)
            local p=Instance.new("Part");p.Shape=Enum.PartType.Cylinder;p.Size=Vector3.new(0.2,radius*2,radius*2);p.CFrame=CFrame.new(pos+Vector3.new(0,0.3,0))*CFrame.Angles(0,0,math.pi/2)
            p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch=true,false,false,false;p.Material=Enum.Material.Neon;p.Color=color;p.Transparency=0.6;p.Parent=B.Marks
        end
        if S.AutoManual then for _,slot in ipairs(B.Slots)do local at=B.Spot(slot.Name);if at then disc(at,1.5,Color3.fromHex("a07cff"))end end
        else for _,lane in ipairs(B.Lanes)do disc(B.At(lane,S.AutoDistance),S.AutoWidth,Color3.fromHex("9333ea"))end end
    end
    local function redraw()C.Job("Placing area",B.Draw)end
    local function show(key,value)C.Sync=true;C.UI[key]:UpdateState(value);C.Sync=false end
    local function pickMode(key)return function(on)
        if on then for other in pairs(MODES)do if other~=key and S[other]then S[other]=false;show(other,false)end end;C.Save()end;B.Rest,B.Bad={},{};redraw()
    end end
    local function slide(sec,text,key,min,max,get,set,suffix)
        local control=sec:Slider({Name=text,Minimum=min,Maximum=max,Default=get(),DisplayMethod="Round",Precision=0,Suffix=suffix,Callback=function(v)if C.Sync or not H.Ready then return end;set(math.round(v));C.Save()end});C.UI[key]=control
    end
    local function plain(sec,text,key,min,max,suffix)slide(sec,text,key,min,max,function()return S[key]end,function(v)S[key]=v;if not B.Drawing then B.Drawing=true;task.delay(0.3,function()B.Drawing=false;redraw()end)end end,suffix)end
    local ai=C.Section("Auto Play","AI Auto Play")
    C.Toggle(ai,"AI Auto Play","AutoAI",pickMode("AutoAI"));C.Label(ai,"AutoNow","Off")
    C.Drop(ai,"Buying Order","AutoOrder",{"Best Value","Place First","One at a Time"});C.Toggle(ai,"Last Stand","AutoLast")
    local smart=C.Section("Auto Play","Smart Auto Place")
    C.Toggle(smart,"Smart Auto Place","AutoSmart",pickMode("AutoSmart"));plain(smart,"Distance on Path","AutoDistance",0,100,"%");plain(smart,"Area Size","AutoWidth",5,40)
    local manual=C.Section("Auto Play","Manual Place")
    C.Toggle(manual,"Manual Place","AutoManual",pickMode("AutoManual"))
    C.Button(manual,"Set Spot for Chosen Unit","AutoPick",function()assert(C.IsMatch and B.Name1,"Enter a match and choose a unit first");B.Picking=B.Name1;C.Status("Tap the ground where "..B.Name1.." should go")end)
    C.Button(manual,"Clear Spots on This Map","AutoClear",function()S.AutoSpots[A.MapId()or ""]=nil;C.Save();B.Draw()end)
    local both=C.Section("Auto Play","Smart & Manual","Right")
    C.Toggle(both,"Smart/Manual Upgrades","AutoUpgrade");C.Toggle(both,"Show Placing Area","AutoShow",redraw)
    local units=C.Section("Auto Play","Unit Settings","Right")
    C.Drop(units,"Unit","AutoUnit",{"No units equipped"},function()B.Pick()end)
    local function chosen()return B.Name1 and setup(B.Name1)or {Use=true,Rank=1,Cap=10,Up=10,PlaceWave=0,UpWave=0}end
    local FIELDS={{"Buy Order","Rank",1,6},{"Place Cap","Cap",0,10},{"Upgrade Cap","Up",0,10},{"Place from Wave","PlaceWave",0,60},{"Upgrade from Wave","UpWave",0,60}}
    C.UI.AutoUse=units:Toggle({Name="Use This Unit",Default=true,Callback=function(v)if C.Sync or not H.Ready then return end;chosen().Use=v;C.Save()end})
    for _,f in ipairs(FIELDS)do slide(units,f[1],"Auto"..f[2],f[3],f[4],function()return chosen()[f[2]]end,function(v)chosen()[f[2]]=v end)end
    function B.Pick()
        B.Name1=B.Names[S.AutoUnit];C.Sync=true;local u=chosen();C.UI.AutoUse:UpdateState(u.Use);for _,f in ipairs(FIELDS)do C.UI["Auto"..f[2]]:UpdateValue(u[f[2]])end;C.Sync=false
    end
    local presets=C.Section("Auto Play","Presets","Right")
    local function presetNames()local out={};for name in pairs(S.AutoPresets)do table.insert(out,name)end;table.sort(out);return #out>0 and out or {"No presets"}end
    C.Input(presets,"Preset Name","AutoPresetName","Name to save");C.Drop(presets,"Preset","AutoPreset",presetNames())
    C.Button(presets,"Save Preset","AutoSave",function()
        local name=S.AutoPresetName:match("^%s*(.-)%s*$");if name==""then name=S.AutoPreset end;assert(name~="No presets","Type a preset name first")
        local p={};for _,k in ipairs(KEYS)do p[k]=C.Copy(S[k])end;S.AutoPresets[name]=p;S.AutoPreset=name;C.Refresh(C.UI.AutoPreset,presetNames(),name);C.Save();C.Status("Saved preset "..name)
    end)
    C.Button(presets,"Load Preset","AutoLoad",function()
        local p=assert(S.AutoPresets[S.AutoPreset],"Choose a preset first");for _,k in ipairs(KEYS)do if type(p[k])==type(S[k])then S[k]=C.Copy(p[k])end end
        C.Sync=true;for _,k in ipairs({"AutoAI","AutoSmart","AutoManual","AutoLast","AutoUpgrade"})do C.UI[k]:UpdateState(S[k])end;C.UI.AutoDistance:UpdateValue(S.AutoDistance);C.UI.AutoWidth:UpdateValue(S.AutoWidth);C.UI.AutoOrder:UpdateSelection(S.AutoOrder);C.Sync=false
        B.Pick();C.Save();B.Draw();C.Status("Loaded preset "..S.AutoPreset)
    end)
    C.Button(presets,"Delete Preset","AutoDelete",function()S.AutoPresets[S.AutoPreset]=nil;local names=presetNames();S.AutoPreset=names[1];C.Refresh(C.UI.AutoPreset,names,names[1]);C.Save()end)
    C.Connect(game:GetService("UserInputService").InputBegan,function(input,used)
        if not B.Picking or used or(input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch)then return end
        local ray=workspace.CurrentCamera:ScreenPointToRay(input.Position.X,input.Position.Y);local pos=A.Aim(ray.Origin,ray.Direction*1000);local id=A.MapId()
        if not pos or not id then C.Status("Units can't go there, tap another spot");return end
        local p=A.ToLocal(pos);S.AutoSpots[id]=S.AutoSpots[id]or {};S.AutoSpots[id][B.Picking]={p.X,p.Y,p.Z};C.Save();C.Status("Spot saved for "..B.Picking);B.Picking=nil;redraw()
    end)
    table.insert(H.Cleanups,function()if B.Marks then B.Marks:Destroy()end end)
    function B.Tick()
        if os.clock()>=(B.NextList or 0)then
            B.NextList=os.clock()+3;local names={};for _,slot in ipairs(A.Slots())do local text=slot.Slot.." · "..(slot.Label or slot.Name);B.Names[text]=slot.Name;table.insert(names,text)end;local list=table.concat(names,",")
            if #names>0 and list~=B.List then B.List=list;local keep=table.find(names,S.AutoUnit)and S.AutoUnit or names[1];S.AutoUnit=keep;C.Refresh(C.UI.AutoUnit,names,keep);B.Pick()end
        end
        local on=mode();if not on then B.Danger=false;now("Off");return end
        if not C.IsMatch then now(on.." · in a match only");return end
        if H.Playing or H.Recording or S.PlayMacro then now("Paused while the macro is on");return end
        if H.Jobs["Auto Play"]then return end
        if not A.Ready()then now("Waiting for the match");return end
        if not B.Scan()then now("Reading the map");return end
        if B.DrawnFor~=B.Key then B.DrawnFor=B.Key;redraw()end
        B.Read();local goal=B.Think();if not goal then now(#B.Slots==0 and "No units equipped"or "Nothing left to buy");return end
        if A.Cash()<goal.Cost then B.Last=goal.Text;now("Saving for: "..goal.Text);return end
        B.Last=nil;now(goal.Text);C.Job("Auto Play",function()B.Act(goal)end)
    end
    return B
end

local function installFeatures(C)
    local H,S=C.H,C.S
    local F={Name="Legacy controls",Next=0,NextJoin=0,NextSpeed=0,NextSummon=0,NextPresent=0,NextSkip=0,Started=os.clock(),RoundStart=os.clock()};F.NextJoin=os.clock()+S.JoinDelay;C.Features=F
    C.Collector={Requested=0,Confirmed=0,Errors={}}
    local difficulties={"Easy","Medium","Hard","Impossible","Nightmare"}
    local modifiers={"Nice","Naughty"}
    local lobby=C.Section("Lobby","Auto Join")
    local elevators={}
    local function getElevatorFolder()
        return workspace:FindFirstChild("Lobby")and workspace.Lobby:FindFirstChild("Gameplay")and workspace.Lobby.Gameplay:FindFirstChild("Elevators")
    end
    local function elevatorKind(name,obj)
        local ev=obj and obj:GetAttribute("Event")
        local lower=type(name)=="string"and name:lower()or ""
        if (ev=="Christmas"or lower:find("event",1,true)~=nil)and lower:find("endless",1,true)~=nil then return "Christmas Endless"
        elseif ev=="Christmas"or lower:find("event",1,true)~=nil then return "Christmas"
        elseif lower:find("endless",1,true)~=nil then return "Endless" end
        return "Campaign"
    end
    local function scanElevators()
        local out={};local folder=getElevatorFolder()
        if folder then
            for _,e in ipairs(folder:GetChildren())do
                if e:FindFirstChild("Multipart")or e:GetAttribute("Event")~=nil or e.Name:lower():find("event",1,true)then
                    table.insert(out,e.Name)
                end
            end
        end
        table.sort(out)
        if #out>0 then elevators=out end
        return folder,out
    end
    local function modeGames(m)
        if m=="Endless"then return {"99"}
        elseif m=="Christmas Endless"then return {"20"}
        elseif m=="Christmas"or m=="Event"then return {"800","801"} end
        return {"1","2"}
    end
    local function modeNights(m,gid)
        if m=="Christmas Endless"then return {"20"} end
        local cfg=C.GameConfig and(C.GameConfig[tostring(gid)]or C.GameConfig[tonumber(gid)])
        if cfg and type(cfg.Nights)=="table"then
            local nums={}
            for k in pairs(cfg.Nights)do local n=tonumber(k);if n then table.insert(nums,n)end end
            table.sort(nums)
            if #nums>0 then local n={};for i,v in ipairs(nums)do n[i]=tostring(v)end;return n end
        end
        if m=="Christmas"or m=="Event"then return {"1","2","3","4","5"} end
        return {"1","2","3","4","5","6"}
    end
    local function modeElevators(m)
        local folder=scanElevators()
        local out={}
        for _,name in ipairs(elevators)do
            local obj=folder and folder:FindFirstChild(name)
            if elevatorKind(name,obj)==m then table.insert(out,name)end
        end
        if #out==0 then
            if m=="Christmas Endless"then return {"S1_EventEndless","S2_EventEndless","S3_EventEndless","S4_EventEndless"}
            elseif m=="Christmas"or m=="Event"then return {"S1_Event","S1_Event_2","S2_Event","S2_Event_2","S3_Event","S3_Event_2","S4_Event","S4_Event_2"}
            elseif m=="Endless"then return {"S1_Endless","S2_Endless","S3_Endless","S4_Endless"} end
            return {"S1_1","S1_2","S2_1","S2_2","S3_1","S3_2","S4_1","S4_2"}
        end
        return out
    end
    scanElevators()
    C.Drop(lobby,"Mode","Mode",{"Campaign","Endless","Christmas","Christmas Endless"},function(v)
        local g=modeGames(v);if not table.find(g,S.GameId)then S.GameId=g[1]end;if C.UI.GameId then C.Refresh(C.UI.GameId,g,S.GameId)end
        local n=modeNights(v,S.GameId);if not table.find(n,S.Night)then S.Night=n[1]end;if C.UI.Night then C.Refresh(C.UI.Night,n,S.Night)end
        local el=modeElevators(v);if not table.find(el,S.Elevator)then S.Elevator=el[1]end;if C.UI.Elevator then C.Refresh(C.UI.Elevator,el,S.Elevator)end
        C.Save()
    end)
    C.Drop(lobby,"Game","GameId",modeGames(S.Mode),function(v)
        local n=modeNights(S.Mode,v);if not table.find(n,S.Night)then S.Night=n[1]end;if C.UI.Night then C.Refresh(C.UI.Night,n,S.Night)end
        C.Save()
    end)
    C.Drop(lobby,"Night","Night",modeNights(S.Mode,S.GameId))
    C.Drop(lobby,"Difficulty","Difficulty",difficulties)
    C.Drop(lobby,"Christmas Endless","EndlessModifier",modifiers)
    C.Drop(lobby,"Elevator","Elevator",modeElevators(S.Mode))
    local function touchPart(root,part)
        if not root or not root.Parent or not part or not part:IsA("BasePart")then return end
        if type(firetouchinterest)=="function"then
            pcall(function()firetouchinterest(root,part,0);task.wait(0.05);firetouchinterest(root,part,1)end)
        end
    end
    local function findChristmasPortal()
        local ok,tagged=pcall(function()return game:GetService("CollectionService"):GetTagged("EventPortal")end)
        if ok and type(tagged)=="table"then
            for _,p in ipairs(tagged)do
                if p:IsA("BasePart")and p:GetAttribute("Event")=="Christmas"and p:GetAttribute("ComingSoon")~=true then return p end
            end
        end
        local dec=workspace:FindFirstChild("Lobby")and workspace.Lobby:FindFirstChild("Decoration")
        local cl=dec and dec:FindFirstChild("ChristmasLobby")
        return cl and cl:FindFirstChild("Portal")
    end
    local function findBackPortal()
        local el=workspace:FindFirstChild("EventLobby")
        local tp=el and el:FindFirstChild("TP")
        local mdl=tp and tp:FindFirstChild("Model")
        return mdl and mdl:FindFirstChild("BackToLobby")
    end
    local function findChristmasEndlessPortal()
        local el=workspace:FindFirstChild("EventLobby")
        return el and el:FindFirstChild("ToEndless")
    end
    local function findChristmasEndlessBackPortal()
        local cel=workspace:FindFirstChild("ChristmasEndlessLobby")
        return cel and cel:FindFirstChild("Back_To_Lobby")
    end
    local function travelPortal(root,part,doneFn,label)
        if not part or not part:IsA("BasePart")or doneFn()then return end
        C.Status(label)
        touchPart(root,part)
        local deadline=os.clock()+1.5
        while H.Alive and not doneFn()and os.clock()<deadline do task.wait(0.1)end
        if H.Alive and root.Parent and not doneFn()then
            root.CFrame=part.CFrame+Vector3.new(0,2,0)
            touchPart(root,part)
            local d2=os.clock()+2.5
            while H.Alive and not doneFn()and os.clock()<d2 do task.wait(0.1)end
        end
    end
    function F.Join()
        assert(C.IsLobby,"Join from the lobby")
        local elevatorFolder=scanElevators()
        local list=modeElevators(S.Mode)
        local chosenName=S.Elevator
        local targetMode=(S.Mode=="Event")and "Christmas"or S.Mode
        if not chosenName or not (elevatorFolder and elevatorFolder:FindFirstChild(chosenName))or elevatorKind(chosenName,elevatorFolder and elevatorFolder:FindFirstChild(chosenName))~=targetMode then
            for _,name in ipairs(list)do
                if elevatorFolder and elevatorFolder:FindFirstChild(name)then chosenName=name;break end
            end
        end
        local elevator=elevatorFolder and chosenName and elevatorFolder:FindFirstChild(chosenName)
        assert(elevator,"Selected elevator is unavailable")
        assert(elevatorKind(chosenName,elevator)==targetMode,"Select an elevator for the chosen mode")
        local root=C.P.Character and C.P.Character:FindFirstChild("HumanoidRootPart");assert(root,"Character is not ready")
        if targetMode=="Christmas Endless"then
            if C.P:GetAttribute("InEvent")~="Christmas"then
                travelPortal(root,findChristmasPortal(),function()return C.P:GetAttribute("InEvent")=="Christmas"end,"Entering Christmas lobby")
            end
            if C.P:GetAttribute("EventArea")~="ChristmasEndlessLobby"then
                local dPortal=os.clock()+2.5
                while H.Alive and not findChristmasEndlessPortal()and os.clock()<dPortal do task.wait(0.1)end
                travelPortal(root,findChristmasEndlessPortal(),function()return C.P:GetAttribute("EventArea")=="ChristmasEndlessLobby"end,"Entering Christmas Endless lobby")
                task.wait(0.25)
            end
        elseif targetMode=="Christmas"then
            if C.P:GetAttribute("EventArea")=="ChristmasEndlessLobby"then
                travelPortal(root,findChristmasEndlessBackPortal(),function()return C.P:GetAttribute("EventArea")~="ChristmasEndlessLobby"end,"Returning to Christmas lobby")
            end
            if C.P:GetAttribute("InEvent")~="Christmas"then
                travelPortal(root,findChristmasPortal(),function()return C.P:GetAttribute("InEvent")=="Christmas"end,"Entering Christmas lobby")
            end
        else
            if C.P:GetAttribute("EventArea")=="ChristmasEndlessLobby"then
                travelPortal(root,findChristmasEndlessBackPortal(),function()return C.P:GetAttribute("EventArea")~="ChristmasEndlessLobby"end,"Returning to Christmas lobby")
                task.wait(0.5)
            end
            if C.P:GetAttribute("InEvent")=="Christmas"then
                travelPortal(root,findBackPortal(),function()return C.P:GetAttribute("InEvent")~="Christmas"end,"Returning to main lobby")
            end
        end
        if not elevator:FindFirstChild("Multipart")and H.Alive and root.Parent then
            local targetPos=elevator:GetPivot().Position
            pcall(function()C.P:RequestStreamAroundAsync(targetPos)end)
            local dStream=os.clock()+1.5
            while H.Alive and not elevator:FindFirstChild("Multipart")and os.clock()<dStream do task.wait(0.1)end
            if not elevator:FindFirstChild("Multipart")and H.Alive and root.Parent then
                root.CFrame=CFrame.new(targetPos+Vector3.new(0,4,0))
                local dMove=os.clock()+2.5
                while H.Alive and not elevator:FindFirstChild("Multipart")and os.clock()<dMove do task.wait(0.1)end
            end
        end
        local part=elevator:FindFirstChild("Multipart");assert(part,"Selected elevator is unavailable")
        local exit=elevator:FindFirstChild("Exit")
        if exit then root.CFrame=CFrame.new(exit.Position+Vector3.new(0,3,0));task.wait(0.25)end
        assert(H.Alive and root.Parent,"Character is no longer ready")
        root.CFrame=part.CFrame+Vector3.new(0,4,0)
        touchPart(root,part)
        F.StartedElevator=nil
        if S.AutoStartElevator and C.Remote("Main.Start")then
            local dStart=os.clock()+1.5
            while H.Alive and F.InElevator~=chosenName and(elevator:GetAttribute("PlayersInside")or 0)<1 and os.clock()<dStart do task.wait(0.1)end
            if H.Alive and not F.Teleporting and(F.InElevator==chosenName or(elevator:GetAttribute("PlayersInside")or 0)>=1)then
                F.StartedElevator=chosenName
                C.Fire("Main.Start",chosenName)
            end
        end
        C.Status("Entered "..chosenName.."; waiting for departure")
    end
    C.Toggle(lobby,"Auto Join","AutoJoin",function(on)if on then F.NextJoin=0;C.AutoExecute:Arm()end end)
    C.Toggle(lobby,"Auto Start Elevator","AutoStartElevator")
    C.Number(lobby,"Join Delay","JoinDelay",1,30)
    C.Toggle(lobby,"Auto Vote","AutoVote",function(on)if on then F.Voted=false;F.ModifierVotedRound=nil;F.NextVote=0 end end)
    C.Button(lobby,"Join Now","Join",F.Join)
    if C.IsMatch and C.Remote("Main.SkipWave")then C.Connect(C.Remote("Main.SkipWave").OnClientEvent,function(kind,flag,id)
        if kind=="Prompt"then F.SkipPrompt=id;F.NextSkip=os.clock()+S.SkipDelay
        elseif kind=="Voted"or kind=="Close"and(id==F.SkipPrompt or id==true or flag==true)then F.SkipPrompt=nil end
    end)end
    if C.IsLobby and C.Remote("Main.Exit")then C.Connect(C.Remote("Main.Exit").OnClientEvent,function(elevator,state)F.InElevator=elevator;F.Teleporting=state=="Teleporting";if not elevator or state=="Failed"then F.StartedElevator=nil end end)end
    function F.Vote()
        assert(C.IsMatch,"Vote inside a match")
        local vals=C.RS:FindFirstChild("Values")
        local ev=C.Value("Event")
        local isEndless=(C.Value("Endless")==true)or (S.Mode=="Endless")or (S.Mode=="Christmas Endless")
        local isChristmasEndless=(C.Value("Endless")==true and ev=="Christmas")or (C.Value("Endless")==nil and S.Mode=="Christmas Endless")
        if isChristmasEndless then
            local voteEnds=vals and vals:GetAttribute("ModifierVoteEnds")
            local roundKey=C.RoundKey and C.RoundKey()or "round"
            if voteEnds~=nil and F.ModifierVotedRound~=roundKey then
                local mod=(S.EndlessModifier=="Naughty"or S.EndlessModifier=="Nice")and S.EndlessModifier or "Nice"
                C.Fire("Main.ModifierVote",mod)
                F.ModifierVotedRound=roundKey
                F.Voted=true
                C.Status("Voted "..mod.." modifier")
            elseif vals and vals:GetAttribute("RunModifier")~=nil and voteEnds==nil then
                F.Voted=true
            end
            return
        end
        assert(C.Attr("Phase")=="GameWaiting","Vote before the night starts")
        if vals and vals:GetAttribute("MatchInfoRead")~=true and(os.clock()-F.Started)<8 then return end
        local pg=C.P and C.P:FindFirstChild("PlayerGui")
        local gs=pg and pg:FindFirstChild("GameSelection")
        local wf=gs and gs:FindFirstChild("WaitingFrame")
        if wf and wf.Visible and(os.clock()-F.Started)<10 then return end
        if gs and (not gs.Enabled or (gs:FindFirstChild("VotesFrame") and gs.VotesFrame:FindFirstChild("Chosen") and gs.VotesFrame.Chosen.Visible)) then
            F.Voted=true;return
        end
        local isChristmas=(ev=="Christmas")or((ev==nil or ev=="")and(S.Mode=="Christmas"or S.Mode=="Event"))
        local gameId=isEndless and "99"or tostring(S.GameId or (isChristmas and "800"or "1"))
        if not isEndless then
            if isChristmas and gameId~="800"and gameId~="801"then gameId="800"
            elseif not isChristmas and (gameId=="800"or gameId=="801")then gameId="1" end
        end
        local completed=C.Data()and C.Data().Completed or {}
        if not isEndless and gameId~="1"and gameId~="800"and #game:GetService("Players"):GetPlayers()<=1 then
            local prev=tonumber(gameId)and tostring(tonumber(gameId)-1)
            local prevCfg=prev and C.GameConfig and(C.GameConfig[prev]or C.GameConfig[tonumber(prev)])
            if prev and prevCfg and type(prevCfg.Nights)=="table"and not completed[prev.."_"..tostring(#prevCfg.Nights)]then
                gameId=isChristmas and "800"or "1"
            end
        end
        local cfg=C.GameConfig and (C.GameConfig[gameId]or C.GameConfig[tonumber(gameId)]or (isEndless and (C.GameConfig["Endless"]or C.GameConfig["99"]or C.GameConfig[99])))
        local night=tonumber(S.Night)or 1
        if cfg and type(cfg.Nights)=="table"then
            if not (cfg.Nights[night]or cfg.Nights[tostring(night)])then
                local fallback=nil
                for k in pairs(cfg.Nights)do
                    local n=tonumber(k)
                    if n and (not fallback or n<fallback)then fallback=n end
                end
                if fallback then night=fallback end
            end
        end
        if not isEndless and night>1 and #game:GetService("Players"):GetPlayers()<=1 and not completed[gameId.."_"..tostring(night-1)]then
            local unlocked=1
            for n=night-1,2,-1 do
                if completed[gameId.."_"..tostring(n-1)]then unlocked=n;break end
            end
            night=unlocked
        end
        local diff=table.find(difficulties,S.Difficulty)or 1
        C.Fire("Main.Vote",gameId,night,diff)
        F.Voted=true
    end
    local match=C.Section("Match","Match Control")
    C.Toggle(match,"Auto Game Speed","AutoSpeed")
    C.Drop(match,"Game Speed","Speed",{"1","1.5"},function()F.NextSpeed=0 end)
    C.Label(match,"GameSpeedStatus","Game speed follows the selected value when unlocked")
    C.Toggle(match,"Auto Skip","AutoSkip")
    C.Number(match,"Skip Delay","SkipDelay",0,10)
    C.Drop(match,"After Match","AfterMatch",{"Off","Replay","Lobby"})
    C.Number(match,"After Match Delay","AfterMatchDelay",0,30)
    C.Toggle(match,"Auto Sell All at Wave","AutoSellAtWave",function(on)if on then F.SoldWaveRound=nil end end)
    C.Input(match,"Sell at Wave","SellAtWave","e.g. 50",function()F.SoldWaveRound=nil end)
    local function getPlayAgain()
        if not C.P or type(C.P.FindFirstChild)~="function"then return nil end
        local pg=C.P:FindFirstChild("PlayerGui")
        local comp=pg and pg:FindFirstChild("Completed")
        return comp and comp:FindFirstChild("PlayAgain")or nil
    end
    local function clickPlayAgain(yes)
        local pa=getPlayAgain()
        if pa then
            if not pa.Visible then return false end
            local btn=pa:FindFirstChild(yes and "Yes"or "No")
            if btn then
                local fired=false
                if type(firesignal)=="function"then
                    fired=pcall(firesignal,btn.MouseButton1Click)
                end
                if not fired and type(getconnections)=="function"then
                    local ok,conns=pcall(getconnections,btn.MouseButton1Click)
                    if ok and type(conns)=="table"then
                        for _,conn in ipairs(conns)do
                            if conn then
                                if type(conn.Fire)=="function"then pcall(function()conn:Fire()end);fired=true
                                elseif type(conn.Function)=="function"then pcall(conn.Function);fired=true end
                            end
                        end
                    end
                end
            end
        end
        C.Fire("Main.PlayAgain.Event",yes)
        return true
    end
    function F.Restart()
        assert(C.IsMatch and H.Result,"Replay is available after the match ends")
        assert(not H.Recording and not C.Macro.Stopping,"Wait for the recording to save")
        if clickPlayAgain(true)then F.AfterSent=true;C.Status("Replay vote sent")end
    end
    C.Button(match,"Return to Lobby","Lobby",function()assert(C.IsMatch,"Already in the lobby");C.Fire("Main.Leave")end)
    C.Label(C.StatusSection,"Results","Waiting for a match result")
    function F.Result(won,rewards)
        if F.ResultSaved then return end;F.ResultSaved=true;F.ResultAt=os.clock();rewards=type(rewards)=="table"and rewards or {}
        local stats=S.Session;stats.Runs+=1;if won then stats.Wins+=1 else stats.Losses+=1 end
        local money=tonumber(rewards.Money)or 0;local elapsed=os.clock()-F.RoundStart
        stats.Coins+=money;stats.Snowflakes+=tonumber(rewards.Snowflakes)or 0;stats.Duration+=elapsed
        table.insert(stats.History,{Won=won,Map=C.Map(),Tokens=money,XP=rewards.XP,At=os.time()});while #stats.History>30 do table.remove(stats.History,1)end
        C.Save();setthreadidentity(8);C.UI.Results:UpdateName((won and "Victory"or "Defeat").." · Tokens +"..money)
        local map,wave=C.Map(),C.Attr("Wave")
        if C.ValidWebhook(S.Webhook)then C.Job("Result webhook",function()
            local wr=stats.Runs>0 and math.floor(stats.Wins*100/stats.Runs)or 0
            local who=(S.HideName or S.HideUser)and "Hidden"or("||"..C.P.DisplayName.."||")
            local rew={}
            local icons={Money="🪙",Tokens="🪙",Snowflakes="❄️",Souls="💎",XP="⭐",Exp="⭐"}
            for name,amount in pairs(rewards)do
                if type(amount)~="table"and tonumber(amount)~=0 then
                    table.insert(rew,(icons[tostring(name)]or"🎁").." +"..tostring(amount).." "..(name=="Money"and"Tokens"or tostring(name)))
                end
            end
            local d=C.Data()
            local desc=("```ansi\n%s\27[0m │ \27[35m%s\27[0m │ \27[36mWave %s\27[0m\n```"):format(won and"\27[1;32mVICTORY"or"\27[1;31mDEFEAT",tostring(map),tostring(wave))
            local fields={
                {name="👤 Player",value=who,inline=true},
                {name="⏱️ Clear Time",value=string.format("%dm %02ds",math.floor(elapsed/60),math.floor(elapsed%60)),inline=true},
                {name="🏆 Win Rate",value=string.format("%d%% (%dW/%dL)",wr,stats.Wins,stats.Losses),inline=true},
                {name="🎁 Rewards Earned",value=#rew>0 and table.concat(rew," · ")or"None",inline=false},
                {name="💼 Account Totals",value=("🪙 %s Tokens · 💎 %s Souls · ❄️ %s Snowflakes"):format(tostring(d.Tokens or 0),tostring(d.TradingCurrency or 0),tostring(d.Snowflakes or d.EventCurrency or 0)),inline=false},
            }
            C.SendWebhook("Match Report · "..(won and"Victory"or"Defeat"),fields,won and 0x22C55E or 0xEF4444,{desc=desc,footer="Kromede Premium · Session #"..stats.Runs})
        end)end
    end
    local inventory=C.Section("Inventory","Towers")
    local lookup={}
    function F.Refresh()
        local profile=C.Data();local options={};lookup={}
        for id,u in pairs(profile.Towers or {})do local label=(u.Shiny and "Shiny "or "")..u.Name.." ["..id.."]";lookup[label]=id;table.insert(options,label)end
        table.sort(options);C.Refresh(C.UI.InventoryUnit,#options>0 and options or {"No units"},S.InventoryUnit)
        setthreadidentity(8);C.UI.InventoryInfo:UpdateName(#options.." units · Tokens "..tostring(profile.Tokens or 0))
    end
    C.Drop(inventory,"Unit","InventoryUnit",{"No units"});C.Label(inventory,"InventoryInfo","Loading inventory")
    C.Button(inventory,"Refresh Inventory","RefreshInventory",F.Refresh)
    local function selected()assert(not H.Recording and not H.Playing,"Stop recording/playback before changing loadout");return assert(lookup[S.InventoryUnit],"Select an inventory unit")end
    C.Button(inventory,"Equip","Equip",function()C.Fire("Towers.Equip",selected())end)
    C.Button(inventory,"Unequip","Unequip",function()C.Fire("Towers.Unequip",selected())end)
    local summon=C.Section("Lobby","Summon","Right")
    C.Drop(summon,"Summon Amount","CrateBatch",{"1","10"})
    C.Number(summon,"Token Budget (0 = no spending)","SummonBudget",0,100000)
    C.Number(summon,"Keep Tokens","SummonReserve",0,100000)
    C.Toggle(summon,"Auto Summon","AutoSummon",function(on)if on then S.SummonSpent=0;C.Save();if S.SummonBudget<=0 then C.Status("Set a Token Budget to start summoning")end end end)
    C.Number(summon,"Summon Delay","SummonDelay",1,30)
    local presents=C.Section("Inventory","Presents")
    local presentOptions={}
    local presentModule=C.RS.Configs:FindFirstChild("Presents")
    if presentModule then for id in pairs(C.Require(presentModule).Presents or {})do table.insert(presentOptions,id)end end
    table.sort(presentOptions);C.Drop(presents,"Present","Present",#presentOptions>0 and presentOptions or {"Unavailable"})
    C.Toggle(presents,"Auto Open","OpenPresent")
    local collect=C.Section("Lobby","Auto Claim","Right")
    C.Toggle(collect,"Auto Claim Daily","AutoClaimDaily")
    C.Toggle(collect,"Auto Claim Playtime Gifts","AutoClaimPlaytime")
    C.Toggle(collect,"Auto Redeem Codes","AutoRedeemCodes")
    local giftModule=C.RS.Configs:FindFirstChild("Gifts");local giftConfig=giftModule and C.Require(giftModule)or {}
    local dailyModule=C.RS.Configs:FindFirstChild("DailyRewards");local dailyConfig=dailyModule and C.Require(dailyModule)or {}
    local codesModule=C.RS.Configs:FindFirstChild("Codes");local codesConfig=codesModule and C.Require(codesModule)or {}
    local backoff={}
    local function claimOne(id,path,arg,confirmed)
        if os.clock()<(backoff[id]or 0)then return false end
        backoff[id]=os.clock()+30
        C.Collector.Requested+=1
        C.Fire(path,arg)
        local untilTime=os.clock()+2.5
        repeat
            if confirmed()then C.Collector.Confirmed+=1;return true end
            task.wait(0.1)
        until os.clock()>untilTime or not H.Alive
        return false
    end
    local function claimAll(key,path,field,config,ready,cast)
        local ids={};for id,cfg in pairs(config)do local n=tonumber(id);if n and ready(n,cfg)then table.insert(ids,{id=id,n=n})end end
        table.sort(ids,function(a,b)return a.n<b.n end)
        for _,entry in ipairs(ids)do
            if not H.Alive or not S[key]or not C.IsLobby then return end
            local function claimed()local got=C.Data()[field]or {};return got[entry.id]or got[tostring(entry.id)]end
            if not claimed()and claimOne(field..entry.n,path,cast(entry.id),claimed)then task.wait(0.6)end
        end
    end
    function F.Tick()
        local now=os.clock()
        if C.IsLobby and S.AutoStartElevator and F.InElevator and not F.Teleporting and F.StartedElevator~=F.InElevator and C.Remote("Main.Start")then F.StartedElevator=F.InElevator;C.Job("Start elevator",function()C.Fire("Main.Start",F.InElevator)end)end
        if C.IsLobby and S.AutoJoin and not F.Teleporting and not F.InElevator and now>=F.NextJoin then F.NextJoin=now+math.max(15,S.JoinDelay);C.Job("Join elevator",F.Join)end
        if C.IsMatch then
            if H.Result and not F.ResultSaved then F.Result(H.Result.Won,H.Result.Rewards)end
            local currentSpeed=C.Clock.Get();local speedUnlocked=C.Clock.Unlocked()
            setthreadidentity(8);C.UI.GameSpeedStatus:UpdateName("Current "..tostring(currentSpeed).."×"..(speedUnlocked and ""or " · 1.5× locked by the game"))
            local vals=C.RS:FindFirstChild("Values")
            local modVoteActive=vals and vals:GetAttribute("ModifierVoteEnds")~=nil and F.ModifierVotedRound~=(C.RoundKey and C.RoundKey()or "round")
            if (C.Attr("Phase")=="GameWaiting"or modVoteActive)and S.AutoVote and(modVoteActive or not F.Voted)and now>=(F.NextVote or 0)then F.NextVote=now+1.5;C.Job("Vote",F.Vote)end
            if C.Attr("Phase")=="GameActive"and S.AutoSpeed and now>=F.NextSpeed then F.NextSpeed=now+2;if C.Clock.Unlocked()and C.Clock.Get()~=(tonumber(S.Speed)or 1)then C.Fire("Main.Speed","Toggle")end end
            if S.AutoSkip and not C.Auto.Danger and F.SkipPrompt~=nil and now>=F.NextSkip then F.NextSkip=now+2;local id=F.SkipPrompt;C.Job("Auto skip",function()C.Fire("Main.SkipWave",true,id)end)end
            if C.Attr("Phase")=="GameActive"and S.AutoSellAtWave and not H.Recording then
                local sellWave=math.floor(tonumber(S.SellAtWave)or 0)
                local roundKey=C.RoundKey and C.RoundKey()or "round"
                if sellWave>=1 and (tonumber(C.Attr("Wave"))or 0)>=sellWave and F.SoldWaveRound~=roundKey then
                    F.SoldWaveRound=roundKey
                    if H.Playing and C.Macro and C.Macro.Cancel then C.Macro.Cancel()end
                    C.Job("Auto sell at wave",function()
                        local units=C.Units and C.Units()or {}
                        local sold=0
                        for _,u in ipairs(units)do
                            if not H.Alive or not C.IsMatch then return end
                            if u and u.UID then
                                C.Fire("Towers.Sell",u.UID)
                                sold+=1
                                task.wait(0.15)
                            end
                        end
                        C.Status("Sold "..tostring(sold).." units at wave "..tostring(sellWave))
                    end)
                end
            end
            if H.Result and not H.Recording and not C.Macro.Stopping and S.AfterMatch~="Off"and now>=(F.ResultAt or now)+S.AfterMatchDelay then
                local pa=getPlayAgain()
                local needsConfirm=F.AfterSent and S.AfterMatch=="Replay"and pa and pa.Visible and pa:FindFirstChild("Yes")and (pa.Yes.ImageTransparency or 0)>0.1
                if not F.AfterSent or needsConfirm then
                    if S.AfterMatch=="Lobby"then
                        if clickPlayAgain(false)then F.AfterSent=true;F.AfterLobbyAt=now;C.Status("Returning to lobby")end
                    else
                        F.Restart()
                    end
                elseif S.AfterMatch=="Lobby"and C.Value("TotalWaves")=="∞"and F.AfterLobbyAt and not F.LeaveFallback and now>=F.AfterLobbyAt+4 then
                    F.LeaveFallback=true;C.Fire("Main.Leave")
                end
            end
        end
        if not C.IsLobby then return end
        if S.AutoSummon and now>=F.NextSummon then
            F.NextSummon=now+math.max(1,S.SummonDelay);C.Job("Auto summon",function()
                local count=tonumber(S.CrateBatch);local cost=count==10 and 900 or 100
                if(count~=1 and count~=10)or S.SummonBudget<=0 or S.SummonSpent+cost>S.SummonBudget or(C.Data().Tokens or 0)-cost<S.SummonReserve then return end
                S.SummonSpent+=cost;C.Save();local before=C.Data().Tokens;C.Invoke("Summons.Hatch",count)
                local deadline=os.clock()+10;repeat task.wait(0.1)until(C.Data().Tokens or before)<before or os.clock()>deadline or not H.Alive
                if(C.Data().Tokens or before)>=before then S.AutoSummon=false;C.Sync=true;C.UI.AutoSummon:UpdateState(false);C.Sync=false;C.Save();C.Error("Summon","Outcome not confirmed; stopped")end
            end)
        end
        if S.OpenPresent and now>=F.NextPresent and(tonumber((C.Data().Presents or {})[S.Present])or 0)>0 then
            F.NextPresent=now+10;C.Fire("Misc.OpenPresent",S.Present,1)
        end
        if now<F.Next then return end;F.Next=now+5;F.Refresh()
        if S.AutoClaimDaily or S.AutoClaimPlaytime or S.AutoRedeemCodes then C.Job("Auto claim",function()
            local d=C.Data()
            if S.AutoClaimPlaytime then claimAll("AutoClaimPlaytime","Misc.FreeGift","FreeGifts",giftConfig,function(n,cfg)return type(cfg)=="table"and tonumber(cfg.Time)and(d.SessionTime or 0)>=cfg.Time end,tonumber)end
            if S.AutoClaimDaily then claimAll("AutoClaimDaily","Misc.Daily","DailyRewards",dailyConfig,function(n)return n<=(tonumber(d.DayStreak)or 0)end,tostring)end
            if not S.AutoRedeemCodes then return end
            local expires=type(codesConfig._expires)=="table"and codesConfig._expires or {}
            for code,reward in pairs(codesConfig)do
                if not H.Alive or not S.AutoRedeemCodes then return end
                local ends=type(code)=="string"and tonumber(expires[code])or 0
                local function redeemed()local c=C.Data().Codes or {};return c[code]or c[code:upper()]or c[code:lower()]end
                if type(code)=="string"and code:sub(1,1)~="_"and type(reward)=="table"and(ends<=0 or os.time()<ends)and not redeemed()then claimOne("Code"..code,"Misc.Codes",code,redeemed)end
            end
        end)end
    end
    F.Refresh();return F
end

local function installSession(C)
    local H,S,P=C.H,C.S,C.P
    local F={Name="Session",NextRejoin=0,Attempts=0};C.Session=F
    local run=game:GetService("RunService")
    local tp=game:GetService("TeleportService")
    local lighting=game:GetService("Lighting")
    local function parentGui()
        local parent
        if type(gethui)=="function"then pcall(function()parent=gethui()end)end
        return parent or game:GetService("CoreGui")
    end
    local session=C.Section("Session","Automation")
    C.Toggle(session,"Auto Execute","AutoExecute",function()C.AutoExecute:Arm()end)
    C.Toggle(session,"Auto Rejoin","AutoRejoin",function()F.Attempts=0 end)
    C.Number(session,"Rejoin Delay","RejoinDelay",1,120)
    C.Toggle(session,"Anti-AFK","AntiAFK")
    C.Connect(P.Idled,function()
        if S.AntiAFK then local ok,err=pcall(function()local user=game:GetService("VirtualUser");user:CaptureController();user:ClickButton2(Vector2.new())end);if not ok then H.Errors.AntiAFK=tostring(err)end end
    end)
    C.Connect(game:GetService("GuiService").ErrorMessageChanged,function(message)
        local text=tostring(message):lower()
        if text:find("disconnect",1,true)or text:find("connection",1,true)or text:find("kicked",1,true)then F.DisconnectedAt=F.DisconnectedAt or os.clock()end
    end)
    C.Connect(tp.TeleportInitFailed,function(player)
        if player==P then H.Queued=false;C.AutoExecute.Queued=false;F.NextRejoin=os.clock()+10;C.AutoExecute:Arm()end
    end)
    C.Connect(P.OnTeleport,function()
        H.QueuedAt=os.clock();if H.Queued then return end;H.Queued=true
        if H.Playing then C.Macro.Cancel()end;if H.Recording then C.Macro.StopRecord()end;pcall(C.Flush);C.AutoExecute:Arm()
    end)
    local moveKey="KromedeHubMove"
    local center,root,humanoid,point
    local function stopMove()
        run:UnbindFromRenderStep(moveKey)
        if humanoid and humanoid.Parent then pcall(function()humanoid:Move(Vector3.new(),false)end)end
        center=nil;root=nil;humanoid=nil
    end
    local function move(enabled)
        stopMove();if not enabled then return end
        run:BindToRenderStep(moveKey,201,function()
            if not H.Alive then stopMove();return end
            if H.Recording or H.Queued or table.find({"Victory","Defeat"},C.Attr("Phase"))then if humanoid then humanoid:Move(Vector3.new(),false)end;return end
            local character=P.Character;local model=character and character:FindFirstChildOfClass("Humanoid");local part=character and character:FindFirstChild("HumanoidRootPart")
            if not model or not part or model.Health<=0 or model.Sit then return end
            if root~=part then root=part;humanoid=model;center=part.Position;point=0 end
            local function delta()local angle=point*math.pi/4;local d=center+Vector3.new(math.cos(angle)*4,0,math.sin(angle)*4)-part.Position;return Vector3.new(d.X,0,d.Z)end
            local d=delta();if d.Magnitude<1 then point=(point+1)%8;d=delta()end
            model:Move(d.Magnitude>0.1 and d.Unit or Vector3.new(),false)
        end)
    end
    C.Toggle(session,"Move Around","MoveAround",move)
    local saved=setmetatable({},{__mode="k"})
    local function change(entries,object,key,value)
        entries[object]=entries[object]or {};if entries[object][key]==nil then entries[object][key]=object[key]end;object[key]=value
    end
    local function restore(entries)
        for object,props in pairs(entries)do for key,value in pairs(props)do pcall(function()object[key]=value end)end end;table.clear(entries)
    end
    local quality
    local function boostObject(object)
        if object:IsA("BasePart")then change(saved,object,"CastShadow",false)
        elseif object:IsA("ParticleEmitter")or object:IsA("Trail")or object:IsA("Beam")or object:IsA("PostEffect")or object:IsA("Fire")or object:IsA("Smoke")then change(saved,object,"Enabled",false)end
    end
    local function boost(enabled)
        if not enabled then restore(saved);if quality then pcall(function()settings().Rendering.QualityLevel=quality end);quality=nil end;return end
        if not quality then pcall(function()quality=settings().Rendering.QualityLevel;settings().Rendering.QualityLevel=Enum.QualityLevel.Level01 end)end
        change(saved,lighting,"GlobalShadows",false)
        task.spawn(function()
            for i,object in ipairs(workspace:GetDescendants())do if not H.Alive or not S.FPSBoost then return end;boostObject(object);if i%250==0 then task.wait()end end
            for i,object in ipairs(lighting:GetDescendants())do if not H.Alive or not S.FPSBoost then return end;boostObject(object);if i%250==0 then task.wait()end end
        end)
    end
    local display=C.Section("Session","Display","Right")
    C.Toggle(display,"FPS Boost","FPSBoost",boost)
    C.Connect(workspace.DescendantAdded,function(object)if S.FPSBoost then pcall(boostObject,object)end end)
    C.Connect(lighting.DescendantAdded,function(object)if S.FPSBoost then pcall(boostObject,object)end end)
    local names=setmetatable({},{__mode="k"})
    local function hideName(enabled)
        if not enabled then restore(names);return end
        local character=P.Character;if not character then return end
        for _,object in ipairs(character:GetDescendants())do
            if object:IsA("Humanoid")then change(names,object,"DisplayDistanceType",Enum.HumanoidDisplayDistanceType.None)
            elseif object:IsA("BillboardGui")then change(names,object,"Enabled",false)end
        end
    end
    C.Toggle(C.WebhookSection,"Hide Player Name","HideName",hideName)
    local texts=setmetatable({},{__mode="k"});local watched=setmetatable({},{__mode="k"});local concealSync=false
    local function conceal(object)
        if not S.HideUser or concealSync or not(object:IsA("TextLabel")or object:IsA("TextButton")or object:IsA("TextBox"))then return false end
        local original=object.Text;if type(original)~="string"or original==""then return false end
        local text=original
        for _,name in ipairs({P.Name,P.DisplayName})do if name and name~=""and text:find(name,1,true)then text=text:gsub(name:gsub("([^%w])","%%%1"),"Player")end end
        if text~=original then concealSync=true;change(texts,object,"Text",text);concealSync=false;return true end
        return false
    end
    local function watch(object)
        if not S.HideUser or watched[object]or not(object:IsA("TextLabel")or object:IsA("TextButton")or object:IsA("TextBox"))then return end
        if not conceal(object)then return end
        watched[object]=true;C.Connect(object:GetPropertyChangedSignal("Text"),function()conceal(object)end)
    end
    local playerGui=P:WaitForChild("PlayerGui")
    C.Connect(playerGui.DescendantAdded,watch)
    local function hideUser(enabled)
        if C.Window.SetUserInfoState then C.Window:SetUserInfoState(not enabled)end
        if not enabled then concealSync=true;restore(texts);concealSync=false;return end
        task.spawn(function()for i,object in ipairs(playerGui:GetDescendants())do if not H.Alive or not S.HideUser then return end;watch(object);conceal(object);if i%250==0 then task.wait()end end end)
    end
    C.Toggle(C.WebhookSection,"Hide User Info","HideUser",hideUser)
    C.Connect(P.CharacterAdded,function(character)
        C.Connect(character.DescendantAdded,function()if S.HideName then hideName(true)end end)
        if S.HideName then task.defer(function()if H.Alive then hideName(true)end end)end
    end)
    local touch=game:GetService("UserInputService").TouchEnabled and not game:GetService("UserInputService").KeyboardEnabled
    local function px(mobile,pc)return touch and mobile or pc end
    local rgb=Color3.fromRGB;local white,grey,green,red,purple=rgb(255,255,255),rgb(110,110,110),rgb(34,197,94),rgb(239,68,68),rgb(147,51,234)
    local function make(class,parent,props)local o=Instance.new(class);if o:IsA("GuiObject")then o.BorderSizePixel=0 end;for k,v in pairs(props)do o[k]=v end;o.Parent=parent;return o end
    local function round(o,r)make("UICorner",o,{CornerRadius=UDim.new(0,r)});return o end
    local function text(parent,value,size,color,props)
        local o=make("TextLabel",parent,{BackgroundTransparency=1,Text=value,TextSize=size,TextColor3=color,Font=Enum.Font.GothamBold,Size=UDim2.new(1,0,0,size+4),TextTruncate=Enum.TextTruncate.AtEnd})
        for k,v in pairs(props or {})do o[k]=v end;return o
    end
    local function row(parent,height,order,gap,axis)
        local o=make("Frame",parent,{BackgroundTransparency=1,Size=UDim2.new(1,0,0,height),LayoutOrder=order})
        make("UIListLayout",o,{FillDirection=axis or Enum.FillDirection.Horizontal,Padding=UDim.new(0,gap),SortOrder=Enum.SortOrder.LayoutOrder});return o
    end
    local function card(parent,size,order,tint)local o=round(make("Frame",parent,{BackgroundColor3=tint or rgb(12,12,12),Size=size,LayoutOrder=order}),8);make("UIStroke",o,{Color=rgb(28,28,28)});return o end
    local left,right=Enum.TextXAlignment.Left,Enum.TextXAlignment.Right
    local screen=make("ScreenGui",parentGui(),{Name="KromedeDashboard",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=2147483646,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
    local cover=make("Frame",screen,{Name="Cover",Size=UDim2.fromScale(1,1),BackgroundColor3=rgb(5,5,5),Visible=false})
    local dashboard=make("Frame",cover,{BackgroundTransparency=1,AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,px(10,40)),Size=px(UDim2.new(0.92,0,1,-56),UDim2.new(0,620,1,-120))})
    make("UIListLayout",dashboard,{Padding=UDim.new(0,px(5,10)),SortOrder=Enum.SortOrder.LayoutOrder})
    local D={}
    D.Name=text(dashboard,"",px(10,12),grey,{LayoutOrder=1})
    D.Uptime=text(dashboard,"",px(26,42),white,{LayoutOrder=2})
    local stats=row(dashboard,px(46,70),3,px(4,8))
    for i,item in ipairs({{"Runs",white},{"Wins",green,rgb(10,20,12)},{"Losses",red,rgb(22,10,10)},{"Win Rate",white}})do
        local box=card(stats,UDim2.new(0.25,-px(3,6),1,0),i,item[3])
        text(box,item[1],px(9,11),item[2],{Position=UDim2.fromScale(0,0.1)})
        D[item[1]]=text(box,"0",px(17,26),item[2],{Position=UDim2.fromScale(0,0.42)})
    end
    local run1=card(dashboard,UDim2.new(1,0,0,px(46,62)),4)
    D.Map=text(run1,"",px(11,13),white,{Position=UDim2.fromOffset(12,px(4,8)),Size=UDim2.new(0.65,-12,0,16),TextXAlignment=left})
    D.Wave=text(run1,"",px(11,13),purple,{Position=UDim2.new(0.65,0,0,px(4,8)),Size=UDim2.new(0.35,-12,0,16),TextXAlignment=right})
    local bar=round(make("Frame",run1,{BackgroundColor3=rgb(24,24,24),Position=UDim2.new(0,12,0,px(22,30)),Size=UDim2.new(1,-24,0,px(4,7))}),4)
    D.Bar=round(make("Frame",bar,{BackgroundColor3=purple,Size=UDim2.fromScale(0,1)}),4)
    D.Macro=text(run1,"",px(9,11),grey,{Position=UDim2.new(0,12,1,-px(17,21)),Size=UDim2.new(1,-24,0,14),TextXAlignment=left})
    local info=row(dashboard,px(78,106),5,px(4,8))
    for i,group in ipairs({{"REWARDS","Tokens","Snowflakes","Balance","Per hour"},{"STATUS","State","Anti-AFK","Webhook","Last"}})do
        local box=card(info,UDim2.new(0.5,-px(2,4),1,0),i);text(box,group[1],px(9,11),grey,{Position=UDim2.fromOffset(10,px(4,8)),TextXAlignment=left})
        for n=2,5 do
            local y=px(18,28)+(n-2)*px(14,18)
            text(box,group[n],px(10,12),grey,{Position=UDim2.fromOffset(10,y),Size=UDim2.new(0.4,-10,0,14),TextXAlignment=left})
            D[group[n]]=text(box,"-",px(10,12),white,{Position=UDim2.new(0.4,0,0,y),Size=UDim2.new(0.6,-10,0,14),TextXAlignment=right})
        end
    end
    local history=card(dashboard,UDim2.new(1,0,0,px(34,46)),6);text(history,"HISTORY",px(9,11),grey,{Position=UDim2.fromOffset(10,px(3,6)),TextXAlignment=left})
    local dots={};for i=1,30 do dots[i]=round(make("Frame",history,{Size=UDim2.new(1/30,-3,0,px(9,13)),Position=UDim2.new((i-1)/30,i==1 and 4 or 2,0,px(18,25)),Visible=false}),2)end
    local button=round(make("TextButton",cover,{Size=UDim2.fromOffset(170,px(30,38)),AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,-px(8,18)),Text="Restore screen",TextSize=13,Font=Enum.Font.GothamBold,BackgroundColor3=rgb(25,25,30),TextColor3=rgb(170,170,170)}),8)
    local function paint()
        local st=S.Session;local elapsed=math.max(0,os.time()-st.Started);local wave,maxWave=C.Attr("Wave"),tonumber(C.Attr("MaxWave"))or 0
        D.Name.Text=(S.HideUser or S.HideName)and "Player"or P.DisplayName
        D.Uptime.Text=string.format("%dh %02dm %02ds",elapsed//3600,(elapsed//60)%60,elapsed%60)
        D.Runs.Text=tostring(st.Runs);D.Wins.Text=tostring(st.Wins);D.Losses.Text=tostring(st.Losses);D["Win Rate"].Text=(st.Runs>0 and st.Wins*100//st.Runs or 0).."%"
        D.Map.Text=C.Map();D.Wave.Text="Wave "..wave..(maxWave>0 and "/"..maxWave or "");D.Bar.Size=UDim2.fromScale(maxWave>0 and math.clamp(wave/maxWave,0,1)or 0,1)
        local macro=S.Macros[S.Selected];D.Macro.Text=(H.Playing and "Playing step "..C.Macro.PlayStep.." · "or H.Recording and "Recording · "or "")..(macro and macro.Name or "No macro")
        D.Tokens.Text="+"..st.Coins;D.Snowflakes.Text="+"..st.Snowflakes;D.Balance.Text=tostring(C.Data().Tokens or 0);D["Per hour"].Text=tostring(math.floor(st.Coins*3600/math.max(elapsed,60)))
        D.State.Text=C.IsMatch and "In match"or "Lobby";D.State.TextColor3=C.IsMatch and green or grey
        D["Anti-AFK"].Text=S.AntiAFK and "On"or "Off";D.Webhook.Text=C.ValidWebhook(S.Webhook)and "Live"or "Off";D.Last.Text=H.Status
        for i,dot in ipairs(dots)do local result=st.History[i];dot.Visible=result~=nil;if result then dot.BackgroundColor3=result.Won and green or red end end
    end
    local rendering,windowState=false,nil
    local function overlay()
        local enabled=S.BlackScreen or S.Dashboard;cover.Visible=enabled;dashboard.Visible=S.Dashboard;if S.Dashboard then paint()end
        if enabled~=rendering then
            if enabled then windowState=C.Window:GetState();C.Window:SetState(false)
            elseif windowState~=nil then C.Window:SetState(windowState)end
            run:Set3dRenderingEnabled(not enabled);rendering=enabled
        end
    end
    C.Toggle(display,"Black Screen","BlackScreen",overlay)
    local dash=C.Section("Session","AFK Dashboard","Right")
    C.Toggle(dash,"AFK Dashboard","Dashboard",overlay)
    C.Connect(button.MouseButton1Click,function()
        S.BlackScreen=false;S.Dashboard=false;C.Sync=true;C.UI.BlackScreen:UpdateState(false);C.UI.Dashboard:UpdateState(false);C.Sync=false;C.Save();overlay()
    end)
    C.Label(dash,"SessionInfo","Session counters are saved automatically")
    C.Button(dash,"Reset Session","ResetSession",function()S.Session=C.NewSession();C.Save();if S.Dashboard then paint()end end)
    C.Button(session,"Unload Hub","Unload",function()H.Destroy()end)
    C.Button(session,"Export Debug","ExportDebug",function()
        local macros=0;for _ in pairs(S.Macros)do macros+=1 end
        local report={Game="Five Nights TD Legacy",Version=1,PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion,Universe=game.GameId,
            Phase=C.Attr("Phase"),Map=C.Map(),Status=H.Status,Errors=H.Errors,Macros=macros,Playing=H.Playing==true,
            Recording=H.Recording~=nil,Step=C.Macro.PlayStep,Checkpoint=S.RecordingDraft,
            Claims={Requested=C.Collector.Requested,Confirmed=C.Collector.Confirmed,Errors=C.Collector.Errors},
            AutoExec=S.AutoExecute,Session=S.Session,FileAPIs=C.FS,TeleportQueued=C.AutoExecute.Queued}
        local raw=C.HTTP:JSONEncode(report)
        if C.FS then writefile(C.Folder.."/debug.json",raw)end
        if type(setclipboard)=="function"then setclipboard(raw)end
        C.Status("Debug exported; webhook URL and account identity omitted")
    end)
    local lastDisplay=0
    function F.Tick()
        local now=os.clock()
        if S.AutoRejoin and F.DisconnectedAt and F.Attempts<3 and now>=math.max(F.DisconnectedAt+S.RejoinDelay,F.NextRejoin)then
            F.Attempts+=1;F.NextRejoin=now+20;C.Job("Auto rejoin",function()C.AutoExecute:Arm();tp:Teleport(105214520989640,P)end)
        end
        if now>=lastDisplay then
            lastDisplay=now+1
            if S.HideName then hideName(true)end
            local stats=S.Session;if S.Dashboard then paint()end;setthreadidentity(8)
            C.UI.SessionInfo:UpdateName(stats.Runs.." runs · "..stats.Wins.." wins · "..stats.Losses.." losses")
        end
    end
    table.insert(H.Cleanups,function()
        stopMove();if rendering then pcall(function()run:Set3dRenderingEnabled(true)end)end
        pcall(boost,false);pcall(hideName,false);pcall(hideUser,false);screen:Destroy()
    end)
    if S.MoveAround then move(true)end
    if S.FPSBoost then boost(true)end
    if S.HideName then hideName(true)end
    if S.HideUser then hideUser(true)end
    overlay();C.AutoExecute:Arm()
    return F
end

local function installMarket(C)
    local H,S,P,R=C.H,C.S,C.P,C.RS
    local TP=game:GetService("TeleportService")
    local PLAZA_NORMAL,PLAZA_PRO,LOBBY_ID=106807535573259,117956526339581,105214520989640
    local F={Name="Market",Listings={},Busy=false,Tried={},Sniped=0,Spent=0,LastSnipe="None",NextFetch=0,NextTp=0};C.Market=F

    local function disableMatchTeleports()
        local changed=false
        C.Sync=true
        for _,k in ipairs({"AutoJoin","AutoStartElevator","PlayMacro"})do
            if S[k]then S[k]=false;if C.UI[k]then pcall(function()C.UI[k]:UpdateState(false)end)end;changed=true end
        end
        if S.AfterMatch~="Off"then
            S.AfterMatch="Off";if C.UI.AfterMatch then pcall(function()C.UI.AfterMatch:UpdateSelection("Off")end)end;changed=true
        end
        C.Sync=false
        if C.Features and C.Features.InElevator then pcall(C.Fire,"Main.Exit");C.Features.InElevator=nil end
        if changed then C.Save()end
    end

    local function targetPlaceId()
        return S.MarketPlaza=="Pro"and PLAZA_PRO or PLAZA_NORMAL
    end

    local function inTargetPlaza()
        return game.PlaceId==targetPlaceId()
    end

    local function souls()
        local d=C.Data()
        return tonumber(type(d)=="table"and d.TradingCurrency)or 0
    end

    local function goToPlaza()
        disableMatchTeleports()
        local pid=targetPlaceId()
        local role=(S.MarketPlaza=="Pro")and"PlazaPro"or"PlazaNormal"
        if game.PlaceId==pid then C.Status("Already in "..S.MarketPlaza.." Trading Plaza");return end
        C.Save();C.AutoExecute:Arm()
        C.Status("Teleporting to "..S.MarketPlaza.." Trading Plaza...")
        local ok=pcall(C.Fire,"Plaza.Join",role)
        task.delay(3,function()
            if H.Alive and game.PlaceId~=pid then pcall(TP.Teleport,TP,pid,P)end
        end)
        if not ok then pcall(TP.Teleport,TP,pid,P)end
    end

    -- Build catalog of snipeable items (Towers + Presents + Items) and Enchants
    local itemCatalog,itemRarity={},{}
    local function addCatalog(name,rarity)
        if type(name)~="string"or name==""then return end
        if not itemRarity[name]then table.insert(itemCatalog,name);itemRarity[name]=tostring(rarity or"Common")end
    end
    for name,cfg in pairs(C.Config.Towers or{})do if type(cfg)=="table"then addCatalog(name,cfg.Rarity)end end
    local okP,presMod=pcall(C.Require,R.Configs:FindFirstChild("Presents"))
    if okP and type(presMod)=="table"and type(presMod.Presents)=="table"then
        for name,cfg in pairs(presMod.Presents)do if type(cfg)=="table"then addCatalog(name,cfg.Rarity)end end
    end
    local okI,itemMod=pcall(C.Require,R.Configs:FindFirstChild("Items"))
    if okI and type(itemMod)=="table"then
        for name,cfg in pairs(itemMod)do if type(cfg)=="table"then addCatalog(name,cfg.Rarity)end end
    end
    table.sort(itemCatalog)
    if #itemCatalog==0 then itemCatalog={"None"}end

    local enchantList={"Any"}
    local encFolder=R:FindFirstChild("Objects")and R.Objects:FindFirstChild("Enchants")
    if encFolder then
        for _,e in ipairs(encFolder:GetChildren())do table.insert(enchantList,e.Name)end
        table.sort(enchantList,function(a,b)if a=="Any"then return true end;if b=="Any"then return false end;return a<b end)
    end
    local rarityList={"Nightmare","Secret","Mythic","Epic","Rare","Uncommon"}

    local function updateLabel()
        if not C.UI.MarketInfo then return end
        local where=C.IsPlazaPro and"Pro Plaza"or(C.IsPlazaNormal and"Normal Plaza"or(C.IsLobby and"Lobby"or"Match"))
        C.UI.MarketInfo:UpdateName(("%s · Souls: %d\nListings: %d · Sniped: %d (Spent: %d)\nLast: %s"):format(
            where,souls(),#F.Listings,F.Sniped,F.Spent,F.LastSnipe
        ))
    end

    -- UI: Market Tab
    local left=C.Section("Market","Trading Plaza & Sniper","Left")
    C.Drop(left,"Trading Plaza","MarketPlaza",{"Normal","Pro"})
    C.Toggle(left,"Auto Plaza & Market Snipe","MarketSnipe",function(on)
        if on then
            disableMatchTeleports()
            C.AutoExecute:Arm()
            F.NextTp=0;F.NextFetch=0
            if not inTargetPlaza()then C.Job("Plaza TP",goToPlaza)end
        end
    end)
    C.Label(left,"MarketInfo","Souls: 0 · Listings: 0")

    local right=C.Section("Market","Snipe Filters & Budget","Right")
    C.Multi(right,"Target Items","MarketTargets",itemCatalog,false)
    C.Input(right,"Target Max Price (Souls)","MarketMaxPrice","e.g. 500")
    C.Toggle(right,"Shiny Only (Target Items)","MarketShinyOnly")
    C.Drop(right,"Required Enchant (Target)","MarketEnchant",enchantList)
    C.Multi(right,"Rarity Misprice Snipe","MarketRarities",rarityList,false)
    C.Input(right,"Rarity Max Price (Souls)","MarketRarityPrice","e.g. 50")
    C.Input(right,"Keep Minimum Souls","MarketKeepSouls","0")
    C.Input(right,"Max Buys (0 = Unlimited)","MarketMaxBuys","0")
    C.Number(right,"Refresh Interval (s)","MarketRefresh",1,15)
    C.Toggle(right,"Webhook on Snipe","MarketWebhook")

    local function num(v,def)return tonumber((tostring(v or""):gsub("[^%d%.]","")))or(def or 0)end

    local function matchesListing(item)
        if type(item)~="table"or item.Paused or not item.ID or not item.UserId then return false end
        if tonumber(item.UserId)==P.UserId then return false end
        local price=tonumber(item.Price)
        if not price or price<=0 then return false end
        local bal=souls()
        local keep=num(S.MarketKeepSouls,0)
        if bal-price<keep or bal<price then return false end
        local maxBuys=num(S.MarketMaxBuys,0)
        if maxBuys>0 and F.Sniped>=maxBuys then return false end
        -- 1. Specific Target Items check
        local tgtMax=num(S.MarketMaxPrice,0)
        if tgtMax>0 and type(S.MarketTargets)=="table"and S.MarketTargets[item.Name]and price<=tgtMax then
            if S.MarketShinyOnly and item.Shiny~=true then return false end
            if S.MarketEnchant~="Any"and tostring(item.Enchant or"")~=S.MarketEnchant then return false end
            return true,"Target"
        end
        -- 2. Rarity Misprice Snipe check
        local rarMax=num(S.MarketRarityPrice,0)
        if rarMax>0 and type(S.MarketRarities)=="table"and price<=rarMax then
            local rar=itemRarity[item.Name]
            if rar and S.MarketRarities[rar]then return true,"Rarity ("..rar..")"end
        end
        return false
    end

    local function scanAndBuy(list)
        if not S.MarketSnipe or not C.IsPlaza or F.Busy or type(list)~="table"then return end
        local now=os.clock()
        local cands={}
        for _,item in ipairs(list)do
            if item.ID and(F.Tried[item.ID]or 0)<now then
                local ok,why=matchesListing(item)
                if ok then table.insert(cands,{Item=item,Why=why})end
            end
        end
        if #cands==0 then return end
        table.sort(cands,function(a,b)return(tonumber(a.Item.Price)or 0)<(tonumber(b.Item.Price)or 0)end)
        F.Busy=true
        task.spawn(function()
            setthreadidentity(8)
            for _,c in ipairs(cands)do
                if not H.Alive or not S.MarketSnipe then break end
                local item=c.Item
                if not matchesListing(item)then continue end
                F.Tried[item.ID]=os.clock()+30
                local tag=(item.Shiny and"Shiny "or"")..tostring(item.Name)..(item.Enchant and(" ["..item.Enchant.."]")or"")
                C.Status(("Sniping %s for %d Souls..."):format(tag,item.Price))
                local ok,res=pcall(C.Invoke,"Market.Buy",item.UserId,item.ID,item.Price)
                if ok and res==true then
                    F.Sniped+=1;F.Spent+=item.Price;F.LastSnipe=tag.." ("..item.Price..")"
                    C.Status("Sniped "..F.LastSnipe)
                    if S.MarketWebhook and C.ValidWebhook(S.Webhook)then
                        local rar=itemRarity[item.Name]or tostring(item.Kind or"Item")
                        local col=item.Shiny and 0xFACC15 or(rar=="Secret"and 0xFF2E63 or(rar=="Nightmare"and 0xA855F7 or 0x22C55E))
                        local desc=("```ansi\n%s\27[35m%s\27[0m │ \27[32m%s\27[0m\n```"):format(item.Shiny and"\27[1;33m★ SHINY\27[0m │ "or"",tostring(item.Enchant or"No Enchant"),rar)
                        C.Job("Snipe webhook",function()
                            C.SendWebhook("⚡ SNIPED · "..tag,{
                                {name="💸 Paid",value=tostring(item.Price).." Souls",inline=true},
                                {name="💰 Souls Left",value=tostring(souls()).." Souls",inline=true},
                                {name="🏷️ Seller",value="@"..tostring(item.Seller or"?"),inline=true},
                                {name="📦 Session Snipes",value=("%d items (%d Souls)"):format(F.Sniped,F.Spent),inline=true},
                            },col,{ping=true,desc=desc,author="Market Snipe · "..c.Why,footer="Kromede Market Sniper · "..(C.IsPlazaPro and"Pro"or"Normal").." Plaza"})
                        end)
                    end
                    updateLabel()
                    task.wait(0.35)
                end
            end
            F.Busy=false
        end)
    end

    if C.IsPlaza then
        local upd=C.Remote("Market.Update")
        if upd then
            C.Connect(upd.OnClientEvent,function(list)
                if type(list)=="table"then
                    F.Listings=list
                    updateLabel()
                    scanAndBuy(list)
                end
            end)
        end
    end

    if S.MarketSnipe then disableMatchTeleports()end

    function F.Tick()
        local now=os.clock()
        if S.MarketSnipe then
            if S.AutoJoin or S.AutoStartElevator or S.PlayMacro or S.AfterMatch~="Off"then disableMatchTeleports()end
            if not inTargetPlaza()then
                if now>=F.NextTp then F.NextTp=now+15;C.Job("Auto Plaza TP",goToPlaza)end
                return
            end
            if now>=F.NextFetch then
                F.NextFetch=now+math.max(1,tonumber(S.MarketRefresh)or 3)
                C.Job("Market fetch",function()
                    local ok,res=pcall(C.Invoke,"Market.Get")
                    if ok and type(res)=="table"then
                        F.Listings=res
                        updateLabel()
                        scanAndBuy(res)
                    end
                end)
            end
        else
            updateLabel()
        end
    end
    updateLabel()
    return F
end

local function startHub()
    assert(game.GameId==10787596341,"Unsupported Five Nights TD Legacy universe")
    for _,key in ipairs({"KromedeActive","KeroHubActive"})do local old=shared[key];if type(old)=="table"and old.Destroy then pcall(old.Destroy)end end
    local P=game:GetService("Players").LocalPlayer
    local R=game:GetService("ReplicatedStorage")
    local HTTP=game:GetService("HttpService")
    local H={Alive=true,Ready=false,Links={},Cleanups={},UI={},Errors={},Jobs={},Serial=0,Status="Loading"}
    local C={H=H,P=P,RS=R,HTTP=HTTP,UI=H.UI,Modules={},Sync=false,IsLobby=game.PlaceId==105214520989640,IsMatch=game.PlaceId==101431280897474,IsPlazaNormal=game.PlaceId==106807535573259,IsPlazaPro=game.PlaceId==117956526339581,IsPlaza=(game.PlaceId==106807535573259 or game.PlaceId==117956526339581),CacheUnits={},ObservedUnits={}}
    shared.KromedeActive=H;shared.KeroHubActive=H;H.Context=C
    function C.Copy(v)if type(v)~="table"then return v end;local out={};for k,x in pairs(v)do out[k]=C.Copy(x)end;return out end
    function C.Finite(n)return type(n)=="number"and n==n and math.abs(n)<1e12 end
    function C.NewSession()return {Started=os.time(),Runs=0,Wins=0,Losses=0,Coins=0,Snowflakes=0,Duration=0,History={}}end
    local defaults={Version=1,Universe=10787596341,Game="Five Nights TD Legacy",Macros={},Mappings={},Selected="",NewName="",ReplayModes={Cash=true,Wave=true},PlayMacro=false,
        Mode="Campaign",GameId="1",Night="1",Difficulty="Easy",EndlessModifier="Nice",AutoVote=false,AutoJoin=false,AutoStartElevator=false,Elevator="S1_1",AutoSpeed=false,Speed="1.5",AfterMatch="Off",AutoSellAtWave=false,SellAtWave="",
        InventoryUnit="",CrateBatch="1",AutoSummon=false,SummonBudget=0,SummonReserve=0,SummonSpent=0,OpenPresent=false,Present="",AutoClaimDaily=false,AutoClaimPlaytime=false,AutoRedeemCodes=false,ImportLink="",
        JoinDelay=3,SummonDelay=5,AutoSkip=false,SkipDelay=0,AfterMatchDelay=2,
        AutoExecute=false,AutoRejoin=false,RejoinDelay=8,AntiAFK=false,MoveAround=false,FPSBoost=false,HideName=false,HideUser=false,Dashboard=false,BlackScreen=false,
        AutoAI=false,AutoSmart=false,AutoManual=false,AutoOrder="Best Value",AutoLast=true,AutoDistance=10,AutoWidth=15,AutoUpgrade=true,AutoShow=false,AutoUnit="",AutoUnits={},AutoSpots={},AutoPresets={},AutoPreset="",AutoPresetName="",
        MarketPlaza="Normal",MarketSnipe=false,MarketTargets={},MarketMaxPrice="500",MarketShinyOnly=false,MarketEnchant="Any",MarketRarities={},MarketRarityPrice="50",MarketKeepSouls="0",MarketMaxBuys="0",MarketRefresh=3,MarketWebhook=true,WebhookPingId="",
        Webhook="",Session=C.NewSession()}
    C.Folder="Kromede/FNTLegacy/"..P.UserId;C.File=C.Folder.."/config.json"
    C.FS=type(readfile)=="function"and type(writefile)=="function"and type(isfile)=="function"
    local S=C.Copy(defaults)
    local loadFile=C.FS and(isfile(C.File)and C.File or(isfile(C.Folder.."/state.json")and C.Folder.."/state.json"or nil))or nil
    if loadFile then
        local saved=HTTP:JSONDecode(readfile(loadFile));assert(type(saved)=="table"and saved.Version==1 and saved.Universe==10787596341,"Unknown Legacy settings format; original preserved")
        for k,v in pairs(saved)do S[k]=v end
        for k,v in pairs(defaults)do if type(S[k])~=type(v)then S[k]=C.Copy(v)end end
    end
    for k,v in pairs(C.NewSession())do if type(S.Session[k])~=type(v)then S.Session[k]=v end end
    for i,r in ipairs(S.Session.History)do if type(r)~="table"then S.Session.History[i]={Won=r=="W"}end end
    if S.AutoCollect then S.AutoClaimDaily=true;S.AutoClaimPlaytime=true;S.AutoRedeemCodes=true end;S.AutoCollect=nil
    if S.AfterMatch=="Next"then S.AfterMatch="Replay"end
    if S.Mode=="Event"then S.Mode="Christmas"end
    if S.EndlessModifier~="Naughty"and S.EndlessModifier~="Nice"then S.EndlessModifier="Nice"end
    C.S=S
    function C.Flush()if C.FS then if type(makefolder)=="function"then local acc="";for part in C.Folder:gmatch("[^/\\]+")do acc=acc==""and part or(acc.."/"..part);pcall(makefolder,acc)end end;local raw=HTTP:JSONEncode(S);writefile(C.File,raw);assert(readfile(C.File)==raw,"Settings save verification failed")end end
    function C.Save()local ok,err=pcall(C.Flush);if not ok then H.Errors.Storage=tostring(err)end;return ok end
    function C.Status(value)setthreadidentity(8);H.Status=tostring(value);if C.UI.Status then C.UI.Status:UpdateName(H.Status)end end
    function C.Error(key,err)
        local message=key..": "..(tostring(err):match("^[^\n]+")or "unknown error"):gsub("^[%w_]+:%d+: ","");H.Errors[key]=tostring(err):sub(1,1000);C.Status(message)
    end
    function C.Connect(signal,fn)local link=signal:Connect(function(...)if H.Alive then setthreadidentity(8);fn(...)end end);table.insert(H.Links,link);return link end
    function C.Leaving()return H.Queued==true and os.clock()-H.QueuedAt<45 end
    function C.Job(key,fn)if H.Jobs[key]or not H.Alive or C.Leaving()then return end;H.Jobs[key]=true;task.spawn(function()setthreadidentity(8);local ok,err=xpcall(fn,debug.traceback);H.Jobs[key]=nil;if not ok and H.Alive then C.Error(key,err)end end)end
    function C.Require(module)
        assert(module and module:IsA("ModuleScript"),"Required Legacy module unavailable")
        setthreadidentity(2);local ok,value=pcall(require,module);setthreadidentity(8);assert(ok,value);return value
    end
    C.Remotes=assert(R:FindFirstChild("Remotes"),"Legacy remotes unavailable")
    function C.Remote(path)local obj=C.Remotes;for name in path:gmatch("[^.]+")do obj=obj and obj:FindFirstChild(name)end;return obj end
    function C.Fire(path,...)local remote=assert(C.Remote(path),"Request unavailable: "..path);remote:FireServer(...)end
    function C.Invoke(path,...)local remote=assert(C.Remote(path),"Request unavailable: "..path);return remote:InvokeServer(...)end
    local modules=R:FindFirstChild("Modules");local pd=(modules and modules:FindFirstChild("PlayerData"))or R:FindFirstChild("PlayerData")
    C.Profile=C.Require(pd and pd:FindFirstChild("ClientState"))
    function C.Data()return C.Profile.GetData()end
    C.Config={Towers=C.Require(R.Configs:FindFirstChild("Towers"))}
    for _,cfg in pairs(C.Config.Towers)do cfg.Cost=tonumber(cfg.PlacePrice)end
    local gameOk,gameConfig=pcall(C.Require,R.Configs:FindFirstChild("Game"));if gameOk then C.GameConfig=gameConfig end
    if C.IsMatch then
        C.Clock=C.Require(R.Shared:FindFirstChild("GameSpeed"))
        C.Height=C.Require(modules and modules:FindFirstChild("TowerHeight"))
    end
    function C.Value(name)local values=R:FindFirstChild("Values");local value=values and values:FindFirstChild(name);return value and value.Value end
    function C.Attr(key)
        if key=="Phase"then
            if not H.Result and C.IsMatch then
                local gui=P.PlayerGui:FindFirstChild("Completed");local won=gui and gui:FindFirstChild("Won");local lost=gui and gui:FindFirstChild("Lost")
                if(won and won.Visible)or(lost and lost.Visible)then H.Result={Won=won and won.Visible==true,Rewards={}}end
            end
            if H.Result then return "GameEnded"end;if C.IsLobby then return "Lobby"end;return(tonumber(C.Value("Wave"))or 0)>0 and "GameActive"or "GameWaiting"
        end
        if key=="Wave"then return tonumber(C.Value("Wave"))or 0 end
        if key=="MaxWave"then return C.Value("TotalWaves")end
        if key=="GameSpeed"then return C.Clock and C.Clock.Get()or 1 end
        if key=="BaseHealth"then return C.Value("BaseHealth")end
        return C.Value(key)
    end
    function C.Cash()local value=P:FindFirstChild("Money");return value and tonumber(value.Value)or 0 end
    function C.Loadout()local out={};for id,u in pairs(C.Data().Towers or {})do if tonumber(u.Equipped)and u.Equipped>0 then out[u.Equipped]={Type=u.Name,InventoryId=id,Shiny=u.Shiny==true,Enchant=u.Enchant}end end;return out end
    local util=R:FindFirstChild("Shared")and R.Shared:FindFirstChild("Util");local statsOk,stats=pcall(C.Require,util and util:FindFirstChild("UnitStats"));if statsOk then C.UnitStats=stats end
    function C.Boost(entry,stat)return entry and C.UnitStats and tonumber(C.UnitStats.EnchantMultiplier(entry.Enchant,stat))or 1 end
    function C.Type(unit)return unit.Name end
    function C.Cost(unit)
        local cfg=C.Config.Towers[unit.Name];local up=cfg and cfg.Upgrades and cfg.Upgrades[unit.Level+1];local cost=up and tonumber(up.Price)
        if cost then for _,entry in pairs(C.Loadout())do if entry.Type==unit.Name then cost*=C.Boost(entry,"Cost");break end end end;return cost
    end
    function C.Units()local out={};for model,u in pairs(C.CacheUnits)do if model.Parent and u.Owner==P then table.insert(out,u)end end;return out end
    function C.Unit(uid)local u=C.CacheUnits[uid];return u and u.Model.Parent and u or nil end
    local layoutObject,layoutKey,layoutParts
    function C.MapOrigin()local map=assert(workspace:FindFirstChild("Map"),"Map is not ready");return map:GetPivot()end
    function C.ToMacroFrame(frame)return C.MapOrigin():ToObjectSpace(frame)end
    function C.ResolvePlacement(action)
        local frame=C.MapOrigin()*CFrame.new(table.unpack(action.Position))*CFrame.Angles(0,action.Rotation,0)
        local _,rotation=frame:ToOrientation();return {Position=frame.Position,Rotation=rotation}
    end
    function C.LayoutKey()
        local map=workspace:FindFirstChild("Map");if not map then return nil end
        local rows={};local geometry={};for _,name in ipairs({"TowerArea","Path"})do local group=map:FindFirstChild(name);if group then for _,p in ipairs(group:GetDescendants())do table.insert(geometry,p)end end end
        if #geometry==0 then geometry=map:GetDescendants()end
        if map==layoutObject and #geometry==layoutParts then return layoutKey end;layoutParts=#geometry
        local solid=false;for _,p in ipairs(geometry)do if p:IsA("BasePart")and p.CanCollide then solid=true;break end end
        for _,p in ipairs(geometry)do if p:IsA("BasePart")and(p.CanCollide or not solid)then
            local values={p:GetFullName():sub(#map:GetFullName()+1)}
            local numbers={C.ToMacroFrame(p.CFrame):GetComponents()};table.insert(numbers,p.Size.X);table.insert(numbers,p.Size.Y);table.insert(numbers,p.Size.Z)
            for _,n in ipairs(numbers)do table.insert(values,tostring(math.round(n*100)))end
            table.insert(rows,table.concat(values,","))
        end end
        if #rows==0 then return nil end;table.sort(rows)
        local hash=17;local raw=table.concat(rows,";");for i=1,#raw do hash=(hash*31+raw:byte(i))%2147483647 end
        layoutObject=map;layoutKey="relative-layout-"..tostring(hash);return layoutKey
    end
    function C.GameKey()if not C.IsMatch or((tonumber(C.Value("Wave"))or 0)<=0 and C.Cash()<=0)then return nil end;local layout=C.LayoutKey();if not layout then return nil end;local ev=C.Value("Event");local kind=(C.Value("Endless")and type(ev)=="string"and ev~=""and(ev.."Endless"))or(C.Value("Endless")and "Endless")or "Campaign";return kind.."|"..layout.."|"..tostring(C.Value("Difficulty"))end
    function C.Map()if not C.IsMatch then if C.P:GetAttribute("EventArea")=="ChristmasEndlessLobby"then return "Christmas Endless Lobby"end;return C.P:GetAttribute("InEvent")=="Christmas"and "Christmas Lobby"or "Lobby"end;local ev=C.Value("Event");local mod=C.RS:FindFirstChild("Values")and C.RS.Values:GetAttribute("RunModifier");if C.Value("Endless")and type(ev)=="string"and ev~=""then return ev.." Endless · "..tostring(mod or (({"Easy","Medium","Hard","Impossible","Nightmare"})[tonumber(C.Value("Difficulty"))or 1]or "Normal"))end;local kind=C.Value("Endless")and "Endless"or((type(ev)=="string"and ev~="")and ev or "Campaign");return kind.." · "..tostring(({"Easy","Medium","Hard","Impossible","Nightmare"})[tonumber(C.Value("Difficulty"))or 1]or "Unknown difficulty")end
    C.RoundSerial=0
    function C.RoundKey()return game.JobId..":"..tostring(C.RoundSerial)end
    C.UnitService={}
    function C.UnitService:PlaceUnit(name,placement)
        local map=assert(workspace:FindFirstChild("Map"),"Map is not ready")
        local area=assert(map:FindFirstChild("TowerArea"),"Placement areas are not ready")
        local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={area}
        local hit=assert(workspace:Raycast(placement.Position+Vector3.new(0,30,0),Vector3.new(0,-100,0),params),"Recorded position has no placement ground")
        local position=hit.Position+Vector3.new(0,C.Height.RootAboveFloor(name),0)
        C.Fire("Towers.SummonTower",name,CFrame.new(position)*CFrame.Angles(0,placement.Rotation,0));return true
    end
    function C.UnitService:UpgradeUnit(uid)C.Fire("Towers.Upgrade",uid);return true end
    function C.UnitService:DeleteUnit(uid)C.Fire("Towers.Sell",uid);return true end
    function C.UnitService:ChangeTargetMode(uid)C.Fire("Towers.Target",uid);return true end
    -- Auto Play adapter: how this game exposes its path, towers, enemies and placing ground
    C.Field={Cash=C.Cash,Units=function()local out={};for _,u in ipairs(C.Units())do table.insert(out,{UID=u.UID,Name=u.Name,Level=u.Level,Position=u.CFrame.Position,Model=u.Model})end;return out end}
    do
        local A=C.Field;local enemyPath=C.IsMatch and C.Require(modules and modules:FindFirstChild("EnemyPath"))
        local function map()return workspace:FindFirstChild("Map")end
        local function cast(origin,dir)
            local m=map();local area=m and m:FindFirstChild("TowerArea");if not area then return nil end
            local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;local list={area};for _,name in ipairs({"Paths","Path"})do table.insert(list,m:FindFirstChild(name))end;params.FilterDescendantsInstances=list
            local hit=workspace:Raycast(origin,dir,params);return hit and hit.Instance:IsDescendantOf(area)and hit.Position or nil
        end
        function A.Wave()return tonumber(C.Value("Wave"))or 0 end
        function A.Ready()
            if C.Attr("Phase")=="GameEnded"or not C.GameKey()then return false end
            for _,m in ipairs(workspace.Towers:GetChildren())do if m:GetAttribute("Owner")==P.UserId and not C.CacheUnits[m]then return false end end;return true
        end
        function A.MapId()return map()and C.LayoutKey()end
        function A.Key()local id=A.MapId();if not id then return nil end;local p=C.MapOrigin().Position;return id..("|%d|%d|%d"):format(p.X,p.Y,p.Z)end
        function A.ToWorld(p)return C.MapOrigin():PointToWorldSpace(p)end
        function A.ToLocal(p)return C.MapOrigin():PointToObjectSpace(p)end
        function A.Ground(p)return cast(p+Vector3.new(0,30,0),Vector3.new(0,-100,0))end
        A.Aim=cast
        function A.Paths()
            local m,out=map(),{};local many=m:FindFirstChild("Paths")
            for _,p in ipairs(many and many:GetChildren()or {m:FindFirstChild("Path")})do local ok,path=pcall(enemyPath.Get,p);if ok and path and #path.points>1 then table.insert(out,path.points)end end;return out
        end
        function A.MaxWave()return tonumber(C.Attr("MaxWave"))or 30 end
        function A.Base()return tonumber(C.Attr("BaseHealth"))end
        -- What the unit really does with its enchant and shiny, read again on every look
        local function levels(entry,cfg)
            local out,power,speed,range={},C.Boost(entry,"Damage")*(1+(C.Boost(entry,"Boss")-1)*0.2)*(entry.Shiny and C.UnitStats and C.UnitStats.ShinyDamage(true)or 1),C.Boost(entry,"Speed"),C.Boost(entry,"Range")
            for k,st in ipairs(cfg.Upgrades)do out[k]={Price=st.Price,Damage=(st.Damage or 0)*power,Cooldown=(st.Cooldown or 1)*speed,Range=(st.Range or cfg.Range or 10)*range,DamageBoost=st.DamageBoost and(C.UnitStats and C.UnitStats.Boost(st.DamageBoost,entry.Shiny)or st.DamageBoost)}end;return out
        end
        function A.Slots()
            local out={};for slot,entry in pairs(C.Loadout())do local cfg=C.Config.Towers[entry.Type]
                if cfg and cfg.Cost and(C.IsLobby or cfg.Upgrades and cfg.Upgrades[1])then table.insert(out,{Slot=slot,Name=entry.Type,Cost=cfg.Cost*C.Boost(entry,"Cost"),Max=tonumber(cfg.Max)or 3,Type=cfg.Type,Levels=cfg.Upgrades and levels(entry,cfg)})end
            end;table.sort(out,function(a,b)return a.Slot<b.Slot end);return out
        end
        -- Same rule as the game's own placing: the new tower's hitbox may not touch another tower's
        local sizes,misc,over={},C.IsMatch and C.Require(R.Configs:FindFirstChild("Misc")),OverlapParams.new();over.FilterType=Enum.RaycastFilterType.Include
        function A.Fits(slot,pos)
            local size=sizes[slot.Name]
            if not size then local ignore=R.Towers:FindFirstChild("Ignore");local model=ignore and ignore:FindFirstChild(slot.Name)or R.Towers:FindFirstChild(slot.Name);if not model then return true end;local _,box=model:GetBoundingBox();size=box*(tonumber(misc and misc.HitboxSize)or 0.75);sizes[slot.Name]=size end
            over.FilterDescendantsInstances={workspace:FindFirstChild("Towers")}
            for _,p in ipairs(workspace:GetPartBoundsInBox(CFrame.new(pos+Vector3.new(0,size.Y/2,0)),size,over))do if p.Name=="Hitbox"then return false end end;return true
        end
        function A.UpgradeCost(u)return C.Cost(u)end
        function A.Place(slot,pos)return C.UnitService:PlaceUnit(slot.Name,{Position=pos,Rotation=0})end
        function A.Upgrade(u)return C.UnitService:UpgradeUnit(u.UID)end
        function A.Enemies()
            local out={};local folder=workspace:FindFirstChild("Enemies");local lanes=C.Auto.Lanes or {}
            for _,e in ipairs(folder and folder:GetChildren()or {})do
                local ok,dist=pcall(enemyPath.Distance,e);local hum=e:FindFirstChildOfClass("Humanoid");local health=tonumber(e:GetAttribute("Health"))or(hum and hum.Health)
                local lane=tonumber(e:GetAttribute("Path"))or 1;if ok and C.Finite(dist)and health and health>0 and lanes[lane]then table.insert(out,{Dist=dist,Total=lanes[lane].Total,Lane=lane,Health=health,Speed=tonumber(e:GetAttribute("Speed"))or 5})end
            end;return out
        end
    end
    function C.Call(service,method,...)assert(service=="UnitService");return C.UnitService[method](C.UnitService,...)end
    function C.ValidWebhook(url)
        local host=type(url)=="string"and url:match("^https://([%w%.]+)/api/webhooks/%d+/[%w_%-]+$")
        return host~=nil and table.find({"discord.com","ptb.discord.com","canary.discord.com","discordapp.com"},host)~=nil
    end
    local function post(url,kind,body)
        local send=request or http_request or(type(syn)=="table"and syn.request);assert(type(send)=="function","Executor has no request API")
        local response=send({Url=url,Method="POST",Headers={["Content-Type"]=kind},Body=body})
        assert(response and tonumber(response.StatusCode)and response.StatusCode<300,"Webhook request failed");return response
    end
    local WEBHOOK_IMG="https://raw.githubusercontent.com/lansiey/keroitic/main/assets/kromede-webhook.png"
    function C.SendWebhook(title,fields,color,opts)
        assert(C.ValidWebhook(S.Webhook),"Enter a valid Discord webhook URL")
        local ping=(opts==true)or(type(opts)=="table"and opts.ping==true)
        local uid=ping and tostring(S.WebhookPingId or""):match("^%s*(%d+)%s*$")or nil
        local o=type(opts)=="table"and opts or{}
        local embed={
            author={name=o.author or"Kromede Hub · Five Nights TD Legacy",icon_url=WEBHOOK_IMG},
            title=title,
            description=o.desc,
            color=color or 0x9333EA,
            fields=fields,
            thumbnail={url=o.thumb or WEBHOOK_IMG},
            footer={text=o.footer or"Kromede Premium",icon_url=WEBHOOK_IMG},
            timestamp=os.date("!%Y-%m-%dT%H:%M:%SZ"),
        }
        local payload={username="Kromede",avatar_url=WEBHOOK_IMG,embeds={embed}}
        if uid then payload.content="<@"..uid..">";payload.allowed_mentions={users={uid}}end
        post(S.Webhook,"application/json",HTTP:JSONEncode(payload))
    end
    function C.SendFile(name,raw)
        assert(C.ValidWebhook(S.Webhook),"Enter a valid Discord webhook URL")
        local mark="KromedeMacroBoundary";local function part(head,body)return "--"..mark.."\r\nContent-Disposition: form-data; "..head.."\r\nContent-Type: application/json\r\n\r\n"..body.."\r\n"end
        local response=post(S.Webhook.."?wait=true","multipart/form-data; boundary="..mark,part('name="payload_json"',HTTP:JSONEncode({username="Kromede",content="Macro export"}))..part('name="files[0]"; filename="'..name..'"',raw).."--"..mark.."--\r\n")
        local ok,data=pcall(function()return HTTP:JSONDecode(response.Body)end);local file=ok and type(data)=="table"and data.attachments and data.attachments[1]
        if file and type(setclipboard)=="function"then setclipboard("[Kromede]"..file.url)end
    end
    local library=loadstring(game:HttpGet(LIBRARY_URL))()()
    local window=library:Window({Title="Kromede",Subtitle="Five Nights TD Legacy",Keybind=Enum.KeyCode.RightShift,AcrylicBlur=false,DisableAutoExecute=true})
    C.Window=window;H.Window=window;C.Tabs={};local group=window:TabGroup()
    for _,name in ipairs({"Lobby","Inventory","Match","Auto Play","Macro","Market","Webhook","Session"})do C.Tabs[name]=group:Tab({Name=name})end
    function C.Section(tab,title,side)return C.Tabs[tab]:Section({Name=title,Side=side or "Left"})end
    function C.Label(sec,key,text)local control=sec:Label({Text=text});C.UI[key]=control;return control end
    function C.Button(sec,text,key,fn)local control=sec:Button({Name=text,Callback=function()if H.Ready then C.Job(text,fn)end end});C.UI[key]=control;return control end
    function C.Toggle(sec,text,key,fn)local control=sec:Toggle({Name=text,Default=S[key]==true,Callback=function(value)if C.Sync or not H.Ready then return end;S[key]=value;C.Save();if fn then fn(value)end end});C.UI[key]=control;return control end
    function C.Input(sec,text,key,placeholder,fn)local control=sec:Input({Name=text,Default=tostring(S[key]or ""),Placeholder=placeholder or "",Callback=function(value)if C.Sync or not H.Ready then return end;S[key]=tostring(value):sub(1,4096);C.Save();if fn then fn(tostring(value))end end});C.UI[key]=control;return control end
    function C.Number(sec,text,key,min,max,fn)local control=sec:Slider({Name=text,Minimum=min,Maximum=max,Default=tonumber(S[key])or min,Precision=1,Callback=function(value)if C.Sync or not H.Ready then return end;S[key]=math.clamp(value,min,max);C.Save();if fn then fn(S[key])end end});C.UI[key]=control;return control end
    function C.Drop(sec,text,key,options,fn)
        if not table.find(options,S[key])then S[key]=options[1]end
        local control;control=sec:Dropdown({Name=text,Search=true,Options=options,Default=table.find(options,S[key])or 1,Callback=function(value)
            if C.Sync or not H.Ready or not table.find(control and control.Settings.Options or options,value)then return end;S[key]=value;C.Save();if fn then fn(value)end
        end});C.UI[key]=control;return control
    end
    function C.Multi(sec,text,key,options,required,fn)
        local selected={};for _,v in ipairs(options)do if S[key][v]then table.insert(selected,v)end end
        local control=sec:Dropdown({Name=text,Options=options,Multi=true,Required=required,Default=selected,Callback=function(value)if C.Sync or not H.Ready then return end;local out={};for _,v in ipairs(options)do if value[v]==true then out[v]=true end end;S[key]=out;C.Save();if fn then fn(out)end end});C.UI[key]=control;return control
    end
    function C.Refresh(control,options,selected)setthreadidentity(8);C.Sync=true;control:ClearOptions();control:InsertOptions(options);control:UpdateSelection(selected or options[1]);C.Sync=false end
    local status=C.Section("Match","Status","Right");C.StatusSection=status;C.Label(status,"Status","Loading");C.Label(status,"Match","Waiting for match state")
    local webhook=C.Section("Webhook","Discord Webhook");C.WebhookSection=webhook;C.Input(webhook,"Webhook URL","Webhook","https://discord.com/api/webhooks/...")
    C.Input(webhook,"Discord User ID","WebhookPingId","e.g. 123456789012345678")
    C.Button(webhook,"Test Webhook","TestWebhook",function()C.SendWebhook("Webhook Connected",{{name="👤 Player",value="||"..P.DisplayName.."||",inline=true},{name="📦 Tier",value="Kromede Premium",inline=true}},0x9333EA,{ping=true,desc="```ansi\n\27[1;32mONLINE\27[0m │ \27[35mFive Nights TD Legacy\27[0m\n```"})end)
    function H.Destroy()
        if not H.Alive then return end;if H.Recording and C.Macro then pcall(C.Macro.StopRecord,"Hub unloaded")end;pcall(C.Flush);H.Alive=false;H.Serial+=1
        for _,fn in ipairs(H.Cleanups)do pcall(fn)end;for _,link in ipairs(H.Links)do pcall(function()link:Disconnect()end)end;pcall(function()window:Unload()end)
    end
    H.Flush=C.Flush;window.onUnloaded(H.Destroy)
    C.AutoExecute=createAutoExecute(C)
    for _,installer in ipairs({installMacros,installFeatures,installAutoPlay,installSession})do table.insert(C.Modules,installer(C))end
    if type(C.Tabs)=="table"and C.Tabs.Market then table.insert(C.Modules,installMarket(C))end
    if C.IsMatch then
        local folder=workspace:WaitForChild("Towers",10);assert(folder,"Tower folder unavailable")
        local function track(model)
            local recording=H.Recording;if recording then C.Macro.Pending+=1 end
            task.spawn(function()
                local untilTime=os.clock()+5;repeat task.wait(0.05)until(model:GetAttribute("Owner")~=nil and(model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")))or not model.Parent or os.clock()>untilTime
                setthreadidentity(8)
                if model.Parent and model:GetAttribute("Owner")==P.UserId then
                    local function snapshot()
                        local previous=C.CacheUnits[model];local root=model:FindFirstChild("HumanoidRootPart")or model.PrimaryPart
                        if not root then return end
                        local value={UID=model,Model=model,Name=model.Name,Owner=P,Level=(tonumber(model:GetAttribute("Upgrade"))or 0)+1,TargetMode=model:GetAttribute("Priority")or "First",CFrame=root.CFrame}
                        C.CacheUnits[model]=value;C.ObservedUnits[model]=value
                        if C.OnUnitChanged then C.OnUnitChanged(previous and "Change"or "Place",value,previous)end
                    end
                    snapshot();C.Connect(model.AttributeChanged,snapshot)
                end
                if recording then C.Macro.Pending-=1 end
            end)
        end
        C.Connect(folder.ChildAdded,track)
        C.Connect(folder.ChildRemoved,function(model)local u=C.CacheUnits[model];if u and C.OnUnitChanged then C.OnUnitChanged("Sell",u,u)end;C.CacheUnits[model]=nil end)
        for _,model in ipairs(folder:GetChildren())do track(model)end
        C.Connect(C.Remote("Main.Completed").OnClientEvent,function(won,rewards)
            if type(won)~="boolean"then return end
            H.Result={Won=won,Rewards=rewards};if H.Recording then C.Macro.StopRecord("Match result")end
            C.Macro.Cancel();C.Features.Result(won,rewards)
        end)
        local wave=R.Values:FindFirstChild("Wave")
        C.Connect(wave.Changed,function(value)if value==1 then C.Features.RoundStart=os.clock()end;if value==0 then H.Result=nil;C.RoundSerial+=1;C.Features.ResultSaved=false;C.Features.ResultAt=nil;C.Features.Voted=false;C.Features.ModifierVotedRound=nil;C.Features.AfterSent=false;C.Features.AfterLobbyAt=nil;C.Features.LeaveFallback=nil;C.Features.SoldWaveRound=nil end end)
    end
    H.Ready=true;C.Status("Ready · Five Nights TD Legacy");C.Save();C.Tabs[C.IsMatch and "Match"or "Lobby"]:Select()
    if C.IsPlaza and type(C.Tabs)=="table"and C.Tabs.Market then C.Tabs.Market:Select()end
    task.spawn(function()while H.Alive do if C.Leaving()then task.wait(1);continue end;setthreadidentity(8);for _,module in ipairs(C.Modules)do setthreadidentity(8);if module.Tick then local ok,err=xpcall(module.Tick,debug.traceback);if not ok then C.Error(module.Name,err)end end end;setthreadidentity(8);C.UI.Match:UpdateName(C.Map().."\nWave "..tostring(C.Attr("Wave")).." · Cash "..C.Cash());task.wait(0.5)end end)
    return H
end

local ok,err=xpcall(startHub,debug.traceback)
if not ok then if shared.KromedeActive and shared.KromedeActive.Destroy then pcall(shared.KromedeActive.Destroy)end;error(err,0)end
