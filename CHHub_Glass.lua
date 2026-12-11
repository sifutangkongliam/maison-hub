local BlekLib = loadstring(game:HttpGet("https://raw.githubusercontent.com/RobloxHackingProject/CHHub/main/lib/library.lua"))()

--Services / Locals
local runService = game:GetService("RunService")
local uis = game:GetService("UserInputService")
local players = game:GetService("Players")
local lp = players.LocalPlayer

--Keybind
BlekLib:SetUIBind(Enum.KeyCode.F)

local win = BlekLib:Create({
    Name = "CH Hub",
    StartupSound = {
        Toggle = false,
        SoundID = "rbxassetid://6958727243",
        TimePosition = 1
    }
})

--Tabs
local exploittab = win:Tab('Exploits')
local movementtab = win:Tab('Movement')
local esptab = win:Tab('Esp')
local teleporttab = win:Tab('Teleports')
local settings = win:Tab('Settings')
local credits = win:Tab('Credits')


--ExploitTab
exploittab:Toggle('Walk On Water', function(bool)
	local water = game.Workspace.WaterLevel
	if not bool then
		water.CanCollide = false
		water.Size = Vector3.new(10, 1, 10)
	else
		water.CanCollide = true
		water.Size = Vector3.new(1000, 1, 1000)
	end
end)

exploittab:Toggle('Solid Island', function(bool)
	for _, v in pairs(game.Workspace:GetDescendants()) do
		if v.Name == 'LowerRocks' then
			v.CanCollide = bool
		end
	end
end)

local farmEvent, oldPos
exploittab:Toggle('Autofarm', function(bool)
	if bool then
		oldPos = lp.Character.HumanoidRootPart.CFrame
		farmEvent = runService.RenderStepped:Connect(function()
			local chr = lp.Character
			if chr and chr:FindFirstChild("HumanoidRootPart") then
				chr.HumanoidRootPart.CFrame = CFrame.new(-278, 159, 342)
			end
		end)
	else
		if farmEvent then
			farmEvent:Disconnect()
			farmEvent = nil
		end
		if oldPos and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") then
			lp.Character.HumanoidRootPart.CFrame = oldPos
		end
	end
end)

exploittab:Button('Launch Rocket', function()
	pcall(function()
		fireclickdetector(game:GetService("Workspace").Structure["Launch Land"]["SPACESHIP!!"].Shuttle.IgnitionButton.ClickDetector)
		fireclickdetector(game:GetService("Workspace").Structure["Launch Land"].RocketStand.ConsoleLower.ReleaseButtonLower.ClickDetector)
		fireclickdetector(game:GetService("Workspace").Structure["Launch Land"].RocketStand.ConsoleUpper.ReleaseButtonUpper.ClickDetector)
		fireclickdetector(game:GetService("Workspace").Structure["Launch Land"].LoadingTower.Console.ReleaseEntryBridge.ClickDetector)
	end)
end)

exploittab:Button('Say Current Disaster', function()
	pcall(function()
		game:GetService("TextChatService").TextChannels.RBXGeneral:SendAsync(lp.Character.SurvivalTag.Value)
	end)
end)

exploittab:Slider('Gravity', 196, 0, 196, function(a)
	game.Workspace.Gravity = a
end)

exploittab:Button('Remove Sandstorm UI', function()
	pcall(function()
		lp.PlayerGui.SandStormGui:Destroy()
	end)
end)

exploittab:Button('Remove Blizzard UI', function()
	pcall(function()
		lp.PlayerGui.BlizzardGui:Destroy()
	end)
end)

exploittab:Button('Remove Ads', function()
	pcall(function()
		game:GetService("Workspace").BillboardAd:Destroy()
		game:GetService("Workspace").ForwardPortal:Destroy()
	end)
end)


--MovementTab
movementtab:Slider('WalkSpeed', 16, 16, 50, function(a)
	local chr = lp.Character
	if chr and chr:FindFirstChildOfClass("Humanoid") then
		chr:FindFirstChildOfClass("Humanoid").WalkSpeed = a
	end
end)

-- Fly (WASD to move, Space = up, LeftShift = down)
local flySpeed = 50
local flyConn, flyVelocity, flyGyro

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

