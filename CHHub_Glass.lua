--[[
	Gremory Glass Hub  v1.3.0
	Features: Fly, Infinite Jump, WalkSpeed, custom hide key
	UI: liquid glass, sidebar tabs, animations
]]

local VERSION = "1.3.0"
local TOGGLE_KEY = Enum.KeyCode.F
local UPDATE_URL = "https://raw.githubusercontent.com/sifutangkongliam/maison-hub/main/CHHub_Glass.lua"
local autoUpdate = true

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local lp = Players.LocalPlayer

-- Remove the previous copy if the script is executed again
if getgenv and getgenv().GremoryGlassCleanup then
	pcall(getgenv().GremoryGlassCleanup)
end

local connections = {}
local function bind(conn)
	table.insert(connections, conn)
	return conn
end

----------------------------------------------------------------
-- UI helpers
----------------------------------------------------------------
local function new(class, props, children)
	local inst = Instance.new(class)
	local parent = props.Parent
	props.Parent = nil
	for k, v in pairs(props) do
		inst[k] = v
	end
	for _, c in ipairs(children or {}) do
		c.Parent = inst
	end
	inst.Parent = parent
	return inst
end

local function tween(obj, props, t, style, dir)
	local tw = TweenService:Create(
		obj,
		TweenInfo.new(t or 0.18, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
		props
	)
	tw:Play()
	return tw
end

-- Frosted / liquid glass look. Returns the rim gradient (used for the shimmer).
local function glass(frame, radius, baseTransparency)
	frame.BackgroundColor3 = Color3.fromRGB(235, 242, 255)
	frame.BackgroundTransparency = baseTransparency or 0.84
	frame.BorderSizePixel = 0

	new("UICorner", { CornerRadius = UDim.new(0, radius), Parent = frame })

	new("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 200, 255)),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.0),
			NumberSequenceKeypoint.new(0.5, 0.25),
			NumberSequenceKeypoint.new(1, 0.1),
		}),
		Rotation = 35,
		Parent = frame,
	})

	local stroke = new("UIStroke", {
		Color = Color3.new(1, 1, 1),
		Thickness = 1.2,
		Transparency = 0.2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = frame,
	})

	return new("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(0.5, 0.85),
			NumberSequenceKeypoint.new(1, 0.2),
		}),
		Rotation = 45,
		Parent = stroke,
	})
end

local function label(props)
	local base = {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextStrokeTransparency = 0.85,
		TextStrokeColor3 = Color3.fromRGB(20, 30, 60),
	}
	for k, v in pairs(props) do
		base[k] = v
	end
	return new("TextLabel", base)
end

-- Row brightens slightly when the mouse is over it
local function hoverable(frame, normal, hover)
	bind(frame.MouseEnter:Connect(function()
		tween(frame, { BackgroundTransparency = hover }, 0.15)
	end))
	bind(frame.MouseLeave:Connect(function()
		tween(frame, { BackgroundTransparency = normal }, 0.2)
	end))
end

-- Button shrinks a little while pressed
local function pressable(btn)
	local scale = new("UIScale", { Scale = 1, Parent = btn })
	bind(btn.MouseButton1Down:Connect(function()
		tween(scale, { Scale = 0.92 }, 0.1)
	end))
	bind(btn.MouseButton1Up:Connect(function()
		tween(scale, { Scale = 1 }, 0.25, Enum.EasingStyle.Back)
	end))
	bind(btn.MouseLeave:Connect(function()
		tween(scale, { Scale = 1 }, 0.15)
	end))
end

----------------------------------------------------------------
-- Window
----------------------------------------------------------------
local guiParent = (gethui and gethui()) or lp:WaitForChild("PlayerGui")

local gui = new("ScreenGui", {
	Name = "GremoryGlass",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = guiParent,
})

local blur = new("BlurEffect", { Name = "GremoryBlur", Size = 14, Enabled = false, Parent = Lighting })

