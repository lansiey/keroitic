-- KromedeUI | Kromede's own interface library. Separate from KeroMacLib, but answers to the same commands.
-- local library=loadstring(readfile("KromedeUI.luau"))()()
-- local window=library:Window({Title="Kromede",Subtitle="Game Name",Keybind=Enum.KeyCode.RightShift})
local function createKromedeUI()
local service=function(name)local s=game:GetService(name);return cloneref and cloneref(s)or s end
local Players,UIS,TweenService,RunService,HTTP=service("Players"),service("UserInputService"),service("TweenService"),service("RunService"),service("HttpService")
local P=Players.LocalPlayer
local Lib={Options={},Folder="Kromede",Version="1.0"}
local FONT="rbxassetid://12187365364"
local function hex(v)return Color3.fromHex(v)end
local T={Base=hex"0a0a0c",Card=hex"101013",Field=hex"16161a",Raised=hex"19191d",Line=hex"1f1f26",Track=hex"26262e",EdgeTop=hex"34343d",EdgeBottom=hex"121216",Text=hex"e8e8ec",Dim=hex"8c8c96",Knob=hex"6b6b77",Accent=hex"a855f7"}
local DEFAULT_ACCENT=T.Accent
local ICONS={home=10723407389,lobby=10723407389,swords=10734975692,combat=10734975692,match=10734923549,play=10734923549,base=10734951847,shield=10734951847,webhook=10734943902,send=10734943902,session=10709805144,clock=10709805144,macro=10734933966,macros=10734933966,["repeat"]=10734933966,inventory=10734909540,package=10734909540,marketplace=10734952479,shop=10734952479,settings=10734950309,["ui settings"]=10734950309,misc=10734950020,farm=10723396000,gem=10723396000,gift=10723396402,rewards=10723396402,visuals=10723346959,eye=10723346959,player=10747373176,user=10747373176,users=10747373426,world=10723404337,globe=10723404337,map=10734886202,teleport=10734886202,bell=10709775704,alerts=10709775704,moon=10734897102,afk=10734897102,layers=10723424505,list=10723433811,status=10709752035,activity=10709752035,target=10734977012,crosshair=10709818534,trophy=10747363809,palette=10734910430,appearance=10734910430,keyboard=10723416765,monitor=10734896881,wrench=10747383470,star=10734966248,save=10734941499,link=10723426722,info=10723415903,bot=10709782230,box=10709782497,search=10734943674,close=10747384394,minus=10734896206,down=10709790948,right=10709791437,check=10709790644,lock=10723434711}
local LOGO="rbxassetid://110505314175305"

-- Hub code often runs with a lower thread identity; every entry point here switches to the UI one and back.
local getid,setid=getthreadidentity or getidentity,setthreadidentity or setidentity
local function ui(fn)return function(...)
    local old=getid and getid();local swap=setid and old~=8;if swap then pcall(setid,8)end
    local r=table.pack(pcall(fn,...));if swap and old then pcall(setid,old)end
    if not r[1]then error(r[2],0)end;return table.unpack(r,2,r.n)
end end
local function expose(o)for k,v in pairs(o)do if type(v)=="function"then o[k]=ui(v)end end;return o end
local function call(fn,...)if type(fn)=="function"then task.spawn(ui(fn),...)end end

local function icon(value,fallback)
    if type(value)=="number"then return "rbxassetid://"..value end
    if type(value)=="string"and value~=""then if value:find("://",1,true)then return value end;local id=ICONS[value:lower()];if id then return "rbxassetid://"..id end end
    return fallback and "rbxassetid://"..ICONS[fallback]or nil
end
local function new(class,props,kids)
    local o=Instance.new(class)
    if o:IsA("GuiObject")then o.BorderSizePixel=0;if not props.BackgroundColor3 then o.BackgroundTransparency=1 end end
    if o:IsA("GuiButton")then o.AutoButtonColor=false end
    if class=="TextButton"or class=="TextBox"or class=="TextLabel"then o.Text="";o.TextSize=14;o.TextColor3=T.Text;o.FontFace=Font.new(FONT,Enum.FontWeight.Medium)end
    local parent=props.Parent;props.Parent=nil
    for k,v in pairs(props)do if k=="Weight"then o.FontFace=Font.new(FONT,v)else o[k]=v end end
    for _,k in ipairs(kids or{})do k.Parent=o end
    o.Parent=parent;return o
end
local LEFT,BOLD=Enum.TextXAlignment.Left,Enum.FontWeight.SemiBold
local function corner(r)return new("UICorner",{CornerRadius=UDim.new(0,r)})end
local function line(color,trans)return new("UIStroke",{Color=color or T.Line,Transparency=trans or 0,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})end
local function edge()return new("UIStroke",{Color=Color3.new(1,1,1),ApplyStrokeMode=Enum.ApplyStrokeMode.Border},{new("UIGradient",{Rotation=90,Color=ColorSequence.new(T.EdgeTop,T.EdgeBottom)})})end
local function pad(t,r,b,l)return new("UIPadding",{PaddingTop=UDim.new(0,t),PaddingRight=UDim.new(0,r),PaddingBottom=UDim.new(0,b),PaddingLeft=UDim.new(0,l)})end
local function list(gap,dir,props)local o=new("UIListLayout",{Padding=UDim.new(0,gap),FillDirection=dir or Enum.FillDirection.Vertical,SortOrder=Enum.SortOrder.LayoutOrder});for k,v in pairs(props or{})do o[k]=v end;return o end
local H,CENTER,AUTO_Y,AUTO_X=Enum.FillDirection.Horizontal,Enum.VerticalAlignment.Center,Enum.AutomaticSize.Y,Enum.AutomaticSize.X
local function tween(o,time,props)if o.Parent then TweenService:Create(o,TweenInfo.new(time,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),props):Play()end end
local function pressed(input)return input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch end

local function mount()
    local parents={function()return gethui and gethui()end,function()return service("CoreGui")end,function()return P:WaitForChild("PlayerGui",5)end}
    local gui=new("ScreenGui",{Name="KromedeUI",IgnoreGuiInset=true,ResetOnSpawn=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,DisplayOrder=2147483646})
    for _,get in ipairs(parents)do
        local ok,parent=pcall(get)
        if ok and parent then
            local old=parent:FindFirstChild("KromedeUI");if old and old~=gui then pcall(old.Destroy,old)end
            if pcall(function()gui.Parent=parent end)and gui:IsDescendantOf(game)then return gui end
        end
    end
    error("KromedeUI could not find a place for its window",0)
end

