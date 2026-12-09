-- AoT Auto Farm (bản FREE: farm + Auto Refill + chém remote + Thunder Spear + Auto Retry)
-- DxZHub | by duonnezVietNam
-- Không hỗ trợ Raid / Wave: vào Raid hoặc Wave script sẽ tự kick ("Script không hỗ trợ Raid hoặc Wave").
-- Farm: bay tới titan gần nhất rồi đưa qua đưa lại xuyên qua nape + giữ Space + auto M1
-- Multi Hit: bay thẳng lên cao hơn đầu titan Config.Height stud, gom nape về đó rồi chém
-- Vũ khí: Auto / Blade / Thunder Spear | Kiểu farm: Safe Farm / Safe Multi Farm / Farm (remote)
-- Auto Refill: gas = tới trạm Refill rồi remote, thay kiếm = giữ R (Safe) hoặc remote

local AutoFarm = true
local AutoRetry = true
local AutoReload = true
local MultiHit = false
local Noclip = true   -- noclip khi bay
local AutoSkip = true
local MultiHitCount = 9  -- số nape gom tối đa (1-9)

local Config = {
	NapeScale = 0.5,    -- nhân với size gốc của nape (nhỏ lại khi < 1)
	Height = 300,       -- nape cao hơn đầu titan bao nhiêu stud
	Speed = 500,        -- tốc độ bay (stud/giây)
	SwingSpeed = 1000,  -- tốc độ qua lại (cố định, đã bỏ slider)
	ClickDelay = 0.01,  -- giây giữa mỗi lần M1
	ClickRange = 60,    -- trong khoảng cách này mới auto M1
	ClickX = 0.97,      -- vị trí bấm M1 theo chiều ngang màn hình (0 = trái, 1 = phải): sát mép phải
	ClickY = 0.03,      -- vị trí bấm M1 theo chiều dọc màn hình (0 = trên, 1 = dưới): sát mép trên
	AwakeningSlot = 1,  -- ô skill thức tỉnh (đã bỏ slider, sửa số này nếu cần)
	SkipKey = Enum.KeyCode.E, -- phím bấm khi thấy nút Skip / Bỏ qua
	HeadName = "Head",  -- tên part đầu của titan
	TargetTimeout = 0.1, -- đứng đánh 1 con quá số giây này mà đếm không tăng thì bỏ qua (0 = tắt)
	TargetSkip = 0,     -- số giây bỏ qua con đó (0 = chém tiếp tới khi đếm tăng)

	-- Đưa qua đưa lại (Farm và Multi Hit)
	Swing = 5,                           -- biên độ qua lại (cố định, đã bỏ slider)
	MultiHitAxis = Vector3.new(1, 0, 0), -- hướng bay qua lại
	-- MultiHitPoint = Vector3.new(x, y, z), -- bỏ comment để cố định điểm gom (mặc định: ngay trên chỗ bạn đứng, cao hơn đầu titan Config.Height)

	-- bộ đếm nhiệm vụ: để trống = tự dò, hoặc ghi path trong PlayerGui nếu tự dò sai
	MissionPath = "",

	-- thanh máu boss raid: để trống = tự dò (nhãn có chữ "titan" nằm giữa phía trên màn hình),
	-- hoặc ghi path trong PlayerGui nếu tự dò sai
	BossBarPath = "",
}

-- v2: farm remote / thunder spear / refill
Config.RemoteHeight = 10         -- bay cao hơn nape bao nhiêu stud khi farm remote (server thường bắt phải ở gần)
Config.RemoteRange = 45          -- khoảng cách (3D) tối đa tới nape để gửi remote đánh
Config.RemoteTargetTimeout = 8   -- đánh 1 con quá số giây mà chưa chết thì bỏ qua 5 giây
Config.RemoteSlashGap = 0.9      -- giây giữa 2 lần Slash (blade, remote)
Config.StartDelay = 0            -- giây chờ trước khi Start (auto tạo mission/raid), 0 = bắt đầu luôn
Config.SpearGap = 1              -- giây giữa 2 lần bắn thunder spear
Config.RefillAnimWait = 2.5      -- Safe Refill: chờ tối đa bấy nhiêu giây (tính từ lúc bấm R) thấy animation thay kiếm, không thấy thì đổi sang Auto Refill cho cả ván
Config.RegisterMode = "new"      -- "new" = (nape, 200-240, 0.25-0.65) | "old" = (nape, 625-850). Đổi nếu server không nhận
Config.RefillArrive = 6          -- chế độ Fly: tới cách trạm bấy nhiêu stud thì coi là đến
Config.AutoDetectMission = false -- true = tự dò bộ đếm nhiệm vụ bằng cách quét cả PlayerGui (nặng); mặc định tắt, đếm kill theo titan biến mất

if workspace:FindFirstChild("AUTO_FARM_DOUBLE_EXECUTE_CHECK") then
	error("ATTEMPT TO EXECUTE THIS SCRIPT 2+ TIMES")
end

local block = Instance.new("Part")
block.Name = "AUTO_FARM_DOUBLE_EXECUTE_CHECK"
block.Anchored = true
block.CanCollide = false
block.Transparency = 0.5
block.Parent = workspace

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local VIM = game:GetService("VirtualInputManager")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")
local VirtualUser = game:GetService("VirtualUser")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- remote của game
local RS = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local getRemote, postRemote
pcall(function()
	local rem = RS:WaitForChild("Assets", 10):WaitForChild("Remotes", 10)
	getRemote = rem:WaitForChild("GET", 10)
	postRemote = rem:WaitForChild("POST", 10)
end)
local LOBBY_PLACE = 14916516914

-- chế độ hiện tại (tính từ dropdown + vũ khí nhận diện)
local Mode = { weapon = "Blades", remote = false, modifyNapes = true, scriptUrl = "https://dx21hubfree.kemmc312.workers.dev/" }
Mode.fx = { WeaponMode = { Value = "Blade" }, FarmMode = { Value = "Farm" }, MultiSpearSlider = { Value = 4 }, MultiHitCountSlider = { Value = 9 } }
local syncMode, runRefillNow   -- gán ở phần dưới
local reloadPin = nil          -- CFrame giữ nhân vật đứng yên khi thay kiếm / nạp gas (chống rơi)

local gatherPoint = nil   -- điểm gom nape (Multi Hit)
local gatherXZ = nil      -- X/Z chỗ đứng lúc bật Multi Hit (bay thẳng lên từ đây)
local reloading = false   -- đang nạp blade
local Stats = { Kills = 0, LastKillAt = os.clock() }
local Recovery = { Blocked = false }    -- ragdoll / chết: farm tạm dừng khi true

-- ===== thống kê titan (bản fix): theo màn (Stage) + cả phiên (Session) =====
local Stage = {
	killedModels = 0,    -- kill đếm theo titan trong map (chết / biến mất, mỗi con tính 1 lần)
	peakAlive = 0,       -- số titan nhiều nhất thấy cùng lúc trong màn
	sawBoss = false,
	locked = false,      -- true khi đang ở màn thưởng (không tính kill)
	startedAt = os.clock(), endedAt = nil, final = nil,
	lastCur = nil, lastMax = nil,    -- x/y cuối cùng đọc được từ bộ đếm nhiệm vụ
	seenAt = nil, announced = false,
}
local Session = { stages = 0, kills = 0, startedAt = os.clock() }
local TitanInfo = { alive = 0, bosses = 0 }
local knownModels = {}                                   -- titan thấy ở lần quét trước
local counted = setmetatable({}, { __mode = "k" })       -- titan đã tính kill (tránh đếm 2 lần)

local function registerKill(model)
	if model then
		if counted[model] then return end
		counted[model] = true
	end
	Stage.killedModels += 1
	Stats.LastKillAt = os.clock()
end

local function resetStage()
	counted = setmetatable({}, { __mode = "k" })
	for m in pairs(knownModels) do counted[m] = true end  -- titan cũ biến mất sau này không tính vào màn mới
	knownModels = {}
	Stage.killedModels, Stage.peakAlive, Stage.sawBoss = 0, 0, false
	Stage.startedAt, Stage.endedAt, Stage.final = os.clock(), nil, nil
	Stage.lastCur, Stage.lastMax = nil, nil
	Stage.seenAt, Stage.announced = nil, false
	Mode.refillForceRemote = false -- ván mới: Safe Refill được thử lại từ đầu
end

-- titan chết: máu từng > 0 rồi về <= 0, hoặc model đã biến mất
local function refreshDeath(info)
	if info.dead then return true end
	local model = info.model
	local gone = (not model) or (not model.Parent)
	local died = false
	local hum = info.hum
	if hum and hum.Parent then
		if hum.Health > 0 then
			info.hpSeen = true
		elseif info.hpSeen then
			died = true
		end
	end
	if gone or died then
		info.dead = true
		if not Stage.locked then registerKill(model) end
		return true
	end
	return false
end

local function fmtTime(sec)
	sec = math.max(0, math.floor((sec or 0) + 0.5))
	local h, m, s = math.floor(sec / 3600), math.floor(sec % 3600 / 60), sec % 60
	if h > 0 then return ("%dh %02dm %02ds"):format(h, m, s) end
	return ("%dm %02ds"):format(m, s)
end

local function findPath(root, names)
	local cur = root
	for _, n in ipairs(names) do
		cur = cur and cur:FindFirstChild(n)
	end
	return cur
end

------------------------------------------------------------------ nhân vật
local char, hrp
local function refreshChar()
	local chars = workspace:FindFirstChild("Characters")
	local c = (chars and chars:FindFirstChild(player.Name)) or player.Character
	local h = c and c:FindFirstChild("HumanoidRootPart")
	if not h then return false end
	char, hrp = c, h
	return true
end

------------------------------------------------------------------ UI (Obsidian)
local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
local Library = loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()
local Options = Library.Options
local Toggles = Library.Toggles
local function tog(name) return Toggles[name] and Toggles[name].Value end
local sendWebhook, dumpRewards, scanReport, TitanLabel, SessionLabel   -- gán ở phần dưới

-- dùng để loại label của chính UI khỏi bộ dò bộ đếm nhiệm vụ
local ScreenGui = Library.ScreenGui or Instance.new("ScreenGui")

local Window = Library:CreateWindow({
	Title = "DxZHub",
	Footer = "by duonnezVietNam",
	Center = true,
	AutoShow = true,
	Resizable = true,
	ShowCustomCursor = true,
})

-- ngôn ngữ UI (Tiếng Việt / English): đổi xong chạy lại script (toggle/slider/dropdown đổi ngay)
local LANG_FILE = "DxZHub_lang.txt"
local LANG = "vi"
pcall(function() if isfile and readfile and isfile(LANG_FILE) and readfile(LANG_FILE) == "en" then LANG = "en" end end)
local EN_TEXT = {
	["Auto nâng gear"] = "Auto upgrade gear",
	["Bật autoload ở Config"] = "Enable autoload in Config",
	["Chạy nhanh"] = "Speed",
	["Chỉnh số"] = "Numbers",
	["Chống kẹt"] = "Anti-stuck",
	["Cách tới trạm"] = "Station move",
	["Di chuyển"] = "Movement",
	["Dump UI thưởng"] = "Dump rewards UI",
	["Dừng M1 khi mở menu"] = "Pause M1 in menu",
	["Gửi thử"] = "Test",
	["Khoá animation"] = "Lock animation",
	["Kiểu farm"] = "Farm mode",
	["Kẹt sau (phút)"] = "Stuck after (min)",
	["Link raw script"] = "Raw script link",
	["Link webhook"] = "Webhook URL",
	["Lưu autoexec"] = "Save autoexec",
	["Lực nhảy"] = "Jump power",
	["Ngôn ngữ"] = "Language",
	["Nhảy cao"] = "High jump",
	["Refill dự phòng"] = "Refill fallback",
	["Safe Multi cần Kengo/Canfi"] = "Safe Multi needs Kengo/Canfi",
	["Skill người"] = "Human skills",
	["Thức tỉnh"] = "Awakening",
	["Tiện ích"] = "Utility",
	["Tên file script"] = "Script file name",
	["Tầm chém"] = "Slash range",
	["Tốc độ bay"] = "Fly speed",
	["Tốc độ chạy"] = "Walk speed",
	["Tự chỉnh số thương"] = "Auto spear count",
	["Tự lưu autoexec"] = "Auto save autoexec",
	["Tự ẩn UI"] = "Auto hide UI",
	["Vũ khí"] = "Weapon",
	["Độ cao"] = "Height",
	["Ẩn tên"] = "Hide name",
}
local function T(x) if LANG == "en" then return EN_TEXT[x] or x end return x end

local Tabs = {
	Main = Window:AddTab(T("Auto Farm"), "house"),
	Webhook = Window:AddTab(T("Webhook"), "bell"),
	Config = Window:AddTab("Config", "save"),
	Settings = Window:AddTab("Settings", "settings"),
}

local function setVis(obj, v)
	if not obj then return end
	if type(obj.SetVisible) == "function" then
		pcall(obj.SetVisible, obj, v)
	else
		pcall(function() obj.Visible = v end)
	end
end

local function resync()
	task.spawn(function()
		if syncMode then syncMode() end
	end)
end

local FarmGroup = Tabs.Main:AddLeftGroupbox("Farm")
local ConfigGroup = Tabs.Main:AddRightGroupbox(T("Chỉnh số"))
local UtilGroup = Tabs.Main:AddRightGroupbox(T("Tiện ích"))

FarmGroup:AddToggle("AutoFarmToggle", { Text = T("Auto Farm"), Default = AutoFarm })
Toggles.AutoFarmToggle:OnChanged(function() AutoFarm = Toggles.AutoFarmToggle.Value end)

FarmGroup:AddSlider("RemoteRangeSlider", {
	Text = T("Tầm chém"),
	Default = 300,
	Min = 1, Max = 5000, Rounding = 0,
})

FarmGroup:AddSlider("MultiRemoteSlider", {
	Text = T("Multi Hit remote"),
	Default = 5,
	Min = 1, Max = 20, Rounding = 0,
})

FarmGroup:AddToggle("AutoSkipToggle", { Text = T("Auto Skip"), Default = AutoSkip })
Toggles.AutoSkipToggle:OnChanged(function() AutoSkip = Toggles.AutoSkipToggle.Value end)

FarmGroup:AddToggle("PauseM1WhenUI", {
	Text = T("Dừng M1 khi mở menu"),
	Default = true,
})
FarmGroup:AddToggle("NoclipToggle", { Text = T("Noclip"), Default = Noclip })
Toggles.NoclipToggle:OnChanged(function() Noclip = Toggles.NoclipToggle.Value end)

FarmGroup:AddToggle("AutoReloadToggle", { Text = T("Auto Refill"), Default = AutoReload })
Toggles.AutoReloadToggle:OnChanged(function() AutoReload = Toggles.AutoReloadToggle.Value end)

FarmGroup:AddDropdown("RefillMove", {
	Text = T("Cách tới trạm"),
	Values = { "Tele", "Fly" },
	Default = 1,
})

FarmGroup:AddToggle("RefillAnimFallback", {
	Text = T("Refill dự phòng"),
	Default = true,
})

FarmGroup:AddToggle("AutoRetryToggle", { Text = T("Auto Retry"), Default = AutoRetry })
Toggles.AutoRetryToggle:OnChanged(function() AutoRetry = Toggles.AutoRetryToggle.Value end)

ConfigGroup:AddSlider("HeightSlider", {
	Text = T("Độ cao"),
	Default = math.clamp(Config.Height, 1, 1000),
	Min = 1, Max = 1000, Rounding = 0,
})
Options.HeightSlider:OnChanged(function()
	Config.Height = Options.HeightSlider.Value
	gatherPoint = nil
end)

