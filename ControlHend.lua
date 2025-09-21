-- HandsSystem (Script واحد فقط في ServerScriptService)
-- يسوي كل شيء: GUI + RemoteEvent + Hitbox + حركة

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- RemoteEvent مشترك
local remote = Instance.new("RemoteEvent")
remote.Name = "HandActionEvent"
remote.Parent = ReplicatedStorage

-- GUI يتوزع على اللاعبين
Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function()
		-- إنشاء GUI
		local gui = Instance.new("ScreenGui")
		gui.Name = "HandsGui"
		gui.ResetOnSpawn = false
		gui.Parent = player:WaitForChild("PlayerGui")

		local function makeBtn(side, posX)
			local btn = Instance.new("TextButton")
			btn.Name = side.."Button"
			btn.Size = UDim2.new(0,120,0,120)
			btn.Position = UDim2.new(posX,0,0.85,0)
			btn.AnchorPoint = Vector2.new(0.5,0.5)
			btn.Text = (side == "Right") and "يمين" or "يسار"
			btn.Font = Enum.Font.GothamBold
			btn.TextScaled = true
			btn.BackgroundColor3 = Color3.fromRGB(0,0,0)
			btn.BackgroundTransparency = 0.3
			btn.TextColor3 = Color3.fromRGB(255,255,255)
			btn.Parent = gui

			btn.MouseButton1Down:Connect(function()
				remote:FireServer("Press", side)
			end)
			btn.MouseButton1Up:Connect(function()
				remote:FireServer("Release", side)
			end)
		end

		makeBtn("Left",0.12)
		makeBtn("Right",0.88)
	end)
end)

-- بيانات اللاعبين
local playerData = {} -- { [player] = {LeftHitbox, RightHitbox, ActiveLeft, ActiveRight} }

-- الحصول على اليد
local function getHand(char, side)
	if side == "Right" then
		return char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	else
		return char:FindFirstChild("LeftHand") or char:FindFirstChild("Left Arm")
	end
end

-- إنشاء هتبوكس
local function makeHitbox(player, side)
	local hb = Instance.new("Part")
	hb.Size = Vector3.new(1,1,1)
	hb.Color = Color3.fromRGB(255,255,255)
	hb.Material = Enum.Material.SmoothPlastic
	hb.Anchored = true
	hb.CanCollide = false
	hb.Name = side.."_HandHitbox_"..player.Name
	hb.Parent = workspace

	hb.Touched:Connect(function(hit)
		local otherPlayer = Players:GetPlayerFromCharacter(hit.Parent)
		if otherPlayer and otherPlayer ~= player then
			print(player.Name.." ("..side..") لمس "..otherPlayer.Name)
		end
	end)

	return hb
end

-- استقبال أوامر من اللاعب
remote.OnServerEvent:Connect(function(player, action, side)
	if not player.Character then return end
	playerData[player] = playerData[player] or {ActiveLeft=false,ActiveRight=false}

	if action == "Press" then
		if side == "Right" and not playerData[player].RightHitbox then
			playerData[player].RightHitbox = makeHitbox(player,"Right")
			playerData[player].ActiveRight = true
		elseif side == "Left" and not playerData[player].LeftHitbox then
			playerData[player].LeftHitbox = makeHitbox(player,"Left")
			playerData[player].ActiveLeft = true
		end
	elseif action == "Release" then
		if side == "Right" and playerData[player].RightHitbox then
			playerData[player].RightHitbox:Destroy()
			playerData[player].RightHitbox = nil
			playerData[player].ActiveRight = false
		elseif side == "Left" and playerData[player].LeftHitbox then
			playerData[player].LeftHitbox:Destroy()
			playerData[player].LeftHitbox = nil
			playerData[player].ActiveLeft = false
		end
	end
end)

-- تحديث مواقع الهتبوكس
RunService.Heartbeat:Connect(function()
	for player, data in pairs(playerData) do
		local char = player.Character
		if char then
			if data.ActiveRight and data.RightHitbox then
				local hand = getHand(char,"Right")
				if hand then
					data.RightHitbox.CFrame = hand.CFrame * CFrame.new(0,0,-1)
				end
			end
			if data.ActiveLeft and data.LeftHitbox then
				local hand = getHand(char,"Left")
				if hand then
					data.LeftHitbox.CFrame = hand.CFrame * CFrame.new(0,0,-1)
				end
			end
		end
	end
end)

-- تنظيف عند خروج اللاعب
Players.PlayerRemoving:Connect(function(player)
	if playerData[player] then
		if playerData[player].RightHitbox then playerData[player].RightHitbox:Destroy() end
		if playerData[player].LeftHitbox then playerData[player].LeftHitbox:Destroy() end
	end
	playerData[player] = nil
end)
