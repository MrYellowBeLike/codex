local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "Meridian Opening"
gui.ResetOnSpawn = false
gui.DisplayOrder = 500
gui.ScreenInsets = Enum.ScreenInsets.None
gui.IgnoreGuiInset = true

local veil = Instance.new("Frame")
veil.Size = UDim2.fromScale(1,1)
veil.BackgroundColor3 = Color3.new()
veil.BorderSizePixel = 0
veil.Parent = gui

local title = Instance.new("TextLabel")
title.AnchorPoint = Vector2.new(.5,.5)
title.Position = UDim2.fromScale(.5,.49)
title.Size = UDim2.fromScale(.82,.11)
title.Text = "T H E   L A S T   E L E V A T O R"
title.TextColor3 = Color3.fromRGB(235,224,201)
title.Font = Enum.Font.Garamond
title.TextScaled = true
title.BackgroundTransparency = 1
title.TextTransparency = 1
title.Parent = veil
local limit = Instance.new("UITextSizeConstraint")
limit.MaxTextSize = 68
limit.Parent = title
local scale = Instance.new("UIScale")
scale.Parent = title
gui.Parent = player:WaitForChild("PlayerGui")
game:GetService("ReplicatedFirst"):RemoveDefaultLoadingScreen()

if not game:IsLoaded() then game.Loaded:Wait() end
local character = player.Character or player.CharacterAdded:Wait()
local root = character:WaitForChild("HumanoidRootPart",10)
if not root or root.Position.Z > 300 then gui:Destroy() return end
local function ease(t)
	t = math.clamp(t,0,1)
	return t*t*(3-2*t)
end
local elapsed = 0
local binding = "MeridianArrival"
-- Follow the live camera computed by Roblox each frame, including zoom and input.
RunService:BindToRenderStep(binding,Enum.RenderPriority.Camera.Value+10,function(dt)
	local camera = workspace.CurrentCamera
	if not camera then return end
	elapsed += math.min(dt,.1)
	local t = elapsed
	local alpha = ease((t-.38)/1.02)*(1-ease((t-2.03)/.85))
	title.TextTransparency = 1-alpha
	title.TextStrokeTransparency = 1-.64*alpha
	scale.Scale = .945+.08*ease(t/3)
	veil.BackgroundTransparency = .67*ease((t-.32)/1.85)+.33*ease((t-2.25)/1.48)
	local hotel=workspace:FindFirstChild("Meridian") and workspace.Meridian:FindFirstChild("Meridian Hotel")
	local desk=hotel and hotel:FindFirstChild("Reception counter")
	local shift=desk and desk.Position-Vector3.new(-31,3.43,29) or Vector3.zero
	local eye = shift+Vector3.new(-27.6,4.96,19.5+t*.46)
	local shot = CFrame.lookAt(eye,shift+Vector3.new(-30.8,5.63,27.7))
	local blend = ease((t-2.22)/1.53)
	camera.CFrame = shot:Lerp(camera.CFrame,blend)
	if t>=3.75 or not root.Parent or root.Position.Z>300 then
		RunService:UnbindFromRenderStep(binding)
		gui:Destroy()
	end
end)