ConfigGroup:AddSlider("SpeedSlider", {
	Text = T("Tốc độ bay"),
	Default = math.clamp(Config.Speed, 1, 1000),
	Min = 1, Max = 1000, Rounding = 0,
})
Options.SpeedSlider:OnChanged(function() Config.Speed = Options.SpeedSlider.Value end)

-- 3 nút
UtilGroup:AddButton({
	Text = T("Refill"),
	Func = function()
		if runRefillNow then task.spawn(runRefillNow) end
	end,
})

UtilGroup:AddButton({
	Text = "Return Lobby",
	Func = function()
		task.spawn(function()
			if getRemote then
				pcall(function() getRemote:InvokeServer("Functions", "Teleport", "Lobby") end)
			end
			pcall(function() TeleportService:Teleport(LOBBY_PLACE, player) end)
		end)
	end,
})

UtilGroup:AddButton({
	Text = "Check Shadow Ban",
	Func = function()
		local bl = player:GetAttribute("Blacklisted") == true
		local ex = player:GetAttribute("Exploiter") == true
		local banned = bl or ex
		Library:Notify({
			Title = "Shadow Ban",
			Description = banned and "Bị shadow ban ✅" or "Không shadow ban ❌",
			Time = 6,
		})
	end,
})

-- Combat: skill, chống kẹt
local CombatGroup = Tabs.Main:AddLeftGroupbox("Skill")
local SafeGroup = Tabs.Main:AddRightGroupbox(T("Chống kẹt"))

CombatGroup:AddToggle("HumanSkills", { Text = T("Skill người"), Default = true })
CombatGroup:AddToggle("Awakening", { Text = T("Thức tỉnh"), Default = false })

SafeGroup:AddToggle("Watchdog", { Text = T("Chống kẹt"), Default = true })
SafeGroup:AddSlider("NoKillMin", { Text = T("Kẹt sau (phút)"), Default = 5, Min = 1, Max = 1000, Rounding = 0 })

-- Webhook
;(function() -- Auto nâng gear (lobby) + Auto Execute: cột phải tab Webhook
local UpGroup = Tabs.Webhook:AddRightGroupbox("Gear")
UpGroup:AddToggle("AutoUpgradeLobby", { Text = T("Auto nâng gear"), Default = false })
UpGroup:AddToggle("AutoExecute", { Text = T("Auto Execute"), Default = false })
	local VIMg = game:GetService("VirtualInputManager")
	local GuiSvc = game:GetService("GuiService")
	local P_GEARUP = { "Interface", "Gear_Up", "Mission", "Main", "Interact" }
	local P_EQUIP = { "Interface", "Topbar", "Main", "Categories", "Equipment", "Interact" }
	local P_ALL = { "Interface", "Equipment", "Stats", "All" }

	local function shown(o)
		local cur = o
		while cur and cur ~= playerGui do
			if cur:IsA("GuiObject") and not cur.Visible then return false end
			if cur:IsA("ScreenGui") and not cur.Enabled then return false end
			cur = cur.Parent
		end
		return true
	end

	-- bấm: bắn mọi signal của nút (đã thử ngon ở nút Retry), không được thì chạm giả vào giữa nút
	local function press(btn)
		local fired = false
		if typeof(firesignal) == "function" then
			for _, sig in ipairs({ "MouseButton1Click", "Activated", "MouseButton1Down", "MouseButton1Up" }) do
				if pcall(function() firesignal(btn[sig]) end) then fired = true end
			end
		end
		if not fired then
			local sg = btn:FindFirstAncestorWhichIsA("ScreenGui")
			local dy = (sg and sg.IgnoreGuiInset) and 0 or GuiSvc:GetGuiInset().Y
			local p = btn.AbsolutePosition + btn.AbsoluteSize / 2
			VIMg:SendMouseButtonEvent(p.X, p.Y + dy, 0, true, game, 1)
			task.wait(0.05)
			VIMg:SendMouseButtonEvent(p.X, p.Y + dy, 0, false, game, 1)
		end
	end

	-- thông báo thiếu vàng (tiếng Anh "not enough gold" / "insufficient gold" hoặc tiếng Việt "không đủ vàng")
	local function isGoldMsg(txt)
		local t = txt:lower()
		if t:find("gold", 1, true) and (t:find("enough", 1, true) or t:find("insufficient", 1, true) or t:find("afford", 1, true)) then
			return true
		end
		return t:find("vàng", 1, true) ~= nil and (t:find("không đủ", 1, true) ~= nil or t:find("thiếu", 1, true) ~= nil)
	end

	-- quét toàn bộ PlayerGui: nặng, chỉ dùng 1 lần lúc bắt đầu + dự phòng thưa (2s/lần)
	local function goldLabels()
		local set = {}
		for i, d in ipairs(playerGui:GetDescendants()) do
			if i % 1500 == 0 then task.wait() end
			if d:IsA("TextLabel") and d.Text ~= "" and isGoldMsg((d.Text:gsub("<[^>]*>", ""))) and shown(d) then
				set[d] = true
			end
		end
		return set
	end

	local function say(t) Library:Notify({ Title = "Nâng cấp gear", Description = t, Time = 4 }) end

	-- ở Mission / Raid: không tạo vòng lặp, không quét gì cả (đỡ lag)
	if game.PlaceId == LOBBY_PLACE then
		local cooldownUntil = 0
		task.spawn(function()
			while true do
				task.wait(1)
				local tg = Toggles.AutoUpgradeLobby
				if not (tg and tg.Value) or os.clock() < cooldownUntil then continue end
				pcall(function()
					-- 1) có nút Gear_Up không
					if not findPath(playerGui, P_GEARUP) then
						cooldownUntil = os.clock() + 3
						return
					end

					-- 2) chưa thấy nút All thì bấm Topbar > Equipment để mở bảng, đợi nút All hiện (tối đa 2.5s)
					local all = findPath(playerGui, P_ALL)
					if not (all and shown(all)) then
						local eq = findPath(playerGui, P_EQUIP)
						if not eq then
							say("Không thấy nút Equipment trên thanh trên")
							cooldownUntil = os.clock() + 10
							return
						end
						press(eq)
						local t0 = os.clock()
						repeat
							task.wait(0.2)
							all = findPath(playerGui, P_ALL)
						until (all and shown(all)) or os.clock() - t0 > 2.5
						if not (all and shown(all)) then
							cooldownUntil = os.clock() + 1 -- vòng sau bấm lại Equipment
							return
						end
					end

					-- 3) bấm All liên tục tới khi báo không đủ vàng
					-- phát hiện bằng event (nhãn mới / đổi chữ) thay vì quét PlayerGui mỗi 0.25s
					local goldHit = false
					local function watch(d)
						local function chk()
							if d.Text ~= "" and isGoldMsg((d.Text:gsub("<[^>]*>", ""))) and shown(d) then goldHit = true end
						end
						chk()
						d:GetPropertyChangedSignal("Text"):Connect(chk)
					end
					local conn = playerGui.DescendantAdded:Connect(function(d)
						if d:IsA("TextLabel") then task.defer(watch, d) end
					end)

					local prev = goldLabels()
					local t0, lastScan = os.clock(), os.clock()
					local noGold = false
					while tg.Value and game.PlaceId == LOBBY_PLACE and os.clock() - t0 < 90 do
						press(all)
						task.wait(0.25)
						if goldHit then noGold = true break end
						if os.clock() - lastScan >= 2 then -- dự phòng: nhãn tái sử dụng, event không bắn
							lastScan = os.clock()
							local cur = goldLabels()
							for lbl in pairs(cur) do
								if not prev[lbl] then noGold = true end
							end
							if noGold then break end
							prev = cur
						end
						all = findPath(playerGui, P_ALL)
						if not (all and shown(all)) then break end -- bảng đã đóng: vòng ngoài mở lại
					end
					conn:Disconnect()
					if noGold then
						say("Không đủ vàng - dừng nâng cấp")
						cooldownUntil = os.clock() + 60
					end
				end)
			end
		end)
	end

end)()

local WebhookGroup = Tabs.Webhook:AddLeftGroupbox("Discord Webhook")
WebhookGroup:AddToggle("WebhookOn", { Text = T("Webhook"), Default = false })
WebhookGroup:AddToggle("WebhookPing", { Text = T("Ping Mythical"), Default = false })
WebhookGroup:AddToggle("WebhookHideName", { Text = T("Ẩn tên"), Default = false })
WebhookGroup:AddInput("WebhookUrl", {
	Default = "",
	Text = T("Link webhook"),
	Placeholder = "https://discord.com/api/webhooks/...",
})
WebhookGroup:AddButton({ Text = T("Gửi thử"), Func = function() if sendWebhook then sendWebhook(true) end end })
WebhookGroup:AddButton({ Text = T("Dump UI thưởng"), Func = function() if dumpRewards then dumpRewards() end end })

-- Settings: di chuyển + anti afk
local MoveGroup = Tabs.Settings:AddLeftGroupbox(T("Di chuyển"))
MoveGroup:AddToggle("SpeedOn", { Text = T("Chạy nhanh"), Default = false })
MoveGroup:AddSlider("SpeedVal", { Text = T("Tốc độ chạy"), Default = 50, Min = 16, Max = 300, Rounding = 0 })
MoveGroup:AddToggle("JumpOn", { Text = T("Nhảy cao"), Default = false })
MoveGroup:AddSlider("JumpVal", { Text = T("Lực nhảy"), Default = 100, Min = 50, Max = 500, Rounding = 0 })
MoveGroup:AddToggle("AntiAFK", { Text = "Anti AFK", Default = true })
MoveGroup:AddToggle("AutoHideUI", { Text = T("Tự ẩn UI"), Default = true })
MoveGroup:AddDropdown("Language", { Text = T("Ngôn ngữ"), Values = { "Tiếng Việt", "English" }, Default = LANG == "en" and 2 or 1 })
Options.Language:OnChanged(function()
	local want = Options.Language.Value == "English" and "en" or "vi"
	if want == LANG then return end
	pcall(function() if writefile then writefile(LANG_FILE, want) end end)
	LANG = want
	local back = {}
	for vi, en in pairs(EN_TEXT) do back[en] = vi end
	for _, set in ipairs({ Toggles, Options }) do
		for _, obj in pairs(set) do
			pcall(function()
				local cur = obj.Text
				if type(cur) == "string" and obj.SetText then obj:SetText(T(back[cur] or cur)) end
			end)
		end
	end
	pcall(function() Library:Notify({ Title = "Language", Description = want == "en" and "English applied (buttons/tabs: re-execute)" or "Đã đổi (nút/tab: chạy lại script)", Time = 5 }) end)
end)

FarmGroup:AddLabel("Menu toggle"):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu keybind" })
Library.ToggleKeybind = Options.MenuKeybind

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind", "Language" })
ThemeManager:SetFolder("DxZHub")
SaveManager:SetFolder("DxZHub")
SaveManager:BuildConfigSection(Tabs.Config)
ThemeManager:ApplyToTab(Tabs.Settings)
ThemeManager:ApplyTheme("Jester")
SaveManager:LoadAutoloadConfig()

Library:OnUnload(function()
	AutoFarm, AutoRetry, AutoReload, MultiHit, Noclip, AutoSkip = false, false, false, false, false, false
	pcall(function() RunService:UnbindFromRenderStep("AoTFullLook") end)
end)

-- ===== Auto bam YES ("Are you still playing?") + rejoin khi hien chu do sau Retry (luon bat) =====
do
	local function shown(o)
		local cur = o
		while cur and cur ~= playerGui do
			if cur:IsA("GuiObject") and not cur.Visible then return false end
			if cur:IsA("LayerCollector") and not cur.Enabled then return false end
			cur = cur.Parent
		end
		return true
	end
	local function textOf(o)
		if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then return o.Text end
	end
	local function scanPrompt()
		local ask, confirm
		for _, o in ipairs(playerGui:GetDescendants()) do
			local t = textOf(o)
			if t and #t < 80 then
				local l = t:lower()
				if l:find("still playing", 1, true) and shown(o) then
					if l:find("confirm", 1, true) then confirm = confirm or o else ask = ask or o end
				end
			end
		end
		return ask, confirm
	end
	local function clickGui(o)
		local done = false
		if typeof(getconnections) == "function" then
			for _, sig in ipairs({ "MouseButton1Click", "Activated", "MouseButton1Down", "MouseButton1Up" }) do
				pcall(function()
					if o[sig] then
						for _, c in ipairs(getconnections(o[sig])) do
							pcall(function() c:Fire() end)
							done = true
						end
					end
				end)
			end
		end
		if not done and typeof(firesignal) == "function" and o:IsA("GuiButton") then
			pcall(function() firesignal(o.MouseButton1Click) end)
		end
		pcall(function()
			local c = o.AbsolutePosition + o.AbsoluteSize / 2
			local inset = GuiService:GetGuiInset()
			VIM:SendMouseButtonEvent(c.X, c.Y + inset.Y, 0, true, game, 0)
			task.wait(0.05)
			VIM:SendMouseButtonEvent(c.X, c.Y + inset.Y, 0, false, game, 0)
		end)
	end
	local function findYes(ask)
		local root = ask
		for _ = 1, 5 do
			root = root.Parent
			if not root or root == playerGui then break end
			for _, o in ipairs(root:GetDescendants()) do
				local t = textOf(o)
				if t and (t:gsub("%s", "")):upper() == "YES" and shown(o) then
					local b = o
					for _ = 1, 4 do
						if b:IsA("GuiButton") then break end
						if b.Parent and b.Parent:IsA("GuiObject") then b = b.Parent end
					end
					return b
				end
			end
		end
	end
	local rejoining = false
	task.spawn(function()
		while not (Library and Library.Unloaded) do
			pcall(function()
				local ask, confirm = scanPrompt()
				if confirm and not rejoining and Mode.lastRetryAt and os.clock() - Mode.lastRetryAt < 120 then
					rejoining = true
					print("[DxZ AFK] thay chu do sau Retry -> rejoin")
					pcall(function() TeleportService:Teleport(game.PlaceId, player) end)
					task.delay(10, function() rejoining = false end)
				elseif ask then
					local y = findYes(ask)
					if y then
						print("[DxZ AFK] bam YES")
						clickGui(y)
					end
				end
			end)
			task.wait(2)
		end
	end)
end


------------------------------------------------------------------ input ảo
-- điểm click an toàn: không nằm trên nút / UI tương tác nào (menu, setting, UI hub) nên M1 ảo không bấm nhầm menu
local CoreGuiSvc = game:GetService("CoreGui")
local safePt = nil
local SAFE_CANDIDATES = { { 0.5, 0.45 }, { 0.3, 0.5 }, { 0.7, 0.4 }, { 0.5, 0.75 }, { 0.12, 0.45 }, { 0.88, 0.55 } }

local function pointBlocked(x, y, vp)
	local inset = GuiService:GetGuiInset()
	for _, yy in ipairs({ y, y - inset.Y }) do
		for _, root in ipairs({ playerGui, CoreGuiSvc }) do
			local ok, objs = pcall(function() return root:GetGuiObjectsAtPosition(x, yy) end)
			if ok and objs then
				for _, o in ipairs(objs) do
					if o:IsA("GuiButton") then return true end
					-- khung Active nhỏ hơn 80% màn hình (khung toàn màn hình trong suốt thì bỏ qua)
					if o:IsA("GuiObject") and o.Active and o.AbsoluteSize.X < vp.X * 0.8 and o.AbsoluteSize.Y < vp.Y * 0.8 then return true end
				end
			end
		end
	end
	return false
end