-- CanvasGroup lets the whole window fade in and out together
local main = new("CanvasGroup", {
	Name = "Main",
	Size = UDim2.new(0, 500, 0, 330),
	Position = UDim2.new(0.5, -250, 0.5, -165),
	GroupTransparency = 1,
	Visible = false,
	Parent = gui,
})
local rimGradient = glass(main, 22, 0.72)
local mainScale = new("UIScale", { Scale = 0.9, Parent = main })

-- Slowly rotating rim light gives the "liquid" shimmer
local rimRotation = 45
bind(RunService.RenderStepped:Connect(function(dt)
	if main.Visible then
		rimRotation = (rimRotation + dt * 20) % 360
		rimGradient.Rotation = rimRotation
	end
end))

-- Title bar (drag handle)
local topbar = new("Frame", {
	Size = UDim2.new(1, 0, 0, 48),
	BackgroundTransparency = 1,
	Parent = main,
})
label({
	Text = "Gremory Hub",
	Font = Enum.Font.GothamBold,
	TextSize = 17,
	Position = UDim2.new(0, 18, 0, 0),
	Size = UDim2.new(1, -100, 1, 0),
	Parent = topbar,
})

local function topButton(text, xOffset)
	local b = new("TextButton", {
		Text = text,
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		TextColor3 = Color3.new(1, 1, 1),
		AutoButtonColor = false,
		Size = UDim2.new(0, 28, 0, 28),
		Position = UDim2.new(1, xOffset, 0.5, -14),
		Parent = topbar,
	})
	glass(b, 14, 0.84)
	pressable(b)
	hoverable(b, 0.84, 0.7)
	return b
end
local closeBtn = topButton("×", -40)
local hideBtn = topButton("–", -74)

local dragging, dragStart, startPos
bind(topbar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = main.Position
	end
end))
bind(UIS.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local d = input.Position - dragStart
		main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
	end
end))
bind(UIS.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end))

----------------------------------------------------------------
-- Sidebar column (tabs) + page area
----------------------------------------------------------------
local sidebar = new("Frame", {
	Position = UDim2.new(0, 12, 0, 52),
	Size = UDim2.new(0, 120, 1, -64),
	Parent = main,
})
glass(sidebar, 16, 0.88)

local highlight = new("Frame", {
	Size = UDim2.new(1, -16, 0, 36),
	Position = UDim2.new(0, 8, 0, 8),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 0.65,
	BorderSizePixel = 0,
	ZIndex = 1,
	Parent = sidebar,
})
new("UICorner", { CornerRadius = UDim.new(0, 12), Parent = highlight })
new("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.5, Thickness = 1, Parent = highlight })

label({
	Text = "v" .. VERSION,
	TextSize = 11,
	TextTransparency = 0.35,
	TextXAlignment = Enum.TextXAlignment.Center,
	Position = UDim2.new(0, 0, 1, -24),
	Size = UDim2.new(1, 0, 0, 18),
	Parent = sidebar,
})

local pageArea = new("Frame", {
	Position = UDim2.new(0, 144, 0, 52),
	Size = UDim2.new(1, -156, 1, -64),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
	Parent = main,
})

local tabs = {}
local currentTab

local function selectTab(tab)
	if currentTab == tab then return end
	local old = currentTab
	currentTab = tab

	tween(highlight, { Position = UDim2.new(0, 8, 0, 8 + (tab.index - 1) * 42) }, 0.3, Enum.EasingStyle.Back)

	for _, t in ipairs(tabs) do
		tween(t.button, { TextTransparency = (t == tab) and 0 or 0.4 }, 0.2)
	end

	if old then
		tween(old.group, { GroupTransparency = 1 }, 0.12)
		task.delay(0.12, function()
			if currentTab ~= old then
				old.group.Visible = false
			end
		end)
	end

	tab.group.Visible = true
	tab.group.GroupTransparency = 1
	tab.group.Position = UDim2.new(0, 0, 0, 14)
	tween(tab.group, { GroupTransparency = 0, Position = UDim2.new(0, 0, 0, 0) }, 0.3)
end

local function createTab(name)
	local index = #tabs + 1

	local btn = new("TextButton", {
		Text = name,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		TextColor3 = Color3.new(1, 1, 1),
		TextTransparency = 0.4,
		TextStrokeTransparency = 0.85,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Size = UDim2.new(1, -16, 0, 36),
		Position = UDim2.new(0, 8, 0, 8 + (index - 1) * 42),
		ZIndex = 2,
		Parent = sidebar,
	})

	local group = new("CanvasGroup", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = pageArea,
	})

	local scroll = new("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Color3.new(1, 1, 1),
		ScrollBarImageTransparency = 0.4,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = group,
	})
	new("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 4), Parent = scroll })
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8), Parent = scroll })

	local tab = { name = name, index = index, button = btn, group = group, page = scroll, order = 0 }
	table.insert(tabs, tab)

	bind(btn.MouseButton1Click:Connect(function()
		selectTab(tab)
	end))
	bind(btn.MouseEnter:Connect(function()
		if currentTab ~= tab then
			tween(btn, { TextTransparency = 0.15 }, 0.15)
		end
	end))
	bind(btn.MouseLeave:Connect(function()
		if currentTab ~= tab then
			tween(btn, { TextTransparency = 0.4 }, 0.15)
		end
	end))

	return tab
