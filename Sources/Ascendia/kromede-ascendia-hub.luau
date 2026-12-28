-- Kromede Hub | Ascendia Online | KromedeUI
-- After a teleport it reloads from kromede-ascendia-hub.luau in the workspace, or from GitHub.
local LIBRARY_URL="https://raw.githubusercontent.com/lansiey/keroitic/main/KromedeUI.luau"
local UNIVERSE,FIRST_FLOOR=10766075166,99739404483021

local function createAutoExecute(C)
    local A={Queued=false}
    local boot=[==[
if not game:IsLoaded()then game.Loaded:Wait()end
if game.GameId~=10766075166 or shared.KromedeHubBooted then return end;shared.KromedeHubBooted=true
local players=game:GetService("Players");while not players.LocalPlayer do task.wait(0.1)end
local ok,saved=pcall(function()return game:GetService("HttpService"):JSONDecode(readfile("Kromede/Ascendia/"..players.LocalPlayer.UserId.."/config.json"))end)
if not ok or type(saved)~="table"or not(saved.AutoExecute or saved.AutoRejoin)then return end
game:GetService("ReplicatedStorage"):WaitForChild("Modules",60);task.wait(1);if shared.KromedeActive then return end
if isfile("kromede-ascendia-hub.luau")then assert(loadstring(readfile("kromede-ascendia-hub.luau"),"=KromedeHub"))();return end
assert(loadstring(game:HttpGet("https://raw.githubusercontent.com/lansiey/keroitic/main/Sources/Ascendia/kromede-ascendia-hub.luau"),"=KromedeHub"))()
]==]
    function A:Arm()
        if self.Queued or not(C.S.AutoExecute or C.S.AutoRejoin)then return self.Queued end
        self.LastError=nil;local queue=queue_on_teleport or queueonteleport or(type(syn)=="table"and syn.queue_on_teleport)
        if type(queue)~="function"then self.LastError="Executor has no teleport queue API"elseif not C.FS then self.LastError="Executor cannot read saved files"
        else local ok,err=pcall(queue,boot);self.Queued=ok;if not ok then self.LastError=tostring(err)end end
        if self.LastError then C.Error("Auto execute",self.LastError)end;return self.Queued
    end
    return A
end

local function installGame(C)
    local S,P,RS=C.S,C.P,C.RS
    local G={Name="Game",Events={},Mods={}};C.Game=G
    -- Game modules only answer on the game's own thread level.
    function C.Mod(path)local m=G.Mods[path];if m==nil then local at=RS.Modules;for n in path:gmatch("[^.]+")do at=at:WaitForChild(n,20)end;m=C.Require(at);G.Mods[path]=m end;return m end
    function C.Call(fn,...)setthreadidentity(2);local r=table.pack(pcall(fn,...));setthreadidentity(8);if not r[1]then C.H.Errors.Game=tostring(r[2]):sub(1,300)end;return table.unpack(r,1,r.n)end
    -- Sends one of the game's own requests and waits for the answer.
    function C.Ask(event,body)
        local ev=G.Events[event]
        if not ev then local done;task.spawn(function()setthreadidentity(2);local ok,e=pcall(function()return C.Mod("Packages.NetRay"):RegisterRequestEvent(event,{timeout=8})end);if ok then ev=e end;done=true end);while not done do task.wait()end;assert(ev,"Couldn't reach "..event);G.Events[event]=ev end
        local answer;local ok=C.Call(function()ev:Request(body):andThen(function(r)answer=type(r)=="table"and r or{ok=r==true}end):catch(function(e)answer={ok=false,message=tostring(e)}end)end)
        local began=os.clock();while ok and not answer and os.clock()-began<10 do task.wait(0.03)end;return answer or{ok=false,message="No answer"}
    end
    function C.D(...)local o=P:FindFirstChild("Data");for _,n in ipairs({...})do o=o and o:FindFirstChild(n)end;return o end
    function C.V(...)local o=C.D(...);return o and o:IsA("ValueBase")and o.Value or nil end
    function C.Level()return tonumber(C.V("Progression","Level"))or 1 end
    function C.Marks()return tonumber(C.V("Currencies","Marks"))or 0 end
    function C.Spare(cost)return C.Marks()-cost>=S.KeepMarks end
    function C.Need()return C.Mod("Data.Progression").GetRequiredExperience(C.Level())end
    function C.Now()return workspace:GetServerTimeNow()end
    function C.Me()local c=P.Character;local h=c and c:FindFirstChildOfClass("Humanoid");local r=c and c:FindFirstChild("HumanoidRootPart");if h and r and h.Health>0 then return c,h,r end end
    function C.Flat(a,b)return((a-b)*Vector3.new(1,0,1)).Magnitude end
    function C.Doing(text)C.Activity=text end
    function C.Menu()return P:GetAttribute("InCreator")==true or P:GetAttribute("InSlotMenu")==true or P:GetAttribute("ChoosingSlot")==true end
    function C.Floor()return C.Mod("Data.Progression").CurrentFloor end
    -- The dungeons sit far outside the open world on the same map.
    function C.Zone(at)local f=C.Floor();if f==1 and at.X>4790 and at.X<5840 and at.Z>-2540 and at.Z<-1450 then return"Azure"end;if f==1 and at.Z<-8800 then return"Cave"end;return(f==1 and at.Z<-4900 or f==2 and at.Z<-9000 and at.Z>-12900)and"Halls"or f==2 and at.Z<-9000 and"Igris"or"World"end
    -- Lazy's arena is walled off from the rest of floor 1. Walking into the gate on either side leads to the other.
    local gates={World={"WorldGate",Vector3.new(2267,18,852)},Azure={"ArenaGate",Vector3.new(5354,55,-1747.5)}}
    local function gate(zone)local g=gates[zone];local all=workspace:FindFirstChild("ArenaPortals");local m=all and all:FindFirstChild(g[1]);local face=m and m:FindFirstChild("PortalSurface",true);return face and Vector3.new(face.Position.X,m:GetPivot().Position.Y+5,face.Position.Z)or g[2]end
    function C.Gate(from,to)local a,b=C.Zone(from),C.Zone(to);if a~=b and gates[a]and(a=="Azure"or b=="Azure")then return gate(a),gate(a=="Azure"and"World"or"Azure")end end
    function C.Trip(from,to)local near,far=C.Gate(from,to);return near and C.Flat(from,near)+C.Flat(far,to)or C.Flat(from,to)end
    function C.Friend(p)local mine=P:GetAttribute("PartyId");if mine and mine~=""and p:GetAttribute("PartyId")==mine then return true end;G.Friends=G.Friends or{};if G.Friends[p.UserId]==nil then G.Friends[p.UserId]=false;task.spawn(function()local ok,v=pcall(P.IsFriendsWith,P,p.UserId);G.Friends[p.UserId]=ok and v end)end;return G.Friends[p.UserId]end
    function C.Prompt(p)if type(fireproximityprompt)=="function"then fireproximityprompt(p)else p:InputHoldBegin();task.wait(p.HoldDuration+0.15);p:InputHoldEnd()end end
    -- The game keeps one table per character that does the sprinting and dodging.
    function C.Body()
        local c=P.Character;if G.Body and rawget(G.Body,"Character")==c and rawget(G.Body,"janitor")then return G.Body end;if not c or os.clock()<(G.NextBody or 0)or type(filtergc)~="function"then return end;G.NextBody=os.clock()+2
        for _,t in ipairs(filtergc("table",{Keys={"dodgeCooldownUntil","dodgeRequestPending"}},false)or{})do if rawget(t,"Character")==c then G.Body=t;return t end end
    end
    local function sprint(on)
        local b=C.Body();if not b then return end;if on then b.sprintWanted=true;if not b.sprintRequested and os.clock()>=(G.NextSprint or 0)then G.NextSprint=os.clock()+C.Jitter(0.3,0.4);C.Call(b.StartSprint,b)end
        elseif b.sprintWanted or b.sprintRequested then b.sprintWanted=false;C.Call(b.StopSprint,b)end
    end

    local M={Path=game:GetService("PathfindingService"):CreatePath({AgentRadius=2.2,AgentHeight=5,AgentCanJump=true,WaypointSpacing=9}),Points={},Index=1,Progress=os.clock()};C.Move=M
    local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
    local function skip()params.FilterDescendantsInstances={workspace:FindFirstChild("Alive"),P.Character,workspace:FindFirstChild("ClientVFX"),workspace:FindFirstChild("AttackRings")}end
    -- Height of the ground at a spot, or our own height while that part of the map isn't loaded.
    function C.Ground(x,z,from)local _,_,root=C.Me();local y=root and root.Position.Y or 0;skip();if not from and root and C.Flat(root.Position,Vector3.new(x,0,z))<140 and workspace:Raycast(root.Position+Vector3.new(0,6,0),Vector3.new(0,80,0),params)then from=y+8 end;local hit=workspace:Raycast(Vector3.new(x,(from or y)+(from and 0 or 250),z),Vector3.new(0,-900,0),params);return Vector3.new(x,hit and hit.Position.Y+3 or y,z),hit~=nil end
    -- Walks there and answers true once within reach. Has to be asked again and again, and stops by itself when nobody asks.
    function C.Walk(at,reach,why)
        local _,_,root=C.Me();if not root then return false end;if why then C.Doing(why)end
        local gap=C.Flat(root.Position,at);if not M.Air and gap<=reach and(reach>=20 or math.abs(root.Position.Y-at.Y)<=math.max(reach,14))then M.Goal=nil;M.Aim=nil;return true end
        if not M.Aim or not M.Goal or(M.Aim-at).Magnitude>25 or not M.Best or gap<M.Best-6 then M.Aim,M.Best,M.BestAt=at,gap,os.clock()end
        M.Goal={At=at,Reach=reach,Seen=os.clock()};return false
    end
    function C.Halt()M.Goal=nil;M.Aim=nil end
    function C.Stuck(at,time)
        -- No way there at all: say so at once, so another target gets picked instead of pushing into the wall.
        local n=M.NoWay;if n and os.clock()<n.Until and(n.At-at).Magnitude<26 and time>=5 then return true end;return M.Aim~=nil and(M.Aim-at).Magnitude<26 and os.clock()-M.BestAt>time
    end
    local function hop(human)if os.clock()>=(M.NextHop or 0)then M.NextHop=os.clock()+1;if human.FloorMaterial~=Enum.Material.Air then human:ChangeState(Enum.HumanoidStateType.Jumping)end end end
    local function clear(from,to)
        local dir=(to-from)*Vector3.new(1,0,1);if dir.Magnitude>70 or math.abs(to.Y-from.Y)>5 then return false end;skip()
        if workspace:Spherecast(from,1.4,dir,params)then return false end
        for d=8,dir.Magnitude,8 do local hit=workspace:Raycast(from+dir.Unit*d+Vector3.new(0,4,0),Vector3.new(0,-14,0),params);if not hit or hit.Material==Enum.Material.Water then return false end end;return true
    end
    M.Clear=clear
    -- Sidestepping in a fight: the walk itself stays out of it, and it ends by itself when nobody asks again.
    function M.Step(dir,fast,look)local s=M.Strafe;if not s or os.clock()>s.Until then s={};M.Strafe=s end;s.Dir,s.Until,s.Look=dir,os.clock()+0.3,look;if fast then M.Ran=true;sprint(true)elseif M.Ran then M.Ran=false;sprint(false)end end
    -- Spots where we ran into something are remembered for two minutes, and routes through them are thrown away.
    M.Bad={};local function blocked(a,b)
        for i=#M.Bad,1,-1 do local x=M.Bad[i];if os.clock()>x.Until then table.remove(M.Bad,i)else local d=(b-a)*Vector3.new(1,0,1);local t=d.Magnitude>0.1 and math.clamp(((x.At-a)*Vector3.new(1,0,1)):Dot(d)/d:Dot(d),0,1)or 0;if C.Flat(a+d*t,x.At)<x.Size and math.abs(a.Y-x.At.Y)<12 then return true end end end;return false
    end
    local function open(points,from)local last=from;for i=2,#points do if blocked(last,points[i].Position)then return false end;last=points[i].Position end;return true end
    -- Wedged in: the direction with the most room gets us out, whatever the path says.
    local function escape(root,human)
        skip();M.Fails=(M.Fails or 0)+1;if M.Dir then local at=root.Position+M.Dir*4;local known;for _,x in ipairs(M.Bad)do if C.Flat(x.At,at)<4 then known=x end end;if known then known.Size=math.min(known.Size+2,12);known.Until=os.clock()+120 else table.insert(M.Bad,{At=at,Size=2.5,Until=os.clock()+120});if #M.Bad>25 then table.remove(M.Bad,1)end end end;local best,room=nil,-1;local start=math.random(0,29);for i=0,11 do local dir=CFrame.Angles(0,math.rad(start+i*30),0).LookVector;local free=1e9;for _,up in ipairs({-1.2,1.5})do local hit=workspace:Spherecast(root.Position+Vector3.new(0,up,0),1,dir*18,params);free=math.min(free,hit and hit.Distance or 18)end;if M.LastOut and M.LastOut:Dot(dir)>0.8 then free*=0.4 end;if free>room then best,room=dir,free end end
        M.LastOut=best;M.Dash={Dir=best,Until=os.clock()+math.clamp(room/16,0.5,1.1)};hop(human)
    end
    -- Long walks go in hops; a blocked hop is retried shorter and to the sides straight away.
    local function plan(goal,root)
        local gap=C.Flat(goal.At,root.Position);M.Points,M.Index,M.Planned,M.PlanFor,M.Direct,M.Whole={},2,os.clock(),goal.At,nil,false
        if(M.Turn or 0)==0 and clear(root.Position,goal.At)and not blocked(root.Position,goal.At)then M.Direct=goal.At;M.Whole=true;return end
        local zone=C.Zone(root.Position);local whole=gap<=180 or zone=="Halls"or zone=="Cave";local dir=((goal.At-root.Position)*Vector3.new(1,0,1)).Unit;local tries=whole and{{gap,0},{math.min(gap*0.6,90),35},{math.min(gap*0.6,90),-35},{40,80},{40,-80},{35,130},{35,-130}}or{{150,0},{120,35},{120,-35},{70,0},{90,70},{90,-70},{60,110},{60,-110}};local spare
        for i,try in ipairs(tries)do
            local spot=root.Position+CFrame.Angles(0,math.rad(try[2]+(M.Turn or 0)),0)*dir*try[1];local at=i==1 and whole and goal.At or C.Ground(spot.X,spot.Z)
            local ok=pcall(M.Path.ComputeAsync,M.Path,root.Position,at);if ok and M.Path.Status==Enum.PathStatus.Success then local points=M.Path:GetWaypoints();if open(points,root.Position)then M.Points=points;M.Whole=i==1 and whole;return end;spare=spare or points end
        end
        if spare then M.Points=spare else M.Direct=goal.At end
    end
    -- How far the route ahead stays straight.
    local function lane(from,dir)
        if M.Direct then return C.Flat(M.Direct,from)end;local far=0
        for i=M.Index,#M.Points do local to=(M.Points[i].Position-from)*Vector3.new(1,0,1);if to.Magnitude>1 and to.Unit:Dot(dir)<0.985 or M.Points[i].Action==Enum.PathWaypointAction.Jump then break end;far=to.Magnitude end;return far
    end
    local function crowded(at)for _,m in ipairs(C.Combat and C.Combat.Mobs:GetChildren()or{})do local r=m:FindFirstChild("HumanoidRootPart");if r and(r.Position-at).Magnitude<60 and C.Combat.Alive(m)then return true end end;return false end
    -- Dashes only with every enemy far off, on straight, clear stretches, and leaves the stamina a fight needs.
    local function dash(root,dir,left)
        if not S.DashRun or left<0.45 or os.clock()<(M.NextDash or 0)or crowded(root.Position)then return end
        local far=lane(root.Position,dir);if far<26 then return end;M.NextDash=os.clock()+C.Jitter(0.08,0.18);local b=C.Body()
        if far>44 and left>0.6 and clear(root.Position,root.Position+dir*42)then
            local K=C.Mod("Controllers.Skills");local _,owned=C.Call(K.GetOwned);for _,id in ipairs({"ShadowStep","FeatherStep","MirageStep"})do if type(owned)=="table"and table.find(owned,id)then local _,cd=C.Call(K.GetCooldown,id);if(tonumber(cd)or 0)<=0 then C.Call(K.Cast,id);M.Dashes=(M.Dashes or 0)+1;M.NextDash=os.clock()+0.5;return end end end
        end
        if b and not b.dodgeRequestPending and os.clock()>=(b.dodgeCooldownUntil or 0)and root.CFrame.LookVector:Dot(dir)>0.96 and clear(root.Position,root.Position+dir*24)then C.Call(b.Dodge,b,"W");M.Dashes=(M.Dashes or 0)+1;M.NextDash=os.clock()+0.7 end
    end
    -- The game's own flight: race wings (double jump), or a mount that flies.
    function M.Wings()
        if P:GetAttribute("NoFlight")then return end;local n=tonumber(P:GetAttribute("Wings"))or 0;if n>0 then return"Wings",C.Mod("Data.Wings").Flight(n).Cruise end
        local owned=C.D("Mounts","Owned");for _,m in ipairs(owned and owned:GetChildren()or{})do local d=C.Mod("Data.Mounts").Get(m.Name);if d and d.Flight then return m.Name,d.Flight.Cruise end end
    end
    local function roof(at)skip();return workspace:Raycast(at+Vector3.new(0,4,0),Vector3.new(0,90,0),params)~=nil end
    -- The closest open sky around a covered spot.
    local function open_(at,most)for d=8,most,8 do for a=0,330,30 do local v=CFrame.Angles(0,math.rad(a),0).LookVector*d;local spot=C.Ground(at.X+v.X,at.Z+v.Z,at.Y+4);if math.abs(spot.Y-at.Y)<6 and not roof(spot)and clear(at,spot)then return spot end end end end
    local function drop(goal)local d=M.DropAt;if not d or(d.For-goal.At).Magnitude>2 or os.clock()>d.Until then local covered=roof(goal.At);local spot=covered and open_(goal.At,40);d={For=goal.At,At=spot or goal.At,Reach=spot and 5 or goal.Reach,Shut=covered and not spot,Until=os.clock()+3};M.DropAt=d end;return d end
    -- Where to push from here: over whatever is ahead, then down onto the spot. Second answer is true when it's time to touch down.
    function M.Steer(from,at,reach,speed)
        skip();local flat=(at-from)*Vector3.new(1,0,1);local gap=flat.Magnitude;local under=workspace:Raycast(from,Vector3.new(0,-600,0),params);local high=under and under.Distance or 600
        -- Below the spot, like under a bridge: out to open sky first, then straight up.
        if at.Y-from.Y>10 and gap<45 then
            local rise=at.Y-from.Y+16;local function shut(p)return workspace:Raycast(p,Vector3.new(0,rise,0),params)~=nil end;if not shut(from)and not workspace:Spherecast(from,2.5,Vector3.new(0,math.min(rise,20),0),params)then return Vector3.new(0,speed*0.8,0),false end
            for d=8,48,8 do for a=0,330,30 do local v=CFrame.Angles(0,math.rad(a),0).LookVector;if not shut(from+v*d)and not workspace:Spherecast(from,2.5,v*d,params)then return v*speed*0.5,false end end end
        end
        if gap<=math.max(reach*0.7,5)then return Vector3.new(0,-math.clamp(high,10,40),0),high<7 end
        -- Cruise above the highest thing on the way, treetops included, and only drift down slowly between them.
        local dir=flat.Unit;local crest=under and under.Position.Y or from.Y-30;for _,d in ipairs({12,28,46,66})do if d<gap+8 then local hit=workspace:Raycast(from+dir*d+Vector3.new(0,70,0),Vector3.new(0,-400,0),params);if hit then crest=math.max(crest,hit.Position.Y)end end end
        local top=math.max(at.Y+14,crest+(gap>60 and 15 or 9));M.Cruise=M.Cruise or from.Y;M.Cruise+=(top-M.Cruise)*(top>M.Cruise and 0.3 or 0.06);local rise=math.clamp((M.Cruise-from.Y)/22,-0.6,1)
        -- Something still in front: curve around the side with room, or climb if there is none.
        local look=math.clamp(gap,12,48);local way;for _,deg in ipairs({0,18,-18,36,-36,58,-58})do local turn=deg*(M.Veer or 1);local try=CFrame.Angles(0,math.rad(turn),0)*dir;if not workspace:Spherecast(from,3,(try+Vector3.new(0,math.max(rise,0),0)).Unit*look,params)then way=try;if deg~=0 then M.Veer=turn>0 and 1 or-1 end;break end end
        if not way then return Vector3.new(0,speed*0.8,0)+dir*speed*0.12,false end
        return(way+Vector3.new(0,rise,0)).Unit*speed*math.clamp(gap/40,0.35,1),false
    end
    local function winged()return C.Mod("Controllers.WingFlight").IsFlying()end
    -- The game writes the kind of flight here ("Fly"), and nothing at all on the ground.
    local function flying(c)return c:GetAttribute("WingFlying")~=nil or c:GetAttribute("MountFlying")~=nil or winged()end
    local function takeoff(how,human)
        M.NextAir=os.clock()+25;C.Doing("Taking off")
        if how=="Wings"then
            -- The second jump only counts while we still rise: once falling near the ground the game refuses it.
            local jump=game:GetService("UserInputService").JumpRequest;local air=Enum.Material.Air
            for _=1,3 do
                local t0=os.clock();while human.FloorMaterial==air and os.clock()-t0<1.5 do task.wait()end;human:ChangeState(Enum.HumanoidStateType.Jumping);t0=os.clock();repeat task.wait()until os.clock()-t0>0.17 and human.FloorMaterial==air or os.clock()-t0>0.5
                if type(firesignal)=="function"then firesignal(jump)else for _,l in ipairs(getconnections(jump))do l:Fire()end end;t0=os.clock();repeat task.wait()until flying(P.Character)or os.clock()-t0>0.5;if flying(P.Character)or not C.H.Alive then break end
            end
        else if C.V("Mounts","Equipped")~=how then C.Ask("Inventory",{Action="EquipMount",Id=how});task.wait(0.4)end;C.Call(C.Mod("Controllers.Skills").Cast,"MountConjuration")end
    end
    -- Nothing gets summoned, called off or cast while this is true.
    function M.InAir()local c=P.Character;return M.Air~=nil or c~=nil and flying(c)end
    local function land(c)M.NextAir,M.Settle=math.max(M.NextAir or 0,os.clock()+8),os.clock()+2.5;M.Air=nil;M.Push=nil;M.PlanFor=nil;if winged()then C.Call(C.Mod("Controllers.WingFlight").Stop)elseif c:GetAttribute("Mounted")==true then C.Travel.Dismount()end end
    -- True while we are in the air, or getting there.
    local function fly(goal,c,human,root,left)
        -- Already up when there is somewhere to go or something to fight: take that flight over. Any other flight is the player's own, so hands off.
        if not M.Air and not flying(c)then M.Ours=nil end
        if not M.Air and flying(c)then if not goal and not M.Ours and not C.Combat.Target or os.clock()<(M.Settle or 0)then return false end;local _,speed=M.Wings();M.Cruise=nil;M.Ours=true;M.Air={Speed=speed or 40,At=goal and goal.At or root.Position,Reach=goal and goal.Reach or 30,Since=os.clock()}end
        if not M.Air then
            if not S.FlyHigh or not goal or os.clock()<(M.NextAir or 0)or left<0.35 then return false end;local gap=C.Flat(goal.At,root.Position)
            if not(goal.At.Y-root.Position.Y>22 or gap>250 or gap>25 and C.Stuck(goal.At,7))or C.Now()-(tonumber(P:GetAttribute("LastCombatAt"))or 0)<5 then return false end
            local how,speed=M.Wings();if not how then M.NextAir=os.clock()+10;return false end;if drop(goal).Shut then M.NextAir=os.clock()+4;return false end
            if roof(root.Position)then local out=open_(root.Position,40);M.NextAir=os.clock()+(out and 0.3 or 4);if out then local d=(out-root.Position)*Vector3.new(1,0,1);M.Dash={Dir=d.Unit,Until=os.clock()+math.clamp(d.Magnitude/16,0.3,2.5)};M.NextAir=M.Dash.Until end;return false end
            M.Dir=nil;takeoff(how,human);local began=os.clock();repeat task.wait(0.1)until flying(c)or os.clock()-began>(how=="Wings"and 0.3 or 3);if not flying(c)then M.NextAir=os.clock()+4;return false end
            M.Cruise=nil;M.Ours=true;M.Air={Speed=speed,At=goal.At,Reach=goal.Reach,Since=os.clock()};M.Flights=(M.Flights or 0)+1
        end
        if not flying(c)then M.Air=nil;M.Push=nil;M.PlanFor=nil;return false end
        local a=M.Air;if goal then local d=drop(goal);a.At,a.Reach=d.At,d.Reach end;if not goal or left<0.1 or os.clock()-a.Since>120 then a.At,a.Reach=root.Position,30 end
        local push,down=M.Steer(root.Position,a.At,a.Reach,a.Speed);M.Push=push;if down then land(c)end;return true
    end
    -- Climbing by jumping: maps every ledge around us, finds a way up that our jumps can make, then runs it. Works on any cliff with footholds.
    local CELL,WIDE=2,96
    local function ledges(center,low,top)
        skip();local ray=RaycastParams.new();ray.FilterDescendantsInstances=params.FilterDescendantsInstances;ray.RespectCanCollide=true;local grid,casts={},0
        for ix=-WIDE,WIDE do for iz=-WIDE,WIDE do local x,z=center.X+ix*CELL,center.Z+iz*CELL;local y=top;local list={}
            for _=1,4 do local hit=workspace:Raycast(Vector3.new(x,y,z),Vector3.new(0,low-y,0),ray);casts+=1;if not hit then break end;local wet=hit.Material==Enum.Material.Water
                if wet or hit.Normal.Y>0.65 then table.insert(list,{X=ix,Z=iz,At=hit.Position,Wet=wet,Soil=hit.Instance:IsA("Terrain")})end;if hit.Instance:IsA("Terrain")then break end;y=hit.Position.Y-1.5 end
            if #list>0 then grid[ix*1000+iz]=list end;if casts>=1500 then casts=0;task.wait()end
        end end;return grid,ray
    end
    -- How far a running jump carries us when it has to end dy higher. The last part of it is kept as a margin.
    local function carry(human,speed,dy)local g=workspace.Gravity;local v=human.UseJumpPower and human.JumpPower or math.sqrt(2*g*human.JumpHeight);local left=v*v-2*g*(dy+0.5);return left>0 and speed*(v+math.sqrt(left))/g*(dy<-3 and 0.95 or 0.85)or 0 end
    local function search(from,goal,human,speed,off)
        local grid,ray=ledges(from+off,math.min(from.Y,goal.Y)-45,math.max(from.Y,goal.Y)+45);local heap,n={},0
        local function push(o,k)n+=1;local i=n;while i>1 do local up=i//2;if heap[up].K<=k then break end;heap[i]=heap[up];i=up end;heap[i]={O=o,K=k}end
        local function pop()local first=heap[1];local lastOne=heap[n];heap[n]=nil;n-=1;if n>0 then local i=1;while true do local s=i*2;if s>n then break end;if s<n and heap[s+1].K<heap[s].K then s+=1 end;if heap[s].K>=lastOne.K then break end;heap[i]=heap[s];i=s end;heap[i]=lastOne end;return first.O,first.K end
        -- Walking slides along a wall, a jump needs the room.
        local function free(a,b,jump)
            local y=math.max(a.At.Y,b.At.Y)+3.6;local p,q=Vector3.new(a.At.X,y,a.At.Z),Vector3.new(b.At.X,y,b.At.Z);if workspace:Raycast(a.At+Vector3.new(0,0.5,0),Vector3.new(0,y+1.5-a.At.Y,0),ray)then return false end
            return workspace:Spherecast(p,jump and 1.05 or a.Wet and a.G~=0 and 1.1 or 0.6,q-p,ray)==nil and workspace:Raycast(q,Vector3.new(0,b.At.Y+0.5-y,0),ray)==nil
        end
        -- Only the rim of a ledge is worth jumping from or onto; open ground is just walked.
        local function rim(o)if o.Rim==nil then local flat=0;for ax=-1,1 do for az=-1,1 do for _,b in ipairs(grid[(o.X+ax)*1000+o.Z+az]or{})do if math.abs(b.At.Y-o.At.Y)<1.6 then flat+=1;break end end end end;o.Rim=flat<9 end;return o.Rim end
        local start;for ix=-1,1 do for iz=-1,1 do for _,o in ipairs(grid[ix*1000+iz]or{})do local d=(o.At-from).Magnitude;if math.abs(o.At.Y-from.Y)<8 and(not start or d<start.D)then o.D=d;start=o end end end end;if not start then return end
        local gap=C.Flat(from,goal);local best,done
        local function wide(o)local n=0;for ax=-6,6,3 do for az=-6,6,3 do for _,b in ipairs(grid[(o.X+ax)*1000+o.Z+az]or{})do if math.abs(b.At.Y-o.At.Y)<4 then n+=1;break end end end end;return n>=20 end
        local reached,work={},os.clock();start.G=0;push(start,0)
        while n>0 do local o,k=pop();if not o.Done and o.G and k<=o.G then
            o.Done=true;table.insert(reached,o)
            -- Good enough: wide ground at the goal's height, or well past whatever stood in the way.
            if not o.Wet and math.abs(goal.Y-o.At.Y)<10 then local left=C.Flat(o.At,goal);if(left<15 or goal.Y-from.Y>12 and left<gap or left<gap-60)and wide(o)then best=o;done=true;break end end
            local far=rim(o)and not o.Wet and 9 or 1
            for ax=-far,far do for az=-far,far do local flat=math.sqrt(ax*ax+az*az)*CELL;if flat>0 and flat<=18 then for _,b in ipairs(grid[(o.X+ax)*1000+o.Z+az]or{})do if not b.Done then
                local dy=b.At.Y-o.At.Y;local near=flat<3;local cost,jump
                if near and dy<1.6 and dy>-4 then cost=flat*((b.Wet or o.Wet)and 2.5 or 1)
                elseif not o.Wet and not b.Wet and dy>-12 and dy<9 and(dy>0.8 or not near)and not(o.Soil and b.Soil and flat>6)then local g=o.G+flat+8+flat*flat*0.25+math.max(dy,0);if(not b.G or g<b.G)and rim(b)and flat<=carry(human,speed,math.max(dy,-8))then cost=g-o.G;jump=true end
                elseif o.Wet and near and dy<2.4 then cost=flat*3;jump=true end
                if cost and(not b.G or o.G+cost<b.G)and free(o,b,jump)then b.G,b.From,b.Jump=o.G+cost,o,jump;push(b,b.G)end
            end end end end end
            if os.clock()-work>0.005 then task.wait();work=os.clock()end
        end end
        -- Otherwise the best place it gets us to: wide open ground, closer to the goal or up at its height.
        local score;if not best then for _,o in ipairs(reached)do if not o.Wet and(C.Flat(o.At,goal)<gap-15 or goal.Y-from.Y>12 and o.At.Y>from.Y+7)then local s=math.abs(goal.Y-o.At.Y)*2+C.Flat(o.At,goal)*0.5+o.G*0.1;if(not score or s<score)and wide(o)then best,score=o,s end end end end
        if not best then return end;local list={};local o=best;while o do table.insert(list,1,{At=o.At,Jump=o.Jump,Wet=o.Wet});o=o.From end;return list,done
    end
    -- Narrow ledges can fall between the squares of the map, so a climb that didn't get there is looked at once more, shifted a little.
    function M.Route(from,goal,human,speed)
        local even=Vector3.new(math.round(from.X/2)*2-from.X,0,math.round(from.Z/2)*2-from.Z);local list
        for _,off in ipairs({even,even+Vector3.new(1,0,1),even+Vector3.new(1,0,0),even+Vector3.new(0,0,1)})do local try,done=search(from,goal,human,speed,off);list=list or try;if done then return try,true end;if goal.Y-from.Y<=12 or not C.H.Alive then break end end;return list,false
    end
    -- Runs the route. False when it fell off or something got in between; the next try starts from wherever we are.
    local function scale(goal,human,root)
        if not S.JumpClimb or os.clock()<(M.NextClimb or 0)then return false end;M.NextClimb=os.clock()+20;M.Dir=nil;C.Doing("Looking for a way up");local why=C.Activity
        local body=C.Body();local B=C.Mod("Data.Builds").SprintSpeedBonus;local speed=math.max(M.TopSpeed or 0,(body and body.baseWalkSpeed or 16)*(1+(body and body.Build and B[body.Build.Value]or 0.45))*1.07);local list=M.Route(root.Position-Vector3.new(0,3,0),goal.At,human,speed);if not list then M.NextClimb=os.clock()+15;M.Lost={At=goal.At,Until=os.clock()+60};return false end
        M.Climbs=(M.Climbs or 0)+1;M.ClimbPath=list;local c=P.Character;local hp=human.Health;if c:GetAttribute("Mounted")==true then C.Travel.Dismount();task.wait(0.6)end;local good=true
        local function live()return C.H.Alive and root.Parent and human.Health>0 and human.Health>hp*0.7 and not C.OnBreak()and not C.Menu()and M.Goal~=nil and os.clock()-M.Goal.Seen<2 and(M.Goal.At-goal.At).Magnitude<60 end
        local function flat(to)return(to-root.Position)*Vector3.new(1,0,1)end
        for i=2,#list do local to=list[i];local began=os.clock();C.Doing(("Climbing · %d of %d"):format(i-1,#list-1));M.ClimbAt=i
            if to.Jump then
                -- Stand on the take-off spot first, then run and jump in one go.
                local from=list[i-1].At;local off=flat(from);while live()and off.Magnitude>1.1 and os.clock()-began<1.2 do M.Dir=off.Unit;task.wait();off=flat(from)end
                sprint(true);local d=flat(to.At);local way=d.Magnitude>0.1 and d.Unit or root.CFrame.LookVector
                if C.Flat(from,to.At)>9 then
                    -- A long one: step back as far as the ledge allows and take a run-up.
                    local back;for step=1,8 do local hit=workspace:Raycast(from-way*step+Vector3.new(0,3,0),Vector3.new(0,-5,0),params);if not hit or math.abs(hit.Position.Y-from.Y)>1.2 or workspace:Raycast(from+Vector3.new(0,2,0),-way*(step+1),params)then break end;back=step end
                    if back then local spot=from-way*math.max(back-0.8,0.5);local t0=os.clock();local o=flat(spot);while live()and o.Magnitude>0.9 and os.clock()-t0<1.5 do M.Dir=o.Unit;task.wait();o=flat(spot)end end
                    local t0=os.clock();while live()and os.clock()-t0<1.2 do local o=flat(from);if o:Dot(way)<=0.1 then break end;local v=flat(to.At);M.Dir=v.Unit;task.wait()end
                end
                d=flat(to.At);M.Dir=d.Magnitude>0.1 and d.Unit or nil;if C.Flat(from,to.At)<=9 then task.wait(0.05)end;human:ChangeState(Enum.HumanoidStateType.Jumping);local up=os.clock();task.wait(0.12)
                while live()and os.clock()-up<1.7 do d=flat(to.At);M.Dir=d.Magnitude>0.7 and d.Unit or nil;if os.clock()-up>0.2 and human.FloorMaterial~=Enum.Material.Air then break end;task.wait()end
                if root.Position.Y<to.At.Y-0.5 or flat(to.At).Magnitude>5 then good=false end
            else
                sprint(list[i+1]==nil or not list[i+1].Jump);while live()and os.clock()-began<2.5 do local d=flat(to.At);if d.Magnitude<(list[i+1]and list[i+1].Jump and 1 or 1.8)then break end;M.Dir=d.Unit;if os.clock()-began>1 and human.FloorMaterial~=Enum.Material.Air then human:ChangeState(Enum.HumanoidStateType.Jumping);task.wait(0.3)end;task.wait()end
                if flat(to.At).Magnitude>4 then good=false end
            end
            if not good or not live()then good=false;break end
        end
        M.Dir=nil;M.ClimbAt=nil;M.NextClimb=os.clock()+(good and 6 or 1.5);if not good then M.Slips=(M.Slips or 0)+1;if M.Slips>=8 then M.Slips=0;M.NextClimb=os.clock()+60;M.Lost={At=goal.At,Until=os.clock()+60}end else M.Slips=0 end;M.BestAt=os.clock()-(good and 0 or 6);M.PlanFor=nil;M.Points={};M.Direct=nil;return true
    end
    -- Goes in after the game's own controls, but before the frame's physics are decided: any later and it is ignored.
    C.Connect(game:GetService("RunService").PreAnimation,function(dt)
        local c,human=C.Me();if not c then return end;if not M.Push then M.Glide=nil end
        if M.Push then local _,_,root=C.Me();local v=root:FindFirstChild("WingVelocity",true)or root:FindFirstChild("MountFlight",true);if v and v.Enabled then M.Glide=(M.Glide or v.VectorVelocity):Lerp(M.Push,1-math.exp(-(dt or 0.016)*3.5));v.VectorVelocity=M.Glide;local a=root:FindFirstChildWhichIsA("AlignOrientation",true);local f=M.Glide*Vector3.new(1,0,1);if a and f.Magnitude>6 then a.CFrame=CFrame.lookAt(Vector3.zero,f)end end;return end
        local look=M.Strafe and os.clock()<M.Strafe.Until and M.Strafe.Look;if look and look.Parent then
            local _,_,root=C.Me();local to=(look.Position-root.Position)*Vector3.new(1,0,1);if human.AutoRotate then human.AutoRotate=false;M.Turned=human end
            if to.Magnitude>0.5 and root.CFrame.LookVector:Dot(to.Unit)<0.995 then root.CFrame=root.CFrame:Lerp(CFrame.lookAt(root.Position,root.Position+to),1-math.exp(-(dt or 0.016)*14))end
        elseif M.Turned then if M.Turned.Parent then M.Turned.AutoRotate=P:GetAttribute("KiLocked")~=true end;M.Turned=nil end
        if M.Dash and os.clock()<M.Dash.Until then human:Move(M.Dash.Dir,false)elseif M.Strafe and os.clock()<M.Strafe.Until then local s=M.Strafe;s.Now=s.Now and s.Now:Dot(s.Dir)>-0.7 and s.Now:Lerp(s.Dir,0.18).Unit or s.Dir;human:Move(s.Now,false);M.Steered=true elseif M.Dir then human:Move(M.Dir,false);M.Steered=true elseif M.Steered then M.Steered=false;human:Move(Vector3.zero,false)end
    end)
    task.spawn(function()
        local last,since=nil,os.clock();local idleAt=0
        while C.H.Alive do
            task.wait(C.Jitter(0.04,0.05));setthreadidentity(8)
            local ok,err=pcall(function()
                if C.OnBreak()then M.Dir=nil;return end
                if os.clock()<idleAt then M.Dir=nil;return end
                local goal=M.Goal;local c,human,root=C.Me();if goal and os.clock()-goal.Seen>1 then M.Goal=nil;goal=nil end
                if root and root.Anchored then M.Dir=nil;M.Dash=nil;M.BestAt=os.clock();last,since=nil,os.clock();return end
                local max=c and c:GetAttribute("MaxStamina")or 100;local left=c and(c:GetAttribute("Stamina")or max)/max or 1
                if c and not C.Menu()and fly(goal,c,human,root,left)then last,since=nil,os.clock();return end
                if not goal or not c or C.Menu()then M.Dir=nil;if M.Moving or M.Ran and not(M.Strafe and os.clock()<M.Strafe.Until)then M.Moving,M.Ran=false,false;sprint(false)end;last,since=nil,os.clock();return end
                local gap=C.Flat(root.Position,goal.At);if gap<=goal.Reach*0.9 then M.Dir=nil;return end
                if not M.Moving or not M.PlanFor or(M.PlanFor-goal.At).Magnitude>math.max(4,gap*0.15)or not M.Direct and M.Index>#M.Points and os.clock()-M.Planned>0.4 then plan(goal,root)end
                M.Moving=true;local air=S.FlyHigh and M.Wings();local above=goal.At.Y-root.Position.Y>12
                -- On foot with no path up there: work out the climb before running at the wall.
                if M.Aim and gap>goal.Reach+4 and(not air and above and gap<=180 and not M.Whole or os.clock()-M.BestAt>(air and 14 or above and 4 or 7))and C.Now()-(tonumber(P:GetAttribute("LastCombatAt"))or 0)>3 and scale(goal,human,root)then last,since=nil,os.clock();return end
                local point=M.Points[M.Index]
                while point and C.Flat(point.Position,root.Position)<(math.abs(point.Position.Y-root.Position.Y)<9 and 4 or 1.5)do M.Index+=1;point=M.Points[M.Index]end
                if point and point.Action==Enum.PathWaypointAction.Jump and point.Position.Y>root.Position.Y-1 then hop(human)end
                local to=((point and point.Position or M.Direct or goal.At)-root.Position)*Vector3.new(1,0,1);M.Dir=to.Magnitude>0.1 and to.Unit or nil
                if human.FloorMaterial~=Enum.Material.Air and c:GetAttribute("Mounted")~=true and os.clock()>(M.NextDash or 0)+0.4 then local now=(root.AssemblyLinearVelocity*Vector3.new(1,0,1)).Magnitude;if now<=human.WalkSpeed*1.05 then M.TopSpeed=math.clamp(now,M.TopSpeed or 0,30)end end;M.Fast=gap-goal.Reach>(M.Fast and 3 or 6)and left>(M.Fast and 0.02 or 0.12);if c:GetAttribute("Mounted")~=true then sprint(M.Fast);if M.Fast and M.Dir and gap>30 then dash(root,M.Dir,left)end end
                if not last or C.Flat(root.Position,last)>5 then last,since=root.Position,os.clock();M.Progress=os.clock();M.Hopped=false;M.Moves=(M.Moves or 0)+1;if M.Moves>6 then M.Turn=0;M.Moves=0;M.LastOut=nil end;if C.MissChance(4)then idleAt=os.clock()+C.Jitter(0.3,1.2)end
                elseif os.clock()-since>1 and not M.Hopped then M.Hopped=true;hop(human);if M.Direct then M.Planned=0;M.PlanFor=nil;M.Turn=1 end
                elseif os.clock()-since>2.4 then escape(root,human);task.wait(M.Dash.Until-os.clock());M.Hopped=false;M.Points={};M.Moves=0;M.Turn=((M.Turn or 0)+50)%360;M.Direct=nil;M.PlanFor=nil;since=os.clock() end
            end)
            if not ok then C.H.Errors.Walk=tostring(err);task.wait(0.3)end
        end
    end)
    table.insert(C.H.Cleanups,function()M.Goal=nil;M.Dir=nil;if M.Turned and M.Turned.Parent then M.Turned.AutoRotate=true end;if(M.Air or M.Ours)and P.Character then land(P.Character)end;sprint(false);local _,h=C.Me();if h then h:Move(Vector3.zero,false)end end)
    return G