movementtab:Toggle('Fly', function(bool)
	if not bool then
		stopFly()
		return
	end

	local chr = lp.Character
	local hrp = chr and chr:FindFirstChild("HumanoidRootPart")
	local hum = chr and chr:FindFirstChildOfClass("Humanoid")
	if not (hrp and hum) then return end

	stopFly()

	flyVelocity = Instance.new("BodyVelocity")
	flyVelocity.MaxForce = Vector3.new(9e9, 9e9, 9e9)
	flyVelocity.Velocity = Vector3.zero
	flyVelocity.Parent = hrp

	flyGyro = Instance.new("BodyGyro")
	flyGyro.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
	flyGyro.P = 9e4
	flyGyro.CFrame = hrp.CFrame
	flyGyro.Parent = hrp

	hum.PlatformStand = true

	flyConn = runService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		local dir = Vector3.zero

		if uis:IsKeyDown(Enum.KeyCode.W) then dir += cam.CFrame.LookVector end
		if uis:IsKeyDown(Enum.KeyCode.S) then dir -= cam.CFrame.LookVector end
		if uis:IsKeyDown(Enum.KeyCode.D) then dir += cam.CFrame.RightVector end
		if uis:IsKeyDown(Enum.KeyCode.A) then dir -= cam.CFrame.RightVector end
		if uis:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.new(0, 1, 0) end
		if uis:IsKeyDown(Enum.KeyCode.LeftShift) then dir -= Vector3.new(0, 1, 0) end

		if dir.Magnitude > 0 then
			flyVelocity.Velocity = dir.Unit * flySpeed
		else
			flyVelocity.Velocity = Vector3.zero
		end
		flyGyro.CFrame = cam.CFrame
	end)
end)

movementtab:Slider('Fly Speed', 50, 10, 150, function(a)
	flySpeed = a
end)

-- Infinite Jump
local jumpConn
movementtab:Toggle('Infinite Jump', function(bool)
	if bool then
		jumpConn = uis.JumpRequest:Connect(function()
			local chr = lp.Character
			local hum = chr and chr:FindFirstChildOfClass("Humanoid")
			if hum then
				hum:ChangeState(Enum.HumanoidStateType.Jumping)
			end
		end)
	else
		if jumpConn then
			jumpConn:Disconnect()
			jumpConn = nil
		end
	end
end)


--EspTab
local espConn
local function removeEsp()
	for _, v in pairs(players:GetPlayers()) do
		local chr = v.Character
		local esp = chr and chr:FindFirstChild("Lol")
		if esp then esp:Destroy() end
	end
end

esptab:Toggle('Player ESP', function(bool)
	if bool then
		espConn = runService.RenderStepped:Connect(function()
			for _, v in pairs(players:GetPlayers()) do
				local chr = v.Character
				if chr and not chr:FindFirstChild("Lol") then
					local esp = Instance.new("Highlight")
					esp.Name = "Lol"
					esp.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					esp.FillColor = Color3.fromRGB(0, 0, 255)
					esp.Parent = chr
				end
			end
		end)
	else
		if espConn then
			espConn:Disconnect()
			espConn = nil
		end
		removeEsp()
	end
end)


--TeleportTab
teleporttab:Button('Island', function()
	lp.Character.HumanoidRootPart.CFrame = CFrame.new(-108, 49, 0)
end)

teleporttab:Button('Tower', function()
	lp.Character.HumanoidRootPart.CFrame = CFrame.new(-264, 196, 288)
end)


--Settings
settings:Button('Destroy GUI', function()
	stopFly()
	if jumpConn then jumpConn:Disconnect() end
	if espConn then espConn:Disconnect() end
	if farmEvent then farmEvent:Disconnect() end
	removeEsp()
	win:Exit()
end)


--Credits
credits:Label('GUI Library made by:')
credits:Label('laderite / https://github.com/laderite')
credits:Label(' ')
credits:Label('Toggle GUI code by:')
credits:Label('TRHP / that one guy | joe123')
credits:Label(' ')
credits:Label('Fly + Infinite Jump update by:')
credits:Label('Gremory')
credits:Label(' ')
credits:Label('Special thank you to:')
credits:Label('My alternative personalities')
credits:Label(tostring(lp.Name) .. " / You :)")