end

local function nextOrder(tab)
	tab.order = tab.order + 1
	return tab.order
end

----------------------------------------------------------------
-- Controls
----------------------------------------------------------------
local function addSection(tab, text)
	label({
		Text = string.upper(text),
		TextSize = 11,
		TextTransparency = 0.25,
		Size = UDim2.new(1, 0, 0, 16),
		LayoutOrder = nextOrder(tab),
		Parent = tab.page,
	})
end

local function addInfo(tab, text, size, transparency)
	label({
		Text = text,
		TextSize = size or 13,
		TextTransparency = transparency or 0.1,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, (size or 13) + 8),
		LayoutOrder = nextOrder(tab),
		Parent = tab.page,
	})
end

local function addToggle(tab, text, callback)
	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, 42),
		LayoutOrder = nextOrder(tab),
		Parent = tab.page,
	})
	glass(row, 14, 0.84)
	hoverable(row, 0.84, 0.76)

	label({
		Text = text,
		Position = UDim2.new(0, 14, 0, 0),
		Size = UDim2.new(1, -80, 1, 0),
		Parent = row,
	})

	local track = new("TextButton", {
		Text = "",
		AutoButtonColor = false,
		Size = UDim2.new(0, 44, 0, 24),
		Position = UDim2.new(1, -58, 0.5, -12),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.7,
		BorderSizePixel = 0,
		Parent = row,
	})
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = track })
	new("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.45, Thickness = 1, Parent = track })

	local knob = new("Frame", {
		Size = UDim2.new(0, 18, 0, 18),
		Position = UDim2.new(0, 3, 0.5, -9),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = track,
	})
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = knob })

	local state = false
	local api = {}

	function api.Set(v, silent)
		state = v
		if v then
			tween(track, { BackgroundColor3 = Color3.fromRGB(110, 200, 255), BackgroundTransparency = 0.15 }, 0.25)
			tween(knob, { Position = UDim2.new(1, -21, 0.5, -9) }, 0.3, Enum.EasingStyle.Back)
		else
			tween(track, { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.7 }, 0.25)
			tween(knob, { Position = UDim2.new(0, 3, 0.5, -9) }, 0.3, Enum.EasingStyle.Back)
		end
		if not silent then
			pcall(callback, v)
		end
	end

	function api.Get()
		return state
	end

	bind(track.MouseButton1Click:Connect(function()
		api.Set(not state)
	end))

	return api
end