end

local function installCombat(C)
    local H,S,P=C.H,C.S,C.P
    local F={Name="Combat",Incoming={},Skill={},Counted=setmetatable({},{__mode="k"}),Skip=setmetatable({},{__mode="k"}),Parries=0,Dodges=0};C.Combat=F
    local guard=C.Section("Combat","Defence")
    C.Toggle(guard,"Auto Parry","AutoParry");C.Toggle(guard,"Auto Dodge","AutoDodge",nil,"Dodges what a parry can't stop");C.Toggle(guard,"Auto Defend","AutoDefend",nil,"Saves stamina for the next parry")
    C.Label(guard,"Learned","No attacks learned yet");C.Button(guard,"Forget Learned Timing","ForgetTiming",function()S.HitTimes={};C.Save();F.Say()end)
    C.Toggle(guard,"Heal Up Before a Boss","HealFirst");local fight=C.Section("Combat","Fighting","Right");C.Toggle(fight,"Use Skills","UseSkills");C.Number(fight,"Keep Stamina","KeepStamina",0,90,"%");C.Toggle(fight,"Use Power-Up Forms","UseForms",nil,"Heavenly Restriction and others, on bosses and tough enemies")
    C.Toggle(fight,"Circle While Fighting","Circle",nil,"Sidesteps around the enemy and backs off after a hard hit. Swords only");C.Toggle(fight,"Use a Bow for Everything","UseBow",function(v)if v then C.Set("UseStaff",false)end end,"Keeps your best bow on and buys arrows");C.Toggle(fight,"Use a Staff for Everything","UseStaff",function(v)if v then C.Set("UseBow",false)end end,"Keeps your best staff on. No arrows needed");C.Toggle(fight,"Kite","Kite",nil,"Keeps moving away while shooting. Bow and staff only");C.Number(fight,"Keep Distance","KiteGap",15,100," studs");C.Number(fight,"Shoot From","BowRange",30,190," studs");C.Toggle(fight,"Allow Bows and Staffs","AllowRanged");C.Toggle(fight,"Buy Arrows When Low","BuyArrows");C.Number(fight,"Buy Arrows Below","ArrowsBelow",10,500);C.Toggle(fight,"Auto Learn Skills","AutoLearn",nil,"Spends skill points and Marks")
    local alive=C.Section("Combat","Staying Alive");C.Toggle(alive,"Run Away and Heal","RunHeal");C.Number(alive,"Run at Health","RunAt",5,90,"%");C.Number(alive,"Rest Until Health","RestUntil",20,100,"%");C.Toggle(alive,"Auto Respawn","AutoRespawn");C.Toggle(alive,"Use Revive Crystal","UseRevive")

    local mobs=workspace:WaitForChild("Alive"):WaitForChild("Mobs");F.Missed={};F.Fell={};F.Shield=setmetatable({},{__mode="k"});F.Given=setmetatable({},{__mode="k"});F.Away={};F.Mobs=mobs;local infos={}
    function F.Info(id)if infos[id]==nil then local ok,d=pcall(C.Mod("Data.Mobs").GetByName,id);infos[id]=ok and type(d)=="table"and d or false end;return infos[id]or nil end
    function F.Root(m)return m:FindFirstChild("HumanoidRootPart")end
    function F.Alive(m)local h=m.Parent and m:FindFirstChildOfClass("Humanoid");return h~=nil and h.Health>0 and F.Root(m)~=nil end
    function F.Type(m)return tostring(m:GetAttribute("MobType")or"")end
    function F.Weapon()local n=C.V("Equipment","Weapon");return n and n~=""and C.Mod("Data.Weapons").GetByName(n)or nil end
    function F.Ranged(w)return w~=nil and w.Projectile~=nil end
    function F.Bow(w)return F.Ranged(w)and not w.Projectile.Magic end
    function F.Staff(w)return F.Ranged(w)and w.Projectile.Magic==true and not w.Projectile.Ring end
    -- The one kind of weapon we were told to stick to, if any.
    function F.Wanted(w)if S.UseStaff then return F.Staff(w)end;return not S.UseBow or F.Bow(w)end
    function F.Arrows()return(tonumber(C.V("Inventory","Consumables","Arrow"))or 0)+(tonumber(C.V("Inventory","Consumables","DullArrow"))or 0)end
    function F.Reach(m)
        local w=F.Weapon();local r=m and F.Root(m);local half=r and math.max(r.Size.X,r.Size.Z)/2 or 1;if not w then return 5+half end;if F.Ranged(w)then return math.min((w.Projectile.Range or 100)*0.85,S.BowRange)end
        local box=w.Hitboxes and w.Hitboxes[1];local front=box and typeof(box.Size)=="Vector3"and box.Size.Z/2+(typeof(box.Offset)=="CFrame"and-box.Offset.Z or 0)or 6;return front*0.85+half
    end
    function F.Dps()local w=F.Weapon();if not w then return 4 end;local lv=tonumber(C.V("Inventory","Weapons",C.V("Equipment","WeaponId")or"","UpgradeLevel"))or 0;local guess=math.max((w.Damage or 4)/math.max(w.AttackSpeed or 0.5,0.1)*(1+lv*0.05),2);return math.clamp(tonumber(S.OwnDps[C.V("Equipment","WeaponId")or""])or guess,guess,guess*8)end
    function F.HP()local _,h=C.Me();return h and h.Health/math.max(h.MaxHealth,1)*100 or 0 end

    -- Skills the character owns that make sense in a fight.
    local skills,weapon=C.Mod("Controllers.Skills"),C.Mod("Controllers.WeaponController");local never={Parry=true,MountConjuration=true,KiLock=true,KiSense=true}
    -- Forms that drain stamina, like Heavenly Restriction: on with plenty of it and an enemy worth it in reach, off before we run dry.
    -- They lock most other skills. True while one is on, or while we save stamina for it.
    local function lit(c,id,d)return c:GetAttribute("BlessingForm")==id or c:GetAttribute(d.ToggleAttribute or id)==true or P:GetAttribute(d.ToggleAttribute or id)==true end
    local function press(id)F.NextForm=os.clock()+3.5;F.NextSkill=os.clock()+C.Jitter(0.5,0.4);F.Casts=(F.Casts or 0)+1;F.LastSkill=id;C.Call(skills.Cast,id)end
    local function form(m,gap,c,stamina,boss,owned)
        for _,id in ipairs(owned)do local d=C.Mod("Data.Skills").Get(id);if d and d.Toggle and d.Form and(tonumber(d.Form.StaminaDrain)or 0)>0 then
            local ready=os.clock()>=(F.NextForm or 0);if lit(c,id,d)then if F.Form==id and stamina<12 and ready then F.Form=nil;press(id)end;return true end
            local hp=m:FindFirstChildOfClass("Humanoid");if S.UseForms and hp and(boss or hp.Health/F.Dps()>=4)then if ready and stamina>=70 and gap<=F.Reach(m)+4 then F.Form=id;press(id)end;return true end
        end end;return false
    end
    -- The fight is over: a form we switched on goes off again, so it doesn't eat the stamina for the next one.
    local function unform()
        if not F.Form or os.clock()-(F.TargetAt or 0)<2.5 or os.clock()<(F.NextForm or 0)then return end;local c=C.Me();if not c then F.Form=nil;return end;local id=F.Form;F.Form=nil;if lit(c,id,C.Mod("Data.Skills").Get(id))then press(id)end
    end
    local function cast(m,gap)
        if not C.On("UseSkills")or os.clock()<(F.NextSkill or 0)or C.OnBreak()or C.Move.InAir()then return end;local c,h=C.Me();if not c then return end
        local max=c:GetAttribute("MaxStamina")or 100;local stamina=(c:GetAttribute("Stamina")or max)/max*100
        if C.On("AutoDefend")then for _,e in ipairs(F.Incoming)do if not e.Done and e.At-C.Now()<1.5 then return end end end
        local ok,owned=C.Call(skills.GetOwned);if not ok then return end;local info=F.Info(F.Type(m));local boss=info and info.boss;local powered=form(m,gap,c,stamina,boss,owned);if os.clock()<(F.NextSkill or 0)then return end
        for _,id in ipairs(owned)do local d=C.Mod("Data.Skills").Get(id)
            if d and d.Kind=="Active"and not(d.Form and(tonumber(d.Form.StaminaDrain)or 0)>0)and not(powered and(C.Mod("Data.Skills").LockedByForm(c,id)or(tonumber(d.Stamina)or 0)>0))and not d.Held and not d.ClientOnly and d.Tree~="Movement"and not never[id]and os.clock()>=(F.Skill[id]or 0)and stamina-(tonumber(d.Stamina)or 0)*100>=S.KeepStamina and gap<=(d.Range or 16)
                and(not d.Toggle or S.UseForms and boss and(tonumber(P:GetAttribute(d.MeterTime or""))or 1e9)>=(tonumber(P:GetAttribute(d.MeterMax or""))or 0)*0.4 and c:GetAttribute(d.ToggleAttribute or id)~=true and P:GetAttribute(d.ToggleAttribute or id)~=true)and(not d.Heal or d.Damage or h.Health<h.MaxHealth*0.7)then
                local _,cd=C.Call(skills.GetCooldown,id);local _,can=C.Call(skills.CanAfford,id)
                if(tonumber(cd)or 0)<=0 and can then F.NextSkill=os.clock()+C.Jitter(0.5,0.9);F.Skill[id]=os.clock()+math.max(tonumber(d.Cooldown)or 1,2)+C.Jitter(0,0.6);F.Casts=(F.Casts or 0)+1;F.LastSkill=id;C.Call(skills.Cast,id);return end
            end
        end
    end
    function F.Heal()local ok,owned=C.Call(skills.GetOwned);for _,id in ipairs(ok and owned or{})do local d=C.Mod("Data.Skills").Get(id);if d and d.Heal and not d.Damage and os.clock()>=(F.Skill[id]or 0)then F.Skill[id]=os.clock()+math.max(tonumber(d.Cooldown)or 5,3);C.Call(skills.Cast,id);return end end end
    function F.Face(at)local c,_,root=C.Me();if not c or c:GetAttribute("Mounted")==true then return end;local dir=(at-root.Position)*Vector3.new(1,0,1);if dir.Magnitude>0.5 and root.CFrame.LookVector:Dot(dir.Unit)<0.97 then root.CFrame=CFrame.lookAt(root.Position,root.Position+dir)end end
    local function count(m)
        if F.Counted[m]then return end;local h=m:FindFirstChildOfClass("Humanoid");F.Counted[m]=true;
        C.Once(h.Died,function()local g,id=F.Given[m],C.V("Equipment","WeaponId");local d=F.Info(F.Type(m));F.LastGiven=g or F.LastGiven;if g and id and g.Last-g.Since>5 and d and(d.level or 1)<=C.Level()+5 then local real=g.Damage/(g.Last-g.Since);S.OwnDps[id]=S.OwnDps[id]and S.OwnDps[id]*0.6+real*0.4 or real;C.Save()end;if os.clock()-(F.LastSwing or 0)<6 then S.Session.Kills+=1;local info=F.Info(F.Type(m));if info and info.boss then F.Fell[F.Type(m)]=nil;C.Alert("Boss","Boss defeated",info.displayName or F.Type(m))end end end)
    end
    -- Nothing solid between a spot and the mob.
    local sight=RaycastParams.new();sight.FilterType=Enum.RaycastFilterType.Exclude
    function F.Sees(from,his)
        sight.FilterDescendantsInstances={P.Character,mobs.Parent,workspace:FindFirstChild("ClientVFX"),workspace:FindFirstChild("AttackRings"),workspace:FindFirstChild("Mounts")}
        for _=1,8 do local hit=workspace:Raycast(from,his.Position-from,sight);if not hit then return true end;if hit.Instance.Transparency<0.9 then return false end;sight:AddToFilter(hit.Instance)end;return false
    end
    -- Shots go to the mob we're fighting, a little ahead of it when it moves. Everything else keeps the game's own aim.
    local aimed=weapon.GetAim
    local function aim(c,range,flat)
        local m=F.Target;if not H.Alive or not m or os.clock()-(F.TargetAt or 0)>1.2 or not F.Alive(m)then return aimed(c,range,flat)end
        local root,his,w=c:FindFirstChild("HumanoidRootPart"),F.Root(m),F.Weapon();if not root or not F.Ranged(w)then return aimed(c,range,flat)end
        local from=root.Position+Vector3.new(0,1.2,0)+root.CFrame.LookVector*1.2;local speed=math.max((w.Projectile.Speed or 120)*(1+(tonumber(P:GetAttribute("ProjectileSpeedBonus"))or 0)),1)
        local to=his.Position+his.AssemblyLinearVelocity*Vector3.new(1,0,1)*((his.Position-from).Magnitude/speed)*0.8;local time=(to-from).Magnitude/speed;to+=Vector3.new(0,0.5*(flat and 0 or w.Projectile.Gravity or 0)*time*time,0);return from,(to-from).Unit,to
    end
    weapon.GetAim=aim;table.insert(H.Cleanups,function()if weapon.GetAim==aim then weapon.GetAim=aimed end end)
    -- Where each mob was first seen. Dragged too far from there it gives up, walks home and heals.
    F.Spot=setmetatable({},{__mode="k"});task.spawn(function()while H.Alive do for _,m in ipairs(mobs:GetChildren())do if not F.Spot[m]and F.Alive(m)then F.Spot[m]=F.Root(m).Position end end;task.wait(0.5)end end)
    function F.Leash(m,info)local mv=info and info.movement or{};return F.Spot[m]or F.Root(m).Position,math.max((tonumber(mv.leashRange)or 110)-(tonumber(mv.wanderRadius)or 25),35)end
    -- Circles the mob at the chosen distance while shooting. False means stand still: it hasn't come close yet, or there is no room.
    function F.Kite(m,his,gap,reach,info)
        if not S.Kite or not F.Ranged(F.Weapon())then return false end;local c,h,root=C.Me();local me,at,now=root.Position,his.Position,os.clock()
        local K=F.K;if not K or K.Mob~=m or now-K.Seen>4 then K={Mob=m,From=me,Side=math.random(2)==1 and 1 or-1,Next=0};F.K=K end;K.Seen=now;local hp=m:FindFirstChildOfClass("Humanoid").Health;if not K.HP or hp<K.HP then K.Hurt=now end;K.HP=hp;local home,limit=F.Leash(m,info);local from=C.Flat(me,home)
        local safe=0;for _,a in pairs(info and info.combat or{})do if type(a)=="table"and tonumber(a.range)then safe=math.max(safe,math.min(a.range,30))end end
        -- Too far off and it forgets about us, walks home and heals.
        local lose=info and info.movement and tonumber(info.movement.loseTargetRange)or 1e9;local ring=math.min(math.max(S.KiteGap,safe+7),reach-6,lose*0.75);K.Ring=ring;local others={};local close,foe,push=gap,nil,(me-at)*Vector3.new(1,0,1)/math.max(gap,1)^2;K.On=K.On or gap<ring+2
        for _,x in ipairs(mobs:GetChildren())do if x~=m and F.Alive(x)then local p=F.Root(x).Position;local near=C.Flat(p,me);if near<60 and math.abs(p.Y-me.Y)<20 then 
            -- Those already after us count as much as the target; the rest are given room so they don't join in.
            local after=x:GetAttribute("ChasingPlayer")==P.Name;table.insert(others,{At=p,Room=after and ring or 45,Weight=after and 1 or 0.5});K.On=K.On or near<14;if after then push+=(me-p)*Vector3.new(1,0,1)/math.max(near,1)^2;if near<close then close,foe=near,x end end end end end;if not K.On then return false end
        local max=c:GetAttribute("MaxStamina")or 100;local left=(c:GetAttribute("Stamina")or max)/max*100;
        -- Mobs start healing about four seconds after the last hit, so never run longer than that. Shooting slows us to a crawl, so once it's close we sprint clear first, then turn and shoot again. Pointless against something faster than our sprint.
        -- An arrow only leaves at the end of the draw: never run off before that, and always get one off between two sprints.
        local w,swing=F.Weapon(),tonumber(P:GetAttribute("SwingPlayedAt"))or 0;local box=w.Hitboxes and w.Hitboxes[1];local draw=now-swing<(box and tonumber(box.Delay)or 0.5)+0.15
        if foe and not K.Fast and not draw and close<gap-8 and not(info and info.boss)and K.HP>m:FindFirstChildOfClass("Humanoid").MaxHealth*0.35 and(F.Skip[foe]or 0)<now and F.Sees(me+Vector3.new(0,1.2,0),F.Root(foe))then F.Target,F.TargetAt,K.Mob,K.HP=foe,now,foe,nil;F.Duel={At=now,From=0,Lost=0}end
        if K.Fast then if close>=ring+4 or now-K.Ran>4 or left<8 or now-K.Ran>1.2 and now-K.Hurt>2.8 then if close-K.Gap<4 and now-K.Ran>2 then K.Futile=(K.Futile or 0)+1 end;K.Fast=false;K.Stop=now;K.NextRun=K.Futile and K.Futile>2 and now+6 or 0;if K.Futile and K.Futile>2 then K.Futile=0 end end
        elseif close<ring*0.55 and left>25 and not draw and now>=(K.NextRun or 0)and(not K.Stop or swing>K.Stop or now-K.Stop>2.5)then K.Fast,K.Ran,K.Gap,K.Next=true,now,close,0;F.Runs=(F.Runs or 0)+1 end;if K.Fast then ring+=10 end
        if now<K.Next then if K.Dir then C.Move.Step(K.Dir,K.Fast)end;return K.Dir~=nil,K.Fast end
        if info and info.boss and F.Home and C.Flat(F.Home,at)<130 then home=F.Home;from=C.Flat(me,home)end;local away=push.Magnitude>1e-4 and push.Unit or-root.CFrame.LookVector;local stride=math.max(12,h.WalkSpeed*0.6+3);local best,score,side
        for _,deg in ipairs({0,30,-30,60,-60,85,-85,110,-110,135,-135,160,-160})do
            local dir=CFrame.Angles(0,math.rad(deg),0)*away;local to=me+dir*stride;local spot,ground=C.Ground(to.X,to.Z,me.Y+8)
            local out=C.Flat(spot,home);if ground and(out<=limit or out<from-1)and C.Move.Clear(me,spot)then
                -- Hold the distance, stay near where the fight began, keep the same heading, and mind attacks, walls and other mobs.
                local s=-math.abs(C.Flat(spot,at)-ring)-math.max(out-limit*0.65,0)*1.5-math.max(safe+5-C.Flat(me+dir*stride*0.5,at),0)*3+(K.Dir and dir:Dot(K.Dir)*6 or 0)+(deg*K.Side>0 and 2 or 0)-(F.Danger(spot)and 60 or 0)-(F.Sees(spot+Vector3.new(0,1.2,0),his)and 0 or 40)
                for _,p in ipairs(others)do s-=math.max(p.Room-C.Flat(spot,p.At),0)*p.Weight end;if not score or s>score then best,score,side=dir,s,deg end
            end
        end
        K.Dir,K.Next=best,now+C.Jitter(0.28,0.14);if not best then return false end;if side~=0 then K.Side=side>0 and 1 or-1 end;C.Move.Step(best,K.Fast);return true,K.Fast
    end
    -- Close combat the way the player's own recording does it: never standing still, about 0.4 s to one side, then mostly the other,
    -- swinging all along. After losing a good part of our health at once it runs clear for a moment, shorter than a mob needs to start healing.
    local function room(me,to,home,limit)local spot,ground=C.Ground(to.X,to.Z,me.Y+8);local out=C.Flat(spot,home);return ground and spot.Y>me.Y-10 and(out<=limit or out<C.Flat(me,home)-1)and C.Move.Clear(me,spot)and not F.Danger(spot)end
    function F.Circle(m,his,gap,reach,info)
        local c,h,root=C.Me();local me,now=root.Position,os.clock();local home,limit=F.Leash(m,info);local away=(me-his.Position)*Vector3.new(1,0,1);away=away.Magnitude>0.1 and away.Unit or-root.CFrame.LookVector
        local K=F.Ring;if not K or K.Mob~=m or now-K.Seen>4 then K={Mob=m,Side=math.random(2)==1 and 1 or-1,Until=0,HP=h.Health,At=now,Next=0};F.Ring=K end;K.Seen=now;if h.Health>K.HP or now-K.At>2.5 then K.HP,K.At=h.Health,now end
        local max=c:GetAttribute("MaxStamina")or 100;if not K.Back and now>=K.Next and K.HP-h.Health>h.MaxHealth*0.15 and(c:GetAttribute("Stamina")or max)/max>0.25 and not F.Winning()then K.Back=now+2.4;F.Backs=(F.Backs or 0)+1 end
        if K.Back then
            if now<K.Back and gap<22 then for _,deg in ipairs({0,30,-30,60,-60,90,-90})do local dir=CFrame.Angles(0,math.rad(deg),0)*away;if room(me,me+dir*14,home,limit)then C.Halt();C.Move.Step(dir,true);return true end end end;K.Back=nil;K.Next,K.HP,K.At=now+6,h.Health,now
        end
        if gap>reach+1.5 or math.abs(his.Position.Y-me.Y)>12 then return false end;if C.On("AutoDodge")and F.Danger(me)then C.Move.Strafe=nil;return false end;local across=Vector3.new(-away.Z,0,away.X)
        if now>=K.Until then
            local press=0;for _,x in ipairs(mobs:GetChildren())do if x~=m and x:GetAttribute("ChasingPlayer")==P.Name and F.Alive(x)then local to=(F.Root(x).Position-me)*Vector3.new(1,0,1);if to.Magnitude<20 and to.Magnitude>0.1 then press+=to.Unit:Dot(across)end end end
            K.Side=math.abs(press)>0.7 and(press>0 and-1 or 1)or math.random()<0.79 and-K.Side or K.Side;K.Until=now+0.2+math.random()^1.6*0.6;K.Open=room(me,me+across*K.Side*6,home,limit);if not K.Open then K.Side=-K.Side;K.Open=room(me,me+across*K.Side*6,home,limit)end
        end
        local pull=math.clamp((gap-reach*0.8)/2.5,-1,1);local dir=(K.Open and across*K.Side or Vector3.zero)-away*pull;if dir.Magnitude>0.2 then C.Move.Step(dir.Unit,false,his)end;return false
    end
    -- One step of a fight: get in range, face it, swing and use skills.
    function F.Fight(m,why)
        local c,_,root=C.Me();local his=F.Root(m);if not c or not his then return end;if F.Target~=m then F.EngageAt=os.clock()+C.Jitter(0.15,0.45);F.Duel={At=os.clock(),From=F.Given[m]and F.Given[m].Damage or 0,Lost=0}end;F.Target=m;F.TargetAt=os.clock();count(m);if os.clock()<(F.EngageAt or 0)then C.Doing("Sizing up");return end
        local reach=F.Reach(m);local gap=C.Flat(his.Position,root.Position);local info=F.Info(F.Type(m));local g=F.Given[m];if info and info.boss then F.Foe={F.Type(m),os.clock()}end;C.Doing((why or"Fighting").." "..(info and(info.displayName or info.name)or F.Type(m))..(g and(" · %d of %d damage"):format(g.Damage,g.Need)or""))
        -- Behind his shield a boss throws every hit back at us and drags in whoever stands close: get clear and wait.
        if(F.Shield[m]or 0)>os.clock()then local off=(root.Position-his.Position)*Vector3.new(1,0,1);local away=off.Magnitude>0.5 and off.Unit or-root.CFrame.LookVector;F.Close=nil;C.Doing("Waiting out the shield");if gap<30 then local at=his.Position+away*36;C.Move.Dash={Dir=away,Until=os.clock()+0.1};C.Walk(C.Ground(at.X,at.Z),3)else C.Halt();F.Face(his.Position)end;return end
        -- A bow needs a clear line: walk closer until there is one. Arrows that never hurt it mean it can't be hit from here.
        local far,now=F.Ranged(F.Weapon()),os.clock();local kite,run=false,false
        if far then
            if not F.Sees(root.Position+Vector3.new(0,1.2,0),his)then F.Blind=now+0.8 end;local hp=m:FindFirstChildOfClass("Humanoid").Health;local W=F.Watch;if not W or W.Mob~=m or now-W.Seen>3 or hp<W.HP or gap>reach+6 then W={Mob=m,At=now};F.Watch=W end;W.Seen,W.HP=now,hp
            if now-W.At>14 then F.Watch=nil;if info and info.boss then F.Blind=now+4 else F.Skip[m]=now+60;F.Target=nil;return end end
            if now<(F.Blind or 0)then reach=math.min(reach,math.max(gap*0.6,8))elseif gap<=reach+6 and c:GetAttribute("Mounted")~=true then kite,run=F.Kite(m,his,gap,reach,info)end;if run then W.At=now end
        end
        local circle=S.Circle and not far and c:GetAttribute("Mounted")~=true;if circle and F.Circle(m,his,gap,reach,info)then C.Doing("Backing off for a moment");return end
        local wait=C.On("AutoDodge")and(F.Danger(root.Position)or gap>reach and F.Danger(his.Position));if kite then F.Close=m;C.Halt()elseif wait then C.Halt();if gap>reach+2 then return end elseif gap>reach+(F.Close==m and 1.5 or 0)or not far and math.abs(his.Position.Y-root.Position.Y)>12 and gap>4 then F.Close=nil;if gap>90 then C.Go(his.Position,reach,nil)else C.Walk(his.Position,math.max(reach-0.5,3),nil)end;if C.Stuck(his.Position,12)then F.Skip[m]=os.clock()+90;F.Target=nil;local id=F.Type(m);F.Missed[id]=(F.Missed[id]or 0)+1;if F.Missed[id]>=2 then F.Missed[id]=0;F.Away[id]=os.clock()+600 end end;if gap>reach+6 then return end else F.Close=m;C.Halt()end
        if c:GetAttribute("Mounted")==true then if not C.Move.InAir()then C.Travel.Dismount()end;return end
        if c:GetAttribute("WeaponEquipped")~=true then if os.clock()>=(F.NextEquip or 0)then F.NextEquip=os.clock()+C.Jitter(1.2,0.8);C.Call(weapon.Equip,false)end;return end
        if run then return end;if not kite and not(circle and C.Move.Strafe and C.Move.Strafe.Look and os.clock()<C.Move.Strafe.Until)then F.Face(his.Position)end;cast(m,gap);if gap<=reach+2 then F.LastSwing=os.clock();C.Call(weapon.Use)end
    end
    -- Air lasts about half a minute under water. We swim up at the game's own pace, then stay on top until it's back.
    C.Connect(game:GetService("RunService").PreAnimation,function()if not F.Rising then return end;local c,_,root=C.Me();if c and c:GetAttribute("InWater")==true then local v=root.AssemblyLinearVelocity;root.AssemblyLinearVelocity=Vector3.new(v.X,c:GetAttribute("Underwater")==true and 12 or math.max(v.Y,0.5),v.Z)end end)
    function F.Breathe()
        local c=C.Me();if not c then F.Rising=nil;return false end;local air=tonumber(c:GetAttribute("Oxygen"))or 1;local under=c:GetAttribute("Underwater")==true
        if under and(air<0.35 or F.Resting)then F.Rising=true elseif F.Rising and air>=0.95 and not F.Resting or not under and c:GetAttribute("InWater")~=true then F.Rising=nil end;if not F.Rising then return false end
        C.Halt();C.Doing(under and"Coming up for air"or"Catching breath");return true
    end
    -- Running from a boss lets it heal back to full, so finish it when at this pace it falls well before we do.
    function F.Winning()
        local m,d=F.Target,F.Duel;local g=m and F.Given[m];local his=m and m.Parent and m:FindFirstChildOfClass("Humanoid");local info=m and F.Info(F.Type(m));local _,me=C.Me();if not his or not g or not d or not me or not(info and info.boss)then return false end
        local time,done=os.clock()-d.At,g.Damage-d.From;return time>=5 and done>0 and his.Health/(done/time)<me.Health/math.max(d.Lost/time,1)*0.8
    end
    -- True while the fight has to wait for our health.
    function F.Rest()
        if F.Breathe()then if F.HP()>=S.RestUntil then F.Resting=false end;F.Heal();return true end
        local hp=F.HP();if F.TopUp then if hp>=97 or not C.On("RunHeal")then F.TopUp=nil else F.Resting=true end end;if not C.On("RunHeal")then F.Resting=false;return false end
        if not F.Resting and hp<=S.RunAt and not F.Winning()then F.Resting=true;F.Target=nil elseif F.Resting and hp>=(F.TopUp and 97 or math.max(S.RestUntil,S.RunAt+5))then F.Resting=false end;if not F.Resting then return false end
        local c,_,root=C.Me();local push,near=Vector3.zero,math.huge;for _,m in ipairs(mobs:GetChildren())do if F.Alive(m)then local off=(root.Position-F.Root(m).Position)*Vector3.new(1,0,1);local d=off.Magnitude;if d<60 and d>0.1 then push+=off.Unit/d;near=math.min(near,d)end end end
        if near<60 and push.Magnitude>0 then local dir=push.Unit;local spot=root.Position+dir*55
            -- A boss heals up and starts over once we leave its place, so keep circling inside it.
            local home=F.Home;if home and C.Flat(home,root.Position)<130 and C.Flat(spot,home)>70 then local best=-1;for i=0,15 do local at=home+CFrame.Angles(0,math.rad(i*22.5),0).LookVector*62;local room=1e9;for _,m in ipairs(mobs:GetChildren())do if F.Alive(m)then room=math.min(room,C.Flat(F.Root(m).Position,at))end end;local to=(at-root.Position)*Vector3.new(1,0,1);if to.Magnitude>8 then room=math.min(room,70)+to.Unit:Dot(dir)*25;if room>best then best,spot=room,at end end end end;C.Walk(C.Ground(spot.X,spot.Z),4,"Running away to heal")else C.Halt();C.Doing(("Resting · %d%% health"):format(hp));F.Heal()end;return true
    end

    -- Every attack is announced with the moment it lands. Learned timing is how far off that moment really was.
    local function centre(p,root)local box=typeof(p.Frame)=="CFrame"and p.Frame or root and root.CFrame*(typeof(p.Offset)=="CFrame"and p.Offset or CFrame.identity);return typeof(p.Position)=="Vector3"and p.Position or typeof(p.Under)=="Vector3"and p.Under or box and box.Position,box end
    local function inside(e,at,pad)
        local mid,box=centre(e.Body,e.Root);local p=e.Body;if tonumber(p.Radius)and p.Radius>0 then return mid~=nil and C.Flat(at,mid)<=p.Radius+pad end
        local w,l=tonumber(p.BoxWidth),tonumber(p.BoxLength);if w and l and box then local rel=box:PointToObjectSpace(at);return math.abs(rel.X)<=w/2+pad and math.abs(rel.Z)<=l/2+pad end;return e.Root~=nil and C.Flat(at,e.Root.Position)<=14
    end
    -- Which way is out: sideways from a long narrow attack, straight away from a round one.
    local function out(e,root)
        local mid,box=centre(e.Body,e.Root);mid=mid or e.Root and e.Root.Position or root.Position;local w,l=tonumber(e.Body.BoxWidth),tonumber(e.Body.BoxLength)
        local away=w and l and box and l>w*1.5 and box.RightVector*(box:PointToObjectSpace(root.Position).X<0 and-1 or 1)or root.Position-mid;away*=Vector3.new(1,0,1);return away.Magnitude>0.5 and away.Unit or root.CFrame.RightVector
    end
    -- True while a big attack is about to land where we stand or where we'd walk.
    function F.Danger(at)for _,e in ipairs(F.Incoming)do local b=e.Body;if e.Dodge and((tonumber(b.Radius)or 0)>=10 or(tonumber(b.BoxLength)or 0)>=20)and(tonumber(b.Radius)or 0)<100 and inside(e,at,6)then return true end end;return false end
    -- The boss's own move list knows how long a move takes when the signal doesn't say.
    local function moveOf(model,p,act)
        local d=F.Info(F.Type(model));local list=d and d.combat;if type(list)~="table"then return end;local a,b=tostring(p.Request):lower(),act:lower();for _,w in ipairs({"tell","charge","windup","cast"})do if b:sub(-#w)==w then b=b:sub(1,-#w-1);break end end
        for k,v in pairs(list)do if type(v)=="table"then local n=k:lower();if n==a or #b>3 and n:find(b,1,true)then return v end end end
    end
    local function announce(p)
        if type(p)~="table"or p.Pvp or p.SelfTest then return end
        -- The game tells us our own share of a boss's damage, and how much the reward asks for.
        if p.Request=="Contribution"then local m=p.Model;if typeof(m)=="Instance"then local g=F.Given[m]or{Since=os.clock()};g.Damage=tonumber(p.Damage)or 0;g.Need=tonumber(p.Required)or 0;g.Last=os.clock();F.Given[m]=g end;return end;if p.Request~="AttackRing"then return F.Special(p)end;local model=typeof(p.Model)=="Instance"and p.Model or typeof(p.Attacker)=="Instance"and p.Attacker;if not model or model==P.Character then return end
        local time=tonumber(p.Duration)or 0.6;local now=C.Now();local at=(tonumber(p.SentAt)or now)+time;if at<now then return end
        table.insert(F.Incoming,{At=at,Body=p,Model=model,Root=F.Root(model)or model:IsA("Model")and model.PrimaryPart,Key=F.Type(model).."|"..math.floor(time*20+0.5).."|"..math.floor(tonumber(p.Radius)or tonumber(p.BoxLength)or 0),Dodge=p.Unparryable==true});F.Seen=(F.Seen or 0)+1
    end
    -- Boss moves without a ring (rushes, falling rocks, beams) carry their own spots; those are always dodged.
    local ends={"Stop","Cancel","End","Off","Break","Thaw","Expire","Fizzle","Clear","Remove","Cleanup","Finish","Done","Complete","Interrupt","Hit"}
    function F.Special(p)
        local model=typeof(p.Model)=="Instance"and p.Model or typeof(p.Attacker)=="Instance"and p.Attacker or nil;if not model or not model:IsDescendantOf(mobs)then return end;local act=tostring(p.Action or p.Phase or p.Kind or"");for _,w in ipairs(ends)do if act:sub(-#w)==w then return end end
        local now=C.Now();local own=F.Info(F.Type(model));local shield=own and own.combat and own.combat.defence;if act=="Tornado"and shield and shield.reflect then F.Shield[model]=os.clock()+(tonumber(p.Duration)or shield.length or 4)+0.3;F.Shields=(F.Shields or 0)+1;return end
        if act=="Aim"and typeof(p.Spot)=="Vector3"then for _,e in ipairs(F.Incoming)do if e.Model==model and e.Spot then e.Body.Position=p.Spot end end;return end
        local d=moveOf(model,p,act)or{};local tell=act:find("Tell$")or act:find("Charge$")or act:find("Windup$");local time=tonumber(p.Duration)or tonumber(p.Windup)or tonumber(p.Delay)or tonumber(d.release)and d.release+(tonumber(d.fall)or 0)or tonumber(d.windup);local at=(tonumber(p.SentAt)or now)+(time or 0.5);if at<now then return end;local radius=math.clamp(tonumber(p.Radius)or tonumber(p.MaxRadius)or tonumber(p.Width)or tonumber(d.radius)or 7,3,60);local root,spots=F.Root(model),{}
        for _,v in pairs(p)do if type(v)=="table"then for _,x in pairs(v)do local spot=typeof(x)=="Vector3"and x or type(x)=="table"and typeof(x.Position)=="Vector3"and x.Position;if spot and #spots<30 then table.insert(spots,spot)end end end end
        for _,k in ipairs({"Position","Spot","Landing","Goal"})do if typeof(p[k])=="Vector3"then table.insert(spots,p[k])end end;local w,l=tonumber(p.Width),tonumber(p.Length);local list={}
        if w and l and root then table.insert(list,{BoxWidth=w,BoxLength=l,Frame=root.CFrame*CFrame.new(0,0,-l/2)})elseif typeof(p.From)=="Vector3"and typeof(p.To)=="Vector3"and(p.To-p.From).Magnitude>1 then table.insert(list,{BoxWidth=radius*2,BoxLength=(p.To-p.From).Magnitude,Frame=CFrame.lookAt((p.From+p.To)/2,p.To)})elseif typeof(p.From)=="Vector3"and typeof(p.Direction)=="Vector3"and p.Direction.Magnitude>0.1 then local far=tonumber(p.Range)or 35;table.insert(list,{BoxWidth=12,BoxLength=far,Frame=CFrame.lookAt(p.From,p.From+p.Direction)*CFrame.new(0,0,-far/2)})
        elseif #spots>0 then for _,s in ipairs(spots)do table.insert(list,{Radius=radius,Position=s})end
        elseif tell and root then
            if tonumber(d.length)then table.insert(list,{BoxWidth=type(d.hitbox)=="table"and d.hitbox.size and d.hitbox.size.X or 12,BoxLength=d.length+8,Offset=CFrame.new(0,0,-d.length/2)})
            elseif tonumber(p.Radius)or tonumber(d.radius)then table.insert(list,{Radius=radius})
            elseif type(p.Targets)=="table"and table.find(p.Targets,P.Character)then table.insert(list,{Radius=500})end
        end
        for _,b in ipairs(list)do table.insert(F.Incoming,{At=at,Body=b,Model=model,Root=root,Key=F.Type(model).."|"..tostring(p.Request)..act,Dodge=true,Spot=typeof(p.Spot)=="Vector3"})end;if #list>0 then F.Specials=(F.Specials or 0)+1 end
    end
    task.spawn(function()setthreadidentity(2);local ok,ev=pcall(function()return C.Mod("Packages.NetRay"):GetEvent("VFX")end);if ok and ev then F.Listen=ev:OnEvent(function(p)if H.Alive then local fine,err=pcall(announce,p);if not fine then H.Errors.Attack=tostring(err)end end end)end end)
    local function learn(e,hit)
        local t=S.HitTimes[e.Key]or{Shift=0,Seen=0,Good=0};t.Seen+=1;if hit then t.Shift=math.clamp(t.Shift+((hit-e.At)-t.Shift)*0.5,-0.08,0.3)else t.Good+=1 end;S.HitTimes[e.Key]=t;F.Changed=true
    end
    local function dodge(e,root)
        local away=out(e,root);local rel=root.CFrame:VectorToObjectSpace(away)
        local dir=math.abs(rel.X)>math.abs(rel.Z)and(rel.X>0 and"D"or"A")or(rel.Z>0 and"S"or"W");local b=C.Body();if b then C.Call(b.Dodge,b,dir)else task.spawn(C.Ask,"Dodge",{direction=dir})end;C.Move.Dash={Dir=away,Until=os.clock()+0.35};F.Dodges+=1
    end
    task.spawn(function()
        local last=nil
        while H.Alive do
            task.wait(C.Jitter(0.015,0.015));setthreadidentity(8)
            local ok,err=pcall(function()
                local c,h,root=C.Me();if not c then F.Incoming={};last=nil;return end;local now=C.Now();local ping=math.clamp(P:GetNetworkPing(),0,0.4)
                -- Burns and poison tick in small bites; only a real blow says anything about timing.
                local hurt=last and h.Health<last-h.MaxHealth*0.06 and now-ping;if last and h.Health<last and F.Duel then F.Duel.Lost+=last-h.Health end;last=h.Health
                for i=#F.Incoming,1,-1 do local e=F.Incoming[i];local t=S.HitTimes[e.Key];local lands=e.At+(t and t.Shift or 0)
                    if hurt and e.Tried and not e.Hit and math.abs(hurt-e.At)<0.45 then e.Hit=hurt end
                    if now>lands+0.7 or not e.Model.Parent then if e.Tried and not e.Dodge then learn(e,e.Hit)end;table.remove(F.Incoming,i)
                    elseif not e.Done and inside(e,root.Position,3)then
                        local spin=e.Dodge or not C.On("AutoParry");local wait=lands-now-ping
                        if spin and C.On("AutoDodge")and(e.Dodge or not C.On("AutoParry"))then
                            local dw=e.DodgeW or C.Jitter(0.20,0.16);e.DodgeW=dw;if wait>0.45 then C.Move.Dash={Dir=out(e,root),Until=os.clock()+0.1}elseif wait<dw then if C.MissChance(6)then e.Done=true else e.Done=true;dodge(e,root)end end
                        elseif not e.Dodge and C.On("AutoParry")then local pw=e.ParryW or C.Jitter(0.14,0.14);e.ParryW=pw;if wait<=pw then if C.MissChance(8)then e.Done=true;e.Tried=true else local _,cd=C.Call(skills.GetCooldown,"Parry");if(tonumber(cd)or 0)<=0 then e.Done=true;e.Tried=true;F.Parries+=1;C.Call(skills.Cast,"Parry")end end end end
                    end
                end
            end)
            if not ok then H.Errors.Defence=tostring(err);F.Incoming={}end
        end
    end)
    table.insert(H.Cleanups,function()pcall(function()local l=F.Listen;if type(l)=="function"then l()elseif type(l)=="table"or typeof(l)=="RBXScriptConnection"then(l.Disconnect or l.disconnect)(l)end end)end)
    function F.Say()local n,seen,good=0,0,0;for _,t in pairs(S.HitTimes)do n+=1;seen+=t.Seen;good+=t.Good end;C.Say("Learned",n==0 and"No attacks learned yet"or("%d attacks learned · %d%% stopped\nParried %d · dodged %d"):format(n,seen>0 and good/seen*100 or 0,F.Parries,F.Dodges))end
    local function onDeath(human)C.Once(human.Died,function()
        S.Session.Deaths+=1;local foe=F.Foe;if foe and os.clock()-foe[2]<30 then F.Fell[foe[1]]=(F.Fell[foe[1]]or 0)+1 end;F.Target=nil;F.Resting=false;C.Alert("Death","You died",C.Activity or"");task.wait(2.5);local stones=0;for _,o in ipairs(C.D("Inventory","Consumables")and C.D("Inventory","Consumables"):GetChildren()or{})do if o.Name:find("Resurrect")and o:IsA("ValueBase")then stones+=tonumber(o.Value)or 0 end end
        if C.On("UseRevive")and stones>0 then C.Ask("Revive",{Use=true})elseif C.On("AutoRespawn")then C.Ask("Revive",{Use=false})end end)end
    C.Connect(P.CharacterAdded,function(c)onDeath(c:WaitForChild("Humanoid"))end);local _,me=C.Me();if me then onDeath(me)end
    function F.Tick()if os.clock()<(F.Next or 0)then return end;F.Next=os.clock()+2;unform();F.Say();if F.Changed then F.Changed=false;C.Save()end;if F.Target and(os.clock()-F.TargetAt>2 or not F.Alive(F.Target))then F.Target=nil end end
    return F
end

local function installTravel(C)
    local S,P=C.S,C.P
    local F={Name="Travel"};C.Travel=F;local B=C.Mod("Data.Beacons")
    local ids,names={},{};for _,id in ipairs(B.Order)do local b=B.List[id];if b then table.insert(ids,id)end end;for id,b in pairs(B.List)do if not table.find(ids,id)then table.insert(ids,id)end end
    local here="Floor"..C.Floor();table.sort(ids,function(a,b)local x,y=B.List[a].World==here,B.List[b].World==here;if x~=y then return x end;return(table.find(B.Order,a)or 99)<(table.find(B.Order,b)or 99)end)
    local byName={};for _,id in ipairs(ids)do local b=B.List[id];if b.World==here then local n=b.Name;byName[n]=id;table.insert(names,n)end end
    local floors,floorIds={},{};for _,id in ipairs(B.WorldOrder)do local w=B.Worlds[id];if not w.ComingSoon then table.insert(floors,w.Name);floorIds[w.Name]=id end end
    local sec=C.Section("Travel","Beacons");C.Drop(sec,"Beacon","Beacon",names);C.Button(sec,"Travel to Beacon","GoBeacon",function()F.Start(S.Beacon,function()return F.At(byName[S.Beacon])end,byName[S.Beacon])end);C.Button(sec,"Walk to the Beacon","WalkBeacon",function()F.Start(S.Beacon,function()return F.At(byName[S.Beacon])end)end)
    C.Toggle(sec,"Unlock Every Beacon","UnlockBeacons");C.Toggle(sec,"Use Beacons on Long Trips","UseBeacons")
    local fl=C.Section("Travel","Floors","Right");C.Drop(fl,"Floor","FloorPick",floors);C.Button(fl,"Travel to Floor","GoFloor",function()F.Floor(floorIds[S.FloorPick])end);C.Toggle(fl,"Go Up When I Am Ready","GoUp")
    local to=C.Section("Travel","Walk To");C.Drop(to,"Place","Place",{"Quest board","Merchant","Blacksmith","Town","Shrine"});C.Button(to,"Walk There","WalkPlace",function()F.Start(S.Place,function()return F.Place(S.Place)end)end);C.Button(to,"Stop Walking","StopWalk",function()F.Active=nil;C.Halt();C.Doing("Idle")end)
    local way=C.Section("Travel","On the Way","Right");C.Toggle(way,"Click Through Talks","SkipTalks");C.Toggle(way,"Ride My Mount on Long Trips","UseMount");C.Toggle(way,"Dash While Running","DashRun");C.Toggle(way,"Fly to High Places","FlyHigh",nil,"With a race or mount that flies");C.Toggle(way,"Jump Up Cliffs","JumpClimb",nil,"Finds the ledges and jumps up them when you can't fly")
    local function pos(o)return o and(o:IsA("PVInstance")and o:GetPivot().Position or o:IsA("Attachment")and o.WorldPosition)or nil end
    -- Beacons far away aren't loaded, so their spots are remembered once seen.
    local rough={TowerGate={2380,1230},WeepingYardGate={2860,600},F2_Tavern={-2310,-3900}}
    function F.At(id)
        local folder=workspace:FindFirstChild("Beacons");local m=folder and folder:FindFirstChild(id);local root=m and(m:FindFirstChild("Root")or m:FindFirstChildWhichIsA("BasePart",true));local at=root and pos(root);local b=B.List[id]
        if at then S.BeaconSpots[id]={at.X,at.Y,at.Z}elseif S.BeaconSpots[id]then at=Vector3.new(table.unpack(S.BeaconSpots[id]))elseif b and typeof(b.At)=="Vector3"then at=b.At elseif rough[id]then at=C.Ground(rough[id][1],rough[id][2])end;return at
    end
    function F.Attuned(id)return B.List[id].Default==true or C.V("Travel","Beacons",id)==true end
    function F.Blessed()return C.V("FoundSkills","BeaconBlessing")==true end
    function F.Cooldown()return math.max(0,(tonumber(P:GetAttribute("BeaconReadyAt"))or 0)-C.Now())end
    -- Every floor's town has the beacon you start with. The game marks it itself, so a new floor needs nothing here.
    function F.Town()
        local here="Floor"..C.Floor();local id;for k,b in pairs(B.List)do if b.World==here and b.Default then id=k end end;for _,k in ipairs(B.Order)do if not id and B.List[k]and B.List[k].World==here then id=k end end
        return id and F.At(id)or F.Place("Quest board")
    end
    function F.Place(name)
        if name=="Town"then return F.Town()elseif name=="Merchant"then return F.Stall()elseif name=="Blacksmith"then return F.Forge()
        elseif name=="Shrine"then local g=workspace:FindFirstChild("Graveyard");return pos(g and g:FindFirstChild("PrayerSpot"))or C.Ground(2860,760)
        else local _,_,root=C.Me();local best,near;for _,m in pairs(C.Mod("Data.Quests").BoardModels())do local at=m:GetPivot().Position;local d=root and C.Flat(at,root.Position)or 0;if not near or d<near then best,near=at,d end end;return best end
    end
    -- Stalls far away aren't loaded and read as 0, 0, 0, so use one we can see, then the last one seen, then the town. The Sea Merchant stocks other things.
    function F.Stall()
        local _,_,root=C.Me();local best,near,sells;for _,m in ipairs(game:GetService("CollectionService"):GetTagged("MerchantStall"))do local shop=m:GetAttribute("Shop");local spot=m:FindFirstChild("ShopSpot");if shop~="Candy"and shop~="Sea"and spot and root then local at=pos(spot);local d=C.Flat(at,root.Position);if not near or d<near then best,near,sells=at,d,shop or"Town"end end end
        if best then F.StallAt,F.Shop=best,sells end;return F.StallAt or F.Town(),F.StallAt~=nil
    end
    function F.Forge()
        local f=F.ForgePart;if f and f.Parent then return pos(f),true end;local t=workspace:FindFirstChild("TownSquare")or game:GetService("CollectionService"):GetTagged("TownSquare")[1];local s=t and t:FindFirstChild("blacksmith");f=s and s:FindFirstChild("ForgeSpot");F.ForgePart=f;if f then F.ForgeAt=pos(f)elseif C.Floor()==1 then F.ForgeAt=F.ForgeAt or Vector3.new(1676.7,4.4,-804.7)end;return F.ForgeAt or F.Town(),F.ForgeAt~=nil
    end
    -- Waits at the beacon for the hop itself, so nothing else moves us meanwhile.
    local function hop(id,to)F.Hopping=true;local _,_,me=C.Me();local from=me.Position;C.Job("Beacon",function()local r=C.Ask("Beacons",{Action="Travel",Id=id});local began=os.clock();if r.ok then repeat task.wait(0.2);local _,_,root=C.Me()until root and(C.Flat(root.Position,to)<90 or C.Flat(root.Position,from)>300)or os.clock()-began>14;task.wait(1);F.Hops=(F.Hops or 0)+1 else F.NoHop=os.clock()+45;C.Status(tostring(r.message or"The beacon said no"))end;F.Hopping=false end);task.delay(40,function()F.Hopping=false end)end
    -- True once there. A long trip goes through the beacons when that saves a real run.
    function C.Go(at,reach,why)
        local c,_,root=C.Me();if not c then return false end;if why then C.Doing(why)end;if F.Hopping then C.Halt();return false end
        local door=C.Gate(root.Position,at);if door then local to=(door-root.Position)*Vector3.new(1,0,1);if to.Magnitude>16 then C.Go(door,10,nil)elseif to.Magnitude>0.1 then C.Halt();C.Move.Dash={Dir=to.Unit,Until=os.clock()+0.3}end;return false end
        local gap=C.Flat(at,root.Position);local plan=F.Plan
        if plan and(C.Flat(plan.Goal,at)>200 or os.clock()-plan.Seen>3 or os.clock()-plan.Made>150)then F.Plan=nil;plan=nil end
        -- On foot with no way up: the beacons are the only way left. Without a better one, the place counts as out of reach.
        local lost=C.Move.Lost;lost=lost and os.clock()<lost.Until and(lost.At-at).Magnitude<40 and lost
        if not plan and S.UseBeacons and(gap>650 or lost)and C.Zone(at)=="World"and C.Zone(root.Position)=="World"and os.clock()>=(F.NoHop or 0)and F.Blessed()then
            local a,da,b,db;for _,id in ipairs(ids)do local w=B.List[id];if w.World==here and not w.Gate and F.Attuned(id)then local spot=F.At(id);if spot then local x,y=C.Flat(spot,root.Position)+math.abs(spot.Y-root.Position.Y)*6,C.Flat(spot,at)+math.abs(spot.Y-at.Y)*4;if not da or x<da then a,da=id,x end;if not db or y<db then b,db=id,y end end end end
            if a and a~=b and(da+db+250+F.Cooldown()*20<gap or lost and db+40<gap+math.abs(at.Y-root.Position.Y)*4)then plan={From=a,To=b,Goal=at,Made=os.clock()};F.Plan=plan end
        end
        if lost then if not plan then C.Move.NoWay={At=at,Until=os.clock()+25}end;C.Move.Lost=nil end
        if plan then
            plan.Seen=os.clock();local from=F.At(plan.From);if C.Walk(from,18,nil)then if c:GetAttribute("Mounted")==true then F.Dismount()elseif F.Cooldown()<=0 then local id=plan.To;F.Plan=nil;hop(id,F.At(id))else C.Doing("Waiting for the beacon")end elseif C.Stuck(from,25)then F.Plan=nil;F.NoHop=os.clock()+120 end;return false
        end
        if S.UseMount and c:GetAttribute("Mounted")~=true and not C.Move.InAir()and gap>260 and os.clock()>=(F.NextMount or 0)and #(C.D("Mounts","Owned")and C.D("Mounts","Owned"):GetChildren()or{})>0 then
            F.NextMount=os.clock()+C.Jitter(16,8);C.Job("Mount",function()if C.V("Mounts","Equipped")==""then C.Ask("Inventory",{Action="EquipMount",Id=C.D("Mounts","Owned"):GetChildren()[1].Name});task.wait(0.4)end;C.Call(C.Mod("Controllers.Skills").Cast,"MountConjuration")end)
        elseif c:GetAttribute("Mounted")==true and not C.Move.InAir()and gap<reach+30 then F.Dismount()end
        return C.Walk(at,reach,nil)
    end
    -- Race wings count as mounted too, but summoning in the air is refused.
    function F.Dismount()if os.clock()<(F.NextOff or 0)or C.Mod("Controllers.WingFlight").IsFlying()then return end;F.NextOff=os.clock()+2;C.Call(C.Mod("Controllers.Skills").Cast,"MountConjuration")end
    function F.Start(name,at,beacon)assert(at(),"That place isn't loaded yet");F.Active={Name=name,At=at,Beacon=beacon}end
    function F.Step()
        local a=F.Active;local at=a.At();if not at then F.Active=nil;return end;local _,_,root=C.Me();if a.Beacon and not a.Tried and F.Blessed()and C.Zone(root.Position)=="World"then a.Tried=true;local near,d;for _,id in ipairs(ids)do local spot=B.List[id].World==here and F.Attuned(id)and F.At(id);local g=spot and C.Flat(spot,root.Position);if g and(not d or g<d)then near,d=id,g end end;if near and near~=a.Beacon and d+60<C.Flat(at,root.Position)then F.Plan={From=near,To=a.Beacon,Goal=at,Made=os.clock(),Seen=os.clock()}end end
        if C.Go(at,a.Beacon and 17 or a.Name=="Blacksmith"and 12 or 9,"Going to "..a.Name)then C.Doing("Arrived at "..a.Name);F.Active=nil elseif C.Stuck(at,45)then C.Doing("Couldn't reach "..a.Name);F.Active=nil end
    end
    function F.Floor(id)assert(id~=here,"You're already on this floor");assert(id=="Floor1"or C.V("Travel","Worlds",id)==true or B.Worlds[id].Event,"That floor isn't unlocked yet");C.AutoExecute:Arm();local r=C.Ask("Beacons",{Action="Floor",Id=id});if not r.ok then F.NextUp=os.clock()+120;error(tostring(r.message or"The beacon said no"),0)end end
    -- Beacons still to be touched on this floor, nearest first. With a place given, only those close to it, and only once we are there too: some can't be reached.
    function F.Unlock(by)
        if C.H.Jobs.Attune then C.Halt();return true end;if not by and(not S.UnlockBeacons or os.clock()<(F.NextUnlock or 0))then return false end;local _,_,root=C.Me();local best,near,spot
        for _,id in ipairs(ids)do local b=B.List[id];if b.World==here and not b.Gate and not b.Stop and not F.Attuned(id)and not(F.Bad or{})[id]then local at=F.At(id);local d=at and(not by or C.Flat(at,by)<400 and C.Zone(at)==C.Zone(root.Position))and C.Flat(at,root.Position);if d and(not by or d<400)and(not near or d<near)then best,near,spot=id,d,at end end end;if not best then if not by then F.NextUnlock=os.clock()+10 end;return false end
        if C.Go(spot,17,"Unlocking "..B.List[best].Name)then F.NextUnlock=os.clock()+4;C.Job("Attune",function()local r=C.Ask("Beacons",{Action="Attune",Id=best});if r.ok then C.Alert("Goal finished","Beacon unlocked",B.List[best].Name)else F.Bad=F.Bad or{};F.Bad[best]=true;C.Status(tostring(r.message or"Beacon refused"))end end)
        elseif C.Stuck(spot,60)then F.Bad=F.Bad or{};F.Bad[best]=true end;return true
    end
    local ready={Floor2=42,Floor3=102}
    function F.Up()if not C.On("GoUp")or os.clock()<(F.NextUp or 0)then return end;local up="Floor"..(C.Floor()+1);if ready[up]and C.Level()>=ready[up]and C.V("Travel","Worlds",up)==true then F.NextUp=os.clock()+90;C.Job("Floor",function()F.Floor(up)end)else F.NextUp=os.clock()+15 end end
    local function press(b)if type(firesignal)=="function"then firesignal(b.Activated)else for _,l in ipairs(getconnections(b.Activated))do l:Fire()end end end
    function F.Tick()
        -- The game holds us in place for as long as a talk is open, so nothing else can go on until it's closed.
        if(C.On("SkipTalks")or F.Active or C.Farm.On()and not C.Paused)and os.clock()>=(F.NextTalk or 0)then F.NextTalk=os.clock()+C.Jitter(0.6,0.6);for _,n in ipairs({"DaveDialogue","GuideSkip"})do local g=P.PlayerGui:FindFirstChild(n);if g and g.Enabled then local b;for _,o in ipairs(g:GetDescendants())do if o:IsA("GuiButton")and o.Visible and o.AbsoluteSize.X>20 and(not b or o.LayoutOrder<b.LayoutOrder)then b=o end end;if b then press(b)end end end end
        F.Up()
    end
    for _,id in ipairs(ids)do F.At(id)end
    return F
end

local function installGear(C)
    local S,P=C.S,C.P
    local F={Name="Gear",Bad={}};C.Gear=F;local R,U,RC=C.Mod("Data.Rarities"),C.Mod("Data.Upgrades"),C.Mod("Data.Recipes")
    local items={"None"};for _,id in ipairs(RC.Order)do if RC.OnFloor(id)and not RC.Locked(id)then table.insert(items,id)end end
    local wear=C.Section("Gear","Weapon and Armor");C.Toggle(wear,"Auto Equip Best","AutoEquip");C.Toggle(wear,"Auto Upgrade Weapon","AutoUpgrade");C.Number(wear,"Upgrade To +","UpgradeTo",1,20);C.Label(wear,"UpgradeInfo","Auto Upgrade is off");C.Toggle(wear,"Craft Better Gear","AutoCraft");C.Toggle(wear,"Work Towards One Item","WorkTowards",nil,"Farms what is missing, then crafts it");C.Drop(wear,"Item","CraftItem",items);C.Label(wear,"CraftInfo","No item picked")
    local sell=C.Section("Gear","Selling","Right");C.Toggle(sell,"Auto Sell","AutoSell",nil,"Keeps equipped, locked, favourite and upgraded gear");C.Toggle(sell,"Dismantle Weapons for Crystals","AutoDismantle",nil,"500 Marks each. With Auto Upgrade, only for crystals your weapon needs");C.Multi(sell,"Rarities","SellRarities",{"Common","Uncommon","Rare","Epic"},false);C.Number(sell,"Start at Pieces","SellAt",1,50);C.Input(sell,"Never Go Below Marks","KeepMarks","0",nil,true)
    local free=C.Section("Gear","Free Rewards");C.Toggle(free,"Auto Redeem Codes","AutoCodes");C.Button(free,"Redeem Active Codes","RedeemNow",function()F.Codes(true)end);C.Toggle(free,"Auto Shrine","AutoShrine",nil,"Prays when the timer is ready");C.Label(free,"FreeInfo","Codes: not checked")
    local function read(o,n)local v=o:FindFirstChild(n);return v and v:IsA("ValueBase")and v.Value or nil end
    local function worn(id)if C.V("Equipment","WeaponId")==id or C.V("Equipment","Armor")==id then return true end;local a=C.D("Equipment","Accessories");for _,o in ipairs(a and a:GetChildren()or{})do if o:IsA("ValueBase")and o.Value==id then return true end end;return false end
    -- Everything in one category with what it's worth to us.
    function F.List(cat)
        local out={};local box=C.D("Inventory",cat);for _,o in ipairs(box and box:GetChildren()or{})do local id=read(o,"ItemId");if id then local _,rarity,d=R.FindItem(id)
            if d then local up,q=tonumber(read(o,"UpgradeLevel"))or 0,tonumber(read(o,"Quality"));local ok,quality=pcall(C.Mod("Data.Quality").GetDamageMultiplier,q);table.insert(out,{Key=o.Name,Id=id,Cat=cat,Rarity=rarity,Data=d,Up=up,Merge=tonumber(read(o,"Merge"))or 0,Worn=worn(o.Name),Crafted=read(o,"Crafted")==true,Kept=read(o,"Locked")==true or read(o,"Favorited")==true or read(o,"Starter")==true or read(o,"Bound")==true or up>0,Score=F.Score(cat,d,up,tonumber(read(o,"Merge"))or 0,ok and tonumber(quality)or 1)})end end end;return out
    end
    function F.Score(cat,d,up,merge,quality)
        if cat=="Weapons"then return(d.Damage or 0)/math.max(d.AttackSpeed or 1,0.1)*(1+(d.CriticalChance or 0))*U.Multiplier(up or 0,merge or 0)*(quality or 1)
        elseif cat=="Armors"then return(d.Health or 0)*(1+(d.Defense or 0)*3)+(d.Defense or 0)*50 end;return(d.Defense or 0)*100+(d.HealthRegen or 0)*20+(d.StaminaRegen or 0)*20+(d.SprintBonus or 0)*20+(d.StandDamage or 0)*20
    end
    -- A bow or staff we can use. A bow without arrows makes way for the best blade until there are some.
    function F.Owned()if os.clock()<(F.OwnedUntil or 0)then return F.OwnedOne end;F.OwnedUntil=os.clock()+1;F.OwnedOne=false;for _,i in ipairs((S.UseBow or S.UseStaff)and F.List("Weapons")or{})do if C.Combat.Wanted(i.Data)and(i.Data.LevelRequirement or 1)<=C.Level()then F.OwnedOne=true end end;return F.OwnedOne end
    local function fits(d,cat)if(d.LevelRequirement or 1)>C.Level()then return false end;if cat=="Weapons"and F.Owned()then return C.Combat.Wanted(d)==(S.UseStaff or C.Combat.Arrows()>0)end;return cat~="Weapons"or d.Projectile==nil or C.On("AllowRanged")end
    function F.Best(cat,slot,blade)local best;for _,i in ipairs(F.List(cat))do if(blade and i.Data.Projectile==nil and(i.Data.LevelRequirement or 1)<=C.Level()or not blade and fits(i.Data,cat))and(not slot or i.Data.Slot==slot)and(not best or i.Score>best.Score or i.Score==best.Score and i.Worn)then best=i end end;return best end
    local function crystal(i)return U.Crystals[i.Rarity]end
    -- The level a weapon would get to with the crystals and Marks we have, counting tries that fail.
    local function reachable(i)
        local up=i.Up;if not C.On("AutoUpgrade")or i.Data.Upgradeable==false or not crystal(i)then return up end;local left,marks=F.Have(crystal(i)),C.Marks()-S.KeepMarks
        while up<S.UpgradeTo do local tries=1/U.Chance(up);left-=tries;marks-=U.Fee(up,i.Rarity)*tries;if left<0 or marks<0 then break end;up+=1 end;return up
    end
    -- The weapon that ends up strongest once upgraded, so a better one isn't passed over for being +0. A swap has to be worth it.
    function F.Promise()local best,top;for _,i in ipairs(F.List("Weapons"))do if fits(i.Data,"Weapons")then local v=i.Score/U.Multiplier(i.Up,i.Merge)*U.Multiplier(reachable(i),i.Merge)*(i.Worn and 1.05 or 1);if not top or v>top then best,top=i,v end end end;return best end
    local function inv(action,id)local r=C.Ask("Inventory",{Action=action,Id=id});if not r.ok and not r.success then F.Bad[id]=os.clock()+60;C.H.Errors.Equip=tostring(r.message)end;return r end
    function F.Equip(only)
        for _,k in ipairs({{"Weapons","Equip"},{"Armors","EquipArmor"}})do local b=F.Best(k[1]);if b and not b.Worn and b.Score>0 and(F.Bad[b.Key]or 0)<os.clock()then inv(k[2],b.Key);task.wait(C.Jitter(0.4,0.5))end;if only then return end end
        local all=F.List("Accessories");table.sort(all,function(a,b)return a.Score>b.Score end);local want,slots={},{};for _,i in ipairs(all)do if #want<2 and i.Score>0 and fits(i.Data,"Accessories")and not slots[i.Data.Slot or"Body"]then slots[i.Data.Slot or"Body"]=true;table.insert(want,i)end end
        local keep={};for _,i in ipairs(want)do keep[i.Key]=true end;local missing=false;for _,i in ipairs(want)do missing=missing or not i.Worn end
        if missing then for _,i in ipairs(all)do if i.Worn and not keep[i.Key]then inv("UnequipAccessory",i.Key);task.wait(C.Jitter(0.25,0.35))end end;for _,i in ipairs(want)do if not i.Worn and(F.Bad[i.Key]or 0)<os.clock()then inv("EquipAccessory",i.Key);task.wait(C.Jitter(0.3,0.5))end end end
    end
    function F.Have(id)return tonumber(C.V("Inventory","Materials",id))or 0 end
    -- What a recipe still needs: things the merchant sells, and things only mobs drop.
    local function stock(id)
        local m=C.Mod("Data.Merchant");local shop=m.Shops[C.Travel.Shop or({"Town","Tundra","Desert"})[C.Floor()]or""]
        for _,s in ipairs(shop and shop.Stock or m.Stock)do if s.Item==id and not s.Currency and(shop or not id:find("Hide"))then return s.Price end end
    end
    function F.Missing(id)local buy,hunt,cost={},{},RC.List[id].Marks or 0;for _,m in ipairs(RC.List[id].Materials or{})do local left=m[2]-F.Have(m[1]);if left>0 then local price=stock(m[1]);if price then table.insert(buy,{m[1],left});cost+=price*left else table.insert(hunt,{m[1],left})end end end;return buy,hunt,cost end
    local function target()
        if S.WorkTowards and S.CraftItem~="None"and RC.List[S.CraftItem]then return S.CraftItem,true end;if not C.On("AutoCraft")then return end
        local pick,gain;for _,id in ipairs(RC.Order)do local r=RC.List[id];local d=RC.OnFloor(id)and not RC.Locked(id)and RC.Item(id)
            if d and fits(d,r.Category)and(r.Category~="Weapons"or C.Combat.Wanted(d))and(F.Bad["craft"..id]or 0)<os.clock()then local _,hunt,cost=F.Missing(id);if #hunt==0 and C.Spare(cost)then local mine=F.Best(r.Category,r.Category=="Accessories"and d.Slot or nil);local old=mine and mine.Score or 0;local g=F.Score(r.Category,d)-old*1.05;if g>0 and(not gain or g>gain)then pick,gain=id,g end end end end;return pick
    end
    -- Mobs that drop what the picked item still needs.
    function F.Hunt()if not(S.WorkTowards and RC.List[S.CraftItem])then return end;local _,hunt=F.Missing(S.CraftItem);if #hunt>0 then return hunt[1][1]end end
    -- A shop we couldn't get to is left alone for a while.
    F.Shut={};local function open(job)return(F.Shut[job]or 0)<os.clock()end
    -- The weapon Auto Upgrade works on: the one that ends up strongest, or the worn one without Auto Equip.
    local function chosen()if not C.On("AutoUpgrade")then return end;if C.On("AutoEquip")then local i=F.Promise();if i then return i end end;for _,i in ipairs(F.List("Weapons"))do if i.Worn then return i end end end
    -- What can go. Weapons with the crystal we upgrade with are for dismantling, all the rest is for selling.
    local function junk()
        local up=chosen();local kind=up and crystal(up)
        local best={};for _,c in ipairs({"Weapons","Armors"})do local b=F.Best(c);if b then best[b.Key]=true end end;local next_=F.Promise();if next_ then best[next_.Key]=true end;local blade=(S.UseBow or S.UseStaff)and F.Best("Weapons",nil,true);if blade then best[blade.Key]=true end;local out={Weapons={},Other={}}
        for _,cat in ipairs({"Weapons","Armors","Accessories"})do local bySlot={};for _,i in ipairs(F.List(cat))do local top=cat=="Accessories"and F.Best(cat,i.Data.Slot);if S.SellRarities[i.Rarity]and not i.Worn and not i.Kept and not best[i.Key]and not(top and top.Key==i.Key)and i.Data.Untradeable~=true and(F.Bad[i.Key]or 0)<os.clock()then table.insert(cat=="Weapons"and C.On("AutoDismantle")and not i.Crafted and(not C.On("AutoUpgrade")or crystal(i)==kind)and out.Weapons or out.Other,i)end end end;table.sort(out.Weapons,function(a,b)return(a.Data.SellValue or 0)<(b.Data.SellValue or 0)end);return out
    end
    local function upgradable(few)
        local i=chosen();if i and i.Data.Upgradeable~=false and i.Up<S.UpgradeTo and crystal(i)and F.Have(crystal(i))>=(few or 1)and C.Spare(U.Fee(i.Up,i.Rarity))and(F.Bad["up"..i.Key]or 0)<os.clock()then return i end
    end
    -- The next weapon to dismantle: when the upgrade is out of crystals and the Marks cover both. Without Auto Upgrade, once enough have piled up.
    local function fodder(j,going)
        local w=C.On("AutoDismantle")and j.Weapons[1];if not w then return end;if not C.On("AutoUpgrade")then return(going or #j.Weapons>=S.SellAt)and C.Spare(U.DismantleMarks)and w or nil end
        local i=chosen();return i and i.Data.Upgradeable~=false and i.Up<S.UpgradeTo and crystal(i)and F.Have(crystal(i))<1 and C.Spare(U.DismantleMarks+U.Fee(i.Up,i.Rarity))and(F.Bad["up"..i.Key]or 0)<os.clock()and w or nil
    end
    -- Sell when the bag has enough, on the way to an upgrade, or when it pays for the upgrade we are short of Marks for.
    local function selling(j,up,hurry)
        if not C.On("AutoSell")or #j.Other==0 or not open("Merchant")then return false end;if up or #j.Other>=(hurry and math.max(S.SellAt,20)or S.SellAt)then return true end
        local i=chosen();if hurry or not i or i.Up>=S.UpgradeTo or not crystal(i)or F.Have(crystal(i))<1 then return false end;local fee,sum=U.Fee(i.Up,i.Rarity),0;for _,o in ipairs(j.Other)do sum+=o.Data.SellValue or 0 end;return not C.Spare(fee)and C.Spare(fee-sum)
    end
    -- What Auto Upgrade is doing, or what it is waiting for.
    function F.News()
        if not C.On("AutoUpgrade")then return"Auto Upgrade is off"end;local i=chosen();if not i then return"No weapon to upgrade"end
        local name=(i.Data.DisplayName or i.Id).." +"..i.Up;if i.Data.Upgradeable==false or not crystal(i)then return name.." can't be upgraded"end;if i.Up>=S.UpgradeTo then return name.." is done. Raise Upgrade To + to go on"end
        local fee=U.Fee(i.Up,i.Rarity);return name..(F.Have(crystal(i))<1 and" needs a "..crystal(i):gsub("(%l)(%u)","%1 %2")..(C.On("AutoDismantle")and(F.Bag and F.Bag.Crystals>0 and". Dismantling costs "..U.DismantleMarks.." Marks"or". No weapon in Rarities gives one")or"")or not C.Spare(fee)and" needs "..fee.." Marks"or" is next, up to +"..S.UpgradeTo)
    end
    -- One errand at a time: true while there is something to walk to or finish.
    local function at(place,reach,why,job,fn)
        local spot,sure=C.Travel.Place(place);local function shut()F.Shut[job]=os.clock()+600;F.Next=os.clock()+5;F.Task=nil;F.Came=nil;return false end;if not spot then return shut()end
        if C.Go(spot,reach,why)then C.Halt();if sure==false then F.Came=F.Came or os.clock();if os.clock()-F.Came>6 then C.H.Errors[place]="No "..place:lower().." found in this floor's town";return shut()end;C.Doing("Looking for the "..place:lower());return true end;F.Came=nil;C.Job(job,fn)
        elseif C.Stuck(spot,60)then return shut()end;return true
    end
    -- A bow without arrows can't wait for the quests to be done.
    function F.LowArrows()return(S.UseBow and F.Owned()or C.On("BuyArrows")and C.Combat.Bow(C.Combat.Weapon()))and C.Combat.Arrows()<S.ArrowsBelow and(C.Marks()-S.KeepMarks)//(stock("Arrow")or 3)>=20 end
    -- In a hurry, with a boss up: only arrows, a full bag, or an upgrade with crystals for a few tries. A trip we started gets two minutes to finish.
    function F.Errand(hurry)
        local now=os.clock();if C.H.Jobs.Forge or C.H.Jobs.Merchant or C.H.Jobs.Shrine then return true end;if now<(F.Next or 0)then return false end;local _,_,root=C.Me();if C.Zone(root.Position)~="World"then return false end;hurry=hurry and now>=(F.Trip or 0)
        if not F.Task or now>=(F.Look or 0)then
            F.Look=now+4;F.Task=nil
            if open("Merchant")and F.LowArrows()then local n=math.min(S.ArrowsBelow-C.Combat.Arrows()+100,(C.Marks()-S.KeepMarks)//(stock("Arrow")or 3));F.Task={"Buy",{{"Arrow",n}}}end
            local id=not F.Task and not hurry and target();if id then local buy,hunt,cost=F.Missing(id);if #hunt==0 and C.Spare(cost)and open(#buy>0 and"Merchant"or"Forge")then F.Task=#buy>0 and{"Buy",buy}or{"Craft",id}end end
            if not F.Task then local j,up=junk(),upgradable(hurry and 3);F.Bag={Sell=#j.Other,Crystals=#j.Weapons};up=open("Forge")and(up or not hurry and fodder(j));if selling(j,up,hurry)then F.Task={"Sell",j.Other}elseif up then F.Task={"Upgrade"}end end
            if not F.Task and not hurry and open("Shrine")and C.On("AutoShrine")and C.Floor()==1 and(tonumber(P:GetAttribute("PrayReadyAt"))or 0)<C.Now()then F.Task={"Pray"}end
            if not F.Task then F.Next=now+4;F.Trip=nil elseif not F.Trip then F.Trip=now+120 end
        end
        local t=F.Task;if not t then return false end
        if t[1]=="Buy"then return at("Merchant",10,"Going to the merchant","Merchant",function()for _,b in ipairs(t[2])do local left=b[2];while left>0 do local n=math.min(left,50);local r=C.Ask("Merchant",{Action="Buy",Item=b[1],Amount=n});if not r.ok then F.Next=os.clock()+60;error(tostring(r.message or"Couldn't buy"),0)end;left-=n;task.wait(C.Jitter(0.3,0.5))end end;F.Task=nil end)
        elseif t[1]=="Craft"then return at("Blacksmith",12,"Going to the blacksmith","Forge",function()F.Task=nil;local r=C.Ask("Forge",{Action="Craft",Id=t[2]});if r.ok then S.Session.Crafted+=1;C.Alert("Goal finished","Crafted",t[2]);if S.CraftItem==t[2]and S.WorkTowards then C.Set("WorkTowards",false)end else F.Bad["craft"..t[2]]=os.clock()+300;error(tostring(r.message or"Couldn't craft"),0)end;task.wait(0.8)end)
        elseif t[1]=="Upgrade"then return at("Blacksmith",12,"Going to the blacksmith","Forge",function()
            F.Task=nil;for _=1,90 do if not C.H.Alive then break end;local i=upgradable();local w=not i and fodder(junk(),true);if not i and not w then break end
                if i then local r=C.Ask("Forge",{Action="Upgrade",Id=i.Key});F.LastUpgrade=r;if r.message and not r.ok and r.success==nil and r.upgraded==nil then F.Bad["up"..i.Key]=os.clock()+20 end;S.Session.Upgrades+=1;C.Doing("Upgrading "..(i.Data.DisplayName or i.Id).." +"..i.Up);task.wait(1.7)
                else local had=F.Have(crystal(w));C.Doing("Dismantling "..(w.Data.DisplayName or w.Id));local r=C.Ask("Forge",{Action="Dismantle",Id=w.Key});if r.ok then S.Session.Sold+=1;local t0=os.clock();repeat task.wait(0.2)until F.Have(crystal(w))>had or os.clock()-t0>3 else F.Bad[w.Key]=os.clock()+600;C.H.Errors.Dismantle=tostring(r.message)end;task.wait(0.5)end
            end end)
        elseif t[1]=="Sell"then return at("Merchant",10,"Going to the merchant","Merchant",function()F.Task=nil;for n,i in ipairs(t[2])do if not C.On("AutoSell")or not C.H.Alive then break end;C.Doing(("Selling %d of %d"):format(n,#t[2]));local r=C.Ask("Sell",{Action="Sell",Category=i.Cat,Key=i.Key,Amount=1});if r.ok then S.Session.Sold+=1 else F.Bad[i.Key]=os.clock()+600;C.H.Errors.Sell=tostring(r.message)end;task.wait(C.Jitter(0.3,0.6))end end)
        else return at("Shrine",20,"Going to the shrine","Shrine",function()F.Task=nil;local r=C.Ask("Shrine",{Action="Pray"});F.Next=os.clock()+(r.ok and 12 or 120);if r.ok then C.Alert("Goal finished","Prayed at the shrine",tostring(r.message or""));task.wait(3)end end)end
    end
    -- Cheapest skill the points and Marks allow, weapon tree first.
    function F.Learn()
        local T=C.Mod("Data.SkillTrees");local race,blessing,lineage=P:GetAttribute("Race"),P:GetAttribute("Blessing"),P:GetAttribute("Lineage");local w=C.Combat.Weapon();if not w then return end
        local trees=T.Resolve({WeaponData=w,Race=race,Blessing=blessing});local spent={};for _,o in ipairs(C.D("SkillTrees")and C.D("SkillTrees"):GetChildren()or{})do spent[o.Name]=o.Value end
        for _,kind in ipairs({"Weapon","Movement","Blessing","Race","Ki"})do local key=trees[kind];local tree=key and T.Trees[key];if tree then
            local set=T.WithGiven(key,T.Decode(spent[key]),C.V("KeptNodes",key));local points=T.Available(key,C.Level(),tonumber(C.V("BonusSkillPoints"))or 0,spent);local best,cost
            for id,n in pairs(tree.Nodes)do if not set[id]and not n.Given and not n.Moonstones and n.Cost<=points and not F.Bad[key..id]and T.Blocker(key,set,id,race,lineage)==nil and C.Spare(T.MarkCost(n))and(not cost or n.Cost<cost)then best,cost=id,n.Cost end end
            if best then local r=C.Ask("Skills",{Action="Unlock",Tree=key,Node=best});if r.ok then S.Session.Skills+=1;F.LastLearned=key.." "..best else F.Bad[key..best]=true;C.H.Errors.Learn=tostring(r.message)end;return true end
        end end
    end
    local known={"ZEUSXMAS","LASTXMASRESTART","ANUBISFIX","FORTHECOM","LOVEUGUYS","ANUBIS","SUNSHINE","WRATH","WHODECIDEDTHAT","400CCU","500CCU","IBYISGOATED","UPDATESOON","XMAS","FADE","FLOOR3NEW","LOVEYAGUYS","REWORK"}
    function F.Codes(again)
        local list=table.clone(known);for _,e in ipairs(C.Mod("Data.UpdateLog").Entries or{})do for _,s in ipairs(e.Sections or{})do if tostring(s.Title):find("^Code")then for _,l in ipairs(s.Lines or{})do local code=tostring(l):match("^([%w_]+) %- ");if code and not table.find(list,code:upper())then table.insert(list,code:upper())end end end end end
        local won,done=0,{};for _,o in ipairs(C.D("RedeemedCodes")and C.D("RedeemedCodes"):GetChildren()or{})do done[o.Name:upper()]=true end
        for _,code in ipairs(list)do if not done[code]and(again or not S.TriedCodes[code])then
            for _=1,3 do local r=C.Ask("Settings",{Action="Redeem",Code=code});local text=tostring(r.message or""):lower();if r.ok then won+=1 end;C.Say("FreeInfo","Code "..code..": "..tostring(r.message or(r.ok and"redeemed"or"refused")));local wait=tonumber(text:match("(%d+)%s*s"));if not r.ok and(wait or text:find("slow")or text:find("wait"))then task.wait(math.min((wait or 5)+1,65))else S.TriedCodes[code]=true;break end end;task.wait(1.5);if not C.H.Alive then return end
        end end
        C.Save();C.Say("FreeInfo",won.." new codes redeemed")
    end
    function F.Tick()
        local now=os.clock();if(S.UseBow or S.UseStaff or C.On("AutoEquip"))and now>=(F.NextWear or 0)then F.NextWear=now+5;C.Job("Equip",function()F.Equip(not C.On("AutoEquip"))end)end
        if C.On("AutoLearn")and now>=(F.NextLearn or 0)then F.NextLearn=now+3;C.Job("Learn",function()if not F.Learn()then F.NextLearn=os.clock()+20 end end)end
        if C.On("AutoCodes")and now>=(F.NextCodes or 0)then F.NextCodes=now+1800;C.Job("Codes",F.Codes)end
        if now>=(F.NextInfo or 0)then F.NextInfo=now+2;C.Say("UpgradeInfo",F.News());local id=S.CraftItem;if RC.List[id]then local rows={(RC.Item(id)and RC.Item(id).DisplayName or id).." · level "..RC.Level(id).." · "..(RC.List[id].Marks or 0).." Marks"};for _,m in ipairs(RC.List[id].Materials or{})do table.insert(rows,m[1].." "..F.Have(m[1]).."/"..m[2])end;C.Say("CraftInfo",table.concat(rows,"\n"))else C.Say("CraftInfo","No item picked")end end
    end
    return F
end

local function installFarm(C)
    local H,S,P=C.H,C.S,C.P
    local F={Name="Farm",Bad={},Roam={}};C.Farm=F;local Q,B=C.Mod("Data.Quests"),C.Combat
    local mobNames,drops,bosses={},{},{};for _,m in ipairs(C.RS.Modules.Data.Mobs:GetChildren())do local d=B.Info(m.Name);if d then d.Id=m.Name;for _,x in ipairs(d.drops or{})do if x.itemId then drops[x.itemId]=drops[x.itemId]or{};table.insert(drops[x.itemId],m.Name)end end end end
    local homes=C.RS:FindFirstChild("MobHomes");local spawns=C.RS:FindFirstChild("BossSpawns");local local_={}
    for id in pairs(homes and homes:GetAttributes()or{})do local_[id]=true end;for _,m in ipairs(B.Mobs:GetChildren())do local_[B.Type(m)]=true end;if C.Floor()==1 then for _,id in ipairs({"Beholder","MossShaman"})do local_[id]=true end end
    for id in pairs(local_)do local d=B.Info(id);if d and not d.boss then table.insert(mobNames,id)end end;table.sort(mobNames,function(a,b)return B.Info(a).level<B.Info(b).level end)
    for _,s in ipairs(spawns and spawns:GetChildren()or{})do local id=s:GetAttribute("MobType");if id and not table.find(bosses,id)then table.insert(bosses,id)end end;table.sort(bosses,function(a,b)return(B.Info(a)and B.Info(a).level or 0)<(B.Info(b)and B.Info(b).level or 0)end)
    local materials={"None"};for id,list in pairs(drops)do local cat=C.Mod("Data.Rarities").FindItem(id);if cat=="Materials"then for _,m in ipairs(list)do if local_[m]then table.insert(materials,id);break end end end end;table.sort(materials,function(a,b)return a=="None"or b~="None"and a<b end)

    local presets={["Level up fast"]={"AutoFarm","AutoQuest","FarmBetween","QuestChests","AutoEquip","AutoLearn","UseSkills","AutoParry","AutoDodge","RunHeal","AutoRespawn","AttackNear"},["Quests only"]={"AutoQuest","QuestChests","UseSkills","AutoParry","AutoDodge","RunHeal","AutoRespawn"},["Boss hunter"]={"AutoBoss","AutoFarm","UseSkills","UseForms","AutoParry","AutoDodge","AutoDefend","RunHeal","AutoRespawn","AutoEquip"},["Gear up"]={"AutoFarm","AutoEquip","AutoUpgrade","AutoCraft","AutoSell","AutoDismantle","UseSkills","AutoParry","AutoDodge","RunHeal","AutoRespawn"},["Overnight"]={"PlayForMe","AutoRejoin","AutoExecute","RestartStuck","AntiAFK","AutoRespawn"}}
    local full=C.Section("Farm","Full Progression");C.Toggle(full,"Play the Game for Me","PlayForMe",nil,"Quests, mobs, chests, skills, gear and bosses");C.Drop(full,"First Weapon","FirstWeapon",{"Rapier","IronSpear","Dagger","Bow"});C.Drop(full,"Preset","Preset",{"Level up fast","Quests only","Boss hunter","Gear up","Overnight"})
    C.Button(full,"Apply Preset","ApplyPreset",function()local on={};for _,k in ipairs(presets[S.Preset])do on[k]=true end;for _,list in pairs(presets)do for _,k in ipairs(list)do if not on[k]then C.Set(k,false)end end end;for k in pairs(on)do C.Set(k,true)end;C.AutoExecute:Arm();C.Status(S.Preset.." applied")end)
    local mob=C.Section("Farm","Mobs");C.Toggle(mob,"Auto Farm","AutoFarm");C.Multi(mob,"Mobs","Mobs",mobNames,false);C.Number(mob,"Levels Above Me","LevelsAbove",0,30);C.Toggle(mob,"Leave Mobs Others Fight","LeaveOthers");C.Toggle(mob,"Attack What Comes Close","AttackNear");C.Toggle(mob,"Farm a Material","FarmMaterial");C.Drop(mob,"Material","Material",materials)
    local boss=C.Section("Farm","Bosses");C.Toggle(boss,"Auto Boss","AutoBoss",nil,"Fights the ones you can beat, or whichever you pick");C.Multi(boss,"Bosses","Bosses",bosses,false);C.Toggle(boss,"Go Into the Tower Dungeon","RootHalls",nil,"Root Halls on floor 1, Sanctuary on floor 2");C.Number(boss,"Boss Levels Above Me","BossAbove",0,60);C.Number(boss,"Go In From Level","HallsFrom",1,120);C.Label(boss,"BossTimers","Reading boss timers")
    local prog=C.Section("Farm","Progress","Right");C.Label(prog,"Progress","Idle")
    local quest=C.Section("Farm","Quests","Right");local tiers={"F","C","B","A","S"};C.Toggle(quest,"Auto Quest","AutoQuest")
    local names,order={},{};for id,d in pairs(Q.Definitions)do if d.Objective.Kind=="Defeat"and Q.OnThisFloor(id)then names[id]=d.Name;table.insert(order,id)end end;table.sort(order,function(a,b)local x,y=Q.Definitions[a].LevelRequirement or 1,Q.Definitions[b].LevelRequirement or 1;if x~=y then return x<y end;return a<b end);for i,id in ipairs(order)do order[i]=names[id]end
    C.Multi(quest,"Only These Quests","PickQuests",order,false,function()F.NextOffer=0;F.Offer=nil end);C.Toggle(quest,"Auto Claim Chests","QuestChests");C.Multi(quest,"Chests","ChestTiers",tiers,false);C.Number(quest,"Go Back for a Chest","ChestRange",50,3000," studs");C.Drop(quest,"Take First","QuestOrder",{"Best XP","Most Marks","Best chest","Fastest","Closest"})
    local boards={"Best for my level"};for _,b in ipairs(Q.BoardOrder)do if(Q.Boards[b].Floor or 1)==C.Floor()then table.insert(boards,b)end end;C.Drop(quest,"Quest Board","QuestBoard",boards);C.Multi(quest,"Quest Tiers","QuestTiers",tiers,false);C.Number(quest,"Quests at Once","QuestsAtOnce",1,3);C.Number(quest,"Quest Levels Above Me","QuestLevels",0,30);C.Number(quest,"Quest Levels Below Me","QuestBelow",0,100);C.Number(quest,"Most Kills","MostKills",1,100);C.Number(quest,"Farthest Mobs","FarthestMobs",300,9000," studs")
    C.Multi(quest,"Only Quests For","OnlyMobs",mobNames,false);C.Multi(quest,"Never Quests For","NeverMobs",mobNames,false);C.Toggle(quest,"Refill as Soon as One Is Done","QuestRefill");C.Toggle(quest,"Farm Mobs Between Quests","FarmBetween");C.Toggle(quest,"Take Boss Quests","BossQuests");C.Toggle(quest,"Drop Quests I Can't Do","DropQuests")

    local function any(t)return next(t)~=nil end
    -- Middles of the areas a kind of mob lives in.
    local regions;local function areas(id)
        if not regions then regions={};for _,r in ipairs(C.Mod("Data.Regions").List)do if r.Name and not regions[r.Name]then local b,c=r.Box,r.Circle;if b then regions[r.Name]={(b[1]+b[3])/2,(b[2]+b[4])/2,math.min(math.abs(b[3]-b[1]),math.abs(b[4]-b[2]))/2}elseif c then regions[r.Name]={c[1],c[2],c[3]or 60}end end end end
        local out={};local marked=C.RS:FindFirstChild("QuestAreas")and C.RS.QuestAreas:FindFirstChild(id);for _,v in ipairs(marked and marked:GetChildren()or{})do if v:IsA("Vector3Value")then table.insert(out,{v.Value.X,v.Value.Z,tonumber(v:GetAttribute("Radius"))or 50})end end;if #out>0 then return out end
        for name in tostring(homes and homes:GetAttribute(id)or""):gmatch("[^,]+")do local r=regions[name:match("^%s*(.-)%s*$")];if r then table.insert(out,r)end end
        if #out==0 then for _,s in ipairs(spawns and spawns:GetChildren()or{})do if s:GetAttribute("MobType")==id then local p=s:GetAttribute("Position");table.insert(out,{p.X,p.Z,60})end end end;return out
    end
    local function taken(m)
        local by=m:GetAttribute("ChasingPlayer");if by and by~=""and by~=P.Name then local p=game:GetService("Players"):FindFirstChild(tostring(by));if p and not C.Friend(p)then return true end end
        local at=B.Root(m).Position;for _,p in ipairs(game:GetService("Players"):GetPlayers())do local r=p~=P and p.Character and p.Character:FindFirstChild("HumanoidRootPart");if r and C.Flat(r.Position,at)<16 then return true end end;return false
    end
    -- Best live mob: what it's worth for the time it takes to reach and beat.
    function F.Pick(kinds,opts)
        local _,_,root=C.Me();if not root then return end;opts=opts or{};local me,zone,dps,lv=root.Position,C.Zone(root.Position),B.Dps(),C.Level();local best,top
        for _,m in ipairs(B.Mobs:GetChildren())do local id=B.Type(m);local d=B.Info(id)
            if d and B.Alive(m)and(kinds and kinds[id]or not kinds and not d.boss)and(B.Skip[m]or 0)<os.clock()and(kinds or(B.Away[id]or 0)<os.clock())and(opts.AnyLevel or(d.level or 1)<=lv+S.LevelsAbove)and m:GetAttribute("AegisProtected")~=true then
                local at=B.Root(m).Position;local gap=C.Flat(at,me);if C.Zone(at)==zone and gap<=(opts.Range or 1e9)and not(C.On("LeaveOthers")and not opts.Shared and taken(m))then
                    local time=(d.health or 10)/dps*1.4+gap/22+1.5;local v=opts.Nearest and-gap or(d.experience or 1)/time;if m==B.Target then v=v>0 and v*1.6 or v*0.5 end;if not top or v>top then best,top=m,v end end
            end
        end;return best
    end
    -- Nothing of that kind in sight: go through the places it lives.
    function F.Search(id,why)
        local spots=areas(id);if #spots==0 then return false end;local r=F.Roam[id]or{Index=1,Turn=0};F.Roam[id]=r;local s=spots[(r.Index-1)%#spots+1];local a=math.rad(r.Turn*137);local out=r.Turn==0 and 0 or math.min(s[3]*0.6,60+r.Turn*25);local at=C.Ground(s[1]+math.cos(a)*out,s[2]+math.sin(a)*out);local _,_,root=C.Me()
        if C.Zone(at)~=C.Zone(root.Position)then return false end;if C.Go(at,20,why or("Looking for "..id))or C.Stuck(at,30)then r.Turn+=1;if r.Turn>5 then r.Turn=0;r.Index+=1 end end;return true
    end
    function F.Hunt(kinds,why,opts)
        if C.OnBreak()then return true end
        local m=F.Pick(kinds,opts);if m then B.Fight(m,why);return true end;if not kinds then return false end
        local first;for id in pairs(kinds)do local d=B.Info(id);if d and(opts and opts.AnyLevel or(d.level or 1)<=C.Level()+S.LevelsAbove)and #areas(id)>0 and(not first or(d.experience or 0)>(B.Info(first).experience or 0))then first=id end end;return first~=nil and F.Search(first)
    end

    -- Quests
    local function folder(n)return C.D("Quests",n)end
    function F.Active()local out={};for _,o in ipairs(folder("Active")and folder("Active"):GetChildren()or{})do local d=Q.Definitions[o.Name];if d and d.Objective.Kind=="Defeat"and Q.OnThisFloor(o.Name)then table.insert(out,{Id=o.Name,Def=d,Done=tonumber(o.Value)or 0})end end;return out end
    -- The game counts only this floor's quests for its limit. Those of another floor stay open there and can't be dropped from here.
    function F.Count()local n=0;for _,o in ipairs(folder("Active")and folder("Active"):GetChildren()or{})do if Q.OnThisFloor(o.Name)then n+=1 end end;return n end
    function F.Room()return math.min(S.QuestsAtOnce,Q.MaxActive)-F.Count()end
    -- Errands from people: letters and places to visit, and the first lessons of a new character.
    function F.Story()
        if H.Jobs.Lesson then return true end;local _,_,root=C.Me();for _,o in ipairs(folder("Active")and folder("Active"):GetChildren()or{})do local d=Q.Definitions[o.Name];local kind=d and d.Objective.Kind
            if kind=="Visit"and Q.OnThisFloor(o.Name)and(F.Bad[o.Name]or 0)<os.clock()then local area=C.RS:FindFirstChild("QuestAreas")and C.RS.QuestAreas:FindFirstChild(d.Objective.Area);local v=area and area:FindFirstChildWhichIsA("Vector3Value",true);local spot=v and v.Value or d.Objective.Spot;local at=Vector3.new(spot.X,spot.Y,spot.Z)
                if C.Go(at,math.max((d.Objective.Radius or 12)*0.4,4),"Going to "..(d.Objective.Label or d.Name))then C.Doing("At "..(d.Objective.Label or d.Name));for _,p in ipairs(workspace:GetPartBoundsInRadius(root.Position,14))do local x=p:FindFirstChildOfClass("ProximityPrompt");if x and x.Enabled and os.clock()>=(F.NextAsk or 0)then F.NextAsk=os.clock()+2;C.Prompt(x)end end elseif C.Stuck(at,60)then F.Bad[o.Name]=os.clock()+600 end;return true
            elseif o.Name=="LearningMechanics"and os.clock()>=(F.NextLesson or 0)then F.NextLesson=os.clock()+8;C.Job("Lesson",function()local s=C.Mod("Controllers.Skills");for i=1,3 do C.Call(s.Cast,"Parry");task.wait(1.2);local b=C.Body();if i<3 and b then C.Call(b.Dodge,b,"S");task.wait(1.5)end end end);return true
            elseif o.Name=="CraftLeather"and S.CraftItem~="LeatherArmor"and not S.WorkTowards then C.Set("WorkTowards",true);S.CraftItem="LeatherArmor";C.UI.CraftItem:UpdateSelection("LeatherArmor")end end;return false
    end
    local function distance(id)local _,_,root=C.Me();local near=1e9;for _,m in ipairs(B.Mobs:GetChildren())do if B.Type(m)==id and B.Alive(m)then near=math.min(near,C.Trip(root.Position,B.Root(m).Position))end end;if near==1e9 then for _,a in ipairs(areas(id))do near=math.min(near,C.Trip(root.Position,Vector3.new(a[1],0,a[2])))end end;return near end
    -- Bosses pay little for the time they take, so without being asked for one only those that fall quickly are worth it.
    local function easy(id)local d=B.Info(id);return S.Bosses[id]==true or d~=nil and(d.level or 1)<=C.Level()and(d.health or 0)/B.Dps()<=40 end
    local function worth(id)local d=B.Info(id);return not(d and d.boss)or(S.BossQuests or S.PlayForMe)and F.Beatable(id)or easy(id)end
    -- Boards too far off to be loaded are remembered from an earlier visit, or taken to be at the beacon of the same name.
    local function boardAt(board,model)
        S.BoardSpots=S.BoardSpots or{};if model then local at=model:GetPivot().Position;S.BoardSpots[board]={at.X,at.Y,at.Z};return at end;local at=S.BoardSpots[board];at=at and Vector3.new(table.unpack(at))or C.Travel.At((board:gsub("_Board$","")));if not at then return end
        local _,_,root=C.Me();if C.Flat(at,root.Position)<50 then F.Bad["board"..board]=os.clock()+300 end;return(F.Bad["board"..board]or 0)<os.clock()and at or nil
    end
    -- One kill counts for every open quest that wants that mob, so the best set is the one that shares its kills.
    function F.Choose(list,room)
        local _,_,root=C.Me();local dps=B.Dps();local cost,base={},{};for _,q in ipairs(F.Active())do local o=q.Def.Objective;if worth(o.Mob)then base[o.Mob]=math.max(base[o.Mob]or 0,(o.Count or 1)-q.Done)end end
        local boards={};for _,q in ipairs(list)do boards[q.Board]=boards[q.Board]or{};if #boards[q.Board]<12 then table.insert(boards[q.Board],q)end end;local best,top
        for _,all in pairs(boards)do local size=math.min(room,#all);local set={};local walk=C.Flat(all[1].At,root.Position)/22
            local function score()local kills=table.clone(base);local xp,time=0,walk;for _,q in ipairs(set)do kills[q.Mob]=math.max(kills[q.Mob]or 0,q.Count);xp+=q.XP end
                for id,n in pairs(kills)do local d=B.Info(id);cost[id]=cost[id]or{(d.health or 10)/dps*1.4+4,distance(id)/22};time+=n*cost[id][1]+cost[id][2];xp+=n*(d.experience or 0)end;local v=xp/time;if not top or v>top then best,top=table.clone(set),v end end
            local function add(from)if #set==size then score();return end;for i=from,#all do table.insert(set,all[i]);add(i+1);table.remove(set)end end;add(1)
        end;return best
    end
    function F.Fits(id,d)
        local o=d.Objective;local info=B.Info(o.Mob);if o.Kind~="Defeat"or not info then return false end;if any(C.Here("PickQuests"))then return S.PickQuests[d.Name]==true end;local lv=C.Level()
        if info.boss then if d.Miniboss and not S.BossQuests and not S.PlayForMe or not worth(o.Mob)or not F.Reachable(o.Mob)then return false end elseif math.max(d.LevelRequirement or 1,info.level or 1)>lv+S.QuestLevels then return false end
        return S.QuestTiers[d.Tier]==true and(o.Count or 1)<=S.MostKills and(not any(C.Here("OnlyMobs"))or S.OnlyMobs[o.Mob]==true)and not S.NeverMobs[o.Mob]and distance(o.Mob)<=S.FarthestMobs
    end
    -- The mobs around my level that live in this part of the floor, and the lowest level still worth doing. Past the strongest ones here, those are what counts.
    function F.Near()
        local lv=C.Level();local _,_,root=C.Me();local zone=C.Zone(root.Position);local all,top={},0
        for _,id in ipairs(mobNames)do local l=B.Info(id).level or 1;if l<=lv+S.LevelsAbove and(B.Away[id]or 0)<os.clock()then for _,a in ipairs(areas(id))do if C.Zone(Vector3.new(a[1],0,a[2]))==zone then all[id]=l;top=math.max(top,l);break end end end end
        local bar=math.min(lv-S.QuestBelow,top);for id,l in pairs(all)do if l<bar then all[id]=nil end end;return all,bar
    end
    -- Every quest on offer that passes the filters, best first.
    function F.Offers()
        local out,now,picky={},C.Now(),any(C.Here("PickQuests"));local window,hour=Q.Window(now),Q.MinibossHour(now);local models=Q.BoardModels();local _,_,root=C.Me();local zone=C.Zone(root.Position);local lv,dps=C.Level(),B.Dps();local near,bar=F.Near();local level=0
        for _,board in ipairs(Q.BoardOrder)do local at=(Q.Boards[board].Floor or 1)==C.Floor()and(picky or S.QuestBoard=="Best for my level"or S.QuestBoard==board)and boardAt(board,models[board]);if at and C.Zone(at)==zone then
            local list=table.clone(Q.Offers(window,board));if picky or S.BossQuests or S.PlayForMe then for _,id in ipairs(Q.MinibossOffers(hour,board))do table.insert(list,id)end end
            for _,id in ipairs(list)do local d=Q.Definitions[id];local t=tonumber(C.V("Quests","Taken",id));if d and not(folder("Active")and folder("Active"):FindFirstChild(id))and t~=window and t~=-hour and(F.Bad[id]or 0)<os.clock()and F.Fits(id,d)then
                local r=Q.RewardFor(id,nil,lv);local info=B.Info(d.Objective.Mob);local n=d.Objective.Count or 1;local gap=distance(d.Objective.Mob);local time=n*((info.health or 10)/dps*1.4+4)+gap/22+10;local xp=(r.Experience or 0)+n*(info.experience or 0)
                local v=S.QuestOrder=="Most Marks"and(r.Marks[1]+r.Marks[2])/time or S.QuestOrder=="Best chest"and table.find(tiers,d.Tier)*1e4-time or S.QuestOrder=="Fastest"and-time or S.QuestOrder=="Closest"and-gap or xp/time
                local last=info.boss and not(picky or S.Bosses[d.Objective.Mob]or S.BossQuests);local l=(picky or info.boss)and 1e9 or math.max(d.LevelRequirement or 1,info.level or 1);if l<1e9 then level=math.max(level,l)end
                table.insert(out,{Id=id,Board=board,At=at,Value=v,Mob=d.Objective.Mob,Count=n,XP=r.Experience or 0,Level=l,Last=last})end end
        end end
        -- Quests far under my level are left alone. With nothing better on offer the mobs of my level are farmed instead, or without that the highest of the low ones are taken.
        if level<bar then bar=(S.PlayForMe or S.FarmBetween)and any(near)and bar or level-3 end
        -- Playing for me, time counts instead of level: a quest is worth it when it pays more XP a second, walk included, than fighting the mobs of my level.
        local fast=S.PlayForMe and S.QuestOrder=="Best XP"and not picky;local farm=0;if fast then for id in pairs(near)do local d=B.Info(id);farm=math.max(farm,(d.experience or 0)/((d.health or 10)/dps*1.4+4))end end
        for i=#out,1,-1 do local q=out[i];if fast and q.Level<1e9 and q.Value<=farm or not fast and q.Level<bar then table.remove(out,i)end end
        -- Miniboss quests come next, before farming without a quest, and only those of one boss at a time.
        local main=false;for _,q in ipairs(out)do main=main or not q.Last end;for _,q in ipairs(F.Active())do local id=q.Def.Objective.Mob;main=main or(B.Info(id)or{}).boss and worth(id)and F.Open(id)end
        table.sort(out,function(a,b)return a.Value>b.Value end);local one=out[1]and out[1].Mob;for i=#out,1,-1 do if out[i].Last and(main or out[i].Mob~=one)then table.remove(out,i)end end;return out
    end
    local function takeFrom()
        if os.clock()<(F.NextOffer or 0)then return F.Offer end;F.NextOffer=os.clock()+3;F.Offer=nil;local room=F.Room();if room<=0 then return end;local list=F.Offers();if #list>0 and S.QuestOrder=="Best XP"and not any(C.Here("PickQuests"))then list=F.Choose(list,room)or list end;F.Offer=list[1]and{Board=list[1].Board,At=list[1].At,List=list}or nil;return F.Offer
    end
    -- A picked quest on a board takes the place of one that wasn't picked and hasn't been started.
    local function swap(active)
        if any(C.Here("PickQuests"))and F.Room()<=0 and os.clock()>=(F.NextSwap or 0)then F.NextSwap=os.clock()+10;for _,q in ipairs(active)do if q.Done==0 and not S.PickQuests[q.Def.Name]and #F.Offers()>0 then C.Job("Drop quest",function()local r=C.Ask("Quests",{Action="Abandon",Id=q.Id});if not r.ok then H.Errors.Quest=tostring(r.message)end;F.NextOffer=0 end);return true end end end;return false
    end
    -- Goes to the board with the best quests on offer and takes them.
    local function collect()
        local o=takeFrom();if not o then return false end
        -- A closed beacon beside the board is opened first, so later trips can use it.
        if S.PlayForMe and C.Travel.Unlock(o.At)then return true end
        if C.Go(o.At,18,"Going to the quest board")then C.Halt();C.Job("Quests",function()F.Offer=nil;F.NextOffer=0
            for _,q in ipairs(o.List)do if q.Board==o.Board then if F.Room()<=0 then break end;local r=C.Ask("Quests",{Action="Take",Id=q.Id,Pinned=true});F.LastTake=r;if not r.ok then F.Bad[q.Id]=os.clock()+300;H.Errors.Quest=tostring(r.message)end;task.wait(C.Jitter(0.4,0.8))end end end)
        elseif C.Stuck(o.At,45)then F.NextOffer=os.clock()+120;F.Offer=nil end;return true
    end
    -- With Auto Boss: only picks up the quests that were picked by hand, and leaves the fighting to the boss farm.
    function F.Collect()
        if H.Jobs.Quests then C.Doing("Taking quests");return true end;if not(C.On("AutoQuest")and any(C.Here("PickQuests")))then return false end;return swap(F.Active())or F.Room()>0 and collect()
    end
    -- A boss that is up, or coming back soon enough to wait for.
    function F.Open(id)local s=F.Spawn(id);return s~=nil and(F.Bad["boss"..id]or 0)<os.clock()and(s.Up or not s.Never and s.Back>-60)and F.Reachable(id)end
    function F.Quest()
        if H.Jobs.Quests then C.Doing("Taking quests");return true end;local active={};for _,q in ipairs(F.Active())do if worth(q.Def.Objective.Mob)then table.insert(active,q)end end
        -- Every place taken by quests we won't do: give up the ones not started, or else the least advanced, so new ones fit.
        if #active==0 and F.Room()<=0 and os.clock()>=(F.NextFree or 0)then F.NextFree=os.clock()+15
            if #F.Offers()>0 then local drop={};for _,o in ipairs(folder("Active"):GetChildren())do local d=Q.Definitions[o.Name];if d and d.Objective.Kind=="Defeat"and Q.OnThisFloor(o.Name)then table.insert(drop,{Id=o.Name,Done=tonumber(o.Value)or 0})end end;table.sort(drop,function(a,b)return a.Done<b.Done end)
                if drop[1]then C.Job("Drop quest",function()for i,q in ipairs(drop)do if i==1 or q.Done==0 then local r=C.Ask("Quests",{Action="Abandon",Id=q.Id});if r.ok then F.Bad[q.Id]=os.clock()+900 else H.Errors.Quest=tostring(r.message)end;task.wait(C.Jitter(0.4,0.5))end end;F.NextOffer=0 end);return true end end end
        if S.DropQuests and os.clock()>=(F.NextDrop or 0)then F.NextDrop=os.clock()+20;for _,q in ipairs(active)do local info=B.Info(q.Def.Objective.Mob);if info and(info.level or 1)>C.Level()+math.max(S.QuestLevels,S.LevelsAbove)+3 and not(q.Def.Miniboss and F.Beatable(q.Def.Objective.Mob))then F.Bad[q.Id]=os.clock()+900;C.Job("Drop quest",function()C.Ask("Quests",{Action="Abandon",Id=q.Id})end);return true end end end
        if swap(active)then return true end
        -- Everything held is finished before going back to a board, unless refilling is switched on. Picked quests come before ones that weren't.
        local mine=any(C.Here("PickQuests"));for _,q in ipairs(active)do mine=mine and not S.PickQuests[q.Def.Name]end
        local kinds,held={},{};for _,q in ipairs(active)do local id=q.Def.Objective.Mob;if(B.Info(id)or{}).boss then if F.Open(id)then held[id]=math.max(held[id]or 0,q.Done)end else kinds[id]=true end end;if not held[F.Stick]then F.Stick=nil end
        -- Ordinary quests first. Then one boss, staying with it until its quests are done, before looking at the boards or another boss again.
        if not F.Stick then
            if(#active==0 or S.QuestRefill or mine or S.PlayForMe and not any(kinds))and collect()then return true end;if any(kinds)and F.Hunt(kinds,"Quest:",{AnyLevel=true})then return true end
            local top;for id,done in pairs(held)do local s=F.Spawn(id);local v=(done>0 and 1e4 or 0)-(s.Up and 0 or math.max(s.Back,0))-distance(id)/22;if not top or v>top then F.Stick,top=id,v end end
        end
        if F.Stick then F.Raid(F.Stick);return true end
        return false
    end
    C.Watch=function()local done=folder("Completed");if not done or F.Watching==done then return end;F.Watching=done;local function hook(o,new)if new then S.Session.Quests+=1;C.Alert("Quest","Quest done",(Q.Definitions[o.Name]or{}).Name or o.Name)end;C.Connect(o.Changed,function()S.Session.Quests+=1;C.Alert("Quest","Quest done",(Q.Definitions[o.Name]or{}).Name or o.Name)end)end;for _,o in ipairs(done:GetChildren())do hook(o)end;C.Connect(done.ChildAdded,function(o)hook(o,true)end)end
    -- Own quest chests within the chosen distance.
    function F.Chest()
        if H.Jobs.Chest then return true end;local box=workspace:FindFirstChild("QuestChests");local _,_,root=C.Me();local best,near
        for _,m in ipairs(box and box:GetChildren()or{})do local tier=m:GetAttribute("Tier");if m:IsA("Model")and m:GetAttribute("OwnerUserId")==P.UserId and m:GetAttribute("OpenedAt")==nil and m:GetAttribute("Held")~=true and(not tier or S.ChestTiers[tier])and(F.Bad[m]or 0)<os.clock()then local at=m:GetPivot().Position;local d=C.Flat(at,root.Position);if d<=S.ChestRange and C.Zone(at)==C.Zone(root.Position)and(not near or d<near)then best,near=m,d end end end
        if not best then return false end;local at=best:GetPivot().Position
        if C.Go(at,8,"Going to a chest")then C.Job("Chest",function()task.wait(C.Jitter(0.3,0.6));local r=C.Ask("QuestChest",{Id=best:GetAttribute("ChestId")});F.LastChest=r;if r.ok then S.Session.Chests+=1;F.Bad[best]=os.clock()+60 else F.Bad[best]=os.clock()+5 end;task.wait(C.Jitter(0.2,0.5))end)elseif C.Stuck(at,25)then F.Bad[best]=os.clock()+120 end;return true
    end

    -- Bosses
    function F.Spawn(id)local best;local mine=id=="Vespera"and P:GetAttribute("InVespera");for _,s in ipairs(spawns and spawns:GetChildren()or{})do if s:GetAttribute("MobType")==id and(not mine or s.Name=="VesperaCave"..tostring(mine))then local up=s:GetAttribute("Alive")==true;local back=(tonumber(s:GetAttribute("RespawnAt"))or 0)-C.Now();if not best or up then best={Up=up,Back=back,At=s:GetAttribute("Position"),Never=s:GetAttribute("NoRespawn")==true}end end end;return best end
    function F.Beatable(id)local d=B.Info(id);return d~=nil and S.Bosses[id]==true or d~=nil and(B.Fell[id]or 0)<3 and(d.level or 1)<=C.Level()+S.BossAbove and(d.health or 0)/B.Dps()<900 end
    function F.Reachable(id)local s=F.Spawn(id);if not s then return false end;local _,_,root=C.Me();local z,mine=C.Zone(s.At),C.Zone(root.Position);if z=="Cave"then return mine==z or C.Level()>=30 end;if z=="Igris"or mine=="Igris"then return z==mine or z=="Igris"and S.Bosses[id]==true end;return z==mine or z=="Azure"or z=="World"and mine~="Igris"and(mine~="Halls"or not C.On("RootHalls")or S.Bosses[id]==true)or z~="Igris"and(C.On("RootHalls")and C.Level()>=S.HallsFrom or S.Bosses[id]==true and(C.Floor()~=1 or C.V("Defeated","Moonfang")==true))end
    -- Auto Boss switched on by hand means bosses and nothing else, and staying where the boss comes back.
    function F.Only()return S.AutoBoss==true and not S.PlayForMe end
    -- Vespera lives in a cave of her own: standing on her grave behind the angel statue drags us down to her.
    function F.Grave()
        if not F.Tomb or not F.Tomb.Parent then F.Tomb=nil;local g=workspace:FindFirstChild("Graveyard");g=g and g:FindFirstChild("Stones");for _,x in ipairs(g and g:GetChildren()or{})do if x:GetAttribute("VesperaGrave")==true then F.Tomb=x;break end end end
        local at=(F.Tomb and F.Tomb.Position or Vector3.new(2878.2,58.3,789))+Vector3.new(0,3,0);local _,_,root=C.Me();if C.Flat(root.Position,at)<2.6 or C.Go(at,2,"Going to Vespera's grave")then C.Halt();C.Doing("Waiting on Vespera's grave")elseif C.Stuck(at,60)then C.Move.PlanFor=nil;C.Move.BestAt=os.clock()end;return true
    end
    -- The same request the game's own Leave Cave button sends; it only works out of combat.
    function F.LeaveCave()C.Halt();C.Doing("Leaving Vespera's cave");local ev=C.RS:FindFirstChild("VesperaEntry");if ev and os.clock()>=(F.NextLeave or 0)and C.Now()>=(tonumber(P:GetAttribute("CombatUntil"))or 0)then F.NextLeave=os.clock()+8;ev:FireServer("Leave")end;return true end
    -- Where to wait for a boss that comes back on something narrow and high up, like a bridge: a spot on it a little way off. Nothing for open ground.
    F.Perches={};function F.Perch(id,at)
        local p=F.Perches[id];if p~=nil then return p or nil end;local _,_,root=C.Me();if C.Flat(root.Position,at)>250 then return end;local mid,hit=C.Ground(at.X,at.Z,at.Y+12);if not hit or math.abs(mid.Y-3-at.Y)>8 then return end
        local function top(x,z)local g,on=C.Ground(x,z,at.Y+12);return on and math.abs(g.Y-mid.Y)<4 and g or nil end;local function ring(d,a)local v=CFrame.Angles(0,math.rad(a),0).LookVector*d;return at.X+v.X,at.Z+v.Z end
        local low=0;for a=0,330,30 do local x,z=ring(22,a);local g=C.Ground(x,z,at.Y+12);if g.Y<mid.Y-12 then low+=1 end end;if low<4 then F.Perches[id]=false;return end
        for _,d in ipairs({26,22,18,14})do local best,near;for a=0,350,10 do local x,z=ring(d,a);local g=top(x,z);if g and top(x+3,z)and top(x-3,z)and top(x,z+3)and top(x,z-3)then local far=C.Flat(g,root.Position);if not near or far<near then best,near=g,far end end end;if best then F.Perches[id]=best;return best end end;F.Perches[id]=mid;return mid
    end
    function F.Raid(id)
        local s=F.Spawn(id);local _,_,root=C.Me();B.Home=s.At;if S.HealFirst and C.On("RunHeal")and B.HP()<90 and C.Flat(s.At,root.Position)<140 and C.Flat(s.At,root.Position)>45 and F.Healed~=id and os.clock()-(B.LastSwing or 0)>20 then F.Healed=id;B.TopUp=true;return true elseif C.Flat(s.At,root.Position)>200 then F.Healed=nil end;if C.Gate(root.Position,s.At)then C.Go(s.At,25,"Going to "..id);return true end;local to,mine=C.Zone(s.At),C.Zone(root.Position)
        if to~=mine then if mine=="Cave"then return F.LeaveCave()elseif to=="Igris"then return mine=="Halls"and F.Honor()or mine~="Halls"and F.Halls(true)elseif mine=="Halls"then return F.Halls(false)elseif to=="Cave"then return F.Grave()end;return F.Halls(to=="Halls")end
        for _,m in ipairs(B.Mobs:GetChildren())do if B.Type(m)==id and B.Alive(m)and(B.Skip[m]or 0)<os.clock()then B.Fight(m,"Boss:");return true end end;local perch=mine=="World"and F.Perch(id,s.At)or nil;local go=mine=="Halls"and F.Inside or C.Go;if go(perch or s.At,perch and 5 or s.Up and 25 or 45,"Going to "..id)then C.Doing(("Waiting for %s · %ds"):format(id,math.max(0,s.Back)))elseif C.Stuck(perch or s.At,60)then F.Bad["boss"..id]=os.clock()+(F.Only()and 5 or 300);C.Move.PlanFor=nil end;return true
    end
    -- The boss of a picked quest we hold.
    local function asked(id)if C.On("AutoQuest")then for _,q in ipairs(F.Active())do if q.Def.Objective.Mob==id and S.PickQuests[q.Def.Name]then return true end end end;return false end
    function F.Boss()
        local idle=F.Only()or not(C.On("AutoFarm")or C.On("AutoQuest")or C.On("FarmMaterial"));local pick,top;for _,id in ipairs(bosses)do if(not any(S.AutoBoss and S.Bosses or C.Here("Bosses"))or S.Bosses[id]or asked(id))and F.Beatable(id)and(S.AutoBoss or easy(id))and F.Reachable(id)and(F.Bad["boss"..id]or 0)<os.clock()then local s=F.Spawn(id);if s and(s.Up or(s.Back>-20 or F.Only())and not s.Never and(s.Back<25+distance(id)/22 or idle))then local v=(B.Info(id).experience or 0)/((B.Info(id).health or 1)/B.Dps()+math.max(distance(id)/28,s.Up and 0 or math.max(s.Back,0)+15));if id==F.Raiding then v*=2 end;if asked(id)then v*=s.Up and 100 or 2 end;if not top or v>top then pick,top=id,v end end end end
        F.Raiding=pick;return pick~=nil and F.Raid(pick)
    end
    -- The Root Halls lie below the tower, behind a door that has to be used.
    -- Floor 1's dungeon has two levels: the maze with Vorgath, and the Moss Gallery under it with Bramwell. The maze's exit door leads down.
    local function low(at)return C.Floor()==1 and at.Y<500 end
    local function spot(o)return o.Parent:IsA("Attachment")and o.Parent.WorldPosition or o.Parent:GetPivot().Position end
    local function deeper(o)local x=o;while x and x~=workspace do if x:GetAttribute("Role")=="exit"then return true end;x=x.Parent end;return false end
    function F.Halls(enter,down)
        if H.Jobs.Halls then return true end;if os.clock()<(F.NextHalls or 0)then return false end;local want=enter and{"EnterRootHalls","EnterSanctuary"}or{"LeaveRootHalls","ExitRootHalls","LeaveSanctuary"};local _,_,root=C.Me();local kind=enter and"in"or(down and"down"or"out")..tostring(low(root.Position))
        if not F.Door or not F.Door.Parent or F.DoorIn~=kind then F.Door=nil;if os.clock()>=(F.NextDoor or 0)then F.NextDoor=os.clock()+2;local near;for _,o in ipairs(workspace:GetDescendants())do if o:IsA("ProximityPrompt")and(table.find(want,o.Name)or not enter and(o.Name:find("Exit")or o.Name:find("Leave")))then local at=spot(o);local d=(at-root.Position).Magnitude;if(enter or C.Zone(at)==C.Zone(root.Position)and low(at)==low(root.Position)and deeper(o)==(down==true))and(not near or d<near)then F.Door,F.DoorIn,near=o,kind,d end end end end end
        local door=F.Door;local at=door and spot(door);if not at then if not enter then return down==true end;if C.Floor()~=2 then if C.Go(C.Ground(2555,1500),20,"Going to the tower")then F.NextHalls=os.clock()+60 end;return true end
            -- Floor 2's door only loads in once we are near, so walk on from the beacon the way it faces until it shows.
            local b=C.Mod("Data.Beacons").List.F2_B2;local ahead=F.Ahead or 0;at=C.Travel.At("F2_B2")+(b and typeof(b.Look)=="Vector3"and b.Look or Vector3.new(0.346,0,-0.938))*ahead;if ahead>0 then at=C.Ground(at.X,at.Z,root.Position.Y+12)end
            if C.Go(at,ahead>0 and 8 or 20,"Going to the tower")or ahead>0 and C.Stuck(at,12)then F.NextDoor=0;C.Move.Aim=nil;F.Ahead=ahead+26;if F.Ahead>250 then F.Ahead=nil;F.NextHalls=os.clock()+60;H.Errors.Halls="The tower door wasn't found"end end;return true end
        at=select(1,C.Ground(at.X,at.Z,at.Y+2));if(not enter and C.Floor()==2 and F.Climb or C.Go)(at,6,enter and"Going into the dungeon"or down and"Going down to the gallery"or"Leaving the dungeon")then C.Job("Halls",function()C.Halt();local from=root.Position;C.Prompt(door);local began=os.clock();local function moved()local _,_,r=C.Me();return r and(r.Position-from).Magnitude>120 end;repeat task.wait(0.3)until os.clock()-began>9 or moved();task.wait(1.5);if not moved()then F.NextHalls=os.clock()+(F.Only()and 15 or 120);H.Errors.Halls="The door didn't open"end end)elseif C.Stuck(at,45)then C.Move.PlanFor=nil;C.Move.BestAt=os.clock()end;return true
    end
    -- No single path is found through the gallery, so it is walked room by room up to the boss door; from there the stairs lead down.
    function F.Rooms(root,at)
        if C.Floor()~=1 or root.Position.Y<350 or root.Position.Y>500 or at.Y>340 then F.Room=nil;return at end;local d=workspace:FindFirstChild("Dungeons");local g;for _,x in ipairs(d and d:GetChildren()or{})do g=g or x:FindFirstChild("MossGallery")end;if not g then return at end;local list={}
        for _,x in ipairs(g:GetChildren())do local n=tonumber(x.Name:match("^(%d+)_"));local role=x:GetAttribute("Role");if n and(role=="hall"or role=="path"or role=="boss")then table.insert(list,{N=n,At=x:GetPivot().Position+Vector3.new(0,3,0)})end end;table.sort(list,function(a,b)return a.N<b.N end)
        if not F.Room then local near;for i,x in ipairs(list)do local gap=C.Flat(x.At,root.Position);if not near or gap<near then F.Room,near=i,gap end end end
        while list[F.Room]and C.Flat(list[F.Room].At,root.Position)<8 do F.Room+=1 end;return list[F.Room]and list[F.Room].At or at
    end
    -- The Frozen Sanctuary is one tall tower: a stair along the outer wall, with ice across it until the platform below is cleared.
    function F.Tower()local all=workspace:FindFirstChild("Sanctuaries");return all and(all:FindFirstChild("FrozenSanctuary"..tostring(P:GetAttribute("InSanctuary")or 1))or all:FindFirstChildWhichIsA("Model"))end
    function F.Levels()
        if F.LevelList and os.clock()-F.LevelsAt<5 then return F.LevelList end;local list,seen={},{};local tower=F.Tower();for _,x in ipairs(tower and tower:GetDescendants()or{})do if x:IsA("BasePart")and(x.Name:find("^Platform")or x.Name:find("^Landing")or x.Name:find("^Terrace")or x.Name:find("^Summit"))and math.min(x.Size.X,x.Size.Z)>6 then local at=x.Position+Vector3.new(0,x.Size.Y/2+3,0);local key=math.floor(at.Y/6);if not seen[key]then seen[key]=true;table.insert(list,at)end end end
        table.sort(list,function(a,b)return a.Y<b.Y end);F.LevelList,F.LevelsAt=list,os.clock();return list
    end
    F.Path=game:GetService("PathfindingService"):CreatePath({AgentRadius=2.2,AgentHeight=5,AgentCanJump=true,WaypointSpacing=9})
    local function route(from,to)local ok=pcall(F.Path.ComputeAsync,F.Path,from,to);if ok and F.Path.Status==Enum.PathStatus.Success then local list={};for _,p in ipairs(F.Path:GetWaypoints())do table.insert(list,p.Position+Vector3.new(0,3,0))end;return #list>1 and list or nil end end
    -- Follows the stair to a spot above or below us. When the way is shut, whatever stands on this platform is fought first.
    function F.Climb(at,reach,why)
        local _,_,root=C.Me();local me=root.Position;if math.abs(at.Y-me.Y)<=14 then F.Route=nil;return C.Go(at,reach,why)end
        if os.clock()<(F.Iced or 0)then local foe,near;for _,m in ipairs(B.Mobs:GetChildren())do if B.Alive(m)and(B.Skip[m]or 0)<os.clock()then local x=B.Root(m).Position;local d=C.Flat(x,me);if math.abs(x.Y-me.Y)<18 and d<160 and(not near or d<near)then foe,near=m,d end end end;if foe then F.Route=nil;F.Iced=os.clock()+4;B.Fight(foe,"Clearing the platform:");return false end end
        local R=F.Route;if R and((R.To-at).Magnitude>6 or os.clock()-R.Made>25 or os.clock()-R.Seen>3 or(R.List[R.N]-me).Magnitude>32)then R=nil end
        if not R then
            if os.clock()<(F.NextRoute or 0)then C.Halt();C.Doing("Waiting for the stairs to open");return false end;local list=route(me,at);local up=at.Y>me.Y
            if not list then local tries=0;local L=F.Levels();for i=up and 1 or #L,up and #L or 1,up and 1 or-1 do local x=L[i];if tries<3 and(up and x.Y>me.Y+10 and x.Y<at.Y+4 or not up and x.Y<me.Y-10 and x.Y>at.Y-4)then tries+=1;list=route(me,x);if list then break end end end end
            if not list then F.Route=nil;F.Iced=os.clock()+12;F.NextRoute=os.clock()+2;C.Halt();return false end;R={To=at,List=list,N=1,Made=os.clock(),Seen=os.clock(),Since=os.clock()};F.Route=R
        end
        R.Seen=os.clock();for i=math.min(R.N+3,#R.List),R.N,-1 do if(R.List[i]-me).Magnitude<7 then if i>=#R.List then F.Route=nil;return false end;R.N=i+1;R.Since=os.clock();break end end
        if os.clock()-R.Since>7 then F.Route=nil;F.Iced=os.clock()+15;C.Move.PlanFor=nil;return false end;C.Go(R.List[math.min(R.N+1,#R.List)],2,why);return false
    end

    -- The way to Igris: a giant armored face in the wall beside the stair. Whoever stands still before it, or says "honor me", is pulled into his hall.
    -- The game tells us when he starts looking at us, and that spot is remembered as an offset from the tower.
    local function listen(ev)C.Connect(ev.OnClientEvent,function(what,a,b)
        if what=="Gaze"then F.Gaze=os.clock()+(tonumber(b)or 5)+3;local _,_,root=C.Me();local tower=F.Tower();if root and tower then local d=root.Position-tower:GetPivot().Position;S.IgrisSpot={d.X,d.Y,d.Z};C.Save()end
        elseif what=="GazeStop"then F.Gaze=a==true and os.clock()+6 or nil elseif what=="Beam"and a==P then F.Gaze=os.clock()+8
        elseif what=="Notice"and type(a)=="string"then F.Refused,F.RefusedAt=a,os.clock();C.Status("Igris: "..a)end end)end
    task.spawn(function()local ev;while H.Alive and not ev do ev=C.RS:FindFirstChild("IgrisHall");if ev then listen(ev)else task.wait(2)end end end)
    F.Wrong=setmetatable({},{__mode="k"})
    function F.FaceSpot()
        local tower=F.Tower();if not tower then return end;local base=tower:GetPivot().Position;if S.IgrisSpot then return base+Vector3.new(table.unpack(S.IgrisSpot))end;if os.clock()<(F.FaceUntil or 0)then return F.FaceAt or nil end
        F.FaceAt,F.FaceUntil=false,os.clock()+4;local found,rank;for _,x in ipairs(tower:GetDescendants())do if x:IsA("BasePart")or x:IsA("Model")then local n=x.Name:lower();for i,word in ipairs({"igris","crimson","knight","helm","visor","statue","giantface"})do if n:find(word,1,true)and(not rank or i<rank)and not F.Wrong[x]then found,rank,F.Guess=x:GetPivot().Position,i,x end end end end;if not found then return end
        -- The nearest bit of stair in front of it, towards the middle of the tower.
        local dir=(base-found)*Vector3.new(1,0,1);if dir.Magnitude<1 then return end;for d=3,18,1.5 do local at=found+dir.Unit*d;local spot,hit=C.Ground(at.X,at.Z,at.Y+4);if hit and at.Y-spot.Y<30 then F.FaceAt=spot;return spot end end;F.Wrong[F.Guess]=true
    end
    local function fail(why,wait)F.Refused,F.RefusedAt=why,os.clock();F.Bad.bossIgris=os.clock()+(wait or 180);F.StoodAt=nil;F.LookAt=nil;F.High=nil;F.Route=nil;C.Halt();C.Status("Igris: "..why);return true end
    function F.Honor()
        local _,_,root=C.Me();local me=root.Position;if os.clock()<(F.Gaze or 0)then C.Halt();F.StoodAt=nil;F.HighAt=os.clock();C.Doing("Standing before Igris's face");return true end
        if not F.High or os.clock()-(F.HonorAt or 0)>10 or me.Y>F.High+8 then F.High,F.HighAt=me.Y,os.clock()end;F.HonorAt=os.clock();if os.clock()-F.HighAt>240 then return fail("the stairs stay shut")end
        local spot=F.FaceSpot();if not spot then
            -- Not known yet: climb and stop now and then, since he only looks at someone standing still.
            if os.clock()<(F.LookUntil or 0)then C.Halt();C.Doing("Looking for Igris's face");return true end;local base=F.Tower();if not base then C.Halt();C.Doing("Waiting for the tower to load");return true end
            local top=F.Spawn("Glacius");top=top and top.At or base:GetPivot().Position+Vector3.new(4,300,-3);if me.Y>top.Y-15 then return fail("couldn't find his face. Stand by it once and the hub remembers the spot")end
            if not F.LookAt or(F.LookAt-me).Magnitude>12 then F.LookAt=me;F.LookUntil=os.clock()+1.8;return true end;F.Climb(top,6,"Climbing to Igris's face");return true
        end
        if math.abs(me.Y-spot.Y)>12 or C.Flat(me,spot)>3.5 then F.StoodAt,F.Asked=nil,nil;if not F.Climb(spot,3,"Climbing to Igris's face")and C.Stuck(spot,40)then return fail("couldn't reach his face")end;return true end
        if S.HealFirst and C.On("RunHeal")and B.HP()<90 and os.clock()-(F.FaceHeal or-99)>90 then F.FaceHeal=os.clock();B.TopUp=true;return true end
        C.Halt();C.Doing("Standing before Igris's face");F.StoodAt=F.StoodAt or os.clock();local stood=os.clock()-F.StoodAt;if stood>6 and(F.Refused==nil or os.clock()-F.RefusedAt>stood)and not F.Asked then F.Asked=true;C.Job("Honor",function()local ch=game:GetService("TextChatService"):FindFirstChild("TextChannels");ch=ch and ch:FindFirstChild("RBXGeneral");if ch then ch:SendAsync("honor me")end end)end
        if stood>14 then F.Asked=nil;if F.Refused and os.clock()-F.RefusedAt<stood+2 then return fail(F.Refused,600)end;if not S.IgrisSpot and F.Guess then F.Wrong[F.Guess]=true;F.FaceUntil=0;F.StoodAt=nil;return true end;return fail("nothing happened at his face")end;return true
    end
    -- A picked boss that lives in the dungeon or in his own hall.
    function F.Deep()for id in pairs(S.Bosses)do local s=F.Spawn(id);if s and C.Zone(s.At)~="World"and C.Zone(s.At)~="Azure"then return true end end;return false end
    -- Heads for a spot inside the dungeon, whichever level it's on. True once there.
    function F.Inside(at,reach,why)
        local _,_,root=C.Me();if C.Floor()==2 then return F.Climb(at,reach,why)end;if low(at)~=low(root.Position)then F.Halls(false,low(at));return false end;local via=F.Rooms(root,at);if via~=at then C.Go(via,5,why);if C.Stuck(via,25)then F.Room=nil;C.Move.PlanFor=nil;C.Move.BestAt=os.clock()end;return false end;return C.Go(at,reach,why)
    end
    -- The World Gate past a floor's last boss opens the next floor. Only with Go Up on, and only once that boss is beaten.
    function F.Unseal()
        if not C.On("GoUp")or os.clock()<(F.NextSeal or 0)then return false end;local T=C.Travel;local id,b;for k,x in pairs(C.Mod("Data.Beacons").List)do if x.Gate and x.World=="Floor"..C.Floor()and x.Unlocks and not x.ComingLine then id,b=k,x end end
        if not id or C.V("Travel","Worlds",b.Unlocks)==true or C.V("Defeated",b.RequiresBoss)~=true then F.NextSeal=os.clock()+5;return false end;local at=T.At(id);for _,m in ipairs(game:GetService("CollectionService"):GetTagged("GateBeacon"))do if m:GetAttribute("BeaconId")==id then at=m:GetPivot().Position end end;local _,_,root=C.Me();if not at or C.Zone(at)~=C.Zone(root.Position)then return false end
        if F.Inside(at,14,"Going to the World Gate")then F.NextSeal=os.clock()+12;C.Job("Unseal",function()C.Halt();local r=C.Ask("Beacons",{Action="Attune",Id=id});if r.ok then C.Alert("Goal finished","Next floor unlocked",b.Name)else F.NextSeal=os.clock()+60;C.Status(tostring(r.message or"The gate said no"))end end)end;return true
    end

    function F.On()if C.Mine then return false end;for _,k in ipairs({"PlayForMe","AutoFarm","AutoQuest","AutoBoss","FarmMaterial","WorkTowards","RootHalls","QuestChests","AttackNear","UnlockBeacons","AutoCraft","AutoUpgrade","AutoSell","AutoDismantle","AutoShrine","BuyArrows"})do if S[k]then return true end end;return false end
    function F.Step()
        local c,_,root=C.Me();if not c or C.Menu()or P:GetAttribute("InCinematic")==true then return end
        if C.Travel.Active then if not B.Rest()then C.Travel.Step()end;return end
        if not F.On()or C.Paused then if F.Busy then F.Busy=false;C.Halt();B.Target=nil end;C.Doing(C.Paused or"Idle");return end;F.Busy=true
        if B.Rest()then return end;local inside=C.Zone(root.Position)=="Halls"
        if C.On("AttackNear")and(not B.Target or not B.Alive(B.Target))then for _,m in ipairs(B.Mobs:GetChildren())do if B.Alive(m)and(B.Skip[m]or 0)<os.clock()then local d=C.Flat(B.Root(m).Position,root.Position);if d<12 or d<30 and m:GetAttribute("ChasingPlayer")==P.Name then B.Fight(m,"Fighting back:");return end end end end
        if B.Target and B.Alive(B.Target)and C.Flat(B.Root(B.Target).Position,root.Position)<(B.Ranged(B.Weapon())and B.Reach()+10 or 25)then local m=B.Target;if not F.Keep or F.Keep~=m then F.Keep=m;F.KeepAt=os.clock()end;local d=B.Info(B.Type(m));if os.clock()-F.KeepAt<(d and d.boss and 900 or 45)then B.Fight(m);return end;B.Skip[m]=os.clock()+60;B.Target=nil end
        if H.Jobs.Unseal or F.Unseal()then return end;if F.Only()and S.UseBow and B.Arrows()<20 and not(B.Target and B.Alive(B.Target))and C.Gear.Errand(true)then return end;
        -- Auto Quest next to Auto Boss: the picked quests come first and their bosses if they are up, then the blacksmith, then other bosses.
        if F.Only()and C.On("AutoQuest")then if F.Collect()then return end;local s=F.Raiding and F.Spawn(F.Raiding);if not(s and s.Up and asked(F.Raiding))and C.Gear.Errand(s~=nil and(s.Up or s.Back<45))then return end end
        if F.Only()then if not F.Boss()then C.Halt();local near=not any(S.Bosses);for id in pairs(S.Bosses)do near=near or F.Spawn(id)~=nil end;C.Doing(near and((F.Bad.bossIgris or 0)>os.clock()and S.Bosses.Igris and F.Refused and"Igris: "..F.Refused or"Waiting for a boss")or"The bosses you picked are on another floor")end;return end
        -- With Auto Quest the quests are done first, and gear gets its turn when there is none left to do or take.
        local after=C.On("AutoQuest")and not S.PlayForMe;if C.On("QuestChests")and F.Chest()then return end;local stay=C.On("AutoQuest")and F.Stick~=nil;if(not after and not stay or C.Gear.LowArrows())and C.Gear.Errand()then return end;if not stay and C.Travel.Unlock()then return end
        if(inside and not C.On("RootHalls")or C.Zone(root.Position)=="Igris")and not(S.AutoBoss and F.Deep())and F.Halls(false)then return end;if C.Zone(root.Position)=="Cave"and not C.On("AutoBoss")then F.LeaveCave();return end
        if S.AutoBoss and F.Boss()then return end
        -- Nothing but Lazy lives in his arena, so go back out for anything else.
        if C.Zone(root.Position)=="Azure"and(C.On("AutoQuest")or C.On("AutoFarm")or C.On("FarmMaterial")or C.On("AutoBoss"))and not(C.On("AutoQuest")and folder("Active")and folder("Active"):FindFirstChild("MinibossLazy"))then C.Go(Vector3.new(2227,17,838),20,"Leaving the arena");return end
        if C.On("RootHalls")and not inside and C.Floor()<=2 and C.Level()>=S.HallsFrom and F.Halls(true)then return end
        local need=not stay and(C.Gear.Hunt()or C.On("FarmMaterial")and S.Material~="None"and S.Material);if need and drops[need]then local kinds={};for _,id in ipairs(drops[need])do if local_[id]and(not B.Info(id).boss or F.Reachable(id)and F.Spawn(id).Up)then kinds[id]=true end end;if any(kinds)and F.Hunt(kinds,"For "..need..":")then return end end
        if C.On("AutoQuest")and(F.Story()or F.Quest())then return end;if after and C.Gear.Errand()then return end;if C.On("AutoBoss")and not S.AutoBoss and F.Boss()then return end
        if C.On("AutoFarm")and(not C.On("AutoQuest")or S.FarmBetween or S.PlayForMe)or C.On("RootHalls")and inside then local mine=any(C.Here("Mobs"))and not(inside and C.On("RootHalls"))and C.Here("Mobs")or nil;if not mine and C.On("AutoQuest")and not inside then local near=F.Near();if any(near)and F.Hunt(near,"Fighting")then return end end;if F.Hunt(mine,"Fighting")then return end;local best;for _,id in ipairs(mobNames)do local d=B.Info(id);if(d.level or 1)<=C.Level()+S.LevelsAbove and(B.Away[id]or 0)<os.clock()and #areas(id)>0 and(not best or d.level>B.Info(best).level)then best=id end end;if best and F.Search(best)then return end end
        C.Halt();C.Doing(C.On("AutoQuest")and(any(C.Here("PickQuests"))and"Waiting for your quests to be on a board"or"Waiting for new quests")or C.On("AutoBoss")and"Waiting for a boss"or"Idle")
    end
    task.spawn(function()while H.Alive do task.wait(0.08);setthreadidentity(8);if H.Ready then local ok,err=xpcall(F.Step,debug.traceback);if not ok and H.Alive then C.Error("Farm",err);task.wait(1)end end end end)
    -- What is going on besides the main line: held quests, when boards change, and the next upgrade.
    local function clock(s)s=math.max(math.floor(s),0);return("%d:%02d"):format(s//60,s%60)end
    local function details()
        local rows={};if C.On("AutoQuest")then
            for _,q in ipairs(F.Active())do local id=q.Def.Objective.Mob;local s=(B.Info(id)or{}).boss and F.Spawn(id);local note=s and(F.Stick and F.Stick~=id and" · next"or s.Up and" · boss is up"or s.Back>0 and" · boss back in "..clock(s.Back)or" · boss is down")or""
                if not S.AutoBoss and not worth(id)then note=" · needs Auto Boss"end;table.insert(rows,("%s %d/%d%s"):format((q.Def.Name:gsub("^Miniboss: ","")),q.Done,q.Def.Objective.Count or 1,note))end
            if #rows==0 then table.insert(rows,F.Offer and"New quests to pick up"or"No quest left to do until the boards change")end;local now=C.Now();table.insert(rows,"New quests in "..clock(Q.SecondsLeft(now))..((any(C.Here("PickQuests"))or S.BossQuests)and" · boss quests in "..clock(Q.MinibossSecondsLeft(now))or""))
        end
        local id=S.AutoBoss and F.Raiding;local s=id and F.Spawn(id);if s and not asked(id)then table.insert(rows,"Next boss: "..id..(s.Up and" · up"or" · back in "..clock(s.Back)))end
        if C.On("AutoUpgrade")then table.insert(rows,"Upgrade: "..C.Gear.News())end;local bag=C.Gear.Bag;if bag and(C.On("AutoSell")or C.On("AutoDismantle"))and bag.Sell+bag.Crystals>0 then table.insert(rows,"Bag: "..bag.Sell.." to sell"..(bag.Crystals>0 and" · "..bag.Crystals.." for crystals"or""))end;local f=B.Form and C.Mod("Data.Skills").Get(B.Form);if f then table.insert(rows,f.Name.." is on")end;return#rows>0 and"\n"..table.concat(rows,"\n")or""
    end
    function F.Tick()
        if os.clock()<(F.Next or 0)then return end;F.Next=os.clock()+1;C.Watch();local st=S.Session;local need=C.Need()
        C.Say("Progress",("%s%s\nLevel %d · %d of %d XP\nMarks %d · kills %d · quests %d · chests %d\n%d minutes"):format(C.Activity or"Idle",details(),C.Level(),C.V("Progression","Experience")or 0,need,C.Marks(),st.Kills,st.Quests,st.Chests,(os.time()-st.Started)//60))
        local rows={};for _,id in ipairs(bosses)do local s=F.Spawn(id);local d=B.Info(id);if s then table.insert(rows,("%s · Lv %d · %s"):format(id,d and d.level or 0,s.Up and"up"or s.Back>0 and("%d:%02d"):format(s.Back//60,s.Back%60)or"down"));local was=F.Was and F.Was[id];F.Was=F.Was or{};if was==false and s.Up then C.Alert("Boss spawned",id.." is up","Level "..(d and d.level or"?"))end;F.Was[id]=s.Up end end;C.Say("BossTimers",#rows>0 and table.concat(rows,"\n")or"No bosses on this floor")
        if S.PlayForMe and C.V("StarterPending")==true and os.clock()>=(F.NextStarter or 0)then F.NextStarter=os.clock()+15;C.Job("First weapon",function()C.Ask("Creator",{Action="ChooseStarter",Weapon=S.UseBow and"Bow"or S.FirstWeapon})end)end
    end
    return F
end

local function installVisuals(C)
    local H,S,P=C.H,C.S,C.P
    local F={Name="Visuals",Pool={},Used={},List={},Texts={},Marks={},Notes={}};C.Visuals=F;local B=C.Combat;local run,players=game:GetService("RunService"),game:GetService("Players");local input=game:GetService("UserInputService")
    C.Def({EspMobs=false,EspBosses=false,EspChests=false,EspPlaces=false,EspMobRange=300,EspRange=1000,EspNames=true,EspDistance=true,EspBoxes=false,EspFill=false,EspHealth=false,EspBar=false,EspTracers=false,Radar=false,RadarSize=90,RadarRange=300,Arrows=false,ZoomOut=false,ZoomDistance=200,CamSim=false,
        PEsp=false,PKey="",PTeam=false,PRange=2000,PFont="Plex",PSize=12,PName=true,PNameCol={255,255,255},PBox=true,PBoxCol={192,132,252},PBoxType="Corner",PBones=false,PBonesCol={255,255,255},PDist=true,PDistCol={200,200,200},PBar=true,PHigh={74,222,128},PLow={248,113,113},PText={255,255,255},PBarType="Gradient",ChamLimit=31})
    local W=C.Section("World ESP","Show");C.Toggle(W,"Mob ESP","EspMobs");C.Toggle(W,"Boss ESP","EspBosses");C.Toggle(W,"Quest Chest ESP","EspChests");C.Toggle(W,"Boards, Beacons and Shops","EspPlaces");C.Number(W,"Mob Range","EspMobRange",50,2000," studs");C.Number(W,"Range for the Rest","EspRange",100,8000," studs")
    local D=C.Section("World ESP","Details","Right");for _,x in ipairs({{"Names","EspNames"},{"Distance","EspDistance"},{"Boxes","EspBoxes"},{"Box Fill","EspFill"},{"Health","EspHealth"},{"Health Bar","EspBar"},{"Tracers","EspTracers"}})do C.Toggle(D,x[1],x[2])end
    local O=C.Section("World ESP","On Screen","Right");C.Toggle(O,"Radar for Mobs and Players","Radar");C.Number(O,"Radar Size","RadarSize",50,200);C.Number(O,"Radar Range","RadarRange",50,1500," studs");C.Toggle(O,"Arrows to Those Behind You","Arrows");C.Toggle(O,"Camera Simulation","CamSim",nil,"Subtle random camera drift and look-arounds to appear human")
    local zoom=P.CameraMaxZoomDistance;C.Toggle(O,"Zoom Out Further","ZoomOut",function(v)P.CameraMaxZoomDistance=v and S.ZoomDistance or zoom end);C.Number(O,"Zoom Distance","ZoomDistance",50,600,nil,function(v)if S.ZoomOut then P.CameraMaxZoomDistance=v end end)
    local E=C.Section("Players","Player ESP");C.Toggle(E,"Enabled","PEsp");C.Bind(E,"ESP Key","PKey",function()C.Set("PEsp",not S.PEsp)end);C.Toggle(E,"Team Check","PTeam",nil,"Hides friends and party members");C.Number(E,"Max Distance","PRange",50,5000," studs");local fonts={UI=0,System=1,Plex=2,Monospace=3};C.Drop(E,"Font","PFont",{"UI","System","Plex","Monospace"});C.Number(E,"Font Size","PSize",8,24," px")
    C.Toggle(E,"Name","PName");C.Color(E,"Name Colour","PNameCol");C.Toggle(E,"Box","PBox");C.Color(E,"Box Colour","PBoxCol");C.Drop(E,"Box Type","PBoxType",{"Corner","Full","Filled"});C.Toggle(E,"Skeleton","PBones");C.Color(E,"Skeleton Colour","PBonesCol");C.Toggle(E,"Distance","PDist");C.Color(E,"Distance Colour","PDistCol")
    C.Toggle(E,"Health Bar","PBar");C.Color(E,"Health High Colour","PHigh");C.Color(E,"Health Low Colour","PLow");C.Color(E,"Health Text Colour","PText");C.Drop(E,"Health Bar Type","PBarType",{"Gradient","Solid","Text"})

    -- Everything on screen is drawn from reused shapes, so nothing piles up.
    local function shape(kind,props)local list=F.Pool[kind]or{};F.Pool[kind]=list;local n=(F.Used[kind]or 0)+1;F.Used[kind]=n;local o=list[n];if not o then o=Drawing.new(kind);list[n]=o end;for k,v in pairs(props)do o[k]=v end;o.Visible=true;return o end
    local function line(a,b,col,thick,see)return shape("Line",{From=a,To=b,Color=col,Thickness=thick or 1,Transparency=see or 1})end
    local function write(text,at,col,size,font,see)return shape("Text",{Text=text,Position=at,Color=col,Size=size or 13,Font=font or 2,Center=true,Outline=true,Transparency=see or 1})end
    F.Line,F.Write,F.Shape=line,write,shape;local V2=Vector2.new;local black=Color3.new()
    local function box(x,y,w,h,col,kind)
        if kind=="Corner"then local l=math.min(w,h)*0.28;for _,p in ipairs({{x,y,1,1},{x+w,y,-1,1},{x,y+h,1,-1},{x+w,y+h,-1,-1}})do line(V2(p[1],p[2]),V2(p[1]+l*p[3],p[2]),col,2);line(V2(p[1],p[2]),V2(p[1],p[2]+l*p[4]),col,2)end
        else shape("Square",{Position=V2(x,y),Size=V2(w,h),Color=col,Thickness=1,Filled=false,Transparency=1});if kind=="Filled"then shape("Square",{Position=V2(x,y),Size=V2(w,h),Color=col,Thickness=1,Filled=true,Transparency=0.2})end end
    end
    local r15={{"Head","UpperTorso"},{"UpperTorso","LowerTorso"},{"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},{"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},{"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},{"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"}}
    local function collect()
        local out={};local _,_,root=C.Me();if not root then F.List=out;return end;local me=root.Position;local function near(at,r)return(at-me).Magnitude<=r end;local rgb=Color3.fromRGB
        if S.EspMobs or S.EspBosses or S.Radar or S.Arrows then for _,m in ipairs(B.Mobs:GetChildren())do if B.Alive(m)then local d=B.Info(B.Type(m));local boss=d and d.boss;local r=B.Root(m);local range=boss and S.EspRange or S.EspMobRange;if near(r.Position,math.max(range,S.RadarRange))then table.insert(out,{Root=r,Model=m,Human=m:FindFirstChildOfClass("Humanoid"),Name=(d and(d.displayName or d.name)or B.Type(m)).." · Lv "..tostring(m:GetAttribute("Level")or d and d.level or"?"),Color=boss and rgb(251,146,60)or rgb(192,132,252),Mob=true,Show=(boss and S.EspBosses or not boss and S.EspMobs)and near(r.Position,range)})end end end end
        if S.PEsp or S.Radar or S.Arrows then for _,p in ipairs(players:GetPlayers())do local c=p~=P and p.Character;local r=c and c:FindFirstChild("HumanoidRootPart");local h=c and c:FindFirstChildOfClass("Humanoid");if r and h and h.Health>0 and near(r.Position,S.PRange)then table.insert(out,{Root=r,Model=c,Human=h,Name=S.HideUser and"Player"or p.DisplayName,Player=true,Color=C.Friend(p)and rgb(74,222,128)or rgb(248,113,113),Show=S.PEsp and not(S.PTeam and C.Friend(p))})end end end
        if S.EspChests then local folder=workspace:FindFirstChild("QuestChests");for _,m in ipairs(folder and folder:GetChildren()or{})do if m:IsA("Model")and m:GetAttribute("OpenedAt")==nil then local mine=m:GetAttribute("OwnerUserId")==P.UserId;local at=m:GetPivot().Position;if near(at,S.EspRange)then table.insert(out,{At=at,Name=(mine and"Your chest"or"Chest").." "..tostring(m:GetAttribute("Tier")or""),Color=mine and rgb(250,204,21)or rgb(160,160,160),Show=true})end end end end
        if S.EspPlaces then for _,pl in ipairs(F.Places or{})do if near(pl.At,S.EspRange)then table.insert(out,{At=pl.At,Name=pl.Name,Color=rgb(96,165,250),Show=true})end end end;F.List=out
    end
    local function places()
        local out={};for id,m in pairs(C.Mod("Data.Quests").BoardModels())do table.insert(out,{Name=id.." quest board",At=m:GetPivot().Position})end;for id,b in pairs(C.Mod("Data.Beacons").List)do if b.World=="Floor"..C.Floor()then local at=C.Travel.At(id);if at then table.insert(out,{Name=b.Name.." beacon",At=at})end end end
        for _,m in ipairs(game:GetService("CollectionService"):GetTagged("MerchantStall"))do if m:IsA("PVInstance")and m:GetPivot().Position.Magnitude>1 then table.insert(out,{Name="Merchant",At=m:GetPivot().Position})end end;local smith,sure=C.Travel.Forge();if sure then table.insert(out,{Name="Blacksmith",At=smith})end;F.Places=out
    end
    local function draw()
        local cam=workspace.CurrentCamera;local view=cam.ViewportSize;local _,_,root=C.Me();local font=fonts[S.PFont]or 2;local mid=V2(view.X/2,view.Y/2)
        for _,e in ipairs(F.List)do local r=e.Root;if not r or r.Parent then
            local at=r and r.Position or e.At;local p,on=cam:WorldToViewportPoint(at);local far=root and(at-root.Position).Magnitude or 0
            if e.Show and on and p.Z>0 then
                local size=e.Model and math.clamp((e.Mob and math.max(r.Size.Y*2.2,5)or 5.6),3,40)or 0;local h=size*view.Y/(2*p.Z*math.tan(math.rad(cam.FieldOfView/2)));local w=h*0.62;local x,y=p.X-w/2,p.Y-h/2;local hp=e.Human and math.clamp(e.Human.Health/math.max(e.Human.MaxHealth,1),0,1)
                if e.Player then
                    if S.PBox then box(x,y,w,h,C.Col("PBoxCol"),S.PBoxType)end;if S.PName then write(e.Name,V2(p.X,y-S.PSize-3),C.Col("PNameCol"),S.PSize,font)end;if S.PDist then write(math.floor(far).." studs",V2(p.X,y+h+2),C.Col("PDistCol"),S.PSize,font)end
                    if S.PBar and hp then local col=S.PBarType=="Solid"and C.Col("PHigh")or C.Col("PLow"):Lerp(C.Col("PHigh"),hp);if S.PBarType~="Text"then line(V2(x-5,y+h),V2(x-5,y),black,4,0.6);line(V2(x-5,y+h),V2(x-5,y+h*(1-hp)),col,2)end;write(tostring(math.floor(e.Human.Health)),V2(x-(S.PBarType=="Text"and 16 or 20),y+h*(1-hp)-4),C.Col("PText"),S.PSize-1,font)end
                    if S.PBones then for _,b in ipairs(r15)do local a,z=e.Model:FindFirstChild(b[1]),e.Model:FindFirstChild(b[2]);if a and z then local pa,oa=cam:WorldToViewportPoint(a.Position);local pz,oz=cam:WorldToViewportPoint(z.Position);if oa and oz then line(V2(pa.X,pa.Y),V2(pz.X,pz.Y),C.Col("PBonesCol"),1)end end end end
                else
                    local rows={};if S.EspNames then table.insert(rows,e.Name)end;if S.EspHealth and hp then table.insert(rows,math.floor(e.Human.Health).." HP")end;if S.EspDistance then table.insert(rows,math.floor(far).." studs")end;if #rows>0 then write(table.concat(rows," · "),V2(p.X,y-16),e.Color)end
                    if e.Model then if S.EspBoxes then box(x,y,w,h,e.Color,S.EspFill and"Filled"or"Full")elseif S.EspFill then shape("Square",{Position=V2(x,y),Size=V2(w,h),Color=e.Color,Thickness=1,Filled=true,Transparency=0.2})end;if S.EspBar and hp then line(V2(x-5,y+h),V2(x-5,y),black,4,0.6);line(V2(x-5,y+h),V2(x-5,y+h*(1-hp)),Color3.fromHSV(hp*0.33,0.8,1),2)end end
                    if S.EspTracers then line(V2(mid.X,view.Y),V2(p.X,p.Y),e.Color,1,0.7)end
                end
            elseif S.Arrows and e.Model and far<=S.RadarRange and(not on or p.Z<=0)then local rel=cam.CFrame:PointToObjectSpace(at);local a=math.atan2(rel.X,-rel.Z);local dir=V2(math.sin(a),-math.cos(a));local tip=mid+dir*math.min(mid.X,mid.Y)*0.62;local side=V2(-dir.Y,dir.X)*7;shape("Triangle",{PointA=tip+dir*14,PointB=tip+side,PointC=tip-side,Color=e.Color,Filled=true,Thickness=1,Transparency=0.9})end
        end end
        if S.Radar and root then
            local rad=S.RadarSize;local at=V2(view.X-rad-18,rad+70);shape("Circle",{Position=at,Radius=rad,Color=Color3.fromRGB(16,12,24),Filled=true,Transparency=0.65,NumSides=40,Thickness=1});shape("Circle",{Position=at,Radius=rad,Color=Color3.fromRGB(147,51,234),Filled=false,Transparency=1,NumSides=40,Thickness=2});shape("Circle",{Position=at,Radius=3,Color=Color3.new(1,1,1),Filled=true,Transparency=1,NumSides=12,Thickness=1})
            local _,yaw=cam.CFrame:ToOrientation();local turn=CFrame.Angles(0,yaw,0);for _,e in ipairs(F.List)do if e.Model and e.Root.Parent then local rel=turn:VectorToObjectSpace(e.Root.Position-root.Position);local v=V2(rel.X,rel.Z)/S.RadarRange*rad;if v.Magnitude<rad-3 then shape("Circle",{Position=at+v,Radius=e.Player and 4 or 3,Color=e.Color,Filled=true,Transparency=1,NumSides=10,Thickness=1})end end end
        end
        if C.Effects then C.Effects.Draw(cam,view)end
    end
    local canDraw=type(Drawing)=="table"and type(Drawing.new)=="function"
    -- Camera humanization: micro-drift, look-arounds, and target tracking so the camera never sits dead still.
    local CAM={Yaw=0,Pitch=0,DriftY=0,DriftP=0,NextDrift=0,NextLook=os.clock()+math.random(8,25),LookEnd=0,LookYaw=0,LookPitch=0,SweepSpeed=0}
    C.Connect(run.RenderStepped,function()
        if not canDraw then return end;for k in pairs(F.Used)do F.Used[k]=0 end;local ok,err=pcall(draw);if not ok then H.Errors.Draw=tostring(err)end
        for k,list in pairs(F.Pool)do for i=F.Used[k]+1,#list do if list[i].Visible then list[i].Visible=false else break end end end
        -- Camera micro-movements: subtle drift + occasional look-arounds
        if not S.CamSim or C.Mine then return end;local cam=workspace.CurrentCamera;if not cam or cam.CameraType~=Enum.CameraType.Custom then return end;local now=os.clock()
        if now>=CAM.NextDrift then CAM.NextDrift=now+C.Jitter(0.4,0.8);CAM.DriftY=(math.random()-0.5)*0.0003;CAM.DriftP=(math.random()-0.5)*0.00015 end
        CAM.Yaw=CAM.Yaw*0.92+CAM.DriftY;CAM.Pitch=CAM.Pitch*0.92+CAM.DriftP;CAM.Pitch=math.clamp(CAM.Pitch,-0.004,0.004);CAM.Yaw=math.clamp(CAM.Yaw,-0.006,0.006)
        if now>=CAM.NextLook and now>=CAM.LookEnd then CAM.NextLook=now+C.Jitter(15,25);CAM.LookEnd=now+C.Jitter(0.8,1.5);CAM.LookYaw=(math.random()-0.5)*0.012;CAM.LookPitch=(math.random()-0.5)*0.005;CAM.LookDur=CAM.LookEnd-now end
        local sweepY,sweepP=0,0;if now<CAM.LookEnd and CAM.LookDur and CAM.LookDur>0 then local t=(CAM.LookDur-(CAM.LookEnd-now))/CAM.LookDur;local ease=math.sin(t*math.pi);sweepY=CAM.LookYaw*ease;sweepP=CAM.LookPitch*ease end
        local _,_,root=C.Me();local tgtY=0;if root and C.Combat and C.Combat.Target then local tr=C.Combat.Root(C.Combat.Target);if tr and tr.Parent then local dir=(tr.Position-root.Position).Unit;local flat=Vector3.new(dir.X,0,dir.Z).Unit;local look=cam.CFrame.LookVector;local flatLook=Vector3.new(look.X,0,look.Z).Unit;local cross=flatLook:Cross(flat).Y;tgtY=math.clamp(cross*0.004,-0.003,0.003)end end
        local totalY=CAM.Yaw+sweepY+tgtY;local totalP=CAM.Pitch+sweepP;if math.abs(totalY)>0.00005 or math.abs(totalP)>0.00005 then cam.CFrame=cam.CFrame*CFrame.Angles(totalP,-totalY,0)end
    end)

    -- Chams: the same set of options for enemies, friends and ourselves.
    local groups={{"Enemies","E",{248,113,113}},{"Teammates","M",{74,222,128}},{"Local Character","L",{192,132,252}}};local kept,skins,lights,glows={},{},{},{};local textures={Sparkles="rbxasset://textures/particles/sparkles_main.dds",Smoke="rbxasset://textures/particles/smoke_main.dds",Fire="rbxasset://textures/particles/fire_main.dds"};local materials={"ForceField","Neon","Glass","SmoothPlastic","Metal","Ice","Foil","Marble"}
    for i,g in ipairs(groups)do local k,name=g[2],g[1];local def={On=false,Fill=g[3],Line={255,255,255},Wall=true,Lerp=false,Speed=0.75,FillT=0.5,LineT=0,Shade="Off",Power=10,Lit=1.5,Mesh=false,Tint=false,TintCol=g[3],Mat=false,MatType="ForceField",Anim="Disabled",Shine=0,Clear=0,Bare=false,Skin=false,SkinCol={255,255,255},SkinTex="Sparkles",SkinSpeed=1,SkinGlow=false,GlowPower=45,Morph=false};local out={};for n,v in pairs(def)do out["Cham"..k..n]=v end;C.Def(out)
        local s=C.Section("Chams",name,i==2 and"Right"or nil,true);local function key(n)return"Cham"..k..n end
        C.Toggle(s,"Enable",key("On"));C.Color(s,"Fill Colour",key("Fill"));C.Color(s,"Outline Colour",key("Line"));C.Toggle(s,"Through Walls",key("Wall"));C.Toggle(s,"Gradient Lerp",key("Lerp"));C.Number(s,"Speed",key("Speed"),0.05,5," x",nil,2);C.Number(s,"Fill Transparency",key("FillT"),0,1,nil,nil,2);C.Number(s,"Outline Transparency",key("LineT"),0,1,nil,nil,2)
        C.Drop(s,"Shading Mode",key("Shade"),{"Off","Pulse","Lit"});C.Number(s,"Intensity",key("Power"),1,30);C.Number(s,"Lit Strength",key("Lit"),0,10,nil,nil,1);C.Toggle(s,"Mesh Chams",key("Mesh"));C.Toggle(s,"Mesh Chams Colour",key("Tint"));C.Color(s,"Colour",key("TintCol"));C.Toggle(s,"Material",key("Mat"));C.Drop(s,"Material Type",key("MatType"),materials);C.Drop(s,"Animation",key("Anim"),{"Disabled","Pulse","Rainbow","Fade"});C.Number(s,"Reflectance",key("Shine"),0,1,nil,nil,2);C.Number(s,"Transparency",key("Clear"),0,95,"%");C.Toggle(s,"Disable Textures",key("Bare"))
        C.Toggle(s,"Scroll Skin",key("Skin"));C.Color(s,"Scroll Skin Colour",key("SkinCol"));C.Drop(s,"Scroll Texture",key("SkinTex"),{"Sparkles","Smoke","Fire"});C.Number(s,"Scroll Speed",key("SkinSpeed"),0,10,nil,nil,1);C.Toggle(s,"Scroll Glow",key("SkinGlow"));C.Number(s,"Glow Strength",key("GlowPower"),0,100,"%");C.Toggle(s,"Scroll Morph",key("Morph"))
    end
    C.Number(C.Section("Chams","Highlight Limit","Right"),"Highlight Limit","ChamLimit",1,31)
    local gui=Instance.new("ScreenGui");gui.Name="KromedeChams";gui.ResetOnSpawn=false;gui.Parent=C.GuiParent()
    local function keep(o,k,v)local t=kept[o]or{};kept[o]=t;if t[k]==nil then t[k]=o[k]end;if o[k]~=v then o[k]=v end end
    local function plain(m)for o,t in pairs(kept)do if not m or not o.Parent or o:IsDescendantOf(m)then for k,v in pairs(t)do pcall(function()o[k]=v end)end;kept[o]=nil end end;for p,list in pairs(skins)do if not m or not p.Parent or p:IsDescendantOf(m)then for _,x in ipairs(list)do x:Destroy()end;skins[p]=nil end end end
    local dressed={};F.Glows=glows
    local function chams()
        local t,seen,count=os.clock(),{},0
        for _,p in ipairs(players:GetPlayers())do local m=p.Character;local k="Cham"..(p==P and"L"or C.Friend(p)and"M"or"E");if m and S[k.."On"]then seen[m]=true
            local wave=(math.sin(t*S[k.."Speed"]*math.pi)+1)/2;local fill=C.Col(k.."Fill");if S[k.."Lerp"]then fill=fill:Lerp(C.Col(k.."Line"),wave)end;count+=1
            local h=glows[m];if count<=S.ChamLimit then if not h or not h.Parent then h=Instance.new("Highlight");h.Adornee=m;h.Parent=gui;glows[m]=h end;h.FillColor=fill;h.OutlineColor=C.Col(k.."Line");h.FillTransparency=S[k.."Shade"]=="Pulse"and math.clamp(S[k.."FillT"]+(wave-0.5)*S[k.."Power"]/15,0,1)or S[k.."FillT"];h.OutlineTransparency=S[k.."LineT"];h.DepthMode=S[k.."Wall"]and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded elseif h then h:Destroy();glows[m]=nil end
            local r=m:FindFirstChild("HumanoidRootPart");local lit=lights[m];if S[k.."Shade"]=="Lit"and r then if not lit or not lit.Parent then lit=Instance.new("PointLight");lit.Parent=r;lights[m]=lit end;lit.Color=fill;lit.Brightness=S[k.."Lit"];lit.Range=S[k.."Power"]+4 elseif lit then lit:Destroy();lights[m]=nil end
            if S[k.."Mesh"]then dressed[m]=true;local anim=S[k.."Anim"];local tint=anim=="Rainbow"and Color3.fromHSV(t*0.15%1,0.75,1)or anim=="Pulse"and C.Col(k.."TintCol"):Lerp(Color3.new(1,1,1),wave*0.6)or C.Col(k.."TintCol")
                for _,o in ipairs(m:GetDescendants())do
                    if o:IsA("BasePart")and o.Name~="HumanoidRootPart"and(kept[o]and kept[o].Transparency or o.Transparency)<1 then if S[k.."Tint"]or anim=="Rainbow"then keep(o,"Color",tint)end;if S[k.."Mat"]then keep(o,"Material",Enum.Material[S[k.."MatType"]])end;keep(o,"Reflectance",S[k.."Shine"]);keep(o,"Transparency",math.clamp(S[k.."Clear"]/100+(anim=="Fade"and wave*0.7 or 0),0,0.95));if o:IsA("MeshPart")and S[k.."Bare"]then keep(o,"TextureID","")end
                        local list=skins[o];if S[k.."Skin"]then if not list then list={};for _,f in ipairs(Enum.NormalId:GetEnumItems())do local x=Instance.new("Texture");x.Face=f;x.Parent=o;table.insert(list,x)end;skins[o]=list end;local glow=S[k.."SkinGlow"]and 1+S[k.."GlowPower"]/25 or 1;local c=C.Col(k.."SkinCol");for _,x in ipairs(list)do x.Texture=textures[S[k.."SkinTex"]];x.Color3=Color3.new(c.R*glow,c.G*glow,c.B*glow);x.OffsetStudsV=t*S[k.."SkinSpeed"]%4;local size=S[k.."Morph"]and 1.2+wave*1.6 or 2;x.StudsPerTileU,x.StudsPerTileV=size,size end elseif list then for _,x in ipairs(list)do x:Destroy()end;skins[o]=nil end
                    elseif S[k.."Bare"]and o:IsA("Decal")and o.ClassName=="Decal"then keep(o,"Transparency",1)elseif S[k.."Bare"]and o:IsA("SpecialMesh")then keep(o,"TextureId","")end
                end
            elseif dressed[m]then dressed[m]=nil;plain(m)end
        end end
        for m,h in pairs(glows)do if not seen[m]then h:Destroy();glows[m]=nil end end;for m,l in pairs(lights)do if not seen[m]then l:Destroy();lights[m]=nil end end;for m in pairs(dressed)do if not seen[m]then dressed[m]=nil;plain(m)end end
    end
    function F.Tick()
        local now=os.clock();if now>=(F.NextPlaces or 0)and S.EspPlaces then F.NextPlaces=now+8;places()end;if now>=(F.Next or 0)then F.Next=now+0.3;collect();if S.ZoomOut and P.CameraMaxZoomDistance~=S.ZoomDistance then P.CameraMaxZoomDistance=S.ZoomDistance end end
        if S.ChamEOn or S.ChamMOn or S.ChamLOn or next(glows)or next(dressed)then chams()end
    end
    table.insert(H.Cleanups,function()for _,list in pairs(F.Pool)do for _,o in ipairs(list)do pcall(function()o:Remove()end)end end;for _,l in pairs(lights)do l:Destroy()end;plain();gui:Destroy();P.CameraMaxZoomDistance=zoom end)
    return F
end

local function installEffects(C)
    local H,S,P=C.H,C.S,C.P
    local F={Name="Effects",Numbers={},Notes={},Marks={},Hooked=setmetatable({},{__mode="k"})};C.Effects=F;local V,B=C.Visuals,C.Combat
    C.Def({HitOnly=true,HitWindow=1.5,HitSound=false,HitPick="Ping",HitVolume=100,HitPitch=1,HitCustom="",KillSound=false,KillPick="Victory",DmgNums=false,DmgCol={255,255,255},DmgSize=14,DmgTime=1.5,HitNote=false,NoteCol={255,255,255},NoteStyle="Detailed",NoteHP=true,NoteWeapon=true,NoteDist=true,NoteTime=3,HitMark=false,MarkCustom=false,MarkCol={255,255,255},MarkKill={248,113,113},MarkSize=28,MarkThick=2,MarkTime=0.35,MarkPop=true,MarkWave=false,MarkLine=true,MarkGlow=65})
    local sounds={Ping="rbxasset://sounds/electronicpingshort.wav",Snap="rbxasset://sounds/snap.mp3",Click="rbxasset://sounds/clickfast.wav",Slash="rbxasset://sounds/swordslash.wav",Lunge="rbxasset://sounds/swordlunge.wav",Bass="rbxasset://sounds/bass.wav",Switch="rbxasset://sounds/switch.wav",Button="rbxasset://sounds/button.wav",Victory="rbxasset://sounds/victory.wav"};local names={"Ping","Snap","Click","Slash","Lunge","Bass","Switch","Button","Victory","Custom"}
    local function play(pick)local id=pick=="Custom"and S.HitCustom:match("%d+")and"rbxassetid://"..S.HitCustom:match("%d+")or sounds[pick];if not id then return end;local s=Instance.new("Sound");s.SoundId=id;s.Volume=S.HitVolume/100;s.PlaybackSpeed=S.HitPitch;s.Parent=game:GetService("SoundService");s:Play();game:GetService("Debris"):AddItem(s,4)end
    local function mark(at,kill)table.insert(F.Marks,{At=at,Kill=kill,Born=os.clock()});if #F.Marks>12 then table.remove(F.Marks,1)end end;local function ahead()local cam=workspace.CurrentCamera;return cam.CFrame.Position+cam.CFrame.LookVector*30 end
    local a=C.Section("Hit Effects","Hit Detection");C.Toggle(a,"Only While Attacking","HitOnly");C.Number(a,"Attack Window","HitWindow",0.2,5," s",nil,1)
    local b=C.Section("Hit Effects","Hit Sounds");C.Toggle(b,"Hit Sound","HitSound");C.Drop(b,"Sound","HitPick",names);C.Input(b,"Custom Sound ID","HitCustom","123456");C.Number(b,"Volume","HitVolume",0,300,"%");C.Number(b,"Pitch","HitPitch",0.2,3," x",nil,2);C.Button(b,"Preview Hit Sound","PreviewHit",function()play(S.HitPick)end);C.Toggle(b,"Kill Sound","KillSound");C.Drop(b,"Kill Sound","KillPick",names);C.Button(b,"Preview Kill Sound","PreviewKill",function()play(S.KillPick)end)
    local n=C.Section("Hit Effects","Damage Numbers","Right");C.Toggle(n,"Damage Numbers","DmgNums");C.Color(n,"Colour","DmgCol");C.Number(n,"Size","DmgSize",8,40," px");C.Number(n,"Duration","DmgTime",0.3,5," s",nil,1)
    local t=C.Section("Hit Effects","Hit Notifications","Right");C.Toggle(t,"Hit Notifications","HitNote");C.Color(t,"Colour","NoteCol");C.Drop(t,"Style","NoteStyle",{"Detailed","Short"});C.Toggle(t,"Show Health Left","NoteHP");C.Toggle(t,"Show Weapon","NoteWeapon");C.Toggle(t,"Show Distance","NoteDist");C.Number(t,"Duration","NoteTime",1,10," s",nil,1)
    local m=C.Section("Hit Effects","Hit Marker");C.Toggle(m,"Hit Marker","HitMark");C.Toggle(m,"Custom Colours","MarkCustom");C.Color(m,"Hit Colour","MarkCol");C.Color(m,"Lethal Colour","MarkKill");C.Number(m,"Size","MarkSize",8,80," px");C.Number(m,"Thickness","MarkThick",1,8," px");C.Number(m,"Lifetime","MarkTime",0.1,2," s",nil,2);C.Toggle(m,"Pop","MarkPop");C.Toggle(m,"Shockwave","MarkWave");C.Toggle(m,"Outline","MarkLine");C.Number(m,"Glow","MarkGlow",0,100,"%");C.Button(m,"Preview Hit","PreviewMark",function()mark(ahead(),false)end);C.Button(m,"Preview Lethal","PreviewKillMark",function()mark(ahead(),true)end)
    local function hit(model,human,lost)
        local _,_,root=C.Me();local r=B.Root(model);if not root or not r then return end;local far=C.Flat(r.Position,root.Position);if far>(B.Ranged(B.Weapon())and 220 or 40)or S.HitOnly and os.clock()-(B.LastSwing or 0)>S.HitWindow then return end
        local kill=human.Health<=0;F.Hits=(F.Hits or 0)+1;local info=B.Info(B.Type(model));if S.HitSound and not(kill and S.KillSound)and os.clock()-(F.Rang or 0)>0.05 then F.Rang=os.clock();play(S.HitPick)end;if kill and S.KillSound then play(S.KillPick)end
        if S.DmgNums then table.insert(F.Numbers,{At=r.Position+Vector3.new(math.random(-20,20)/10,2,math.random(-20,20)/10),Text=("%.0f"):format(math.max(lost,1)),Born=os.clock()});if #F.Numbers>40 then table.remove(F.Numbers,1)end end
        if S.HitNote then local text=("Hit %s for %.0f"):format(info and(info.displayName or info.name)or B.Type(model),lost);if S.NoteStyle=="Detailed"then if S.NoteHP then text..=(" · %d left"):format(human.Health)end;if S.NoteWeapon then text..=" · "..tostring(C.V("Equipment","Weapon")or"")end;if S.NoteDist then text..=" · "..math.floor(far).." studs"end end;table.insert(F.Notes,{Text=text,Born=os.clock()});if #F.Notes>6 then table.remove(F.Notes,1)end end
        if S.HitMark then mark(r.Position,kill)end
    end
    function F.Draw(cam,view)
        local now=os.clock();local function at(p)local v,on=cam:WorldToViewportPoint(p);return Vector2.new(v.X,v.Y),on and v.Z>0 end
        for i=#F.Numbers,1,-1 do local x=F.Numbers[i];local age=(now-x.Born)/S.DmgTime;if age>=1 then table.remove(F.Numbers,i)else local p,on=at(x.At+Vector3.new(0,age*4,0));if on then V.Write(x.Text,p,C.Col("DmgCol"),S.DmgSize,2,1-age^2)end end end
        for i=#F.Notes,1,-1 do if now-F.Notes[i].Born>S.NoteTime then table.remove(F.Notes,i)end end;for i,x in ipairs(F.Notes)do V.Write(x.Text,Vector2.new(view.X/2,view.Y*0.68+i*17),C.Col("NoteCol"),14,2,math.clamp((S.NoteTime-(now-x.Born))*2,0,1))end
        for i=#F.Marks,1,-1 do local x=F.Marks[i];local age=(now-x.Born)/S.MarkTime;if age>=1 then table.remove(F.Marks,i)else local p,on=at(x.At);if on then
            local size=S.MarkSize/2*(S.MarkPop and 1+0.5*math.max(0,1-age*4)or 1);local col=S.MarkCustom and C.Col(x.Kill and"MarkKill"or"MarkCol")or x.Kill and Color3.fromRGB(248,113,113)or Color3.new(1,1,1);local see=1-age
            for _,d in ipairs({Vector2.new(1,1),Vector2.new(-1,1),Vector2.new(1,-1),Vector2.new(-1,-1)})do local from,to=p+d*size*0.35,p+d*size;if S.MarkGlow>0 then V.Line(from,to,col,S.MarkThick+6,see*S.MarkGlow/300)end;if S.MarkLine then V.Line(from,to,Color3.new(),S.MarkThick+2,see)end;V.Line(from,to,col,S.MarkThick,see)end
            if S.MarkWave then V.Shape("Circle",{Position=p,Radius=size*(1+age*2),Color=col,Filled=false,Transparency=see*0.8,NumSides=32,Thickness=2})end end end end
    end
    function F.Tick()
        if os.clock()<(F.Next or 0)then return end;F.Next=os.clock()+0.3;if not(S.HitSound or S.KillSound or S.DmgNums or S.HitNote or S.HitMark)then return end;local ok,busy=C.Call(C.Mod("Controllers.WeaponController").SwingActive);if ok and busy then B.LastSwing=os.clock()end
        local _,_,root=C.Me();if root then for _,x in ipairs(B.Mobs:GetChildren())do if not F.Hooked[x]and B.Alive(x)and C.Flat(B.Root(x).Position,root.Position)<230 then local h=x:FindFirstChildOfClass("Humanoid");F.Hooked[x]=true;local last=h.Health;C.Connect(h.HealthChanged,function(v)local lost=last-v;last=v;if lost>0.05 then hit(x,h,lost)end end)end end end
    end
    return F
end

local function installWorld(C)
    local H,S=C.H,C.S
    local F={Name="World",Old={}};C.World=F;local L,run,input=game:GetService("Lighting"),game:GetService("RunService"),game:GetService("UserInputService");local terrain=workspace.Terrain
    local function put(o,k,v)local t=F.Old[o]or{};F.Old[o]=t;if t[k]==nil then t[k]=o[k]end;if o[k]~=v then o[k]=v end end
    local function back(o,k)local t=F.Old[o];if t and t[k]~=nil then pcall(function()o[k]=t[k]end);t[k]=nil end end
    local function effect(class,parent)local o=(parent or L):FindFirstChildOfClass(class);if not o then o=Instance.new(class);o.Name="Kromede"..class;if o:IsA("PostEffect")then o.Enabled=false end;o.Parent=parent or L;table.insert(H.Cleanups,function()o:Destroy()end)end;return o end
    -- Each row is one lighting value with its own switch.
    local rows={{"Ambient",{128,128,128}},{"OutdoorAmbient",{128,128,128}},{"ColorShift_Bottom",{0,0,0}},{"ColorShift_Top",{0,0,0}},{"FogColor",{192,192,192}},{"FogEnd",1000,0,10000},{"FogStart",0,0,5000},{"EnvironmentSpecularScale",0.9,0,1,2},{"EnvironmentDiffuseScale",0.8,0,1,2},{"ExposureCompensation",0,-3,3,2},{"ShadowSoftness",0.25,0,1,2},{"Brightness",2,0,10,1},{"ClockTime",15,0,24,1}}
    local words={ColorShift_Bottom="Colour Shift Bottom",ColorShift_Top="Colour Shift Top",OutdoorAmbient="Outdoor Ambient",FogColor="Fog Colour",FogEnd="Fog End",FogStart="Fog Start",EnvironmentSpecularScale="Specular Scale",EnvironmentDiffuseScale="Diffuse Scale",ExposureCompensation="Exposure",ShadowSoftness="Shadow Softness",ClockTime="Time of Day"}
    local w=C.Section("World","Lighting");for _,r in ipairs(rows)do local k="W"..r[1];C.Def({[k]=false,[k.."V"]=r[2]});local name=words[r[1]]or r[1];C.Toggle(w,name,k,function(v)if not v then back(L,r[1])end end);if type(r[2])=="table"then C.Color(w,name.." Value",k.."V")else C.Number(w,name.." Value",k.."V",r[3],r[4],nil,nil,r[5]or 0)end end
    C.Def({WGlobalShadows=false,WPreset="Custom",WClouds=false,WCloudCol={255,255,255},WCover=0.65,WCloudDensity=0.95});C.Toggle(w,"No Global Shadows","WGlobalShadows",function(v)if not v then back(L,"GlobalShadows")end end)
    local times={Dawn=6,Morning=9,Noon=12,Afternoon=15,Sunset=18,Night=0};C.Drop(w,"Time Preset","WPreset",{"Custom","Dawn","Morning","Noon","Afternoon","Sunset","Night"},function(v)if times[v]then S.WClockTimeV=times[v];C.UI.WClockTimeV:UpdateValue(times[v]);C.Set("WClockTime",true)end end)
    local clouds=terrain:FindFirstChildOfClass("Clouds");C.Toggle(w,"Clouds","WClouds",function(v)if not v and clouds then for _,k in ipairs({"Color","Cover","Density","Enabled"})do back(clouds,k)end end end);C.Color(w,"Clouds Colour","WCloudCol");C.Number(w,"Cover","WCover",0,1,nil,nil,2);C.Number(w,"Cloud Density","WCloudDensity",0,1,nil,nil,2)
    -- Screen effects with their own values.
    local fx={{"Bloom","BloomEffect",{{"Intensity",0.5,0,5,2},{"Size",30,0,56},{"Threshold",1.3,0,4,2}}},{"Sun Rays","SunRaysEffect",{{"Spread",0.55,0,1,2},{"Intensity",0.2,0,1,2}}},{"Colour Correction","ColorCorrectionEffect",{{"TintColor",{255,255,255}},{"Brightness",0.02,-1,1,2},{"Contrast",0.12,-1,1,2},{"Saturation",0.2,-1,1,2}}},{"Atmosphere","Atmosphere",{{"Color",{199,199,199}},{"Decay",{92,60,13}},{"Density",0.28,0,1,2},{"Offset",1,0,1,2},{"Glare",0.3,0,10,2},{"Haze",1.6,0,10,2}}}}
    local a=C.Section("World","Atmosphere","Right");for _,e in ipairs(fx)do local k="X"..e[2];C.Def({[k]=false});C.Toggle(a,e[1],k,function(v)if not v then local o=F[e[2]];if o then for p in pairs(F.Old[o]or{})do back(o,p)end end end end);for _,p in ipairs(e[3])do local n=k..p[1];C.Def({[n]=p[2]});local title=e[1].." "..(p[1]=="TintColor"and"Tint"or p[1]=="Color"and"Colour"or p[1]);if type(p[2])=="table"then C.Color(a,title,n)else C.Number(a,title,n,p[3],p[4],nil,nil,p[5]or 0)end end end
    C.Def({Noise=false,NoisePick="Night",NoiseVol=1,Blur=false,BlurPower=15,Aspect=false,AspectX=1,AspectY=1,NoRender=false,Fov=false,FovV=70,NoGrass=false})
    local x=C.Section("World","Camera and Sound","Right");local noises={Night="rbxassetid://9112749030",Wind="rbxassetid://93035214379043",Fire="rbxassetid://158853971",Choir="rbxassetid://1841594242",Hum="rbxassetid://9126086563"};local noise
    C.Toggle(x,"Background Noise","Noise");C.Drop(x,"Noise","NoisePick",{"Night","Wind","Fire","Choir","Hum"});C.Number(x,"Noise Volume","NoiseVol",0,5," x",nil,1);C.Toggle(x,"Motion Blur","Blur");C.Number(x,"Blur Amount","BlurPower",1,100,"%");C.Toggle(x,"Aspect Ratio","Aspect");C.Number(x,"Ratio X","AspectX",0.3,1.5,nil,nil,2);C.Number(x,"Ratio Y","AspectY",0.3,1.5,nil,nil,2)
    C.Toggle(x,"Field of View","Fov",function(v)if not v and workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView=70 end end);C.Number(x,"View Amount","FovV",30,120,"°")
    local function grass(on)if type(sethiddenproperty)=="function"then sethiddenproperty(terrain,"Decoration",on)end end;C.Toggle(x,"Remove Grass","NoGrass",function(v)grass(not v)end);if S.NoGrass then pcall(grass,false)end

    C.Def({Weather=false,WeatherCol={200,220,255},WeatherType="Rain",WeatherPower=100,WeatherSpeed=100,WeatherSize=1,WeatherWind=35,WeatherOwnCol=false,WeatherMatch=false})
    local kinds={Rain={Tex="rbxasset://textures/particles/sparkles_main.dds",Rate=500,Speed=90,Size=0.12,Life=0.9,Stretch=true,Col={200,220,255},Sky={0.45,2.5}},Snow={Tex="rbxasset://textures/whiteCircle.png",Rate=260,Speed=11,Size=0.22,Life=6,Col={255,255,255},Sky={0.4,2}},Ash={Tex="rbxasset://textures/whiteCircle.png",Rate=160,Speed=7,Size=0.18,Life=7,Col={120,115,110},Sky={0.5,4}},Embers={Tex="rbxasset://textures/whiteCircle.png",Rate=120,Speed=8,Size=0.15,Life=6,Col={255,130,50},Sky={0.4,3}},Petals={Tex="rbxasset://textures/whiteCircle.png",Rate=90,Speed=9,Size=0.3,Life=6,Col={255,170,205},Sky={0.3,1}},Sandstorm={Tex="rbxasset://textures/particles/smoke_main.dds",Rate=70,Speed=30,Size=9,Life=2.5,Col={210,170,110},Sky={0.6,6}}}
    local e=C.Section("World","Weather");C.Toggle(e,"Weather","Weather");C.Drop(e,"Type","WeatherType",{"Rain","Snow","Ash","Embers","Petals","Sandstorm"});C.Number(e,"Effect Intensity","WeatherPower",5,300,"%");C.Number(e,"Effect Speed","WeatherSpeed",10,300,"%");C.Number(e,"Effect Size","WeatherSize",0.2,5," x",nil,1);C.Number(e,"Wind","WeatherWind",0,100,"%");C.Toggle(e,"Effect Custom Colour","WeatherOwnCol");C.Color(e,"Weather Colour","WeatherCol");C.Toggle(e,"Match Atmosphere","WeatherMatch")
    local cloud,drops
    local function weather()
        local k=kinds[S.WeatherType];if not S.Weather or not k then if cloud then cloud:Destroy();cloud=nil;if F.Matched then F.Matched=nil;local o=F.Atmosphere;if o and not S.XAtmosphere then back(o,"Density");back(o,"Haze")end end end;return end
        if not cloud or not cloud.Parent then cloud=Instance.new("Part");cloud.Name="KromedeWeather";cloud.Anchored=true;cloud.CanCollide=false;cloud.CanQuery=false;cloud.CanTouch=false;cloud.Transparency=1;cloud.Size=Vector3.new(110,1,110);cloud.Parent=workspace;drops=Instance.new("ParticleEmitter");drops.EmissionDirection=Enum.NormalId.Bottom;drops.Parent=cloud end
        local speed=k.Speed*S.WeatherSpeed/100;drops.Texture=k.Tex;drops.Rate=k.Rate*S.WeatherPower/100;drops.Speed=NumberRange.new(speed*0.85,speed*1.15);drops.Lifetime=NumberRange.new(k.Life);local size=k.Size*S.WeatherSize;drops.Size=NumberSequence.new(size,size*0.8);drops.Squash=NumberSequence.new(k.Stretch and 2.6 or 0);drops.Orientation=k.Stretch and Enum.ParticleOrientation.VelocityParallel or Enum.ParticleOrientation.FacingCamera;drops.Color=ColorSequence.new(S.WeatherOwnCol and C.Col("WeatherCol")or C.Rgb(k.Col));drops.Transparency=NumberSequence.new(k.Size>2 and 0.8 or 0.25);drops.LightInfluence=S.WeatherType=="Embers"and 0 or 0.6;drops.Acceleration=Vector3.new(S.WeatherWind*0.5,0,S.WeatherWind*0.2);drops.SpreadAngle=Vector2.new(k.Stretch and 3 or 25,k.Stretch and 3 or 25)
        if S.WeatherMatch and not S.XAtmosphere then F.Atmosphere=F.Atmosphere or effect("Atmosphere");F.Matched=true;put(F.Atmosphere,"Density",k.Sky[1]);put(F.Atmosphere,"Haze",k.Sky[2])end
    end
    local sides={"SkyboxFt","SkyboxBk","SkyboxLf","SkyboxRt","SkyboxUp","SkyboxDn"};local skies={Night={12064121,12064107,12063984,12064115,12064131,12064152},Nebula={159454293,159454299,159454286,159454300,159454288,159454296},["Pink Sky"]={271042556,271042516,271042310,271042467,271077958,271077243}};C.Def({Sky=false,SkyPick="Night",Skies={},SkyAll="",SkyName="",SkyFront="",SkyBack="",SkyLeft="",SkyRight="",SkyTop="",SkyBottom=""})
    local function skyNames()local out={"Night","Nebula","Pink Sky"};for n in pairs(S.Skies)do table.insert(out,n)end;return out end
    local k=C.Section("World","Skybox","Right");local pick;C.Toggle(k,"Skybox","Sky");pick=C.Drop(k,"Selected","SkyPick",skyNames());C.Input(k,"Image for All Sides","SkyAll","image or sky ID");C.Input(k,"Name","SkyName","My sky");for _,n in ipairs({"Front","Back","Left","Right","Top","Bottom"})do C.Input(k,n.." Side","Sky"..n,"image ID")end
    local function custom()local all=S.SkyAll:match("%d+");local out={};for i,n in ipairs({"Front","Back","Left","Right","Top","Bottom"})do out[i]=tonumber(S["Sky"..n]:match("%d+")or all);assert(out[i],"Enter an image ID for every side, or one for all")end
        if all then local ok,got=pcall(game.GetObjects,game,"rbxassetid://"..all);local sky=ok and got[1]and(got[1]:IsA("Sky")and got[1]or got[1]:FindFirstChildWhichIsA("Sky",true));if sky then for i,s in ipairs(sides)do out[i]=tonumber(tostring(sky[s]):match("%d+"))or out[i]end end end;return out end
    local function refresh()pick:ClearOptions();pick:InsertOptions(skyNames());pick:UpdateSelection(S.SkyPick)end
    C.Button(k,"Create Skybox","SkyNew",function()local n=S.SkyName:match("^%s*(.-)%s*$");assert(n~=""and not skies[n],"Give the skybox its own name");S.Skies[n]=custom();S.SkyPick=n;refresh();C.Save()end);C.Button(k,"Save Changes to Selected","SkySave",function()assert(S.Skies[S.SkyPick],"Pick one of your own skyboxes");S.Skies[S.SkyPick]=custom();C.Save()end);C.Button(k,"Delete Custom Skybox","SkyDrop",function()assert(S.Skies[S.SkyPick],"Pick one of your own skyboxes");S.Skies[S.SkyPick]=nil;S.SkyPick="Night";refresh();C.Save()end)
    local mySky,oldSky
    local function sky()
        if not S.Sky then if mySky then mySky:Destroy();mySky=nil;if oldSky then oldSky.Parent=L;oldSky=nil end end;return end;local ids=S.Skies[S.SkyPick]or skies[S.SkyPick];if not ids then return end
        if not mySky then oldSky=L:FindFirstChildOfClass("Sky");if oldSky then oldSky.Parent=nil end;mySky=Instance.new("Sky");mySky.Name="KromedeSky";mySky.Parent=L end;for i,s in ipairs(sides)do local v="rbxassetid://"..ids[i];if mySky[s]~=v then mySky[s]=v end end
    end
    C.Def({Water=false,WaterCol={40,95,130},WaterShine=70,WaterWaves=55,WaterClear=70});local q=C.Section("World","Water");C.Toggle(q,"Realistic Water","Water",function(v)if not v then for _,p in ipairs({"WaterColor","WaterReflectance","WaterWaveSize","WaterWaveSpeed","WaterTransparency"})do back(terrain,p)end end end);C.Color(q,"Water Colour","WaterCol");C.Number(q,"Reflections","WaterShine",0,100,"%");C.Number(q,"Waves","WaterWaves",0,100,"%");C.Number(q,"Clarity","WaterClear",0,100,"%")

    C.Def({FreeKey="",FreeSpeed=40,FreeSprint=3,FreeSmooth=10});local f=C.Section("World","Free Cam","Right");local free,look,at,want=false,nil,nil,nil;local CAS=game:GetService("ContextActionService");local keys={};local moves={[Enum.KeyCode.W]=Vector3.new(0,0,-1),[Enum.KeyCode.S]=Vector3.new(0,0,1),[Enum.KeyCode.A]=Vector3.new(-1,0,0),[Enum.KeyCode.D]=Vector3.new(1,0,0),[Enum.KeyCode.E]=Vector3.new(0,1,0),[Enum.KeyCode.Q]=Vector3.new(0,-1,0)}
    local function freecam(on)
        local cam=workspace.CurrentCamera;if on==free then return end;free=on;H.FreeCam=on;keys={}
        if on then at=cam.CFrame.Position;want=at;local px,py=cam.CFrame:ToOrientation();look=Vector2.new(px,py);cam.CameraType=Enum.CameraType.Scriptable;local list={Enum.KeyCode.LeftShift};for key in pairs(moves)do table.insert(list,key)end;CAS:BindActionAtPriority("KromedeFree",function(_,state,i)keys[i.KeyCode]=state==Enum.UserInputState.Begin or nil;return Enum.ContextActionResult.Sink end,false,1e4,table.unpack(list))
        else CAS:UnbindAction("KromedeFree");cam.CameraType=Enum.CameraType.Custom;input.MouseBehavior=Enum.MouseBehavior.Default end
    end
    C.Def({FreeCam=false});S.FreeCam=false;C.Toggle(f,"Free Cam","FreeCam",freecam,"Moves with W A S D Q E, look with the right mouse button");C.Bind(f,"Free Cam Key","FreeKey",function()C.Set("FreeCam",not S.FreeCam);freecam(S.FreeCam)end);C.Number(f,"Speed","FreeSpeed",5,400," /s");C.Number(f,"Sprint Multiplier","FreeSprint",1,10," x",nil,1);C.Number(f,"Smoothing","FreeSmooth",1,30)
    C.Connect(input.InputChanged,function(i)if free and(i.UserInputType==Enum.UserInputType.MouseMovement and input:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)or i.UserInputType==Enum.UserInputType.Touch)then look=Vector2.new(math.clamp(look.X-i.Delta.Y*0.004,-1.5,1.5),look.Y-i.Delta.X*0.004)end end)
    local blur=Instance.new("BlurEffect");blur.Name="KromedeBlur";blur.Size=0;blur.Parent=L;local lastLook
    run:BindToRenderStep("KromedeCamera",Enum.RenderPriority.Camera.Value+5,function(dt)
        if not H.Alive then return end;local cam=workspace.CurrentCamera
        if free then input.MouseBehavior=input:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)and Enum.MouseBehavior.LockCurrentPosition or Enum.MouseBehavior.Default;local turn=CFrame.fromOrientation(look.X,look.Y,0);local dir=Vector3.zero;for key in pairs(keys)do dir+=moves[key]or Vector3.zero end;if dir.Magnitude>0 then want+=turn:VectorToWorldSpace(dir.Unit)*S.FreeSpeed*(keys[Enum.KeyCode.LeftShift]and S.FreeSprint or 1)*dt end;at=at:Lerp(want,math.clamp(dt*(31-S.FreeSmooth),0,1));cam.CFrame=CFrame.new(at)*turn end
        if S.Fov and cam.FieldOfView~=S.FovV then cam.FieldOfView=S.FovV end
        if S.Blur then local v=cam.CFrame.LookVector;blur.Size=lastLook and math.min((v-lastLook).Magnitude*S.BlurPower*3,40)or 0;lastLook=v elseif blur.Size~=0 then blur.Size=0 end
        if S.Aspect then cam.CFrame*=CFrame.new(0,0,0,S.AspectX,0,0,0,S.AspectY,0,0,0,1)end
    end)
    function F.Apply()
        for _,r in ipairs(rows)do local n="W"..r[1];if S[n]then put(L,r[1],type(r[2])=="table"and C.Col(n.."V")or S[n.."V"])end end;if S.WGlobalShadows then put(L,"GlobalShadows",false)end
        if S.WClouds then if not clouds then clouds=effect("Clouds",terrain)end;put(clouds,"Enabled",true);put(clouds,"Color",C.Col("WCloudCol"));put(clouds,"Cover",S.WCover);put(clouds,"Density",S.WCloudDensity)end
        for _,e in ipairs(fx)do local n="X"..e[2];if S[n]then local o=F[e[2]];if not o or not o.Parent then o=effect(e[2]);F[e[2]]=o end;if o:IsA("PostEffect")then put(o,"Enabled",true)end;for _,p in ipairs(e[3])do put(o,p[1],type(p[2])=="table"and C.Col(n..p[1])or S[n..p[1]])end end end
        if S.Water then put(terrain,"WaterColor",C.Col("WaterCol"));put(terrain,"WaterReflectance",S.WaterShine/100);put(terrain,"WaterWaveSize",S.WaterWaves/100);put(terrain,"WaterWaveSpeed",8+S.WaterWaves/5);put(terrain,"WaterTransparency",S.WaterClear/100)end
    end
    C.Connect(run.Heartbeat,function()local ok,err=pcall(F.Apply);if not ok then H.Errors.World=tostring(err)end;if cloud and workspace.CurrentCamera then cloud.CFrame=CFrame.new(workspace.CurrentCamera.CFrame.Position+Vector3.new(0,38,0))end end)
    function F.Tick()
        if os.clock()<(F.Next or 0)then return end;F.Next=os.clock()+0.4;weather();sky()
        if S.Noise then if not noise then noise=Instance.new("Sound");noise.Name="KromedeNoise";noise.Looped=true;noise.Parent=game:GetService("SoundService")end;if noise.SoundId~=noises[S.NoisePick]then noise.SoundId=noises[S.NoisePick]end;noise.Volume=S.NoiseVol;if not noise.Playing then noise:Play()end elseif noise then noise:Destroy();noise=nil end
    end
    table.insert(H.Cleanups,function()
        run:UnbindFromRenderStep("KromedeCamera");freecam(false);blur:Destroy();S.Weather=false;S.Sky=false;pcall(weather);pcall(sky);if noise then noise:Destroy()end;if S.NoGrass then pcall(grass,true)end;if S.Fov then workspace.CurrentCamera.FieldOfView=70 end;for o,t in pairs(F.Old)do for p,v in pairs(t)do pcall(function()o[p]=v end)end end
    end)
    return F
end

local function installAlerts(C)
    local S,P,H=C.S,C.P,C.H
    local F={Name="Alerts",Near={}};C.Alerts=F;local players=game:GetService("Players")
    C.Def({GameAlerts=false,SendAlerts=false,PingMe=false,PingId="",ShowName=false,AlertEvents={["Goal finished"]=true,["Level up"]=true,["Rare drop"]=true,["Boss spawned"]=true,Death=true,Disconnected=true,Summary=true},NearRange=150,SummaryEvery=30,EarnScreen=false,EarnSummary=false,Days={}})
    local sec=C.Section("Alerts","Alerts");C.Toggle(sec,"Show Alerts in Game","GameAlerts");C.Multi(sec,"Events","AlertEvents",{"Goal finished","Level up","Rare drop","Boss spawned","Boss","Quest","Death","Disconnected","Player near","Summary"},false);C.Number(sec,"Player Range","NearRange",30,1000," studs");C.Number(sec,"Summary Every","SummaryEvery",5,240," min")
    local hook=C.Section("Alerts","Discord Webhook","Right");C.Toggle(hook,"Send Alerts","SendAlerts");C.Input(hook,"Webhook URL","Webhook","https://discord.com/api/webhooks/...");C.Toggle(hook,"Ping Me","PingMe");C.Input(hook,"Discord User ID","PingId","123456789");C.Toggle(hook,"Show My Name","ShowName");C.Button(hook,"Send a Test Message","TestWebhook",function()C.SendWebhook("Test",{{name="Status",value="Webhook connected"}})end)
    local earn=C.Section("Alerts","Earnings");C.Toggle(earn,"Earnings per Hour on Screen","EarnScreen");C.Toggle(earn,"Add Earnings to the Summary","EarnSummary");C.Label(earn,"Earnings","No earnings yet");C.Label(earn,"Week","Last 7 days")
    function C.Alert(event,title,text)
        if not S.AlertEvents[event]then return end;if S.GameAlerts then C.Window:Notify({Title=title,Description=text or"",Lifetime=5})end
        if S.SendAlerts and C.ValidWebhook(S.Webhook)then task.spawn(function()local ok,err=pcall(C.SendWebhook,title,{{name="Details",value=text and text~=""and text or"-"}});if not ok then H.Errors.Webhook=tostring(err)end end)end
    end
    local last;local function today()local k=os.date("%Y-%m-%d");local d=S.Days[k];if not d then d={XP=0,Marks=0,Kills=0,Quests=0};S.Days[k]=d;local all={};for n in pairs(S.Days)do table.insert(all,n)end;table.sort(all);while #all>7 do S.Days[table.remove(all,1)]=nil end end;return d end
    local function track()
        local lv,xp,marks=C.Level(),tonumber(C.V("Progression","Experience"))or 0,C.Marks();local st=S.Session
        if last then local gain=lv==last.Level and xp-last.XP or lv>last.Level and math.max(0,last.Need-last.XP)+xp or 0;gain=math.max(gain,0);st.XP+=gain;local m=math.max(0,marks-last.Marks);st.Marks+=m;local d=today();d.XP+=gain;d.Marks+=m;d.Kills+=math.max(0,st.Kills-last.Kills);d.Quests+=math.max(0,st.Quests-last.Quests)
            if lv>last.Level then st.Levels+=lv-last.Level;C.Alert("Level up","Level "..lv,"You reached level "..lv)end end
        last={Level=lv,XP=xp,Marks=marks,Need=C.Need(),Kills=st.Kills,Quests=st.Quests}
    end
    local rare={Rare=true,Epic=true,Legendary=true,Mythic=true,Divine=true,Secret=true}
    local function drops()if F.Watching or not C.D("Inventory","Weapons")then return end;F.Watching=true;for _,cat in ipairs({"Weapons","Armors","Accessories"})do local box=C.D("Inventory",cat);if box then C.Connect(box.ChildAdded,function(o)task.wait(0.3);local id=o:FindFirstChild("ItemId");if id and os.clock()-F.Born>5 then local _,rarity,d=C.Mod("Data.Rarities").FindItem(id.Value);if rare[rarity]then S.Session.Rares+=1;C.Alert("Rare drop",rarity.." item",d and d.DisplayName or id.Value)end end end)end end end
    F.Born=os.clock();F.At=os.clock();function F.Rate()local t=math.max(os.time()-S.Session.Started,60)/3600;return S.Session.XP/t,S.Session.Marks/t,S.Session.Kills/t end
    function F.Summary()local s=S.Session;local fields={{name="Level",value=tostring(C.Level()).." (+"..s.Levels..")",inline=true},{name="Kills",value=tostring(s.Kills),inline=true},{name="Quests",value=tostring(s.Quests),inline=true},{name="Chests",value=tostring(s.Chests),inline=true},{name="Deaths",value=tostring(s.Deaths),inline=true}};if S.EarnSummary then local x,m=F.Rate();table.insert(fields,{name="XP",value=("+%d (%d an hour)"):format(s.XP,x),inline=true});table.insert(fields,{name="Marks",value=("+%d (%d an hour)"):format(s.Marks,m),inline=true})end;C.SendWebhook("Session summary",fields)end
    local screen=Instance.new("ScreenGui");screen.Name="KromedeEarnings";screen.ResetOnSpawn=false;screen.Parent=C.GuiParent();local box=Instance.new("TextLabel");box.Size=UDim2.fromOffset(190,58);box.Position=UDim2.new(0,12,0.5,-29);box.BackgroundColor3=Color3.fromRGB(16,12,24);box.BackgroundTransparency=0.25;box.TextColor3=Color3.new(1,1,1);box.Font=Enum.Font.GothamMedium;box.TextSize=12;box.Visible=false;box.Parent=screen;Instance.new("UICorner",box).CornerRadius=UDim.new(0,8)
    function F.Tick()
        local now=os.clock();if now<(F.Next or 0)or not C.D("Progression")then return end;F.Next=now+1;track();drops();local x,m,k=F.Rate();local text=("%d XP an hour\n%d Marks an hour\n%d kills an hour"):format(x,m,k);C.Say("Earnings",text);box.Visible=S.EarnScreen;box.Text=text
        local rows={};local days={};for n in pairs(S.Days)do table.insert(days,n)end;table.sort(days,function(a,b)return a>b end);for _,n in ipairs(days)do local d=S.Days[n];table.insert(rows,("%s · %d XP · %d Marks · %d kills"):format(n:sub(6),d.XP,d.Marks,d.Kills))end;C.Say("Week",#rows>0 and table.concat(rows,"\n")or"Last 7 days")
        if now-F.At>S.SummaryEvery*60 then F.At=now;if S.AlertEvents.Summary and S.SendAlerts and C.ValidWebhook(S.Webhook)then C.Job("Summary",F.Summary)end end
        local _,_,root=C.Me();if root then for _,p in ipairs(players:GetPlayers())do local r=p~=P and p.Character and p.Character:FindFirstChild("HumanoidRootPart");if r and not C.Friend(p)and C.Flat(r.Position,root.Position)<=S.NearRange then if not F.Near[p]then F.Near[p]=now;C.Alert("Player near","Player nearby","Someone is within "..math.floor(S.NearRange).." studs")end else F.Near[p]=nil end end end
    end
    table.insert(H.Cleanups,function()screen:Destroy()end);return F
end

local function installOvernight(C)
    local H,S,P=C.H,C.S,C.P
    local F={Name="Overnight",Attempts=0,NextRejoin=0,Began=os.clock(),MovedAt=os.clock()};C.Overnight=F;local run,tp,players,lighting=game:GetService("RunService"),game:GetService("TeleportService"),game:GetService("Players"),game:GetService("Lighting")
    C.Def({AutoRejoin=false,AutoExecute=false,RejoinDelay=5,RejoinTries=3,RestartStuck=false,StuckAfter=15,StopAfter=0,GoalOn=false,GoalKind="Level",GoalAmount=50,HoursOn=false,HourFrom=0,HourUntil=0,LeaveDone=false,LeaveFull=false,MostPlayers=10,LeaveClose=false,Dashboard=false,NoRender=false,FpsOn=false,Fps=60,AntiAFK=false,LowFps=false,LowPreset="Balanced",HopMax=0,HopWait=10,HideUser=false,Slot=1})
    local a=C.Section("Overnight","Keep It Running");C.Toggle(a,"Auto Rejoin","AutoRejoin",function()F.Attempts=0;C.AutoExecute:Arm()end,"Comes back after a disconnect, never after a ban");C.Number(a,"Rejoin Delay","RejoinDelay",1,60," s");C.Number(a,"Rejoin Tries","RejoinTries",1,20);C.Toggle(a,"Run Again After a Teleport","AutoExecute",function()C.AutoExecute:Arm()end);C.Toggle(a,"Restart When Stuck","RestartStuck");C.Number(a,"Stuck After","StuckAfter",3,60," min");C.Number(a,"Stop After","StopAfter",0,24," h",function()F.Began=os.clock()end,1);C.Toggle(a,"Anti AFK","AntiAFK")
    local g=C.Section("Overnight","Goals and Hours");C.Toggle(g,"Stop at My Goal","GoalOn",function()F.Reached=false end);C.Drop(g,"Goal","GoalKind",{"Level","Marks","Kills","Quests"},function()F.Reached=false end);C.Input(g,"Amount","GoalAmount","50",function()F.Reached=false end,true);C.Toggle(g,"Only Farm Between These Hours","HoursOn");C.Number(g,"From Hour","HourFrom",0,23);C.Number(g,"Until Hour","HourUntil",0,23);C.Toggle(g,"Leave the Game When Done","LeaveDone")
    local q=C.Section("Overnight","Quiet Servers","Right");C.Toggle(q,"Leave Full Servers","LeaveFull");C.Number(q,"Players at Most","MostPlayers",1,30);C.Toggle(q,"Leave When a Player Stays Close","LeaveClose")
    local v=C.Section("Overnight","Performance","Right");C.Toggle(v,"AFK Screen","Dashboard",function()F.Screen()end,"A dark screen with your progress");C.Toggle(v,"Turn Off 3D Rendering","NoRender",function()F.Screen()end);local cap=type(getfpscap)=="function"and getfpscap()or 0;local function fps()if type(setfpscap)=="function"then setfpscap(S.FpsOn and S.Fps or cap)end end;C.Toggle(v,"Limit FPS","FpsOn",fps);C.Number(v,"FPS","Fps",10,240,nil,fps);if S.FpsOn then fps()end
    local low={{"Lower Render Quality","LowQuality"},{"Grey Sky","LowSky"},{"Disable Particles","LowParticles"},{"Disable Trails and Beams","LowTrails"},{"Disable Screen Effects","LowPost"},{"Disable Shadows","LowShadows"},{"Hide Textures and Decals","LowTextures"},{"Simplify Materials","LowMaterials"},{"Unlock FPS","LowUnlock"}};for _,x in ipairs(low)do C.Def({[x[2]]=false})end
    local l=C.Section("Session","Low FPS Mode");local kept=setmetatable({},{__mode="k"});local function change(o,k,x)local t=kept[o]or{};kept[o]=t;if t[k]==nil then t[k]=o[k]end;if o[k]~=x then o[k]=x end end;local quality
    local function slim(o)
        if o:IsA("ParticleEmitter")or o:IsA("Fire")or o:IsA("Smoke")or o:IsA("Sparkles")then if S.LowParticles and o.Name~="KromedeWeather"then change(o,"Enabled",false)end elseif o:IsA("Trail")or o:IsA("Beam")then if S.LowTrails then change(o,"Enabled",false)end elseif o:IsA("PostEffect")then if S.LowPost then change(o,"Enabled",false)end elseif o:IsA("Decal")then if S.LowTextures then change(o,"Transparency",1)end elseif o:IsA("BasePart")then if S.LowShadows then change(o,"CastShadow",false)end;if S.LowMaterials and o.Material~=Enum.Material.SmoothPlastic and not o:IsA("Terrain")then change(o,"Material",Enum.Material.SmoothPlastic)end end
    end
    local function restore()for o,t in pairs(kept)do for k,x in pairs(t)do pcall(function()o[k]=x end)end end;table.clear(kept);if quality then pcall(function()settings().Rendering.QualityLevel=quality end);quality=nil end;if F.Greyed and lighting then F.Greyed.Parent=lighting;F.Greyed=nil end end
    local function lowMode()
        F.LowRun=(F.LowRun or 0)+1;local id=F.LowRun;restore();if S.LowUnlock and S.LowFps and type(setfpscap)=="function"then setfpscap(0)else fps()end;if not S.LowFps then return end;if S.LowQuality then pcall(function()quality=settings().Rendering.QualityLevel;settings().Rendering.QualityLevel=Enum.QualityLevel.Level01 end)end;if S.LowShadows then change(lighting,"GlobalShadows",false)end;if S.LowSky then F.Greyed=lighting:FindFirstChildOfClass("Sky");if F.Greyed then F.Greyed.Parent=nil end end
        task.spawn(function()for _,where in ipairs({lighting,workspace})do for i,o in ipairs(where:GetDescendants())do if not H.Alive or F.LowRun~=id then return end;pcall(slim,o);if i%400==0 then task.wait()end end end end)
    end
    local presets={Light={"LowQuality","LowTrails"},Balanced={"LowQuality","LowParticles","LowTrails","LowPost","LowShadows"},Potato={"LowQuality","LowSky","LowParticles","LowTrails","LowPost","LowShadows","LowTextures","LowMaterials","LowUnlock"}}
    C.Toggle(l,"Low FPS Mode","LowFps",function(on)if on then local any=false;for _,x in ipairs(low)do any=any or S[x[2]]end;if not any then for _,k in ipairs(presets[S.LowPreset])do C.Set(k,true)end end end;lowMode()end);C.Drop(l,"Preset","LowPreset",{"Light","Balanced","Potato"},function(p)for _,x in ipairs(low)do C.Set(x[2],table.find(presets[p],x[2])~=nil)end;lowMode()end);for _,x in ipairs(low)do C.Toggle(l,x[1],x[2],lowMode)end
    C.Connect(workspace.DescendantAdded,function(o)if S.LowFps then pcall(slim,o)end end)
    local sv=C.Section("Session","Server","Right");C.Number(sv,"Hop Max Players","HopMax",0,50);C.Number(sv,"Hop Cooldown","HopWait",1,120," s")
    -- Looks through the public server list and joins one that fits.
    function F.Hop(smallest,most)
        assert(os.clock()>=(F.NextHop or 0),"Hop is cooling down");F.NextHop=os.clock()+S.HopWait;local cursor,best="",nil
        for _=1,4 do local raw=game:HttpGet("https://games.roblox.com/v1/games/"..game.PlaceId.."/servers/Public?excludeFullGames=true&limit=100&sortOrder=Asc"..(cursor~=""and"&cursor="..cursor or""));local page=C.HTTP:JSONDecode(raw)
            for _,s in ipairs(page.data or{})do local n=tonumber(s.playing)or 99;if s.id~=game.JobId and n<(tonumber(s.maxPlayers)or 0)-1 and(most<=0 or n<=most)and n>0 then if not best or(smallest and n<best.playing or not smallest and math.random()<0.3)then best=s end end end;if best or not page.nextPageCursor then break end;cursor=page.nextPageCursor end
        assert(best,"No fitting server found");C.Save();C.AutoExecute:Arm();tp:TeleportToPlaceInstance(game.PlaceId,best.id,P)
    end
    function F.Rejoin()C.Save();C.AutoExecute:Arm();if #players:GetPlayers()<=1 then tp:Teleport(game.PlaceId,P)else tp:TeleportToPlaceInstance(game.PlaceId,game.JobId,P)end end
    C.Button(sv,"Rejoin","Rejoin",F.Rejoin);C.Button(sv,"Server Hop","ServerHop",function()F.Hop(false,S.HopMax)end);C.Button(sv,"Hop to Smallest Server","SmallHop",function()F.Hop(true,S.HopMax)end);C.Button(sv,"Copy Join Script","CopyJoin",function()setclipboard(('game:GetService("TeleportService"):TeleportToPlaceInstance(%d,"%s",game:GetService("Players").LocalPlayer)'):format(game.PlaceId,game.JobId));C.Status("Join script copied")end)
    -- On this screen my own name reads as the line below: over my head, in the game's menus, in chat and on the player list.
    local ALIAS="I am Kromede";local core=game:GetService("CoreGui");local named,fresh={},{}
    local function alias(text)
        for _,n in ipairs({P.DisplayName,P.Name})do local from=1;while true do local a,b=text:lower():find(n:lower(),from,true);if not a then break end;if(text:sub(a-1,a-1)..text:sub(b+1,b+1)):find("[%w_]")then from=b+1 else text=text:sub(1,a-1)..ALIAS..text:sub(b+1);from=a+#ALIAS end end end;return text
    end
    -- The tag over my head is the name in white and then the lineage, letter by letter in its own colors.
    local function tag(text)
        local colors={};for c in text:gmatch('color="(#%x+)"')do table.insert(colors,c)end;if #colors==0 then return ALIAS end;local word="Kromede";local out="I am ";for i=1,#word do out..=('<font color="%s">%s</font>'):format(colors[math.ceil(i*#colors/#word)],word:sub(i,i))end;return out
    end
    local function rename(o)
        if not(o:IsA("TextLabel")or o:IsA("TextButton"))then return end;local e,text=named[o],o.Text;if text==""or e and text==e.Shown then return end;local new=alias(text);if new==text then return end;if o.Name=="Name"and o.Parent and o.Parent.Name=="NameRow"then new=tag(text)end
        if not e then e={};named[o]=e;e.Link=o:GetPropertyChangedSignal("Text"):Connect(function()if H.Alive and S.HideUser then setthreadidentity(8);pcall(rename,o)end end)end;e.Real,e.Shown=text,new;o.Text=new
    end
    local function realName()for o,e in pairs(named)do e.Link:Disconnect();pcall(function()if o.Text==e.Shown then o.Text=e.Real end end)end;table.clear(named)end
    local function showName()
        if not S.HideUser or F.Naming then return end;F.Naming=true;C.Window:SetUserInfoState(false);for _,o in ipairs(C.GuiParent():GetDescendants())do if o:IsA("TextLabel")and o.Text=="Hidden"then o.Text=ALIAS end end
        task.spawn(function()setthreadidentity(8);local turn=0
            while H.Alive and S.HideUser do
                if turn%50==0 then local seen=0; for o,e in pairs(named)do if not o:IsDescendantOf(game)then e.Link:Disconnect();named[o]=nil end end;local places=P.PlayerGui:GetChildren();table.insert(places,core);table.insert(places,P.Character);for _,place in ipairs(places)do for _,o in ipairs(place:GetDescendants())do seen+=1;if seen%1500==0 then task.wait()end;if not(H.Alive and S.HideUser)then break end;pcall(rename,o)end end end
                local list=fresh;fresh={};for _,o in ipairs(list)do pcall(rename,o)end;turn+=1;task.wait(0.2)
            end;F.Naming=false;if H.Alive then realName();C.Window:SetUserInfoState(true)end
        end)
    end
    for _,place in ipairs({P.PlayerGui,core})do C.Connect(place.DescendantAdded,function(o)if S.HideUser and(o:IsA("TextLabel")or o:IsA("TextButton"))then table.insert(fresh,o)end end)end;table.insert(H.Cleanups,realName)
    local st=C.Section("Session","Hub","Right");C.Toggle(st,"Hide My Name","HideUser",showName,"Shows \"I am Kromede\" instead, on your screen only");if S.HideUser then showName()end;C.Label(st,"SessionInfo","This session")
    C.Button(st,"Reset Session","ResetSession",function()S.Session=C.NewSession();C.Save()end);C.Button(st,"Copy State","CopyState",function()local _,_,root=C.Me();local report={Game="Ascendia",Place=game.PlaceVersion,Activity=C.Activity,Status=H.Status,Errors=H.Errors,Level=C.Level(),Zone=root and C.Zone(root.Position),Session=S.Session,Attacks=C.Combat.Seen,Specials=C.Combat.Specials,Parries=C.Combat.Parries,Dodges=C.Combat.Dodges,Casts=C.Combat.Casts,Hops=C.Travel.Hops};local raw=C.HTTP:JSONEncode(report);if type(setclipboard)=="function"then setclipboard(raw)end;C.Status("State copied")end);C.Button(st,"Unload Hub","Unload",function()H.Destroy()end)
    C.Def({ConfigPick="None",ConfigName=""});local cf=C.Section("Session","Configs");local folder=C.Folder.."/configs";local function files()local out={"None"};if C.FS and type(listfiles)=="function"and isfolder(folder)then for _,f in ipairs(listfiles(folder))do local n=f:match("([^/\\]+)%.json$");if n then table.insert(out,n)end end end;return out end
    C.Input(cf,"Config Name","ConfigName","My config");local list=C.Drop(cf,"Config","ConfigPick",files());local function relist()list:ClearOptions();list:InsertOptions(files());list:UpdateSelection(S.ConfigPick)end
    local function save(n)assert(n:match("^[%w _%-]+$"),"Use letters and numbers for the name");C.Flush();if not isfolder(folder)then makefolder(folder)end;local copy=C.Copy(S);copy.Webhook="";copy.Session=nil;copy.Days=nil;copy.Timings=nil;writefile(folder.."/"..n..".json",C.HTTP:JSONEncode(copy));S.ConfigPick=n;relist();C.Status("Saved "..n)end
    C.Button(cf,"Create Config","ConfigNew",function()save(S.ConfigName:match("^%s*(.-)%s*$"))end);C.Button(cf,"Overwrite Config","ConfigSave",function()assert(S.ConfigPick~="None","Pick a config");save(S.ConfigPick)end);C.Button(cf,"Load Config","ConfigLoad",function()assert(S.ConfigPick~="None","Pick a config");local got=C.HTTP:JSONDecode(readfile(folder.."/"..S.ConfigPick..".json"));for k,x in pairs(got)do if type(S[k])==type(x)and k~="Webhook"and k~="Session"then S[k]=x end end;C.Save();C.Reload()end)

    C.Connect(P.Idled,function()if S.AntiAFK or C.Farm.On()then pcall(function()local u=game:GetService("VirtualUser");u:CaptureController();u:ClickButton2(Vector2.zero)end)end end)
    C.Connect(game:GetService("GuiService").ErrorMessageChanged,function(m)local t=tostring(m):lower();if t:find("banned",1,true)then F.Banned=true;S.AutoRejoin=false elseif t:find("disconnect",1,true)or t:find("connection",1,true)or t:find("kicked",1,true)then if not F.Lost then C.Alert("Disconnected","Disconnected","The game closed the connection")end;F.Lost=F.Lost or os.clock()end end)
    C.Connect(tp.TeleportInitFailed,function(p)if p==P then H.Queued=false;C.AutoExecute.Queued=false;F.NextRejoin=os.clock()+10;F.NextHop=os.clock()+5 end end)
    C.Connect(P.OnTeleport,function(state)if state==Enum.TeleportState.Failed then H.Queued=false;return end;H.QueuedAt=os.clock();if H.Queued then return end;H.Queued=true;pcall(C.Flush);C.AutoExecute:Arm()end)

    -- The AFK screen: dark, cheap to draw, and closes with a tap.
    local rgb=Color3.fromRGB;local function make(class,parent,props)local o=Instance.new(class);for k,x in pairs(props)do o[k]=x end;o.Parent=parent;return o end
    local gui=make("ScreenGui",C.GuiParent(),{Name="KromedeAFK",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=2147483646,Enabled=false});local cover=make("Frame",gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=rgb(5,5,8),BorderSizePixel=0})
    local card=make("Frame",cover,{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.46),Size=UDim2.new(0.9,0,0.74,0),BackgroundTransparency=1});make("UISizeConstraint",card,{MaxSize=Vector2.new(560,330)});local function label(text,size,col,y,h)return make("TextLabel",card,{BackgroundTransparency=1,Text=text,TextSize=size,TextColor3=col,Font=Enum.Font.GothamBold,Size=UDim2.new(1,0,h,0),Position=UDim2.fromScale(0,y),TextWrapped=true})end
    local up,doing=label("",30,rgb(255,255,255),0,0.16),label("",13,rgb(192,132,252),0.16,0.1);local cells={};for i,n in ipairs({"Level","Kills","Quests","Deaths","XP / h","Marks / h","Chests","Health"})do local col,row=(i-1)%4,(i-1)//4;local b=make("Frame",card,{Size=UDim2.new(0.25,-8,0.27,0),Position=UDim2.new(col*0.25,4,0.36+row*0.31,0),BackgroundColor3=rgb(16,12,24),BorderSizePixel=0});make("UICorner",b,{CornerRadius=UDim.new(0,8)});make("TextLabel",b,{BackgroundTransparency=1,Text=n,TextSize=11,TextColor3=rgb(140,130,160),Font=Enum.Font.GothamMedium,Size=UDim2.fromScale(1,0.45)});cells[n]=make("TextLabel",b,{BackgroundTransparency=1,Text="0",TextSize=19,TextColor3=rgb(255,255,255),Font=Enum.Font.GothamBold,Size=UDim2.fromScale(1,0.5),Position=UDim2.fromScale(0,0.42)})end
    local bar=make("Frame",card,{Size=UDim2.new(1,-8,0,6),Position=UDim2.new(0,4,0.29,0),BackgroundColor3=rgb(28,22,40),BorderSizePixel=0});local fill=make("Frame",bar,{Size=UDim2.fromScale(0,1),BackgroundColor3=rgb(147,51,234),BorderSizePixel=0});local close=make("TextButton",cover,{AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,-10),Size=UDim2.fromOffset(170,34),BackgroundColor3=rgb(28,22,40),BorderSizePixel=0,Text="Back to the game",TextSize=13,TextColor3=rgb(200,190,220),Font=Enum.Font.GothamBold});make("UICorner",close,{CornerRadius=UDim.new(0,8)})
    local function paint()local s=S.Session;local t=math.max(os.time()-s.Started,0);local x,m=C.Alerts.Rate();up.Text=("%dh %02dm %02ds"):format(t//3600,t//60%60,t%60);doing.Text=C.Activity or"Idle";for n,val in pairs({Level=C.Level(),Kills=s.Kills,Quests=s.Quests,Deaths=s.Deaths,["XP / h"]=math.floor(x),["Marks / h"]=math.floor(m),Chests=s.Chests,Health=math.floor(C.Combat.HP()).."%"})do cells[n].Text=tostring(val)end;fill.Size=UDim2.fromScale(math.clamp((tonumber(C.V("Progression","Experience"))or 0)/math.max(C.Need(),1),0,1),1)end
    function F.Screen()local dark=S.Dashboard or S.NoRender;if S.Dashboard~=gui.Enabled then gui.Enabled=S.Dashboard;if S.Dashboard then F.Shown=C.Window:GetState();C.Window:SetState(false);pcall(paint)elseif F.Shown~=nil then C.Window:SetState(F.Shown);F.Shown=nil end end;if dark~=(F.Dark==true)then F.Dark=dark;run:Set3dRenderingEnabled(not dark)end end
    C.Connect(close.Activated,function()C.Set("Dashboard",false);F.Screen()end)
    local function finish(text)C.Alert("Goal finished","Done",text);C.Status(text);if S.LeaveDone then C.Save();task.delay(4,function()if S.LeaveDone then P:Kick("Kromede: "..text)end end)end end
    function F.Tick()
        local now=os.clock();if now<(F.Next or 0)then return end;F.Next=now+1;showName()
        if S.AutoRejoin and F.Lost and not F.Banned and F.Attempts<S.RejoinTries and now>=math.max(F.Lost+S.RejoinDelay,F.NextRejoin)then F.Attempts+=1;F.NextRejoin=now+20;C.Job("Auto rejoin",function()C.AutoExecute:Arm();tp:Teleport(game.PlaceId,P)end)end
        local slot=tonumber(P:GetAttribute("ActiveSlot"));if slot and slot>0 and not C.Menu()then S.Slot=slot elseif(S.AutoRejoin or S.AutoExecute)and P:GetAttribute("ChoosingSlot")==true and now>=(F.NextSlot or 0)then F.NextSlot=now+15;C.Job("Character",function()C.Call(C.Mod("Controllers.WorldReady").Begin);local r=C.Ask("Slots",{Action="Pick",Index=S.Slot});if r.ok~=false then task.wait(0.5);C.Ask("Slots",{Action="Play"})end end)end
        if not C.D("Progression")then return end;local s=S.Session;if S.Dashboard then paint()end;C.Say("SessionInfo",("%d kills · %d quests · +%d XP\n+%d Marks · %d upgrades · %d sold"):format(s.Kills,s.Quests,s.XP,s.Marks,s.Upgrades,s.Sold))
        local why;if S.GoalOn then local have=S.GoalKind=="Level"and C.Level()or S.GoalKind=="Marks"and C.Marks()or s[S.GoalKind];if have>=S.GoalAmount then why="Goal reached";if not F.Reached then F.Reached=true;finish(S.GoalKind.." "..S.GoalAmount.." reached")end end end
        if S.StopAfter>0 and now-F.Began>S.StopAfter*3600 then why="Stopped by the timer";if not F.TimeUp then F.TimeUp=true;finish("Stopped after "..S.StopAfter.." hours")end else F.TimeUp=false end
        if S.HoursOn and S.HourFrom~=S.HourUntil then local h=tonumber(os.date("%H"));local inside=S.HourFrom<S.HourUntil and h>=S.HourFrom and h<S.HourUntil or S.HourFrom>S.HourUntil and(h>=S.HourFrom or h<S.HourUntil);if not inside then why=("Waiting until %d:00"):format(S.HourFrom)end end;C.Paused=C.Hold or why
        if not C.Farm.On()or why then F.MovedAt=now;return end
        local total=s.XP+s.Marks+s.Kills;if total~=F.Total then F.Total=total;F.MovedAt=now elseif S.RestartStuck and now-F.MovedAt>S.StuckAfter*60 then F.MovedAt=now;C.Alert("Disconnected","Restarting","No progress for "..S.StuckAfter.." minutes");C.Job("Rejoin",F.Rejoin)end
        if S.LeaveFull and #players:GetPlayers()>S.MostPlayers and now>=(F.NextQuiet or 30+F.Began)then F.NextQuiet=now+90;C.Job("Quiet server",function()F.Hop(true,S.MostPlayers-1)end)end
        if S.LeaveClose then for p,since in pairs(C.Alerts.Near)do local r=p.Character and p.Character:FindFirstChild("HumanoidRootPart");local _,_,root=C.Me();if r and root and C.Flat(r.Position,root.Position)<60 then F.Close=F.Close or{};F.Close[p]=F.Close[p]or now;if now-F.Close[p]>45 and now>=(F.NextQuiet or 0)then F.NextQuiet=now+90;C.Job("Quiet server",function()F.Hop(true,0)end)end elseif F.Close then F.Close[p]=nil end end end
    end
    table.insert(H.Cleanups,function()F.LowRun=(F.LowRun or 0)+1;run:Set3dRenderingEnabled(true);restore();if S.FpsOn or S.LowUnlock and S.LowFps then S.FpsOn=false;pcall(fps)end;gui:Destroy()end)
    if S.LowFps then lowMode()end;F.Screen();C.AutoExecute:Arm();return F
end

-- Writes down how the game is being played, by us or by the hub, so the two can be compared.
-- While we play, the hub keeps its hands off: no farming, no parrying or dodging for us, no camera drift.
-- Lines: s = us, m = a mob nearby, a = an announced attack, e = something that happened.
local function installRecorder(C)
    local S,P,B=C.S,C.P,C.Combat
    local F={Name="Recorder",Rows={},Links={},Count=0};C.Recorder=F;local input,chat=game:GetService("UserInputService"),game:GetService("TextChatService"):FindFirstChildOfClass("ChatInputBarConfiguration");C.Def({RecordWho="Me"});S.RecordPlay=false
    local sec=C.Section("Session","Recorder","Right");C.Drop(sec,"Who Plays","RecordWho",{"Me","The hub"},function()C.Set("RecordPlay",false);F.Stop()end);C.Toggle(sec,"Record Play","RecordPlay",function(on)if on then F.Start()else F.Stop()end end,"Movement, camera, controls, path and mobs");C.Label(sec,"Recorder","Not recording")
    local function add(fmt,...)table.insert(F.Rows,fmt:format(...))end
    local function word(v)return(tostring(v):gsub("[,\r\n]"," "):sub(1,60))end
    local function event(kind,...)local t={...};for i,v in ipairs(t)do t[i]=word(v)end;add("e,%.3f,%s,%s",os.clock()-F.At,kind,table.concat(t,","))end
    local function link(signal,fn)table.insert(F.Links,signal:Connect(function(...)if F.At then setthreadidentity(8);fn(...)end end))end
    local function flush()if #F.Rows==0 then return end;local text=table.concat(F.Rows,"\n").."\n";table.clear(F.Rows);local ok,err=pcall(appendfile,F.File,text);if not ok then C.H.Errors.Recorder=tostring(err)end end
    local function typing()return input:GetFocusedTextBox()~=nil or chat~=nil and chat.IsFocused end
    local function key(i)local t=i.UserInputType;if t==Enum.UserInputType.Keyboard or t.Name:find("^Gamepad")then return i.KeyCode.Name elseif t.Name:find("^MouseButton")or t==Enum.UserInputType.Touch then return t.Name end end
    local function body(c)
        F.Char=c;local human=c:FindFirstChildOfClass("Humanoid");local animator=human and human:FindFirstChildOfClass("Animator")
        if animator then link(animator.AnimationPlayed,function(t)if t.Priority.Value>=Enum.AnimationPriority.Action.Value and t.Priority~=Enum.AnimationPriority.Core then event("anim",t.Name,t.Animation and t.Animation.AnimationId or"",("%.2f"):format(t.Length))end end)end
        if human then link(human.StateChanged,function(_,new)event("state",new.Name)end)end
        link(c.AttributeChanged,function(n)local v=c:GetAttribute(n);if type(v)=="boolean"then event("is",n,v)end end)
    end
    local marks={LastDodgeAt="dodge",SwingPlayedAt="swing",LastMobHitAt="landed",LastHurtAt="hurt"}
    local function id(m)if not F.Ids[m]then F.Next+=1;F.Ids[m]=F.Next end;return F.Ids[m]end
    local function sample(t,mobs)
        local c=P.Character;local human,root=c and c:FindFirstChildOfClass("Humanoid"),c and c:FindFirstChild("HumanoidRootPart");if not human or not root then return end;if c~=F.Char then body(c);event("body")end
        local cam=workspace.CurrentCamera;local look,face,at,v,go=cam.CFrame.LookVector,root.CFrame.LookVector,root.Position,root.AssemblyLinearVelocity,human.MoveDirection;local flags=""
        for _,x in ipairs({{"R",c:GetAttribute("Sprinting")},{"G",human.FloorMaterial~=Enum.Material.Air},{"L",input.MouseBehavior==Enum.MouseBehavior.LockCenter},{"W",c:GetAttribute("InWater")},{"M",c:GetAttribute("Mounted")},{"E",c:GetAttribute("WeaponEquipped")},{"H",root.Anchored},{"T",typing()}})do if x[2]==true then flags..=x[1]end end
        add("s,%.3f,%.2f,%.2f,%.2f,%.1f,%.1f,%.1f,%.2f,%.2f,%.1f,%.2f,%.2f,%.1f,%.1f,%.1f,%s",t,at.X,at.Y,at.Z,v.X,v.Y,v.Z,go.X,go.Z,math.deg(math.atan2(face.X,face.Z)),math.deg(math.atan2(look.X,look.Z)),math.deg(math.asin(math.clamp(look.Y,-1,1))),(cam.CFrame.Position-cam.Focus.Position).Magnitude,human.Health/math.max(human.MaxHealth,1)*100,(c:GetAttribute("Stamina")or 100)/(c:GetAttribute("MaxStamina")or 100)*100,flags);F.Count+=1
        for _,e in ipairs(B.Incoming)do if not F.Seen[e]then F.Seen[e]=true;local b=e.Body;local mid=typeof(b.Position)=="Vector3"and b.Position or typeof(b.Frame)=="CFrame"and b.Frame.Position or e.Root and e.Root.Position or at;if(mid-at).Magnitude<120 then add("a,%.3f,%d,%s,%.2f,%.1f,%.1f,%.1f,%.1f,%.1f,%.1f,%s",t,id(e.Model),word(e.Key),e.At-C.Now(),mid.X,mid.Y,mid.Z,tonumber(b.Radius)or 0,tonumber(b.BoxWidth)or 0,tonumber(b.BoxLength)or 0,e.Dodge and"dodge"or"parry")end end end
        if not mobs then return end;local near={};for _,m in ipairs(B.Mobs:GetChildren())do local r,h=B.Root(m),m:FindFirstChildOfClass("Humanoid");local d=r and h and(r.Position-at).Magnitude;if d and d<90 then table.insert(near,{d,m,r,h})end end;table.sort(near,function(a,b)return a[1]<b[1]end)
        for i=1,math.min(#near,8)do local _,m,r,h=table.unpack(near[i]);local p=r.Position;add("m,%.3f,%d,%s,%.1f,%.1f,%.1f,%.1f,%d",t,id(m),word(B.Type(m)),p.X,p.Y,p.Z,h.Health/math.max(h.MaxHealth,1)*100,m:GetAttribute("ChasingPlayer")==P.Name and 1 or 0)end
        if not C.Mine and C.Activity~=F.Did then F.Did=C.Activity;event("doing",F.Did or"Idle")end
    end
    function F.Start()
        if F.At then return end;if not C.FS or type(appendfile)~="function"then C.Set("RecordPlay",false);C.Status("Your executor can't save files");return end
        local mine=S.RecordWho=="Me";C.Flush();local dir=C.Folder.."/recordings";if not isfolder(dir)then makefolder(dir)end;F.File=("%s/%s-%s.csv"):format(dir,mine and"me"or"hub",os.date("%m%d-%H%M%S"))
        writefile(F.File,("#kromede-recording,1,who=%s,place=%d,level=%d,weapon=%s,dodge=%s,sprint=%s,draw=%s,lock=%s\n#s,t,x,y,z,vx,vy,vz,moveX,moveZ,faceYaw,camYaw,camPitch,zoom,health,stamina,flags\n#m,t,id,kind,x,y,z,health,chasingMe\n#a,t,id,kind,landsIn,x,y,z,radius,width,length,answer\n#e,t,kind,...\n"):format(mine and"me"or"hub",game.PlaceId,C.Level(),word(C.V("Equipment","Weapon")),word(P:GetAttribute("DodgeKey")),word(P:GetAttribute("SprintKey")),word(P:GetAttribute("DrawKey")),word(P:GetAttribute("ShiftLockKey"))))
        F.Rows={};F.Count=0;F.Ids=setmetatable({},{__mode="k"});F.Seen=setmetatable({},{__mode="k"});F.Next=0;F.Char=nil;F.Did=nil;F.Down={};F.At=os.clock();C.Mine=mine;if mine then C.Halt();C.Travel.Active=nil;B.Target=nil;B.Rising=nil end
        link(input.InputBegan,function(i)local k=key(i);if k and not typing()then F.Down[k]=true;event("down",k)end end);link(input.InputEnded,function(i)local k=key(i);if k and F.Down[k]then F.Down[k]=nil;event("up",k)end end)
        for n,kind in pairs(marks)do link(P:GetAttributeChangedSignal(n),function()event(kind)end)end
        local due,turn,saved=0,0,0;link(game:GetService("RunService").Heartbeat,function()
            local t=os.clock()-F.At;if t<due then return end;due=math.max(due+0.05,t);turn+=1;local ok,err=pcall(sample,t,turn%2==1);if not ok then C.H.Errors.Recorder=tostring(err)end
            if t-saved>3 then saved=t;flush();C.Say("Recorder",("Recording %s · %d:%02d"):format(S.RecordWho=="Me"and"you"or"the hub",t//60,t%60))end
            if t>1800 then C.Set("RecordPlay",false);F.Stop()end
        end)
    end
    function F.Stop()
        if not F.At then return end;local t=os.clock()-F.At;event("end");F.At=nil;C.Mine=nil;for _,l in ipairs(F.Links)do l:Disconnect()end;table.clear(F.Links);flush();F.Last=F.File;C.Say("Recorder",("Saved %d:%02d · %s"):format(t//60,t%60,F.File:match("[^/]+$")))
    end
    table.insert(C.H.Cleanups,F.Stop);return F
end

local startHub
function startHub()
    assert(game.GameId==UNIVERSE,"This hub is for Ascendia Online")
    for _,key in ipairs({"KromedeActive","KeroHubActive"})do local old=shared[key];if type(old)=="table"and old.Destroy then pcall(old.Destroy)end end
    local P=game:GetService("Players").LocalPlayer;local HTTP=game:GetService("HttpService")
    local H={Alive=true,Ready=false,Links={},Cleanups={},UI={},Errors={},Jobs={},Status="Loading"}
    local C={H=H,P=P,RS=game:GetService("ReplicatedStorage"),HTTP=HTTP,UI=H.UI,Modules={},Sync=false};shared.KromedeActive=H;shared.KeroHubActive=H;H.Context=C
    function C.Copy(v)if type(v)~="table"then return v end;local out={};for k,x in pairs(v)do out[k]=C.Copy(x)end;return out end
    function C.NewSession()return{Started=os.time(),Kills=0,Quests=0,Chests=0,Deaths=0,Levels=0,XP=0,Marks=0,Skills=0,Crafted=0,Upgrades=0,Sold=0,Rares=0}end
    C.Folder="Kromede/Ascendia/"..P.UserId;C.File=C.Folder.."/config.json";C.FS=type(readfile)=="function"and type(writefile)=="function"and type(isfile)=="function";local S={}
    if C.FS and isfile(C.File)then local ok,saved=pcall(function()return HTTP:JSONDecode(readfile(C.File))end);if ok and type(saved)=="table"and saved.Version==1 and saved.Universe==UNIVERSE then S=saved end end;C.S=S;H.State=S
    -- Fills in whatever the saved settings don't have yet.
    function C.Def(t)for k,v in pairs(t)do if type(S[k])~=type(v)then S[k]=C.Copy(v)end end end
    C.Def({Version=1,Universe=UNIVERSE,Session=C.NewSession(),Webhook="",HitTimes={},OwnDps={},KeepMarks=0,TriedCodes={},BeaconSpots={},
        AutoParry=false,AutoDodge=false,AutoDefend=false,HealFirst=true,UseSkills=false,KeepStamina=35,UseForms=false,Circle=false,UseBow=false,UseStaff=false,Kite=false,KiteGap=35,BowRange=120,ArrowsBelow=50,AllowRanged=false,BuyArrows=false,AutoLearn=false,RunHeal=false,RunAt=40,RestUntil=70,AutoRespawn=false,UseRevive=false,
        Beacon="",UnlockBeacons=false,UseBeacons=true,FloorPick="",GoUp=false,Place="Quest board",SkipTalks=false,UseMount=false,DashRun=true,FlyHigh=true,JumpClimb=true,
        AutoEquip=false,AutoUpgrade=false,UpgradeTo=5,AutoCraft=false,WorkTowards=false,CraftItem="None",AutoSell=false,AutoDismantle=false,SellRarities={Common=true,Uncommon=true},SellAt=5,AutoCodes=false,AutoShrine=false,
        QuestBelow=8,PlayForMe=false,FirstWeapon="Rapier",Preset="Level up fast",AutoFarm=false,Mobs={},LevelsAbove=2,LeaveOthers=false,AttackNear=false,FarmMaterial=false,Material="None",AutoBoss=false,Bosses={},BossAbove=3,RootHalls=false,HallsFrom=31,AutoQuest=false,QuestChests=false,ChestTiers={F=true,C=true,B=true,A=true,S=true},ChestRange=400,QuestOrder="Best XP",QuestBoard="Best for my level",QuestTiers={F=true,C=true,B=true,A=true,S=true},PickQuests={},QuestsAtOnce=3,QuestLevels=2,MostKills=40,FarthestMobs=6000,OnlyMobs={},NeverMobs={},QuestRefill=false,FarmBetween=false,BossQuests=false,DropQuests=false})
    for k,v in pairs(C.NewSession())do if type(S.Session[k])~=type(v)then S.Session[k]=v end end
    -- What "Play the Game for Me" switches on by itself.
    local auto={};for _,k in ipairs({"AutoFarm","AutoQuest","QuestChests","FarmBetween","AutoBoss","AttackNear","UseSkills","AutoLearn","AutoParry","AutoDodge","RunHeal","AutoRespawn","AutoEquip","AutoCraft","AutoCodes","SkipTalks","GoUp","UnlockBeacons","BuyArrows"})do auto[k]=true end
    function C.On(k)if C.Mine and(k=="AutoParry"or k=="AutoDodge")then return false end;return S[k]==true or S.PlayForMe==true and auto[k]==true end
    function C.Flush()if not C.FS then return end;local acc="";for part in C.Folder:gmatch("[^/]+")do acc=acc==""and part or acc.."/"..part;if not isfolder(acc)then makefolder(acc)end end;writefile(C.File,HTTP:JSONEncode(S))end
    function C.Save()C.Dirty=true end
    function C.Status(v)setthreadidentity(8);H.Status=tostring(v);if C.UI.Status then C.UI.Status:UpdateName(H.Status)end end
    function C.Say(key,v)setthreadidentity(8);local ui=C.UI[key];if ui.Said~=v then ui.Said=v;ui:UpdateName(v)end end
    function C.Error(key,err)H.Errors[key]=tostring(err):sub(1,1000);C.Status(key..": "..(tostring(err):match("^[^\n]+")or"unknown error"):gsub("^[%w_%[%]\" ]+:%d+: ",""))end
    function C.Connect(signal,fn)local link=signal:Connect(function(...)if H.Alive then setthreadidentity(8);fn(...)end end);table.insert(H.Links,link);return link end
    function C.Once(signal,fn)return signal:Once(function(...)if H.Alive then setthreadidentity(8);fn(...)end end)end
    -- Humanization: jittered timing, micro-breaks, miss chance. Makes every loop interval and reaction window slightly different each cycle.
    local HM={BreakAt=os.clock()+math.random(45,160),BreakEnd=0,Pauses=0,IdleAt=0,IdleEnd=0}; C.HM=HM
    function C.Jitter(base,range)return base+math.random()*range end
    function C.OnBreak()if os.clock()<HM.BreakEnd then return true end;if os.clock()>=HM.BreakAt then HM.BreakEnd=os.clock()+C.Jitter(2,8);HM.BreakAt=os.clock()+math.random(50,180);HM.Pauses+=1;return true end;return false end
    function C.MissChance(pct)return math.random(100)<=pct end
    function C.Leaving()return H.Queued==true and os.clock()-H.QueuedAt<45 end
    function C.Job(key,fn)if H.Jobs[key]or not H.Alive or C.Leaving()then return end;H.Jobs[key]=true;task.spawn(function()setthreadidentity(8);local ok,err=xpcall(fn,debug.traceback);setthreadidentity(8);H.Jobs[key]=nil;if not ok and H.Alive then C.Error(key,err)end end)end
    function C.Require(m)assert(m and m:IsA("ModuleScript"),"Game module unavailable");setthreadidentity(2);local ok,v=pcall(require,m);setthreadidentity(8);assert(ok,v);return v end
    function C.Alert()end
    function C.ValidWebhook(url)local host=type(url)=="string"and url:match("^https://([%w%.]+)/api/webhooks/%d+/[%w_%-]+$");return host~=nil and table.find({"discord.com","ptb.discord.com","canary.discord.com","discordapp.com"},host)~=nil end
    function C.SendWebhook(title,fields)
        assert(C.ValidWebhook(S.Webhook),"Enter a valid Discord webhook URL");local send=request or http_request;assert(type(send)=="function","Executor has no request API");if S.ShowName then table.insert(fields,1,{name="Player",value=P.DisplayName})end
        local r=send({Url=S.Webhook,Method="POST",Headers={["Content-Type"]="application/json"},Body=HTTP:JSONEncode({username="Kromede",content=S.PingMe and S.PingId:match("^%d+$")and"<@"..S.PingId..">"or nil,embeds={{title=title,color=0x9333EA,fields=fields,footer={text="Kromede Hub · Ascendia"},timestamp=os.date("!%Y-%m-%dT%H:%M:%SZ")}}})});assert(r and(tonumber(r.StatusCode)or 999)<300,"Webhook request failed")
    end
    local window=loadstring(game:HttpGet(LIBRARY_URL))()():Window({Title="Kromede",Subtitle="Ascendia Online",Keybind=Enum.KeyCode.RightShift});C.Window=window;H.Window=window;C.Tabs={}
    local group=window:TabGroup();for _,n in ipairs({"Farm","Combat","Gear","Travel","World ESP","Players","Chams","Hit Effects","World","Alerts","Overnight","Session"})do C.Tabs[n]=group:Tab({Name=n})end
    function C.GuiParent()local ok,g=pcall(function()return gethui()end);return ok and g or game:GetService("CoreGui")end
    function C.Rgb(t)return Color3.fromRGB(t[1],t[2],t[3])end;function C.Col(key)return C.Rgb(S[key])end
    function C.Section(tab,title,side,fold)return C.Tabs[tab]:Section({Name=title,Side=side or"Left",Collapsible=fold})end
    function C.Label(sec,key,text)C.UI[key]=sec:Label({Text=text});return C.UI[key]end
    function C.Set(key,v)if S[key]==v then return end;S[key]=v;C.Save();C.Sync=true;if C.UI[key]then C.UI[key]:UpdateState(v)end;C.Sync=false end
    local function live()return not C.Sync and H.Ready end
    function C.Button(sec,text,key,fn)C.UI[key]=sec:Button({Name=text,Callback=function()if H.Ready then C.Job(text,fn)end end});return C.UI[key]end
    function C.Toggle(sec,text,key,fn,note)C.UI[key]=sec:Toggle({Name=text,Description=note,Default=S[key]==true,Callback=function(v)if not live()then return end;S[key]=v;C.Save();if fn then fn(v)end end});return C.UI[key]end
    function C.Input(sec,text,key,hint,fn,number)C.UI[key]=sec:Input({Name=text,Default=tostring(S[key]or""),Placeholder=hint or"",Callback=function(v)if not live()then return end;if number then v=tonumber((tostring(v):gsub("[^%d%.]","")))or 0 else v=tostring(v):sub(1,1000)end;S[key]=v;C.Save();if fn then fn(v)end end});return C.UI[key]end
    function C.Number(sec,text,key,min,max,suffix,fn,digits)C.UI[key]=sec:Slider({Name=text,Suffix=suffix,Minimum=min,Maximum=max,Default=math.clamp(tonumber(S[key])or min,min,max),Precision=digits or 0,Callback=function(v)if not live()then return end;S[key]=math.clamp(v,min,max);C.Save();if fn then fn(S[key])end end});return C.UI[key]end
    function C.Color(sec,text,key)C.UI[key]=sec:Colorpicker({Name=text,Default=C.Col(key),Callback=function(c)if not live()then return end;S[key]={math.floor(c.R*255+0.5),math.floor(c.G*255+0.5),math.floor(c.B*255+0.5)};C.Save()end});return C.UI[key]end
    function C.Bind(sec,text,key,fn)local ok,code=pcall(function()return Enum.KeyCode[S[key]]end);C.UI[key]=sec:Keybind({Name=text,Default=S[key]~=""and ok and code or nil,Callback=function()if H.Ready then fn()end end,onBinded=function(k)S[key]=k and k.Name or"";C.Save()end});return C.UI[key]end
    function C.Drop(sec,text,key,options,fn)
        if not table.find(options,S[key])then S[key]=options[1]or""end;local control;control=sec:Dropdown({Name=text,Search=#options>8,Options=options,Default=table.find(options,S[key])or 1,Callback=function(v)if not live()or type(v)~="string"or v==S[key]then return end;S[key]=v;C.Save();if fn then fn(v)end end});C.UI[key]=control;return control
    end
    -- What is ticked among this floor's own choices. Ticks from another floor stay saved, but only count over there.
    function C.Here(key)local out={};for _,o in ipairs(C.UI[key].Settings.Options)do if S[key][o]then out[o]=true end end;return out end
    function C.Multi(sec,text,key,options,required,fn)
        local on={};for _,v in ipairs(options)do if S[key][v]then table.insert(on,v)end end;C.UI[key]=sec:Dropdown({Name=text,Options=options,Multi=true,Required=required,Default=on,Callback=function(v)if not live()then return end;local out={};for k,x in pairs(S[key])do if not table.find(options,k)then out[k]=x end end;for _,o in ipairs(options)do if v[o]==true then out[o]=true end end;S[key]=out;C.Save();if fn then fn(out)end end});return C.UI[key]
    end
    function H.Destroy()
        if not H.Alive then return end;pcall(C.Flush);H.Alive=false;for _,fn in ipairs(H.Cleanups)do setthreadidentity(8);pcall(fn)end;for _,l in ipairs(H.Links)do pcall(function()l:Disconnect()end)end;pcall(function()window:Unload()end);if shared.KromedeActive==H then shared.KromedeActive=nil;shared.KeroHubActive=nil end
    end
    -- Loading a config starts the hub again with the new settings.
    function C.Reload()C.Flush();H.Destroy();task.defer(startHub)end
    H.Flush=C.Flush;window.onUnloaded(H.Destroy);C.AutoExecute=createAutoExecute(C)
    for _,install in ipairs({installGame,installCombat,installTravel,installGear,installFarm,installVisuals,installEffects,installWorld,installAlerts,installOvernight,installRecorder})do setthreadidentity(8);table.insert(C.Modules,install(C))end
    -- Anti-detection: kill focus signals + spoof SessionAuditReport FPS so tabbing out is invisible.
    task.defer(function()task.wait(2);if not H.Alive then return end
        local UIS=game:GetService("UserInputService")
        for _,name in ipairs({"WindowFocusReleased","WindowFocused"})do local sig=UIS[name];if sig then for _,conn in ipairs(getconnections(sig))do pcall(conn.Disable,conn)end end end
        local sar=C.RS:FindFirstChild("SessionAuditReport");if sar and type(hookfunction)=="function"then
            local oldFire;oldFire=hookfunction(sar.FireServer,function(self,...)
                if self==sar then local args={...};local t=type(args[1])=="table"and args[1];if t and t.Kind=="Perf"then t.Fps=math.random(28,42);t.MinFps=math.random(22,28)end;return oldFire(self,table.unpack(args))end
                return oldFire(self,...)
            end)
        end
    end)
    C.Label(C.Section("Farm","Status","Right"),"Status","Loading");H.Ready=true;C.Status("Ready");C.Save();C.Tabs.Farm:Select()
    task.spawn(function()while H.Alive do if C.OnBreak()then if not next(H.Jobs)then C.Doing("Taking a short break")end;C.Halt();task.wait(0.5)elseif not C.Leaving()then for _,m in ipairs(C.Modules)do setthreadidentity(8);if m.Tick and(C.D("Progression")or m.Name=="Overnight")then local ok,err=xpcall(m.Tick,debug.traceback);if not ok and H.Alive then C.Error(m.Name,err)end end end;if C.Dirty and os.clock()>=(C.NextSave or 0)then C.Dirty=false;C.NextSave=os.clock()+2;local ok,err=pcall(C.Flush);if not ok then H.Errors.Storage=tostring(err)end end end;task.wait(C.Jitter(0.1,0.12))end end)
    return H
end

local ok,err=xpcall(startHub,debug.traceback)
if not ok then if shared.KromedeActive and shared.KromedeActive.Destroy then pcall(shared.KromedeActive.Destroy)end;error(err,0)end