local function clickPoint()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(600, 400)
	if safePt and not pointBlocked(safePt.X, safePt.Y, vp) then return safePt end
	local first = Vector2.new(vp.X * Config.ClickX, vp.Y * Config.ClickY)
	if not pointBlocked(first.X, first.Y, vp) then safePt = first return first end
	for _, c in ipairs(SAFE_CANDIDATES) do
		local p = Vector2.new(vp.X * c[1], vp.Y * c[2])
		if not pointBlocked(p.X, p.Y, vp) then safePt = p return p end
	end
	safePt = first
	return first
end

local function click()
	-- chuột ảo: không chạy khi menu hub mở (để chỉnh setting), và chỉ click ở chỗ không có UI
	if Toggles.PauseM1WhenUI and Toggles.PauseM1WhenUI.Value and Library.Toggled then return end
	local p = clickPoint()
	VIM:SendMouseButtonEvent(p.X, p.Y, 0, true, game, 1)
	VIM:SendMouseButtonEvent(p.X, p.Y, 0, false, game, 1)
end

local spaceHeld = false
local function setSpace(state)
	if spaceHeld == state then return end
	spaceHeld = state
	VIM:SendKeyEvent(state, Enum.KeyCode.Space, false, game)
end

------------------------------------------------------------------ nape
local data = {}      -- nape -> {model, head, size, scale, dead, skipUntil}
local napeList = {}
local currentTarget, engagedSince = nil, nil

-- phá weld + neo nape (chỉ dùng cho Safe Farm / Safe Multi Farm)
local function prepNape(o, info)
	if info.modified then return end
	info.modified = true
	local weld = o:FindFirstChild("Nape")
	if weld then weld:Destroy() end
	for _, c in ipairs(o:GetChildren()) do
		if c:IsA("Weld") or c:IsA("WeldConstraint") or c:IsA("Motor6D") then c:Destroy() end
	end
	o.Anchored = true
	o.Transparency = 1
end

local getMatchType
do
-- loại ván hiện tại: workspace attribute "Type" (Missions / Raids / Waves), không có thì hỏi server (Data Copy) tối đa 15s/lần
local matchType, matchTypeAt, matchTypeBusy = nil, 0, false
getMatchType = function()
	local t = workspace:GetAttribute("Type")
	if t then return t end
	if getRemote and not matchTypeBusy and os.clock() - matchTypeAt > 15 then
		matchTypeBusy, matchTypeAt = true, os.clock()
		task.spawn(function()
			local ok, d = pcall(function() return getRemote:InvokeServer("Data", "Copy") end)
			if ok and type(d) == "table" and type(d.Map) == "table" then matchType = d.Map.Type else matchType = nil end
			matchTypeBusy = false
		end)
	end
	return matchType
end
end -- do (matchType)

-- bản free không hỗ trợ Raid / Wave: vào là kick
do
	local kicking = false
	task.spawn(function()
		local hits = 0
		while not kicking do
			task.wait(1)
			local ok, t = pcall(getMatchType)
			local low = ok and tostring(t or ""):lower() or ""
			if low:find("raid", 1, true) or low:find("wave", 1, true) then hits += 1 else hits = 0 end
			if hits >= 2 then
				kicking = true
				AutoFarm, AutoRetry = false, false
				pcall(function() player:Kick("Script không hỗ trợ Raid hoặc Wave") end)
			end
		end
	end)
end
local function scanNapes()
	local titans = workspace:FindFirstChild("Titans")
	if not titans then
		napeList = {}
		data = {}
		knownModels = {}
		TitanInfo.alive, TitanInfo.bosses = 0, 0
		return
	end

	local list, alive, seenModels = {}, {}, {}
	-- [lean] chỉ đi qua con của Titans và Hitboxes.Hit (thay vì GetDescendants cả cây titan: rất nặng khi nhiều titan)
	for _, model in ipairs(titans:GetChildren()) do
		local hitboxes = model:FindFirstChild("Hitboxes")
		local hit = hitboxes and hitboxes:FindFirstChild("Hit")
		if hit then
			local boss = model:GetAttribute("Shifter") ~= nil
			do
				for _, o in ipairs(hit:GetChildren()) do
					if o:IsA("BasePart") then
						local isNape = o.Name == "Nape"
						-- chi (tay/chân/mắt) chỉ dùng cho boss raid
						if isNape or boss then
							alive[o] = true
							seenModels[model] = true
							if not data[o] then
								data[o] = {
									modified = false,
									model = model,
									head = model:FindFirstChild(Config.HeadName, true),
									hum = model:FindFirstChildOfClass("Humanoid"),
									size = o.Size,
									scale = nil,
									dead = false,
									skipUntil = nil,
									boss = boss,
									limb = (not isNape) and true or false,
								}
								if Mode.modifyNapes then prepNape(o, data[o]) end
							end
							table.insert(list, o)
						end
					end
				end
			end
		end
	end
	for n in pairs(data) do
		if not alive[n] then data[n] = nil end
	end

	-- đếm titan còn sống (bỏ con đã chết nhưng chưa biến mất khỏi folder)
	local aliveModels, nAlive, nBoss = {}, 0, 0
	for _, o in ipairs(list) do
		local info = data[o]
		if info and info.model and not aliveModels[info.model] then
			if not info.hum or not info.hum.Parent then
				info.hum = info.model:FindFirstChildOfClass("Humanoid")
			end
			if not refreshDeath(info) then
				aliveModels[info.model] = true
				nAlive += 1
				if info.boss then nBoss += 1 end
			end
		end
	end
	TitanInfo.alive, TitanInfo.bosses = nAlive, nBoss
	if nAlive > Stage.peakAlive then Stage.peakAlive = nAlive end
	if nBoss > 0 then Stage.sawBoss = true end

	-- titan biến mất khỏi folder = 1 kill (mỗi con chỉ tính 1 lần; đang ở màn thưởng thì không tính)
	if not Stage.locked then
		for m in pairs(knownModels) do
			if not seenModels[m] then registerKill(m) end
		end
	end
	knownModels = seenModels
	napeList = list
end

local function anchorPos(info)
	if info.head and info.head.Parent then
		return info.head.Position
	end
	if info.model and info.model.Parent and info.model:IsA("Model") then
		return info.model:GetPivot().Position
	end
	return nil
end

-- điểm gom Multi Hit: ngay trên đầu chỗ mình đứng (giữ X/Z lúc bật Multi Hit),
-- Y = đầu titan cao nhất + Config.Height (luôn cao hơn hoặc bằng Config.Height)
local function computeGatherPoint()
	if Config.MultiHitPoint then return Config.MultiHitPoint end
	if not gatherXZ then return nil end
	local maxY = -math.huge
	for _, nape in ipairs(napeList) do
		local info = data[nape]
		if info and nape.Parent then
			local base = anchorPos(info)
			if base and base.Y > maxY then maxY = base.Y end
		end
	end
	if maxY == -math.huge then return nil end -- chưa có titan
	return Vector3.new(gatherXZ.X, maxY + Config.Height, gatherXZ.Z)
end