local function addSlider(tab, text, default, min, max, callback)
	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, 58),
		LayoutOrder = nextOrder(tab),
		Parent = tab.page,
	})
	glass(row, 14, 0.84)
	hoverable(row, 0.84, 0.76)

	label({
		Text = text,
		Position = UDim2.new(0, 14, 0, 6),
		Size = UDim2.new(0.6, 0, 0, 22),
		Parent = row,
	})
	local valueLabel = label({
		Text = tostring(default),
		TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.new(0.5, -14, 0, 22),
		Parent = row,
	})

	local track = new("TextButton", {
		Text = "",
		AutoButtonColor = false,
		Size = UDim2.new(1, -28, 0, 8),
		Position = UDim2.new(0, 14, 0, 38),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.7,
		BorderSizePixel = 0,
		Parent = row,
	})
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = track })

	local startRel = (default - min) / (max - min)

	local fill = new("Frame", {
		Size = UDim2.new(startRel, 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(110, 200, 255),
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Parent = track,
	})
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = fill })

	local knob = new("Frame", {
		Size = UDim2.new(0, 14, 0, 14),
		Position = UDim2.new(startRel, -7, 0.5, -7),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = track,
	})
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = knob })
	local knobScale = new("UIScale", { Scale = 1, Parent = knob })

	local sliding = false
	local function update(x)
		local rel = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		local v = math.floor(min + (max - min) * rel + 0.5)
		fill.Size = UDim2.new(rel, 0, 1, 0)
		knob.Position = UDim2.new(rel, -7, 0.5, -7)
		valueLabel.Text = tostring(v)
		pcall(callback, v)
	end

	bind(track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			sliding = true
			tween(knobScale, { Scale = 1.35 }, 0.15, Enum.EasingStyle.Back)
			update(input.Position.X)
		end
	end))
	bind(UIS.InputChanged:Connect(function(input)
		if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			update(input.Position.X)
		end
	end))
	bind(UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if sliding then
				sliding = false
				tween(knobScale, { Scale = 1 }, 0.2)
			end
		end
	end))
end

local listeningForKey = false

local function addKeybind(tab, text, default, onChange)
	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, 42),
		LayoutOrder = nextOrder(tab),
		Parent = tab.page,
	})
	glass(row, 14, 0.84)
	hoverable(row, 0.84, 0.76)

	label({
		Text = text,
		Position = UDim2.new(0, 14, 0, 0),
		Size = UDim2.new(1, -130, 1, 0),
		Parent = row,
	})

	local current = default
	local btn = new("TextButton", {
		Text = current.Name,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = Color3.new(1, 1, 1),
		AutoButtonColor = false,
		Size = UDim2.new(0, 100, 0, 26),
		Position = UDim2.new(1, -112, 0.5, -13),
		Parent = row,
	})
	glass(btn, 13, 0.84)
	pressable(btn)

	bind(btn.MouseButton1Click:Connect(function()
		listeningForKey = true
		btn.Text = "Press a key..."
	end))

	bind(UIS.InputBegan:Connect(function(input)
		if not listeningForKey then return end
		if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		if input.KeyCode ~= Enum.KeyCode.Escape then
			current = input.KeyCode
			pcall(onChange, current)
		end
		btn.Text = current.Name
		-- clear after this frame so the same key press does not also trigger the hide handler
		task.defer(function()
			listeningForKey = false
		end)
	end))
end

----------------------------------------------------------------
-- Feature: Fly  (WASD = move, Space = up, LeftShift = down)
----------------------------------------------------------------
local flySpeed = 50
local flyConn, flyVelocity, flyGyro
local flyToggle

local function stopFly()
	if flyConn then
		flyConn:Disconnect()
		flyConn = nil
	end
	if flyVelocity then
		flyVelocity:Destroy()
		flyVelocity = nil
	end
	if flyGyro then
		flyGyro:Destroy()
		flyGyro = nil
	end
	local chr = lp.Character
	local hum = chr and chr:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.PlatformStand = false
	end
end

