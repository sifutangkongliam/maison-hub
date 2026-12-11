--[[
	Gremory Glass Hub
	Features: Fly, Infinite Jump, WalkSpeed, custom hide key
	UI: custom liquid-glass style (no external library)
]]

local VERSION = "1.1.0"
local TOGGLE_KEY = Enum.KeyCode.F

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

local function tween(obj, props, t)
	TweenService:Create(obj, TweenInfo.new(t or 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

-- Frosted / liquid glass look: translucent fill, soft sheen, bright rim
local function glass(frame, radius, strong)
	frame.BackgroundColor3 = Color3.fromRGB(235, 242, 255)
	frame.BackgroundTransparency = strong and 0.72 or 0.84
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
	new("UIGradient", {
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

local main = new("Frame", {
	Name = "Main",
	Size = UDim2.new(0, 320, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	Position = UDim2.new(0.5, -160, 0.5, -150),
	Parent = gui,
})
glass(main, 22, true)
new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = main })

-- Title bar (drag handle)
local topbar = new("Frame", {
	Size = UDim2.new(1, 0, 0, 48),
	BackgroundTransparency = 1,
	LayoutOrder = 1,
	Parent = main,
})
label({
	Text = "Gremory Hub",
	Font = Enum.Font.GothamBold,
	TextSize = 17,
	Position = UDim2.new(0, 18, 0, 0),
	Size = UDim2.new(1, -70, 1, 0),
	Parent = topbar,
})

local closeBtn = new("TextButton", {
	Text = "×",
	Font = Enum.Font.GothamBold,
	TextSize = 20,
	TextColor3 = Color3.new(1, 1, 1),
	AutoButtonColor = false,
	Size = UDim2.new(0, 28, 0, 28),
	Position = UDim2.new(1, -40, 0.5, -14),
	Parent = topbar,
})
glass(closeBtn, 14, false)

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

-- Content area
local content = new("Frame", {
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
	LayoutOrder = 2,
	Parent = main,
})
new("UIPadding", {
	PaddingLeft = UDim.new(0, 14),
	PaddingRight = UDim.new(0, 14),
	PaddingBottom = UDim.new(0, 14),
	Parent = content,
})
new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8), Parent = content })

local order = 0
local function nextOrder()
	order = order + 1
	return order
end

local function addSection(text)
	label({
		Text = string.upper(text),
		TextSize = 11,
		TextTransparency = 0.25,
		Size = UDim2.new(1, 0, 0, 16),
		LayoutOrder = nextOrder(),
		Parent = content,
	})
end

local function addToggle(text, callback)
	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, 42),
		LayoutOrder = nextOrder(),
		Parent = content,
	})
	glass(row, 14, false)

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
			tween(track, { BackgroundColor3 = Color3.fromRGB(110, 200, 255), BackgroundTransparency = 0.15 })
			tween(knob, { Position = UDim2.new(1, -21, 0.5, -9) })
		else
			tween(track, { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.7 })
			tween(knob, { Position = UDim2.new(0, 3, 0.5, -9) })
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

local function addSlider(text, default, min, max, callback)
	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, 58),
		LayoutOrder = nextOrder(),
		Parent = content,
	})
	glass(row, 14, false)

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

	local fill = new("Frame", {
		Size = UDim2.new((default - min) / (max - min), 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(110, 200, 255),
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Parent = track,
	})
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = fill })

	local sliding = false
	local function update(x)
		local rel = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		local v = math.floor(min + (max - min) * rel + 0.5)
		fill.Size = UDim2.new(rel, 0, 1, 0)
		valueLabel.Text = tostring(v)
		pcall(callback, v)
	end

	bind(track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			sliding = true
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
			sliding = false
		end
	end))
end

local listeningForKey = false

local function addKeybind(text, default, onChange)
	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, 42),
		LayoutOrder = nextOrder(),
		Parent = content,
	})
	glass(row, 14, false)

	label({
		Text = text,
		Position = UDim2.new(0, 14, 0, 0),
		Size = UDim2.new(1, -120, 1, 0),
		Parent = row,
	})

	local current = default
	local btn = new("TextButton", {
		Text = current.Name,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = Color3.new(1, 1, 1),
		AutoButtonColor = false,
		Size = UDim2.new(0, 84, 0, 26),
		Position = UDim2.new(1, -98, 0.5, -13),
		Parent = row,
	})
	glass(btn, 13, false)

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
addSection("Movement")

flyToggle = addToggle("Fly", function(on)
	if on then
		startFly()
	else
		stopFly()
	end
end)

addSlider("Fly Speed", flySpeed, 10, 150, function(v)
	flySpeed = v
end)

addToggle("Infinite Jump", setInfiniteJump)

addToggle("WalkSpeed", setWalkSpeed)

addSlider("Walk Speed Value", walkSpeed, 16, 150, function(v)
	walkSpeed = v
end)

addSection("Interface")

local blurToggle = addToggle("Glass Blur", function(on)
	blur.Enabled = on and main.Visible
end)

local footer

local function footerText()
	return "Made by Gremory  •  v" .. VERSION .. "  •  " .. TOGGLE_KEY.Name .. " to hide"
end

addKeybind("Hide UI Key", TOGGLE_KEY, function(key)
	TOGGLE_KEY = key
	if footer then
		footer.Text = footerText()
	end
end)

footer = label({
	Text = footerText(),
	TextSize = 11,
	TextTransparency = 0.3,
	TextXAlignment = Enum.TextXAlignment.Center,
	Size = UDim2.new(1, 0, 0, 20),
	LayoutOrder = nextOrder(),
	Parent = content,
})

----------------------------------------------------------------
-- Show / hide, respawn, cleanup
----------------------------------------------------------------
bind(UIS.InputBegan:Connect(function(input, processed)
	if processed or listeningForKey then return end
	if input.KeyCode == TOGGLE_KEY then
		main.Visible = not main.Visible
		blur.Enabled = blurToggle.Get() and main.Visible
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