local function updateNapes()
	-- Thunder Spear: không dời nape, nape nào đã bị dời trước đó thì trả về chỗ titan
	if Mode.weapon == "Spears" then
		for _, nape in ipairs(napeList) do
			local info = data[nape]
			if info and info.modified and nape.Parent then
				local base = anchorPos(info)
				if base then nape.Position = base end
				if info.scale ~= 1 then nape.Size = info.size; info.scale = 1 end
			end
		end
		return
	end

	local offset = Vector3.new(0, Config.Height, 0)
	-- [lean] danh sách gom + dời nape xa chỉ tính lại mỗi 0.2s; mục tiêu đang nhắm và nape trong nhóm gom thì mỗi frame
	local nowT = os.clock()
	local full = nowT - (Mode.napeFullAt or 0) >= 0.2
	if full then Mode.napeFullAt = nowT end

	-- Multi Hit: chỉ gom MultiHitCount nape gần chỗ đứng nhất, còn lại ở yên trên đầu titan
	local gatherSet
	if MultiHit and gatherPoint then
		if full or not Mode.gatherSet then
			local ref = gatherXZ or gatherPoint
			local cands = {}
			for _, nape in ipairs(napeList) do
				local info = data[nape]
				if info and nape.Parent and not info.dead and not info.limb then
					local base = anchorPos(info)
					if base then
						local dx, dz = base.X - ref.X, base.Z - ref.Z
						cands[#cands + 1] = { nape = nape, d = dx * dx + dz * dz }
					end
				end
			end
			table.sort(cands, function(x, y) return x.d < y.d end)
			local set = {}
			for i = 1, math.min(MultiHitCount, #cands) do
				set[cands[i].nape] = true
			end
			Mode.gatherSet = set
		end
		gatherSet = Mode.gatherSet
	else
		Mode.gatherSet = nil
	end

	for _, nape in ipairs(napeList) do
		local info = data[nape]
		if info and nape.Parent then
			if full or not info.modified or nape == currentTarget or (gatherSet and gatherSet[nape]) then
				if not info.modified then prepNape(nape, info) end
				if info.scale ~= Config.NapeScale then
					nape.Size = info.size * Config.NapeScale
					info.scale = Config.NapeScale
				end
				if gatherSet and gatherSet[nape] then
					nape.Position = gatherPoint
				else
					local base = anchorPos(info)
					if base then
						nape.Position = base + offset
					end
				end
			end
		end
	end
end

-- nape còn dùng được: chưa chết, không đang bị bỏ qua
local function usable(nape, ignoreSkip)
	local info = data[nape]
	if not nape.Parent or not info or info.dead then return false end
	if info.model and info.model.Parent and (info.model:GetAttribute("Killed") or info.model:GetAttribute("Dead")) then
		return false
	end
	if refreshDeath(info) then return false end
	if not ignoreSkip and info.skipUntil and os.clock() < info.skipUntil then return false end
	return not info.limb
end

local function nearestNape()
	if not hrp then return nil end
	local best, bestD
	for pass = 1, 2 do
		-- lượt 2: mọi con còn sống đều đang bị "bỏ qua tạm" -> bỏ qua việc bỏ qua, không đứng im chờ
		for _, nape in ipairs(napeList) do
			if usable(nape, pass == 2) then
				local d = (nape.Position - hrp.Position).Magnitude
				if not bestD or d < bestD then
					best, bestD = nape, d
				end
			end
		end
		if best then break end
	end
	return best
end

-- bộ đếm nhiệm vụ tăng: CHỈ ghi nhận có kill (thống kê / chống kẹt).
-- KHÔNG đánh dấu con đang nhắm là đã chết: đếm tăng có thể do con khác chết (spear nổ nhiều con một lúc),
-- đánh dấu nhầm sẽ loại con còn sống khỏi danh sách -> script đứng im khi còn titan.
-- Chết thật được xác định bằng chính titan: Humanoid hết máu / model biến mất / attribute Killed (refreshDeath).
local function onKill()
	Stats.LastKillAt = os.clock()
	engagedSince = nil
end

------------------------------------------------------------------ bộ đếm nhiệm vụ (x/y)
-- y = tổng titan của map, x = số đã chém. Label khác nhau theo map nên dò rồi kiểm chứng:
--  * hiện đang hiển thị, x <= y
--  * không thuộc gas/blade/hp...
--  * x + số titan còn lại == y thì điểm cao nhất (khớp với số titan thật)
-- Đã khóa label thì chỉ đọc số, x tăng = chém xong 1 con.
local Progress = {cur = nil, max = nil}
local missionLabel, lastDetect = nil, 0


-- ảnh chụp thống kê titan của màn hiện tại (ưu tiên bộ đếm nhiệm vụ của game, không có thì theo quét map)
local function snapshot()
	local cur = Progress.cur or Stage.lastCur
	local mx = Progress.max or Stage.lastMax
	local killed = cur or Stage.killedModels
	local total = mx or (Stage.killedModels + TitanInfo.alive)
	if killed > total then total = killed end
	return {
		killed = killed,
		total = total,
		alive = TitanInfo.alive,
		boss = Stage.sawBoss,
		fromLabel = cur ~= nil,
		duration = (Stage.endedAt or os.clock()) - Stage.startedAt,
	}
end

-- hiện màn thưởng: chốt thống kê của màn
local function onStageEnd()
	if TitanInfo.alive <= 2 then   -- quét lần cuối để tính con vừa chết sát lúc hiện màn thưởng
		Stage.locked = false
		pcall(scanNapes)
		Stage.locked = true
	end
	Stage.endedAt = os.clock()
	Stage.final = snapshot()
	if Stage.final.killed > 0 or Stage.final.duration >= 10 then
		Session.stages += 1
		Session.kills += Stage.final.killed
	end
end

local lastTitanText = ""
local function updateTitanLabel()
	-- báo 1 lần / màn: màn này có bao nhiêu titan (đợi 3s cho titan spawn đủ)
	if not Stage.announced and TitanInfo.alive > 0 and not Stage.locked then
		Stage.seenAt = Stage.seenAt or os.clock()
		if os.clock() - Stage.seenAt >= 3 then
			Stage.announced = true
			local s = snapshot()
			Library:Notify({
				Title = "Quét titan",
				Description = ("Màn này có %d titan%s"):format(s.total, s.boss and " (có BOSS)" or ""),
				Time = 5,
			})
		end
	end

	local s = snapshot()
	local line1 = ("Titan: còn %d | đã chém %d/%d%s%s"):format(
		s.alive, s.killed, s.total, s.boss and " | BOSS" or "", s.fromLabel and "" or " (ước tính)")
	local line2 = ("Phiên: %d màn | %d titan"):format(Session.stages, Session.kills)
	local text = line1 .. "\n" .. line2
	if text == lastTitanText then return end
	lastTitanText = text
	if TitanLabel then pcall(function() TitanLabel:SetText(line1) end) end
	if SessionLabel then pcall(function() SessionLabel:SetText(line2) end) end
end

-- nút "Quét titan": in danh sách titan ra console + thông báo
scanReport = function()
	scanNapes()
	local s = snapshot()
	local folder = workspace:FindFirstChild("Titans")
	local models = folder and #folder:GetChildren() or 0
	print(("[DxZHub] Quét titan: còn %d | chém %d/%d | %d model trong workspace.Titans"):format(s.alive, s.killed, s.total, models))
	local seen, n = {}, 0
	for _, nape in ipairs(napeList) do
		local info = data[nape]
		if info and info.model and not seen[info.model] then
			seen[info.model] = true
			n += 1
			if n <= 40 then
				local base = anchorPos(info)
				local d = (base and hrp) and math.floor((base - hrp.Position).Magnitude) or -1
				print(("   %d. %s | %d stud%s%s"):format(n, info.model.Name, d, info.boss and " | BOSS" or "", info.dead and " | đã chết" or ""))
			end
		end
	end
	Library:Notify({
		Title = "Quét titan",
		Description = ("Còn %d • Đã chém %d/%d%s"):format(s.alive, s.killed, s.total, s.boss and " • BOSS" or ""),
		Time = 5,
	})
end

local function parseProgress(text)
	if type(text) ~= "string" then return nil end
	text = text:gsub("<[^>]*>", "")
	local a, b = text:match("(%d+)%s*/%s*(%d+)")
	if a then return tonumber(a), tonumber(b) end
	return nil
end

local GOOD = {titan = 4, mission = 3, objective = 3, quest = 3, kill = 3, defeat = 3}
local BAD = {"gas", "blade", "hp", "health", "stamina", "ammo", "spear", "cooldown"}

local function contextOf(lbl)
	local parts = {lbl:GetFullName():lower()}
	local p = lbl.Parent
	if p then
		for _, s in ipairs(p:GetChildren()) do
			if s ~= lbl and (s:IsA("TextLabel") or s:IsA("TextButton")) then
				table.insert(parts, s.Text:lower())
			end
		end
	end
	return table.concat(parts, " ")
end

local function scoreContext(ctx)
	local s = 0
	for k, w in pairs(GOOD) do
		if ctx:find(k, 1, true) then s += w end
	end
	for _, k in ipairs(BAD) do
		if ctx:find(k, 1, true) then s -= 10 end
	end
	return s
end

local function isShown(gui)
	local cur = gui
	while cur and cur ~= playerGui do
		if cur:IsA("GuiObject") and not cur.Visible then return false end
		if cur:IsA("ScreenGui") and not cur.Enabled then return false end
		cur = cur.Parent
	end
	return true
end

local function detectMissionLabel()
	local alive = TitanInfo.alive > 0 and TitanInfo.alive or #napeList
	local best, bestScore
	for _, d in ipairs(playerGui:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and not d:IsDescendantOf(ScreenGui) then
			local cur, mx = parseProgress(d.Text)
			if cur and mx > 0 and cur <= mx and isShown(d) then
				local s = scoreContext(contextOf(d))
				if alive > 0 then
					if cur + alive == mx then
						s += 8
					elseif mx >= alive then
						s += 2
					end
				end
				if s >= 3 and (not bestScore or s > bestScore) then
					best, bestScore = d, s
				end
			end
		end
	end
	return best
end

local function relPath(obj)
	local full = obj:GetFullName()
	return full:match("PlayerGui%.(.+)") or full
end

local function resolveMissionLabel()
	local path = Config.MissionPath
	if path ~= "" then
		path = path:match("PlayerGui%.(.+)") or path
		local node = playerGui
		for seg in path:gmatch("[^%.]+") do
			node = node and node:FindFirstChild(seg)
		end
		if node and (node:IsA("TextLabel") or node:IsA("TextButton")) then
			return node
		end
	end
	if Config.AutoDetectMission then return detectMissionLabel() end
	return nil
end

local function updateMission()
	if not missionLabel or not missionLabel.Parent then
		missionLabel = nil
		if os.clock() - lastDetect >= 2 then
			lastDetect = os.clock()
			missionLabel = resolveMissionLabel()
			Progress.cur, Progress.max = nil, nil
			if missionLabel then
				print("[AutoFarm] Bộ đếm nhiệm vụ: " .. relPath(missionLabel) .. " = " .. missionLabel.Text)
			end
		end
	end
	if not missionLabel then return end

	local cur, mx = parseProgress(missionLabel.Text)
	if not cur then
		missionLabel = nil
		return
	end

	if Progress.cur and cur > Progress.cur then
		print(("[AutoFarm] Chém xong 1 con: %d/%d"):format(cur, mx))
		onKill()
	end
	Progress.cur, Progress.max = cur, mx
	Stage.lastCur, Stage.lastMax = cur, mx
end

------------------------------------------------------------------ UI game (Rewards / Retry / Blade)
local rewardsUI, heat
local function refreshUI()
	if not heat or not heat.Parent then
		heat = findPath(playerGui, {"Interface", "HUD", "Main", "Top", "7", "Blades", "Inner", "Bar", "Gradient"})
	end
	if not rewardsUI or not rewardsUI.Parent then
		rewardsUI = findPath(playerGui, {"Interface", "Rewards"})
	end
end

------------------------------------------------------------------ noclip khi bay
local noclipOrig = setmetatable({}, { __mode = "k" })
local noclipParts, noclipChar, noclipAt = {}, nil, 0

local function restoreNoclip()
	for p, v in pairs(noclipOrig) do
		if p.Parent then p.CanCollide = v end
		noclipOrig[p] = nil
	end
	noclipParts, noclipChar = {}, nil
end

RunService.Stepped:Connect(function()
	if not ((Noclip or (Mode.noclipUntil and os.clock() < Mode.noclipUntil)) and AutoFarm and char and char.Parent) then
		if next(noclipOrig) ~= nil then restoreNoclip() end
		return
	end
	if noclipChar ~= char or os.clock() - noclipAt > 0.5 then
		noclipChar, noclipAt = char, os.clock()
		noclipParts = {}
		for _, p in ipairs(char:GetDescendants()) do
			if p:IsA("BasePart") then
				if noclipOrig[p] == nil then noclipOrig[p] = p.CanCollide end
				noclipParts[#noclipParts + 1] = p
			end
		end
	end
	for _, p in ipairs(noclipParts) do
		if p.Parent then p.CanCollide = false end
	end
end)

------------------------------------------------------------------ vòng lặp bay + M1
local lastClick = 0
local swingSide = 1

-- bay đưa qua đưa lại xuyên qua center (nape hoặc điểm gom), không dừng
local function flyThrough(center, pos)
	local aSpeed = math.max(Config.Speed, 1)
	local sSpeed = math.max(Config.SwingSpeed, 1)
	local swing = math.max(Config.Swing, 1)
	local axis = Config.MultiHitAxis
	axis = axis.Magnitude > 0 and axis.Unit or Vector3.new(1, 0, 0)

	-- còn xa: bay thẳng tới tâm bằng tốc độ bay
	local toCenter = center - pos
	if toCenter.Magnitude > swing + math.max(10, aSpeed / 30) then
		hrp.AssemblyLinearVelocity = toCenter.Unit * aSpeed
		return
	end

	-- tới nơi: đưa qua đưa lại bằng tốc độ qua lại
	local wp = center + axis * swing * swingSide
	local dist = (wp - pos).Magnitude
	if dist <= math.max(2, sSpeed / 30) then
		swingSide = -swingSide
		wp = center + axis * swing * swingSide
		dist = (wp - pos).Magnitude
	end
	if dist > 0.5 then
		hrp.AssemblyLinearVelocity = (wp - pos).Unit * sSpeed
	end
end

-- không quét thấy titan: bay thẳng lên cao rồi giữ độ cao bằng vận tốc (KHÔNG đặt CFrame mỗi frame),
-- nên không bị rơi trong lúc chờ titan hiện và không chặn việc đi thay thương / kiếm / nạp gas
local function idleFlyUp(pos)
	if not Mode.idleY then
		local maxY = -math.huge
		for _, n2 in ipairs(napeList) do
			local i2 = data[n2]
			if i2 and n2.Parent then
				local b2 = anchorPos(i2)
				if b2 and b2.Y > maxY then maxY = b2.Y end
			end
		end
		-- có titan đã quét thì lên cao hơn đầu titan cao nhất, chưa có thì lên Config.Height stud so với chỗ đang đứng
		Mode.idleY = (maxY > -math.huge) and math.max(maxY + Config.Height, pos.Y) or (pos.Y + Config.Height)
	end
	local dy = Mode.idleY - pos.Y
	local vy
	if dy > 3 then
		vy = math.min(math.max(Config.Speed, 1), dy * 15)
	else
		vy = dy * 10 -- giữ độ cao nhẹ nhàng
	end
	hrp.AssemblyLinearVelocity = Vector3.new(0, vy, 0)
end

RunService.Heartbeat:Connect(function()
	if not hrp or not hrp.Parent then refreshChar() end
	updateNapes()

	local rewardsOpen = rewardsUI and rewardsUI.Visible
	if rewardsOpen then gatherPoint, gatherXZ = nil, nil end

	-- đang thay kiếm / nạp gas: giữ nhân vật đứng yên, không cho rơi
	if reloading and reloadPin and hrp and hrp.Parent then
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.CFrame = reloadPin
	end

	if not (AutoFarm and hrp and not rewardsOpen) or reloading or Recovery.Blocked then
		Mode.idleY = nil -- đang nạp / nhặt hộp / màn thưởng / bị tóm...: tính lại độ cao chờ sau khi xong
		setSpace(false)
		currentTarget = nil
		engagedSince = nil
		return
	end

	local pos = hrp.Position

	---------------------------------------------------------- Thunder Spear: chỉ lơ lửng trên titan, bắn bằng remote (không M1 / Space / bay qua lại)
	if Mode.weapon == "Spears" then
		setSpace(false)
		if currentTarget and not usable(currentTarget) then currentTarget, engagedSince = nil, nil end
		if currentTarget and engagedSince and os.clock() - engagedSince > Config.RemoteTargetTimeout
			and not (data[currentTarget] and data[currentTarget].boss) then
			if data[currentTarget] then data[currentTarget].skipUntil = os.clock() + 2 end
			currentTarget, engagedSince = nil, nil
		end
		if not currentTarget then
			currentTarget = nearestNape()
			engagedSince = nil
		end
		local nape = currentTarget
		if not nape then
			-- chưa quét được titan: bay lên cao rồi giữ độ cao, chờ titan hiện
			idleFlyUp(pos)
			return
		end
		Mode.idleY = nil -- có mục tiêu rồi
		local info = data[nape]
		local base = (info and anchorPos(info)) or nape.Position
		local top = base
		if info and info.head and info.head.Parent and info.head.Position.Y > top.Y then
			top = Vector3.new(base.X, info.head.Position.Y, base.Z)
		end
		local hover = top + Vector3.new(0, Options.HeightSlider.Value, 0)
		local d = hover - pos
		if d.Magnitude > 6 then
			-- còn xa: bay tới
			hrp.AssemblyLinearVelocity = d.Unit * math.min(math.max(Config.Speed, 1), d.Magnitude * 15)
		else
			-- tới nơi: giữ vị trí bằng vận tốc nhẹ, theo titan khi nó đi (không ghim CFrame nên đi nạp được)
			hrp.AssemblyLinearVelocity = d * 10
		end
		engagedSince = engagedSince or os.clock()
		return
	end

	-- Farm remote (blade): gom nape + đưa qua đưa lại như Multi Hit (MultiHit được bật ở syncMode),
	-- đòn đánh thì gửi bằng remote ở vòng lặp riêng

	---------------------------------------------------------- Multi Hit
	-- nhớ chỗ đang đứng (X/Z), bay thẳng lên cao hơn đầu titan Config.Height stud,
	-- gom hết nape về đó rồi đưa qua đưa lại chém
	if MultiHit then
		if not gatherXZ then gatherXZ = Vector3.new(pos.X, 0, pos.Z) end
		if not gatherPoint then gatherPoint = computeGatherPoint() end
		if not gatherPoint then
			setSpace(false)
			idleFlyUp(pos)
			return
		end
		Mode.idleY = nil
		setSpace(true)
		flyThrough(gatherPoint, pos)

		if os.clock() - lastClick >= Config.ClickDelay and (gatherPoint - pos).Magnitude <= Config.ClickRange then
			lastClick = os.clock()
			click()
		end
		return
	end

	---------------------------------------------------------- Farm thường: bay qua bay lại qua nape gần nhất (không gom)
	-- mục tiêu hiện tại hết dùng được (chết / biến mất) thì bỏ
	if currentTarget and not usable(currentTarget) then
		currentTarget = nil
		engagedSince = nil
	end

	-- đứng đánh quá lâu mà đếm không tăng thì bỏ qua con này TargetSkip giây
	if currentTarget and engagedSince and Config.TargetTimeout > 0
		and os.clock() - engagedSince > Config.TargetTimeout
		and not (data[currentTarget] and data[currentTarget].boss) then
		data[currentTarget].skipUntil = os.clock() + Config.TargetSkip
		currentTarget = nil
		engagedSince = nil
	end

	if not currentTarget then
		currentTarget = nearestNape()
		engagedSince = nil
	end

	local nape = currentTarget
	if not nape then
		setSpace(false)
		idleFlyUp(pos)
		return
	end
	Mode.idleY = nil

	local dist = (nape.Position - pos).Magnitude
	setSpace(true)
	flyThrough(nape.Position, pos)

	if dist <= Config.ClickRange then
		engagedSince = engagedSince or os.clock()
		if os.clock() - lastClick >= Config.ClickDelay then
			lastClick = os.clock()
			click()
		end
	end
end)

------------------------------------------------------------------ phím
local DIGITS = { "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine" }
local function keyOf(text)
	if type(text) ~= "string" then return nil end
	text = (text:gsub("<[^>]*>", ""))
	text = (text:gsub("^%s*(.-)%s*$", "%1")):upper()
	if text == "SPACE" or text == "SPACEBAR" then return Enum.KeyCode.Space end
	if text == "ENTER" or text == "RETURN" then return Enum.KeyCode.Return end
	if #text ~= 1 then return nil end
	if text:match("%d") then
		local n = tonumber(text)
		if n == 0 then return Enum.KeyCode.Zero end
		return Enum.KeyCode[DIGITS[n]]
	end
	if text:match("%a") then
		local ok, kc = pcall(function() return Enum.KeyCode[text] end)
		return ok and kc or nil
	end
	return nil
end

-- bấm nhanh, không chặn luồng (nhả phím sau 0.05s)
local function tapKey(kc)
	VIM:SendKeyEvent(true, kc, false, game)
	task.delay(0.05, function() VIM:SendKeyEvent(false, kc, false, game) end)
end

-- GIỮ R (không bấm nhanh): refill và thay kiếm cần giữ ~0.5s
local function holdR(t)
	VIM:SendKeyEvent(true, Enum.KeyCode.R, false, game)
	task.wait(t)
	VIM:SendKeyEvent(false, Enum.KeyCode.R, false, game)
end

------------------------------------------------------------------ HUD: kiếm / gas
local function hudRoot()
	return findPath(playerGui, { "Interface", "HUD", "Main", "Top", "7" })
end

local function getSets() -- trả về n, max
	local r = hudRoot()
	local b = r and r:FindFirstChild("Blades")
	local l = b and b:FindFirstChild("Sets")
	if not (l and l:IsA("TextLabel")) then return nil, nil end
	local t = (l.Text:gsub("<[^>]*>", ""))
	return tonumber(t:match("(%d+)%s*/")), tonumber(t:match("/%s*(%d+)"))
end

local function getGas() -- phần trăm
	local r = hudRoot()
	local g = r and r:FindFirstChild("Gas")
	local l = g and g:FindFirstChild("Percentage")
	if not (l and l:IsA("TextLabel")) then return nil end
	local t = (l.Text:gsub("<[^>]*>", ""))
	return tonumber(t:match("(%d+%.?%d*)%s*%%"))
end

local function getDurability() -- Gradient.Offset.X: ~1 = đầy, < 0 = kiếm hỏng
	local r = hudRoot()
	local g = r and findPath(r, { "Blades", "Inner", "Bar", "Gradient" })
	return g and g.Offset and g.Offset.X
end

local spearLabel
local function getSpears() -- trả về hiện tại, tối đa
	if not (spearLabel and spearLabel.Parent) then
		spearLabel = nil
		local r = hudRoot()
		local sp = r and r:FindFirstChild("Spears")
		local l = sp and sp:FindFirstChild("Spears")
		if not (l and l:IsA("TextLabel")) then
			local top = findPath(playerGui, { "Interface", "HUD", "Main", "Top" })
			l = top and findPath(top, { "Spears", "Spears" })
		end
		if not (l and l:IsA("TextLabel")) then
			-- quét HUD: nhãn tên / cha là "Spears" có dạng "x/y"
			local hud = findPath(playerGui, { "Interface", "HUD" })
			if hud then
				for _, d in ipairs(hud:GetDescendants()) do
					if d:IsA("TextLabel") and (d.Name == "Spears" or (d.Parent and d.Parent.Name == "Spears"))
						and (d.Text:gsub("<[^>]*>", "")):find("%d+%s*/%s*%d+") then
						l = d
						break
					end
				end
			end
		end
		if l and l:IsA("TextLabel") then spearLabel = l end
	end
	if not spearLabel then return nil, nil end
	local t = (spearLabel.Text:gsub("<[^>]*>", ""))
	return tonumber(t:match("(%d+)")), tonumber(t:match("/%s*(%d+)"))
end

do
------------------------------------------------------------------ đánh bằng remote
local function registerHit(nape)
	if not (postRemote and nape and nape.Parent) then return end
	if Config.RegisterMode == "old" then
		postRemote:FireServer("Hitboxes", "Register", nape, math.random(625, 850))
	else
		postRemote:FireServer("Hitboxes", "Register", nape, 200 + math.random() * 40, 0.25 + math.random() * 0.4)
	end
end

local function strikeBlades(napes)
	postRemote:FireServer("Attacks", "Slash", true)
	task.wait(0.03)
	for _, n in ipairs(napes) do registerHit(n) end
	task.wait(0.12)
	postRemote:FireServer("Attacks", "Slash", false)
end

local spearFailStreak = 0
-- Thunder Spear: mỗi lượt phóng v thương (v = số nape/slider, không quá số thương còn lại, không quá mức server từng nhận):
--   S_Fire(v) rồi S_Explode v lần vào gáy. Quét HUD xem server trừ bao nhiêu thương:
--   - không trừ: thử giá trị thấp hơn rồi cao hơn tới khi server nhận (cứu lượt này, không kẹt)
--   - chỉ nhận một phần (>=2 nhưng < v): bắn đúng số đó, hạ Mode.spearCap, đi nạp; nạp xong Mode.spearCap = nil (phóng đủ lại)
local function strikeSpears(napes)
	local cur, mx = getSpears()
	if cur and cur <= 0 then Mode.spearFail = true return end
	if cur and mx and cur >= mx then Mode.spearCap = nil end -- đầy thương: khôi phục số remote ban đầu

	local adjust = Toggles.SpearAutoAdjust ~= nil and Toggles.SpearAutoAdjust.Value and not Mode.spearAdjustOff
	local want = #napes
	local v = want
	if cur and v > cur then v = cur end   -- thiếu thương: phóng đúng số còn lại (hết thật thì lượt sau cur = 0 mới đi nạp)
	if adjust and Mode.spearCap and v > Mode.spearCap then v = Mode.spearCap end
	if v < 1 then v = 1 end
	for i = #napes, v + 1, -1 do napes[i] = nil end

	if getRemote then
		local before = cur
		pcall(function() getRemote:InvokeServer("Spears", "S_Fire", tostring(v)) end)
		task.wait(0.05)
		local after = getSpears()
		local dropped = (before and after and after < before) or (not before)
		local accepted = (before and after) and (before - after) or nil
		-- đạn không giảm = server chưa nhận: thử v-1 ... 1 rồi tới cao hơn (max ... v+1) cho tới khi server nhận
		if before and after and after >= before then
			local tries = {}
			for j = v - 1, 1, -1 do tries[#tries + 1] = j end
			for j = (mx or v), v + 1, -1 do tries[#tries + 1] = j end
			for _, j in ipairs(tries) do
				local b0 = getSpears()
				pcall(function() getRemote:InvokeServer("Spears", "S_Fire", tostring(j)) end)
				task.wait(0.05)
				local a0 = getSpears()
				if a0 and b0 and a0 < b0 then
					dropped, accepted = true, b0 - a0
					if j < #napes then for i = #napes, j + 1, -1 do napes[i] = nil end end
					break
				end
			end
		end
		if dropped then
			spearFailStreak = 0
			if adjust and accepted then
				if accepted >= 2 and accepted < v then
					-- server chỉ nhận một phần: bắn đúng số đó, các lượt sau giữ mức này tới khi nạp xong
					for i = #napes, accepted + 1, -1 do napes[i] = nil end
					Mode.spearCap = accepted -- chỉ hạ mức bắn, KHÔNG đi nạp khi còn thương
					Mode.spearOneStreak = 0
				elseif accepted == 1 and v >= 2 then
					-- chỉ trừ 1: chưa rõ là nhận một phần hay server luôn trừ 1 mỗi lượt, đếm 3 lần liền thì thôi không chỉnh nữa
					Mode.spearOneStreak = (Mode.spearOneStreak or 0) + 1
					if Mode.spearOneStreak >= 3 then
						Mode.spearAdjustOff = true
						Library:Notify({ Title = "Thunder Spear", Description = "Server luôn chỉ trừ 1 thương mỗi lượt → tắt tự chỉnh số remote", Time = 5 })
					end
				else
					Mode.spearOneStreak = 0
				end
			end
		else
			spearFailStreak += 1
			-- HUD đọc được và còn thương thì KHÔNG đi nạp (HUD có thể trễ); chỉ khi đọc không được hoặc hết thương mới nạp
			if spearFailStreak >= 6 and (after == nil or after <= 0) then Mode.spearFail = true end
		end
	end
	for _, n in ipairs(napes) do
		if n.Parent then
			local info = data[n]
			local pos = (info and anchorPos(info)) or n.Position
			postRemote:FireServer("Spears", "S_Explode", pos)
		end
	end
end

-- danh sách nape trong tầm 3D, gần nhất trước
local function napesInRange()
	if not hrp then return {} end
	local p = hrp.Position
	local list = {}
	local rr = Options.RemoteRangeSlider.Value
	local r2 = rr * rr
	for _, nape in ipairs(napeList) do
		if usable(nape, true) then -- bỏ qua chỉ ảnh hưởng chọn mục tiêu bay tới, không loại khỏi danh sách bắn
			local d2 = (nape.Position - p).Magnitude ^ 2
			if d2 <= r2 then list[#list + 1] = { nape = nape, d = d2 } end
		end
	end
	table.sort(list, function(a, b) return a.d < b.d end)
	local out = {}
	for i, e in ipairs(list) do out[i] = e.nape end
	return out
end

-- Multi Hit remote: n lần Register / 1 lần chém, chia đều cho các nape trong tầm (ít nape thì lặp lại nape gần nhất)
local function spread(list, n)
	local out = {}
	for i = 1, n do out[i] = list[(i - 1) % #list + 1] end
	return out
end

task.spawn(function()
	while true do
		local gap = 0.2
		if Mode.remote and AutoFarm and postRemote and hrp and hrp.Parent
			and not reloading and not Recovery.Blocked and not (rewardsUI and rewardsUI.Visible) then
			pcall(function()
				if Mode.weapon == "Spears" then
					local near = napesInRange()
					if #near > 0 then
						strikeSpears(spread(near, Mode.fx.MultiSpearSlider.Value))
						gap = Config.SpearGap
					end
				else
					local dur = getDurability()
					if not (dur and dur < 0) then -- kiếm hỏng thì chờ auto reload
						local near = napesInRange()
						if #near > 0 then
							strikeBlades(spread(near, Options.MultiRemoteSlider.Value))
							gap = Config.RemoteSlashGap
						end
					end
				end
			end)
		end
		task.wait(gap)
	end
end)

end -- do (attack)
------------------------------------------------------------------ trạm gas
local lastReload = 0
local refillFails = 0
local stations, stationsAt = {}, 0

local function titanRoot(m)
	return m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
end

local function posOf(inst)
	if inst:IsA("Model") then return inst:GetPivot().Position end
	return inst.Position
end

-- mọi part "Refill" nằm trong "GasTanks" hoặc trong workspace.Unclimbable (kể cả trạm trên cao / trên tường); không có thì dùng model GasTank
local function findStations()
	if os.clock() - stationsAt < 30 and #stations > 0 then return stations end
	local list, models = {}, {}
	for i, d in ipairs(workspace:GetDescendants()) do
		if i % 1500 == 0 then task.wait() end
		if d.Name == "Refill" and d:IsA("BasePart") then
			if d:FindFirstAncestor("GasTanks") or d:FindFirstAncestor("Unclimbable") then
				list[#list + 1] = d
			end
		elseif d.Parent and d.Parent.Name == "GasTanks" and d:IsA("Model") then
			models[#models + 1] = d
		end
	end
	if #list == 0 then list = models end
	stations, stationsAt = list, os.clock()
	return list
end

-- trạm ít titan trong 180 stud nhất, hòa thì gần mình nhất
local function pickStation()
	local list = findStations()
	if #list == 0 then return nil end
	local threats = {}
	local folder = workspace:FindFirstChild("Titans")
	if folder then
		for _, m in ipairs(folder:GetChildren()) do
			local hum = m:IsA("Model") and m:FindFirstChildOfClass("Humanoid")
			local r = m:IsA("Model") and titanRoot(m)
			if r and not (hum and hum.Health <= 0) then threats[#threats + 1] = r.Position end
		end
	end
	local best, bestCount, bestDist
	for _, st in ipairs(list) do
		if st.Parent then
			local p = posOf(st)
			local count = 0
			for _, tp in ipairs(threats) do
				if (tp - p).Magnitude < 180 then count += 1 end
			end
			local dist = hrp and (p - hrp.Position).Magnitude or 0
			if not best or count < bestCount or (count == bestCount and dist < bestDist) then
				best, bestCount, bestDist = st, count, dist
			end
		end
	end
	return best
end

local function waitDurabilityFull(timeout)
	local t0 = os.clock()
	repeat
		local d = getDurability()
		if d and d >= 0.99 then return true end
		task.wait(0.1)
	until os.clock() - t0 > timeout
	return false
end

-- nạp xong chưa
local function refillDone(kind)
	local gas = getGas()
	if kind == "spears" then
		local cur, mx = getSpears()
		return cur ~= nil and cur > 0 and (mx == nil or cur >= mx) and (gas == nil or gas > 0)
	end
	local sets, mx = getSets()
	return sets ~= nil and sets == (mx or 3) and gas ~= nil and gas > 0
end

local function flyTo(target, timeout)
	local t0 = os.clock()
	while os.clock() - t0 < timeout do
		Mode.noclipUntil = os.clock() + 1.5 -- bay tới trạm: luôn noclip
		if not (hrp and hrp.Parent) then return false end
		local d = target - hrp.Position
		if d.Magnitude <= Config.RefillArrive then return true end
		hrp.AssemblyLinearVelocity = d.Unit * math.min(math.max(Config.Speed, 1), d.Magnitude * 15)
		task.wait()
	end
	return false
end

-- nạp tại chỗ bằng remote, không di chuyển (kiểu bản AOT); dùng khi không tìm thấy trạm
local function aotRefill(kind)
	if not postRemote then return false end
	pcall(function() postRemote:FireServer("Attacks", "Reload") end)
	local deadline = os.clock() + 1.5
	repeat
		task.wait(0.25)
		if refillDone(kind) then return true end
	until os.clock() > deadline
	return false
end

-- tới trạm: Tele (dịch chuyển thẳng) hoặc Fly (bay tới rồi đặt đúng vị trí trạm)
local function moveTo(pos, fly)
	if not (hrp and hrp.Parent) then return false end
	Mode.noclipUntil = os.clock() + 8 -- tele / bay tới trạm + đứng nạp: luôn noclip
	reloadPin = nil
	if fly then
		flyTo(pos, math.clamp((pos - hrp.Position).Magnitude / math.max(Config.Speed, 1) + 3, 8, 40))
	end
	if not (hrp and hrp.Parent) then return false end
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.CFrame = CFrame.new(pos)
	return true
end

local function returnTo(back, fly)
	Mode.noclipUntil = os.clock() + 3
	if fly and hrp and hrp.Parent then
		flyTo(back.Position, math.clamp((back.Position - hrp.Position).Magnitude / math.max(Config.Speed, 1) + 3, 8, 40))
	end
	if hrp and hrp.Parent then
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.CFrame = back
	end
end

-- ===== animation thay kiếm: Safe Refill (giữ R) có chạy thật không =====
-- animation "mới" = track đang chạy mà lúc bấm R chưa chạy, và (không lặp HOẶC tên có reload/refill/blade/gas...)
Mode.refillAnim = {}
do
	local RA = Mode.refillAnim
	local KEY = { "reload", "refill", "replace", "swap", "blade", "gas" }
	local function getAnimator()
		return char and char:FindFirstChildWhichIsA("Animator", true)
	end
	function RA.snapshot()
		local set = {}
		local a = getAnimator()
		if a then
			for _, t in ipairs(a:GetPlayingAnimationTracks()) do set[t] = true end
		end
		return set
	end
	function RA.seen(base)
		local a = getAnimator()
		if not a then return true end -- không đọc được animation thì coi như có (không đổi chế độ nhầm)
		for _, t in ipairs(a:GetPlayingAnimationTracks()) do
			if not base[t] then
				local nm = (t.Name .. " " .. (t.Animation and t.Animation.Name or "")):lower()
				for _, k in ipairs(KEY) do
					if nm:find(k, 1, true) then return true end
				end
				if not t.Looped then return true end
			end
		end
		return false
	end
	function RA.wait(base, timeout)
		local t0 = os.clock()
		repeat
			if RA.seen(base) then return true end
			task.wait(0.1)
		until os.clock() - t0 >= timeout
		return false
	end
	-- chỉ kiểm tra khi: đang Safe, toggle bật, chưa đổi trong ván này, có remote để đổi sang
	function RA.enabled()
		return Toggles.RefillAnimFallback ~= nil and Toggles.RefillAnimFallback.Value
			and not Mode.refillForceRemote and getRemote ~= nil and postRemote ~= nil and getAnimator() ~= nil
	end
	function RA.switch(why)
		Mode.refillForceRemote = true
		Library:Notify({ Title = "Refill", Description = why .. " → ván này dùng Auto Refill", Time = 5 })
	end
end

-- Safe Auto Refill: tới trạm (tele / fly), giữ R tới khi 3/3 và gas > 0, rồi quay lại chỗ cũ
-- từ lần thử thứ 2 bắn thêm remote Attacks > Reload (kiểu bản AOT) phòng khi giữ R không ăn
-- không tìm thấy trạm nào thì nạp tại chỗ bằng remote
local function refillTrip(fly)
	local station = pickStation()
	if not (station and hrp) then return aotRefill("blades") end
	local pos = posOf(station)
	local back = hrp.CFrame

	if not moveTo(pos, fly) then return false end

	local cam = workspace.CurrentCamera
	RunService:BindToRenderStep("AoTFullLook", Enum.RenderPriority.Camera.Value + 1, function()
		if cam then cam.CFrame = CFrame.lookAt(cam.CFrame.Position, pos) end
	end)

	reloadPin = CFrame.new(pos) -- giữ đứng yên tại trạm, không rơi
	for _ = 1, 2 do
		if not (hrp and hrp.Parent) then break end
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.CFrame = CFrame.new(pos)
		task.wait(0.5)
	end

	local RA = Mode.refillAnim
	local base = RA.enabled() and RA.snapshot() or nil
	local ok, tries, switched = false, 0, false
	local deadline = os.clock() + 6
	repeat
		tries += 1
		local pressAt = os.clock()
		holdR(0.5)
		if base then -- lần bấm đầu: chờ thấy animation thay kiếm (tối đa Config.RefillAnimWait giây tính từ lúc bấm)
			if not refillDone("blades") and not RA.wait(base, math.max(Config.RefillAnimWait - (os.clock() - pressAt), 0.1)) then
				switched = true
				break
			end
			base = nil
		end
		if tries >= 2 and postRemote then
			pcall(function() postRemote:FireServer("Attacks", "Reload") end)
		end
		if hrp and hrp.Parent then hrp.AssemblyLinearVelocity = Vector3.zero end
		task.wait(0.5)
		if refillDone("blades") then ok = true break end
	until os.clock() > deadline

	-- không thấy animation: đổi sang Auto Refill cho cả ván, nạp luôn tại trạm này bằng remote
	if switched then
		RA.switch("Không thấy animation thay kiếm")
		local part = station:IsA("BasePart") and station or station:FindFirstChild("Refill", true) or station.PrimaryPart or station
		local d2 = os.clock() + 6
		repeat
			pcall(function() postRemote:FireServer("Attacks", "Reload", part) end)
			task.wait(0.5)
			if refillDone("blades") then ok = true break end
		until os.clock() > d2
		local dur = getDurability()
		if dur and dur < 0 and getRemote then
			pcall(function() getRemote:InvokeServer("Blades", "Reload") end)
			task.wait(0.5)
		end
	end

	pcall(function() RunService:UnbindFromRenderStep("AoTFullLook") end)
	reloadPin = nil
	returnTo(back, fly)
	return ok
end

-- Auto Refill (remote): tới trạm (tele / fly) -> Attacks Reload -> quay lại chỗ cũ
local function remoteRefillTrip(fly, kind)
	if not (postRemote and hrp) then return false end
	local station = pickStation()
	if not station then return false end
	local spos = posOf(station)
	local back = hrp.CFrame
	local part = station:IsA("BasePart") and station or station:FindFirstChild("Refill", true) or station.PrimaryPart or station

	-- thử nạp ngay tại chỗ trước (không bị kẹt trên đầu titan nếu server cho nạp từ xa)
	if kind == "spears" then
		for _ = 1, 2 do
			pcall(function() postRemote:FireServer("Attacks", "Reload", part) end)
			task.wait(0.6)
			if refillDone(kind) then return true end
		end
	end

	if not moveTo(spos, fly) then return false end
	reloadPin = hrp.CFrame

	local ok = false
	local deadline = os.clock() + 6
	repeat
		pcall(function() postRemote:FireServer("Attacks", "Reload", part) end)
		task.wait(0.5)
		if refillDone(kind) then ok = true break end
	until os.clock() > deadline

	-- lắp kiếm mới vào tay nếu kiếm đang hỏng: giữ R (logic Safe), không ăn mới dùng remote
	if kind ~= "spears" then
		local dur = getDurability()
		if dur and dur < 0 then
			holdR(0.5)
			task.wait(0.4)
			local d2 = getDurability()
			if d2 and d2 < 0 and getRemote then
				pcall(function() getRemote:InvokeServer("Blades", "Reload") end)
				task.wait(0.5)
			end
		end
	end

	reloadPin = nil
	returnTo(back, fly)
	return ok
end

-- gas / hết bộ kiếm: tới trạm rồi bắn remote (Auto Refill). Không có remote thì mới dùng Safe (giữ R tại trạm)
local function useRemoteRefill()
	return getRemote ~= nil and postRemote ~= nil
end

local function doRefill()
	if Mode.weapon == "Spears" then
		return remoteRefillTrip(false, "spears")
	end
	local fly = Options.RefillMove ~= nil and Options.RefillMove.Value == "Fly"
	if useRemoteRefill() then
		return remoteRefillTrip(fly, "blades")
	end
	return refillTrip(fly)
end

-- nút Refill
runRefillNow = function()
	if reloading or not hrp or not hrp.Parent then return end
	reloading = true
	setSpace(false)
	reloadPin = hrp.CFrame
	local ok, res = pcall(doRefill)
	reloadPin = nil
	reloading = false
	lastReload = os.clock()
	Library:Notify({
		Title = "Refill",
		Description = (ok and res) and "Xong" or "Không nạp được (xem trạm / vũ khí)",
		Time = 3,
	})
end

local function supplyTick()
	if reloading or not hrp or not hrp.Parent or os.clock() - lastReload < 0.5 then return end
	if Recovery.Blocked then return end

	-- Thunder Spear: hết đạn / hết gas thì tự nạp bằng remote
	if Mode.weapon == "Spears" then
		local cur, gas = getSpears(), getGas()
		local thr = 0 -- chỉ nạp khi hết thương
		local low = (cur ~= nil and cur <= thr) or (gas ~= nil and gas <= 0) or Mode.spearFail
		if not low then return end
		-- xác nhận lại sau 0.35s: HUD trễ thì số thương vừa đọc có thể là số cũ / đang nhảy
		if not (gas ~= nil and gas <= 0) then
			task.wait(0.35)
			local c2 = getSpears()
			if c2 ~= nil and c2 > thr then
				Mode.spearFail = false
				return
			end
		end
		reloading = true
		setSpace(false)
		reloadPin = hrp.CFrame -- đứng yên trong lúc thử nạp tại chỗ (không rơi từ trên cao xuống)
		local ok, res = pcall(doRefill)
		reloadPin = nil
		reloading = false
		if ok and res then Mode.spearFail, Mode.spearCap, Mode.spearOneStreak = false, nil, 0 end -- nạp xong: phóng đủ số thương như slider
		lastReload = os.clock()
		return
	end

	local sets, gas, dur = getSets(), getGas(), getDurability()
	local broken = dur ~= nil and dur < 0

	local needRefill = (gas ~= nil and gas <= 0) or (sets == 0 and broken)
	local needReload = broken and sets ~= nil and sets > 0
	if not (needRefill or needReload) then return end

	reloading = true
	setSpace(false)
	reloadPin = hrp.CFrame -- đứng yên trong lúc thay kiếm (sửa lỗi rơi xuống)
	if needRefill then
		local ok, res = pcall(doRefill)
		if ok and res then
			refillFails = 0
		else
			refillFails += 1 -- không nghỉ: thất bại thì thử lại ngay, tới khi nạp được
		end
	else
		if Mode.refillForceRemote and getRemote then
			pcall(function() getRemote:InvokeServer("Blades", "Reload") end)
		else
			local RA = Mode.refillAnim
			local base = RA.enabled() and RA.snapshot() or nil
			local pressAt = os.clock()
			holdR(0.5)
			if base and not RA.wait(base, math.max(Config.RefillAnimWait - (os.clock() - pressAt), 0.1)) then
				local d = getDurability()
				if not (d and d >= 0) then -- kiếm vẫn hỏng và không thấy animation
					RA.switch("Không thấy animation thay kiếm")
					pcall(function() getRemote:InvokeServer("Blades", "Reload") end)
				end
			end
		end
		waitDurabilityFull(4)
	end
	reloadPin = nil
	reloading = false
	lastReload = math.max(lastReload, os.clock())
end

do
------------------------------------------------------------------ khoá animation lơ lửng trên cao
-- đang lơ lửng (không chạm đất) thì đóng băng animation LẶP (rơi / lơ lửng); animation chém / dash / thay kiếm không bị đụng
local frozen = setmetatable({}, { __mode = "k" }) -- track -> tốc độ cũ
local KEEP = { "slash", "attack", "m1", "hit", "reload", "refill", "dash", "boost", "swing", "punch", "grab", "escape", "skill", "replace" }

local function animator()
	return char and char:FindFirstChildWhichIsA("Animator", true)
end

local function unfreeze()
	for t, sp in pairs(frozen) do
		frozen[t] = nil
		pcall(function() t:AdjustSpeed(sp) end)
	end
end

task.spawn(function()
	while true do
		task.wait(0.2)
		local lock = Toggles.AnimLockToggle and Toggles.AnimLockToggle.Value and AutoFarm
			and hrp and hrp.Parent and not reloading and not Recovery.Blocked
			and not (rewardsUI and rewardsUI.Visible)
		if lock then
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			lock = hum ~= nil and hum.FloorMaterial == Enum.Material.Air
		end
		if lock then
			local a = animator()
			if a then
				pcall(function()
					for _, t in ipairs(a:GetPlayingAnimationTracks()) do
						if t.Looped and not frozen[t] and t.Speed ~= 0 then
							local nm = (t.Name .. " " .. (t.Animation and t.Animation.Name or "")):lower()
							local keep = false
							for _, k in ipairs(KEEP) do
								if nm:find(k, 1, true) then keep = true break end
							end
							if not keep then
								frozen[t] = t.Speed
								t:AdjustSpeed(0)
							end
						end
					end
				end)
			end
		elseif next(frozen) then
			unfreeze()
		end
	end
end)

end -- do (anim lock)
------------------------------------------------------------------ nhận diện vũ khí + ẩn/hiện UI
local weaponCache = { v = nil, at = 0 }
local function detectWeapon()
	local w = player:GetAttribute("Weapon")
	if w == "Blades" or w == "Spears" then return w end
	if os.clock() - weaponCache.at < 5 then return weaponCache.v end
	weaponCache.at = os.clock()
	if getRemote then
		local ok, d = pcall(function() return getRemote:InvokeServer("Data", "Copy") end)
		if ok and type(d) == "table" and d.Slots then
			local idx = player:GetAttribute("Slot") or d.Current_Slot
			local sl = idx and d.Slots[idx]
			if sl and sl.Weapon then weaponCache.v = sl.Weapon end
		end
	end
	return weaponCache.v
end

local lastVisKey
local warnedNoRemote = false

local function applyVisibility() end

syncMode = function()
	local sel = Mode.fx.WeaponMode.Value
	local w
	if sel == "Blade" then
		w = "Blades"
	elseif sel == "Thunder Spear" then
		w = "Spears"
	else
		w = detectWeapon() or "Blades"
	end
	local fm = Mode.fx.FarmMode.Value

	local newRemote, newMulti
	if w == "Spears" then
		newRemote, newMulti = true, false
	else
		newRemote = (fm == "Farm") and postRemote ~= nil
		newMulti = (fm == "Safe Multi Farm")
	end
	-- remote: gom nape như Multi Hit, trừ lúc có hộp (nape trả về đầu titan như farm cũ để đi nhặt hộp)
	if w == "Spears" then
		newMulti = false
		MultiHitCount = Mode.fx.MultiSpearSlider.Value
	elseif newRemote then
		newMulti = true
		MultiHitCount = (w == "Spears") and Mode.fx.MultiSpearSlider.Value or Options.MultiRemoteSlider.Value
	elseif fm == "Safe Multi Farm" then
		newMulti = true
		MultiHitCount = Mode.fx.MultiHitCountSlider.Value
	end
	if newMulti ~= MultiHit then
		MultiHit = newMulti
		gatherPoint, gatherXZ = nil, nil
	end
	if newRemote ~= Mode.remote or w ~= Mode.weapon then
		currentTarget, engagedSince = nil, nil
	end
	Mode.weapon, Mode.remote, Mode.modifyNapes = w, newRemote, (w ~= "Spears")

	if (w == "Spears" or fm == "Farm") and not postRemote and not warnedNoRemote then
		warnedNoRemote = true
		Library:Notify({ Title = "Remote", Description = "Không tìm thấy remote của game, chế độ remote không chạy", Time = 6 })
	end
	pcall(applyVisibility)
end

------------------------------------------------------------------ hồi phục (ragdoll / chết / thiếu nhân vật)
Recovery.CheckedAt = 0

local function recoveryTick()
	local now = os.clock()
	if now - Recovery.CheckedAt < 0.2 then return end
	Recovery.CheckedAt = now
	if not AutoFarm or (rewardsUI and rewardsUI.Visible) then
		Recovery.Blocked, Recovery.Reason, Recovery.StableAt = false, nil, nil
		return
	end

	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local reason
	if not (char and char.Parent and hrp and hrp.Parent and hum) then
		reason = "đang chờ nhân vật"
	elseif hum.Health <= 0 then
		reason = "đã chết"
	else
		local st = hum:GetState()
		if st == Enum.HumanoidStateType.FallingDown or st == Enum.HumanoidStateType.Ragdoll
			or st == Enum.HumanoidStateType.GettingUp or st == Enum.HumanoidStateType.Physics then
			reason = "ragdoll"
		end
	end

	if reason then
		Recovery.Blocked, Recovery.Reason, Recovery.StableAt = true, reason, nil
		return
	end
	if Recovery.Blocked then
		Recovery.StableAt = Recovery.StableAt or now
		if now - Recovery.StableAt < 0.4 then return end
		if Recovery.Reason == "ragdoll" then tapKey(Enum.KeyCode.Space) end
		Recovery.Blocked, Recovery.Reason = false, nil
	end
end

RunService.Heartbeat:Connect(function()
	pcall(recoveryTick)
end)

------------------------------------------------------------------ skill người (hotbar 1-5)
local skillState = { next = 1, retryAfter = {} }

local function skillTick()
	if not (Toggles.HumanSkills and Toggles.HumanSkills.Value) then return end
	if not AutoFarm or reloading or Recovery.Blocked then return end
	if char and char:GetAttribute("Shifter") ~= nil then return end -- đang là titan
	local hotbar = hudRoot() and findPath(hudRoot(), { "Hotbar" })
	if not hotbar then return end

	local now = os.clock()
	local awaken = Config.AwakeningSlot
	local bar, maxBar = tonumber(player:GetAttribute("Bar")), tonumber(player:GetAttribute("Max_Bar"))

	for off = 0, 4 do
		local slot = (skillState.next + off - 1) % 5 + 1
		local allowed = true
		if slot == awaken then
			-- thức tỉnh: chỉ khi bật và thanh đầy
			allowed = Toggles.Awakening.Value and bar and maxBar and maxBar > 0 and bar >= maxBar - 0.5
		end
		if allowed and now >= (skillState.retryAfter[slot] or 0) then
			local sk = hotbar:FindFirstChild("Skill_" .. slot)
			if sk then
				local cd = findPath(sk, { "Cooldown", "Label" })
				local sec = cd and tonumber(((cd.Text or ""):match("[%d%.]+")))
				local keyLabel = findPath(sk, { "Key", "Key" })
				local kc = (keyLabel and keyOf(keyLabel.Text)) or Enum.KeyCode[DIGITS[slot]]
				if (not sec or sec <= 1) and kc then
					tapKey(kc)
					skillState.retryAfter[slot] = now + 3
					skillState.next = slot % 5 + 1
					return
				end
			end
		end
	end
end

------------------------------------------------------------------ auto skip
local Chest = {} -- chỉ còn hàm bấm nút UI (dùng cho Retry)
local SKIP_WORDS = { "skip", "bỏ qua", "bo qua", "BỎ QUA", "BO QUA" }

local function strip(t)
	t = tostring(t or ""):gsub("<[^>]*>", "")
	t = t:gsub("^%s+", ""):gsub("%s+$", "")
	return t
end

local skipCache, skipScanAt = nil, 0
local function findSkipButton()
	-- đường chính (như cc.lua): Interface.Skip hiện là bấm ngay, không quét
	local iface = playerGui:FindFirstChild("Interface")
	local sk = iface and iface:FindFirstChild("Skip")
	if sk and sk:IsA("GuiObject") and isShown(sk) then return sk end
	if skipCache and skipCache.Parent and isShown(skipCache) then return skipCache end
	skipCache = nil
	-- nút Skip / Bỏ qua ở chỗ khác: quét thưa 2s/lần (trước đây 0.1s/lần quét cả PlayerGui)
	if os.clock() - skipScanAt < 2 then return nil end
	skipScanAt = os.clock()
	for _, d in ipairs(playerGui:GetDescendants()) do
		if (d:IsA("TextButton") or d:IsA("TextLabel")) and not d:IsDescendantOf(ScreenGui) and isShown(d) then
			local t = strip(d.Text)
			if #t > 0 and #t <= 30 then
				local low = t:lower()
				for _, w in ipairs(SKIP_WORDS) do
					if low:find(w, 1, true) or t:find(w, 1, true) then skipCache = d return d end
				end
			end
		end
	end
	return nil
end

local lastSkip = 0
local function skipTick()
	if not AutoSkip then return end
	local now = os.clock()
	if now - lastSkip < 0.05 then return end
	if not findSkipButton() then return end
	lastSkip = now
	tapKey(Config.SkipKey) -- thấy nút Skip / Bỏ qua là bấm E
end

------------------------------------------------------------------ webhook Discord
local httpReq = (syn and syn.request) or http_request or request or (fluxus and fluxus.request)
local EMOJI = { red = "🔴", gold = "🟡", blue = "🔵", purple = "🟣", common = "⚪" }

local function colorTag(c)
	if typeof(c) ~= "Color3" then return "common" end
	local h, sat, v = c:ToHSV()
	h = h * 360
	if sat < 0.2 or v < 0.25 then return "common" end
	if h < 20 or h >= 335 then return "red" end
	if h < 70 then return "gold" end
	if h < 250 then return "blue" end
	return "purple"
end

local function lineKind(d, t)
	if not t:find("%d") then return nil end
	local p = d.Parent
	local ctx = (d.Name .. " " .. (p and p.Name or "") .. " " .. ((p and p.Parent and p.Parent.Name) or "")):lower()
	local hay = t:lower() .. " " .. ctx
	if hay:find("exp", 1, true) or hay:find("xp", 1, true) then return "exp" end
	if hay:find("gem", 1, true) then return "gem" end
	for _, k in ipairs({ "gold", "coin", "money", "cash", "silver", "yen", "$" }) do
		if hay:find(k, 1, true) then return "money" end
	end
	return nil
end

local function collectRewards()
	local r = { exp = {}, gem = {}, money = {}, perk = {}, item = {} }
	if not rewardsUI then return r end
	local rows = {}
	for _, d in ipairs(rewardsUI:GetDescendants()) do
		if d:IsA("TextLabel") and isShown(d) and not d:FindFirstAncestorWhichIsA("GuiButton") then
			local t = strip(d.Text)
			if #t > 0 and #t <= 80 then rows[#rows + 1] = { d = d, t = t } end
		end
	end
	table.sort(rows, function(x, y)
		local ax, ay = x.d.AbsolutePosition, y.d.AbsolutePosition
		if math.abs(ax.Y - ay.Y) > 4 then return ax.Y < ay.Y end
		return ax.X < ay.X
	end)
	for _, row in ipairs(rows) do
		local kind = lineKind(row.d, row.t)
		if kind then
			table.insert(r[kind], row.t)
		else
			local tag = colorTag(row.d.TextColor3)
			if tag ~= "common" then
				table.insert(r.perk, EMOJI[tag] .. " " .. row.t)
			else
				table.insert(r.item, row.t)
			end
		end
	end
	return r
end

local function esc(s)
	return (tostring(s):gsub("([\\%*_~`|>])", "\\%1"))
end

-- gộp danh sách thành text (cắt theo dòng để không vỡ UTF-8; Discord giới hạn 1024 ký tự / field)
local function bullets(list, empty, plain)
	if #list == 0 then return empty or "—" end
	local out, len = {}, 0
	for i, s in ipairs(list) do
		local line = (plain and "" or "• ") .. esc(s)
		if len + #line + 1 > 960 then
			out[#out + 1] = ("… +%d mục nữa"):format(#list - i + 1)
			break
		end
		out[#out + 1] = line
		len += #line + 1
	end
	return table.concat(out, "\n")
end

local function progressBar(cur, mx, len)
	len = len or 12
	if not mx or mx <= 0 then return string.rep("▱", len) end
	local filled = math.clamp(math.floor(cur / mx * len + 0.5), 0, len)
	return string.rep("▰", filled) .. string.rep("▱", len - filled)
end

local function hasRare(r)
	for _, p in ipairs(r.perk) do
		if p:find(EMOJI.red, 1, true) or p:find(EMOJI.gold, 1, true) then return true end
	end
	return false
end

-- gửi webhook: kiểm tra mã trả về, tự thử lại 1 lần khi bị Discord giới hạn tốc độ (429)
local function postWebhook(url, payload)
	if not httpReq then return false, "no request" end
	local body = HttpService:JSONEncode(payload)
	for attempt = 1, 2 do
		local ok, res = pcall(httpReq, {
			Url = url,
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json" },
			Body = body,
		})
		if not ok then return false, tostring(res) end
		local code = 0
		if type(res) == "table" then
			code = tonumber(res.StatusCode or res.status_code or (res.Success and 204) or 0) or 0
		end
		if code >= 200 and code < 300 then return true, code end
		if code == 429 and attempt == 1 then
			local wait = 2
			pcall(function()
				local j = HttpService:JSONDecode(res.Body or "{}")
				wait = math.clamp(tonumber(j.retry_after) or wait, 0.5, 10)
			end)
			task.wait(wait)
		else
			return false, code
		end
	end
	return false, 429
end

local function validWebhook(url)
	return type(url) == "string" and (url:find("discord.com/api/webhooks/", 1, true) or url:find("discordapp.com/api/webhooks/", 1, true))
end

-- ===== webhook kiểu "Stats / Items / Account" (đọc phần thưởng bằng remote S_Rewards + Data Copy) =====
local WH = { perkRarity = {} }
for rarity, names in pairs({
	Legendary = { "Peerless Commander", "Indefatigable", "Tyrant's Stare", "Invincible", "Eviscerate", "Font of Vitality",
		"Flame Rhapsody", "Robust", "Sixth Sense", "Gear Master", "Carnifex", "Munitions Master", "Sanctified", "Wind Rhapsody",
		"Peerless Constitution", "Exhumation", "Warchief", "Peerless Focus", "Perfect Form", "Courage Catalyst", "Aegis",
		"Unparalleled Strength", "Perfect Soul" },
	Common = { "Cripple", "Lucky", "Enhanced Metabolism", "First Aid", "Mighty", "Fortitude", "Hollow", "Gear Beginner", "Enduring" },
	Epic = { "Munitions Expert", "Gear Expert", "Butcher", "Resilient", "Speedy", "Reckless Abandon", "Focus", "Stalwart Durability",
		"Adrenaline", "Safeguard", "Warrior", "Solo", "Mutilate", "Trauma Battery", "Hardy", "Unbreakable", "Siphoning",
		"Flawed Release", "Luminous", "Peerless Strength" },
	Rare = { "Blessed", "Gear Intermediate", "Unyielding", "Fully Stocked", "Forceful", "Lightweight", "Protection", "Mangle",
		"Experimental Shells", "Critical Hunter", "Tough", "Heightened Vitality" },
	Mythical = { "Everlasting Flame", "Heavenly Restriction", "Adaptation", "Maximum Firepower", "Soulfeed", "Kengo", "Black Flash",
		"Font of Inspiration", "Explosive Fortune", "Immortal", "Art of War", "Tatsujin", "Founder's Blessing", "Unwavering Belief" },
}) do
	for _, n in ipairs(names) do WH.perkRarity[n] = rarity end
end

function WH.commas(v)
	local n = tonumber((tostring(v):gsub(",", "")))
	if not n then return tostring(v) end
	local str = tostring(math.floor(math.abs(n) + 0.5))
	str = str:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	str = str:gsub("^,", "")
	return (n < 0 and "-" or "") .. str
end

local STAT_ICON = { critical = "🗡️", damage = "⚔️", time = "⏱️", titan = "💀", kill = "💀" }
local STAT_ORDER = { "critical", "damage", "time", "titan" }
local ITEM_ICON = { gold = "🪙", xp = "✨", gems = "💎", gem = "💎", bp_xp = "🎖️", pumpkin = "🎃" }
local ITEM_LABEL = { bp_xp = "Battlepass XP", xp = "XP", gems = "Gems" }

function WH.fetch()
	local out = { stats = {}, drops = {}, red = {} }
	if getRemote then
		local ok, res = pcall(function() return getRemote:InvokeServer("S_Rewards", "Get", true) end)
		if ok and type(res) == "table" and type(res.Obtained) == "table" then out.obtained = res.Obtained end
		local ok2, d = pcall(function() return getRemote:InvokeServer("Data", "Copy") end)
		if ok2 and type(d) == "table" then out.data = d end
	end
	local sf = rewardsUI and findPath(rewardsUI, { "Main", "Info", "Main", "Stats" })
	if sf then
		for _, v in ipairs(sf:GetChildren()) do
			local am = v:FindFirstChild("Amount")
			if v:IsA("Frame") and am and v:FindFirstChild("Stat") and am.Text ~= "" then
				out.stats[#out.stats + 1] = { name = (v.Name:gsub("_", " ")), val = am.Text }
			end
		end
	end
	-- item hiếm theo màu ô Rarity (đỏ = mythical) hoặc tên có chữ divine (cầu vồng)
	local itf = rewardsUI and findPath(rewardsUI, { "Main", "Info", "Main", "Items" })
	if itf then
		local byId = {}
		for id, nm in pairs((out.obtained and out.obtained.Drops) or {}) do byId[tostring(id)] = tostring(nm) end
		for _, v in ipairs(itf:GetChildren()) do
			local inner = v:IsA("Frame") and v:FindFirstChild("Main") and v.Main:FindFirstChild("Inner")
			local rar = inner and inner:FindFirstChild("Rarity")
			if rar then
				local id = tostring(v.Name):match("(%d+)$")
				local nm = (id and byId[id]) or v.Name
				if tostring(nm):lower():find("divine", 1, true) then
					out.red[#out.red + 1] = { name = nm, kind = "divine" }
				elseif rar.BackgroundColor3 == Color3.fromRGB(255, 0, 0) then
					out.red[#out.red + 1] = { name = nm, kind = "mythical" }
				end
			end
		end
	end
	return out
end

local function buildEmbed(isTest)
	local snap = (not isTest and Stage.final) or snapshot()
	local f = WH.fetch()
	local ob, data0 = f.obtained, f.data

	-- tiêu đề: Map - Objective
	local map = data0 and type(data0.Map) == "table" and data0.Map or nil
	local mapName = map and (map.Name or map.Map) or nil
	local objective = map and (map.Objective or map.Type) or nil
	local title = (mapName and objective) and (tostring(mapName) .. " - " .. tostring(objective))
		or (mapName and tostring(mapName)) or "Hoàn thành màn"
	if isTest then title = "[TEST] " .. title end

	local who = player.Name
	if player.DisplayName ~= player.Name then who = player.DisplayName .. " (@" .. player.Name .. ")" end
	who = esc(who)
	who = tog("WebhookHideName") and ("||" .. who .. "||") or ("**" .. who .. "**")

	-- Stats
	local stats = {}
	local used = {}
	for _, key in ipairs(STAT_ORDER) do
		for i, st in ipairs(f.stats) do
			if not used[i] and st.name:lower():find(key, 1, true) then
				used[i] = true
				stats[#stats + 1] = { name = st.name, val = st.val, icon = STAT_ICON[key] }
			end
		end
	end
	for i, st in ipairs(f.stats) do
		if not used[i] then stats[#stats + 1] = { name = st.name, val = st.val, icon = "📊" } end
	end
	if #stats == 0 then
		stats = {
			{ name = "Titans Killed", val = tostring(snap.killed), icon = "💀" },
			{ name = "Time Taken", val = fmtTime(snap.duration), icon = "⏱️" },
		}
	end

	-- Items
	local items, special = {}, {}
	local function addItem(icon, name, qty)
		items[#items + 1] = ("• %s %s: `x%s`"):format(icon, esc(name), WH.commas(qty))
	end
	if ob then
		for _, key in ipairs({ "Gold", "XP", "Gems", "BP_XP" }) do
			local v = ob[key]
			if type(v) == "number" and v > 0 then
				addItem(ITEM_ICON[key:lower()] or "🎁", ITEM_LABEL[key:lower()] or key, v)
			end
		end
		local extra = {}
		for k, v in pairs(ob) do
			if type(v) == "number" and v > 0 and k ~= "Gold" and k ~= "XP" and k ~= "Gems" and k ~= "BP_XP" then
				extra[#extra + 1] = k
			end
		end
		table.sort(extra)
		for _, k in ipairs(extra) do
			addItem(ITEM_ICON[k:lower()] or "🎁", ITEM_LABEL[k:lower()] or (k:gsub("_", " ")), ob[k])
		end
		-- perk: gộp theo tên + độ hiếm
		if type(ob.Perks) == "table" then
			local cnt, order = {}, {}
			for _, nm in ipairs(ob.Perks) do
				nm = tostring(nm)
				if not cnt[nm] then cnt[nm] = 0; order[#order + 1] = nm end
				cnt[nm] += 1
			end
			for _, nm in ipairs(order) do
				local r = WH.perkRarity[nm]
				local label = r and ("%s (%s)"):format(nm, r) or nm
				local icon = (r == "Mythical" and "🔴") or (r == "Legendary" and "🟡") or "🔮"
				addItem(icon, label, cnt[nm])
				if r == "Mythical" then special[#special + 1] = { name = nm, kind = "mythical-perk" } end
				if r == "Legendary" then special[#special + 1] = { name = nm, kind = "legendary-perk" } end
			end
		end
		-- vật phẩm rớt
		if type(ob.Drops) == "table" then
			local cnt, order = {}, {}
			for _, nm in pairs(ob.Drops) do
				nm = tostring(nm)
				if not cnt[nm] then cnt[nm] = 0; order[#order + 1] = nm end
				cnt[nm] += 1
			end
			table.sort(order)
			for _, nm in ipairs(order) do
				local low = nm:lower()
				local icon = "📦"
				if low:find("divine", 1, true) then
					icon = "🌈"
					special[#special + 1] = { name = nm, kind = "divine" }
				end
				addItem(icon, nm, cnt[nm])
			end
		end
		if type(ob.Chests) == "table" then
			for nm, q in pairs(ob.Chests) do
				if type(q) == "number" and q > 0 then addItem("🧰", "Chest " .. tostring(nm), q) end
			end
		end
	else
		-- không đọc được remote: dùng chữ trên UI phần thưởng
		local r = collectRewards()
		for _, group in ipairs({ r.money, r.exp, r.gem, r.perk, r.item }) do
			for _, t in ipairs(group) do items[#items + 1] = "• " .. esc(t) end
		end
	end
	for _, rr in ipairs(f.red) do special[#special + 1] = { name = rr.name, kind = rr.kind } end
	if #items == 0 then items[1] = "• —" end
	if #items > 40 then
		local rest = #items - 40
		for i = #items, 41, -1 do items[i] = nil end
		items[#items + 1] = ("… +%d mục nữa"):format(rest)
	end

	-- Account
	local acc = {}
	local sd
	if data0 and type(data0.Slots) == "table" then
		sd = data0.Slots[player:GetAttribute("Slot") or data0.Current_Slot]
	end
	local cur = sd and sd.Currency or {}
	local prog = sd and sd.Progression or {}
	acc[#acc + 1] = ("• 🪙 Gold: `%s`"):format(WH.commas(cur.Gold or 0))
	acc[#acc + 1] = ("• 💎 Gems: `%s`"):format(WH.commas(cur.Gems or 0))
	acc[#acc + 1] = ("• 🏆 Level: `%s`"):format(tostring(prog.Level or "—"))
	if prog.Prestige then acc[#acc + 1] = ("• 👑 Prestige: `%s`"):format(tostring(prog.Prestige)) end
	acc[#acc + 1] = ("• 🏷️ Title: `%s`"):format(tostring((sd and sd.Title) or player:GetAttribute("Title") or "—"))
	local flagged = player:GetAttribute("Blacklisted") == true or player:GetAttribute("Exploiter") == true
	acc[#acc + 1] = ("• 🛡️ Status: `%s`"):format(flagged and "Flagged" or "Safe")

	-- độ hiếm cao nhất + banner
	local lvl, banner, seenSp = 0, {}, {}
	for _, sp in ipairs(special) do
		local key = sp.name .. "|" .. (sp.kind:find("divine", 1, true) and "d" or (sp.kind:find("mythical", 1, true) and "m" or sp.kind))
		if seenSp[key] then continue end
		seenSp[key] = true
		if sp.kind == "divine" then
			lvl = math.max(lvl, 4); banner[#banner + 1] = "🌈 **DIVINE** — " .. esc(sp.name)
		elseif sp.kind == "mythical-perk" or sp.kind == "mythical" then
			lvl = math.max(lvl, 3); banner[#banner + 1] = "🔴 **MYTHICAL** — " .. esc(sp.name)
		elseif sp.kind == "legendary-perk" then
			lvl = math.max(lvl, 2); banner[#banner + 1] = "🟡 **Legendary** — " .. esc(sp.name)
		end
	end
	local color = (lvl == 4 and 0xFF4DFF) or (lvl == 3 and 0xE74C3C) or (lvl == 2 and 0xF1C40F) or 0x9B59B6

	local lines = {}
	if #banner > 0 then
		lines[#lines + 1] = table.concat(banner, "\n")
		lines[#lines + 1] = ""
	end
	lines[#lines + 1] = "🧍 **Player:** " .. who
	lines[#lines + 1] = ""
	lines[#lines + 1] = "**Stats**"
	for _, st in ipairs(stats) do
		lines[#lines + 1] = ("• %s %s: `%s`"):format(st.icon, esc(st.name), WH.commas(st.val))
	end
	lines[#lines + 1] = ""
	lines[#lines + 1] = "**Items**"
	for _, l in ipairs(items) do lines[#lines + 1] = l end
	lines[#lines + 1] = ""
	lines[#lines + 1] = "**Account**"
	for _, l in ipairs(acc) do lines[#lines + 1] = l end

	local content
	if lvl >= 3 then
		content = (lvl == 4 and "🌈 DIVINE DROP!" or "🔴 MYTHICAL DROP!") .. (tog("WebhookPing") and " @everyone" or "")
	end

	return {
		title = title,
		description = table.concat(lines, "\n"),
		color = color,
		thumbnail = { url = ("https://www.roblox.com/headshot-thumbnail/image?userId=%.0f&width=150&height=150&format=png"):format(player.UserId) },
		footer = { text = ("DxZHub · AOTR · #%d | %s"):format(math.max(Session.stages, 1), os.date("%H:%M")) },
		timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
	}, content
end

sendWebhook = function(isTest)
	local url = Options.WebhookUrl and Options.WebhookUrl.Value or ""
	url = tostring(url):gsub("%s+", "")
	if not validWebhook(url) then
		Library:Notify({ Title = "Webhook", Description = "Link webhook chưa đúng", Time = 4 })
		return
	end
	if not httpReq then
		Library:Notify({ Title = "Webhook", Description = "Executor không có request/http_request", Time = 4 })
		return
	end
	local okBuild, embed, content = pcall(buildEmbed, isTest)
	if not okBuild then
		warn("[DxZHub] Lỗi tạo nội dung webhook: " .. tostring(embed))
		Library:Notify({ Title = "Webhook", Description = "Lỗi tạo nội dung (xem F9)", Time = 4 })
		return
	end
	local ok, info = postWebhook(url, {
		username = "DxZHub",
		content = content,
		allowed_mentions = { parse = (content and tog("WebhookPing")) and { "everyone" } or {} },
		embeds = { embed },
	})
	if isTest or not ok then
		Library:Notify({
			Title = "Webhook",
			Description = ok and "Đã gửi" or ("Gửi lỗi (" .. tostring(info) .. ")"),
			Time = 4,
		})
	end
end

-- in toàn bộ chữ trong UI phần thưởng (kèm đường dẫn + màu) để chỉnh bộ đọc cho đúng game
dumpRewards = function()
	local root = rewardsUI or findPath(playerGui, { "Interface" }) or playerGui
	local out = {}
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			local t = strip(d.Text)
			if #t > 0 and #out < 300 then
				out[#out + 1] = ("%s | %q | %s | hien=%s | %s"):format(
					relPath(d), t, colorTag(d.TextColor3), tostring(isShown(d)), tostring(d.TextColor3))
			end
		end
	end
	local text = table.concat(out, "\n")
	print("[DxZHub] DUMP UI:\n" .. text)
	local copied = false
	if typeof(setclipboard) == "function" then copied = pcall(setclipboard, text) end
	Library:Notify({
		Title = "Dump UI",
		Description = (copied and "Đã copy vào clipboard" or "Xem trong F9 console") .. " (" .. #out .. " dòng)",
		Time = 5,
	})
end

-- luồng màn thưởng: gửi webhook -> (mới cho phép retry)
local RW = { since = nil, sent = false }
local function rewardsReady(open)
	local now = os.clock()
	if not open then
		RW.since, RW.sent = nil, false
		return false
	end
	RW.since = RW.since or now
	if not tog("WebhookOn") then return true end
	if not RW.sent and now - RW.since >= 0.15 then
		RW.sent = true
		task.spawn(function() pcall(sendWebhook, false) end)
	end
	return RW.sent
end

------------------------------------------------------------------ Settings: chạy nhanh / nhảy cao / anti afk
player.Idled:Connect(function()
	if not tog("AntiAFK") then return end
	pcall(function()
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new())
	end)
end)

local moveOrig = { char = nil }
RunService.Heartbeat:Connect(function()
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	if moveOrig.char ~= char then moveOrig = { char = char } end

	if tog("SpeedOn") then
		moveOrig.ws = moveOrig.ws or hum.WalkSpeed
		hum.WalkSpeed = Options.SpeedVal.Value
	elseif moveOrig.ws then
		hum.WalkSpeed = moveOrig.ws
		moveOrig.ws = nil
	end

	if tog("JumpOn") then
		moveOrig.jp = moveOrig.jp or hum.JumpPower
		hum.UseJumpPower = true
		hum.JumpPower = Options.JumpVal.Value
	elseif moveOrig.jp then
		hum.JumpPower = moveOrig.jp
		moveOrig.jp = nil
	end
end)

-- auto execute: xếp hàng script chạy lại sau teleport
player.OnTeleport:Connect(function()
	if not tog("AutoExecute") then return end
	local q = (syn and syn.queue_on_teleport) or queue_on_teleport or (fluxus and fluxus.queue_on_teleport)
	local url = Mode.scriptUrl
	if not q or url == "" then return end
	pcall(q, ('loadstring(game:HttpGet(%q))()'):format(url))
end)

------------------------------------------------------------------ chống kẹt: lâu không kill thì tự chết để reset ván
local function giveUpToTitan()
	Library:Notify({ Title = "Chống kẹt", Description = "Lâu không kill, tự nạp mình cho titan để reset", Time = 5 })
	reloading = true -- tạm dừng farm
	setSpace(false)
	local t0 = os.clock()
	while os.clock() - t0 < 25 do
		refreshChar()
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hrp or (hum and hum.Health <= 0) then break end
		local folder = workspace:FindFirstChild("Titans")
		local best, bestD
		if folder then
			for _, m in ipairs(folder:GetChildren()) do
				local r = m:IsA("Model") and titanRoot(m)
				if r then
					local d = (r.Position - hrp.Position).Magnitude
					if not bestD or d < bestD then best, bestD = r, d end
				end
			end
		end
		if best then hrp.CFrame = best.CFrame * CFrame.new(0, 0, -4) end
		task.wait(0.5)
	end
	reloading = false
	Stats.LastKillAt = os.clock()
end

local function watchdogTick(rewardsOpen)
	local idle = reloading or Recovery.Blocked or rewardsOpen or not AutoFarm
	if idle or not (Toggles.Watchdog and Toggles.Watchdog.Value) then
		Stats.LastKillAt = os.clock()
		return
	end
	local limit = Options.NoKillMin.Value * 60
	if os.clock() - Stats.LastKillAt > limit then
		giveUpToTitan()
	end
end

------------------------------------------------------------------ vòng lặp nền
task.spawn(function()
	local once = false
	local lastUI, lastScan, lastSync = 0, 0, 0
	local wasRewards = false
	while true do
		local ok, err = pcall(function()
			if not hrp or not hrp.Parent then refreshChar() end

			if os.clock() - lastSync >= 0.5 then
				lastSync = os.clock()
				syncMode()
			end

			if os.clock() - lastUI >= 2 then
				lastUI = os.clock()
				refreshUI()
			end
			-- chuyển màn: hiện màn thưởng = chốt thống kê, đóng màn thưởng = bắt đầu màn mới
			local rOpen = (rewardsUI and rewardsUI.Visible) and true or false
			Stage.locked = rOpen
			if rOpen and not wasRewards then pcall(onStageEnd) end
			if wasRewards and not rOpen then
				resetStage()
				Progress.cur, Progress.max = nil, nil
			end
			wasRewards = rOpen

			if os.clock() - lastScan >= 1 then
				lastScan = os.clock()
				scanNapes()
			end

			updateMission()
			updateTitanLabel()

			local rewardsOpen = rewardsUI and rewardsUI.Visible

			-- thay kiếm / nạp gas (đọc HUD, giữ R, tele vào trạm Refill khi hết kiếm dự trữ hoặc hết gas)
			if (AutoReload or Mode.weapon == "Spears") and AutoFarm and not rewardsOpen then
				supplyTick()
			end
			skillTick()
			watchdogTick(rewardsOpen)

		end)
		if not ok then
			warn("[AutoFarm] Lỗi trong vòng lặp: " .. tostring(err))
			reloading = false
			if hrp then hrp.Anchored = false end
		end
		task.wait(0.1)
	end
end)

------------------------------------------------------------------ bấm nút bằng UI (dùng cho Retry)
function Chest.uiTapKey(kc)
	VIM:SendKeyEvent(true, kc, false, game)
	VIM:SendKeyEvent(false, kc, false, game)
end

-- lần 1 signal (bắn thẳng sự kiện của nút, không cần toạ độ), lần 2 select + Return, lần 3 chuột ảo, rồi lặp lại
Chest.MODES = { "enter", "enter+mouse", "enter+signal" } -- Open / Finish: giữ y như bản fix6 (lần 1 chỉ Enter; còn thấy nút thì Enter + chuột; rồi Enter + signal)
function Chest.pressTry(btn, n)
	Chest.uiPress(btn, Chest.MODES[((n or 1) - 1) % #Chest.MODES + 1])
end

function Chest.uiPress(btn, mode)
	if not btn then return end
	local function mouse()
		local sg = btn:FindFirstAncestorWhichIsA("ScreenGui")
		local dy = (sg and sg.IgnoreGuiInset) and 0 or GuiService:GetGuiInset().Y
		local p = btn.AbsolutePosition + btn.AbsoluteSize / 2
		VIM:SendMouseButtonEvent(p.X, p.Y + dy, 0, true, game, 1)
		task.wait(0.05)
		VIM:SendMouseButtonEvent(p.X, p.Y + dy, 0, false, game, 1)
	end
	local function signal()
		local fired = false
		if typeof(getconnections) == "function" then
			for _, sig in ipairs({ "MouseButton1Click", "Activated", "MouseButton1Down" }) do
				local ok, conns = pcall(getconnections, btn[sig])
				if ok and #conns > 0 then
					for _, c in ipairs(conns) do pcall(function() c:Fire() end) end
					fired = true
					break
				end
			end
		end
		if not fired and typeof(firesignal) == "function" then
			fired = pcall(firesignal, btn.MouseButton1Click)
		end
		return fired
	end
	-- fire: bắn TẤT CẢ signal của nút (Click / Activated / Down / Up). Cách cũ chỉ bắn signal đầu tiên có kết nối,
	-- mà nút Retry có thể nghe ở Activated nên bấm trượt, phải đi vòng qua Enter / chuột
	local function fireAll()
		local fired = false
		local SIGS = { "MouseButton1Click", "Activated", "MouseButton1Down", "MouseButton1Up" }
		if typeof(firesignal) == "function" then
			for _, sig in ipairs(SIGS) do
				if pcall(firesignal, btn[sig]) then fired = true end
			end
		end
		if not fired and typeof(getconnections) == "function" then
			for _, sig in ipairs(SIGS) do
				local ok, conns = pcall(getconnections, btn[sig])
				if ok and type(conns) == "table" then
					for _, c in ipairs(conns) do
						if pcall(function() c:Fire() end) then fired = true end
					end
				end
			end
		end
		return fired
	end
	-- Enter: chọn nút rồi nhấn Return (như Gotha Hub) - luôn đi kèm mọi lần bấm
	local function enter()
		if GuiService.MenuIsOpen then Chest.uiTapKey(Enum.KeyCode.Escape) task.wait(0.1) end
		GuiService.SelectedObject = btn
		task.wait(0.05)
		Chest.uiTapKey(Enum.KeyCode.Return)
		task.wait(0.03)
		if GuiService.SelectedObject == btn then GuiService.SelectedObject = nil end
	end
	if not btn:IsA("GuiButton") then mouse() return end
	local first = true
	for part in tostring(mode):gmatch("[^+]+") do
		if not first then task.wait(0.06) end
		first = false
		if part == "enter" or part == "select" then
			enter()
		elseif part == "fire" then
			if not fireAll() then mouse() end
		elseif part == "signal" then
			if not signal() then mouse() end
		else
			mouse()
		end
	end
end

------------------------------------------------------------------ Retry + Skip: vòng lặp riêng 0.1s (không phụ thuộc vòng lặp nặng ở trên)
task.spawn(function()
	local once = false
	local rwSeenAt = nil
	while true do
		task.wait(0.04)
		pcall(function()
			-- tìm lại UI thưởng / nút Retry ngay khi chưa có (trước đây phải chờ tới 2s)
			if not rewardsUI or not rewardsUI.Parent then
				refreshUI()
			end

			skipTick() -- thấy nút Skip / Bỏ qua là bấm E ngay

			if not rewardsUI then return end
			if not rewardsUI.Visible then
				once = false
				rwSeenAt = nil
				return
			end
			rwSeenAt = rwSeenAt or os.clock()
			if AutoRetry and not once and rewardsReady(true) then
				once = true
				print(("[DxZ Retry] remote Retry Add: màn thưởng hiện cách đây %.2fs | loại ván: %s"):format(
					os.clock() - rwSeenAt, tostring(getMatchType and getMatchType() or "?")))
				setSpace(false)
				currentTarget = nil
				gatherPoint, gatherXZ = nil, nil
				missionLabel = nil
				Progress.cur, Progress.max = nil, nil
				-- Retry bằng remote: gửi Functions Retry Add, gửi lại mỗi 1.5s tới khi màn thưởng biến mất
				task.spawn(function()
					local tStart = os.clock()
					while rewardsUI and rewardsUI.Visible and os.clock() - tStart < 25 and getRemote do
						task.spawn(function()
							Mode.lastRetryAt = os.clock()
							local ok, res = pcall(function() return getRemote:InvokeServer("Functions", "Retry", "Add") end)
							if not Mode.retryLogged then Mode.retryLogged = true; print("[DxZ Retry] Retry Add ->", ok, res) end
						end)
						local t0 = os.clock()
						while os.clock() - t0 < 1.5 and rewardsUI and rewardsUI.Visible do task.wait(0.05) end
					end
					once = false -- màn thưởng vẫn còn thì thử lại
				end)
			end
		end)
	end
end)

------------------------------------------------------------------ tự ẩn UI sau khi load xong (chỉ 1 lần)
task.spawn(function()
	task.wait(1.5) -- chờ UI + config autoload dựng xong
	if Toggles.AutoHideUI and Toggles.AutoHideUI.Value then
		pcall(function() Library:Toggle(false) end)
		task.wait(0.3)
		if Library.Toggled then pcall(function() Library:Toggle() end) end
	end
end)