local function startFly()
	local chr = lp.Character
	local hrp = chr and chr:FindFirstChild("HumanoidRootPart")
	local hum = chr and chr:FindFirstChildOfClass("Humanoid")
	if not (hrp and hum) then
		if flyToggle then flyToggle.Set(false, true) end
		return
	end

	stopFly()

	flyVelocity = Instance.new("BodyVelocity")
	flyVelocity.MaxForce = Vector3.new(9e9, 9e9, 9e9)
	flyVelocity.Velocity = Vector3.new(0, 0, 0)
	flyVelocity.Parent = hrp

	flyGyro = Instance.new("BodyGyro")
	flyGyro.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
	flyGyro.P = 9e4
	flyGyro.CFrame = hrp.CFrame
	flyGyro.Parent = hrp

	hum.PlatformStand = true

	flyConn = RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		local dir = Vector3.new(0, 0, 0)

		if UIS:IsKeyDown(Enum.KeyCode.W) then dir = dir + cam.CFrame.LookVector end
		if UIS:IsKeyDown(Enum.KeyCode.S) then dir = dir - cam.CFrame.LookVector end
		if UIS:IsKeyDown(Enum.KeyCode.D) then dir = dir + cam.CFrame.RightVector end
		if UIS:IsKeyDown(Enum.KeyCode.A) then dir = dir - cam.CFrame.RightVector end
		if UIS:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, 1, 0) end
		if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then dir = dir - Vector3.new(0, 1, 0) end

		-- Touch / joystick fallback (flat movement only)
		if dir.Magnitude == 0 and hum.MoveDirection.Magnitude > 0 then
			dir = hum.MoveDirection
		end

		flyVelocity.Velocity = dir.Magnitude > 0 and dir.Unit * flySpeed or Vector3.new(0, 0, 0)
		flyGyro.CFrame = cam.CFrame
	end)
end

----------------------------------------------------------------
-- Feature: Infinite Jump
----------------------------------------------------------------
local jumpConn
local function setInfiniteJump(on)
	if on then
		if jumpConn then return end
		jumpConn = UIS.JumpRequest:Connect(function()
			local chr = lp.Character
			local hum = chr and chr:FindFirstChildOfClass("Humanoid")
			if hum then
				hum:ChangeState(Enum.HumanoidStateType.Jumping)
			end
		end)
	elseif jumpConn then
		jumpConn:Disconnect()
		jumpConn = nil
	end
end

----------------------------------------------------------------
-- Feature: WalkSpeed
----------------------------------------------------------------
local walkSpeed = 32
local originalSpeed = 16
local walkConn

local function setWalkSpeed(on)
	if walkConn then
		walkConn:Disconnect()
		walkConn = nil
	end

	local chr = lp.Character
	local hum = chr and chr:FindFirstChildOfClass("Humanoid")

	if on then
		if hum then
			originalSpeed = hum.WalkSpeed
		end
		-- re-apply every frame in case the game resets it
		walkConn = RunService.Heartbeat:Connect(function()
			local c = lp.Character
			local h = c and c:FindFirstChildOfClass("Humanoid")
			if h then
				h.WalkSpeed = walkSpeed
			end
		end)
	elseif hum then
		hum.WalkSpeed = originalSpeed
	end
end

----------------------------------------------------------------
-- Build menu
----------------------------------------------------------------
local movementTab = createTab("Movement")
local settingsTab = createTab("Settings")
local aboutTab = createTab("About")

-- Movement
addSection(movementTab, "Flight")
flyToggle = addToggle(movementTab, "Fly", function(on)
	if on then
		startFly()
	else
		stopFly()
	end
end)
addSlider(movementTab, "Fly Speed", flySpeed, 10, 150, function(v)
	flySpeed = v
end)

addSection(movementTab, "Ground")
addToggle(movementTab, "Infinite Jump", setInfiniteJump)
addToggle(movementTab, "WalkSpeed", setWalkSpeed)
addSlider(movementTab, "Walk Speed Value", walkSpeed, 16, 150, function(v)
	walkSpeed = v
end)

-- Settings
local isOpen = false
local blurToggle

addSection(settingsTab, "Interface")
blurToggle = addToggle(settingsTab, "Glass Blur", function(on)
	blur.Enabled = on and isOpen
end)