function Lib:Window(Settings)
    Settings=Settings or{}
    local W={Settings=Settings};local gui=mount()
    local links,accents,tabs,index={}, {}, {}, {}
    local alive,shown,scale,manual,current,menuKey=true,true,1,nil,nil,Settings.Keybind or Enum.KeyCode.RightShift
    local want=Settings.Size and Vector2.new(Settings.Size.X.Offset,Settings.Size.Y.Offset)or Vector2.new(780,500)
    if want.X<420 or want.Y<300 then want=Vector2.new(780,500)end
    if typeof(Settings.Accent)=="Color3"then T.Accent=Settings.Accent end
    local size,onUnload,capturing=want,nil,nil
    local function on(signal,fn)local c=signal:Connect(ui(fn));table.insert(links,c);return c end
    local function click(button,fn)button.Activated:Connect(ui(fn))end
    local function accent(fn)table.insert(accents,fn);fn(T.Accent)end
    local function tint(o,prop)accent(function(c)o[prop]=c end);return o end

    -- One shared drag tracker: sliders, colour pads, window moving and resizing all go through it.
    local dragging
    local function drag(handle,start,move,done)
        handle.InputBegan:Connect(ui(function(input)
            if not pressed(input)or dragging then return end
            local origin=input.Position;dragging={input=input,move=function(p)move(p,p-origin)end,done=done};if start then start(input.Position)end
        end))
    end
    on(UIS.InputChanged,function(input)
        if dragging and(input==dragging.input or(input.UserInputType==Enum.UserInputType.MouseMovement and dragging.input.UserInputType==Enum.UserInputType.MouseButton1))then dragging.move(input.Position)end
    end)
    on(UIS.InputEnded,function(input)
        if dragging and(input==dragging.input or(input.UserInputType==Enum.UserInputType.MouseButton1 and dragging.input.UserInputType==Enum.UserInputType.MouseButton1))then local d=dragging;dragging=nil;if d.done then d.done()end end
    end)

    -- Frame
    local zoom=new("UIScale",{})
    local root=new("Frame",{Name="Window",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Active=true,Parent=gui},{zoom})
    new("ImageLabel",{Image="rbxassetid://8992230677",ImageColor3=Color3.new(),ImageTransparency=0.6,ScaleType=Enum.ScaleType.Slice,SliceCenter=Rect.new(99,99,99,99),Position=UDim2.fromOffset(-60,-58),Size=UDim2.new(1,120,1,116),ZIndex=0,Parent=root})
    new("Frame",{BackgroundColor3=T.Base,Size=UDim2.fromScale(1,1),Parent=root},{corner(14),line(T.Track)})
    local function rule(props)props.BackgroundColor3=T.Line;return new("Frame",props)end

    -- Top bar
    local top=new("Frame",{Name="TopBar",Size=UDim2.new(1,0,0,50),Active=true,Parent=root});rule({Position=UDim2.new(0,0,1,-1),Size=UDim2.new(1,0,0,1),Parent=top})
    local brand=new("Frame",{Position=UDim2.fromOffset(16,0),Size=UDim2.new(0.45,-16,1,-1),ClipsDescendants=true,Parent=top},{list(9,H,{VerticalAlignment=CENTER})})
    new("ImageLabel",{Image=icon(Settings.Logo)or LOGO,Size=UDim2.fromOffset(28,28),LayoutOrder=1,Parent=brand},{corner(8)})
    local title=new("TextLabel",{Text=tostring(Settings.Title or "Kromede"),TextSize=18,Weight=BOLD,AutomaticSize=AUTO_X,Size=UDim2.fromScale(0,1),LayoutOrder=2,Parent=brand})
    tint(new("TextLabel",{Text=tostring(Settings.Subtitle or "Hub"),TextSize=18,Weight=BOLD,AutomaticSize=AUTO_X,Size=UDim2.fromScale(0,1),LayoutOrder=3,Parent=brand}),"TextColor3")
    local function topButton(name,offset,fn)
        local b=new("TextButton",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,offset,0.5,0),Size=UDim2.fromOffset(34,34),BackgroundColor3=T.Raised,BackgroundTransparency=1,Parent=top},{corner(8)})
        local i=new("ImageLabel",{Image=icon(name),ImageColor3=T.Dim,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(16,16),Parent=b})
        b.MouseEnter:Connect(ui(function()tween(b,0.2,{BackgroundTransparency=0});tween(i,0.2,{ImageColor3=T.Text})end));b.MouseLeave:Connect(ui(function()tween(b,0.2,{BackgroundTransparency=1});tween(i,0.2,{ImageColor3=T.Dim})end))
        click(b,fn)
    end
    local finder=new("Frame",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-92,0.5,0),Size=UDim2.fromOffset(280,32),BackgroundColor3=T.Card,Parent=top},{corner(9),line()})
    new("ImageLabel",{Image=icon"search",ImageColor3=T.Dim,Position=UDim2.fromOffset(11,9),Size=UDim2.fromOffset(14,14),Parent=finder})
    local query=new("TextBox",{PlaceholderText="Search settings",PlaceholderColor3=T.Dim,TextSize=13,TextXAlignment=LEFT,ClearTextOnFocus=false,ClipsDescendants=true,Position=UDim2.fromOffset(33,0),Size=UDim2.new(1,-83,1,0),Parent=finder})
    local shortcut=new("TextLabel",{Text="Ctrl K",TextSize=11,TextColor3=T.Dim,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-10,0,0),Size=UDim2.new(0,40,1,0),TextXAlignment=Enum.TextXAlignment.Right,Visible=not UIS.TouchEnabled or UIS.KeyboardEnabled,Parent=finder})

    -- Sidebar, section strip, pages, footer
    local side=new("Frame",{Position=UDim2.fromOffset(0,50),Size=UDim2.new(0,160,1,-80),Parent=root});rule({Position=UDim2.new(1,-1,0,0),Size=UDim2.new(0,1,1,0),Parent=side})
    local avatar=new("ImageLabel",{BackgroundColor3=T.Raised,Position=UDim2.fromOffset(14,13),Size=UDim2.fromOffset(34,34),Parent=side},{new("UICorner",{CornerRadius=UDim.new(1,0)}),line()})
    local who=new("TextLabel",{TextSize=14,Weight=BOLD,TextXAlignment=LEFT,TextTruncate=Enum.TextTruncate.AtEnd,Position=UDim2.fromOffset(58,13),Size=UDim2.new(1,-66,0,34),Parent=side})
    local rail=new("ScrollingFrame",{Position=UDim2.fromOffset(0,58),Size=UDim2.new(1,-1,1,-62),CanvasSize=UDim2.new(),ScrollBarThickness=0,ScrollBarImageTransparency=1,ScrollingDirection=Enum.ScrollingDirection.Y,Parent=side},{pad(4,8,4,8),list(4)})
    local strip=new("ScrollingFrame",{Position=UDim2.fromOffset(160,50),Size=UDim2.new(1,-160,0,46),CanvasSize=UDim2.new(),ScrollBarThickness=0,ScrollBarImageTransparency=1,ScrollingDirection=Enum.ScrollingDirection.X,Parent=root})
    rule({Position=UDim2.fromOffset(160,96),Size=UDim2.new(1,-160,0,1),Parent=root})
    local pages=new("Frame",{Position=UDim2.fromOffset(160,97),Size=UDim2.new(1,-160,1,-127),ClipsDescendants=true,Parent=root})
    local foot=new("Frame",{AnchorPoint=Vector2.new(0,1),Position=UDim2.fromScale(0,1),Size=UDim2.new(1,0,0,30),Parent=root});rule({Size=UDim2.new(1,0,0,1),Parent=foot})
    local function footText(text,align,props)local o=new("TextLabel",{Text=text,TextSize=12,TextColor3=T.Dim,TextXAlignment=align,Position=UDim2.fromOffset(16,0),Size=UDim2.new(1,-32,1,0),Parent=foot});for k,v in pairs(props or{})do o[k]=v end;return o end
    local stats=footText("",LEFT);footText(tostring(Settings.Footer or Settings.Title or "Kromede"),Enum.TextXAlignment.Center)
    local tier=footText(tostring(Settings.Tier or ""),Enum.TextXAlignment.Right,{Size=UDim2.new(1,-44,1,0)})

    -- Shared pop-up layer for dropdowns and colour pickers
    local layer=new("TextButton",{Size=UDim2.fromScale(1,1),Visible=false,ZIndex=50,Parent=gui});local popZoom=new("UIScale",{});local closePop
    local pop=new("Frame",{BackgroundColor3=T.Card,Active=true,Parent=layer},{corner(10),line(T.EdgeTop),popZoom})
    local function shutPop()if not layer.Visible then return end;layer.Visible=false;for _,c in ipairs(pop:GetChildren())do if c:IsA("GuiObject")then c:Destroy()end end;local fn=closePop;closePop=nil;if fn then fn()end end
    local function openPop(anchor,w,h,build,closed)
        shutPop();layer.Visible=true;closePop=closed;popZoom.Scale=scale;pop.Size=UDim2.fromOffset(w,h);build(pop)
        local at,room=anchor.AbsolutePosition-layer.AbsolutePosition,layer.AbsoluteSize;local pw,ph=w*scale,h*scale
        local x=math.clamp(at.X+anchor.AbsoluteSize.X-pw,8,math.max(8,room.X-pw-8));local y=at.Y+anchor.AbsoluteSize.Y+6
        if y+ph>room.Y-8 then y=at.Y-ph-6 end;pop.Position=UDim2.fromOffset(x,math.clamp(y,8,math.max(8,room.Y-ph-8)))
    end
    click(layer,shutPop)

    -- Size: shrink the window's own layout on small screens first, and only then the text.
    local function relayout()for _,t in ipairs(tabs)do t.Fit()end end
    local function fit()
        local view=gui.AbsoluteSize;if view.X<50 then return end
        local ratio=math.min((view.X-24)/want.X,(view.Y-24)/want.Y);scale=manual or math.clamp(ratio,0.85,1)
        size=manual and want or Vector2.new(math.min(want.X,math.floor((view.X-24)/scale)),math.min(want.Y,math.floor((view.Y-24)/scale)))
        zoom.Scale=scale;root.Size=UDim2.fromOffset(size.X,size.Y);finder.Size=UDim2.fromOffset(math.clamp(size.X*0.36,170,280),32)
        local half=view/2;local p=root.Position;root.Position=UDim2.new(0.5,math.clamp(p.X.Offset,-half.X,half.X),0.5,math.clamp(p.Y.Offset,-half.Y,half.Y));relayout()
    end
    local from;drag(top,function()from=root.Position end,function(_,d)
        local half=gui.AbsoluteSize/2;local h=size.Y*scale/2
        root.Position=UDim2.new(0.5,math.clamp(from.X.Offset+d.X,-half.X,half.X),0.5,math.clamp(from.Y.Offset+d.Y,h-half.Y,half.Y+h-50*scale))
    end)
    local grip=new("TextButton",{AnchorPoint=Vector2.new(1,1),Position=UDim2.fromScale(1,1),Size=UDim2.fromOffset(26,26),ZIndex=5,Parent=root})
    for i=1,2 do new("Frame",{BackgroundColor3=T.Knob,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(12+i*2,12+i*2),Size=UDim2.fromOffset(16-i*6,1),Rotation=-45,Parent=grip})end
    local grab;drag(grip,function()grab={size,root.Position}end,function(_,d)
        local nw=Vector2.new(math.clamp(grab[1].X+d.X/scale,560,1200),math.clamp(grab[1].Y+d.Y/scale,340,900));local grown=(nw-grab[1])*scale/2
        want=nw;size=nw;root.Size=UDim2.fromOffset(nw.X,nw.Y);root.Position=grab[2]+UDim2.fromOffset(grown.X,grown.Y);relayout()
    end)

    -- Notifications
    local toastZoom=new("UIScale",{});local toasts=new("Frame",{AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-16,1,-16),Size=UDim2.fromOffset(280,600),ZIndex=60,Parent=gui},{toastZoom,list(8,nil,{VerticalAlignment=Enum.VerticalAlignment.Bottom})})
    function W:Notify(s)
        toastZoom.Scale=scale;local life=s.Lifetime or s.Duration or 3;local N={}
        local slot=new("Frame",{Size=UDim2.new(1,0,0,0),AutomaticSize=AUTO_Y,Parent=toasts})
        local card=new("TextButton",{BackgroundColor3=T.Card,Position=UDim2.fromOffset(320,0),Size=UDim2.new(1,0,0,0),AutomaticSize=AUTO_Y,Parent=slot},{corner(10),edge(),pad(12,14,12,26),list(3)})
        local head=new("TextLabel",{Text=tostring(s.Title or ""),Weight=BOLD,TextWrapped=true,TextXAlignment=LEFT,Size=UDim2.new(1,0,0,0),AutomaticSize=AUTO_Y,LayoutOrder=1,Parent=card})
        local body=new("TextLabel",{Text=tostring(s.Description or ""),TextSize=13,TextColor3=T.Dim,TextWrapped=true,TextXAlignment=LEFT,Size=UDim2.new(1,0,0,0),AutomaticSize=AUTO_Y,LayoutOrder=2,Visible=(s.Description or "")~="",Parent=card})
        local mark=new("Frame",{BackgroundColor3=T.Accent,AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,320,0.5,0),Size=UDim2.new(0,3,1,-24),ZIndex=2,Parent=slot},{corner(2)})
        tween(card,0.35,{Position=UDim2.new()});tween(mark,0.35,{Position=UDim2.new(0,12,0.5,0)});local gone
        function N:UpdateTitle(v)head.Text=tostring(v)end
        function N:UpdateDescription(v)body.Text=tostring(v);body.Visible=body.Text~=""end
        function N:Resize()end
        function N:Cancel()if gone or not alive then return end;gone=true;tween(card,0.3,{Position=UDim2.fromOffset(320,0)});tween(mark,0.3,{Position=UDim2.new(0,320,0.5,0)});task.delay(0.3,function()pcall(slot.Destroy,slot)end)end
        expose(N);click(card,function()N:Cancel();if s.Style~="Cancel"then call(s.Callback)end end)
        if life>0 then task.delay(life,function()N:Cancel()end)end;return N
    end
    function W:SetNotificationsState(v)toasts.Visible=v==true end
    function W:GetNotificationsState()return toasts.Visible end
    function W:Dialog(s)
        local D={};local veil=new("TextButton",{BackgroundColor3=Color3.new(),BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=30,Parent=root},{corner(14)});tween(veil,0.2,{BackgroundTransparency=0.45})
        local card=new("TextButton",{BackgroundColor3=T.Card,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(340,0),AutomaticSize=AUTO_Y,Parent=veil},{corner(12),edge(),pad(18,18,18,18),list(8)})
        local head=new("TextLabel",{Text=tostring(s.Title or ""),TextSize=16,Weight=BOLD,TextXAlignment=LEFT,TextWrapped=true,Size=UDim2.new(1,0,0,0),AutomaticSize=AUTO_Y,LayoutOrder=1,Parent=card})
        local body=new("TextLabel",{Text=tostring(s.Description or ""),TextSize=13,TextColor3=T.Dim,TextXAlignment=LEFT,TextWrapped=true,Size=UDim2.new(1,0,0,0),AutomaticSize=AUTO_Y,LayoutOrder=2,Parent=card})
        local bar=new("Frame",{Size=UDim2.new(1,0,0,42),LayoutOrder=3,Parent=card},{list(8,H,{HorizontalAlignment=Enum.HorizontalAlignment.Right,VerticalAlignment=Enum.VerticalAlignment.Bottom})})
        function D:UpdateTitle(v)head.Text=tostring(v)end
        function D:UpdateDescription(v)body.Text=tostring(v)end
        function D:Cancel()pcall(veil.Destroy,veil)end
        for i,b in ipairs(s.Buttons or{{Name="OK"}})do
            local o=new("TextButton",{Text=tostring(b.Name or "OK"),TextSize=13,Weight=BOLD,TextColor3=i==1 and Color3.new(1,1,1)or T.Text,BackgroundColor3=i==1 and T.Accent:Lerp(Color3.new(),0.18)or T.Raised,Size=UDim2.fromOffset(92,34),LayoutOrder=-i,Parent=bar},{corner(8)})
            click(o,function()D:Cancel();call(b.Callback)end)
        end
        return expose(D)
    end

    -- Show, hide, unload
    local mini=new("ImageButton",{Name="Open",Image=icon(Settings.Logo)or LOGO,BackgroundColor3=T.Card,Position=UDim2.new(0,16,0.32,0),Size=UDim2.fromOffset(46,46),Visible=false,Parent=gui},{corner(14)});tint(new("UIStroke",{Thickness=1.5,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Parent=mini}),"Color")
    local miniFrom,miniMoved;drag(mini,function()miniFrom=mini.Position;miniMoved=false end,function(_,d)
        if d.Magnitude>6 then miniMoved=true end
        if miniMoved then local v=gui.AbsoluteSize;mini.Position=UDim2.fromOffset(math.clamp(miniFrom.X.Scale*v.X+miniFrom.X.Offset+d.X,4,v.X-50),math.clamp(miniFrom.Y.Scale*v.Y+miniFrom.Y.Offset+d.Y,4,v.Y-50))end
    end)
    function W:SetState(v)v=v==true;if v==shown then return end;shown=v;root.Visible=v;mini.Visible=not v;shutPop();if v and current then current.Enter()end end
    function W:GetState()return shown end
    click(mini,function()if not miniMoved then W:SetState(true)end end)
    function W:Unload()
        if not alive then return end;alive=false;for _,c in ipairs(links)do c:Disconnect()end;table.clear(links)
        if onUnload then local ok,err=pcall(onUnload);if not ok then warn("KromedeUI unload: "..tostring(err))end end
        table.clear(accents);gui:Destroy()
    end
    function W.onUnloaded(a,b)onUnload=type(a)=="function"and a or b end
    topButton("close",-10,function()W:Dialog({Title="Close "..title.Text.."?",Description="This turns off everything the hub is doing.",Buttons={{Name="Close",Callback=function()W:Unload()end},{Name="Cancel"}}})end)
    topButton("minus",-46,function()W:SetState(false)end)

    -- Search
    local results=new("Frame",{BackgroundColor3=T.Card,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-92,0,46),Size=UDim2.fromOffset(280,0),Visible=false,ZIndex=20,Active=true,Parent=root},{corner(10),line(T.EdgeTop),pad(6,6,6,6),list(2)});local hits={}
    local function clearResults()results.Visible=false;for _,c in ipairs(results:GetChildren())do if c:IsA("GuiObject")then c:Destroy()end end end
    local function goTo(e)clearResults();query.Text="";query:ReleaseFocus();e.section.SetCollapsed(e.section,false);e.tab.Select();task.delay(0.05,function()if alive then e.tab.Show(e.frame);if e.flash then e.flash()end end end)end
    local function search()
        clearResults();table.clear(hits);local text=query.Text:lower():match("^%s*(.-)%s*$");if text==""then return end
        for _,e in ipairs(index)do if #hits<8 and e.frame.Visible and(e.name():lower():find(text,1,true)or e.section.Title:lower():find(text,1,true))then table.insert(hits,e)end end
        for i,e in ipairs(hits)do
            local b=new("TextButton",{BackgroundColor3=T.Raised,BackgroundTransparency=1,Size=UDim2.new(1,0,0,40),LayoutOrder=i,Parent=results},{corner(7),
                new("TextLabel",{Text=e.name(),TextSize=13,TextXAlignment=LEFT,TextTruncate=Enum.TextTruncate.AtEnd,Position=UDim2.fromOffset(10,5),Size=UDim2.new(1,-20,0,16)}),
                new("TextLabel",{Text=e.tab.Name..(e.section.Title~=""and " › "..e.section.Title or ""),TextSize=11,TextColor3=T.Dim,TextXAlignment=LEFT,TextTruncate=Enum.TextTruncate.AtEnd,Position=UDim2.fromOffset(10,21),Size=UDim2.new(1,-20,0,14)})})
            b.MouseEnter:Connect(ui(function()b.BackgroundTransparency=0 end));b.MouseLeave:Connect(ui(function()b.BackgroundTransparency=1 end));b.MouseButton1Down:Connect(ui(function()goTo(e)end))
        end
        if #hits==0 then new("TextLabel",{Text="Nothing matches",TextSize=13,TextColor3=T.Dim,Size=UDim2.new(1,0,0,34),Parent=results})end
        results.Size=UDim2.fromOffset(finder.Size.X.Offset,12+math.max(34,#hits*42-2));results.Visible=true
    end
    query:GetPropertyChangedSignal("Text"):Connect(ui(search));query.Focused:Connect(ui(search));query.FocusLost:Connect(ui(function(enter)if enter and hits[1]then goTo(hits[1])else task.delay(0.2,function()if alive then clearResults()end end)end end))
    on(UIS.InputBegan,function(input)
        if capturing or input.UserInputType~=Enum.UserInputType.Keyboard then return end
        if input.KeyCode==Enum.KeyCode.K and shown and(UIS:IsKeyDown(Enum.KeyCode.LeftControl)or UIS:IsKeyDown(Enum.KeyCode.RightControl))then task.defer(ui(function()query:CaptureFocus();query.Text=""end));return end
        if input.KeyCode==menuKey and not UIS:GetFocusedTextBox()then W:SetState(not shown)end
    end)

    -- Tabs
    local function makeTab(s,order)
        local Tab={Name=tostring(s.Name or "Tab"),Settings=s};local sections,twoCols,chipOn={}, false, nil
        local b=new("TextButton",{BackgroundColor3=T.Raised,BackgroundTransparency=1,Size=UDim2.new(1,0,0,38),LayoutOrder=order,Parent=rail},{corner(10)})
        local mark=tint(new("Frame",{BackgroundColor3=T.Accent,AnchorPoint=Vector2.new(0,0.5),Position=UDim2.fromScale(0,0.5),Size=UDim2.fromOffset(3,0),Parent=b},{corner(2)}),"BackgroundColor3")
        local image=new("ImageLabel",{Image=icon(s.Icon or s.Image)or icon(Tab.Name,"list"),ImageColor3=T.Dim,AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,16,0.5,0),Size=UDim2.fromOffset(18,18),Parent=b})
        local label=new("TextLabel",{Text=Tab.Name,TextColor3=T.Dim,TextXAlignment=LEFT,TextTruncate=Enum.TextTruncate.AtEnd,Position=UDim2.fromOffset(44,0),Size=UDim2.new(1,-50,1,0),Parent=b})
        local page=new("ScrollingFrame",{Name=Tab.Name,Size=UDim2.fromScale(1,1),CanvasSize=UDim2.new(),ScrollBarThickness=3,ScrollBarImageColor3=T.Knob,ScrollingDirection=Enum.ScrollingDirection.Y,Visible=false,Parent=pages})
        local flow=list(12,H);local holder=new("Frame",{Position=UDim2.fromOffset(14,14),Size=UDim2.new(1,-28,0,0),AutomaticSize=AUTO_Y,Parent=page},{flow})
        local cols={};for i=1,2 do cols[i]=new("Frame",{Size=UDim2.fromScale(1,0),AutomaticSize=AUTO_Y,LayoutOrder=i,Parent=holder},{list(12)})end;cols[2].Visible=false
        local chips=new("Frame",{Size=UDim2.new(0,0,1,0),AutomaticSize=AUTO_X,Visible=false,Parent=strip},{list(4,H,{VerticalAlignment=CENTER}),pad(0,12,0,12)})
        local function measure()page.CanvasSize=UDim2.fromOffset(0,math.ceil(holder.AbsoluteSize.Y/scale)+28);if current==Tab then strip.CanvasSize=UDim2.fromOffset(math.ceil(chips.AbsoluteSize.X/scale),0)end end
        holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(ui(measure));chips:GetPropertyChangedSignal("AbsoluteSize"):Connect(ui(measure))
        local function lightChip(sec)
            if chipOn==sec then return end;chipOn=sec
            for _,x in ipairs(sections)do if x.Chip then local lit=x==sec;tween(x.Chip,0.2,{BackgroundTransparency=lit and 0 or 1});tween(x.ChipText,0.2,{TextColor3=lit and T.Text or T.Dim});tween(x.ChipLine,0.25,{Size=UDim2.new(lit and 1 or 0,lit and -24 or 0,0,2)})end end
        end
        function Tab.Fit()
            local wide=size.X-188;local split=twoCols and wide>=520;flow.FillDirection=split and H or Enum.FillDirection.Vertical
            for _,c in ipairs(cols)do c.Size=split and UDim2.new(0.5,-6,0,0)or UDim2.fromScale(1,0)end;cols[2].Visible=twoCols
            for _,x in ipairs(sections)do for _,fitRow in ipairs(x.Rows)do fitRow(not split and wide>=430)end end;task.defer(ui(function()if alive then measure()end end))
        end
        function Tab.Show(frame)local y=(frame.AbsolutePosition.Y-holder.AbsolutePosition.Y)/scale;tween(page,0.35,{CanvasPosition=Vector2.new(0,math.clamp(y*scale,0,math.max(0,page.AbsoluteCanvasSize.Y-page.AbsoluteWindowSize.Y)))})end
        function Tab.Enter()
            measure();strip.CanvasPosition=Vector2.new();page.Position=UDim2.fromOffset(0,10);tween(page,0.3,{Position=UDim2.new()})
        end
        function Tab.Select()
            if current==Tab then return end;shutPop();local old=current;current=Tab
            if old then old.Leave()end;page.Visible=true;chips.Visible=true;Tab.Enter()
            tween(b,0.2,{BackgroundTransparency=0});tween(label,0.2,{TextColor3=T.Text});image.ImageColor3=T.Accent;tween(mark,0.25,{Size=UDim2.fromOffset(3,18)})
        end
        function Tab.Leave()page.Visible=false;chips.Visible=false;tween(b,0.2,{BackgroundTransparency=1});tween(label,0.2,{TextColor3=T.Dim});image.ImageColor3=T.Dim;tween(mark,0.2,{Size=UDim2.fromOffset(3,0)})end
        accent(function(c)if current==Tab then image.ImageColor3=c end end)
        b.MouseEnter:Connect(ui(function()if current~=Tab then tween(b,0.2,{BackgroundTransparency=0.5})end end));b.MouseLeave:Connect(ui(function()if current~=Tab then tween(b,0.2,{BackgroundTransparency=1})end end));click(b,function()Tab.Select()end)
        page:GetPropertyChangedSignal("CanvasPosition"):Connect(ui(function()
            if current~=Tab or os.clock()<(Tab.Jump or 0)then return end;local best;for _,x in ipairs(sections)do if x.Chip and x.Card.Visible and(not best or x.Card.AbsolutePosition.Y<=page.AbsolutePosition.Y+40*scale and x.Card.AbsolutePosition.Y>best.Card.AbsolutePosition.Y)then best=x end end;if best then lightChip(best)end
        end))

        function Tab:Section(o)
            o=o or{};local S={Title="",Rows={},Settings=o};local order,openState=0,true
            local right=o.Side=="Right";if right and not twoCols then twoCols=true end
            local stroke=edge();local card=new("Frame",{BackgroundColor3=T.Card,Size=UDim2.fromScale(1,0),AutomaticSize=AUTO_Y,LayoutOrder=#sections+(right and 1000 or 1),Parent=cols[right and 2 or 1]},{corner(12),stroke,list(0)});S.Card=card
            local head=new("TextButton",{Size=UDim2.new(1,0,0,44),Visible=false,LayoutOrder=1,Parent=card})
            local headIcon=tint(new("ImageLabel",{AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,16,0.5,2),Size=UDim2.fromOffset(16,16),Parent=head}),"ImageColor3")
            local headText=new("TextLabel",{TextSize=15,Weight=BOLD,TextXAlignment=LEFT,TextTruncate=Enum.TextTruncate.AtEnd,Position=UDim2.fromOffset(16,2),Size=UDim2.new(1,-48,1,0),Parent=head})
            local arrow=new("ImageLabel",{Image=icon"down",ImageColor3=T.Dim,AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-14,0.5,2),Size=UDim2.fromOffset(14,14),Visible=o.Collapsible==true,Parent=head})
            local body=new("Frame",{Size=UDim2.fromScale(1,0),AutomaticSize=AUTO_Y,LayoutOrder=2,Parent=card},{list(8),pad(12,12,12,12)})
            local function flash()stroke.Color=T.Accent;local g=stroke:FindFirstChildOfClass("UIGradient");g.Enabled=false;task.delay(0.9,function()if alive then g.Enabled=true;stroke.Color=Color3.new(1,1,1)end end)end
            local function setTitle(text)
                S.Title=tostring(text or "");headText.Text=S.Title;head.Visible=S.Title~="";body:FindFirstChildOfClass("UIPadding").PaddingTop=UDim.new(0,head.Visible and 0 or 12)
                local art=icon(o.Icon)or icon(S.Title);headIcon.Visible=art~=nil;headIcon.Image=art or "";headText.Position=UDim2.fromOffset(art and 42 or 16,2);headText.Size=UDim2.new(1,art and -74 or -48,1,0)
                if S.Title~=""and not S.Chip then
                    S.Chip=new("TextButton",{BackgroundColor3=T.Raised,BackgroundTransparency=1,Size=UDim2.fromOffset(0,32),AutomaticSize=AUTO_X,LayoutOrder=card.LayoutOrder,Parent=chips},{corner(9)})
                    S.ChipText=new("TextLabel",{TextSize=13,Weight=BOLD,TextColor3=T.Dim,Size=UDim2.fromScale(0,1),AutomaticSize=AUTO_X,Parent=S.Chip},{pad(0,12,0,12)})
                    S.ChipLine=tint(new("Frame",{BackgroundColor3=T.Accent,AnchorPoint=Vector2.new(0.5,1),Position=UDim2.fromScale(0.5,1),Size=UDim2.fromOffset(0,2),Parent=S.Chip},{corner(1)}),"BackgroundColor3")
                    click(S.Chip,function()Tab.Touched=true;Tab.Jump=os.clock()+0.5;S:SetCollapsed(false);lightChip(S);Tab.Show(card);flash()end);if not chipOn or not Tab.Touched and card.LayoutOrder<chipOn.Card.LayoutOrder then lightChip(S)end
                end
                if S.Chip then S.ChipText.Text=S.Title;S.Chip.Visible=S.Title~=""end
            end
            function S:SetCollapsed(v)if not o.Collapsible then return end;openState=not v;body.Visible=openState;head.Size=UDim2.new(1,0,0,openState and 44 or 48);tween(arrow,0.2,{Rotation=openState and 0 or -90})end
            function S:GetCollapsed()return not openState end
            function S:UpdateName(v)setTitle(v)end
            function S:SetVisibility(v)card.Visible=v==true;if S.Chip then S.Chip.Visible=v==true end end
            click(head,function()S:SetCollapsed(openState)end)

            -- Every control is a row: title, optional description, and whatever sits on the right.
            local function nextOrder()order+=1;return order end
            local function control(s,class,flag,reserve,button)
                local C={Settings=s,Class=class,IgnoreConfig=false}
                local bar=edge();local row=new(button and "TextButton"or "Frame",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=0.965,Size=UDim2.fromScale(1,0),AutomaticSize=AUTO_Y,LayoutOrder=nextOrder(),Parent=body},{corner(10),bar})
                local hold=new("Frame",{Size=UDim2.fromScale(1,0),AutomaticSize=AUTO_Y,Parent=row},{pad(14,14,14,14),list(3)})
                local name=new("TextLabel",{Text=tostring(s.Name or s.Text or ""),TextWrapped=true,TextXAlignment=LEFT,Size=UDim2.new(1,-reserve,0,0),AutomaticSize=AUTO_Y,LayoutOrder=1,Parent=hold})
                local note=new("TextLabel",{Text=tostring(s.Description or ""),TextSize=13,TextColor3=T.Dim,TextWrapped=true,TextXAlignment=LEFT,Size=UDim2.new(1,-reserve,0,0),AutomaticSize=AUTO_Y,LayoutOrder=2,Visible=(s.Description or "")~="",Parent=hold})
                if button then row.MouseEnter:Connect(ui(function()tween(row,0.2,{BackgroundTransparency=0.93})end));row.MouseLeave:Connect(ui(function()tween(row,0.2,{BackgroundTransparency=0.965})end))end
                local cover,tag
                function C:UpdateName(v)name.Text=tostring(v)end
                function C:UpdateDescription(v)note.Text=tostring(v or "");note.Visible=note.Text~=""end
                function C:SetVisibility(v)row.Visible=v==true end
                function C:SetLocked(v)
                    if cover then cover:Destroy();tag:Destroy();cover,tag=nil,nil end;C.Locked=v or nil;if not v then return end
                    cover=new("TextButton",{BackgroundColor3=T.Card,BackgroundTransparency=0.4,Size=UDim2.fromScale(1,1),ZIndex=5,Parent=row},{corner(10)})
                    tag=new("Frame",{Size=UDim2.fromOffset(0,16),AutomaticSize=AUTO_X,ZIndex=6,Parent=row},{list(4,H,{VerticalAlignment=CENTER}),new("ImageLabel",{Image=icon"lock",ImageColor3=T.Accent,Size=UDim2.fromOffset(12,12)}),new("TextLabel",{Text=v==true and "Locked"or tostring(v),TextSize=12,TextColor3=T.Dim,Size=UDim2.fromOffset(0,16),AutomaticSize=AUTO_X})})
                    local mine=tag;local function place()if mine.Parent then mine.Position=UDim2.fromOffset(22+math.ceil(name.TextBounds.X/scale),13)end end;place();name:GetPropertyChangedSignal("TextBounds"):Connect(ui(place));task.defer(ui(place))
                    click(cover,function()if s.LockedCallback then call(s.LockedCallback)else W:Notify({Title=name.Text,Description=(v==true and "This is locked."or tostring(v).." only."),Lifetime=3})end end)
                end
                table.insert(index,{name=function()return name.Text end,tab=Tab,section=S,frame=row,flash=function()local g=bar:FindFirstChildOfClass("UIGradient");g.Enabled=false;bar.Color=T.Accent;task.delay(1.1,function()if alive then g.Enabled=true;bar.Color=Color3.new(1,1,1)end end)end})
                C.Finish=function()C.Finish=nil;expose(C);if s.Locked then C:SetLocked(s.Locked)end;if flag then Lib.Options[flag]=C end;return C end
                return C,row,hold,name,note
            end
            -- A 32px field that sits on the right of wide rows and drops below the title in narrow ones.
            local function field(row,hold,name,note,class)
                local slot=new("Frame",{Size=UDim2.new(1,0,0,38),LayoutOrder=3,Visible=false,Parent=hold});local outline=line();local box=new(class,{BackgroundColor3=T.Field,ClipsDescendants=true},{corner(8),outline})
                local function fitRow(wide)
                    slot.Visible=not wide;local w=wide and -222 or 0;name.Size=UDim2.new(1,w,0,0);note.Size=UDim2.new(1,w,0,0)
                    if wide then box.AnchorPoint=Vector2.new(1,0.5);box.Position=UDim2.new(1,-14,0.5,0);box.Size=UDim2.fromOffset(210,32);box.Parent=row
                    else box.AnchorPoint=Vector2.new();box.Position=UDim2.fromOffset(0,6);box.Size=UDim2.new(1,0,0,32);box.Parent=slot end
                end
                table.insert(S.Rows,fitRow);return box,outline
            end
            local function badge(row,w,class)return new(class or "Frame",{BackgroundColor3=T.Track,AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-14,0.5,0),Size=UDim2.fromOffset(w,22),Parent=row})end

            function S:Button(s,flag)
                local C,row=control(s,"Button",flag,28,true);local go=tint(new("ImageLabel",{Image=icon"right",AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-14,0.5,0),Size=UDim2.fromOffset(16,16),Parent=row}),"ImageColor3")
                click(row,function()go.Position=UDim2.new(1,-8,0.5,0);tween(go,0.3,{Position=UDim2.new(1,-14,0.5,0)});call(s.Callback)end);return C.Finish()
            end
            function S:Toggle(s,flag)
                local C,row=control(s,"Toggle",flag,54,true);local track=badge(row,40);new("UICorner",{CornerRadius=UDim.new(1,0),Parent=track})
                local knob=new("Frame",{BackgroundColor3=T.Knob,AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,3,0.5,0),Size=UDim2.fromOffset(16,16),Parent=track},{new("UICorner",{CornerRadius=UDim.new(1,0)})})
                local function draw(time)local v=C.State;tween(track,time,{BackgroundColor3=v and T.Accent or T.Track});tween(knob,time,{Position=UDim2.new(0,v and 21 or 3,0.5,0),BackgroundColor3=v and Color3.new(1,1,1)or T.Knob})end
                local function set(v,quiet)C.State=v==true;draw(0.22);if not quiet then call(s.Callback,C.State)end end
                C.State=s.Default==true;draw(0);accent(function()draw(0)end)
                function C:Toggle()set(not C.State)end
                function C:UpdateState(v,quiet)set(v,quiet)end
                function C:GetState()return C.State end
                click(row,function()set(not C.State)end);return C.Finish()
            end
            function S:Slider(s,flag)
                s.Minimum=s.Minimum or s.Min or 0;s.Maximum=s.Maximum or s.Max or 100
                local C,row,hold=control(s,"Slider",flag,76);local lo,hi=s.Minimum,s.Maximum
                local value=new("TextBox",{BackgroundColor3=T.Field,TextSize=12,Weight=BOLD,ClearTextOnFocus=false,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-14,0,10),Size=UDim2.fromOffset(62,22),Parent=row},{corner(6),line()})
                local area=new("TextButton",{Size=UDim2.new(1,0,0,22),LayoutOrder=3,Parent=hold});local track=new("Frame",{BackgroundColor3=T.Track,AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,0,0.5,3),Size=UDim2.new(1,0,0,4),Parent=area},{corner(2)})
                local fill=tint(new("Frame",{BackgroundColor3=T.Accent,Size=UDim2.fromScale(0,1),Parent=track},{corner(2)}),"BackgroundColor3")
                local knob=new("Frame",{BackgroundColor3=Color3.new(1,1,1),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0,0.5),Size=UDim2.fromOffset(12,12),Parent=track},{new("UICorner",{CornerRadius=UDim.new(1,0)})})
                local shows={Hundredths=function(v)return("%.2f"):format(v)end,Tenths=function(v)return("%.1f"):format(v)end,Percent=function(v)return("%."..(s.Precision or 0).."f%%"):format((v-lo)/math.max(hi-lo,1e-9)*100)end,Degrees=function(v)return("%."..(s.Precision or 0).."f°"):format(v)end,Round=function(v)return("%."..(s.Precision or 0).."f"):format(v)end}
                local show=shows[s.DisplayMethod]or function(v)return s.Precision and("%."..s.Precision.."f"):format(v):gsub("(%..-)0+$","%1"):gsub("%.$","")or tostring(math.floor(v*1000+0.5)/1000)end
                local function set(v,quiet)
                    v=math.clamp(tonumber(v)or lo,lo,hi);C.Value=v;local r=hi>lo and(v-lo)/(hi-lo)or 0;fill.Size=UDim2.fromScale(r,1);knob.Position=UDim2.fromScale(r,0.5)
                    value.Text=(s.Prefix or "")..(show(v))..(s.Suffix or "");if not quiet then call(s.Callback,v)end
                end
                local function step(v)local p=10^(s.Precision or(hi-lo>=20 and 0 or 2));return math.floor(v*p+0.5)/p end
                local function at(p)local v=step(lo+math.clamp((p.X-track.AbsolutePosition.X)/math.max(1,track.AbsoluteSize.X),0,1)*(hi-lo));if v~=C.Value then set(v)end end
                drag(area,function(p)page.ScrollingEnabled=false;tween(knob,0.15,{Size=UDim2.fromOffset(16,16)});at(p)end,at,function()page.ScrollingEnabled=true;tween(knob,0.15,{Size=UDim2.fromOffset(12,12)});call(s.onInputComplete,C.Value)end)
                value.FocusLost:Connect(ui(function()local n,percent=value.Text:match("(%-?%d+%.?%d*)%s*(%%?)");n=tonumber(n);if n and percent=="%"and s.DisplayMethod=="Percent"then n=lo+n/100*(hi-lo)end;if n then set(n);call(s.onInputComplete,C.Value)else set(C.Value,true)end end))
                set(s.Default or lo,true)
                function C:UpdateValue(v)set(v,true)end
                function C:GetValue()return C.Value end
                return C.Finish()
            end
            function S:Input(s,flag)
                local C,row,hold,name,note=control(s,"Input",flag,0);local box,outline=field(row,hold,name,note,"Frame")
                local text=new("TextBox",{PlaceholderText=tostring(s.Placeholder or ""),PlaceholderColor3=T.Knob,TextSize=13,TextXAlignment=LEFT,ClearTextOnFocus=false,ClipsDescendants=true,Position=UDim2.fromOffset(10,0),Size=UDim2.new(1,-20,1,0),Parent=box})
                local kinds={Numeric=function(v)return(v:sub(1,1)=="-"and "-"or "")..v:gsub("%D","")end,Alphabetic=function(v)return(v:gsub("[^%a ]",""))end,AlphaNumeric=function(v)return(v:gsub("%W",""))end}
                local filter=type(s.AcceptedCharacters)=="function"and s.AcceptedCharacters or kinds[s.AcceptedCharacters]
                local function clean(v)v=tostring(v or "");if filter then v=tostring(filter(v))end;return s.CharacterLimit and v:sub(1,s.CharacterLimit)or v end
                text.Text=clean(s.Default);C.Text=text.Text
                text:GetPropertyChangedSignal("Text"):Connect(ui(function()local v=clean(text.Text);if v~=text.Text then text.Text=v;return end;C.Text=v;if s.onChanged then call(s.onChanged,v)end end))
                text.Focused:Connect(ui(function()tween(outline,0.2,{Color=T.Accent})end));text.FocusLost:Connect(ui(function()tween(outline,0.2,{Color=T.Line});call(s.Callback,C.Text)end))
                function C:GetInput()return C.Text end
                function C:UpdatePlaceholder(v)text.PlaceholderText=tostring(v)end
                function C:UpdateText(v,quiet)text.Text=clean(v);C.Text=text.Text;if not quiet then call(s.Callback,C.Text)end end
                return C.Finish()
            end
            function S:Keybind(s,flag)
                local C,row=control(s,"Keybind",flag,110);local b=badge(row,96,"TextButton");b.Size=UDim2.fromOffset(96,28);b.TextSize=12;b.BackgroundColor3=T.Field;local outline=line();outline.Parent=b;corner(7).Parent=b
                local function draw()b.Text=C.Bound and C.Bound.Name or "None"end;C.Bound=s.Default;draw()
                local function release()capturing=nil;tween(outline,0.2,{Color=T.Line});draw()end
                click(b,function()if capturing then return end;b.Text="Press a key";tween(outline,0.2,{Color=T.Accent});task.defer(function()capturing=C end)end)
                on(UIS.InputBegan,function(input)
                    local key=input.UserInputType==Enum.UserInputType.Keyboard and input.KeyCode or input.UserInputType
                    if capturing==C then
                        if key==Enum.KeyCode.Escape or key==Enum.UserInputType.MouseButton1 or key==Enum.UserInputType.Touch or(s.Blacklist and table.find(s.Blacklist,key))then return release()end
                        if input.UserInputType~=Enum.UserInputType.Keyboard and not key.Name:find("MouseButton")then return end
                        C.Bound=key~=Enum.KeyCode.Backspace and key or nil;task.defer(ui(release));call(s.onBinded,C.Bound)
                    elseif not capturing and C.Bound and key==C.Bound and not UIS:GetFocusedTextBox()and not C.Locked then call(s.Callback,key);call(s.onBindHeld,true,key)end
                end)
                on(UIS.InputEnded,function(input)if C.Bound and(input.KeyCode==C.Bound or input.UserInputType==C.Bound)and not capturing then call(s.onBindHeld,false,C.Bound)end end)
                function C:Bind(k)C.Bound=k;draw()end
                function C:Unbind()C.Bound=nil;draw()end
                function C:GetBind()return C.Bound end
                return C.Finish()
            end
            function S:Dropdown(s,flag)
                s.Options=table.clone(s.Options or{});local C,row,hold,name,note=control(s,"Dropdown",flag,0);local box,outline=field(row,hold,name,note,"TextButton");local picked,opened,redraw={}, false, nil
                local text=new("TextLabel",{TextSize=13,TextXAlignment=LEFT,TextTruncate=Enum.TextTruncate.AtEnd,Position=UDim2.fromOffset(10,0),Size=UDim2.new(1,-36,1,0),Parent=box});local arrow=new("ImageLabel",{Image=icon"down",ImageColor3=T.Dim,AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-9,0.5,0),Size=UDim2.fromOffset(14,14),Parent=box})
                local function sync()C.Value=s.Multi and table.clone(picked)or picked[1];local n=#picked;text.Text=n==0 and "None"or n>2 and n.." selected"or table.concat(picked,", ");text.TextColor3=n==0 and T.Dim or T.Text;if redraw then redraw()end end
                local function fire()if s.Multi then local r={};for _,v in ipairs(picked)do r[v]=true end;call(s.Callback,r)else call(s.Callback,picked[1])end end
                function C:UpdateSelection(v,quiet)
                    if v==nil then return end;local keep=picked;local nextOnes={}
                    local function add(x)if type(x)=="number"and not table.find(s.Options,x)then x=s.Options[x]end;if x~=nil and table.find(s.Options,x)and not table.find(nextOnes,x)then table.insert(nextOnes,x)end end
                    if type(v)=="table"then for _,x in ipairs(v)do add(x)end;for k,x in pairs(v)do if type(k)=="string"and x==true then add(k)end end else add(v)end
                    if #nextOnes==0 and s.Required then for _,x in ipairs(keep)do add(x)end;if #nextOnes==0 then add(s.Options[1])end end
                    if not s.Multi then nextOnes={nextOnes[1]}end;picked=nextOnes;sync();if not quiet then fire()end
                end
                function C:InsertOptions(v)for _,x in ipairs(v or{})do if not table.find(s.Options,x)then table.insert(s.Options,x)end end;if redraw then redraw(true)end end
                function C:ClearOptions()s.Options={};picked={};sync();if redraw then redraw(true)end end
                function C:RemoveOptions(v)for _,x in ipairs(v or{})do local i=table.find(s.Options,x);if i then table.remove(s.Options,i)end;i=table.find(picked,x);if i then table.remove(picked,i)end end;C:UpdateSelection(picked,true);if redraw then redraw(true)end end
                function C:GetOptions()local r={};for _,x in ipairs(s.Options)do r[x]=table.find(picked,x)~=nil end;return r end
                function C:IsOption(x)return table.find(s.Options,x)~=nil end
                function C:IsOpen()return opened end
                -- The list reuses a handful of rows, so hundreds of options open as fast as ten.
                click(box,function()
                    local finds=s.Search==true or #s.Options>8;local visible=math.clamp(#s.Options,1,7);local headH=(finds and 40 or 6)+(s.Multi and 28 or 0);opened=true;tween(arrow,0.2,{Rotation=180});tween(outline,0.2,{Color=T.Accent})
                    openPop(box,math.max(210,box.AbsoluteSize.X/scale),headH+visible*32+6,function(p)
                        local filter=finds and new("TextBox",{BackgroundColor3=T.Field,PlaceholderText="Search",PlaceholderColor3=T.Dim,TextSize=13,TextXAlignment=LEFT,ClearTextOnFocus=false,Position=UDim2.fromOffset(6,6),Size=UDim2.new(1,-12,0,30),Parent=p},{corner(7),pad(0,8,0,10)})
                        local scroll=new("ScrollingFrame",{Position=UDim2.fromOffset(6,headH),Size=UDim2.new(1,-12,0,visible*32),ScrollBarThickness=3,ScrollBarImageColor3=T.Knob,CanvasSize=UDim2.new(),Parent=p});local shownOnes,pool={}, {}
                        local empty=new("TextLabel",{Text="Nothing here",TextSize=13,TextColor3=T.Dim,Size=UDim2.new(1,0,0,32),Visible=false,Parent=scroll})
                        local function paint()
                            local first=math.floor(scroll.CanvasPosition.Y/scale/32)
                            for i,r in ipairs(pool)do
                                local v=shownOnes[first+i];r.Value=v;r.Button.Visible=v~=nil
                                if v~=nil then local lit=table.find(picked,v)~=nil;r.Button.Position=UDim2.fromOffset(0,(first+i-1)*32);r.Label.Text=tostring(v);r.Label.TextColor3=lit and T.Text or T.Dim;r.Check.Visible=lit;r.Check.ImageColor3=T.Accent;r.Lit=lit;r.Button.BackgroundTransparency=lit and 0 or 1 end
                            end
                        end
                        redraw=function(refilter)
                            if refilter then local q=filter and filter.Text:lower()or "";shownOnes={};for _,v in ipairs(s.Options)do if q==""or tostring(v):lower():find(q,1,true)then table.insert(shownOnes,v)end end;scroll.CanvasSize=UDim2.fromOffset(0,#shownOnes*32);empty.Visible=#shownOnes==0 end;paint()
                        end
                        for i=1,visible+1 do
                            local r={};r.Button=new("TextButton",{BackgroundColor3=T.Raised,BackgroundTransparency=1,Size=UDim2.new(1,-6,0,30),Parent=scroll},{corner(7)});r.Label=new("TextLabel",{TextSize=13,TextXAlignment=LEFT,TextTruncate=Enum.TextTruncate.AtEnd,Position=UDim2.fromOffset(10,0),Size=UDim2.new(1,-38,1,0),Parent=r.Button});r.Check=new("ImageLabel",{Image=icon"check",AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-8,0.5,0),Size=UDim2.fromOffset(14,14),Parent=r.Button});pool[i]=r
                            r.Button.MouseEnter:Connect(ui(function()r.Button.BackgroundTransparency=0.3 end));r.Button.MouseLeave:Connect(ui(function()r.Button.BackgroundTransparency=r.Lit and 0 or 1 end))
                            click(r.Button,function()
                                local v=r.Value;if v==nil then return end
                                if s.Multi then local at=table.find(picked,v);if at then if s.Required and #picked==1 then return end;table.remove(picked,at)else table.insert(picked,v)end;sync();fire()
                                else local same=picked[1]==v;picked={v};sync();shutPop();if not same then fire()end end
                            end)
                        end
                        if s.Multi then for i,label in ipairs({"Select all","Clear"})do
                            local b=new("TextButton",{Text=label,TextSize=12,TextColor3=T.Accent,TextXAlignment=i==1 and LEFT or Enum.TextXAlignment.Right,Position=UDim2.new(i==1 and 0 or 0.5,i==1 and 16 or 0,0,headH-27),Size=UDim2.new(0.5,-16,0,24),Parent=p})
                            click(b,function()if i==1 then for _,v in ipairs(shownOnes)do if not table.find(picked,v)then table.insert(picked,v)end end else picked=s.Required and{picked[1]}or{}end;sync();fire()end)
                        end end
                        if filter then filter:GetPropertyChangedSignal("Text"):Connect(ui(function()scroll.CanvasPosition=Vector2.new();redraw(true)end))end
                        scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(ui(paint));redraw(true)
                    end,function()opened=false;redraw=nil;tween(arrow,0.2,{Rotation=0});tween(outline,0.2,{Color=T.Line})end)
                end)
                C:UpdateSelection(s.Default or{},true);sync();return C.Finish()
            end
            function S:Colorpicker(s,flag)
                local C,row=control(s,"Colorpicker",flag,54,true);local swatch=badge(row,40);corner(7).Parent=swatch;line(T.EdgeTop).Parent=swatch
                C.Color=s.Default or Color3.new(1,1,1);C.Alpha=s.Alpha;local h,sat,v=C.Color:ToHSV();local redraw
                local function draw()swatch.BackgroundColor3=C.Color;if redraw then redraw()end end;draw()
                local function push()C.Color=Color3.fromHSV(h,sat,v);draw();call(s.Callback,C.Color,C.Alpha)end
                click(row,function()
                    openPop(swatch,220,C.Alpha and 262 or 236,function(p)
                        local pad2=new("TextButton",{BackgroundColor3=Color3.new(1,1,1),Position=UDim2.fromOffset(12,12),Size=UDim2.new(1,-24,0,140),Parent=p},{corner(8)})
                        new("Frame",{BackgroundColor3=Color3.new(1,1,1),Size=UDim2.fromScale(1,1),Parent=pad2},{corner(8),new("UIGradient",{Transparency=NumberSequence.new(0,1)})});new("Frame",{BackgroundColor3=Color3.new(),Size=UDim2.fromScale(1,1),ZIndex=2,Parent=pad2},{corner(8),new("UIGradient",{Rotation=90,Transparency=NumberSequence.new(1,0)})})
                        local function dot(parent)return new("Frame",{BackgroundColor3=Color3.new(1,1,1),AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(12,12),ZIndex=3,Parent=parent},{new("UICorner",{CornerRadius=UDim.new(1,0)}),new("UIStroke",{Color=T.Base,Thickness=2})})end
                        local function barAt(y,seq)return new("TextButton",{BackgroundColor3=Color3.new(1,1,1),Position=UDim2.fromOffset(12,y),Size=UDim2.new(1,-24,0,12),Parent=p},{corner(6),new("UIGradient",{Color=seq})})end
                        local rainbow={};for i=0,6 do rainbow[i+1]=ColorSequenceKeypoint.new(i/6,Color3.fromHSV(i/6%1,1,1))end
                        local hue=barAt(164,ColorSequence.new(rainbow));local fade=C.Alpha and barAt(188,ColorSequence.new(Color3.new(1,1,1),T.Track));local a,b2,c=dot(pad2),dot(hue),fade and dot(fade)
                        local code=new("TextBox",{BackgroundColor3=T.Field,TextSize=13,ClearTextOnFocus=false,AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,12,1,-12),Size=UDim2.new(1,-24,0,30),Parent=p},{corner(7),line()})
                        redraw=function()pad2.BackgroundColor3=Color3.fromHSV(h,1,1);a.Position=UDim2.fromScale(sat,1-v);b2.Position=UDim2.fromScale(h,0.5);if c then c.Position=UDim2.fromScale(C.Alpha,0.5)end;code.Text="#"..C.Color:ToHex():upper()end
                        local function ratio(o,q)return math.clamp((q.X-o.AbsolutePosition.X)/o.AbsoluteSize.X,0,1),math.clamp((q.Y-o.AbsolutePosition.Y)/o.AbsoluteSize.Y,0,1)end
                        local function slide(o,fn)local function go(q)fn(ratio(o,q));push()end;drag(o,go,go)end
                        slide(pad2,function(x,y)sat,v=x,1-y end);slide(hue,function(x)h=x end);if fade then slide(fade,function(x)C.Alpha=x end)end
                        code.FocusLost:Connect(ui(function()local ok,col=pcall(Color3.fromHex,code.Text:gsub("[^%x]",""));if ok then h,sat,v=col:ToHSV();push()else redraw()end end));redraw()
                    end,function()redraw=nil end)
                end)
                function C:SetColor(col,quiet)C.Color=col;h,sat,v=col:ToHSV();draw();if not quiet then call(s.Callback,C.Color,C.Alpha)end end
                function C:SetAlpha(x)C.Alpha=x;draw()end
                return C.Finish()
            end
            local function plain(s,class,flag,props)
                local C={Settings=s or{},Class=class};local o=new("TextLabel",{Text=tostring(s and(s.Text or s.Name)or ""),TextWrapped=true,TextXAlignment=LEFT,Size=UDim2.fromScale(1,0),AutomaticSize=AUTO_Y,LayoutOrder=nextOrder(),Parent=body},{pad(2,4,2,4)});for k,v in pairs(props)do if k=="Weight"then o.FontFace=Font.new(FONT,v)else o[k]=v end end
                function C:UpdateName(v)local t=tostring(v);if o.Text~=t then o.Text=t end end
                function C:SetVisibility(v)o.Visible=v==true end
                C.Remove=function()o:Destroy()end;if flag then Lib.Options[flag]=C end;return expose(C)
            end
            function S:Header(s,flag)
                local text=tostring(s.Text or s.Name or "");if S.Title==text and order==0 then return{UpdateName=function(_,v)S:UpdateName(v)end,SetVisibility=function()end}end
                if S.Title==""and order==0 then setTitle(text);return{UpdateName=function(_,v)S:UpdateName(v)end,SetVisibility=function(_,v)head.Visible=v==true end}end
                return plain(s,"Header",flag,{TextSize=15,Weight=BOLD})
            end
            function S:Label(s,flag)local C=control({Name=s.Text or s.Name},"Label",flag,0);C.Settings=s;C.Finish();table.remove(index);return C end
            function S:SubLabel(s,flag)return plain(s,"SubLabel",flag,{TextSize=12,TextColor3=T.Dim})end
            function S:Paragraph(s,flag)local C=control({Name=s.Header or s.Title,Description=s.Body or s.Text},"Paragraph",flag,0);C.UpdateHeader=C.UpdateName;C.UpdateBody=C.UpdateDescription;C.Finish();table.remove(index);return C end
            local function gap(o)local C={};function C:Remove()o:Destroy()end;function C:SetVisibility(v)o.Visible=v==true end;return expose(C)end
            function S:Divider()return gap(rule({Size=UDim2.new(1,0,0,1),LayoutOrder=nextOrder(),Parent=body}))end
            function S:Spacer()return gap(new("Frame",{Size=UDim2.new(1,0,0,6),LayoutOrder=nextOrder(),Parent=body}))end
            function S:Section(x)x=x or{};S:Header({Text=x.Name or ""});return S end
            for _,kind in ipairs({"Input","Dropdown"})do local make=S[kind];S[kind]=function(...)local C=make(...);S.Rows[#S.Rows](not(twoCols and size.X-188>=520)and size.X-188>=430);return C end end
            table.insert(sections,S);expose(S);setTitle(o.Name);Tab.Fit();return S
        end
        Tab.Section=ui(Tab.Section);Tab.Select=ui(Tab.Select);table.insert(tabs,Tab);return Tab
    end
    local tabCount=0
    function W:TabGroup()local G={};function G:Tab(s)tabCount+=1;local t=makeTab(s or{},tabCount);if not current then t.Select()end;return t end;return expose(G)end
    rail:FindFirstChildOfClass("UIListLayout"):GetPropertyChangedSignal("AbsoluteContentSize"):Connect(ui(function()rail.CanvasSize=UDim2.fromOffset(0,math.ceil(rail.UIListLayout.AbsoluteContentSize.Y/scale)+8)end))

    -- Window commands
    function W:UpdateTitle(v)title.Text=tostring(v)end
    function W:SetAccent(c)T.Accent=c;for _,fn in ipairs(accents)do fn(c)end end
    function W:GetAccent()return T.Accent end
    function W:GetCurrentTab()return current and current.Name end
    function W:IsTabSelected(n)return shown and current~=nil and current.Name==tostring(n)end
    function W:SetKeybind(k)menuKey=k end
    function W:SetScale(v)manual=tonumber(v)and math.clamp(tonumber(v),0.4,1.6)or nil;shutPop();fit()end
    function W:GetScale()return scale end
    function W:SetSize(v)want=Vector2.new(v.X.Offset,v.Y.Offset);fit()end
    function W:GetSize()return root.Size end
    local showUser=true
    function W:SetUserInfoState(v)showUser=v==true;who.Text=showUser and P.DisplayName or "Hidden";avatar.Image=showUser and "rbxthumb://type=AvatarHeadShot&id="..P.UserId.."&w=150&h=150"or ""end
    function W:GetUserInfoState()return showUser end
    function W:SetTier(v)tier.Text=tostring(v or "")end
    local expires,tierName
    function W:SetKeyTimer(at,name)expires=tonumber(at);tierName=tostring(name or "Key")end
    function W:GetKeyTimer()return expires,tierName end
    for _,n in ipairs({"SetTheme","SetAcrylicBlurState","SetAcrylicTransparency"})do W[n]=function()end end
    function W:GetAcrylicBlurState()return false end
    function W:GetAcrylicTransparency()return 0 end

    -- Built-in settings tab: colour, size and menu key, remembered on this device for every hub.
    local prefsFile="Kromede/ui.json";local prefs={};pcall(function()if isfile(prefsFile)then prefs=HTTP:JSONDecode(readfile(prefsFile))end end);if type(prefs)~="table"then prefs={}end
    local function savePrefs()pcall(function()if not isfolder("Kromede")then makefolder("Kromede")end;writefile(prefsFile,HTTP:JSONEncode(prefs))end)end
    local settingsTab
    function W:GetSettingsTab()
        if settingsTab then return settingsTab end;settingsTab=makeTab({Name="UI Settings"},100000)
        local look=settingsTab:Section({Name="Appearance"});local pick
        pick=look:Colorpicker({Name="Accent Colour",Default=T.Accent,Callback=function(c)W:SetAccent(c);prefs.accent=c:ToHex();savePrefs()end})
        look:Slider({Name="Window Scale",Minimum=0.6,Maximum=1.4,Precision=2,Default=scale,onInputComplete=function(v)W:SetScale(v);prefs.scale=v;savePrefs()end})
        look:Keybind({Name="Menu Key",Default=menuKey,onBinded=function(k)if k and k.EnumType==Enum.KeyCode then menuKey=k;prefs.key=k.Name;savePrefs()end end})
        look:Button({Name="Reset Appearance",Callback=function()prefs={};savePrefs();pick:SetColor(Settings.Accent or DEFAULT_ACCENT,true);W:SetAccent(Settings.Accent or DEFAULT_ACCENT);W:SetScale(nil)end})
        return settingsTab
    end
    expose(W)
    if type(prefs.accent)=="string"then pcall(function()T.Accent=Color3.fromHex(prefs.accent)end)elseif not Settings.Accent then T.Accent=DEFAULT_ACCENT end
    manual=tonumber(prefs.scale);pcall(function()if prefs.key then menuKey=Enum.KeyCode[prefs.key]end end)
    W:SetAccent(T.Accent);W:SetUserInfoState(true);fit();on(gui:GetPropertyChangedSignal("AbsoluteSize"),function()shutPop();fit()end)
    if Settings.SettingsTab~=false then W:GetSettingsTab()end

    local frames,last=0,os.clock();on(RunService.Heartbeat,function()
        frames+=1;local now=os.clock();if now-last<1 then return end;local fps=math.floor(frames/(now-last)+0.5);frames,last=0,now
        if not shown then return end;local ok,ping=pcall(P.GetNetworkPing,P);stats.Text=("FPS %d     Ping %d ms     %s"):format(fps,ok and ping*1000 or 0,os.date("%H:%M"))
        if expires then local left=math.max(0,expires-os.time());tier.Text=tierName.."  "..(left>=86400 and("%dd %dh"):format(left//86400,left%86400//3600)or("%dh %dm"):format(left//3600,left%3600//60))end
    end)
    return W
end

-- Optional config files, for hubs that pass a flag to their controls.
local pack={Toggle=function(o)return o.State end,Slider=function(o)return o.Value end,Dropdown=function(o)return o.Value end,Input=function(o)return o.Text end,Colorpicker=function(o)return o.Color:ToHex()end,Keybind=function(o)return o.Bound and tostring(o.Bound)end}
local unpackers={Toggle=function(o,v)o:UpdateState(v)end,Slider=function(o,v)o:UpdateValue(v);call(o.Settings.Callback,o.Value)end,Dropdown=function(o,v)o:UpdateSelection(v)end,Input=function(o,v)o:UpdateText(v)end,Colorpicker=function(o,v)o:SetColor(Color3.fromHex(v))end,Keybind=function(o,v)local kind,name=v:match("Enum%.(%w+)%.(%w+)");o:Bind(Enum[kind][name])end}
local function path(name)return Lib.Folder.."/settings/"..name..".json"end
function Lib:SetFolder(v)Lib.Folder=v;local at="";for part in(v.."/settings"):gmatch("[^/]+")do at=at==""and part or at.."/"..part;if not isfolder(at)then makefolder(at)end end end
function Lib:SaveConfig(name)
    if not name then return false,"Please select a config file."end;Lib:SetFolder(Lib.Folder)
    local out={};for flag,o in pairs(Lib.Options)do if pack[o.Class]and not o.IgnoreConfig then out[flag]=pack[o.Class](o)end end;writefile(path(name),HTTP:JSONEncode(out));return true
end
function Lib:LoadConfig(name)
    if not name or not isfile(path(name))then return false,"Invalid file"end;local ok,data=pcall(function()return HTTP:JSONDecode(readfile(path(name)))end);if not ok or type(data)~="table"then return false,"Unable to decode JSON data."end
    for flag,v in pairs(data)do local o=Lib.Options[flag];if o and unpackers[o.Class]then local good,err=pcall(unpackers[o.Class],o,v);if not good then warn("KromedeUI config: "..flag..": "..tostring(err))end end end;return true
end
function Lib:RefreshConfigList()local out={};if isfolder(Lib.Folder.."/settings")then for _,f in ipairs(listfiles(Lib.Folder.."/settings"))do local n=f:match("([^/\\]+)%.json$");if n then table.insert(out,n)end end end;return out end
function Lib:LoadAutoLoadConfig()local f=Lib.Folder.."/settings/autoload.txt";if isfile(f)then return Lib:LoadConfig(readfile(f))end end
return Lib
end
return createKromedeUI