local updateToggle = addToggle(settingsTab, "Auto Update", function(on)
	autoUpdate = on
end)
updateToggle.Set(true, true)

local hintLabel
addKeybind(settingsTab, "Hide UI Key", TOGGLE_KEY, function(key)
	TOGGLE_KEY = key
	if hintLabel then
		hintLabel.Text = "Press " .. TOGGLE_KEY.Name .. " to hide or show the menu."
	end
end)

hintLabel = label({
	Text = "Press " .. TOGGLE_KEY.Name .. " to hide or show the menu.",
	TextSize = 12,
	TextTransparency = 0.3,
	TextWrapped = true,
	Size = UDim2.new(1, 0, 0, 20),
	LayoutOrder = nextOrder(settingsTab),
	Parent = settingsTab.page,
})

-- About
addSection(aboutTab, "Gremory Hub")
addInfo(aboutTab, "Made by Gremory", 15, 0)
addInfo(aboutTab, "Version " .. VERSION, 13, 0.2)
addInfo(aboutTab, "Fly, Infinite Jump and WalkSpeed with a liquid glass menu.", 12, 0.3)

----------------------------------------------------------------
-- Open / close animation + floating button
----------------------------------------------------------------
local openToken = 0
local function setOpen(open)
	openToken = openToken + 1
	local token = openToken
	isOpen = open
	blur.Enabled = blurToggle.Get() and open

	if open then
		main.Visible = true
		tween(mainScale, { Scale = 1 }, 0.35, Enum.EasingStyle.Back)
		tween(main, { GroupTransparency = 0 }, 0.25)
	else
		tween(mainScale, { Scale = 0.9 }, 0.2)
		tween(main, { GroupTransparency = 1 }, 0.2)
		task.delay(0.22, function()
			if token == openToken then
				main.Visible = false
			end
		end)
	end
end

-- Small round button so the menu can always be reopened (works on mobile too)
local fab = new("TextButton", {
	Text = "G",
	Font = Enum.Font.GothamBold,
	TextSize = 16,
	TextColor3 = Color3.new(1, 1, 1),
	AutoButtonColor = false,
	Size = UDim2.new(0, 38, 0, 38),
	Position = UDim2.new(0, 12, 0.5, -19),
	Parent = gui,
})
glass(fab, 19, 0.7)
pressable(fab)
hoverable(fab, 0.7, 0.55)
bind(fab.MouseButton1Click:Connect(function()
	setOpen(not isOpen)
end))

bind(hideBtn.MouseButton1Click:Connect(function()
	setOpen(false)
end))

bind(UIS.InputBegan:Connect(function(input, processed)
	if processed or listeningForKey then return end
	if input.KeyCode == TOGGLE_KEY then
		setOpen(not isOpen)
	end
end))

bind(lp.CharacterAdded:Connect(function()
	stopFly()
	flyToggle.Set(false, true)
end))

local function cleanup()
	stopFly()
	setInfiniteJump(false)
	setWalkSpeed(false)
	for _, c in ipairs(connections) do
		pcall(function() c:Disconnect() end)
	end
	connections = {}
	pcall(function() blur:Destroy() end)
	pcall(function() gui:Destroy() end)
end

bind(closeBtn.MouseButton1Click:Connect(cleanup))

if getgenv then
	getgenv().GremoryGlassCleanup = cleanup
end

-- Start on the first tab and play the opening animation
selectTab(movementTab)
setOpen(true)

----------------------------------------------------------------
-- Auto update: checks GitHub every minute and reloads when the version changes
----------------------------------------------------------------
task.spawn(function()
	while gui.Parent do
		task.wait(60)
		if autoUpdate and gui.Parent then
			local ok, src = pcall(function()
				return game:HttpGet(UPDATE_URL .. "?t=" .. tostring(os.time()))
			end)
			if ok and type(src) == "string" then
				local v = src:match('local VERSION = "([^"]+)"')
				if v and v ~= VERSION then
					local fn = loadstring(src)
					if fn then
						cleanup()
						fn()
					end
					return
				end
			end
		end
	end
end)
