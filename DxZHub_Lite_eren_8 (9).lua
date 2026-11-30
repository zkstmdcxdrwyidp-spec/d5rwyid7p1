-- v8: bỏ sóng tròn lúc gầm | 3s sét quanh Eren -> tia sét TO đánh 1.5s rung -> nổ | Eren loading nhỏ + dời lên | Eren dời lên | tia sáng lan từ chỗ sét ra hai bên | rung mạnh lúc nổ rồi giảm dần
-- v7i: sửa lỗi Eren (cầm áo) không hiện ở loading (biến LOADING khai báo sau chỗ dùng) | sét chạm đất -> lóe sáng -> nổ
-- v7h: sét chạm đất là nổ cùng lúc | cảnh báo console nếu ảnh Eren lính (loading) không tải được
-- v7g: thêm lại loading Eren lính (5s), bỏ màn chờ DxZ, nổ ngay 0.1s sau khi sét chạm
-- v7f: bỏ màn loading giả Eren lính (vào thẳng Eren trong khung -> sét -> nổ -> tối -> titan gầm -> UI)
-- v7e: nạp ảnh có CACHE + tải nền song song (boot nhanh, Eren hiện ngay khi load xong) | boot screen giữ tới khi Eren sẵn sàng | Retry / Auto Start / Auto Lobby / Kaitun-lobby chỉ chạy SAU khi UI hiện | intro: sáng+sét tăng dần từ lúc tay giơ, tối 1s, mắt sáng -> titan hiện -> gầm x2 (sóng âm, rung, khói, kính)
-- v7d6: UI v9: intro mới (Eren trong khung -> sét đánh -> khung vỡ -> ĐEN full màn hình -> Eren mở mắt, gầm -> cửa sổ lùi về, UI tụ lại) | nút "Bỏ qua" chỉ hiện lúc animation đang chạy | toggle "Auto skip animation" ở Setting > General (MISC)
-- v7d5: Eren nền đổi sang bản HTML mới (đầu + hàm há mồm + mí chớp theo cách của UI Lite) | Eren gầm: UI rung nhẹ; khi UI đóng thì logo rung nhẹ + vòng tròn trắng lan ra như lúc gầm
-- v7d3: intro loading (cục sáng bay tới chỗ UI -> nổ thành logo -> UI bung ra) | tab + nền Eren tối theo tông | mở UI thì UI rõ, nền game mờ (tắt intro: getgenv().DxZ_NoIntro = true)
-- AoT Auto Farm | DxZHub Lite v7b (UI mới DxZ) | gốc: Lite v6 (Auto Cannon Def Eren = logic bản Mini)
-- v7c: trang chủ + thẻ module + mục bớt đơn điệu (tông trắng đen) | v7b: Kaitun hiện lại, thêm module Auto Prestige, MISC chuyển sang Setting/Config, thẻ Module thiết kế lại
-- Startup guard: wait for Roblox/player, stop the previous copy, and avoid stale workspace markers.
-- ĐỔI link này thành repo của bạn (thư mục images)
local DXZ_BASE = "https://raw.githubusercontent.com/kemmc312-crypto/mikasa/main/images/"
do
	local DXZ_CACHE_VER = "v7e" -- đổi số này nếu bạn thay ảnh trên repo (ép tải lại)
	local env = (getgenv and getgenv()) or _G
	local mem = env.DxZ_ImgMem or {} -- cache RAM: chạy lại script trong cùng phiên thì khỏi tải
	env.DxZ_ImgMem = mem
	local state, queued = {}, {}
	local function validImg(b) return type(b) == "string" and #b > 64 and (b:sub(1, 4) == "\137PNG" or b:sub(1, 2) == "\255\216") end
	local function cacheFile(name) return "DxZ_c_" .. DXZ_CACHE_VER .. "_" .. name end
	local function fetch(name)
		if mem[name] then return mem[name] end
		local cf = cacheFile(name)
		local okc, d = pcall(function() if isfile and readfile and isfile(cf) then return readfile(cf) end end) -- cache trên đĩa
		if okc and validImg(d) then mem[name] = d return d end
		local body = game:HttpGet(DXZ_BASE .. name)
		if validImg(body) then
			mem[name] = body
			pcall(function() if writefile then writefile(cf, body) end end)
		end
		return body
	end
	function DxZImg(name)
		if mem[name] then return mem[name] end
		if state[name] == "busy" then -- đang có luồng nền tải đúng ảnh này: chờ nó
			local w0 = os.clock()
			while state[name] == "busy" and os.clock() - w0 < 25 do task.wait() end
			if mem[name] then return mem[name] end
		end
		return fetch(name)
	end
	function DxZPrefetch(list, workers) -- tải nền song song (nhiều luồng) ngay khi execute
		local q, qi = {}, 0
		for _, n in ipairs(list) do if not mem[n] and not queued[n] then queued[n] = true; q[#q + 1] = n end end
		for _ = 1, workers or 4 do
			task.spawn(function()
				while true do
					qi = qi + 1
					local n = q[qi]
					if not n then return end
					if not mem[n] then
						state[n] = "busy"
						pcall(fetch, n)
						state[n] = "done"
					end
					task.wait()
				end
			end)
		end
	end
end
do
	if not game:IsLoaded() then game.Loaded:Wait() end
	local bootPlayers = game:GetService("Players")
	local bootPlayer = bootPlayers.LocalPlayer or bootPlayers.PlayerAdded:Wait()
	if not bootPlayer then warn("[DxZHub] LocalPlayer chưa sẵn sàng") return end
	local bootEnv = (getgenv and getgenv()) or _G
	if type(bootEnv.DxZHubStop) == "function" then pcall(bootEnv.DxZHubStop) end
	bootEnv.DxZHubRunToken = {}
end

-- [7d4] MÀN CHỜ HIỆN NGAY khi execute (trước khi nạp 1.2MB code + chờ remote). Load thật chạy nền phía sau;
-- load xong -> màn load giả (Eren) -> UI. Màn chờ này tự mờ đi khi intro bắt đầu.
do
	local env = (getgenv and getgenv()) or _G
	env.DxZ_T0 = os.clock() -- mốc để đo thời gian (test)
	pcall(function() -- [v9] nhớ toggle "Auto skip animation" giữa các lần chạy
		if isfile and readfile and isfile("DxZ_autoskip.txt") then env.DxZ_AutoSkip = readfile("DxZ_autoskip.txt"):find("1") ~= nil end
	end)
	if not env.DxZ_NoIntro and env.DxZ_BootScreen == true then -- [v7g] màn chờ "DxZ HUB ĐANG TẢI" đã TẮT (đặt getgenv().DxZ_BootScreen = true để bật lại)
		pcall(function()
			if env.DxZBootGui then pcall(function() env.DxZBootGui:Destroy() end) end
			local g = Instance.new("ScreenGui")
			g.Name = "DxZBoot"; g.ResetOnSpawn = false; g.IgnoreGuiInset = true; g.DisplayOrder = 998
			pcall(function() if syn and syn.protect_gui then syn.protect_gui(g) end end)
			local parent
			pcall(function() parent = (gethui and gethui()) or game:GetService("CoreGui") end)
			g.Parent = parent or game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
			env.DxZBootGui = g
			local bgf = Instance.new("Frame")
			bgf.Size = UDim2.fromScale(1, 1); bgf.BackgroundColor3 = Color3.new(0, 0, 0)
			bgf.BackgroundTransparency = 0.35; bgf.BorderSizePixel = 0; bgf.Parent = g
			local t = Instance.new("TextLabel")
			t.AnchorPoint = Vector2.new(0.5, 0.5); t.Position = UDim2.fromScale(0.5, 0.47); t.Size = UDim2.fromOffset(400, 40)
			t.BackgroundTransparency = 1; t.Text = "DxZ HUB"; t.Font = Enum.Font.GothamBold; t.TextSize = 32
			t.TextColor3 = Color3.new(1, 1, 1); t.Parent = bgf
			local s = Instance.new("TextLabel")
			s.AnchorPoint = Vector2.new(0.5, 0.5); s.Position = UDim2.fromScale(0.5, 0.53); s.Size = UDim2.fromOffset(400, 24)
			s.BackgroundTransparency = 1; s.Text = "ĐANG TẢI"; s.Font = Enum.Font.Gotham; s.TextSize = 16
			s.TextColor3 = Color3.fromRGB(190, 190, 195); s.Parent = bgf
			local trk = Instance.new("Frame")
			trk.AnchorPoint = Vector2.new(0.5, 0.5); trk.Position = UDim2.fromScale(0.5, 0.58); trk.Size = UDim2.fromOffset(220, 3)
			trk.BackgroundColor3 = Color3.fromRGB(50, 50, 56); trk.BorderSizePixel = 0; trk.ClipsDescendants = true; trk.Parent = bgf
			local bar = Instance.new("Frame")
			bar.Size = UDim2.fromScale(0.3, 1); bar.BackgroundColor3 = Color3.new(1, 1, 1); bar.BorderSizePixel = 0; bar.Parent = trk
			local dying = false
			task.spawn(function() -- thanh chạy qua lại + dấu chấm (load thật nặng vẫn mượt vì có nhịp task.wait)
				local t0 = os.clock()
				while g.Parent and not dying do
					local x = (os.clock() - t0) * 0.9 % 1.3 - 0.3
					bar.Position = UDim2.fromScale(x, 0)
					s.Text = "ĐANG TẢI" .. string.rep(".", math.floor((os.clock() - t0) * 3) % 4)
					task.wait()
				end
			end)
			env.DxZBootKill = function() -- gọi khi load thật xong + intro bắt đầu: mờ dần rồi gỡ
				if dying then return end
				dying = true
				pcall(function()
					local ti = TweenInfo.new(0.5)
					local TS = game:GetService("TweenService")
					TS:Create(bgf, ti, { BackgroundTransparency = 1 }):Play()
					TS:Create(t, ti, { TextTransparency = 1 }):Play()
					TS:Create(s, ti, { TextTransparency = 1 }):Play()
					TS:Create(trk, ti, { BackgroundTransparency = 1 }):Play()
					TS:Create(bar, ti, { BackgroundTransparency = 1 }):Play()
				end)
				task.delay(0.6, function() pcall(function() g:Destroy() end) end)
			end
			task.delay(50, function() if env.DxZBootKill then env.DxZBootKill() end end) -- chốt an toàn nếu script lỗi giữa chừng
		end)
	end
end

-- [v7e] tải trước toàn bộ ảnh (nền Eren, logo, ảnh intro) song song với lúc nạp code -> không còn đợi tải lúc dựng UI / lúc bắt đầu intro
DxZPrefetch({
	"bg_base.jpg", "bg_blink1.png", "bg_blink2.png", "bg_blink3.png", "bg_jaw.png", "bg_hair.png", "bg_glow.png", "bg_flare.png", "bg_shard2.png", "logo.png",
	"eren_body.png", "eren_head.png", "eren_head_blink.png", "eren_hair.png", "eren_hair_tail.png", "intro_eBase.png", "intro_eHand.png", "intro_eHead.png", "fx_explosion.png",
}, 4)

-- Blade: bay theo titan con, ưu tiên titan con trước boss; Colossal Phase 2 bay vòng trên boss.
-- Đánh: gom 9 nape + remote Slash / Hitboxes Register (multi hit) + click giữa màn hình.
-- Refill: dùng lại cơ chế DxZ gốc; Tele hoặc Fly tới trạm, bấm R rồi quay về vị trí cũ ở trên đầu titan.

local AutoFarm = true
local AutoRetry = true
local AutoReload = true -- thay kiếm khi hỏng (R)
local AutoRefill = true -- tới trạm nạp khi hết gas / hết bộ kiếm
local MultiHit = true
local Noclip = true   -- noclip khi bay
local AutoSkip = true
local MultiHitCount = 9  -- số nape gom tối đa (1-9)

local Config = {
	NapeScale = 0.5,    -- nhân với size gốc của nape (nhỏ lại khi < 1)
	Height = 300,       -- nape cao hơn đầu titan bao nhiêu stud
	Speed = 500,        -- tốc độ bay (stud/giây)
	OrbitRadius = 50,   -- bay vòng quanh điểm gom: bán kính (stud)
	OrbitSpeed = 200,   -- tốc độ bay vòng (stud/giây)
	ClickDelay = 0,  -- giây giữa mỗi lần click
	ClickRange = 60,    -- trong khoảng cách này mới auto M1
		SkipKey = Enum.KeyCode.E, -- phím bấm khi thấy nút Skip / Bỏ qua
	HeadName = "Head",  -- tên part đầu của titan
	TargetTimeout = 0, -- đứng đánh 1 con quá số giây này mà đếm không tăng thì bỏ qua (0 = tắt)
	TargetSkip = 0,     -- số giây bỏ qua con đó (0 = chém tiếp tới khi đếm tăng)

	-- MultiHitPoint = Vector3.new(x, y, z), -- bỏ comment để cố định điểm gom (mặc định: ngay trên chỗ bạn đứng, cao hơn đầu titan Config.Height)

	-- bộ đếm nhiệm vụ: để trống = tự dò, hoặc ghi path trong PlayerGui nếu tự dò sai
	MissionPath = "",

	-- thanh máu boss raid: để trống = tự dò (nhãn có chữ "titan" nằm giữa phía trên màn hình),
	-- hoặc ghi path trong PlayerGui nếu tự dò sai
	BossBarPath = "",
}

Config.CannonImpactCount = 10  -- số lần báo Impact ngay sau khi bắn (logic pháo: 10), mỗi sự kiện Impact sau đó báo thêm 1 lần
Config.BossLeadDist = 120        -- Wave / Raid có boss: lệch bao nhiêu stud (xa HQ / refills) để boss đi theo mình
Config.WaveLeadDist = 160        -- Wave: lệch bao nhiêu stud khỏi đầu boss, về phía xa HQ + refills (Raid dùng BossLeadDist)
Config.BossLureDown = 30         -- boss chạy về refills: hạ xuống cao hơn đầu boss bấy nhiêu stud
Config.BossLureHold = 1          -- ...tele giữ ở đó bấy nhiêu giây rồi tele lên lại
Config.BossNearRefill = 250      -- boss cách refills / HQ trong bán kính này (và đang tới gần) thì mồi
Config.RemoteSlashGap = 0.9      -- giây giữa 2 lần chém (remote)
Config.RemoteRange = 300         -- khoảng cách (3D) tối đa tới nape để gửi đòn đánh
-- titan đang harden / bất tử: bỏ qua (không gom nape, không gửi đòn). Tên dưới đây là đoán, sửa theo kết quả DumpEffects
Config.HardenAttrs = { "Hardened", "Hardening", "IsHardened", "IsHardening", "Crystallized", "Invulnerable", "Invincible", "Immune", "Blocking", "IFrames" }
Config.HardenEffectNames = { "harden", "crystal" }  -- chữ thường: tên con trong model.Effects chứa chuỗi này = đang harden
Config.HardenMaxHold = 3                            -- harden liên tục quá số giây này thì vẫn đánh (chống kẹt)
Config.ThunderHeight = 150       -- độ cao teleport của Thunder Spear so với đầu titan
Config.ExplodeArg = 2.5          -- tham số thứ 3 của S_Explode (copy từ Senden, chưa rõ nghĩa)
Config.CannonRestSeconds = 4      -- Blade: bắn pháo xong thoát ra, bay trên pháo + auto chém đúng 4s rồi bắn tiếp
Config.CannonHoverHeight = 15     -- Blade: bay cao hơn pháo 15 stud rồi dao động
Config.CannonOscSpeed = 500       -- Blade: tốc độ dao động LÊN XUỐNG khi bay trên pháo / Eren (stud/s)
Config.CannonOscAmp = 10          -- Blade: biên độ dao động lên xuống (± stud quanh độ cao 15)
Config.CannonSkillSlots = { [2] = true, [3] = true } -- trong lúc ngồi pháo chỉ dùng skill ô 2 và 3
Config.ThunderCannonMin = 5       -- Thunder: vùng Eren có >= 5 titan thì S_Fire + S_Explode
Config.ThunderCannonP1Min = 4     -- Colossal phase 1: vùng Eren có >= 4 titan con thì bắn 1 spear (S_Fire) rồi S_Explode ThunderCannonHits (8) nape
Config.ThunderLastSpearTitans = true -- còn đúng 1 spear: bắn 8 titan con (gần Eren trước) rồi mới đi nạp
Config.ThunderBossSpears = 7        -- có >= 7 spear (vừa nạp đầy): bắn boss Colossal 1 phát (S_Fire + 8 S_Explode)
Config.ThunderBossGap = 1.5         -- nghỉ giữa 2 phát bắn boss (s)
Config.ColossalSkillCd = 80         -- Colossal raid: skill 2 / 3 spam tới khi dùng được thì nghỉ bấy nhiêu giây rồi spam lại; sang phase 2 thì dừng
Config.ThunderCannonDeep = 50     -- Thunder: 1 titan lọt vào <= 50 stud quanh Eren thì nổ thêm 1 phát (8 hit), ưu tiên titan gần Eren nhất trong cả map
Config.ThunderCannonHits = 8      -- Thunder: số hit S_Explode mỗi lần nổ
Config.ThunderCannonGap = 0.5     -- Thunder: nghỉ giữa 2 lần nổ (s)
Config.CannonShootCD = 5          -- (script 2) 5s giữa 2 phát pháo; còn > 1.5s mới rời pháo ra thủ Eren, <= 1.5s quay lại pháo
Config.StartDelay = 0            -- giây chờ trước khi Start (auto tạo mission/raid), 0 = bắt đầu luôn
Config.AutoDetectMission = false -- true = tự dò bộ đếm nhiệm vụ bằng cách quét cả PlayerGui (nặng); mặc định tắt, đếm kill theo titan biến mất

-- Duplicate execution is handled by the global stop callback; no workspace Part marker is needed.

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
local Mode = { weapon = "Blades", remote = false, modifyNapes = true }
-- đang nâng HQ / nâng gear (taskBusy) hoặc nhặt crate (lootingNow): tắt TẤT CẢ chức năng farm cho tới khi xong
Mode.farmHalted = function() return Mode.taskBusy or Mode.lootingNow or Mode.inCannon or Mode.miniOwns or Mode.clickOff end -- inCannon = đang ngồi pháo Colossal: farm / multi hit nghỉ, chỉ bắn pháo
Mode.Farm = Mode
pcall(function() getgenv().Farm = Mode end) -- để gọi Farm.exitCannon() từ ngoài
Mode.armoredRaidSkipDone = false -- true sau skip lần 2: dồn hết vào boss
Mode.armoredSkipCount, Mode.armoredSkipAt = 0, -99 -- số lần skip trong raid Armored / Eren
-- sau skip lần 1 (chưa tới lần 2): chỉ chém titan con, tuyệt đối không đụng boss
Mode.armoredMinionsOnly = function() return Mode.armoredSkipCount == 1 and not Mode.armoredRaidSkipDone end
-- nhận diện vũ khí đang cầm: attribute "Weapon" của player ("Blades" / "Spears"); không có thì hỏi Data Copy (nền, 5s/lần)
Mode.autoWeapon = function()
	-- cache 0.5s (click() gọi liên tục)
	if Mode.wAuto and os.clock() - (Mode.wAutoAt or 0) < 0.5 then return Mode.wAuto end
	local found, src
	-- 1) HUD: khung Spears / Blades, chỉ 1 cái đang hiện -> đó là vũ khí đang cầm
	pcall(function()
		local cur = playerGui
		for _, n in ipairs({ "Interface", "HUD", "Main", "Top", "7" }) do cur = cur and cur:FindFirstChild(n) end
		if cur then
			local sp, bl = cur:FindFirstChild("Spears"), cur:FindFirstChild("Blades")
			local sv = sp and sp:IsA("GuiObject") and sp.Visible
			local bv = bl and bl:IsA("GuiObject") and bl.Visible
			if sv and not bv then found, src = "Spears", "HUD"
			elseif bv and not sv then found, src = "Blades", "HUD" end
		end
	end)
	-- 2) attribute Weapon của player
	if not found then
		local w = player:GetAttribute("Weapon")
		if w == "Blades" or w == "Spears" then found, src = w, "attr Weapon" end
	end
	-- 3) model spear trên tay (rig) hoặc attribute Spears của nhân vật
	if not found then
		pcall(function()
			local chars = workspace:FindFirstChild("Characters")
			local ch = (chars and chars:FindFirstChild(player.Name)) or player.Character
			local rig = ch and ch:FindFirstChild("Rig_" .. player.Name)
			local L = rig and rig:FindFirstChild("LeftLowerArm") and rig.LeftLowerArm:FindFirstChild("Spears")
			local R = rig and rig:FindFirstChild("RightLowerArm") and rig.RightLowerArm:FindFirstChild("Spears")
			if L or R or (ch and ch:GetAttribute("Spears") ~= nil) then found, src = "Spears", "rig/attr Spears" end
		end)
	end
	-- 4) hỏi Data Copy (nền, 5s/lần)
	if not found and getRemote and os.clock() - (Mode.wAt or 0) > 5 then
		Mode.wAt = os.clock()
		task.spawn(function()
			local ok, d = pcall(function() return getRemote:InvokeServer("Data", "Copy") end)
			if ok and type(d) == "table" and d.Slots then
				local idx = player:GetAttribute("Slot") or d.Current_Slot
				local sl = idx and d.Slots[idx]
				if sl and sl.Weapon then Mode.wCache = sl.Weapon end
			end
		end)
	end
	if not found then found, src = Mode.wCache, "cache" end
	if found and found ~= Mode.wLast then
		Mode.wLast = found
		print("[DxZ] nhận diện vũ khí: " .. tostring(found) .. " (" .. tostring(src) .. ")")
	end
	if found == "Blades" or found == "Spears" then Mode.wCache = found end
	Mode.wAuto, Mode.wAutoAt = found, os.clock()
	return found
end
Mode.thunderOn = function()
	local O = Mode.Options
	local sel = O and O.FarmMode and O.FarmMode.Value or "Auto"
	if sel == "Blade" then return false end
	if sel == "Thunder" or sel == "Thunder Spear" then return true end
	return Mode.autoWeapon() == "Spears"
end
Mode.farmHeight = function() return Config.Height end
local syncMode, runRefillNow   -- gán ở phần dưới
local RefillHelpers = {} -- forward references cho phase 2 / refill
local reloadPin = nil          -- CFrame giữ nhân vật đứng yên khi thay kiếm / nạp gas (chống rơi)

local gatherPoint = nil   -- điểm gom nape (Multi Hit)
local gatherXZ = nil      -- X/Z chỗ đứng lúc bật Multi Hit (bay thẳng lên từ đây)
local reloading = false   -- đang nạp blade
local Stats = { Kills = 0, LastKillAt = os.clock() }
local Recovery = { Blocked = false }    -- ragdoll / chết: farm tạm dừng khi true

-- ===== dữ liệu kill nội bộ dùng cho webhook và chống kẹt =====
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
local Library, ThemeManager, SaveManager
 do
	local DxUI = (function()
--[[
	DxZ HUB UI v2
	- Thanh kéo sáng ở dưới cửa sổ: kéo đúng tâm = dời ngay; kéo ngoài tâm (vùng rộng) phải giữ 1s
	- Phóng to / thu nhỏ: giữ 1s rồi kéo viền hoặc góc cửa sổ, giữ nguyên tỉ lệ
	- Nút X: cửa sổ thu vào logo (kiểu thoát app iPhone) | bấm logo: bung ra (kiểu mở app iPhone) | kéo logo để dời
	- Tab nhỏ cuộn được; Mục thu/mở, giữ 1s kéo ra ngoài + "Khôi phục"; nút Save sáng khi có thay đổi chưa lưu
	- Tab: giữ + vuốt qua các tab, thả tay mới vào tab (vuốt ra ngoài thanh rồi thả = huỷ)
	- Slider: núm dính theo ngón tay, giữ thì phồng + sáng, thả thì lướt về đúng nấc
	- Dropdown: chạm header để mở / đóng, chạm mục để chọn (viên kính trượt theo)
	    + chỉ hiện 4 mục, nhiều hơn thì vuốt / lăn chuột để cuộn (giữ sát mép list cũng tự cuộn)
	    + dropdown nhiều lựa chọn (multi): chạm mục để bật / tắt, list giữ nguyên; giữ 1s rồi kéo qua các mục = bật / tắt hàng loạt
	    + chỉ lần chạm MỚI trong UI ngoài dropdown mới đóng dropdown
	- Input: mỗi ngón tay / chuột thuộc về đúng 1 thành phần (claim ở InputBegan, trả ở InputEnded)
	- Config: tự đặt tên config1, config2... | Save / Load / Auto Load / New / Delete / Import / Export | lưu bằng writefile
	  config được Auto Load hiện chữ trắng phát sáng trong dropdown
	- RightShift: ẩn / hiện UI
	Chỉ là bản xem UI, chưa nối với chức năng nào (các control đã có key để nối + lưu config).
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")
local lp = Players.LocalPlayer

local UI_NAME = "DxZ_UI"
local genv = (getgenv and getgenv()) or _G

-- dọn bản cũ nếu execute lại
do
	if genv.DxZ_UI_Destroy then pcall(genv.DxZ_UI_Destroy) end
end

------------------------------------------------------------------ tiện ích dựng UI
local WHITE = Color3.new(1, 1, 1)
local TXT = Color3.fromRGB(244, 247, 255)
local DIM = Color3.fromRGB(150, 156, 172)
local FONT, FONTB = Enum.Font.GothamBold, Enum.Font.GothamBlack
local QUINT = Enum.EasingStyle.Quint

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function corner(parent, r)
	return new("UICorner", { CornerRadius = (r >= 99) and UDim.new(1, 0) or UDim.new(0, r) }, parent)
end
local function stroke(parent, thick, transp)
	return new("UIStroke", { Thickness = thick, Transparency = transp, Color = Color3.fromRGB(196, 199, 206), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, parent)
end
local function tw(obj, t, props, style)
	local tween = TweenService:Create(obj, TweenInfo.new(t, style or QUINT, Enum.EasingDirection.Out), props)
	tween:Play()
	return tween
end
local function seq2(a, b)
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) })
end
-- khung kính mờ (nền gradient trong suốt + viền sáng)
local function glass(parent, x, y, w, h, r)
	local f = new("Frame", {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = WHITE, BackgroundTransparency = 0, BorderSizePixel = 0,
	}, parent)
	corner(f, r or 16)
	stroke(f, 1.5, 0.7)
	new("UIGradient", { Rotation = 90, Transparency = seq2(0.88, 0.97) }, f)
	return f
end
-- kính mờ đậm hơn: vật phía sau chỉ còn thấy mờ mờ
local function frost(f)
	f.BackgroundColor3 = Color3.fromRGB(24, 24, 27)
	local g = f:FindFirstChildOfClass("UIGradient")
	if g then g.Transparency = seq2(0.28, 0.42) end
end
local function label(parent, text, size, font, x, y, w, h, align)
	return new("TextLabel", {
		BackgroundTransparency = 1, Text = text, TextSize = size, Font = font or FONT, TextColor3 = TXT,
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		TextXAlignment = align or Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
	}, parent)
end
-- viên kính (thumb / pill)
local function makePill(parent, z)
	local f = new("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = z or 3 }, parent)
	corner(f, 99)
	new("UIGradient", { Rotation = 90, Transparency = seq2(0.62, 0.9) }, f)
	local st = stroke(f, 1, 0.3)
	return f, st
end
local function isPress(i)
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end
local function v2(pos) return Vector2.new(pos.X, pos.Y) end
-- chữ phát sáng (viền chữ nhấp nháy nhẹ)
local function setGlow(lbl, on, offColor)
	local g = lbl:FindFirstChild("Glow")
	if on then
		lbl.TextColor3 = WHITE
		if not g then
			g = new("UIStroke", { Name = "Glow", Color = WHITE, Thickness = 1.4, Transparency = 0.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, lbl)
			TweenService:Create(g, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.85 }):Play()
		end
	else
		lbl.TextColor3 = offColor or TXT
		if g then g:Destroy() end
	end
end

-- QUẢN LÝ GESTURE: mỗi ngón tay / chuột chỉ thuộc về 1 thành phần từ InputBegan tới khi thả.
-- Thành phần nào nhận InputBegan thì gọi claim(input) ngay đầu hàm; false = đã có chủ -> bỏ qua.
-- track() tự trả quyền khi gesture kết thúc (thả tay / bị huỷ). Mỗi ngón tay có khoá riêng nên nhiều ngón không phá nhau.
local owners = {}
local function ikey(i)
	if i.UserInputType == Enum.UserInputType.Touch then return i end
	return "mouse"
end
local function claim(input)
	local k = ikey(input)
	local t = owners[k]
	if t and os.clock() - t < 60 then return false end -- quá 60s coi như kẹt (mất InputEnded) -> cho giành lại
	owners[k] = os.clock()
	return true
end

-- theo dõi 1 ngón tay / chuột từ lúc bấm tới lúc thả (toàn màn hình, không phụ thuộc đang nằm trên UI nào)
local function track(startInput, onMove, onEnd)
	local isTouch = startInput.UserInputType == Enum.UserInputType.Touch
	local conns, finished = {}, false
	local lastPos = v2(startInput.Position)
	local function finish()
		if finished then return end
		finished = true
		for _, c in ipairs(conns) do c:Disconnect() end
		owners[ikey(startInput)] = nil
		onEnd(lastPos)
	end
	conns[#conns + 1] = UIS.InputChanged:Connect(function(i)
		local ok
		if isTouch then ok = (i == startInput) else ok = (i.UserInputType == Enum.UserInputType.MouseMovement) end
		if ok then lastPos = v2(i.Position); onMove(i.Position) end
	end)
	conns[#conns + 1] = UIS.InputEnded:Connect(function(i)
		if i == startInput or ((not isTouch) and i.UserInputType == Enum.UserInputType.MouseButton1) then finish() end
	end)
end

------------------------------------------------------------------ ScreenGui
local gui = new("ScreenGui", {
	Name = UI_NAME, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 999,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
do
	pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
	local parent
	local ok = pcall(function() parent = (gethui and gethui()) or game:GetService("CoreGui") end)
	if not ok or not parent then parent = lp:WaitForChild("PlayerGui") end
	local old = parent:FindFirstChild(UI_NAME)
	if old then old:Destroy() end
	local okSet = pcall(function() gui.Parent = parent end)
	if not okSet then gui.Parent = lp:WaitForChild("PlayerGui") end
end

local conns = {}
local active = {} -- các viên kính đang chạy lò xo
local openDD = nil -- dropdown đang mở
local ddLock = nil -- dropdown đang giữ thao tác kéo (các dropdown khác bỏ qua cho tới khi thả tay)
local changedHook = nil -- trỏ tới changed() (khai báo trước vì cửa sổ dựng trước registry)
local tabUpdate, tabWheel = nil, nil -- vùng cuộn của Tab nhỏ (gán ở phần TAB)
local floatSync = nil -- đồng bộ cỡ các Mục nổi theo cỡ UI (gán ở phần TAB)
local expanding = false -- logo đang bung ra lại thành UI
local winDirty, rimFrame = false, nil -- cập nhật cửa sổ gộp 1 lần / khung hình
local function closeDD() if openDD then openDD.close() end end

------------------------------------------------------------------ cửa sổ: shell (co giãn) > bg (nền) + win (nội dung) + chrome (thanh kéo, viền, X)
local BW, BH = 846, 476 -- 16:9
local shell = new("Frame", {
	Name = "shell", AnchorPoint = Vector2.new(0, 0), Size = UDim2.fromOffset(BW, BH),
	BackgroundTransparency = 1, BorderSizePixel = 0,
}, gui)
local uiScale = new("UIScale", { Scale = 1 }, shell)
local bg = new("Frame", { Name = "bg", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, Active = true }, shell)
local bgCorner = corner(bg, 30)
local bgStroke = stroke(bg, 1.5, 0.3)
new("UIGradient", {
	Rotation = 55,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(34, 37, 46)),
		ColorSequenceKeypoint.new(0.62, Color3.fromRGB(10, 11, 14)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 9, 12)),
	}),
}, bg)
-- bình thường content nằm trong "flat" (Frame thường, nhẹ); chỉ khi thu / bung mới chuyển sang CanvasGroup "win" để mờ dần
local flat = new("Frame", { Name = "flat", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0 }, shell)
local win = new("CanvasGroup", { Name = "win", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false }, shell)
local content = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset((BW - 732) / 2, 14), Size = UDim2.fromOffset(732, 432) }, flat)

local winX, winY, curScale = 0, 0, 1
local INTRO = not genv.DxZ_NoIntro
local blurFx, erenBaseAsset = nil, nil
local introDone = not INTRO
local minimized, busy = INTRO, INTRO -- intro chạy xong mới bung UI (expand cần minimized = true)
shell.Visible = not INTRO
local function vp()
	local cam = workspace.CurrentCamera
	return cam and cam.ViewportSize or Vector2.new(1280, 720)
end
local function maxScaleFor()
	local v = vp()
	return math.max(0.4, math.min(1.6, v.X / BW, v.Y / BH))
end
local function clampPos()
	local v = vp()
	local w = BW * curScale
	winX = math.clamp(winX, 70 - w, v.X - 70)
	winY = math.clamp(winY, 0, v.Y - 50)
end
local function applyWin()
	uiScale.Scale = curScale
	shell.Position = UDim2.fromOffset(winX, winY)
	if floatSync then floatSync() end
end
do
	local v = vp()
	curScale = math.clamp(math.min(v.X / (BW + 40), v.Y / (BH + 40)), 0.3, 1.5)
	winX = (v.X - BW * curScale) / 2
	winY = (v.Y - BH * curScale) / 2
	applyWin()
end

-- ===== nền Eren động (ảnh tĩnh: thở, chớp mắt, mắt kia lóe sáng) + mảnh kính bay theo hướng chuyển tab =====
local uiWind = { w = 0, v = 0, pull = 0 } -- dương = dạt sang phải
do
	local DATA = {
		base = { "jpg", "bg_base.jpg" },
		blink1 = { "png", "bg_blink1.png" },
		blink2 = { "png", "bg_blink2.png" },
		blink3 = { "png", "bg_blink3.png" },
		flare = { "png", "bg_flare.png" },
		jaw = { "png", "bg_jaw.png" },
		hair = { "png", "bg_hair.png" },
		glow = { "png", "bg_glow.png" },
		shard1 = { "png", [==[
iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAQAAAAAYLlVAAAFRElEQVR42u3ZW2wcdxkF8N/8Z2xvnHgTxyGm8EDz0LRUgMQlvFBRJCpE+8IDl7RSS7mIIiKB
qqoV4gGpXKQgQGmRUJW3AAFxqyhqkYpqc1OUUqDQlIgSKkgTO0pCjYVrcFN758KDd33bsb2zjsiLZx9G2pHmnPOd833z7Ww048oewSaBjR+x6MoSyBTdUwiX
Qf+NBhRXhkCMd/u1p72u23tthECkkPgGUneJ6caIsKEA5+5ynXH3u8Z75d3cLWwIftgXFb7rP46707C8eg3Chgw4aMgJT6n7m3M+rah+v9B1/DI3uMOsI3Kp
Hr+01y2yqncMXavv84DEY07pleJlI+5QrzoTQtf+7/c25/1ITSrV0OuvJnyqqg2hS/2DDsodNSloyORSsUe93Tuq2RC61P8Fr3HSqK1mZXKZVGTK4w7YXmUi
hC7gM2/xSXPN+OVN+Eyqz+9M+FiViRC6MCB2SK+f+6NaE3ieRiqV+KkbvKlzG6oSSGRuc6N/+ZY+DZlswYJMKnbOE+7W16kNoaL6XN3nccQFiXQZfC43Z4sR
l3y8UxtC5fjda68TftaMX7ZQg0UakSNucn1nNoSK8HvdJ/Vts/Il8NmSJDQkzhp1QOjEhlCx/x9UM+KY/gX/l1ZhvgYNWz2i5tZObAiVpv8H3GzKYb3Stgos
WpDJzTnsg/asb0PoWD29vowjzurRaAZwJYl5Gg1bPG/UPevbECqMn3tc6zk/ttVcU2nZJ5WLRAY9artb1rMhdBy/PT6Lh8wolhiQtwWxECRiPQo/8JH11pTQ
cfwO2mHUMf3mlvm9UnssEQsYcNJJd6/9fAwdxu8m+037Js0n3+LwXSRQCGKxWBBLROp+4uq115TQkfr53feov6g122/p9JuH1wRvwceCHqlHfHitNSV05P8n
XO+0Iwaa0y9va71oAT6WSARBItjmOecdWN2G0AH8sC8pfN00pZ3fil1cUoOg32P2rb6mhI7iN+S4Uf3mSlsuKYFfPNf81xOrrymho933FV9VlMz+du3tVWDA
n035aPlECOvuvockvuOZFdN/ecuFEgKLSYht8Qvv9MYyG8I6/n/IPmcdXvHwbW+5uIRE60qkZsrTPqPWbkPoYPd9wEVhYftbreXK4FvnYMAzEne22xDW1H+/
1/q9h9Wbz/+1Wm6tKgRBr1+5uX1NiWZWh3+z34rs9wdbmtM/p6mo9YlFzW+iFVda11vnxIx9aj4nY/GFRlhz9+3z/YXlY/2WW1mDRI9EpJCaM2fQi97qfcuH
UnkFEqnbHXXRe0w1/V/UHpUobVUhbl6DQiGx1Q47bdcvNWnMcWdEixVI1tx9v2bcoFnFuoVuUSOVS/Sr22lIXWHaBc8ac8bLTYRiqdby5eNeez3pe+pmFSV+
xwuq51/SNRSCmrqdrlIXu2TCSaecM71EWpAvf6HVbkFQuMazErcaUZeXhCoWixRyhUivbV5tt0E1DS/5u9PGTS6DLZqWlLhdZsCDan7ocUOyJlhrpkXIZQqJ
HXbZbZdtIpPOedK4CY0lUiKFQiFbY9zOtE//93vYpHf5p9pCrCjkcj22GTJst0GJaeedNe6imRLYDn/rle++h5wxLJNreEWi35BhVxnW45IJp4x5oRQ2r/pj
c2X87nOdP3lIr2k1OwzbY5d+qX+74JhxL61wt6AqbLkFQeH1fmOH2z3vDV6lLjLjtBeMmegsVFWPZJn+1G12+YdrXW3cU8a8aK5aqDZCIBP5isyIE5fD3eoW
LI9jqJLly1OB1kMov9xlrkKgkG7+Z7RJYJPAJoFNAv/f439kNnu3v7/xlgAAAABJRU5ErkJggg==]==] },
		shard2 = { "png", "bg_shard2.png" },
		shard3 = { "png", [==[
iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAQAAAAAYLlVAAADuElEQVR42u3XzW8UdRzH8ddvZrbPhYIUSUUkStC7T9FEIh7wrGA8ePHgX2BiOJgYH+pFE5VI
MJgQD0aJF+MJ4wEPcvApxhNcNBqICDVVSunj7s6Mh522u3S33dYELzOTPc5+39/37/v5zW/CrP/3ipQAJUAJUAKUACVACVAClACbvYJEEP4rQLLJ52KpegHS
aCNHLr8VBiKR1JhxdxqRy6VSmUyOIBKLRN35STYsPlbH88bd4YAvkZkw5aoZV92w2GJhXT9hdqPiecgbDuFzp/xpRK/temw3oGJBZNq0Sxb8Yda1VQ0EoRmn
e4BIkNrqRS+L/eJdZ/VKLEotytRFgkF9dug1asQWmapgwpQrhZ/qZg0k6njWq+4z55SPzRhSk8plcqlcKlNTU5ULIgMqtht2uz6jhR+um3Ze7DeTgrwbgIb4
/V7xHL7xjgu2oFaUzpbvVI64GMOG7FwmEvToMWTYNrEnjTjqvCBbD6AxdBUvOWqLi044I+hXlcrksiaAtOi8UXwpC3EB1EjPvF6Hxd5zqTELybri654w7hF8
6gOThmUWVhVvhDAqSq5gxMtxjMXm7HfYD45bKEZxjRmIkBnzmhfwnRN+NCC5qfcVjFCUX4KIWnaEilzVQQ865StEsrWGcCXtbxpzzYdOSw2qrVrxJYxQlGpX
PFaxqN8zIm/7XdS8IyQdt9mHve4QvnDSRUNYbBG+BJGxXGz1EjRmYNY+h33vuGox0h1j2Jr2Xx1zVp+em3pvHbu4RX4rRtJJfXuA1rR/5BM3DKmrF0OWrtP7
zQiJRQOOtFO/GqA17eccc96woL5q3DpHrrV8bM4+T7dX387AStpPOiPoU2tbfK3ILd1L6h/opL4VIIgcMO5RfOakSYOyQny64cjFElUDjgid1TenIJZ6zNe4
4C3n9KuYL16iebHy3UYukojMu2c99c0GAvqdNudn/RIT/vaXSTNqxQYa5IWRfM3IRSoyNY+vr75TDHfaba8dduqzYNqEyybMmJdJVPRIis01aoOxNPVdqF8N
EEQtskbsNuouu/Sru+6Ky667YVGQ6FORLO/0zVP/VHfqOxkIxasja2Ifss0ee+0yIDFn0jWTpiwIYj16JBKpmoPu71b9+geSBkhoQWHUHnvdZqd+VXP+MWlK
VdVWhzeifiMnolDg5C1dNZZojzHDWHSvn7zfvfrNHUrbL9Ggre6W+nYj6jcLsNYSheL4fUu+jJpP+aH4ZZv5m80DNKNsovPy87wEKAFKgBKgBCgBSoCl61+4
Z8rNm2fkmgAAAABJRU5ErkJggg==]==] },
	}
	local EW, EH = 1024, 576 -- hệ toạ độ ảnh Eren của bản HTML v9 (ảnh gốc 1024x576)
	local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	local map = {}
	for i = 1, 64 do map[B64:byte(i)] = i - 1 end
	local function decode(str)
		if #str < 200 then return DxZImg(str) end -- tên file trên repo; chuỗi dài = base64 nhúng sẵn -> giải mã bên dưới
		local out, buf, bits = {}, 0, 0
		for i = 1, #str do
			local v = map[str:byte(i)]
			if v then
				buf, bits = buf * 64 + v, bits + 6
				if bits >= 8 then
					bits = bits - 8
					local d = 2 ^ bits
					out[#out + 1] = string.char(math.floor(buf / d))
					buf = buf % d
				end
			end
		end
		return table.concat(out)
	end
	local assets = {}
	local function asset(name)
		if assets[name] ~= nil then return assets[name] end
		local ok, id = pcall(function()
			local get = getcustomasset or getsynasset
			local file = "DxZ_eren3_" .. name .. "." .. DATA[name][1]
			writefile(file, decode(DATA[name][2]))
			return get(file)
		end)
		assets[name] = (ok and id) or false
		if not ok then warn("[DxZ] không nạp được ảnh nền " .. name .. ": " .. tostring(id)) end
		return assets[name]
	end

	local art = new("CanvasGroup", { Name = "art", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1 }, bg)
	uiWind.artCorner = corner(art, 30)
	local ZOOM = 1.16 -- đúng như bản HTML: camera phóng 1.16 so với khung cửa sổ
	local camW, camH = BW * ZOOM, BH * ZOOM
	-- cam: chỉ để gắn vòng tròn trắng lúc gầm (vị trí miệng = 0.526, 0.68)
	local cam = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(BW / 2, BH / 2), Size = UDim2.fromOffset(camW, camH) }, art)
	local TONE = Color3.fromRGB(150, 150, 150)
	local function img(name, parent, props) -- ảnh mảnh kính (tối bớt cho UI dễ đọc)
		props.BackgroundTransparency, props.BorderSizePixel = 1, 0
		props.ImageColor3 = props.ImageColor3 or TONE
		props.Image = asset(name) or ""
		return new("ImageLabel", props, parent)
	end

	-- ===== Eren v9: toạ độ ảnh 1024x576, đặt trong "stage" (UIScale) để dùng đúng số liệu của bản HTML =====
	local stage = new("Frame", { Name = "stage", AnchorPoint = Vector2.new(590 / EW, 390 / EH), Size = UDim2.fromOffset(EW, EH), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1, Active = false }, art)
	local stageScale = new("UIScale", { Scale = camW / EW }, stage)
	uiWind.stageG = new("Frame", { Name = "stageG", AnchorPoint = Vector2.new(590 / EW, 390 / EH), Size = UDim2.fromOffset(EW, EH), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 10, Active = false }, art)
	uiWind.stageGScale = new("UIScale", { Scale = camW / EW }, uiWind.stageG) -- lớp riêng cho mắt sáng: nằm trên màn che tối (veil z=9)
	local half = Vector2.new(0.5, 0.5)
	local function lay(name, x, y, w, h, z, tint)
		return new("ImageLabel", {
			BackgroundTransparency = 1, BorderSizePixel = 0, Image = asset(name) or "", ImageColor3 = tint or WHITE,
			Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = z, Active = false,
		}, stage)
	end
	local baseI = lay("base", 0, 0, EW, EH, 1)
	local lids = {}
	for i = 1, 3 do -- 3 khung mí mắt (chớp)
		lids[i] = lay("blink" .. i, 351, 0, 418, 251, 2)
		lids[i].ImageTransparency = 1
	end
	local mouthI = lay("jaw", 0, 0, EW, EH, 3, Color3.fromRGB(16, 11, 11)) -- trong mồm tối (hình bóng của hàm)
	mouthI.Visible = false
	local jawP = new("Frame", { AnchorPoint = half, Position = UDim2.fromOffset(756, 270), Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1, ZIndex = 4, Visible = false }, stage)
	local jawI = new("ImageLabel", { BackgroundTransparency = 1, BorderSizePixel = 0, Image = asset("jaw") or "", Position = UDim2.fromOffset(1 - 756, 1 - 270), Size = UDim2.fromOffset(EW, EH), ZIndex = 4, Active = false }, jawP)
	local hairI = lay("hair", 0, 0, EW, EH, 5)
	hairI.Visible = false
	local shade = new("Frame", { Size = UDim2.fromOffset(EW, EH), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.58, BorderSizePixel = 0, ZIndex = 6, Active = false }, stage)
	local GL = Color3.fromRGB(238, 246, 255)
	local function glowImg(z)
		local f = new("ImageLabel", { AnchorPoint = half, BackgroundTransparency = 1, BorderSizePixel = 0, Image = asset("glow") or "", ImageColor3 = GL, ImageTransparency = 1, ZIndex = z, Active = false }, uiWind.stageG)
		return f
	end
	local g1, g2, g3 = glowImg(7), glowImg(7), glowImg(7)
	local fl1 = new("ImageLabel", { AnchorPoint = half, BackgroundTransparency = 1, BorderSizePixel = 0, Image = asset("flare") or "", ImageColor3 = GL, ImageTransparency = 1, Size = UDim2.fromOffset(460, 90), ZIndex = 7, Active = false }, uiWind.stageG)
	local fl2 = new("ImageLabel", { AnchorPoint = half, BackgroundTransparency = 1, BorderSizePixel = 0, Image = asset("flare") or "", ImageColor3 = GL, ImageTransparency = 1, Position = UDim2.fromOffset(305, 212.5), Size = UDim2.fromOffset(270, 105), ZIndex = 7, Active = false }, uiWind.stageG)

	-- vòng tròn trắng lan ra (lúc Eren gầm). Dùng chung cho miệng Eren trong UI và logo lúc thu nhỏ
	uiWind.ring = function(parent, pos, d0, d1, z)
		if true then return end -- [v8] bỏ sóng tròn lúc Eren gầm
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, BorderSizePixel = 0, Active = false, ZIndex = z, Position = pos, Size = UDim2.fromOffset(d0, d0) }, parent)
		corner(f, 99)
		local st = new("UIStroke", { Thickness = 2, Color = WHITE, Transparency = 1 - 0.55 * 0.9 }, f)
		local info = TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(f, info, { Size = UDim2.fromOffset(d1, d1) }):Play()
		TweenService:Create(st, info, { Transparency = 1 }):Play()
		task.delay(1.4, function() pcall(function() f:Destroy() end) end)
	end
	uiWind.roarStart = function()
		if (not minimized) and not busy then -- UI đang mở: 3 vòng lan ra từ miệng
			for i = 0, 2 do
				task.delay(i * 0.22, function()
					if (not minimized) and not busy then pcall(uiWind.ring, cam, UDim2.fromScale(0.526, 0.68), camW * 0.04, camW * 0.84, 8) end
				end)
			end
		end
		if uiWind.onRoar then pcall(uiWind.onRoar) end -- UI đóng: logo rung + vòng trắng (gán ở phần logo)
	end

	-- [v9] màn che tối + viền tối (intro: Eren trong bóng tối, gầm thì sáng lên). veilSet(độ tối 0..1, độ viền 0..1)
	local veil = new("Frame", { Name = "veil", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 9, Active = false }, art)
	local vigs = {}
	for i, d in ipairs({ { 0, 0, 0.34, 1, 0 }, { 0.66, 0, 0.34, 1, 180 }, { 0, 0, 1, 0.34, 90 }, { 0, 0.66, 1, 0.34, 270 } }) do
		local f = new("Frame", { Position = UDim2.fromScale(d[1], d[2]), Size = UDim2.fromScale(d[3], d[4]), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 9, Active = false, Visible = false }, art)
		new("UIGradient", { Rotation = d[5], Transparency = NumberSequence.new(1, 1) }, f)
		vigs[i] = f
	end
	uiWind.veilSet = function(a, vg)
		uiWind.vg = vg
		veil.BackgroundTransparency = 1 - math.clamp(a, 0, 1)
		for _, f in ipairs(vigs) do
			f.Visible = vg > 0.01
			if f.Visible then f:FindFirstChildOfClass("UIGradient").Transparency = NumberSequence.new(1 - math.clamp(vg, 0, 1), 1) end
		end
	end

	local layer = new("Frame", { Name = "shards", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 2 }, bg)
	local list = {}
	for i = 1, 20 do
		local size = (i <= 4) and math.random(46, 74) or math.random(16, 38)
		local f = img("shard" .. (i % 3 + 1), layer, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size) })
		list[i] = {
			f = f, depth = 0.35 + math.random() * 0.65, x = math.random(0, BW), y = math.random(0, BH),
			vx = math.random(-10, 10), vy = -math.random(4, 18), r = math.random(0, 359), vr = math.random(-25, 25),
		}
	end

	-- ===== chuyển động (đúng logic bản HTML): thở, chớp mắt, mắt sáng, hàm há khi gầm, khói từ miệng =====
	local function ease(x) x = math.clamp(x, 0, 1) return x * x * (3 - 2 * x) end
	local function rnd(a, b) return a + math.random() * (b - a) end
	local t, blAt, nextBlink = 0, -9, 1.5
	local rt, rp, nr = -1e9, 1, 9 -- lúc bắt đầu gầm (os.clock), độ mạnh (1 = gầm to ở intro, .55 = gầm nhẹ định kỳ), lần gầm kế (t)
	local exh = -1e9 -- thở ra mạnh sau intro
	local mo, acc, lastForce = 0, 0, nil
	local steam, freeP = {}, {}
	uiWind.openEyes = function() uiWind.shut = false; blAt = t - 0.19; nextBlink = t + 3 end -- mở mắt từ từ
	uiWind.exhale = function() exh = os.clock(); nr = t + 20 end
	local function puff()
		local f = table.remove(freeP)
		if not f then
			f = new("ImageLabel", { AnchorPoint = half, BackgroundTransparency = 1, BorderSizePixel = 0, Image = asset("glow") or "", ImageColor3 = Color3.fromRGB(223, 232, 230), ZIndex = 8, Active = false }, stage)
		end
		f.Visible = true
		return f
	end
	local function spawnPuff(big)
		if #steam >= 70 then return end
		local m = math.random() < 0.7
		local x = m and rnd(470, 580) or (math.random() < 0.5 and rnd(180, 330) or rnd(780, 960))
		local y = m and rnd(370, 430) or rnd(500, 590)
		steam[#steam + 1] = { f = puff(), x = x, y = y, vx = (m and -rnd(15, 70) or rnd(-15, 15)) * (1 + big * 2), vy = -rnd(18, 55) + (m and 20 or 0), s = rnd(30, 70), age = 0, life = rnd(1.6, 3.2), a = big > 0 and 1 or 0.6 }
	end
	local function doRoar(p)
		rt, rp = os.clock(), p
		uiWind.roarStart()
		if p < 1 then return end
		uiWind.w = uiWind.w + 0.2
		for _ = 1, 10 do spawnPuff(1) end
		for _, o in ipairs(list) do -- mảnh kính bị hất ra xa tâm
			local dx, dy = o.x - 530 * BW / 1024, o.y - 330 * BH / 576
			local d = math.sqrt(dx * dx + dy * dy)
			if d < 1 then d = 1 end
			o.kx, o.ky = dx / d * 900 * o.depth, dy / d * 900 * o.depth
		end
	end
	conns[#conns + 1] = RunService.RenderStepped:Connect(function(dt)
		if not gui.Enabled then return end
		dt = math.min(dt, 0.05)
		t = t + dt
		local now = os.clock()
		local vis = (not minimized) or busy
		layer.Visible, art.Visible = (not minimized) and not busy, vis
		-- gầm: intro điều khiển (uiWind.force = roar) hoặc tự gầm nhẹ mỗi 14-20s (chạy cả khi UI đóng để logo rung)
		local fr = uiWind.force
		if fr and fr.name == "roar" and fr ~= lastForce then
			lastForce = fr
			doRoar(1)
		elseif not fr and t > nr then
			doRoar(0.55)
			nr = t + rnd(14, 20)
		end
		local rs = now - rt
		local roar = (rs < 0 or rs > 2.6) and 0 or rp * ease(rs / 0.09) * (1 - ease((rs - 1.95) / 0.65))
		local rj = rs < 0 and 0 or ease(rs / 0.16) * (1 - ease((rs - 2.05) / 0.55)) * (rp < 1 and 0.7 or 1)
		local es = now - exh
		local eh = (es > 0 and es < 5) and ease(es / 0.5) * (1 - ease((es - 4) / 1)) or 0
		uiWind.I = roar * (rp < 1 and 0.6 or 1)
		if not vis then return end

		local W = uiWind
		W.v = W.v + (36 * (W.pull - W.w) - 12 * W.v) * dt
		W.w = W.w + W.v * dt

		local ph = t * 1.45
		local br = math.sin(ph)
		local ex = math.max(0, -math.cos(ph))
		local want = math.max(rj * (1 + 0.07 * math.sin(t * 47)), eh * (0.45 + 0.08 * math.sin(t * 5)), ex * 0.07)
		mo = mo + (want - mo) * math.min(1, dt * 14)

		-- chớp mắt (nhắm hẳn khi intro đang để mắt nhắm)
		if t > nextBlink then blAt = t; nextBlink = t + rnd(2.8, 5.5) end
		local a = t - blAt
		local b
		if a < 0.11 then b = a / 0.11 elseif a < 0.19 then b = 1 elseif a < 0.43 then b = 1 - (a - 0.19) / 0.24 else b = 0 end
		if uiWind.shut then b = 1 end
		local f = (b > 0.82 and 2) or (b > 0.5 and 1) or (b > 0.15 and 0) or -1
		for i = 1, 3 do lids[i].ImageTransparency = (f == i - 1) and 0 or 1 end

		-- thở: phóng nhẹ quanh (590, 390) + nhấp nhô; gầm thì phóng mạnh hơn
		local F = (rp < 1) and 0 or roar
		local bk = uiWind.vg or 0 -- 1 = cửa sổ "trần" của intro
		local Z = (1.16 - 0.14 * F) * (1 - bk) + (1.17 - 0.25 * F + (F > 0 and math.sin(t * 38) * 0.012 * F or 0)) * bk
		local zs = BW * Z / EW
		stageScale.Scale = zs * (1 + 0.008 * br + 0.025 * roar)
		stage.Position = UDim2.fromOffset(BW / 2 + (590 - EW / 2) * zs, BH / 2 + (390 - EH / 2) * zs + (-br * 7) * zs)
		uiWind.stageG.Position, uiWind.stageGScale.Scale = stage.Position, stageScale.Scale
		shade.BackgroundTransparency = 1 - (0.42 - 0.18 * roar) * (1 - bk)

		-- hàm há + trong mồm + tóc
		local open = mo > 0.01
		mouthI.Visible, jawP.Visible, hairI.Visible = open, open, open
		if open then
			jawP.Position = UDim2.fromOffset(756, 270 + 14 * mo)
			jawP.Rotation = math.deg(-0.13 * mo)
		end

		-- mắt sáng + quầng sáng ngang
		local open1 = 1 - b
		local eY = 148
		local function setG(g, r, al)
			g.Position = UDim2.fromOffset(601, eY)
			g.Size = UDim2.fromOffset(r * 2, r * 2)
			g.ImageTransparency = 1 - math.clamp(al, 0, 1)
		end
		setG(g1, 62 + 10 * br + 30 * roar, (0.6 + 0.15 * br + 0.4 * roar) * open1)
		setG(g2, 220 + 60 * roar, (0.1 + 0.1 * roar) * open1)
		setG(g3, 14, open1)
		local fa = math.clamp(0.25 + 0.15 * br + roar, 0, 1) * open1
		fl1.Position = UDim2.fromOffset(601, eY)
		fl1.ImageTransparency = 1 - fa
		fl2.ImageTransparency = 1 - fa

		-- khói / hơi thở
		acc = acc + dt * (5 + ex * 26)
		while acc > 1 do acc = acc - 1; spawnPuff(0) end
		if eh > 0 and math.random() < 0.5 and #steam < 70 then
			steam[#steam + 1] = { f = puff(), x = rnd(470, 590), y = rnd(375, 430), vx = -rnd(60, 230), vy = rnd(-35, 60), s = rnd(34, 70), age = 0, life = rnd(1.2, 2.4), a = eh * 0.7 }
		end
		local i = 1
		while i <= #steam do
			local p = steam[i]
			p.age = p.age + dt
			if p.age >= p.life then
				p.f.Visible = false
				freeP[#freeP + 1] = p.f
				table.remove(steam, i)
			else
				p.x = p.x + (p.vx + W.w * 200) * dt
				p.y = p.y + p.vy * dt
				p.vx = p.vx * (1 - dt)
				local q = p.age / p.life
				local s = p.s * (1 + q * 2.6)
				p.f.Position = UDim2.fromOffset(p.x, p.y)
				p.f.Size = UDim2.fromOffset(s, s)
				p.f.ImageTransparency = 1 - math.clamp(p.a * math.sin(math.pi * q) * 0.45, 0, 1)
				i = i + 1
			end
		end

		-- mảnh kính
		for _, o in ipairs(list) do
			o.x = (o.x + (o.vx + W.w * 650 * o.depth) * dt + 60) % (BW + 120) - 60
			o.y = (o.y + o.vy * dt + 60) % (BH + 120) - 60
			if o.kx then
				o.x, o.y = o.x + o.kx * dt, o.y + o.ky * dt
				o.kx, o.ky = o.kx * (1 - dt * 3), o.ky * (1 - dt * 3)
			end
			o.r = o.r + (o.vr + W.w * 280 * o.depth) * dt
			o.f.Position = UDim2.fromOffset(o.x, o.y)
			o.f.Rotation = o.r
			local gleam = math.max(0, math.sin(o.r * 0.035 + t * 0.7)) ^ 6
			o.f.ImageTransparency = math.clamp(0.55 - 0.3 * o.depth - 0.3 * gleam, 0, 1)
		end
	end)

end

------------------------------------------------------------------ viên kính: 2 cạnh = 2 lò xo khác nhau (giãn rồi co)
local Pill = {}
Pill.__index = Pill
function Pill.new(frame, vertical, o)
	o = o or {}
	return setmetatable({
		f = frame, v = vertical,
		a = { x = 0, v = 0, t = 0 }, b = { x = 0, v = 0, t = 0 },
		ka = 200, kb = 200,
		base = o.base or 0, thick = o.thick or 0, -- trục còn lại: vị trí gốc + bề dày
		pump = 0, pumpT = 0, pumpV = 0, pumpSize = o.pumpSize or 0, -- phồng khi giữ
		stroke = o.stroke, cb = o.cb, on = false,
	}, Pill)
end
function Pill:wake()
	if not self.on then self.on = true; active[#active + 1] = self end
end
function Pill:to(s, e, snap, m)
	m = m or 1
	local fwd = e > self.b.t or s > self.a.t
	self.a.t, self.b.t = s, e
	self.ka = (fwd and 150 or 320) * m
	self.kb = (fwd and 320 or 150) * m
	if snap then
		self.a.x, self.b.x, self.a.v, self.b.v = s, e, 0, 0
		self:draw()
		return
	end
	self:wake()
end
function Pill:draw()
	local w = math.max(4, self.b.x - self.a.x)
	local ext = w - (self.b.t - self.a.t)
	local grow = 1 + math.min(0.16, math.max(0, ext) / 260)
	local thick = self.thick * grow + self.pump * self.pumpSize
	local base = self.base - (thick - self.thick) / 2
	local k1, k2, k3, k4 = math.floor(base * 8), math.floor(self.a.x * 8), math.floor(thick * 8), math.floor(w * 8)
	if k1 ~= self.c1 or k2 ~= self.c2 or k3 ~= self.c3 or k4 ~= self.c4 then
		self.c1, self.c2, self.c3, self.c4 = k1, k2, k3, k4
		if self.v then
			self.f.Position = UDim2.fromOffset(base, self.a.x)
			self.f.Size = UDim2.fromOffset(thick, w)
		else
			self.f.Position = UDim2.fromOffset(self.a.x, base)
			self.f.Size = UDim2.fromOffset(w, thick)
		end
	end
	if self.stroke then
		local sv = math.floor((0.3 - 0.25 * math.clamp(self.pump, 0, 1)) * 200)
		if sv ~= self.cs then
			self.cs = sv
			self.stroke.Transparency = sv / 200
		end
	end
	if self.cb then self.cb(self) end
end
function Pill:step(dt)
	local done = true
	local o, k = self.a, self.ka
	for n = 1, 2 do
		o.v = o.v + (k * (o.t - o.x) - 2 * math.sqrt(k) * 0.6 * o.v) * dt
		o.x = o.x + o.v * dt
		if math.abs(o.t - o.x) > 0.2 or math.abs(o.v) > 3 then done = false end
		o, k = self.b, self.kb
	end
	local K = 260
	self.pumpV = self.pumpV + (K * (self.pumpT - self.pump) - 2 * math.sqrt(K) * 0.75 * self.pumpV) * dt
	self.pump = self.pump + self.pumpV * dt
	if math.abs(self.pumpT - self.pump) > 0.003 or math.abs(self.pumpV) > 0.02 then done = false end
	if done then
		self.a.x, self.b.x, self.pump, self.pumpV = self.a.t, self.b.t, self.pumpT, 0
	end
	self:draw()
	return done
end
conns[#conns + 1] = RunService.RenderStepped:Connect(function(dt)
	dt = math.min(dt, 0.03)
	local i = 1
	while i <= #active do
		local p = active[i]
		if p:step(dt) then p.on = false; table.remove(active, i) else i = i + 1 end
	end
	if winDirty then winDirty = false; applyWin() end
	if rimFrame then rimFrame() end
	if openDD and openDD.update then openDD.update(dt) end
	if tabUpdate then tabUpdate(dt) end
end)

------------------------------------------------------------------ thông báo nhỏ + hộp tối
local function darkBox(parent, w, h, r)
	local f = new("Frame", { Size = UDim2.fromOffset(w, h), BackgroundColor3 = Color3.fromRGB(16, 18, 24), BackgroundTransparency = 0.08, BorderSizePixel = 0 }, parent)
	corner(f, r)
	stroke(f, 1.5, 0.5)
	return f
end
local toast = darkBox(gui, 10, 36, 18)
toast.AnchorPoint = Vector2.new(0.5, 1)
toast.Position = UDim2.new(0.5, 0, 1, -18)
toast.Visible = false
toast.ZIndex = 50
local toastTxt = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = FONT, TextSize = 15, TextColor3 = TXT, Text = "", ZIndex = 51 }, toast)
local toastId = 0
local function notify(text, dur)
	toastId = toastId + 1
	local id = toastId
	toastTxt.Text = text
	local w = TextService:GetTextSize(text, 15, FONT, Vector2.new(1000, 40)).X + 36
	toast.Size = UDim2.fromOffset(math.min(w, 640), 36)
	toast.Visible = true
	toastTxt.TextTransparency = 0
	task.delay(dur or 1.6, function()
		if id ~= toastId then return end
		tw(toastTxt, 0.4, { TextTransparency = 1 })
		task.delay(0.4, function() if id == toastId then toast.Visible = false end end)
	end)
end

local function destroy()
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	if blurFx then pcall(function() blurFx:Destroy() end) end
	if gui then gui:Destroy() end
end
genv.DxZ_UI_Destroy = destroy

------------------------------------------------------------------ logo (cửa sổ thu vào đây) + animation thu / bung kiểu iPhone
local LOGO = 84
local lcx, lcy = LOGO / 2 + 18, vp().Y - LOGO / 2 - 18 -- tâm logo
local logo = new("Frame", {
	Name = "logo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(lcx, lcy), Size = UDim2.fromOffset(LOGO, LOGO),
	BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, Active = true,
}, gui)
local logoScale = new("UIScale", { Scale = 1 }, logo)
local logoImg = new("ImageLabel", {
	BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ImageTransparency = 1, ScaleType = Enum.ScaleType.Fit,
}, logo)
do -- logo chữ D + hoa anh đào (PNG nền trong suốt nhúng sẵn): ghi ra file rồi nạp bằng getcustomasset
	local FALLBACK = "rbxassetid://131372525588132" -- dùng khi máy không hỗ trợ
	local DATA = "logo.png"
	local function decode(str)
		do return DxZImg(str) end
		local abc = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
		local map = {}
		for i = 1, 64 do map[abc:byte(i)] = i - 1 end
		local out, acc, bits = {}, 0, 0
		for i = 1, #str do
			local v = map[str:byte(i)]
			if v then
				acc, bits = acc * 64 + v, bits + 6
				if bits >= 8 then
					bits = bits - 8
					out[#out + 1] = string.char(math.floor(acc / 2 ^ bits))
					acc = acc % 2 ^ bits
				end
			end
		end
		return table.concat(out)
	end
	local ok, id = pcall(function()
		local asset = getcustomasset or getsynasset
		writefile("DxZ_logo.png", decode(DATA))
		return asset("DxZ_logo.png")
	end)
	logoImg.Image = (ok and id) or FALLBACK
end

local function clampLogo()
	local v = vp()
	lcx = math.clamp(lcx, LOGO / 2, v.X - LOGO / 2)
	lcy = math.clamp(lcy, LOGO / 2, v.Y - LOGO / 2)
end
local function fadeLogo(show, t)
	tw(logoImg, t, { ImageTransparency = show and 0 or 1 })
end

local chrome = new("Frame", { Name = "chrome", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 10 }, shell)

local function collapse()
	if minimized or busy then return end
	busy, minimized = true, true
	closeDD()
	chrome.Visible = false
	content.Parent = win
	win.GroupTransparency = 0
	win.Visible = true
	clampLogo()
	tw(shell, 0.45, { Size = UDim2.fromOffset(BW, BW), Position = UDim2.fromOffset(lcx - LOGO / 2, lcy - LOGO / 2) })
	tw(uiScale, 0.45, { Scale = LOGO / BW })
	tw(bgCorner, 0.45, { CornerRadius = UDim.new(0, 200) }) -- 200 * (56/760) ≈ 15px: bo góc kiểu icon iPhone
	if uiWind.artCorner then tw(uiWind.artCorner, 0.45, { CornerRadius = UDim.new(0, 200) }) end
	tw(win, 0.18, { GroupTransparency = 1 })
	task.delay(0.22, function()
		logo.Position = UDim2.fromOffset(lcx, lcy)
		logoScale.Scale = 0.85
		logo.Visible = true
		fadeLogo(true, 0.18)
		tw(logoScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
	task.delay(0.5, function()
		shell.Visible = false
		busy = false
	end)
end

local function expand()
	if (not minimized) or busy then return end
	busy, expanding = true, true
	closeDD()
	clampPos()
	-- bắt đầu từ vị trí logo, rồi nở ra như mở app
	shell.Size = UDim2.fromOffset(BW, BW)
	uiScale.Scale = LOGO / BW
	shell.Position = UDim2.fromOffset(lcx - LOGO / 2, lcy - LOGO / 2)
	bgCorner.CornerRadius = UDim.new(0, 200)
	if uiWind.artCorner then uiWind.artCorner.CornerRadius = UDim.new(0, 200) end
	win.GroupTransparency = 1
	win.Visible = true
	content.Parent = win
	shell.Visible = true
	fadeLogo(false, 0.12)
	task.delay(0.14, function() logo.Visible = false end)
	tw(shell, 0.5, { Size = UDim2.fromOffset(BW, BH), Position = UDim2.fromOffset(winX, winY) })
	tw(uiScale, 0.5, { Scale = curScale })
	tw(bgCorner, 0.5, { CornerRadius = UDim.new(0, 30) })
	if uiWind.artCorner then tw(uiWind.artCorner, 0.5, { CornerRadius = UDim.new(0, 30) }) end
	task.delay(0.2, function() tw(win, 0.3, { GroupTransparency = 0 }) end)
	task.delay(0.53, function()
		content.Parent = flat
		win.Visible = false
		win.GroupTransparency = 0
		chrome.Visible = true
		minimized, busy, expanding = false, false, false
		applyWin()
	end)
end

logo.InputBegan:Connect(function(input)
	if not isPress(input) then return end
	if not claim(input) then return end
	local p0 = v2(input.Position)
	local x0, y0 = lcx, lcy
	local moved = false
	tw(logoScale, 0.12, { Scale = 0.92 })
	track(input, function(pos)
		local d = v2(pos) - p0
		if (not moved) and d.Magnitude > 6 then moved = true end
		if moved then
			lcx, lcy = x0 + d.X, y0 + d.Y
			clampLogo()
			logo.Position = UDim2.fromOffset(lcx, lcy)
		end
	end, function()
		tw(logoScale, 0.25, { Scale = 1 })
		if not moved then expand() end
	end)
end)

-- Eren gầm -> UI rung nhẹ; lúc UI đóng thì logo rung nhẹ + vòng tròn trắng lan ra (giống vòng lúc Eren gầm)
do
	local shellOn, logoOn = false, false
	local function nz() return (math.random() - 0.5) * 1.3 + math.sin(os.clock() * 53) * 0.35 end
	uiWind.onRoar = function()
		if not (minimized and not busy and logo.Visible) then return end
		for i = 0, 2 do
			task.delay(i * 0.22, function()
				if minimized and (not busy) and logo.Visible then
					pcall(uiWind.ring, gui, UDim2.fromOffset(lcx, lcy), LOGO * 0.25, LOGO * 3.6, 0)
				end
			end)
		end
	end
	conns[#conns + 1] = RunService.RenderStepped:Connect(function()
		local I = uiWind.I or 0
		if I > 0.002 and gui.Enabled and (not minimized) and not busy then
			shellOn = true
			shell.Position = UDim2.fromOffset(winX + nz() * I * 3, winY + nz() * I * 2.2)
		elseif shellOn then
			shellOn = false
			if (not minimized) and not busy then shell.Position = UDim2.fromOffset(winX, winY) end
		end
		if I > 0.002 and gui.Enabled and minimized and (not busy) and logo.Visible then
			logoOn = true
			logo.Position = UDim2.fromOffset(lcx + nz() * I * 2.5, lcy + nz() * I * 2.5)
			logo.Rotation = nz() * I * 2.2
		elseif logoOn then
			logoOn = false
			logo.Rotation = 0
			if minimized and not busy then logo.Position = UDim2.fromOffset(lcx, lcy) end
		end
	end)
end

-- nút X: thu vào logo
do
	local x = darkBox(chrome, 40, 40, 20)
	x.AnchorPoint = Vector2.new(0.5, 0.5)
	x.Position = UDim2.fromOffset(BW - 2, 2)
	x.ZIndex = 6
	local b = new("TextButton", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "X", TextSize = 20, Font = FONTB, TextColor3 = TXT, AutoButtonColor = false, ZIndex = 7 }, x)
	b.Activated:Connect(collapse)
end


do -- (gói trong do...end để không tốn thêm biến local của hàm UI)
------------------------------------------------------------------ [7d3] nền tối + mờ khi mở UI (UI rõ, phần còn lại mờ)
local dimmer = new("Frame", {
	Name = "dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1,
	BorderSizePixel = 0, ZIndex = 0, Active = false,
}, gui)
pcall(function()
	blurFx = Instance.new("BlurEffect")
	blurFx.Name = "DxZ_Blur"
	blurFx.Size = 0
	blurFx.Parent = game:GetService("Lighting")
end)
local DIM_MAX, BLUR_MAX = 0.52, 14 -- độ tối nền / độ mờ thế giới game khi UI mở (chỉnh 2 số này nếu muốn)
local dimK, introDim = 0, nil -- introDim: số 0..1 khi intro đang điều khiển, nil = tự theo trạng thái UI
conns[#conns + 1] = RunService.RenderStepped:Connect(function(dt)
	local want = introDim
	if want == nil then want = (gui.Enabled and (expanding or not minimized)) and 1 or 0 end
	dimK = dimK + (want - dimK) * math.min(1, dt * 7)
	dimmer.BackgroundTransparency = 1 - (uiWind.black or (DIM_MAX * dimK)) -- uiWind.black: intro ép nền ĐEN (0..1), nil = theo UI
	if blurFx then blurFx.Size = BLUR_MAX * dimK end
end)

------------------------------------------------------------------ [7d3] intro: loading (Eren chớp mắt, đủ 5s) -> cục sáng -> bay tới logo (góc dưới trái) -> nổ thành logo -> UI bung ra
local LD = { -- ảnh nhân vật Eren (người mặc bộ cơ động) cho màn loading, PNG nền trong suốt
	body = "ld_body.png",
	head = "ld_head.png",
	eBase = "intro_eBase.png",
	eHand = "intro_eHand.png",
	eHead = "intro_eHead.png",
}
local preloaded = false -- nạp sẵn ảnh logo + titan Eren để mở / đóng UI không bị khựng
task.spawn(function()
	pcall(function() game:GetService("ContentProvider"):PreloadAsync({ shell, logo }) end)
	preloaded = true
end)
local function runIntro()
	local LOADING = true -- màn loading Eren (cầm áo) + thanh %. Đặt false để vào thẳng cảnh Eren trong khung (phải khai báo TRƯỚC chỗ nạp ảnh)
	local V = vp()
	local u = math.clamp(V.Y / 720, 0.6, 1.4)
	local k = math.min(V.X / 960, V.Y / 540)
	local ctr = Vector2.new(V.X / 2, V.Y / 2)
	local C = Vector2.new(LOGO / 2 + 18, V.Y - LOGO / 2 - 18) -- chỗ logo nằm: góc dưới trái màn hình
	local CP = Vector2.new(V.X * 0.24, V.Y * 0.26)
	local function sm(x) x = math.clamp(x, 0, 1) return x * x * (3 - 2 * x) end
	local function eo(x) x = math.clamp(x, 0, 1) return 1 - (1 - x) ^ 3 end
	local function backOut(x) x = math.clamp(x, 0, 1) - 1 return 1 + 2.70158 * x ^ 3 + 1.70158 * x ^ 2 end
	local function bez(p)
		local a, b, c = (1 - p) ^ 2, 2 * (1 - p) * p, p * p
		return ctr * a + CP * b + C * c
	end
	local function S2(x, y) return Vector2.new(ctr.X + (x - 480) * k, ctr.Y + (y - 270) * k) end -- toạ độ sân khấu 960x540 -> màn hình

	-- nạp ảnh nhân vật (lỗi thì bỏ qua, loading vẫn chạy)
	local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	local map = {}
	for i = 1, 64 do map[B64:byte(i)] = i - 1 end
	local function decode(str)
		do return DxZImg(str) end
		local out, buf, bits = {}, 0, 0
		for i = 1, #str do
			local v = map[str:byte(i)]
			if v then
				buf, bits = buf * 64 + v, bits + 6
				if bits >= 8 then
					bits = bits - 8
					local d = 2 ^ bits
					out[#out + 1] = string.char(math.floor(buf / d))
					buf = buf % d
				end
			end
		end
		return table.concat(out)
	end
	local function loadAsset(name)
		local ok, id = pcall(function()
			local get = getcustomasset or getsynasset
			local f = "DxZ_ld_" .. name .. ".png"
			local src = LD[name] or (name .. ".png")
			writefile(f, decode(src))
			return get(f)
		end)
		if not ok then warn("[DxZ] intro: không nạp được ảnh '" .. tostring(name) .. "' (" .. tostring(id) .. ")") end
		return ok and id or nil
	end

	local L = new("Frame", { Name = "intro", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 30, Active = false }, gui)
	local stage = new("Frame", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(ctr.X, ctr.Y),
		Size = UDim2.fromOffset(960, 540), ZIndex = 3,
	}, L)
	new("UIScale", { Scale = k }, stage)

	local function circle(z, parent)
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = z, Active = false, BackgroundTransparency = 1 }, parent or L)
		corner(f, 99)
		return f
	end
	local glows = {}
	for i, s in ipairs({ 470, 360, 250 }) do
		local g = circle(1, stage)
		g.Position = UDim2.fromOffset(320, 300)
		g.Size = UDim2.fromOffset(s, s)
		glows[i] = g
	end

	-- nhân vật: thân + đầu (nghiêng) + mí mắt chớp
	local ch
	local parts = {}
	local bodyA = LOADING and loadAsset("eren_body") or nil
	if bodyA then
		ch = new("ImageLabel", {
			BackgroundTransparency = 1, Image = bodyA, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(281, 427), -- [v8] Eren loading: nhỏ lại + dời lên (toạ độ chọn bằng ErenPlacer)
			Size = UDim2.fromOffset(341, 352), ImageTransparency = 1, ZIndex = 2,
		}, stage)
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.78, 0), NumberSequenceKeypoint.new(1, 1),
		}) }, ch)
		for i, d in ipairs({
			{ "eren_head", 658.5, 163.5, 209, 271 },
			{ "eren_head_blink", 658.5, 163.5, 209, 271 },
			{ "eren_hair", 661.5, 125.0, 235, 202 },
			{ "eren_hair_tail", 811.5, 139.5, 83, 183 },
		}) do
			local f = new("ImageLabel", {
				BackgroundTransparency = 1, Image = loadAsset(d[1]) or "", AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(d[2] / 1235, d[3] / 1274), Size = UDim2.fromScale(d[4] / 1235, d[5] / 1274),
				ImageTransparency = 1, ZIndex = 2 + i,
			}, ch)
			parts[d[1]] = { f = f, x = d[2], y = d[3] }
		end
	end
	-- cúi -> ngẩng, chớp mắt, 1 giây sau cúi nhẹ rồi ngẩng
	local IN = { { 0, -0.17 }, { 0.6, -0.17 }, { 1.45, 0.08 }, { 1.8, 0.08 }, { 2.4, -0.01 } }
	local LOOP = { { 0, -0.01 }, { 1.16, -0.01 }, { 1.95, -0.17 }, { 2.35, -0.17 }, { 3.15, 0.08 }, { 3.55, 0.08 }, { 4.2, -0.01 }, { 5, -0.01 } }
	local function erenPose(t, a)
		local k, u = IN, t
		if t >= 2.4 then k, u = LOOP, (t - 2.4) % 5 end
		local ang = k[#k][2]
		for i = 2, #k do
			if u <= k[i][1] then
				local p = (u - k[i - 1][1]) / (k[i][1] - k[i - 1][1])
				ang = k[i - 1][2] + (k[i][2] - k[i - 1][2]) * p * p * (3 - 2 * p)
				break
			end
		end
		local blink = t > 2.4 and (t - 2.4) % 5 < 0.22
		local dy = math.max(0, -ang) * 45
		local function rot(x, y, px, py, r)
			local dx, ey, c, s = x - px, y - py, math.cos(r), math.sin(r)
			return px + dx * c - ey * s, py + dx * s + ey * c
		end
		for name, q in pairs(parts) do
			local x, y, extra = q.x, q.y, 0
			if name == "eren_hair" then x = x + 2 + math.sin(t * 2.5) * 5 end
			if name == "eren_hair_tail" then
				extra = math.sin(t * 5) * 0.14 - 0.05
				x, y = rot(x, y, 775, 150, extra)
			end
			x, y = rot(x, y, 715, 235, ang)
			q.f.Position = UDim2.fromScale(x / 1235, (y + dy) / 1274)
			q.f.Rotation = math.deg(ang + extra)
			local shown = true
			if name == "eren_head_blink" then shown = blink end
			q.f.ImageTransparency = shown and 1 - a or 1
		end
	end

	-- chữ + thanh tiến độ (toạ độ sân khấu)
	local function T(text, size, font, x, y, w, h, col)
		return new("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), Text = text, TextSize = size,
			Font = font, TextColor3 = col or WHITE, TextTransparency = 1, RichText = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
		}, stage)
	end
	local title = T('DxZ <font color="rgb(160,163,172)">Hub</font>', 62, FONTB, 452, 172, 420, 74)
	local sub = T("L O A D I N G", 14, FONT, 452, 250, 420, 22, Color3.fromRGB(170, 173, 182))
	local track = new("Frame", { Position = UDim2.fromOffset(452, 298), Size = UDim2.fromOffset(360, 6), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3 }, stage)
	corner(track, 99)
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 4 }, track)
	corner(fill, 99)
	local msg = T("Khởi tạo", 13, FONT, 452, 312, 220, 20, Color3.fromRGB(150, 153, 162))
	local pct = T("0%", 15, FONTB, 712, 311, 100, 20)
	pct.TextXAlignment = Enum.TextXAlignment.Right

	-- mảnh kính trôi lơ lửng (sẽ vỡ ra rồi bị hút vào cục sáng)
	local shards = {}
	local sbase = { { 150, 430, 26 }, { 120, 120, 24 }, { 430, 300, 28 }, { 560, 470, 24 }, { 820, 250, 30 } }
	for i = 1, 16 do
		local b = sbase[i] or { math.random(60, 900), math.random(50, 490), math.random(5, 11) }
		local a = math.atan2(b[2] - 270, b[1] - 480)
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2, Active = false }, L)
		local st = new("UIStroke", { Thickness = 1, Color = WHITE, Transparency = 1 }, f)
		shards[i] = {
			f = f, st = st, x = b[1], y = b[2], s = b[3], p = math.random() * 6.3, r = math.random(0, 359), vr = math.random(-20, 20),
			bx = math.cos(a) * (250 + math.random() * 270), by = math.sin(a) * (180 + math.random() * 200), wr = 0.6 + math.random() * 0.5,
		}
	end

	-- ======================================================================================
	-- [v9] sau loading: Eren trong khung -> sét đánh -> khung vỡ -> ĐEN FULL MÀN HÌNH -> Eren mở mắt, gầm -> cửa sổ lùi về chỗ cũ -> UI tụ lại
	-- Nút "Bỏ qua" chỉ có lúc intro đang chạy (hiện ở góc dưới phải). Tắt hẳn intro: toggle "Auto skip animation" ở Setting > General
	-- ======================================================================================
	local BLACK = Color3.new(0, 0, 0)
	local BOLTC = Color3.fromRGB(150, 200, 255)
	local rnd = function(a, b) return a + math.random() * (b - a) end
	local M = math.max(V.X, V.Y)
	local EUP = 0 -- [v8] Eren giơ tay trong khung: về vị trí cũ (muốn dời lên thì đặt V.Y * 0.05...)
	local X0, Y0 = V.X / 2, V.Y * 0.52 - EUP -- chỗ sét đánh
	local eBaseA, eHandA, eHeadA = loadAsset("eBase"), loadAsset("eHand"), loadAsset("eHead")
	-- [v8] ảnh vụ nổ (PNG trong suốt, để trong thư mục images của repo). Không có ảnh thì dùng hiệu ứng vẽ bằng code như cũ
	local function loadFx(name)
		local ok, res = pcall(function()
			local body = DxZImg(name)
			if type(body) ~= "string" or #body < 64 or body:sub(1, 4) ~= "\137PNG" then return nil end
			writefile("DxZ_ld_" .. name, body)
			return (getcustomasset or getsynasset)("DxZ_ld_" .. name)
		end)
		if not (ok and res) then warn("[DxZ] không nạp được ảnh nổ " .. name .. " (dùng hiệu ứng code)") end
		return ok and res or nil
	end
	local fxA = loadFx("fx_explosion.png")
	local fxE = nil

	local skipped = false
	local skipBtn = new("TextButton", {
		Name = "DxZSkip", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -14), Size = UDim2.fromOffset(124, 40),
		BackgroundColor3 = BLACK, BackgroundTransparency = 0.3, BorderSizePixel = 0, AutoButtonColor = false, Text = "Bỏ qua  »",
		Font = FONTB, TextSize = 15, TextColor3 = WHITE, ZIndex = 70,
	}, gui)
	corner(skipBtn, 12)
	stroke(skipBtn, 1.5, 0.35)
	skipBtn.Activated:Connect(function() skipped = true end)

	-- đoạn thẳng (tâm = trung điểm nên xoay quanh tâm hay quanh AnchorPoint đều đúng)
	local function setSeg(f, a, b, w)
		local d = b - a
		f.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
		f.Size = UDim2.fromOffset(d.Magnitude + 1, w)
		f.Rotation = math.deg(math.atan2(d.Y, d.X))
	end
	local function seg(parent, a, b, w, col, tr, z)
		local f = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = col, BackgroundTransparency = tr, BorderSizePixel = 0, Active = false, ZIndex = z or 1,
		}, parent)
		setSeg(f, a, b, w)
		return f
	end
	-- tia sét gấp khúc: chia đôi đoạn dài rồi lệch ngang ngẫu nhiên
	local function jag(a, b, r, n)
		local p = { a, b }
		for _ = 1, n do
			local m = { p[1] }
			for i = 2, #p do
				local u1, v1 = p[i - 1], p[i]
				local d = v1 - u1
				if d.Magnitude > 22 then
					local kk, f = (math.random() * 2 - 1) * r, 0.3 + 0.4 * math.random()
					m[#m + 1] = Vector2.new(u1.X + d.X * f - d.Y * kk, u1.Y + d.Y * f + d.X * kk)
				end
				m[#m + 1] = v1
			end
			p = m
		end
		return p
	end
	local function drawBolt(parent, p, w, d, tgt, glow)
		for i = 1, #p - 1 do
			if glow then seg(parent, p[i], p[i + 1], w * 3, BOLTC, 0.84) end
			seg(parent, p[i], p[i + 1], w, WHITE, 0)
		end
		if d > 0 then
			for _ = 1, d * 2 do
				local from = p[math.random(math.max(1, math.floor(#p * 0.1)), math.max(2, math.floor(#p * 0.85)))]
				local ang = math.atan2(tgt.Y - from.Y, tgt.X - from.X) + (math.random() < 0.5 and -1 or 1) * (0.5 + math.random() * 0.8)
				local len = 60 + math.random() * (90 * d + 20)
				drawBolt(parent, jag(from, from + Vector2.new(math.cos(ang), math.sin(ang)) * len, 0.32, 4), math.max(1.4, w * 0.4), d - 1, tgt, false)
			end
		end
	end
	local function boltSet(parent, W, H, X, Y, ring, z)
		local f = new("Frame", { Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Visible = false, ZIndex = z or 7, Active = false }, parent)
		if ring then
			for _ = 1, ring[1] do
				local a = math.random() * 6.283
				local b = a + (math.random() * 1.4 - 0.7)
				local r0, r1 = ring[2] * (1.05 + math.random() * 0.6), ring[2] * (0.5 + math.random() * 0.45)
				local p = jag(Vector2.new(X + math.cos(a) * r0, Y + math.sin(a) * r0 * 0.9), Vector2.new(X + math.cos(b) * r1, Y + math.sin(b) * r1 * 0.9), 0.3, 4)
				drawBolt(f, p, 2.5 + math.random() * 2.5, 1, Vector2.new(X, Y), true)
			end
		else
			drawBolt(f, jag(Vector2.new(X + (math.random() * 320 - 160), -30), Vector2.new(X, Y), 0.28, 5), 9, 2, Vector2.new(X, Y), true)
			drawBolt(f, jag(Vector2.new(X + (math.random() < 0.5 and -1 or 1) * (220 + math.random() * 180), -30), Vector2.new(X, Y), 0.3, 5), 4, 1, Vector2.new(X, Y), true)
		end
		return f
	end

	-- ---------------------------------------------------------------- Eren trong khung (tay + đầu nghiêng + chớp mắt)
	local ER = {}
	do
		local fw = math.floor(math.min(V.X * 0.92, V.Y * 0.84 * 1376 / 768))
		local fh = math.floor(fw * 768 / 1376)
		local fx, fy = math.floor((V.X - fw) / 2), math.floor((V.Y - fh) / 2 - EUP)
		local sc = fw / 1376
		local ef = new("CanvasGroup", {
			Name = "eren", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(fx + fw / 2, fy + fh / 2), Size = UDim2.fromOffset(fw, fh),
			BackgroundTransparency = 1, GroupTransparency = 1, BorderSizePixel = 0, ZIndex = 5, Visible = false,
		}, L)
		local popScale = new("UIScale", { Scale = 0.94 }, ef)
		corner(ef, math.max(8, math.floor(30 * fw / 846)))
		local edge = new("UIStroke", { Thickness = math.max(1.5, 1.5 * fw / 846), Color = WHITE, Transparency = 0.56, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ef)
		local art = new("Frame", { Name = "art", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, ef)
		new("UIGradient", {
			Rotation = 55,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(34, 37, 46)),
				ColorSequenceKeypoint.new(0.62, Color3.fromRGB(10, 11, 14)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 9, 12)),
			}),
		}, art)
		local stage = new("Frame", { Name = "stage", Size = UDim2.fromOffset(1376, 768), BackgroundTransparency = 1, BorderSizePixel = 0 }, art)
		new("UIScale", { Scale = sc }, stage)
		local function im(id, props, parent)
			props.BackgroundTransparency, props.BorderSizePixel, props.Image = 1, 0, id or ""
			return new("ImageLabel", props, parent)
		end
		local half = Vector2.new(0.5, 0.5)
		if eBaseA then im(eBaseA, { Position = UDim2.fromOffset(504, 376), Size = UDim2.fromOffset(506, 392), ZIndex = 1 }, stage) end
		-- đầu: xoay quanh gốc cổ (730, 620)
		local headP = new("Frame", { AnchorPoint = half, Position = UDim2.fromOffset(730, 620), Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1, ZIndex = 2 }, stage)
		if eHeadA then
			im(eHeadA, { AnchorPoint = half, Position = UDim2.fromOffset(1 + (506 + 270.5 - 730), 1 + (346 - 620)), Size = UDim2.fromOffset(541, 692), ZIndex = 2 }, headP)
		end
		local lids = {}
		for i, e in ipairs({ { 580, 346, 112, 46 }, { 780, 382, 116, 46 } }) do -- mí mắt (xám bo tròn) gắn theo đầu
			local w = new("Frame", {
				AnchorPoint = half, Position = UDim2.fromOffset(1 + (e[1] + e[3] / 2 - 730), 1 + (e[2] - 620)), Size = UDim2.fromOffset(2, 2),
				Rotation = 8, BackgroundTransparency = 1, ZIndex = 3,
			}, headP)
			local lid = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(1, 1), Size = UDim2.fromOffset(e[3], 1),
				BackgroundColor3 = Color3.fromRGB(150, 150, 150), BorderSizePixel = 0, Visible = false, ZIndex = 3,
			}, w)
			corner(lid, 22)
			new("UIStroke", { Color = Color3.fromRGB(10, 10, 10), Thickness = 3 }, lid)
			lids[i] = { f = lid, w = e[3], h = e[4] }
		end
		-- tay: toạ độ ảnh gốc 1376x768 được phóng .7872, xoay 5.1°, dời (-228.6, 165.6); cả cụm xoay quanh (300, 600)
		local handP = new("Frame", { AnchorPoint = half, Position = UDim2.fromOffset(300, 600), Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1, ZIndex = 4 }, stage)
		local handImg
		do
			local hs, ca, sa = 0.7872, math.cos(math.rad(5.1)), math.sin(math.rad(5.1))
			local hx, hy = hs * (406 + 302), hs * (109 + 329.5)
			local hcx, hcy = hx * ca - hy * sa - 228.6, hx * sa + hy * ca + 165.6
			if eHandA then
				handImg = im(eHandA, {
					AnchorPoint = half, Position = UDim2.fromOffset(1 + hcx - 300, 1 + hcy - 600), Size = UDim2.fromOffset(604 * hs, 659 * hs),
					Rotation = 5.1, ImageTransparency = 1, ZIndex = 4,
				}, handP)
			end
		end
		local blue = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(140, 195, 255), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 6, Active = false }, ef)

		-- easing của bản HTML
		local function bz(x1, y1, x2, y2)
			return function(p)
				if p <= 0 then return 0 end
				if p >= 1 then return 1 end
				local lo, hi, uu = 0, 1, p
				for _ = 1, 24 do
					uu = (lo + hi) / 2
					local xx = 3 * (1 - uu) * (1 - uu) * uu * x1 + 3 * (1 - uu) * uu * uu * x2 + uu * uu * uu
					if xx < p then lo = uu else hi = uu end
				end
				return 3 * (1 - uu) * (1 - uu) * uu * y1 + 3 * (1 - uu) * uu * uu * y2 + uu * uu * uu
			end
		end
		local erOut, erIo = bz(0.16, 1, 0.3, 1), bz(0.65, 0, 0.35, 1)
		local function erE(p) if p < 0.5 then return 4 * p * p * p end return 1 - (-2 * p + 2) ^ 3 / 2 end
		local function tilt(t)
			if t <= 0 then return 0 end
			if t < 900 then return -8 * erE(t / 900) end
			if t < 1900 then return -8 end
			if t >= 3000 then return 9 end
			return -8 + 17 * erE((t - 1900) / 1100)
		end
		local function handAt(t)
			if t < 850 then return -50, 110, -6, 0 end
			if t < 1700 then
				local p = erOut((t - 850) / 850)
				return -50 + 50 * p, 110 - 110 * p, -6 + 6 * p, p
			end
			if t < 1900 then return 0, 0, 0, 1 end
			local p = erIo(math.min(1, (t - 1900) / 1100))
			return -24 * p, 6 * p, -12 * p, 1
		end
		local function lidAt(t)
			local v = 0
			for _, b in ipairs({ 100, 1250, 2350 }) do
				local d = t - b
				if d >= 0 and d < 190 then
					if d < 70 then v = (d / 70) ^ 2 elseif d < 95 then v = 1 else v = (1 - (d - 95) / 95) ^ 2 end
				end
			end
			return v
		end
		local function glAt(ms) -- [v7e] tay giơ lên (850ms) -> xung quanh sáng dần + nhiều tia sét dần, tới 3000ms thì sét đánh
		if ms < 850 then return 0 end
		local p = math.min(1, (ms - 850) / 2150)
		return 0.1 + 0.9 * p ^ 1.6
	end
	ER.fw, ER.fh, ER.fx, ER.fy, ER.ef, ER.art = fw, fh, fx, fy, ef, art
		ER.glAt = glAt
		ER.bolts = {}
		local lastSig = 0
		-- ms: thời gian trong cảnh; a: độ hiện 0..1; I: cường độ sét 0..1
		ER.update = function(ms, a, I)
			ef.Visible = a > 0.002
			ef.GroupTransparency = 1 - a
			popScale.Scale = 0.94 + 0.06 * math.min(1, a)
			headP.Rotation = tilt(ms)
			local hdx, hdy, hdr, hda = handAt(ms)
			handP.Position = UDim2.fromOffset(300 + hdx, 600 + hdy)
			handP.Rotation = hdr
			if handImg then handImg.ImageTransparency = 1 - hda end
			local lv = lidAt(ms)
			for _, l in ipairs(lids) do
				if lv > 0.01 then
					l.f.Visible = true
					l.f.Size = UDim2.fromOffset(l.w, math.max(1, l.h * lv))
				else
					l.f.Visible = false
				end
			end
			edge.Transparency = 1 - (0.44 + 0.45 * I)
			local nb = #ER.bolts
			if I > 0.01 and nb > 0 then
				local n = math.floor(ms / 85)
				local fl = 0.55 + 0.45 * math.abs(math.sin(ms * 0.037) * math.sin(ms * 0.011 + 1))
				local cnt = math.clamp(1 + math.floor(I * 4.4), 1, nb) -- càng về sau càng nhiều tia cùng lúc
				local sig = n * 16 + cnt
				if sig ~= lastSig then
					lastSig = sig
					for i, f in ipairs(ER.bolts) do f.Visible = ((i - 1 + n * 2) % nb) < cnt end
				end
				blue.BackgroundTransparency = 1 - 0.36 * I * fl
			else
				blue.BackgroundTransparency = 1
				if lastSig ~= 0 then
					lastSig = 0
					for _, f in ipairs(ER.bolts) do f.Visible = false end
				end
			end
		end
		-- khung vỡ quanh điểm sét đánh: các mảnh (CanvasGroup chứa bản sao của Eren) bay ra
		ER.tiles = nil
		ER.soft = nil
		-- [v8] lúc tia sét to đánh: một đoạn viền trên của khung nứt, các mảnh nhích ra + nghiêng nhẹ (CHƯA văng)
		ER.crack = function(b) -- b = 0..1
			if not ER.soft then
				ER.soft = {}
				local cols, rows = 8, 5
				local P = Vector2.new(X0 - fx, Y0 - fy)
				for i = 2, 5 do
					local x1, y1 = math.floor(i * fw / cols), 0
					local x2, y2 = math.floor((i + 1) * fw / cols), math.floor(fh / rows)
					local tw_, th_ = x2 - x1, y2 - y1
					local cx, cy = x1 + tw_ / 2, y1 + th_ / 2
					local dx, dy = cx - P.X, -math.abs(cy - P.Y)
					local d = math.max(1, math.sqrt(dx * dx + dy * dy))
					local tg = new("CanvasGroup", {
						AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(fx + cx, fy + cy), Size = UDim2.fromOffset(tw_ + 1, th_ + 1),
						BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 8,
					}, L)
					local cl_ = art:Clone()
					cl_.Position = UDim2.fromOffset(-x1, -y1)
					cl_.Size = UDim2.fromOffset(fw, fh)
					cl_.Parent = tg
					new("UIStroke", { Color = WHITE, Thickness = 1.5, Transparency = 0.4 }, tg)
					ER.soft[#ER.soft + 1] = { g = tg, cx = cx, cy = cy, ux = dx / d, uy = dy / d, rot = rnd(-1, 1), t0 = rnd(0, 0.45) }
				end
			end
			for _, o in ipairs(ER.soft) do
				local kk = sm((b - o.t0) / 0.5)
				local jx, jy = rnd(-1.5, 1.5) * kk, rnd(-1.5, 1.5) * kk
				o.g.Position = UDim2.fromOffset(fx + o.cx + o.ux * 16 * u * kk + jx, fy + o.cy + o.uy * 16 * u * kk + 22 * u * kk * kk + jy)
				o.g.Rotation = o.rot * 9 * kk
			end
		end
		ER.shatter = function(s) -- s = giây kể từ lúc bắt đầu vỡ
			if ER.soft then
				for _, o in ipairs(ER.soft) do o.g:Destroy() end
				ER.soft = nil
			end
			if not ER.tiles then
				ER.tiles = {}
				ef.Visible = false
				local cols, rows = 8, 5
				local P = Vector2.new(X0 - fx, Y0 - fy)
				local D = math.sqrt(fw * fw + fh * fh)
				for i = 0, cols - 1 do
					for j = 0, rows - 1 do
						local x1, y1 = math.floor(i * fw / cols), math.floor(j * fh / rows)
						local x2, y2 = math.floor((i + 1) * fw / cols), math.floor((j + 1) * fh / rows)
						local tw_, th_ = x2 - x1, y2 - y1
						local cx, cy = x1 + tw_ / 2, y1 + th_ / 2
						local dx, dy = cx - P.X, cy - P.Y
						local d = math.sqrt(dx * dx + dy * dy)
						if d < 1 then d = 1 end
						local sp = (420 + 1300 * (1 - math.min(1, d / D))) * rnd(0.7, 1.3) -- [v8] văng MẠNH
						local tg = new("CanvasGroup", {
							AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(fx + cx, fy + cy), Size = UDim2.fromOffset(tw_ + 1, th_ + 1),
							BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 8,
						}, L)
						local ts = new("UIScale", { Scale = 1 }, tg)
						local cl_ = art:Clone()
						cl_.Position = UDim2.fromOffset(-x1, -y1)
						cl_.Size = UDim2.fromOffset(fw, fh)
						cl_.Parent = tg
						new("UIStroke", { Color = WHITE, Thickness = 1.5, Transparency = 0.4 }, tg)
						ER.tiles[#ER.tiles + 1] = { g = tg, sc = ts, cx = cx, cy = cy, vx = dx / d * sp, vy = dy / d * sp - 90, rot = rnd(-5.5, 5.5) * (1.3 - math.min(1, d / D)) }
					end
				end
			end
			local al = 1 - sm((s - 0.4) / 1.3)
			for _, o in ipairs(ER.tiles) do
				if al <= 0 then
					o.g.Visible = false
				else
					o.g.Position = UDim2.fromOffset(fx + o.cx + o.vx * s, fy + o.cy + o.vy * s + 420 * s * s)
					o.g.Rotation = math.deg(o.rot * s)
					o.sc.Scale = 1 + 0.2 * s
					o.g.GroupTransparency = 1 - al
				end
			end
		end
		-- dựng các bộ sét (nặng) rải ra nhiều khung hình trong lúc loading
		task.spawn(function()
			local specs = {
				{ fw * 0.53, fh * 0.4, { 5, fw * 0.2 } }, { fw * 0.27, fh * 0.7, { 4, fw * 0.16 } },
				{ fw * 0.72, fh * 0.4, { 4, fw * 0.16 } }, { fw * 0.53, fh * 0.42, nil },
					{ fw * 0.6, fh * 0.36, { 4, fw * 0.14 } }, { fw * 0.4, fh * 0.46, nil },
			}
			for _, sp in ipairs(specs) do
				if not ef.Parent then return end
				ER.bolts[#ER.bolts + 1] = boltSet(ef, fw, fh, sp[1], sp[2], sp[3], 7)
				task.wait()
			end
		end)
	end

	-- ---------------------------------------------------------------- lớp hiệu ứng toàn màn hình
	local flash = new("Frame", { Name = "flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, Visible = false, ZIndex = 3, Active = false }, L)
	local blk = new("Frame", { Name = "blk", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BorderSizePixel = 0, Visible = false, ZIndex = 2, Active = false }, L)
	local bar = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0, Visible = false, ZIndex = 9, Active = false }, L)
	local BS, BR, ARC = {}, {}, {} -- [v8] dải thân tia to, nhánh sét, vòng sét gai lúc nổ
	for i = 1, 24 do BS[i] = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0, Visible = false, ZIndex = 9, Active = false }, L) end
	for i = 1, 18 do
		BR[i] = {}
		for n = 1, 4 do BR[i][n] = seg(L, Vector2.new(0, 0), Vector2.new(10, 0), 3, WHITE, 0, 9); BR[i][n].Visible = false end
	end
	for i = 1, 9 do
		ARC[i] = {}
		for n = 1, 8 do ARC[i][n] = seg(L, Vector2.new(0, 0), Vector2.new(10, 0), 4, (n % 2 == 0) and WHITE or Color3.fromRGB(255, 236, 150), 0, 12); ARC[i][n].Visible = false end
	end
	local lastBr, lastArc, lastEdge = -1, -1, -1
	local bsN, bsW = {}, {}
	local bar2 = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = BOLTC, BackgroundTransparency = 0.65, BorderSizePixel = 0, Visible = false, ZIndex = 8, Active = false }, L)
	-- sao trắng (khung hình va chạm): đĩa trắng + tia
	local starDisc = circle(4)
	starDisc.Visible = false
	starDisc.BackgroundTransparency = 0
	local spikes = {}
	for i = 1, 44 do spikes[i] = seg(L, Vector2.new(0, 0), Vector2.new(10, 0), 6, WHITE, 0, 4); spikes[i].Visible = false end
	-- vết mực đen (dùng cả lúc va chạm lẫn lúc nổ vàng)
	local ink = {}
	for i = 1, 20 do
		local f = circle(5)
		f.BackgroundColor3 = BLACK
		f.BackgroundTransparency = 0
		f.Visible = false
		ink[i] = { f = f, a = rnd(0, 6.283), r = rnd(0.28, 0.75), s = rnd(0.03, 0.13), v = rnd(0.05, 0.3), asp = rnd(0.6, 1.6) }
	end
	-- nổ vàng (CanvasGroup để mờ dần cả cụm)
	local gold = new("CanvasGroup", { Name = "gold", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 6, Active = false }, L)
	local gc = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(X0, Y0), Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1, Active = false }, gold)
	local gcS = new("UIScale", { Scale = 1 }, gc)
	local discs = {}
	for i, d in ipairs({ { 0.78, Color3.fromRGB(122, 76, 0), 0.4 }, { 0.53, Color3.fromRGB(242, 194, 48), 0.05 }, { 0.36, Color3.fromRGB(255, 246, 184), 0 }, { 0.2, Color3.fromRGB(255, 254, 242), 0 } }) do
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(1, 1), Size = UDim2.fromOffset(d[1] * 2 * M, d[1] * 2 * M), BackgroundColor3 = d[2], BackgroundTransparency = d[3], BorderSizePixel = 0, ZIndex = i }, gc)
		corner(f, 99)
		discs[i] = f
	end
	local beam = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(1, 1), Size = UDim2.fromOffset(2, M * 4), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 5 }, gc)
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.28, 0.6), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(0.72, 0.6), NumberSequenceKeypoint.new(1, 1) }) }, beam)
	local rays = {}
	for i = 1, 44 do
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = (i % 3 == 0) and Color3.fromRGB(255, 248, 208) or Color3.fromRGB(255, 210, 63), BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 6 }, gc)
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }) }, f)
		rays[i] = { f = f, a = i / 44 * 6.283 + rnd(-0.03, 0.03), ph = rnd(0, 6), wd = 0.009 + 0.02 * math.abs(math.sin(i * 3)), L = M * (0.5 + 0.55 * math.abs(math.sin(i * 5))) }
	end
	local embers = {}
	for i = 1, 50 do
		embers[i] = { f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(255, 243, 168), BorderSizePixel = 0, ZIndex = 7 }, gc), a = rnd(0, 6.283), v = rnd(0.2, 1), d = rnd(0, 1), s = rnd(2, 5) }
	end
	local inkG = {}
	for i = 1, 20 do
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(7, 4, 0), BorderSizePixel = 0, ZIndex = 4 }, gc)
		corner(f, 99)
		inkG[i] = { f = f, a = rnd(0, 6.283), r = rnd(0.28, 0.75), s = rnd(0.03, 0.13), v = rnd(0.05, 0.3), asp = rnd(0.6, 1.6) }
	end
	local core = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 8 }, gc)
	corner(core, 99)
	-- sét toàn màn hình (2 bộ luân phiên, dựng nền sau)
	local fsets = {}
	for i = 1, 2 do
		local g = new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 9, Active = false, GroupTransparency = 1 }, L)
		fsets[i] = g
	end
	task.spawn(function()
		for i = 1, 2 do
			if not L.Parent then return end
			local f = boltSet(fsets[i], V.X, V.Y, V.X / 2, V.Y * (i == 1 and 0.8 or 0.66), nil, 3)
			f.Visible = true
			task.wait()
		end
	end)
	-- tia tốc độ trắng (lúc Eren gầm)
	local lines = {}
	for i = 1, 56 do lines[i] = seg(L, Vector2.new(0, 0), Vector2.new(10, 0), 3, WHITE, 1, 12); lines[i].Visible = false end
	-- hạt khói / mảnh bay vào UI lúc ráp lại
	local pts = {}
	for i = 1, 64 do
		local smoke = i % 3 == 0
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 14, Active = false }, L)
		if smoke then corner(f, 99) else new("UIStroke", { Color = WHITE, Thickness = 1, Transparency = 0.1 }, f) end
		pts[i] = { f = f, smoke = smoke }
	end

	-- ---------------------------------------------------------------- trạng thái cửa sổ "trần" (chỉ có Eren, tối) + thu / bung
	local bare = false
	local function enterBare()
		bare = true
		local F = math.min(V.X / 540, V.Y / 476)
		pcall(function() uiWind.veilSet(0.95, 1) end)
		uiWind.shut = true
		uiWind.force = { name = "idle", t0 = os.clock(), dur = 999 }
		flat.Visible, chrome.Visible, win.Visible = false, false, false
		shell.Size = UDim2.fromOffset(BW, BH)
		uiScale.Scale = F
		shell.Position = UDim2.fromOffset(V.X / 2 - BW * F * 0.54, (V.Y - BH * F) / 2)
		bgStroke.Transparency = 1
		shell.Visible = true
		return F
	end
	local function settle() -- trạng thái cuối: UI mở bình thường
		flat.Visible = true
		content.Parent = flat
		chrome.Parent = shell
		chrome.Visible = true
		win.Visible = false
		win.GroupTransparency = 0
		shell.Visible = true
		shell.Size = UDim2.fromOffset(BW, BH)
		uiScale.Scale = curScale
		shell.Position = UDim2.fromOffset(winX, winY)
		bgStroke.Transparency = 0.3
		bgCorner.CornerRadius = UDim.new(0, 30)
		if uiWind.artCorner then uiWind.artCorner.CornerRadius = UDim.new(0, 30) end
		pcall(function() uiWind.veilSet(0, 0) end)
		uiWind.force, uiWind.shut = nil, false
		minimized, busy, expanding = false, false, false
		applyWin()
	end

	local TL = LOADING and (5 + math.random() * 0.5) or 0 -- thời gian loading giả (giây)
	local BOLT = 1.5 -- [v8] tia sét TO đánh xuống + rung chuyển (giây), sau 3s sét quanh Eren, rồi mới nổ
	local STRIKE = 0.8 -- [v8] sét chạm: cảnh trắng + vết mực kéo dài (giây) rồi mới nổ vàng
	local TH = TL + 3 + BOLT - 0.35 -- s = 0.35 là lúc tia to chạm xong -> nổ
	local msgs = { { 0, "Khởi tạo" }, { 25, "Nạp module" }, { 60, "Kết nối remote" }, { 85, "Gần xong" } }
	lcx, lcy = C.X, C.Y
	logo.Position = UDim2.fromOffset(C.X, C.Y)
	logo.Visible = false
	logoScale.Scale = 1
	logoImg.ImageTransparency = 1

	-- [v7e] mốc thời gian (giây, tính từ lúc sét đánh): hết nổ ~4.2 -> TỐI 1s -> mở mắt -> titan hiện -> gầm (2 lần) -> kéo máy lùi -> ráp UI
	local T_EYES, T_LIT, T_ROAR, ROAR_GAP = 5.2, 5.8, 6.35, 1.15
	local PULL_T = T_ROAR + ROAR_GAP + 2.6
	local roar2At, waveDone = nil, {}
	local assembling, ASM0 = false, PULL_T + 0.62 -- giây (tính từ lúc sét đánh) bắt đầu ráp UI
	local ASM_LEN = 2.6
	local step, loadHidden = 0, false
	local roarAt = nil
	local F0 = 1
	local ptsInit = false
	do -- nạp sẵn ảnh Eren để mặt không bị đen lúc đầu (chờ tối đa 6 giây)
		local list, done = { ER.ef }, false
		if ch then list[#list + 1] = ch end
		task.spawn(function()
			pcall(function() game:GetService("ContentProvider"):PreloadAsync(list) end)
			done = true
		end)
		local w0 = os.clock()
		while not done and os.clock() - w0 < 2.5 do task.wait() end
	end
	pcall(function() if genv.DxZBootKill then genv.DxZBootKill() end end) -- [v7e] Eren đã sẵn sàng: lúc này mới gỡ màn chờ DxZ (mờ chồng lên loading Eren, không còn khoảng trống)
	local t0 = os.clock()
	local lastStar, lastLines = -1, -1
	local glassShards, glassT0 = nil, 0
	while true do
		if not gui.Parent then return end
		if skipped then L.Position = UDim2.new(); break end
		local t = os.clock() - t0

		-- ===== 1) loading (như cũ)
		local pu = math.clamp((t - 0.3) / (TL - 0.3), 0, 1)
		local pg = 100 * (0.88 * pu + 0.12 * sm(pu))
		local al = sm(t / 0.5) * (1 - sm((t - TL) / 0.4))
		if LOADING and t < TL + 0.5 then
			title.TextTransparency = 1 - al
			sub.TextTransparency = 1 - 0.8 * al
			sub.Text = "L O A D I N G " .. string.rep(".", math.floor(t * 3) % 4)
			track.BackgroundTransparency = 1 - 0.18 * al
			fill.BackgroundTransparency = 1 - al
			fill.Size = UDim2.fromScale(pg / 100, 1)
			msg.TextTransparency = 1 - 0.8 * al
			pct.TextTransparency = 1 - al
			pct.Text = math.floor(pg) .. "%"
			for _, m in ipairs(msgs) do if pg >= m[1] then msg.Text = m[2] end end
			if pg >= 100 then msg.Text = "Hoàn tất" end
			for i, g in ipairs(glows) do g.BackgroundTransparency = 1 - (0.025 + 0.012 * i) * al end
			if ch then
				local a = eo(t) * (1 - sm((t - TL) / 0.4))
				local br = (1 - math.cos(t * 2.3)) / 2
				ch.Size = UDim2.fromOffset(341 * (1 + 0.016 * br), 352 * (1 + 0.038 * br)) -- [v8] cỡ chọn bằng ErenPlacer
				ch.Position = UDim2.fromOffset(281 - 40 * (1 - eo(t)), 427)
				ch.ImageTransparency = 1 - a
				erenPose(t, a)
			end
			-- mảnh kính: trôi -> vỡ bắn ra rồi mờ đi khi Eren hiện
			for _, o in ipairs(shards) do
				local X, Y = o.x + math.sin(t * 0.7 + o.p) * 10, o.y + math.cos(t * 0.9 + o.p) * 8
				local d = math.sqrt(((X - 480) / 480) ^ 2 + ((Y - 270) / 270) ^ 2)
				local vis = math.clamp(1.25 - d, 0, 1) * sm(t / 0.8)
				if t >= TL then
					local s = t - TL
					X, Y = X + o.bx * eo(s / 0.5), Y + o.by * eo(s / 0.5)
					vis = vis * (1 - math.clamp(s / 0.5, 0, 1))
				end
				local f = o.f
				if vis <= 0.01 then
					f.BackgroundTransparency, o.st.Transparency = 1, 1
				else
					local p = S2(X, Y)
					local w = o.s * 2 * k
					f.Position = UDim2.fromOffset(p.X, p.Y)
					f.Size = UDim2.fromOffset(w, w * o.wr)
					f.Rotation = o.r + o.vr * t * 5
					f.BackgroundTransparency = 1 - 0.14 * vis
					o.st.Transparency = 1 - 0.75 * vis
				end
			end
		elseif not loadHidden then
			loadHidden = true -- loading đã mờ hẳn: ẩn cả cụm cho nhẹ
			stage.Visible = false
			for _, o in ipairs(shards) do o.f.Visible = false end
		end

		-- nền: tối dần như cũ, từ lúc sét đánh thì chuyển sang ĐEN HẲN
		local s = t - TH
		if s >= 0.35 then -- [v7i] sét chạm đất (0.35s) -> LÓE SÁNG 0.12s -> nổ (khung sao 0.33s nén lại còn 0.12s)
			if s < 0.35 + STRIKE then s = 0.35 + (s - 0.35) * (0.33 / STRIKE) else s = s + (0.33 - STRIKE) end
		end
		if s < 0 then
			uiWind.black = DIM_MAX * sm(t / 0.6)
			introDim = sm(t / 0.6)
		elseif not assembling then
			uiWind.black = DIM_MAX + (1 - DIM_MAX) * sm(s / 0.5)
			introDim = 1
		end

		-- ===== 2) Eren trong khung (TL -> TH) rồi sét đánh
		if t >= TL and s < 0.35 then
			local ms = (t - TL) * 1000
			ER.update(ms, sm((t - TL) / 0.45), ER.glAt(ms))
		end
		-- [v8] 3s đầu: chỉ có sét quanh Eren + sáng dần. Sau đó TIA SÉT TO đánh xuống, rung chuyển đúng BOLT giây, rồi nổ
		local bt = t - (TL + 3)
		local function boltShake(b) return (5 + 10 * math.clamp(b / BOLT, 0, 1)) * u end
		if bt >= 0 and s < 0.35 then
			local grow = sm(bt / 0.12)
			local w = ER.fw * 1.08 -- [v8] che hết cả khung + viền
			local bh = ER.fy + ER.fh + 12
			local sh = bh * grow / #BS
			for n, f in ipairs(BS) do -- thân tia sét: các dải rộng hẹp lởm chởm
				if bt - lastEdge > 0.14 then bsN[n] = (math.random() < 0.18) and rnd(1.04, 1.16) or rnd(0.95, 1.0) end -- đổi mép chậm, không nhiễu
				bsW[n] = (bsW[n] or 1) + ((bsN[n] or 1) - (bsW[n] or 1)) * 0.25 -- trượt mượt tới mép mới
				local wi = w * bsW[n] * (1 + 0.012 * math.sin(bt * 14 + n))
				f.Visible = true
				f.BackgroundTransparency = 0
				f.BackgroundColor3 = WHITE:Lerp(Color3.fromRGB(205, 228, 255), 0.5 + 0.5 * math.sin(bt * 22)) -- nhấp nháy nhẹ theo màu, không nhấp nháy đục
				f.Position = UDim2.fromOffset(X0, (n - 1) * sh)
				f.Size = UDim2.fromOffset(wi, sh + 2)
			end
			if bt - lastEdge > 0.14 then lastEdge = bt end
			bar2.Visible = true
			bar2.BackgroundTransparency = 0.6 + 0.12 * math.sin(bt * 17)
			bar2.Position = UDim2.fromOffset(X0, 0)
			bar2.Size = UDim2.fromOffset(w * 1.3, bh * grow)
			if bt - lastBr > 0.16 then -- nhánh sét gai góc tua ra hai bên
				lastBr = bt
				for bi, br in ipairs(BR) do
					local side = (bi % 2 == 0) and -1 or 1
					if bi > 8 then for _, f in ipairs(br) do f.Visible = false end continue end
					local a0 = Vector2.new(X0 + side * w * 0.5 * rnd(0.8, 1.0), rnd(0, bh) * grow)
					local b0 = a0 + Vector2.new(side * V.X * rnd(0.12, 0.42), rnd(-0.12, 0.3) * V.Y)
					local pts = jag(a0, b0, 0.45, 2)
					for n, f in ipairs(br) do
						if pts[n + 1] then f.Visible = true setSeg(f, pts[n], pts[n + 1], rnd(3, 5)) else f.Visible = false end
					end
				end
			end
			if bt > 0.35 then ER.crack(math.clamp((bt - 0.35) / (BOLT - 0.35), 0, 1)) end
			local j = boltShake(bt)
			L.Position = UDim2.fromOffset(rnd(-j, j), rnd(-j, j))
		elseif bar2.Visible then
			bar2.Visible = false
			for _, f in ipairs(BS) do f.Visible = false end
			for _, br in ipairs(BR) do for _, f in ipairs(br) do f.Visible = false end end
		end
		if s >= 0 then
			-- vệt sét trắng từ trên xuống
			if s >= 0.35 then bar.Visible = false end -- (s < 0.35: tia to xử lý ở trên)
			if s >= 0.35 and s < 4.5 then
				blk.Visible = true
				blk.BackgroundTransparency = s > 4.0 and sm((s - 4.0) / 0.4) or 0
			else
				blk.Visible = false
			end
			-- lóe sáng trắng khi sét chạm đất (mờ dần rồi nổ vàng)
			if s >= 0.35 and s < 0.68 then
				local fk = (s - 0.35) / 0.33
				local fwid = V.X * 0.04 + V.X * 1.1 * eo(fk) -- [v8] dải sáng lan từ chỗ sét ra hai bên
				flash.Visible = true
				flash.AnchorPoint = Vector2.new(0.5, 0)
				flash.Position = UDim2.fromOffset(X0, 0)
				flash.Size = UDim2.fromOffset(fwid, V.Y)
				flash.BackgroundTransparency = math.clamp((fk - 0.6) / 0.4, 0, 1) * 0.85
			elseif flash.Visible then
				flash.Visible = false
			end
			-- khung hình va chạm: sao trắng trên nền đen + vết mực
			if s >= 0.35 and s < 0.68 then
				local kk = (s - 0.35) / 0.33
				local R = M * (0.12 + 0.55 * kk)
				if s - lastStar > 0.085 then
					lastStar = s
					for i, sp in ipairs(spikes) do
						local a = i / #spikes * 6.283 + rnd(-0.05, 0.05)
						local len = R * ((i % 2 == 0) and rnd(0.7, 1.5) or rnd(0.35, 0.6))
						sp.Visible = true
						setSeg(sp, Vector2.new(X0, Y0), Vector2.new(X0 + math.cos(a) * len, Y0 + math.sin(a) * len * 0.75), R * 0.09)
					end
				end
				starDisc.Visible = true
				starDisc.Position = UDim2.fromOffset(X0, Y0)
				starDisc.Size = UDim2.fromOffset(R * 0.9, R * 0.7)
				bar.Visible = true
				bar.Position = UDim2.fromOffset(X0, 0)
				bar.Size = UDim2.fromOffset(ER.fw * 1.08 * (1 + 0.25 * kk), ER.fy + ER.fh + 12)
				for i = 1, 14 do
					local o = ink[i]
					local dd = M * o.r * (0.35 + kk * 0.5)
					o.f.Visible = true
					o.f.Position = UDim2.fromOffset(X0 + math.cos(o.a) * dd, Y0 + math.sin(o.a) * dd * 0.75)
					local sz = M * o.s * 2
					o.f.Size = UDim2.fromOffset(sz * 1.5, sz * o.asp)
				end
			else
				starDisc.Visible = false
				if s >= 0.68 then
					for _, sp in ipairs(spikes) do sp.Visible = false end
					for _, o in ipairs(ink) do o.f.Visible = false end
				end
			end
			-- nổ vàng
			if s >= 0.68 and s < 4.1 then
				-- [v8] ảnh vụ nổ: bung nảy từ chỗ sét chạm, phóng to dần, rồi mờ
				if fxA then
					if not fxE then
						fxE = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.92), BackgroundTransparency = 1, Image = fxA, ZIndex = 7, Active = false, Position = UDim2.fromOffset(X0, Y0) }, L)
					end
					local gs = s - 0.68
					local sc = 0.3 + 0.85 * backOut(gs / 0.4) + 0.15 * sm(gs / 2.2)
					local fw_ = V.X * 1.05 * sc
					fxE.Visible = true
					fxE.Size = UDim2.fromOffset(fw_, fw_ * 0.5625)
					fxE.ImageTransparency = sm((s - 2.0) / 1.7)
				end
				-- [v8] mảnh kính văng tung ra lúc nổ
				if not glassShards then
					glassShards, glassT0 = {}, s
					for i = 1, 42 do
						local sz = rnd(10, 36)
						local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 14, Active = false, Size = UDim2.fromOffset(sz, sz * rnd(0.35, 1)), Position = UDim2.fromOffset(X0, Y0), Rotation = rnd(0, 360) }, L)
						new("UIStroke", { Color = WHITE, Thickness = 1.5, Transparency = 0.2 }, f)
						local a, sp = rnd(0, 6.283), rnd(500, 1500) * (M / 800)
						glassShards[i] = { f = f, r = f.Rotation, vx = math.cos(a) * sp, vy = math.sin(a) * sp - 200, vr = rnd(-600, 600) }
					end
				end
				local gs = s - glassT0
				for _, o in ipairs(glassShards) do
					if gs > 2 then o.f.Visible = false
					else
						o.f.Position = UDim2.fromOffset(X0 + o.vx * gs, Y0 + o.vy * gs + 500 * gs * gs)
						o.f.Rotation = o.r + o.vr * gs
						o.f.BackgroundTransparency = 0.55 + 0.45 * sm(gs / 1.8)
					end
				end
				if fxA then
					-- đã có ảnh nổ: bỏ sét gai vẽ bằng code
				elseif s < 2.6 then -- [v8] sét gai góc toả ra từ tâm vụ nổ
					if s - lastArc > 0.07 then
						lastArc = s
						for _, arc in ipairs(ARC) do
							local a, len = rnd(0, 6.283), M * rnd(0.4, 0.95)
							local pts = jag(Vector2.new(X0, Y0), Vector2.new(X0 + math.cos(a) * len, Y0 + math.sin(a) * len * 0.75), 0.45, 3)
							for n, f in ipairs(arc) do
								if pts[n + 1] then f.Visible = true setSeg(f, pts[n], pts[n + 1], rnd(3, 8)) else f.Visible = false end
							end
						end
					end
				elseif lastArc > 0 then
					lastArc = -2
					for _, arc in ipairs(ARC) do for _, f in ipairs(arc) do f.Visible = false end end
				end
				local die = sm((s - 2.1) / 1.9)
				local kk = math.clamp((s - 0.68) / 1.8, 0, 1)
				local in_ = sm((s - 0.68) / 0.18)
				local j = 14 * (1 - die)
				gold.Visible = true
				gold.GroupTransparency = die
				gc.Position = UDim2.fromOffset(X0 + rnd(-j, j), Y0 + rnd(-j, j))
				gcS.Scale = 1 - 0.82 * die
				local bw = V.X * (0.2 + 0.05 * math.sin(s * 31)) * in_
				beam.Size = UDim2.fromOffset(math.max(2, bw * 2), M * 4)
				for i, r in ipairs(rays) do
					local a = r.a + math.sin(s * 2 + i * 7) * 0.12
					local len = r.L
					local ep = Vector2.new(math.cos(a) * len, math.sin(a) * len)
					setSeg(r.f, Vector2.new(1, 1), Vector2.new(1, 1) + ep, math.max(4, len * r.wd * 1.6))
					r.f.Visible = not fxA
				end
				for _, o in ipairs(inkG) do
					local dd = M * ((o.r + o.v * s * 0.5) % 0.55 + 0.27)
					o.f.Position = UDim2.fromOffset(1 + math.cos(o.a) * dd, 1 + math.sin(o.a) * dd * 0.75)
					local sz = M * o.s * 2
					o.f.Size = UDim2.fromOffset(sz * 1.5, sz * o.asp)
				end
				for _, e in ipairs(embers) do
					local q = (s * e.v * 1.3 + e.d) % 1
					local r = q * M * 0.65
					e.f.Position = UDim2.fromOffset(1 + math.cos(e.a) * r, 1 + math.sin(e.a) * r * 0.75)
					e.f.Size = UDim2.fromOffset(e.s, e.s)
					e.f.BackgroundTransparency = math.clamp(q, 0, 1)
				end
				local cr = M * (0.2 + 0.12 * kk + 0.015 * math.sin(s * 40))
				core.Size = UDim2.fromOffset(cr * 2, cr * 2)
				core.BackgroundTransparency = 1 - in_ * 0.85
			else
				if gold.Visible then gold.Visible = false end
				if fxE then fxE.Visible = false end
			end
			-- [v8] rung màn hình: mạnh ngay lúc nổ -> yếu dần -> hết
			do
				local amp = 0
				if s < 0.35 then
					amp = bt >= 0 and boltShake(bt) or 0
				elseif s < 0.68 then
					amp = 30 * u
				elseif s < 4.2 then
					local dec = 1 - sm((s - 0.68) / 3.5)
					amp = 30 * u * dec * dec
				end
				if amp > 0.3 then
					L.Position = UDim2.fromOffset(rnd(-amp, amp), rnd(-amp, amp))
				elseif L.Position ~= UDim2.new() then
					L.Position = UDim2.new()
				end
			end
			-- khung Eren vỡ
			if s >= 0.32 and s < 2.4 then ER.shatter(s - 0.32) elseif s >= 2.4 and ER.tiles then
				for _, o in ipairs(ER.tiles) do o.g:Destroy() end
				ER.tiles = nil
				ER.shatter = function() end
			end
			-- sét toàn màn hình nhấp nháy
			if s > 2.2 and s < 4.2 then
				local i = math.floor(s * 7) % 2 + 1
				local a = sm((s - 2.2) / 0.4) * (1 - sm((s - 3) / 1.2))
				for n, g in ipairs(fsets) do
					g.Visible = (n == i) and a > 0.01
					g.GroupTransparency = 1 - a
				end
			else
				for _, g in ipairs(fsets) do g.Visible = false end
			end

			-- ===== 3) cửa sổ trần: ĐEN 1s -> mở mắt (mắt phát sáng) -> Eren titan hiện ra -> gầm 2 lần (sóng âm, rung, khói, kính, rung)
			if s > 3.9 and not bare then F0 = enterBare() end
			if bare and not assembling then
				if s > T_EYES and uiWind.shut then
					uiWind.shut = false
					pcall(uiWind.openEyes)
				end
				local lit = sm((s - T_LIT) / 0.5) -- titan lộ ra khỏi bóng tối (trước khi gầm)
				pcall(function() uiWind.veilSet(0.95 - 0.75 * lit, 1) end)
				if s > T_ROAR and not roarAt then
					roarAt = s
					uiWind.force = { name = "roar", t0 = os.clock(), dur = 4 }
				end
				if roarAt then
					local q = s - roarAt
					if q > ROAR_GAP and not roar2At then
						roar2At = s
						uiWind.force = { name = "roar", t0 = os.clock(), dur = 4 } -- gầm lần 2: khói + kính hất ra thêm lần nữa
					end
					-- sóng âm lan ra từ miệng (mỗi tiếng gầm 4 vòng)
					local mx0 = V.X / 2 - BW * F0 * 0.54 + BW * F0 * 0.526
					local my0 = (V.Y - BH * F0) / 2 + BH * F0 * 0.68
					for i = 1, 8 do
						local wt = (i <= 4 and 0 or ROAR_GAP) + ((i - 1) % 4) * 0.2
						if not waveDone[i] and q >= wt then
							waveDone[i] = true
							if true then continue end -- [v8] bỏ sóng âm tròn
							local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, BorderSizePixel = 0, Active = false, ZIndex = 13, Position = UDim2.fromOffset(mx0, my0), Size = UDim2.fromOffset(24, 24) }, L)
							corner(f, 99)
							local st = new("UIStroke", { Thickness = 7, Color = WHITE, Transparency = 0.2 }, f)
							local info = TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
							TweenService:Create(f, info, { Size = UDim2.fromOffset(M * 1.8, M * 1.8) }):Play()
							TweenService:Create(st, info, { Transparency = 1, Thickness = 1 }):Play()
							task.delay(1.6, function() pcall(function() f:Destroy() end) end)
						end
					end
					-- rung: mỗi tiếng gầm một đợt rung
					local function pulse(qq) if qq < 0 or qq > 2.6 then return 0 end return sm(qq / 0.09) * (1 - sm((qq - 0.5) / 2.1)) end
					local sk = math.max(pulse(q), roar2At and pulse(s - roar2At) or 0)
					local kA = 16 * sk * F0
					shell.Position = UDim2.fromOffset(V.X / 2 - BW * F0 * 0.54 + kA * (math.sin(t * 63) + 0.6 * math.sin(t * 101 + 1)) * 0.5, (V.Y - BH * F0) / 2 + kA * (math.sin(t * 57 + 2) + 0.6 * math.sin(t * 89)) * 0.5)
					-- tia tốc độ
					if q < ROAR_GAP + 2.6 then
						local la = sm(q / 0.1) * (1 - sm((q - (ROAR_GAP + 2)) / 0.55))
						if s - lastLines > 0.06 then
							lastLines = s
							for i, l in ipairs(lines) do
								local a = (i + rnd(-0.4, 0.4)) / #lines * 6.283
								local i0, i1 = rnd(0.76, 1.1), 1.5
								local ca, sa = math.cos(a), math.sin(a)
								l.Visible = true
								setSeg(l, Vector2.new(X0 + ca * i0 * V.X / 2, V.Y / 2 + sa * i0 * V.Y / 2), Vector2.new(X0 + ca * i1 * V.X / 2, V.Y / 2 + sa * i1 * V.Y / 2), rnd(2, 7))
								l:SetAttribute("a", rnd(0.35, 0.85))
							end
						end
						for _, l in ipairs(lines) do l.BackgroundTransparency = 1 - math.clamp((l:GetAttribute("a") or 0.5) * la, 0, 1) end
					else
						for _, l in ipairs(lines) do l.Visible = false end
					end
				end
			end
			-- ===== 4) kéo máy lùi: cửa sổ về chỗ cũ, nền sáng lại, rồi UI tụ thành
			if bare and s > PULL_T and step == 0 then
				step = 1
				for _, l in ipairs(lines) do l.Visible = false end
				uiWind.force = nil
				local ti = TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
				TweenService:Create(uiScale, ti, { Scale = curScale }):Play()
				TweenService:Create(shell, ti, { Position = UDim2.fromOffset(winX, winY) }):Play()
				bgStroke.Transparency = 0.3
				local bv = Instance.new("NumberValue")
				bv.Value = 1
				bv.Changed:Connect(function(v) uiWind.black = v end)
				TweenService:Create(bv, ti, { Value = DIM_MAX }):Play()
				task.delay(0.6, function() bv:Destroy() end)
				-- vignette + veil tắt dần 1.3s
				task.spawn(function()
					local v0 = os.clock()
					while os.clock() - v0 < 1.3 and L.Parent do
						local a = 1 - sm((os.clock() - v0) / 1.3)
						pcall(function() uiWind.veilSet(0.2 * a, a) end)
						RunService.RenderStepped:Wait()
					end
					pcall(function() uiWind.veilSet(0, 0) end)
				end)
				assembling = true
				uiWind.black = 1
			end
		end

		-- ===== 5) ráp UI: hạt từ miệng Eren bay tới các chỗ trong cửa sổ, UI hiện dần
		if assembling then
			local a = s - ASM0
			if step == 1 then
				-- giữ uiWind.black do tween điều khiển (NumberValue.Changed); khi tween xong nhả về chế độ tự động
				if s > PULL_T + 0.55 then
					uiWind.black = nil
					introDim = 1
					dimK = 1
					step = 2
				end
			end
			if a >= 0 and step == 2 and not ptsInit then
				ptsInit = true
				step = 3
				flat.Visible = true
				content.Parent = win
				chrome.Parent = win
				chrome.Visible = true
				win.GroupTransparency = 1
				win.Visible = true
				TweenService:Create(win, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { GroupTransparency = 0 }):Play()
				local sx, sy, sw, sh = winX, winY, BW * curScale, BH * curScale
				local mx, my = sx + sw * 0.526, sy + sh * 0.68
				for _, p in ipairs(pts) do
					p.sx, p.sy = mx + rnd(-40, 40), my + rnd(-30, 30)
					p.tx, p.ty = sx + rnd(0, sw), sy + rnd(0, sh)
					p.cx, p.cy = rnd(0, V.X), rnd(0, V.Y)
					p.sz = p.smoke and rnd(60, 140) or rnd(9, 26)
					p.rot = rnd(-90, 90)
					p.dur = rnd(0.7, 1.1)
					p.en = rnd(0.45, ASM_LEN - 0.5)
				end
			end
			if ptsInit then
				for _, p in ipairs(pts) do
					local kq = (a - (p.en - p.dur)) / p.dur
					local after = a - p.en
					if kq < 0 or after > 0.45 then
						p.f.Visible = false
					else
						local e = sm(kq)
						local uu = 1 - e
						local x = uu * uu * p.sx + 2 * uu * e * p.cx + e * e * p.tx
						local y = uu * uu * p.sy + 2 * uu * e * p.cy + e * e * p.ty
						local fade = 1 - math.clamp(after / 0.45, 0, 1)
						p.f.Visible = true
						p.f.Position = UDim2.fromOffset(x, y)
						if p.smoke then
							local z = p.sz * (1.3 - 0.6 * e)
							p.f.Size = UDim2.fromOffset(z, z)
							p.f.BackgroundTransparency = 1 - 0.18 * fade * math.clamp(kq * 3, 0, 1)
						else
							local z = p.sz * (1.2 - 0.5 * e)
							p.f.Size = UDim2.fromOffset(z, z * 0.7)
							p.f.Rotation = p.rot * uu
							p.f.BackgroundTransparency = 1 - 0.22 * fade
						end
					end
				end
			end
			if a >= ASM_LEN then break end
		end
		RunService.RenderStepped:Wait()
	end

	-- ---------------------------------------------------------------- kết thúc (xong hẳn hoặc bấm Bỏ qua)
	pcall(function() skipBtn:Destroy() end)
	local wasAssembling = assembling
	if skipped then
		pcall(function() L:Destroy() end)
		if wasAssembling then
			uiWind.black, introDim, dimK = nil, 1, 1
			settle()
		else
			-- chưa tới đoạn ráp UI: về chế độ bình thường rồi bung UI từ logo như mở app
			uiWind.force, uiWind.shut = nil, false
			pcall(function() uiWind.veilSet(0, 0) end)
			flat.Visible = true
			content.Parent = flat
			chrome.Parent = shell
			shell.Visible = false
			bgStroke.Transparency = 0.3
			bgCorner.CornerRadius = UDim.new(0, 30)
			if uiWind.artCorner then uiWind.artCorner.CornerRadius = UDim.new(0, 30) end
			local b0 = uiWind.black or DIM_MAX
			for i = 1, 10 do
				uiWind.black = b0 + (DIM_MAX - b0) * (i / 10)
				task.wait(0.03)
			end
			uiWind.black, introDim, dimK = nil, 1, 1
			lcx, lcy = C.X, C.Y
			logo.Position = UDim2.fromOffset(lcx, lcy)
			logoScale.Scale = 1
			logoImg.ImageTransparency = 0
			logo.ZIndex = 40
			logo.Visible = true
			busy = false
			expand()
		end
	else
		pcall(function() L:Destroy() end)
		settle()
	end
	introDim, uiWind.black = nil, nil
	task.delay(0.3, function() logo.ZIndex = 1 end)
	-- hiệu ứng cuối (chỉ khi xem hết intro): quét sáng qua cửa sổ, số thống kê chạy lên, tia điện bò quanh khung
	if not skipped then
		task.spawn(function()
			pcall(function()
				local sw = new("Frame", { Name = "sweep", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 20, Active = false }, shell)
				corner(sw, 30)
				local gr = new("UIGradient", {
					Rotation = 20, Offset = Vector2.new(-1.2, 0),
					Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1) }),
				}, sw)
				TweenService:Create(gr, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Offset = Vector2.new(1.2, 0) }):Play()
				task.delay(0.85, function() pcall(function() sw:Destroy() end) end)
			end)
			pcall(function() -- số thống kê chạy từ 0 lên
				local lbls = uiWind.statLbl
				if not lbls then return end
				local list = {}
				for _, l in pairs(lbls) do
					local txt = l.Text
					local num, suf = txt:match("^([%d,%.]+)(M?)$")
					local n = num and tonumber((num:gsub(",", "")))
					if n then list[#list + 1] = { l = l, txt = txt, n = n, suf = suf, dec = suf == "M" } end
				end
				local c0 = os.clock()
				while os.clock() - c0 < 1.2 do
					for i, o in ipairs(list) do
						if o.l.Text ~= o.txt and o.l.Text ~= o.cur then o.dead = true end
						if not o.dead then
							local kq = math.clamp((os.clock() - c0 - i * 0.07) / 0.8, 0, 1)
							local x = o.n * (1 - (1 - kq) ^ 3)
							o.cur = (kq >= 1) and o.txt or (o.dec and string.format("%.1fM", x) or tostring(math.floor(x + 0.5)))
							o.l.Text = o.cur
						end
					end
					RunService.RenderStepped:Wait()
				end
				for _, o in ipairs(list) do if not o.dead then o.l.Text = o.txt end end
			end)
		end)
		task.spawn(function()
			pcall(function()
				local fxg = new("Frame", { Name = "sparks", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 31, Active = false }, gui)
				local sx, sy, sw, sh = winX, winY, BW * curScale, BH * curScale
				local emb = {}
				for i = 1, 40 do
					emb[i] = { f = new("Frame", { Size = UDim2.fromOffset(2, 2), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, fxg), x = sx + rnd(0, sw), y = sy + rnd(0, sh), vx = rnd(-40, 40), vy = rnd(-60, 40) }
				end
				local arcs, nx, last, s0 = {}, 0, os.clock(), os.clock()
				while gui.Parent do
					local n = os.clock()
					local s = n - s0
					local dt = math.min(0.05, n - last)
					last = n
					if s > 1.4 then break end
					if s > nx then
						nx = s + 0.07
						for _, f in ipairs(arcs) do f:Destroy() end
						arcs = {}
						for _ = 1, 5 do
							local top, a, e = math.random() < 0.6, rnd(0, 0.85), math.random() < 0.5 and 0 or 1
							local prev
							for i = 0, 11 do
								local kq = a + i * 0.014
								local p = Vector2.new(sx + (top and kq * sw or e * sw) + rnd(-9, 9), sy + (top and e * sh or kq * sh) + rnd(-9, 9))
								if prev then arcs[#arcs + 1] = seg(fxg, prev, p, 1.5, Color3.fromRGB(228, 243, 255), 0, 1) end
								prev = p
							end
						end
					end
					for _, f in ipairs(arcs) do f.BackgroundTransparency = s / 1.4 end
					for _, p in ipairs(emb) do
						p.vy = p.vy + 220 * dt
						p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
						p.f.Position = UDim2.fromOffset(p.x, p.y)
						p.f.BackgroundTransparency = s / 1.4
					end
					RunService.RenderStepped:Wait()
				end
				fxg:Destroy()
			end)
		end)
	end
	task.delay(0.75, function() introDone = true end)
end
local introStarted = false
local function startIntro() -- gọi ở cuối file, khi mọi chức năng đã load xong
	if introStarted or not INTRO then return end
	introStarted = true
	if genv.DxZ_AutoSkip == true then -- [v9] toggle "Auto skip animation" (Setting > General): bỏ qua hẳn animation, UI bung thẳng từ logo
		task.spawn(function()
			lcx, lcy = LOGO / 2 + 18, vp().Y - LOGO / 2 - 18
			logo.Position = UDim2.fromOffset(lcx, lcy)
			logoScale.Scale = 1
			logoImg.ImageTransparency = 0
			logo.ZIndex = 40
			logo.Visible = true
			busy = false
			task.wait(0.15)
			pcall(expand)
			task.delay(0.9, function() logo.ZIndex = 1; introDone = true end)
		end)
		return
	end
	task.spawn(function()
		local ok, err = pcall(runIntro)
		if not ok then
			warn("[DxZ] intro lỗi: " .. tostring(err))
			pcall(function() if genv.DxZBootKill then genv.DxZBootKill() end end)
			pcall(function() local o = gui:FindFirstChild("intro"); if o then o:Destroy() end end)
			pcall(function() local o = gui:FindFirstChild("DxZSkip"); if o then o:Destroy() end end)
			pcall(function() local o = gui:FindFirstChild("sparks"); if o then o:Destroy() end end)
			-- trả mọi thứ về trạng thái bình thường (kể cả khi lỗi giữa chừng lúc cửa sổ đang ở chế độ "trần")
			uiWind.black, uiWind.force, uiWind.shut = nil, nil, false
			pcall(function() uiWind.veilSet(0, 0) end)
			pcall(function()
				flat.Visible = true
				content.Parent = flat
				chrome.Parent = shell
				win.Visible = false
				win.GroupTransparency = 0
				shell.Visible = false
				bgStroke.Transparency = 0.3
				bgCorner.CornerRadius = UDim.new(0, 30)
				if uiWind.artCorner then uiWind.artCorner.CornerRadius = UDim.new(0, 30) end
			end)
			logo.ZIndex = 1
			introDim = nil
			busy = false
			lcx, lcy = LOGO / 2 + 18, vp().Y - LOGO / 2 - 18
			if minimized then pcall(expand) end
			task.delay(0.8, function() introDone = true end)
		end
	end)
end
uiWind.startIntro = startIntro
if INTRO then task.delay(75, startIntro) end -- dự phòng: nếu script chưa chạy tới cuối file thì vẫn tự mở UI
end

------------------------------------------------------------------ thanh kéo ở dưới (di chuyển) + viền / góc (phóng to thu nhỏ)
do
	-- thanh kéo: sáng + nổi (có nền tối phía sau + quầng sáng). Kéo trúng TÂM (barCore) = dời UI ngay;
	-- kéo trong vùng rộng quanh nó (barOuter) thì phải GIỮ đủ 1s mới dời được.
	local BAR_HOLD = 1.0
	local barY = 461
	local barHalo = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(BW / 2, barY), Size = UDim2.fromOffset(180, 30),
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, BorderSizePixel = 0, ZIndex = 1,
	}, chrome)
	corner(barHalo, 99)
	local barBack = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(BW / 2, barY), Size = UDim2.fromOffset(162, 16),
		BackgroundColor3 = Color3.fromRGB(8, 10, 14), BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = 2,
	}, chrome)
	corner(barBack, 99)
	local barPill = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(BW / 2, barY), Size = UDim2.fromOffset(140, 8),
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.12, BorderSizePixel = 0, ZIndex = 3,
	}, chrome)
	corner(barPill, 99)
	local barSt = stroke(barPill, 1.5, 0.1)
	local barOuter = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(BW / 2, barY - 2), Size = UDim2.fromOffset(340, 44),
		BackgroundTransparency = 1, Active = true, ZIndex = 5,
	}, chrome)
	local barCore = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(BW / 2, barY), Size = UDim2.fromOffset(200, 34),
		BackgroundTransparency = 1, Active = true, ZIndex = 6,
	}, chrome)
	local barDown, barHov = false, 0
	local function barLook(state) -- 0 nghỉ, 1 chạm / hover, 2 đang dời
		local w, h = 140, 8
		if state >= 1 then w, h = 180, 10 end
		tw(barPill, 0.2, { Size = UDim2.fromOffset(w, h), BackgroundTransparency = state >= 1 and 0 or 0.12 })
		tw(barSt, 0.2, { Transparency = state >= 1 and 0 or 0.1, Thickness = state == 2 and 2.5 or 1.5 })
		tw(barBack, 0.2, { Size = UDim2.fromOffset(w + 22, h + 8) })
		tw(barHalo, 0.25, { Size = UDim2.fromOffset(w + 40, h + 22), BackgroundTransparency = state == 2 and 0.45 or (state == 1 and 0.72 or 0.9) })
	end
	local function startBar(input, instant)
		if not claim(input) then return end
		closeDD()
		barDown = true
		barLook(1)
		local down, armed = true, false
		local curPos = v2(input.Position)
		local x0, y0, p0
		local function arm()
			armed = true
			x0, y0, p0 = winX, winY, curPos -- tính từ lúc lên cò nên không bị giật
			barLook(2)
		end
		if instant then arm() else task.delay(BAR_HOLD, function() if down then arm() end end) end
		track(input, function(pos)
			curPos = v2(pos)
			if not armed then return end
			local d = curPos - p0
			winX, winY = x0 + d.X, y0 + d.Y
			clampPos()
			winDirty = true
		end, function()
			down, barDown = false, false
			barLook(barHov > 0 and 1 or 0)
		end)
	end
	for _, f in ipairs({ barOuter, barCore }) do
		f.MouseEnter:Connect(function() barHov = barHov + 1; if not barDown then barLook(1) end end)
		f.MouseLeave:Connect(function() barHov = math.max(0, barHov - 1); if barHov == 0 and not barDown then barLook(0) end end)
	end
	barCore.InputBegan:Connect(function(input) if isPress(input) then startBar(input, true) end end)
	barOuter.InputBegan:Connect(function(input) if isPress(input) then startBar(input, false) end end)
	barLook(0)

	-- viền + góc: kéo để đổi tỉ lệ. Phải GIỮ đủ 1s mới "lên cò" (tránh lia nhầm).
	-- Chạm / lia tay qua viền thì 1 đoạn viền sáng lên: sáng nhất ở chỗ tay, nhạt dần ra hai bên (chỉ phần viền)
	local DWELL, RIMR, RIML = 1.0, 46, 170
	local resizing, touchDown, hovers = false, false, 0
	local ovX, ovY = nil, nil -- đang "lên cò": ép đỉnh sáng nằm đúng trên cạnh đang kéo

	-- 4 vành sáng: mỗi vành là bản sao viền cửa sổ, bị cắt còn 1 dải sát cạnh; gradient đặt đỉnh sáng tại chỗ tay
	local rimDefs = {
		{ sx = -10, sy = -10, w = BW + 20, h = 56, rot = 0 }, -- trên
		{ sx = -10, sy = BH - 46, w = BW + 20, h = 56, rot = 0 }, -- dưới
		{ sx = -10, sy = 44, w = 56, h = BH - 88, rot = 90 }, -- trái
		{ sx = BW - 46, sy = 44, w = 56, h = BH - 88, rot = 90 }, -- phải
	}
	local rims = {}
	for i, d in ipairs(rimDefs) do
		local clip = new("Frame", {
			Position = UDim2.fromOffset(d.sx, d.sy), Size = UDim2.fromOffset(d.w, d.h),
			BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 2,
		}, chrome)
		local ring = new("Frame", { Position = UDim2.fromOffset(-d.sx, -d.sy), Size = UDim2.fromOffset(BW, BH), BackgroundTransparency = 1 }, clip)
		corner(ring, 30)
		local st = new("UIStroke", { Thickness = 3, Transparency = 1, Color = WHITE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ring)
		rims[i] = { st = st, gr = new("UIGradient", { Rotation = d.rot }, st), on = false }
	end

	-- dãy trong suốt: đỉnh sáng (peak) tại p, nhạt dần tới 1 (ẩn) ở cách p đoạn w
	local function peakSeq(p, w, peak)
		p = math.clamp(p, 0.002, 0.998)
		local a, b = p - w, p + w
		local function f(t) return 1 - (1 - peak) * math.max(0, 1 - math.abs(t - p) / w) end
		local k = { NumberSequenceKeypoint.new(0, f(0)) }
		if a > 0.002 then k[#k + 1] = NumberSequenceKeypoint.new(a, 1) end
		k[#k + 1] = NumberSequenceKeypoint.new(p, peak)
		if b < 0.998 then k[#k + 1] = NumberSequenceKeypoint.new(b, 1) end
		k[#k + 1] = NumberSequenceKeypoint.new(1, f(1))
		return NumberSequence.new(k)
	end
	-- lx, ly: toạ độ tay trong cửa sổ (chưa nhân scale); osx/osy: ép tay nằm đúng trên cạnh (-1 / 1)
	local function rimSet(lx, ly, osx, osy)
		if osx == 1 then lx = BW elseif osx == -1 then lx = 0 end
		if osy == 1 then ly = BH elseif osy == -1 then ly = 0 end
		local ax, ay = math.clamp(lx / BW, 0, 1), math.clamp(ly / BH, 0, 1)
		local inX, inY = lx > -12 and lx < BW + 12, ly > -12 and ly < BH + 12
		local dist = { math.abs(ly), math.abs(ly - BH), math.abs(lx), math.abs(lx - BW) }
		local along = { ax, ax, ay, ay }
		local len = { RIML / BW, RIML / BW, RIML / BH, RIML / BH }
		local inside = { inX, inX, inY, inY }
		for i, r in ipairs(rims) do
			local on = inside[i] and dist[i] < RIMR
			if on then
				r.gr.Transparency = peakSeq(along[i], len[i], 0.85 * math.min(1, dist[i] / RIMR))
				if not r.on then tw(r.st, 0.12, { Transparency = 0 }) end
			elseif r.on then
				tw(r.st, 0.2, { Transparency = 1 })
			end
			r.on = on
		end
	end
	local function rimClear()
		for _, r in ipairs(rims) do
			if r.on then tw(r.st, 0.25, { Transparency = 1 }); r.on = false end
		end
	end
	local function toLocal(sx, sy)
		local a = shell.AbsolutePosition
		local s = shell.AbsoluteSize.X / BW
		if s <= 0 then s = 1 end
		return (sx - a.X) / s, (sy - a.Y) / s
	end
	-- chuột: lấy toạ độ chính xác mỗi khung hình (chỉ khi đang hover viền / đang kéo)
	local lastM = Vector2.new(-1, -1)
	rimFrame = function()
		if touchDown then return end
		if hovers > 0 or resizing then
			local m = UIS:GetMouseLocation()
			if resizing or m ~= lastM then
				lastM = m
				local lx, ly = toLocal(m.X, m.Y)
				rimSet(lx, ly, ovX, ovY)
			end
		else
			rimClear()
		end
	end

	-- tia sáng khi giữ viền: xuất phát từ điểm giữ, chạy 1 vòng viền rồi về đúng điểm đó trong DWELL giây
	local NR, RR = 240, 30
	local pts, dots, rayGen = {}, {}, 0
	do
		local sw, sh, arc = BW - 2 * RR, BH - 2 * RR, math.pi * RR / 2
		local segs = {} -- { dài, hàm(t) } theo chiều kim đồng hồ từ cạnh trên
		local function line(len, x0, y0, dx, dy) segs[#segs + 1] = { len, function(t) return x0 + dx * t, y0 + dy * t end } end
		local function turn(cx, cy, a0) segs[#segs + 1] = { arc, function(t) local a = a0 + t / RR; return cx + RR * math.cos(a), cy + RR * math.sin(a) end } end
		line(sw, RR, 0, 1, 0) turn(BW - RR, RR, -math.pi / 2)
		line(sh, BW, RR, 0, 1) turn(BW - RR, BH - RR, 0)
		line(sw, BW - RR, BH, -1, 0) turn(RR, BH - RR, math.pi / 2)
		line(sh, 0, BH - RR, 0, -1) turn(RR, RR, math.pi)
		local P = 2 * sw + 2 * sh + 4 * arc
		for i = 1, NR do
			local d = (i - 1) / NR * P
			for _, sg in ipairs(segs) do
				if d <= sg[1] then pts[i] = Vector2.new(sg[2](d)) break end
				d = d - sg[1]
			end
			pts[i] = pts[i] or Vector2.new(RR, 0)
		end
	end
	local function startRay(lx, ly, onDone)
		rayGen = rayGen + 1
		local gen = rayGen
		if #dots == 0 then
			for i = 1, NR do
				local d = new("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(pts[i].X, pts[i].Y),
					BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 4, Visible = false,
				}, chrome)
				corner(d, 99)
				dots[i] = d
			end
		end
		local from, best = 1, math.huge
		for i, p in ipairs(pts) do
			local m = (p - Vector2.new(lx, ly)).Magnitude
			if m < best then from, best = i, m end
		end
		local function paint(prog, k)
			local head = prog * NR
			for i, d in ipairs(dots) do
				local g = head - ((i - from) % NR) -- số chấm phía sau đầu tia
				if g < 0 then
					d.Visible = false
				else
					local b = (0.35 + 0.65 * math.clamp(1 - g / (NR * 0.22), 0, 1)) * k
					d.Visible = true
					d.BackgroundTransparency = 1 - b
					d.Size = UDim2.fromOffset(4 + 8 * b, 4 + 8 * b)
				end
			end
		end
		local t0, prog, fadeT = os.clock(), 0, nil
		local conn
		conn = RunService.RenderStepped:Connect(function()
			if gen ~= rayGen then conn:Disconnect() return end
			local now = os.clock()
			if not fadeT then
				prog = math.min(1, (now - t0) / DWELL)
				paint(prog, 1)
				if prog >= 1 then fadeT = now onDone() end
			else
				local u = (now - fadeT) / 0.4
				if u >= 1 then
					for _, d in ipairs(dots) do d.Visible = false end
					conn:Disconnect()
				else
					paint(prog, 1 - u)
				end
			end
		end)
		return function() fadeT = fadeT or os.clock() end -- thả sớm: tia mờ dần, không lên cò
	end

	local function startResize(input, sx, sy)
		if not claim(input) then return end
		closeDD()
		local isTouch = input.UserInputType == Enum.UserInputType.Touch
		local curPos = v2(input.Position)
		local down, armed = true, false
		local s0, w0, h0, l0, t0, r0, b0, cx0, cy0, p0
		resizing, touchDown = true, isTouch
		local function touchRim(pos)
			if not isTouch then return end
			-- cảm ứng: toạ độ dọc có thể lệch inset thanh trên, nên ép đỉnh sáng nằm đúng cạnh đang chạm
			local lx, ly = toLocal(pos.X, pos.Y + GuiService:GetGuiInset().Y)
			rimSet(lx, ly, sx, sy)
		end
		touchRim(input.Position)
		for _, r in ipairs(rims) do tw(r.st, DWELL, { Thickness = 4.5 }) end -- viền dày dần trong lúc giữ
		local px, py = input.Position.X, input.Position.Y + GuiService:GetGuiInset().Y
		local lx, ly = toLocal(px, py)
		if sx == 1 then lx = BW elseif sx == -1 then lx = 0 end
		if sy == 1 then ly = BH elseif sy == -1 then ly = 0 end
		local stopRay = startRay(lx, ly, function()
			if not down then return end
			armed = true
			ovX, ovY = sx, sy
			s0 = curScale
			w0, h0 = BW * s0, BH * s0
			l0, t0 = winX, winY
			r0, b0 = l0 + w0, t0 + h0
			cx0, cy0 = l0 + w0 / 2, t0 + h0 / 2
			p0 = curPos -- tính từ lúc lên cò nên không bị giật
			for _, r in ipairs(rims) do tw(r.st, 0.15, { Thickness = 6 }) end
			tw(bgStroke, 0.15, { Transparency = 0.1 })
		end)
		track(input, function(pos)
			curPos = v2(pos)
			touchRim(pos)
			if not armed then return end
			local d = curPos - p0
			local k
			if sx ~= 0 then k = (w0 + sx * d.X) / BW end
			if sy ~= 0 then
				local k2 = (h0 + sy * d.Y) / BH
				k = k and math.max(k, k2) or k2
			end
			curScale = math.clamp(k, math.min(0.4, s0), math.max(maxScaleFor(), s0))
			local nw, nh = BW * curScale, BH * curScale
			if sx == -1 then winX = r0 - nw elseif sx == 0 then winX = cx0 - nw / 2 else winX = l0 end
			if sy == -1 then winY = b0 - nh elseif sy == 0 then winY = cy0 - nh / 2 else winY = t0 end
			winDirty = true
		end, function()
			down = false
			stopRay()
			resizing, touchDown = false, false
			ovX, ovY = nil, nil
			for _, r in ipairs(rims) do tw(r.st, 0.2, { Thickness = 3 }) end
			tw(bgStroke, 0.25, { Transparency = 0.3 })
			if isTouch then rimClear() end
			if armed and changedHook then changedHook() end -- đổi cỡ UI = thay đổi chưa lưu
		end)
	end
	-- vùng bắt cảm ứng: dày 44 (10 trong + 34 ngoài cửa sổ), góc 48x48; thanh kéo (ZIndex 5-6) thắng ở đoạn giữa cạnh dưới
	local hdefs = {
		{ 1, 0, BW - 10, 14, 44, BH - 28, 3 }, { -1, 0, -34, 14, 44, BH - 28, 3 },
		{ 0, 1, 14, BH - 10, BW - 28, 44, 3 }, { 0, -1, 14, -34, BW - 28, 44, 3 },
		{ 1, 1, BW - 14, BH - 14, 48, 48, 4 }, { -1, 1, -34, BH - 14, 48, 48, 4 },
		{ 1, -1, BW - 14, -34, 48, 48, 4 }, { -1, -1, -34, -34, 48, 48, 4 },
	}
	for _, d in ipairs(hdefs) do
		local sx, sy = d[1], d[2]
		local h = new("Frame", {
			Position = UDim2.fromOffset(d[3], d[4]), Size = UDim2.fromOffset(d[5], d[6]),
			BackgroundTransparency = 1, Active = true, ZIndex = d[7],
		}, chrome)
		h.MouseEnter:Connect(function() hovers = hovers + 1 end)
		h.MouseLeave:Connect(function() hovers = math.max(0, hovers - 1) end)
		h.InputBegan:Connect(function(input)
			if isPress(input) then startResize(input, sx, sy) end
		end)
	end
end

do
	local cam = workspace.CurrentCamera
	if cam then
		conns[#conns + 1] = cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			curScale = math.min(curScale, maxScaleFor())
			clampPos()
			clampLogo()
			logo.Position = UDim2.fromOffset(lcx, lcy)
			if (not minimized) and not busy then applyWin() end
		end)
	end
end

------------------------------------------------------------------ bấm ra ngoài dropdown thì đóng + phím tắt + lăn chuột
local function insideUI(p)
	local function inR(o)
		local ap, as = o.AbsolutePosition, o.AbsoluteSize
		return p.X >= ap.X and p.X <= ap.X + as.X and p.Y >= ap.Y and p.Y <= ap.Y + as.Y
	end
	if gui.Enabled and shell.Visible and inR(shell) then return true end
	local fl = gui:FindFirstChild("float") -- các Mục đã kéo ra ngoài cũng là UI
	if fl then
		for _, c in ipairs(fl:GetChildren()) do
			if c:IsA("GuiObject") and c.Visible and inR(c) then return true end
		end
	end
	return false
end
conns[#conns + 1] = UIS.InputBegan:Connect(function(input, gp)
	-- chỉ xét InputBegan (lần chạm mới): không dùng InputEnded / vị trí kéo. Đang có gesture của dropdown thì không đóng.
	if isPress(input) and openDD and not ddLock then
		local p = v2(input.Position)
		if (not openDD.hit(p)) and insideUI(p) then openDD.close() end
	end
	if input.KeyCode == Enum.KeyCode.RightShift and not gp then gui.Enabled = not gui.Enabled end
end)
conns[#conns + 1] = UIS.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseWheel then
		if openDD and openDD.over then openDD.wheel(input.Position.Z)
		elseif tabWheel then tabWheel(input.Position.Z) end
	end
end)

------------------------------------------------------------------ registry: mỗi control có key để lưu / nạp config
local reg = {}
local ignoreSet = {}
local loading = false
local function snapshot()
	local t = {}
	for k, r in pairs(reg) do if not ignoreSet[k] then t[k] = r.get() end end
	return t
end
-- so sánh trạng thái hiện tại với bản đã lưu (chuỗi hoá có sắp key nên ổn định)
local function ser(v)
	if type(v) ~= "table" then return tostring(v) end
	local keys = {}
	for k in pairs(v) do keys[#keys + 1] = tostring(k) end
	table.sort(keys)
	local out = {}
	for _, ks in ipairs(keys) do
		local val = v[ks]
		if val == nil then val = v[tonumber(ks)] end
		out[#out + 1] = ks .. "=" .. ser(val)
	end
	return "{" .. table.concat(out, ",") .. "}"
end
local dirtyCB, baseSig, setDirtyFn = nil, "", nil
local function changed() -- mọi thay đổi người dùng gọi vào đây (nạp config thì loading = true nên bỏ qua)
	if (not loading) and dirtyCB then dirtyCB() end
end
changedHook = changed
-- cỡ UI (độ to nhỏ đã chỉnh) cũng nằm trong config
reg["uiScale"] = {
	get = function() return math.floor(curScale * 1000 + 0.5) / 1000 end,
	set = function(v)
		v = tonumber(v)
		if not v then return end
		v = math.clamp(v, 0.3, maxScaleFor())
		local cx, cy = winX + BW * curScale / 2, winY + BH * curScale / 2 -- giữ tâm cửa sổ
		curScale = v
		winX, winY = cx - BW * v / 2, cy - BH * v / 2
		clampPos()
		if (not minimized) and not busy then applyWin() end
		if floatSync then floatSync() end
	end,
}
local function rebase() -- coi trạng thái hiện tại là "đã lưu"
	baseSig = ser(snapshot())
	if setDirtyFn then setDirtyFn(false) end
end
local function applyCfg(t)
	if type(t) ~= "table" then return end
	loading = true
	if t.uiScale ~= nil and reg.uiScale then pcall(reg.uiScale.set, t.uiScale) end -- cỡ UI trước (Mục nổi lấy cỡ này)
	for k, v in pairs(t) do
		local r = reg[k]
		if r and k ~= "uiScale" and not ignoreSet[k] then pcall(r.set, v) end
	end
	loading = false
end

------------------------------------------------------------------ thành phần: nút bấm / toggle / slider / dropdown
local function Button(parent, x, y, w, h, text, size, radius, cb)
	local f = glass(parent, x, y, w, h, radius)
	local sc = new("UIScale", { Scale = 1 }, f)
	local b = new("TextButton", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = text, TextSize = size, Font = FONTB, TextColor3 = TXT, AutoButtonColor = false }, f)
	local pressedScale = (h > 60) and 0.95 or 0.93
	-- tự xử lý input (không dùng Activated): chỉ kích hoạt khi gesture BẮT ĐẦU trên nút, thả gần chỗ bấm, đúng 1 lần
	b.InputBegan:Connect(function(input)
		if not isPress(input) then return end
		if not claim(input) then return end
		tw(sc, 0.12, { Scale = pressedScale })
		local d0, far = v2(input.Position), false
		track(input, function(pos)
			if (v2(pos) - d0).Magnitude > 14 then far = true; tw(sc, 0.3, { Scale = 1 }) end
		end, function()
			tw(sc, 0.3, { Scale = 1 })
			if (not far) and cb then cb() end
		end)
	end)
	return f, b
end

local function Toggle(row, on, cb, key)
	local W, H = 68, 32
	local t = glass(row, 332 - W, 4, W, H, 99)
	t.Active = true
	local glow = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = on and 0.7 or 1, BorderSizePixel = 0, ZIndex = 2 }, t)
	corner(glow, 99)
	local pill, st = makePill(t, 3)
	local P = Pill.new(pill, false, { base = 3, thick = 25, stroke = st })
	local function apply(snap)
		P:to(on and (W - 28) or 3, on and (W - 3) or 28, snap)
		tw(glow, 0.4, { BackgroundTransparency = on and 0.7 or 1 })
	end
	apply(true)
	t.InputBegan:Connect(function(input)
		if not isPress(input) then return end
		if not claim(input) then return end
		local d0, far = v2(input.Position), false
		track(input, function(pos)
			if (v2(pos) - d0).Magnitude > 14 then far = true end
		end, function(pos)
			if far then return end -- kéo đi xa = không phải chạm
			local ap, as = t.AbsolutePosition, t.AbsoluteSize
			if pos.X >= ap.X and pos.X <= ap.X + as.X and pos.Y >= ap.Y and pos.Y <= ap.Y + as.Y then
				on = not on
				apply(false)
				if cb then cb(on) end
				changed()
			end
		end)
	end)
	if key then
		reg[key] = {
			get = function() return on end,
			set = function(v)
				on = (v == true)
				apply(false)
				if cb then cb(on) end
			end,
		}
	end
end

local function Slider(row, min, max, step, v0, onCommit, key)
	local W, H, KW = 210, 40, 40
	local ctl = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(332 - W, 0), Size = UDim2.fromOffset(W, H), Active = true }, row)
	local line = glass(ctl, 0, 16, W, 8, 9)
	local fill = new("Frame", { Position = UDim2.fromOffset(0, 16), Size = UDim2.fromOffset(0, 8), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2 }, ctl)
	corner(fill, 9)
	new("UIGradient", { Transparency = seq2(0.85, 0.2) }, fill)
	local knob, st = makePill(ctl, 5)
	local val = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = FONTB, TextSize = 14, TextColor3 = TXT, TextStrokeTransparency = 0.6, TextStrokeColor3 = Color3.new(0, 0, 0), ZIndex = 6, Text = "" }, knob)
	local P = Pill.new(knob, false, {
		base = 0, thick = 40, pumpSize = 12, stroke = st,
		cb = function(p) fill.Size = UDim2.fromOffset(math.max(0, (p.a.x + p.b.x) / 2), 8) end,
	})
	local cur, dragging = nil, false
	local function snapV(fr)
		local r = math.clamp(math.floor(fr * (max - min) / step + 0.5) * step + min, min, max)
		return math.floor(r * 10000 + 0.5) / 10000
	end
	local function setVal(x)
		if x ~= cur then
			local d = (cur == nil) and 0 or ((x > cur) and 1 or -1)
			cur = x
			val.Text = tostring(x)
			if d ~= 0 and dragging then -- mỗi nấc: búng viên kính giãn theo chiều vuốt
				P.a.v = P.a.v + d * 320
				P.b.v = P.b.v + d * 900
			end
		end
	end
	local function put(fr, snap, m)
		local l = fr * (W - KW)
		P:to(l, l + KW, snap, m)
	end
	setVal(v0)
	put((v0 - min) / (max - min), true)
	local function mv(pos)
		local sc = ctl.AbsoluteSize.X / W
		local px = (pos.X - ctl.AbsolutePosition.X) / sc
		local fr = math.clamp((px - KW / 2) / (W - KW), 0, 1)
		setVal(snapV(fr))
		put(fr, false, 2.5) -- lò xo cứng: bám sát ngón tay nhưng vẫn giãn / co
	end
	ctl.InputBegan:Connect(function(input)
		if not isPress(input) then return end
		if not claim(input) then return end -- chỉ chạm TRỰC TIẾP vào slider mới điều khiển; gesture của thành phần khác không lọt vào
		dragging = true
		P.pumpT = 1; P:wake() -- giữ: phồng + sáng
		mv(input.Position)
		track(input, mv, function()
			dragging = false
			P.pumpT = 0
			put((cur - min) / (max - min), false, 1) -- thả: xẹp lại, lướt mềm về đúng nấc
			if onCommit then onCommit(cur) end
			changed()
		end)
	end)
	if key then
		reg[key] = {
			get = function() return cur end,
			set = function(v)
				v = tonumber(v)
				if not v then return end
				setVal(snapV((math.clamp(v, min, max) - min) / (max - min)))
				put((cur - min) / (max - min), false, 1)
				if onCommit then onCommit(cur) end
			end,
		}
	end
	return {
		setMax = function(m)
			max = math.max(m, min + step)
			if cur and cur > max then setVal(max) end
			put(((cur or min) - min) / (max - min), true)
		end,
	}
end

-- ô nhập chữ (Webhook URL...)
local function Input(row, v0, hint, key, onChange)
	local W = 210
	local holder = glass(row, 332 - W, 3, W, 34, 12)
	local tb = new("TextBox", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(W - 20, 34),
		Text = v0 or "", PlaceholderText = hint or "", PlaceholderColor3 = DIM, TextColor3 = TXT, Font = FONT, TextSize = 14,
		ClearTextOnFocus = false, ClipsDescendants = true, TextXAlignment = Enum.TextXAlignment.Left,
	}, holder)
	tb.FocusLost:Connect(function()
		if onChange then onChange(tb.Text) end
		changed()
	end)
	if key then
		reg[key] = {
			get = function() return tb.Text end,
			set = function(v)
				tb.Text = tostring(v or "")
				if onChange then onChange(tb.Text) end
			end,
		}
	end
	return { set = function(v) tb.Text = tostring(v or "") end }
end

--[[
	Dropdown(row, items, sel, onPick, opts)
	  opts.multi : nhiều lựa chọn (sel = mảng chỉ số; onPick(mảngChỉSố, items))
	  opts.up    : list bung lên trên (dùng cho hàng sát đáy trang)
	  opts.glow  : mục được setGlow(i) hiện chữ trắng phát sáng, các mục khác mờ hơn
	  opts.minW  : bề rộng tối thiểu
	  opts.key   : key lưu config
	Trả về dd với dd.setItems(items, sel), dd.get(), dd.set(v), dd.setGlow(i)
]]
local MAXVIS, ROWH = 4, 30
local function Dropdown(row, items, sel, onPick, opts)
	opts = opts or {}
	local multi, up, glowOn = opts.multi == true, opts.up == true, opts.glow == true
	local upPref = up
	items = table.clone(items)
	local n = #items
	local maxW = 0
	for _, s in ipairs(items) do
		maxW = math.max(maxW, TextService:GetTextSize(s, 14, FONT, Vector2.new(1000, 40)).X)
	end
	local hw = math.clamp(math.floor(maxW) + 48 + (multi and 26 or 0), opts.minW or 140, 212)
	local selIdx, chosen, glowIdx = 1, {}, nil
	if multi then
		for _, i in ipairs(sel or {}) do chosen[i] = true end
	else
		selIdx = sel or 1
	end
	local visH, contentH = 0, 0

	local root = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(332 - hw, 3), Size = UDim2.fromOffset(hw, 34) }, row)
	local header = glass(root, 0, 0, hw, 34, 12)
	header.Active = true
	local lab = label(header, "", 14, FONT, 12, 0, hw - 36, 34)
	lab.TextTruncate = Enum.TextTruncate.AtEnd
	local arrow = new("TextLabel", { BackgroundTransparency = 1, Text = up and "▲" or "▼", TextSize = 10, Font = FONT, TextColor3 = TXT, Position = UDim2.fromOffset(hw - 26, 0), Size = UDim2.fromOffset(16, 34) }, header)
	local list = new("Frame", {
		Size = UDim2.fromOffset(hw, 0), BackgroundColor3 = Color3.fromRGB(16, 18, 24),
		BackgroundTransparency = 0.05, BorderSizePixel = 0, ClipsDescendants = true, Visible = false, ZIndex = 10, Active = true,
	}, root)
	corner(list, 16)
	stroke(list, 1.5, 0.58)
	local holder = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(hw, 10), ZIndex = 10 }, list)
	local sbar = new("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 14, Visible = false }, list)
	corner(sbar, 99)
	local pillF, pst = makePill(holder, 11)
	local P = Pill.new(pillF, true, { base = 4, thick = hw - 8, stroke = pst })
	local itemLabels, boxes, made = {}, {}, {}
	local dd = { over = false }
	local scroll, scrollV, wt, touching = 0, 0, nil, false
	local edgeDir, edgeT0, edgeSp = 0, 0, 0

	local function maxScroll() return math.max(0, contentH - visH) end
	local function applyScroll()
		holder.Position = UDim2.fromOffset(0, -math.floor(scroll + 0.5))
		local ms = maxScroll()
		if ms > 0 then
			local trackH = visH - 12
			local th = math.max(18, trackH * visH / contentH)
			sbar.Size = UDim2.fromOffset(3, th)
			sbar.Position = UDim2.fromOffset(hw - 7, 6 + (trackH - th) * (scroll / ms))
			sbar.Visible = true
		else
			sbar.Visible = false
		end
	end

	local function headText()
		if multi then
			local t = {}
			for i = 1, n do if chosen[i] then t[#t + 1] = items[i] end end
			if #t == 0 then return "None" end
			return table.concat(t, ", ")
		end
		return items[selIdx] or "—"
	end
	local function styleHeader()
		lab.Text = headText()
		setGlow(lab, glowOn and (not multi) and glowIdx ~= nil and glowIdx == selIdx, TXT)
	end
	local function styleItems()
		for i, it in ipairs(itemLabels) do
			setGlow(it, glowOn and glowIdx == i, glowOn and DIM or TXT)
		end
	end
	local function chosenArray()
		local t = {}
		for i = 1, n do if chosen[i] then t[#t + 1] = i end end
		return t
	end
	local function updateBoxes()
		for i, f in pairs(boxes) do
			tw(f, 0.15, { BackgroundTransparency = chosen[i] and 0.05 or 1 })
		end
	end

	-- viên kính hover: đơn = luôn nằm ở mục đang chọn, multi = chỉ hiện khi đang rê qua mục
	local function hoverTo(j, snap)
		if multi then
			if j >= 1 then
				if not pillF.Visible then snap = true end
				pillF.Visible = true
				P:to(4 + ROWH * (j - 1), 4 + ROWH * j, snap)
			else
				pillF.Visible = false
			end
		else
			local k = (j >= 1) and j or selIdx
			if k < 1 then pillF.Visible = false return end
			pillF.Visible = true
			P:to(4 + ROWH * (k - 1), 4 + ROWH * k, snap)
		end
	end

	local function build()
		for _, o in ipairs(made) do o:Destroy() end
		made, itemLabels, boxes = {}, {}, {}
		n = #items
		visH = 8 + ROWH * math.min(math.max(n, 1), MAXVIS)
		contentH = 8 + ROWH * math.max(n, 1)
		holder.Size = UDim2.fromOffset(hw, contentH)
		for i, s in ipairs(items) do
			local it = new("TextLabel", {
				BackgroundTransparency = 1, Text = s, TextSize = 14, Font = FONT, TextColor3 = TXT, TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Position = UDim2.fromOffset(14, 4 + ROWH * (i - 1)), Size = UDim2.fromOffset(hw - 20 - (multi and 26 or 0), ROWH), ZIndex = 12,
			}, holder)
			itemLabels[i] = it
			made[#made + 1] = it
			if multi then
				local bx = new("Frame", {
					Position = UDim2.fromOffset(hw - 28, 4 + ROWH * (i - 1) + 8), Size = UDim2.fromOffset(14, 14),
					BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 12,
				}, holder)
				corner(bx, 4)
				stroke(bx, 1.2, 0.35)
				boxes[i] = new("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(8, 8),
					BackgroundColor3 = WHITE, BackgroundTransparency = chosen[i] and 0.05 or 1, BorderSizePixel = 0, ZIndex = 13,
				}, bx)
				corner(boxes[i], 2)
				made[#made + 1] = bx
			end
		end
		scroll = math.clamp(scroll, 0, maxScroll())
		applyScroll()
		styleItems()
		styleHeader()
		hoverTo(-1, true)
	end
	build()

	local function listTop() -- toạ độ y (trong root) của đỉnh list khi mở
		return up and -(visH + 6) or 40
	end
	local function idxAt(pos)
		local sc = root.AbsoluteSize.X / hw
		local px = (pos.X - root.AbsolutePosition.X) / sc
		local py = (pos.Y - (root.AbsolutePosition.Y + listTop() * sc)) / sc -- so với đỉnh list
		if px < -30 or px > hw + 30 or py < -1 or py > visH + 1 then return -1, py end
		local cy = py + scroll
		for i = 1, n do
			local a = 4 + ROWH * (i - 1)
			if cy >= a - 1 and cy < a + ROWH + 1 then return i, py end
		end
		return -1, py
	end
	function dd.hit(pos)
		local sc = root.AbsoluteSize.X / hw
		local x0, y0 = root.AbsolutePosition.X, root.AbsolutePosition.Y
		local top = up and (listTop() - 6) or -6
		local bot = up and 40 or (40 + visH + 6)
		return pos.X >= x0 - 6 * sc and pos.X <= x0 + (hw + 6) * sc and pos.Y >= y0 + top * sc and pos.Y <= y0 + bot * sc
	end
	list.MouseEnter:Connect(function() dd.over = true end)
	list.MouseLeave:Connect(function() dd.over = false end)

	function dd.close()
		if openDD ~= dd then return end
		openDD = nil
		edgeDir, dd.rehover, dd.over = 0, nil, false
		if up then
			tw(list, 0.22, { Size = UDim2.fromOffset(hw, 0), Position = UDim2.fromOffset(0, -6) })
		else
			tw(list, 0.22, { Size = UDim2.fromOffset(hw, 0) })
		end
		tw(arrow, 0.3, { Rotation = 0 })
		task.delay(0.25, function()
			if openDD ~= dd then list.Visible = false; row.ZIndex = 1; if opts.raise then opts.raise(false) end end
		end)
	end
	local function open()
		closeDD()
		openDD = dd
		row.ZIndex = 20
		if opts.raise then opts.raise(true) end
		if opts.view then -- nằm trong vùng cuộn: tự đổi hướng bung nếu hướng ưa thích bị cắt
			local v, sc = opts.view, root.AbsoluteSize.X / hw
			local ry = root.AbsolutePosition.Y
			local below = (v.AbsolutePosition.Y + v.AbsoluteSize.Y) - (ry + (40 + visH) * sc)
			local above = (ry - (visH + 6) * sc) - v.AbsolutePosition.Y
			up = upPref
			if up and above < 0 and below >= 0 then up = false
			elseif (not up) and below < 0 and above >= 0 then up = true end
			arrow.Text = up and "▲" or "▼"
		end
		list.Visible = true
		scroll, scrollV, wt = 0, 0, nil
		if (not multi) and maxScroll() > 0 then
			scroll = math.clamp(4 + ROWH * (selIdx - 2), 0, maxScroll())
		end
		applyScroll()
		local t = 0.34
		if up then
			list.Position = UDim2.fromOffset(0, -6)
			list.Size = UDim2.fromOffset(hw, 0)
			tw(list, t, { Size = UDim2.fromOffset(hw, visH), Position = UDim2.fromOffset(0, listTop()) })
		else
			list.Position = UDim2.fromOffset(0, 40)
			list.Size = UDim2.fromOffset(hw, 0)
			tw(list, t, { Size = UDim2.fromOffset(hw, visH) })
		end
		tw(arrow, 0.3, { Rotation = 180 })
		for i, it in ipairs(itemLabels) do
			it.TextTransparency = 1
			task.delay(math.min(i - 1, 5) * 0.035, function() tw(it, 0.2, { TextTransparency = 0 }) end)
		end
		hoverTo(-1, true)
	end

	-- chọn 1 mục: đơn = chọn xong đóng, multi = bật / tắt và giữ list mở
	local function choose(i)
		if multi then
			chosen[i] = (not chosen[i]) or nil
			updateBoxes()
			styleHeader()
			if onPick then onPick(chosenArray(), items) end
			changed()
		else
			selIdx = i
			styleHeader()
			hoverTo(i)
			if onPick then onPick(i, items[i]) end
			changed()
			task.delay(0.26, function() if openDD == dd then dd.close() end end)
		end
	end

	-- cuộn: lăn chuột / vuốt / sát mép khi đang giữ
	function dd.wheel(z)
		if maxScroll() <= 0 then return end
		wt = math.clamp((wt or scroll) - z * ROWH * 1.5, 0, maxScroll())
	end
	function dd.update(dt)
		local ms = maxScroll()
		if ms <= 0 then return end
		local old = scroll
		if wt then
			scroll = scroll + (wt - scroll) * math.min(1, dt * 14)
			if math.abs(wt - scroll) < 0.4 then scroll = wt; wt = nil end
		elseif edgeDir ~= 0 and os.clock() - edgeT0 > 0.3 then
			scroll = scroll + edgeDir * edgeSp * dt
		elseif (not touching) and math.abs(scrollV) > 8 then
			scroll = scroll + scrollV * dt
			scrollV = scrollV * math.max(0, 1 - 5 * dt)
		end
		if scroll < 0 then scroll = 0; scrollV = 0 elseif scroll > ms then scroll = ms; scrollV = 0 end
		if scroll ~= old then
			applyScroll()
			if dd.rehover then dd.rehover() end
		end
	end
	-- sát mép (hoặc kéo ra hẳn ngoài mép) thì cuộn tiếp tới khi hết; chạm đầu / cuối là tự dừng
	local function edgeCheck(py)
		if maxScroll() <= 0 then edgeDir = 0 return end
		local d, over = 0, 0
		if py < 18 then d, over = -1, 18 - py elseif py > visH - 18 then d, over = 1, py - (visH - 18) end
		-- phía có header: đang ở trên header thì không cuộn, kéo vượt hẳn qua header mới cuộn
		if d ~= 0 and d == (up and 1 or -1) then
			local past = (d == -1 and py < -50) or (d == 1 and py > visH + 50)
			if (py < 0 or py > visH) and not past then d = 0 end
		end
		if d ~= edgeDir then edgeDir = d; edgeT0 = os.clock() end
		edgeSp = math.min(900, 120 + over * 8)
	end
	local function localPos(pos)
		local sc = root.AbsoluteSize.X / hw
		return (pos.X - root.AbsolutePosition.X) / sc, (pos.Y - (root.AbsolutePosition.Y + listTop() * sc)) / sc
	end

	-- Multi: GIỮ 1 giây rồi kéo qua các mục -> bật / tắt từng mục theo đường kéo.
	-- Mục đầu tiên chạm sau khi "lên cò" quyết định chiều: đang tắt -> cả đường kéo BẬT, đang bật -> cả đường kéo TẮT.
	local HOLD = 1.0
	local function newPainter()
		local pt = { armed = false, val = nil, done = {} }
		function pt.arm()
			pt.armed = true
			tw(arrow, 0.12, { TextSize = 16 })
			task.delay(0.2, function() tw(arrow, 0.2, { TextSize = 10 }) end)
		end
		function pt.feed(i)
			if (not pt.armed) or i < 1 or pt.done[i] then return end
			pt.done[i] = true
			if pt.val == nil then pt.val = not chosen[i] end
			if (chosen[i] == true) ~= pt.val then
				chosen[i] = pt.val or nil
				updateBoxes()
				styleHeader()
				if onPick then onPick(chosenArray(), items) end
				changed()
			end
		end
		return pt
	end

	-- trong list: chạm = chọn, list dài = vuốt để cuộn (vuốt không chọn mục)
	list.InputBegan:Connect(function(input)
		if not isPress(input) then return end
		if ddLock and ddLock ~= dd then return end
		if not claim(input) then return end
		ddLock = dd
		local p0 = v2(input.Position)
		local scroll0 = scroll
		local hov = idxAt(input.Position)
		local scrolling, moved, down = false, false, true
		local lastY, lastT, vel = p0.Y, os.clock(), 0
		local lastPos = input.Position
		local pt = multi and newPainter() or nil
		scrollV, wt = 0, nil
		touching = true
		hoverTo(hov)
		if pt then
			task.delay(HOLD, function()
				if down and (not scrolling) and not moved then
					pt.arm()
					pt.feed(hov)
					dd.rehover = function()
						local j, py = idxAt(lastPos)
						if j ~= hov then hov = j; hoverTo(j) end
						pt.feed(j)
						edgeCheck(py)
					end
				end
			end)
		end
		track(input, function(pos)
			lastPos = pos
			local pv = v2(pos)
			local armed = pt and pt.armed
			if (not armed) and (pv - p0).Magnitude > 8 then moved = true end
			if armed then
				local j, py = idxAt(pos)
				if j ~= hov then hov = j; hoverTo(j) end
				pt.feed(j)
				edgeCheck(py)
				return
			end
			if (not scrolling) and maxScroll() > 0 and math.abs(pv.Y - p0.Y) > 8 then
				scrolling = true
				hov = -1
				hoverTo(-1)
			end
			if scrolling then
				local sc = root.AbsoluteSize.X / hw
				scroll = math.clamp(scroll0 - (pv.Y - p0.Y) / sc, 0, maxScroll())
				applyScroll()
				local now = os.clock()
				if now > lastT then
					vel = vel * 0.6 + ((lastY - pv.Y) / sc / (now - lastT)) * 0.4
					lastY, lastT = pv.Y, now
				end
			elseif moved and hov ~= -1 then
				hov = -1
				hoverTo(-1) -- đã kéo = huỷ chạm, viên kính trượt về
			end
		end, function(fpos)
			down = false
			ddLock = nil
			touching = false
			edgeDir, dd.rehover = 0, nil
			local px, py = localPos(fpos)
			local outX = px < -30 or px > hw + 30
			-- gesture bắt đầu trong dropdown: thả ở đâu (kể cả ngoài UI) dropdown vẫn MỞ; chỉ lần chạm MỚI ngoài dropdown mới đóng
			if pt and pt.armed then
				hoverTo(-1)
				return
			end
			if scrolling then
				scrollV = vel -- quán tính, không đóng
			else
				local j = idxAt(fpos)
				if (not moved) and j >= 1 then choose(j) else hoverTo(-1) end
			end
		end)
	end)

	-- header: chỉ chạm để mở / đóng
	header.InputBegan:Connect(function(input)
		if not isPress(input) then return end
		if ddLock and ddLock ~= dd then return end
		if not claim(input) then return end
		local p0, far = v2(input.Position), false
		track(input, function(pos)
			if (v2(pos) - p0).Magnitude > 10 then far = true end
		end, function()
			if far then return end
			if openDD == dd then dd.close() else open() end
		end)
	end)

	-- API
	function dd.get()
		if multi then return chosenArray() end
		return selIdx
	end
	function dd.set(v)
		if multi then
			chosen = {}
			for _, i in ipairs(type(v) == "table" and v or {}) do
				if type(i) == "number" and i >= 1 and i <= n then chosen[i] = true end
			end
			updateBoxes()
			styleHeader()
			if onPick then onPick(chosenArray(), items) end
		elseif type(v) == "number" and v >= 1 and v <= n then
			selIdx = v
			styleHeader()
			hoverTo(-1, true)
			if onPick then onPick(v, items[v]) end
		end
	end
	function dd.setItems(ni, ns)
		items = table.clone(ni)
		n = #items
		if multi then chosen = {} else selIdx = (n > 0) and math.clamp(ns or 1, 1, n) or 1 end
		build()
	end
	function dd.setGlow(i)
		glowIdx = i
		styleItems()
		styleHeader()
	end
	if opts.key then reg[opts.key] = { get = dd.get, set = dd.set } end
	return dd
end

------------------------------------------------------------------ các trang
local PAGE_W, PAGE_H = 732, 356
local order = { home = 0, mod = 1, tab = 1.5, set = 2 }
local pages = {}
local pagesHolder = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 76), Size = UDim2.fromOffset(PAGE_W, PAGE_H) }, content)
local function Page(id, visible)
	local p = new("CanvasGroup", {
		Name = id, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(PAGE_W, PAGE_H),
		GroupTransparency = visible and 0 or 1, Visible = visible,
	}, pagesHolder)
	pages[id] = p
	return p
end
local home, mod, tab, set = Page("home", true), Page("mod", false), Page("tab", false), Page("set", false)

local function Panel(parent, x, y, w, h, title)
	local p = glass(parent, x, y, w, h, 20)
	frost(p)
	label(p, title, 22, FONTB, 14, 12, w - 28, 28)
	return p
end
local function Row(panel, i, text)
	local r = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 54 + 52 * (i - 1)), Size = UDim2.fromOffset(332, 40) }, panel)
	label(r, text, 15, FONT, 0, 0, 112, 40)
	return r
end

-- HOME: thẻ hồ sơ gọn + 6 thẻ thống kê màu (tên người chơi không còn che thống kê)
local statLbl, statShort = {}, {}
do
	local function seq3(a, b, c)
		return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(0.6, b), NumberSequenceKeypoint.new(1, c) })
	end
	local hero = glass(home, 0, 0, PAGE_W, 122, 22)
	hero.ClipsDescendants = true
	local htint = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, ZIndex = 1 }, hero)
	corner(htint, 22)
	new("UIGradient", { Rotation = 15, Transparency = seq3(0.6, 0.92, 1) }, htint)
	new("TextLabel", {
		BackgroundTransparency = 1, Text = "DxZ", Font = FONTB, TextSize = 120, TextColor3 = Color3.fromRGB(255, 255, 255), TextTransparency = 0.88,
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 6), Size = UDim2.fromOffset(260, 130), Rotation = -6, ZIndex = 2,
	}, hero)

	local av = glass(hero, 20, 17, 88, 88, 99)
	av.ZIndex = 3
	local avs = av:FindFirstChildOfClass("UIStroke")
	if avs then
		avs.Thickness = 2.5
		avs.Transparency = 0
		new("UIGradient", { Rotation = 45, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(140, 146, 162)) }, avs)
	end
	local img = new("ImageLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, -10, 1, -10), Position = UDim2.fromOffset(5, 5), ZIndex = 4,
		Image = "rbxthumb://type=AvatarHeadShot&id=" .. lp.UserId .. "&w=150&h=150",
	}, av)
	corner(img, 99)

	local nm = new("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(124, 16), Size = UDim2.fromOffset(470, 46),
		Text = lp.DisplayName, Font = FONTB, TextColor3 = TXT, TextScaled = true, ZIndex = 5,
		TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.88,
	}, hero)
	new("UITextSizeConstraint", { MaxTextSize = 36, MinTextSize = 16 }, nm)
	local sub = label(hero, "@" .. lp.Name, 15, FONT, 124, 64, 470, 20)
	sub.TextColor3 = DIM
	sub.ZIndex = 5
	local tagF = new("Frame", { Position = UDim2.fromOffset(124, 90), Size = UDim2.fromOffset(150, 22), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 5 }, hero)
	corner(tagF, 99)
	new("UIStroke", { Thickness = 1, Transparency = 0.5, Color = Color3.fromRGB(255, 255, 255), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, tagF)
	new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "● DxZ HUB · AOTR", Font = FONT, TextSize = 12, TextColor3 = Color3.fromRGB(226, 229, 238), ZIndex = 6 }, tagF)

	-- { key lưu stat, chữ nhỏ, màu nhấn }
	local chips = {
		{ "Prestige", "PRESTIGE", Color3.fromRGB(255, 255, 255) },
		{ "Level", "LEVEL", Color3.fromRGB(226, 229, 238) },
		{ "Rank", "RANK", Color3.fromRGB(196, 201, 214) },
		{ "Gold", "GOLD", Color3.fromRGB(255, 255, 255) },
		{ "Gems", "GEMS", Color3.fromRGB(226, 229, 238) },
		{ "Missions Played", "MISSIONS", Color3.fromRGB(196, 201, 214) },
	}
	local cw = { 237, 237, 238 }
	for i, c in ipairs(chips) do
		local col, rowI = (i - 1) % 3, math.floor((i - 1) / 3)
		local x = 0
		for k = 1, col do x = x + cw[k] + 10 end
		local W = cw[col + 1]
		local chip = glass(home, x, 134 + rowI * 116, W, 106, 20)
		chip.ClipsDescendants = true
		local cst = chip:FindFirstChildOfClass("UIStroke")
		if cst then cst.Color = c[3]; cst.Transparency = 0.5 end
		local ct = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = c[3], BorderSizePixel = 0, ZIndex = 1 }, chip)
		corner(ct, 20)
		new("UIGradient", { Rotation = 35, Transparency = seq3(0.62, 0.93, 1) }, ct)
		new("TextLabel", {
			BackgroundTransparency = 1, Text = string.sub(c[2], 1, 1), Font = FONTB, TextSize = 110, TextColor3 = c[3], TextTransparency = 0.84,
			AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 4, 1, 28), Size = UDim2.fromOffset(110, 110), Rotation = -8, ZIndex = 2,
		}, chip)
		local bar = new("Frame", { Position = UDim2.fromOffset(16, 17), Size = UDim2.fromOffset(4, 16), BackgroundColor3 = c[3], BorderSizePixel = 0, ZIndex = 3 }, chip)
		corner(bar, 99)
		local cap = label(chip, c[2], 13, FONT, 28, 14, W - 44, 22)
		cap.TextColor3 = c[3]
		cap.ZIndex = 3
		local val = new("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 42), Size = UDim2.fromOffset(W - 32, 52),
			Text = "?", Font = FONTB, TextColor3 = TXT, TextScaled = true, ZIndex = 3, TextXAlignment = Enum.TextXAlignment.Left,
		}, chip)
		new("UITextSizeConstraint", { MaxTextSize = 34, MinTextSize = 14 }, val)
		statLbl[c[1]] = val
		statShort[c[1]] = c[2]
	end
end

-- MODULE
-- card = false: không vẽ thẻ ở trang Module (MISC nằm ở Setting/Config). tông trắng đen: mỗi module một độ sáng nhấn khác nhau (thẻ Module, tiêu đề mục, chip)
local MODS = {
	{ id = "farm", text = "FARM", sub = "Auto farm · multi hit · refill", col = Color3.fromRGB(255, 255, 255), key = "F" },
	{ id = "start", text = "AUTO START", sub = "Tự tạo / vào mission", col = Color3.fromRGB(226, 229, 238), key = "S" },
	{ id = "kaitun", text = "KAITUN", sub = "Chu trình tự động toàn bộ: farm, nâng gear, quay lại lobby", col = Color3.fromRGB(255, 255, 255), key = "K" },
	{ id = "pres", text = "AUTO PRESTIGE", sub = "Tự Prestige 0 → 5 ở Lobby", col = Color3.fromRGB(196, 201, 214), key = "P" },
	{ id = "raid", text = "RAID / SKILL", sub = "Auto skill · Colossal · Eren", col = Color3.fromRGB(226, 229, 238), key = "R" },
	{ id = "wave", text = "WAVE", sub = "HQ · NPC · nâng cấp wave", col = Color3.fromRGB(196, 201, 214), key = "W" },
	{ id = "roll", text = "ROLL FAMILY WEBHOOK", sub = "Roll family · Discord · Stats", col = Color3.fromRGB(255, 255, 255), key = "D" },
	{ id = "misc", text = "MISC", sub = "General · Display · Movement · Slot & Lobby", col = Color3.fromRGB(196, 200, 210), key = "M", card = false },
}
local modToggles = {} -- mod -> { toggleObj, ... } (lớp nối bên dưới đăng ký) => chip "● bật/tổng" trên thẻ
local modCards = {}
local tabTitle
local show -- khai báo trước
local openMod -- gán sau phần TAB
local backTo = "mod" -- nút "<" của trang tab quay về đâu (MISC mở từ Setting thì về Setting)

local function refreshCards()
	for _, c in ipairs(modCards) do
		local on, total = 0, 0
		for _, o in ipairs(modToggles[c.m.id] or {}) do
			total = total + 1
			if o.Value == true then on = on + 1 end
		end
		c.chipF.Visible = total > 0
		c.chip.Text = "● " .. on .. "/" .. total
		c.chip.TextColor3 = (on > 0) and c.m.col or DIM
	end
end

-- thẻ module: nền nhuộm màu nhấn, chữ cái mờ khổng lồ, vạch màu, tiêu đề + mô tả, chip số toggle đang bật
local function ModCard(parent, m, x, y, w, h)
	local wide = w > 300
	local f, b = Button(parent, x, y, w, h, "", 1, 22, function() openMod(m.id) end)
	f.ClipsDescendants = true
	do
		local st0 = f:FindFirstChildOfClass("UIStroke")
		if st0 then st0.Color = m.col; st0.Transparency = 0.42 end
	end
	b.ZIndex = 10 -- nút trong suốt nằm trên cùng để nhận bấm
	local tint = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = m.col, BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 1 }, f)
	corner(tint, 22)
	new("UIGradient", {
		Rotation = 35,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, wide and 0.6 or 0.76), NumberSequenceKeypoint.new(0.55, 0.9), NumberSequenceKeypoint.new(1, 1),
		}),
	}, tint)
	new("TextLabel", {
		BackgroundTransparency = 1, Text = m.key, Font = FONTB, TextSize = wide and 200 or 150, TextColor3 = m.col, TextTransparency = 0.82,
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 6, 1, 34),
		Size = UDim2.fromOffset(wide and 220 or 150, wide and 220 or 150), Rotation = -9, ZIndex = 2,
	}, f)
	local acc = new("Frame", { Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(wide and 64 or 40, 5), BackgroundColor3 = m.col, BorderSizePixel = 0, ZIndex = 3 }, f)
	corner(acc, 99)
	local chipF = new("Frame", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 11), Size = UDim2.fromOffset(62, 22),
		BackgroundColor3 = Color3.fromRGB(8, 9, 12), BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 3, Visible = false,
	}, f)
	corner(chipF, 99)
	local chip = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = FONT, TextSize = 12, TextColor3 = DIM, Text = "", ZIndex = 4 }, chipF)
	local tsz = wide and 28 or ((#m.text > 14) and 16 or 19)
	new("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(16, h - 100), Size = UDim2.fromOffset(w - 32, 50),
		Text = m.text, Font = FONTB, TextSize = tsz, TextColor3 = TXT, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Bottom, ZIndex = 3,
	}, f)
	new("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(16, h - 46), Size = UDim2.fromOffset(w - 32, 32),
		Text = m.sub, Font = FONT, TextSize = 12, TextColor3 = DIM, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 3,
	}, f)
	modCards[#modCards + 1] = { m = m, chip = chip, chipF = chipF }
	return f
end

local MOD_BY_ID = {}
for _, m in ipairs(MODS) do MOD_BY_ID[m.id] = m end
do
	-- bento: Kaitun to (2 cột) + 6 thẻ nhỏ
	local layout = {
		{ "kaitun", 0, 0, 360 }, { "farm", 372, 0, 174 }, { "start", 558, 0, 174 },
		{ "pres", 0, 184, 174 }, { "raid", 186, 184, 174 }, { "wave", 372, 184, 174 }, { "roll", 558, 184, 174 },
	}
	for _, L in ipairs(layout) do ModCard(mod, MOD_BY_ID[L[1]], L[2], L[3], L[4], 172) end
	task.spawn(function()
		while gui.Parent do
			task.wait(0.6)
			if (pages.mod and pages.mod.Visible) or (pages.set and pages.set.Visible) then pcall(refreshCards) end
		end
	end)
end

-- TAB (trang chức năng): Tab nhỏ = vùng cuộn, bên trong là các Mục (Section) xếp 2 cột
--   Mục: bấm tiêu đề = thu / mở | giữ tiêu đề 1s -> viền sáng chạy 1 vòng -> kéo ra ngoài (tự do, ngoài cả UI)
--   Mục đã kéo ra: tiêu đề đổi thành "Khôi phục" (bấm = về đúng chỗ cũ, kéo = dời) | trạng thái lưu trong config (key sec_<id>)
local VIEW_Y, VIEW_H = 46, 310
local SEC_W, SEC_GAP, HDR, ROW_STEP = 360, 12, 46, 52
local COL_X = { 0, 372 }
local HOLD_SEC, CHARGE_T = 1.0, 1.1
local sections, colSecsBy, curMod = {}, {}, nil
local floatLayer = new("Frame", { Name = "float", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 20 }, gui)
local floatZ = 20

local viewport = new("Frame", { Name = "tabView", BackgroundTransparency = 1, ClipsDescendants = true, Active = true, Position = UDim2.fromOffset(0, VIEW_Y), Size = UDim2.fromOffset(PAGE_W, VIEW_H) }, tab)
local contentF = new("Frame", { Name = "tabContent", BackgroundTransparency = 1, Size = UDim2.fromOffset(PAGE_W, VIEW_H) }, viewport)
local sbar = new("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.6, BorderSizePixel = 0, Visible = false, ZIndex = 30 }, viewport)
corner(sbar, 99)

local scrollY, scrollV, scrollWT, touching = 0, 0, nil, false
local contentH = VIEW_H
local layoutDirty, layoutSnap = true, true
local function maxScroll() return math.max(0, contentH - VIEW_H) end
local function applyScroll()
	scrollY = math.clamp(scrollY, 0, maxScroll())
	contentF.Position = UDim2.fromOffset(0, -math.floor(scrollY + 0.5))
	local ms = maxScroll()
	if ms > 0 then
		local th = math.max(24, VIEW_H * VIEW_H / contentH)
		sbar.Size = UDim2.fromOffset(3, th)
		sbar.Position = UDim2.fromOffset(PAGE_W - 5, (VIEW_H - th) * (scrollY / ms))
		sbar.Visible = true
	else
		sbar.Visible = false
	end
end

-- cuộn bằng ngón tay / chuột. opt.holdTime + opt.onHold(p0): giữ đủ thời gian (không nhúc nhích) thì "tiếp quản" thao tác
-- (onHold trả về { move = fn, finish = fn }); opt.onTap: chạm nhanh không di chuyển.
-- Trong lúc chờ giữ, vuốt thì thành cuộn, thả nhanh thì thành chạm -> không mất cuộn / click thường.
local function panGesture(input, opt)
	opt = opt or {}
	if not claim(input) then return end
	closeDD()
	local p0 = v2(input.Position)
	local scroll0 = scrollY
	local moved, scrolling, taken, down = false, false, nil, true
	local lastY, lastT, vel = p0.Y, os.clock(), 0
	scrollV, scrollWT = 0, nil
	touching = true
	if opt.holdTime and opt.onHold then
		task.delay(opt.holdTime, function()
			if down and (not moved) and not scrolling then taken = opt.onHold(p0) end
		end)
	end
	track(input, function(pos)
		if taken then
			if taken.move then taken.move(pos) end
			return
		end
		local pv = v2(pos)
		if (not moved) and (pv - p0).Magnitude > 8 then moved = true end
		if moved and (not scrolling) and maxScroll() > 0 then scrolling = true; scroll0 = scrollY; p0 = pv end
		if scrolling then
			local sc = shell.AbsoluteSize.X / BW
			scrollY = math.clamp(scroll0 - (pv.Y - p0.Y) / sc, 0, maxScroll())
			applyScroll()
			local now = os.clock()
			if now > lastT then
				vel = vel * 0.6 + ((lastY - pv.Y) / sc / (now - lastT)) * 0.4
				lastY, lastT = pv.Y, now
			end
		end
	end, function(fpos)
		down, touching = false, false
		if taken then
			if taken.finish then taken.finish(fpos) end
		elseif scrolling then
			scrollV = vel
		elseif not moved then
			if opt.onTap then opt.onTap(fpos) end
		end
	end)
end
viewport.InputBegan:Connect(function(input)
	if isPress(input) then panGesture(input) end
end)

local function setSize(s)
	local h = math.floor(s.h + 0.5)
	s.f.Size = UDim2.fromOffset(SEC_W, h)
	s.body.Size = UDim2.fromOffset(SEC_W, math.max(0, h - HDR))
end
local function fullH(s)
	local n = 0
	for _, r in ipairs(s.rows) do if not r.hidden then n = n + 1 end end
	if n == 0 then return HDR end
	return HDR + ROW_STEP * n + 8
end
local function layout()
	layoutDirty = false
	local ys = { 0, 0 }
	local colSecs = colSecsBy[curMod] or { {}, {} }
	for c = 1, 2 do
		for _, s in ipairs(colSecs[c]) do
			if not s.out then
				s.ty = ys[c]
				if s.py == nil or layoutSnap then s.py = s.ty end
				ys[c] = ys[c] + s.h + SEC_GAP
			end
		end
	end
	layoutSnap = false
	contentH = math.max(math.max(ys[1], ys[2]) - SEC_GAP + 10, VIEW_H)
	contentF.Size = UDim2.fromOffset(PAGE_W, contentH)
	applyScroll()
end

tabUpdate = function(dt)
	-- chiều cao Mục (animation thu / mở) -> xếp lại 2 cột
	local now = os.clock()
	for _, s in ipairs(sections) do
		local a = s.hAnim
		if a then
			local t = math.min(1, (now - a.t0) / a.dur)
			s.h = a.from + (a.to - a.from) * (1 - (1 - t) ^ 5)
			setSize(s)
			layoutDirty = true
			if t >= 1 then s.hAnim = nil end
		end
	end
	if layoutDirty then layout() end
	-- cuộn: lăn chuột mượt + quán tính sau khi vuốt
	local ms = maxScroll()
	if scrollWT then
		scrollY = scrollY + (scrollWT - scrollY) * math.min(1, dt * 14)
		if math.abs(scrollWT - scrollY) < 0.4 then scrollY = scrollWT; scrollWT = nil end
		applyScroll()
	elseif (not touching) and math.abs(scrollV) > 8 then
		scrollY = scrollY + scrollV * dt
		scrollV = scrollV * math.max(0, 1 - 5 * dt)
		if scrollY <= 0 or scrollY >= ms then scrollV = 0 end
		applyScroll()
	end
	-- Mục trượt mượt tới chỗ mới khi có Mục bị kéo ra / khôi phục / thu mở
	for _, s in ipairs(sections) do
		if (not s.out) and s.ty and s.f.Parent == contentF then
			local d = s.ty - s.py
			if math.abs(d) < 0.3 then s.py = s.ty else s.py = s.py + d * math.min(1, dt * 14) end
			local y = math.floor(s.py + 0.5)
			if y ~= s.lastY then
				s.lastY = y
				s.f.Position = UDim2.fromOffset(COL_X[s.col], y)
			end
		end
	end
end
tabWheel = function(z)
	if maxScroll() <= 0 or (not pages.tab.Visible) or pages.tab.GroupTransparency > 0.5 then return end
	local m, ap, as = UIS:GetMouseLocation(), viewport.AbsolutePosition, viewport.AbsoluteSize
	if m.X < ap.X or m.X > ap.X + as.X or m.Y < ap.Y or m.Y > ap.Y + as.Y then return end
	scrollWT = math.clamp((scrollWT or scrollY) - z * ROW_STEP * 1.5, 0, maxScroll())
end

local function Section(id, title, col, modId)
	local s = { id = id, title = title, col = col, mod = modId, open = true, out = false, rows = {}, h = HDR, x = 0, y = 0, z = 1 }
	local f = glass(contentF, COL_X[col], 0, SEC_W, HDR, 20)
	frost(f)
	f.Visible = (modId == curMod)
	f.Name = "Sec_" .. id
	s.f = f
	s.scale = new("UIScale", { Scale = 1 }, f)
	local header = new("Frame", { Name = "hdr", BackgroundTransparency = 1, Size = UDim2.fromOffset(SEC_W, HDR), Active = true }, f)
	local accCol = (MOD_BY_ID[modId] and MOD_BY_ID[modId].col) or WHITE
	do
		local st0 = f:FindFirstChildOfClass("UIStroke")
		if st0 then st0.Color = accCol; st0.Transparency = 0.5 end
		local ab = new("Frame", { Position = UDim2.fromOffset(13, 14), Size = UDim2.fromOffset(4, 18), BackgroundColor3 = accCol, BorderSizePixel = 0 }, header)
		corner(ab, 99)
	end
	local tl = label(header, title, 22, FONTB, 26, 9, SEC_W - 90, 28)
	local sub = label(header, title, 13, FONT, 14, 9, SEC_W - 28, 28, Enum.TextXAlignment.Right)
	sub.TextColor3 = DIM
	sub.Visible = false
	local arrow = new("TextLabel", { BackgroundTransparency = 1, Text = "▼", TextSize = 12, Font = FONT, TextColor3 = accCol, Position = UDim2.fromOffset(SEC_W - 36, 0), Size = UDim2.fromOffset(20, HDR), Rotation = 180 }, header)
	local body = new("Frame", { Name = "body", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, HDR), Size = UDim2.fromOffset(SEC_W, 0) }, f)
	s.body = body

	-- vành sáng "nạp" khi giữ tiêu đề: dải sáng xuất phát từ 2 bên rồi chạy vòng quanh viền
	local ring = new("Frame", { Name = "ring", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 9, Visible = false }, f)
	corner(ring, 20)
	local ringSt = new("UIStroke", { Thickness = 2, Transparency = 1, Color = WHITE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ring)

	function s.raise(on) f.ZIndex = on and (s.z + 10) or s.z end

	function s.row(text, mode)
		local i = #s.rows + 1
		local vis = 0
		for _, rr in ipairs(s.rows) do if not rr.hidden then vis = vis + 1 end end
		local y = 8 + ROW_STEP * vis
		local r = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(14, y), Size = UDim2.fromOffset(332, 40) }, body)
		local lb
		if mode == "full" then
			lb = label(r, text, 13, FONT, 0, 0, 332, 40)
			lb.TextColor3 = DIM
		elseif mode == "toggle" then
			lb = label(r, text, 14, FONT, 0, 0, 252, 40)
		else
			lb = label(r, text, 14, FONT, 0, 0, 112, 40)
		end
		lb.TextWrapped = true
		s.rows[i] = { f = r, y = y }
		if s.open then
			s.hAnim = nil
			s.h = fullH(s)
			setSize(s)
			body.Visible = true
		end
		layoutDirty = true
		return r, lb, i
	end
	function s.button(text, label2, cb) -- hàng có 1 nút bấm
		local r = s.row(text)
		Button(r, 332 - 130, 2, 130, 36, label2, 15, 12, cb)
		return r
	end
	function s.dropdown(text, items, sel, opts, onPick)
		opts = opts or {}
		opts.view, opts.raise = viewport, s.raise
		return Dropdown(s.row(text), items, sel, onPick, opts)
	end
	function s.setRowHidden(i, hidden)
		local rr = s.rows[i]
		if not rr or (rr.hidden == hidden) then return end
		rr.hidden = hidden
		rr.f.Visible = not hidden
		local n = 0
		for _, r in ipairs(s.rows) do
			if not r.hidden then
				r.y = 8 + ROW_STEP * n
				n = n + 1
				if s.open then r.f.Position = UDim2.fromOffset(14, r.y) end
			end
		end
		if s.open then s.hAnim = nil; s.h = fullH(s); setSize(s) end
		layoutDirty = true
	end

	-- thu / mở
	function s.setOpen(open, instant)
		s.open = open
		s.animId = (s.animId or 0) + 1
		local id2 = s.animId
		local target = open and fullH(s) or HDR
		if instant then
			s.hAnim, s.h = nil, target
			setSize(s)
			arrow.Rotation = open and 180 or 0
			body.Visible = open
			body.ClipsDescendants = false
			for _, r in ipairs(s.rows) do r.f.Position = UDim2.fromOffset(14, open and r.y or -ROW_STEP) end
			layoutDirty = true
			return
		end
		tw(arrow, 0.3, { Rotation = open and 180 or 0 })
		body.ClipsDescendants = true
		if open then
			if not body.Visible then
				for _, r in ipairs(s.rows) do r.f.Position = UDim2.fromOffset(14, -ROW_STEP) end -- bắt đầu từ chỗ tiêu đề
				body.Visible = true
			end
			for i, r in ipairs(s.rows) do
				task.delay((i - 1) * 0.05, function()
					if s.animId == id2 then tw(r.f, 0.36, { Position = UDim2.fromOffset(14, r.y) }) end
				end)
			end
			s.hAnim = { from = s.h, to = target, t0 = os.clock(), dur = 0.4 }
			task.delay(0.45 + 0.05 * #s.rows, function()
				if s.animId == id2 then body.ClipsDescendants = false end
			end)
		else
			for i, r in ipairs(s.rows) do
				task.delay((i - 1) * 0.04, function()
					if s.animId == id2 then tw(r.f, 0.3, { Position = UDim2.fromOffset(14, -ROW_STEP) }) end
				end)
			end
			s.hAnim = { from = s.h, to = target, t0 = os.clock(), dur = 0.36 }
			task.delay(0.45 + 0.04 * #s.rows, function()
				if s.animId == id2 and not s.open then body.Visible = false end
			end)
		end
	end

	-- kéo ra / khôi phục
	local function look(out)
		tl.Text = out and "Khôi phục" or s.title
		sub.Visible = out
		arrow.Visible = not out
		f.Active = out -- Mục nổi chặn input xuống UI phía sau
	end
	local function clampPlace(x, y)
		local v = vp()
		local w = SEC_W * s.scale.Scale
		x = math.clamp(x, 80 - w, v.X - 80)
		y = math.clamp(y, 0, v.Y - 40)
		s.x, s.y = x, y
		f.Position = UDim2.fromOffset(x, y)
	end
	-- toạ độ của Mục tính theo floatLayer (tránh lệch do inset thanh trên)
	local function localPosF() return f.AbsolutePosition - floatLayer.AbsolutePosition end
	function s.rescale()
		if s.out and math.abs(s.scale.Scale - curScale) > 0.001 then
			s.scale.Scale = curScale
			clampPlace(s.x, s.y)
		end
	end
	function s.detach(x, y)
		if s.endFx then s.endFx() end
		s.restoring = false
		s.out = true
		s.chargeId = (s.chargeId or 0) + 1
		f.Parent = floatLayer
		f.Visible = true
		s.scale.Scale = curScale
		floatZ = floatZ + 1
		s.z = floatZ
		f.ZIndex = s.z
		look(true)
		clampPlace(x, y)
		layoutDirty = true
	end
	-- Khôi phục: Mục thu lại thành khối bo tròn (giống UI thu về logo) rồi bay về chỗ cũ và nở ra.
	-- Nếu không thấy UI (đang thu vào logo) thì Mục thu thẳng vào logo.
	function s.restore(instant)
		if not s.out then return end
		closeDD()
		s.out = false
		s.restoring = true
		s.restoreId = (s.restoreId or 0) + 1
		local rid = s.restoreId
		layout() -- chừa lại chỗ cũ trong cột
		local function alive() return s.restoring and s.restoreId == rid and not s.out end
		local function land()
			s.restoring = false
			if s.endFx then s.endFx() end
			s.z = 1
			f.ZIndex = 1
			s.scale.Scale = 1
			f.Parent = contentF
			f.Visible = (s.mod == curMod)
			look(false)
			s.py, s.lastY = s.ty, nil
			f.Position = UDim2.fromOffset(COL_X[col], math.floor(s.ty + 0.5))
			layoutDirty = true
		end
		if instant or not gui.Enabled then
			land()
			return
		end
		look(false) -- tiêu đề trả về tên Mục
		f.Active = true -- trong lúc bay vẫn chặn input xuống dưới
		s.hAnim, s.h = nil, s.open and fullH(s) or HDR
		setSize(s)
		local hNow = s.h
		-- đổi tâm về giữa Mục để thu / phóng quanh tâm
		local c0 = localPosF() + f.AbsoluteSize / 2
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromOffset(c0.X, c0.Y)
		-- nội dung vào CanvasGroup để mờ dần, thêm nền tối cho giống cửa sổ
		local cr = f:FindFirstChildOfClass("UICorner")
		local st = f:FindFirstChildOfClass("UIStroke")
		local grp = new("CanvasGroup", { BackgroundTransparency = 1, Size = UDim2.fromOffset(SEC_W, hNow), ZIndex = 2 }, f)
		header.Parent, body.Parent = grp, grp
		local dark = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(16, 18, 24), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0 }, f)
		local dcr = corner(dark, 20)
		s.endFx = function()
			s.endFx = nil
			header.Parent, body.Parent = f, f
			grp:Destroy()
			dark:Destroy()
			f.AnchorPoint = Vector2.new(0, 0)
			f.BackgroundTransparency = 0
			f.Visible = true
			cr.CornerRadius = UDim.new(0, 20)
			st.Transparency = 0.58
			setSize(s)
		end
		local function shrink(t, scale)
			local round = UDim.new(0, 95) -- cùng tỉ lệ bo góc như cửa sổ khi thu về logo
			tw(f, t, { Size = UDim2.fromOffset(SEC_W, SEC_W) })
			tw(s.scale, t, { Scale = scale })
			tw(cr, t, { CornerRadius = round })
			tw(dcr, t, { CornerRadius = round })
			tw(dark, 0.12, { BackgroundTransparency = 0.08 })
			tw(grp, 0.18, { GroupTransparency = 1 })
		end
		local function vanish(t)
			tw(dark, t, { BackgroundTransparency = 1 })
			tw(f, t, { BackgroundTransparency = 1 })
			tw(st, t, { Transparency = 1 })
		end

		if minimized and not expanding then
			tw(f, 0.45, { Position = UDim2.fromOffset(lcx, lcy) })
			shrink(0.45, LOGO / SEC_W)
			task.delay(0.28, function() if alive() then vanish(0.18) end end)
			task.delay(0.36, function()
				if alive() and logo.Visible then -- logo "nhận" Mục: nảy nhẹ
					tw(logoScale, 0.1, { Scale = 1.15 })
					task.delay(0.1, function() tw(logoScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end)
				end
			end)
			task.delay(0.48, function()
				if not alive() then return end
				f.Visible = false
				land()
			end)
			return
		end
		local tabShown = (not minimized) and pages.tab.Visible and pages.tab.GroupTransparency < 0.5
		if not tabShown then
			-- đang ở trang khác (không thấy chỗ cũ): thu nhỏ rồi biến mất
			shrink(0.35, 0.05)
			task.delay(0.18, function() if alive() then vanish(0.17) end end)
			task.delay(0.37, function() if alive() then land() end end)
			return
		end

		-- cuộn cho thấy chỗ cũ (nếu đang nằm ngoài vùng nhìn)
		local fs = scrollWT or scrollY
		if s.ty < fs or s.ty + hNow > fs + VIEW_H then
			fs = math.clamp(s.ty - 8, 0, maxScroll())
			scrollWT = fs
		end
		local sf = shell.AbsoluteSize.X / BW
		local topLeft = viewport.AbsolutePosition - floatLayer.AbsolutePosition + Vector2.new(COL_X[col], s.ty - fs) * sf
		local ctr = topLeft + Vector2.new(SEC_W, hNow) * sf / 2
		tw(f, 0.45, { Position = UDim2.fromOffset(ctr.X, ctr.Y) })
		shrink(0.3, sf * 0.3)
		task.delay(0.28, function()
			if not alive() then return end
			-- tới nơi: nở ra đúng kích thước ban đầu
			tw(f, 0.4, { Size = UDim2.fromOffset(SEC_W, hNow) })
			tw(s.scale, 0.4, { Scale = sf })
			tw(cr, 0.4, { CornerRadius = UDim.new(0, 20) })
			tw(dcr, 0.4, { CornerRadius = UDim.new(0, 20) })
			tw(dark, 0.4, { BackgroundTransparency = 1 })
			tw(grp, 0.3, { GroupTransparency = 0 })
		end)
		task.delay(0.7, function() if alive() then land() end end)
	end

	-- giữ tiêu đề 1s -> 2 tia sáng xuất phát từ GIỮA 2 CẠNH BÊN, chạy theo chiều kim đồng hồ quanh viền Mục (mỗi tia 1/2 vòng,
	-- để lại vệt sáng phía sau) -> khép kín 1 vòng thì Mục mới "lên cò" cho kéo. Mỗi tia là chuỗi chấm bám đúng đường viền bo góc.
	local NS = 160
	local function buildDots()
		if s.dots then return end
		s.dots = {}
		for i = 1, NS do
			local d = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, BackgroundTransparency = 1,
				BorderSizePixel = 0, Size = UDim2.fromOffset(6, 6), ZIndex = 10, Visible = false,
			}, f)
			corner(d, 99)
			s.dots[i] = d
		end
	end
	-- điểm trên viền bo góc (r), xuất phát giữa cạnh trái, đi lên rồi theo chiều kim đồng hồ
	local function perimeterPoints(w, h, r, n)
		r = math.min(r, w / 2, h / 2)
		local pi, qa = math.pi, math.pi * r / 2
		local segs = {
			{ h / 2 - r, function(t) return 0, h / 2 - t end },
			{ qa, function(t) local a = pi + t / r; return r + r * math.cos(a), r + r * math.sin(a) end },
			{ w - 2 * r, function(t) return r + t, 0 end },
			{ qa, function(t) local a = 1.5 * pi + t / r; return w - r + r * math.cos(a), r + r * math.sin(a) end },
			{ h - 2 * r, function(t) return w, r + t end },
			{ qa, function(t) local a = t / r; return w - r + r * math.cos(a), h - r + r * math.sin(a) end },
			{ w - 2 * r, function(t) return w - r - t, h end },
			{ qa, function(t) local a = 0.5 * pi + t / r; return r + r * math.cos(a), h - r + r * math.sin(a) end },
			{ h / 2 - r, function(t) return 0, h - r - t end },
		}
		local P = 0
		for _, sg in ipairs(segs) do P = P + math.max(0, sg[1]) end
		local xs, ys = {}, {}
		for i = 1, n do
			local d, acc = (i - 0.5) / n * P, 0
			for k, sg in ipairs(segs) do
				local len = math.max(0, sg[1])
				if d <= acc + len or k == #segs then
					xs[i], ys[i] = sg[2](math.clamp(d - acc, 0, len))
					break
				end
				acc = acc + len
			end
		end
		return xs, ys, P
	end
	local function startCharge(p0)
		s.chargeId = (s.chargeId or 0) + 1
		local id2 = s.chargeId
		s.ringGen = (s.ringGen or 0) + 1
		local gen = s.ringGen
		buildDots()
		local xs, ys, P = perimeterPoints(SEC_W, math.floor(s.h + 0.5), 20, NS)
		for i, d in ipairs(s.dots) do
			d.Position = UDim2.fromOffset(xs[i], ys[i])
			d.BackgroundTransparency = 1
			d.Visible = true
		end
		ring.Visible = true
		ringSt.Transparency, ringSt.Thickness = 0.8, 2 -- đường viền mờ làm "đường ray"
		local armed, cancelled = false, false
		local last, grab, a0 = p0, nil, nil
		local t0, fadeT0, curP = os.clock(), nil, 0
		local conn
		local function paint(p, k)
			local tail = P * 0.17
			local headA, headB = p * P / 2, P / 2 + p * P / 2
			for i, d in ipairs(s.dots) do
				local pos = (i - 0.5) / NS * P
				local g = ((pos < P / 2) and headA or headB) - pos -- khoảng cách phía sau đầu tia
				if g < 0 then
					d.BackgroundTransparency = 1
				else
					local b = 0.4 + 0.6 * math.clamp(1 - g / tail, 0, 1) -- đầu sáng nhất, vệt nhạt dần nhưng vẫn rõ
					b = b * k
					d.BackgroundTransparency = 1 - b
					local sz = 4 + 6 * b
					d.Size = UDim2.fromOffset(sz, sz)
				end
			end
		end
		local function arm()
			armed = true
			a0, grab = localPosF(), last
			s.detach(a0.X, a0.Y)
			ringSt.Transparency, ringSt.Thickness = 0.05, 6
			tw(ringSt, 0.3, { Thickness = 3, Transparency = 0.25 })
			tw(s.scale, 0.12, { Scale = curScale * 1.02 })
			task.delay(0.12, function() if s.out then tw(s.scale, 0.15, { Scale = curScale }) end end)
		end
		conn = RunService.RenderStepped:Connect(function()
			if s.ringGen ~= gen then conn:Disconnect() return end
			local now = os.clock()
			if not fadeT0 then
				curP = math.min(1, (now - t0) / CHARGE_T)
				paint(curP, 1)
				if curP >= 1 then
					if (not cancelled) and s.chargeId == id2 and not s.out then
						paint(1, 1) -- vòng khép kín: sáng hết một nhịp rồi mới cho kéo
						arm()
					end
					fadeT0 = now
				end
			else
				local u = (now - fadeT0) / 0.45
				if u >= 1 then
					for _, d in ipairs(s.dots) do d.Visible = false end
					conn:Disconnect()
					return
				end
				paint(curP, 1 - u)
			end
		end)
		return {
			move = function(pos)
				last = v2(pos)
				if armed then
					local d = last - grab
					clampPlace(a0.X + d.X, a0.Y + d.Y)
				end
			end,
			finish = function()
				if armed then
					changed()
				else
					cancelled = true
					s.chargeId = id2 + 1 -- huỷ nạp
					fadeT0 = fadeT0 or os.clock()
				end
				tw(ringSt, 0.35, { Transparency = 1 })
				task.delay(0.4, function() if s.ringGen == gen then ring.Visible = false end end)
			end,
		}
	end
	-- Mục đang nổi: kéo tiêu đề = dời; chạm = Khôi phục
	local function floatGesture(input)
		if not claim(input) then return end
		local p0, a0 = v2(input.Position), localPosF()
		local moved = false
		floatZ = floatZ + 1
		s.z = floatZ
		f.ZIndex = s.z
		track(input, function(pos)
			local d = v2(pos) - p0
			if (not moved) and d.Magnitude > 10 then moved = true end
			if moved then clampPlace(a0.X + d.X, a0.Y + d.Y) end
		end, function()
			if moved then changed() else s.restore(false); changed() end
		end)
	end
	header.InputBegan:Connect(function(input)
		if not isPress(input) then return end
		if s.restoring then return end -- đang bay về chỗ cũ
		if s.out then
			closeDD()
			floatGesture(input)
		else
			panGesture(input, {
				holdTime = HOLD_SEC,
				onHold = startCharge,
				onTap = function() s.setOpen(not s.open, false); changed() end,
			})
		end
	end)

	reg["sec_" .. id] = {
		get = function()
			return { open = s.open, out = s.out, x = math.floor(s.x + 0.5), y = math.floor(s.y + 0.5) }
		end,
		set = function(v)
			if type(v) ~= "table" then return end
			if type(v.open) == "boolean" and v.open ~= s.open then s.setOpen(v.open, true) end
			if v.out == true then
				local x, y = tonumber(v.x) or 40, tonumber(v.y) or 80
				if s.out then clampPlace(x, y) else s.detach(x, y) end
			elseif v.out == false and s.out then
				s.restore(true)
			end
		end,
	}
	sections[#sections + 1] = s
	local cs = colSecsBy[modId]
	if not cs then cs = { {}, {} }; colSecsBy[modId] = cs end
	cs[col][#cs[col] + 1] = s -- thứ tự trong cột cố định -> khôi phục luôn về đúng chỗ cũ
	setSize(s)
	return s
end

floatSync = function()
	for _, sec in ipairs(sections) do sec.rescale() end
end

do
	local _, back = Button(tab, 0, 0, 48, 36, "<", 20, 14, function() show(backTo) end)
	tabTitle = label(tab, "", 22, FONTB, 60, 0, 600, 36)
	local em = label(tab, "Mục này đang trống - chờ config mới.", 16, FONT, 14, 70, 700, 30)
	em.Name = "empty"
	em.TextColor3 = DIM
	em.Visible = false
end

openMod = function(id)
	local title = id
	for _, m in ipairs(MODS) do if m.id == id then title = m.text end end
	curMod = id
	backTo = (id == "misc") and "set" or "mod"
	closeDD()
	for _, sec in ipairs(sections) do
		if not sec.out then sec.f.Visible = (sec.mod == id) end
	end
	scrollY, scrollV, scrollWT = 0, 0, nil
	layoutSnap = true
	tabTitle.Text = title
	local emp = tab:FindFirstChild("empty")
	if emp then emp.Visible = (colSecsBy[id] == nil) end
	layout()
	show("tab")
end

-- SETTING + CONFIG
local cfgRefresh = nil
local store = { auto = nil, names = {}, data = {}, extra = {} }
local CFG_FILE = "DxZHub_UI_configs.json"
local function saveStore() -- trả về true nếu ghi thành công (không có writefile thì chỉ lưu tạm trong bộ nhớ)
	genv.DxZ_UI_Store = store
	if not writefile then return true, true end
	local ok = pcall(function() writefile(CFG_FILE, HttpService:JSONEncode(store)) end)
	return ok, false
end
do
	local loaded
	local ok, raw = pcall(function()
		if isfile and readfile and isfile(CFG_FILE) then return readfile(CFG_FILE) end
	end)
	if ok and raw then
		local ok2, d = pcall(function() return HttpService:JSONDecode(raw) end)
		if ok2 and type(d) == "table" then loaded = d end
	end
	loaded = loaded or genv.DxZ_UI_Store
	if type(loaded) == "table" and type(loaded.names) == "table" and type(loaded.data) == "table" then
		for _, nm in ipairs(loaded.names) do
			if type(nm) == "string" and type(loaded.data[nm]) == "table" then
				store.names[#store.names + 1] = nm
				store.data[nm] = loaded.data[nm]
			end
		end
		if type(loaded.auto) == "string" and store.data[loaded.auto] then store.auto = loaded.auto end
		if type(loaded.extra) == "table" then store.extra = loaded.extra end
	end
end
local function nextName()
	local i = 1
	while store.data["config" .. i] do i = i + 1 end
	return "config" .. i
end

do
	local left = Panel(set, 0, 0, 360, 356, "SETTING")
	local right = Panel(set, 372, 0, 360, 356, "CONFIG")
	new("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 54), Size = UDim2.fromOffset(332, 70),
		Text = "Kéo thanh mờ ở dưới cửa sổ để di chuyển.\nKéo viền / góc cửa sổ để phóng to, thu nhỏ.\nBấm X để thu vào logo, bấm logo để mở lại.",
		Font = FONT, TextSize = 13, TextColor3 = DIM, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
	}, left)
	ModCard(left, MOD_BY_ID.misc, 14, 140, 332, 200) -- MISC nằm ở Setting/Config

	-- config
	local openImport -- gán ở dưới
	local cfgDD = Dropdown(Row(right, 1, "Config"), {}, 1, nil, { glow = true, minW = 200 })
	label(right, "Auto load", 14, FONT, 14, 214, 90, 24).TextColor3 = DIM
	local autoVal = label(right, "—", 15, FONT, 104, 214, 240, 24)

	local function refreshCfg(selName)
		local idx, glowI = 1, nil
		for i, nm in ipairs(store.names) do
			if nm == selName then idx = i end
			if nm == store.auto then glowI = i end
		end
		cfgDD.setItems(store.names, idx)
		cfgDD.setGlow(glowI)
		autoVal.Text = store.auto or "—"
		setGlow(autoVal, store.auto ~= nil, DIM)
	end
	cfgRefresh = refreshCfg
	local function curName() return store.names[cfgDD.get()] end
	local function newConfig()
		local nm = nextName()
		store.names[#store.names + 1] = nm
		store.data[nm] = snapshot()
		if saveStore() then rebase() end
		refreshCfg(nm)
		return nm
	end

	-- nút Save: bình thường / sáng nổi bật khi có thay đổi chưa lưu (chỉ tắt khi lưu THÀNH CÔNG)
	local saveF, saveB
	local dirtyOn, dirtyObjs = false, {}
	setDirtyFn = function(on)
		if on == dirtyOn then return end
		dirtyOn = on
		if on then
			local glow = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0.78, BorderSizePixel = 0, ZIndex = 0 }, saveF)
			corner(glow, 14)
			local st = new("UIStroke", { Thickness = 2.5, Color = WHITE, Transparency = 0.05, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, saveF)
			local info = TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			local t1 = TweenService:Create(glow, info, { BackgroundTransparency = 0.5 })
			local t2 = TweenService:Create(st, info, { Thickness = 4.5 })
			t1:Play(); t2:Play()
			dirtyObjs = { glow, st, t1, t2 }
			saveB.Text = "Save ●"
		else
			for _, o in ipairs(dirtyObjs) do
				if typeof(o) == "Instance" then o:Destroy() else o:Cancel() end
			end
			dirtyObjs = {}
			saveB.Text = "Save"
		end
	end
	dirtyCB = function() setDirtyFn(ser(snapshot()) ~= baseSig) end
	saveF, saveB = Button(right, 14, 108, 104, 38, "Save", 16, 14, function()
		local nm = curName()
		if not nm then return end
		local snap = snapshot()
		store.data[nm] = snap
		local ok, memOnly = saveStore()
		if ok then
			baseSig = ser(snap)
			setDirtyFn(false)
			notify((memOnly and "Saved (tạm): " or "Saved: ") .. nm)
		else
			setDirtyFn(true)
			notify("Lưu thất bại - chưa lưu")
		end
	end)
	Button(right, 128, 108, 104, 38, "Load", 16, 14, function()
		local nm = curName()
		if not nm then return end
		applyCfg(store.data[nm])
		rebase()
		notify("Loaded: " .. nm)
	end)
	Button(right, 242, 108, 104, 38, "Auto Load", 16, 14, function()
		local nm = curName()
		if not nm then return end
		if store.auto == nm then
			store.auto = nil
			notify("Auto load: off")
		else
			store.auto = nm
			notify("Auto load: " .. nm)
		end
		saveStore()
		refreshCfg(nm)
	end)
	Button(right, 14, 158, 218, 38, "+ New config", 16, 14, function()
		notify("Created: " .. newConfig())
	end)
	Button(right, 242, 158, 104, 38, "Delete", 16, 14, function()
		local nm = curName()
		if not nm then return end
		for i, v in ipairs(store.names) do
			if v == nm then table.remove(store.names, i) break end
		end
		store.data[nm] = nil
		if store.auto == nm then store.auto = nil end
		if #store.names == 0 then
			newConfig()
		else
			saveStore()
			refreshCfg(store.names[1])
		end
		notify("Deleted: " .. nm)
	end)

	-- Export: chép config đang chọn vào clipboard của máy
	Button(right, 14, 252, 160, 38, "Import", 16, 14, function() openImport() end)
	Button(right, 186, 252, 160, 38, "Export", 16, 14, function()
		local nm = curName()
		if not nm then return end
		local copy = setclipboard or toclipboard or set_clipboard or (Clipboard and Clipboard.set)
		if not copy then notify("Máy không hỗ trợ clipboard") return end
		local ok = pcall(function()
			copy(HttpService:JSONEncode({ name = nm, data = store.data[nm] }))
		end)
		notify(ok and ("Đã copy: " .. nm) or "Export thất bại")
	end)

	-- Import: bảng dán config + ô tên cạnh nút xác nhận (ẩn 2 bảng Setting / Config để không bấm xuyên)
	local box = Panel(set, 0, 0, 732, 356, "IMPORT CONFIG")
	box.Visible = false
	local function input(x, y, w, h, hint, multi)
		local holder = glass(box, x, y, w, h, 14)
		return new("TextBox", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(w - 24, h - 16),
			Text = "", PlaceholderText = hint, PlaceholderColor3 = DIM, TextColor3 = TXT, Font = FONT, TextSize = 14,
			ClearTextOnFocus = false, MultiLine = multi, TextWrapped = multi, ClipsDescendants = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = multi and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,
		}, holder)
	end
	local codeBox = input(14, 52, 704, 236, "Dán config vào đây...", true)
	local nameBox = input(14, 302, 454, 40, "Tên config", false)
	local function showImport(on)
		closeDD()
		if not on then codeBox:ReleaseFocus(); nameBox:ReleaseFocus() end
		left.Visible, right.Visible, box.Visible = not on, not on, on
	end
	openImport = function()
		codeBox.Text, nameBox.Text = "", ""
		showImport(true)
	end
	local function trim(str) return (str:gsub("^%s+", ""):gsub("%s+$", "")) end
	Button(box, 478, 302, 100, 40, "Huỷ", 16, 14, function() showImport(false) end)
	Button(box, 588, 302, 130, 40, "Xác nhận", 16, 14, function()
		local ok, t = pcall(function() return HttpService:JSONDecode(trim(codeBox.Text)) end)
		if not ok or type(t) ~= "table" then notify("Config không hợp lệ") return end
		local src = type(t.data) == "table" and t.data or t
		-- chỉ nhận key có thật và đúng kiểu dữ liệu
		local data, count = {}, 0
		for k, v in pairs(src) do
			local r = reg[k]
			if r and type(v) == type(r.get()) then data[k] = v; count = count + 1 end
		end
		if count == 0 then notify("Config không hợp lệ") return end
		local base = trim(nameBox.Text)
		if base == "" then base = (type(t.name) == "string" and t.name ~= "") and t.name or nextName() end
		local nm, i = base, 2
		while store.data[nm] do nm = base .. " (" .. i .. ")"; i = i + 1 end -- trùng tên thì không ghi đè
		store.names[#store.names + 1] = nm
		store.data[nm] = data
		local saved, memOnly = saveStore()
		applyCfg(data)
		rebase()
		refreshCfg(nm)
		showImport(false)
		notify(((saved and not memOnly) and "Đã import: " or "Đã import (tạm): ") .. nm)
	end)

	-- khởi tạo: chưa có config nào thì tự tạo config1
	if #store.names == 0 then
		newConfig()
	else
		refreshCfg(store.auto or store.names[1])
	end
end

------------------------------------------------------------------ thanh tab + viên kính (giữ -> vuốt -> thả)
local bar = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(732, 62), Active = true }, content)
local navDefs = {
	{ id = "home", text = "DxZ HUB", x = 0, w = 365, size = 24, col = Color3.fromRGB(255, 255, 255) },
	{ id = "mod", text = "Module", x = 375, w = 173, size = 19, col = Color3.fromRGB(226, 229, 238) },
	{ id = "set", text = "Setting\nconfig", x = 558, w = 174, size = 14, col = Color3.fromRGB(196, 201, 214) },
}
local navs = {}
for i, d in ipairs(navDefs) do
	local f = glass(bar, d.x, 0, d.w, 62, 18)
	frost(f) -- tab tối theo tông Eren (trước đây kính trắng nên bị sáng)
	f.ZIndex = 1
	d.lbl = new("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = d.text, TextSize = d.size, Font = FONTB, TextColor3 = TXT, ZIndex = 2,
	}, f)
	local nb = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -5), Size = UDim2.fromOffset(30, 3), BackgroundColor3 = d.col, BorderSizePixel = 0, ZIndex = 2 }, f)
	corner(nb, 99)
	navs[i] = d
end
local navPillF, navPillSt = makePill(bar, 4)
do local g = navPillF:FindFirstChildOfClass("UIGradient"); if g then g.Transparency = seq2(0.76, 0.93) end end -- viên chọn tab bớt chói
local navPill = Pill.new(navPillF, false, { base = -4, thick = 70, stroke = navPillSt })
local function navFor(id)
	if id == "tab" then id = backTo end
	return navs[math.floor(order[id]) + 1]
end
local function pillTo(d, snap) navPill:to(d.x, d.x + d.w, snap) end
local cur = "home"
pillTo(navFor(cur), true)
local function navLook(id, snap) -- tab đang chọn sáng rõ, các tab còn lại mờ
	local on = navFor(id)
	for _, d in ipairs(navs) do
		local c = (d == on) and WHITE or Color3.fromRGB(138, 141, 151)
		if snap then d.lbl.TextColor3 = c else tw(d.lbl, 0.3, { TextColor3 = c }) end
	end
end
navLook(cur, true)

local TI = TweenInfo.new(0.45, QUINT, Enum.EasingDirection.Out)
show = function(id)
	if id == cur then return end
	closeDD()
	local o, n = pages[cur], pages[id]
	local oldId = cur
	local d = order[id] > order[cur] and 1 or -1
	uiWind.v = uiWind.v + d * 9 -- sang phải: kính dạt phải, sang trái: dạt trái
	TweenService:Create(o, TI, { Position = UDim2.fromOffset(-d * 46, 0), GroupTransparency = 1 }):Play()
	task.delay(0.45, function() if cur ~= oldId then o.Visible = false end end)
	n.Position = UDim2.fromOffset(d * 46, 0)
	n.GroupTransparency = 1
	n.Visible = true
	TweenService:Create(n, TI, { Position = UDim2.fromOffset(0, 0), GroupTransparency = 0 }):Play()
	cur = id
	pillTo(navFor(id))
	navLook(id)
	if id == "mod" or id == "set" then pcall(refreshCards) end
end

local function navAt(pos)
	local sc = bar.AbsoluteSize.X / 732
	local ap, as = bar.AbsolutePosition, bar.AbsoluteSize
	if pos.X < ap.X - 20 * sc or pos.X > ap.X + as.X + 20 * sc or pos.Y < ap.Y - 24 * sc or pos.Y > ap.Y + as.Y + 24 * sc then
		return nil -- ra ngoài thanh = huỷ
	end
	local x = (pos.X - ap.X) / sc
	local best, bd = navs[1], math.huge
	for _, d in ipairs(navs) do
		local dist = (x >= d.x and x <= d.x + d.w) and 0 or math.min(math.abs(x - d.x), math.abs(x - (d.x + d.w)))
		if dist < bd then bd = dist; best = d end
	end
	return best
end
bar.InputBegan:Connect(function(input)
	if not isPress(input) then return end
	if not claim(input) then return end
	closeDD()
	local hov
	local startX = input.Position.X
	local function move(pos)
		uiWind.pull = math.clamp((pos.X - startX) / 160, -1, 1)
		local b = navAt(pos)
		if b ~= hov then hov = b; pillTo(b or navFor(cur)) end
	end
	move(input.Position)
	track(input, move, function()
		uiWind.pull = 0
		if hov then show(hov.id) else pillTo(navFor(cur)) end
	end)
end)

------------------------------------------------------------------ API cho bản Lite
uiWind.statLbl = statLbl
local API = { gui = gui, reg = reg, ignore = ignoreSet, Section = Section, Toggle = Toggle, Slider = Slider, Input = Input, notify = notify, destroy = destroy }
API.regModToggle = function(modId, o)
	if not modId then return end
	local l = modToggles[modId]
	if not l then l = {}; modToggles[modId] = l end
	l[#l + 1] = o
end
API.setStat = function(key, text)
	local l = statLbl[key]
	if not l then return end
	local v = tostring(text == nil and "?" or text)
	v = v:match(":%s*(.*)$") or v
	l.Text = v
end
API.isOpen = function() return gui.Enabled and not minimized end
API.introBusy = function() return not introDone end
API.startIntro = function() if uiWind.startIntro then uiWind.startIntro() end end
API.toggle = function()
	if not gui.Enabled then gui.Enabled = true return end
	if minimized then expand() else collapse() end
end
API.autoLoad = function()
	if store.auto and store.data[store.auto] then
		applyCfg(store.data[store.auto])
		notify("Auto loaded: " .. store.auto)
	end
	rebase()
end
API.applyData = function(t) -- nạp 1 bảng config (không qua file)
	applyCfg(t)
	rebase()
	return true
end
API.saveNamed = function(name)
	local snap = snapshot()
	store.extra[name] = snap
	local ok = saveStore()
	return ok
end
API.loadNamed = function(name)
	local d = store.extra[name] or store.data[name]
	if type(d) ~= "table" then return false, "chưa có config " .. tostring(name) end
	applyCfg(d)
	rebase()
	return true
end
rebase()
return API

	end)()
	-- ===== lớp nối: API kiểu Obsidian (Library / Window / Tab / Groupbox / Options / Toggles) -> UI DxZ mới =====
	local UI = DxUI
	Library = { Options = {}, Toggles = {}, Unloaded = false, ScreenGui = UI.gui, GUI = UI.gui, _unl = {} }
	setmetatable(Library, { __index = function(_, k) if k == "Toggled" then return UI.isOpen() end if k == "IntroBusy" then return UI.introBusy() end if k == "StartIntro" then return UI.startIntro end end })
	local Options, Toggles = Library.Options, Library.Toggles

	function Library:Notify(o)
		local t = type(o) == "table" and o or { Description = tostring(o) }
		local txt = tostring(t.Title or "")
		if t.Description ~= nil then txt = (txt ~= "" and (txt .. ": ") or "") .. tostring(t.Description) end
		pcall(UI.notify, txt, tonumber(t.Time))
	end
	function Library:OnUnload(f) self._unl[#self._unl + 1] = f end
	function Library:Unload()
		if self.Unloaded then return end
		self.Unloaded = true
		for _, f in ipairs(self._unl) do pcall(f) end
		pcall(UI.destroy)
	end
	function Library:Toggle() pcall(UI.toggle) end

	local function fire(o)
		for _, f in ipairs(o._cbs) do pcall(f, o.Value) end
	end
	local function newObj(kind, idx, info)
		local o = { Type = kind, Idx = idx, Text = info and info.Text, Visible = true, _cbs = {} }
		if info and type(info.Callback) == "function" then o._cbs[1] = info.Callback end
		function o:OnChanged(f) self._cbs[#self._cbs + 1] = f return self end
		function o:SetVisible(v)
			self.Visible = v and true or false
			if self._sec and self._rowI then self._sec.setRowHidden(self._rowI, not self.Visible) end
		end
		function o:SetDisabled() end
		function o:SetText(t)
			self.Text = tostring(t)
			if self._lb then self._lb.Text = self.Text end
		end
		function o:SetValues() end
		function o:SetMax() end
		function o:GetState() return false end
		o._commit = function(v)
			if o._mute then o.Value = v return end
			if type(v) ~= "table" and o.Value == v then return end
			o.Value = v
			fire(o)
		end
		return o
	end

	local function toggleCtl(g, idx, info)
		local o = newObj("Toggle", idx, info)
		if UI.regModToggle and g._tab then UI.regModToggle(g._tab._mod, o) end
		o.Value = (info.Default == true)
		o.Text = info.Text
		function o:SetValue(v)
			v = (v == true)
			if self._view then self._view.set(v) else self._commit(v) end
		end
		if g._sec then
			local row, _, i = g._sec.row(tostring(info.Text or idx), "toggle")
			UI.Toggle(row, o.Value, function(on) o._commit(on) end, idx)
			o._sec, o._rowI = g._sec, i
			o._view = { set = function(v) UI.reg[idx].set(v) end }
		end
		Toggles[idx] = o
		return o
	end

	local function sliderCtl(g, idx, info)
		local o = newObj("Slider", idx, info)
		local min, max = info.Min or 0, info.Max or 100
		local rnd = info.Rounding or 0
		local step = (rnd > 0) and (10 ^ -rnd) or 1
		o.Min, o.Max = min, max
		o.Value = math.clamp(info.Default or min, min, max)
		function o:SetValue(v)
			v = tonumber(v)
			if not v then return end
			v = math.clamp(v, self.Min, self.Max)
			if self._view then self._view.set(v) else self._commit(v) end
		end
		function o:SetMax(m)
			m = tonumber(m)
			if not m then return end
			self.Max = m
			if self._api then self._api.setMax(m) end
			if self.Value > m then self.Value = m fire(self) end
		end
		if g._sec then
			local row, _, i = g._sec.row(tostring(info.Text or idx))
			o._api = UI.Slider(row, min, math.max(max, min + step), step, o.Value, function(v) o._commit(v) end, idx)
			o._sec, o._rowI = g._sec, i
			o._view = { set = function(v) UI.reg[idx].set(v) end }
		end
		Options[idx] = o
		return o
	end

	local function dropdownCtl(g, idx, info)
		local o = newObj("Dropdown", idx, info)
		local multi = (info.Multi == true)
		local values = {}
		for i, v in ipairs(info.Values or {}) do values[i] = tostring(v) end
		o.Values = values
		local function toMap(v)
			local m = {}
			if type(v) == "table" then
				for k, x in pairs(v) do
					if type(k) == "number" then
						if type(x) == "string" then m[x] = true
						elseif type(x) == "number" and values[x] then m[values[x]] = true end
					elseif x then m[tostring(k)] = true end
				end
			end
			return m
		end
		local function toIdx(map)
			local a = {}
			for i, nm in ipairs(values) do if map[nm] then a[#a + 1] = i end end
			return a
		end
		local function idxOf(v)
			if type(v) == "number" then return values[v] and v or nil end
			for i, nm in ipairs(values) do if nm == v then return i end end
			return nil
		end
		if multi then o.Value = toMap(info.Default) else o.Value = values[idxOf(info.Default) or 1] end
		local viewItems = (#values > 0) and values or { "—" }
		function o:SetValue(v)
			if multi then
				local m = toMap(v)
				if self._view then self._view.set(toIdx(m)) else self._commit(m) end
			else
				local i = idxOf(v)
				if not i then return end
				if self._view then self._view.set(i) else self._commit(values[i]) end
			end
		end
		function o:SetValues(nv)
			local old = self.Value
			values = {}
			for i, v in ipairs(nv or {}) do values[i] = tostring(v) end
			self.Values = values
			self._mute = true
			if multi then
				local m = {}
				for k in pairs(old or {}) do if idxOf(k) then m[k] = true end end
				self.Value = m
				if self._dd then
					self._dd.setItems((#values > 0) and values or { "—" }, {})
					self._dd.set(toIdx(m))
				end
			else
				local i = idxOf(old) or 1
				self.Value = values[i]
				if self._dd then self._dd.setItems((#values > 0) and values or { "—" }, i) end
			end
			self._mute = false
		end
		if g._sec then
			local sel = multi and toIdx(o.Value) or (idxOf(o.Value) or 1)
			local dd = g._sec.dropdown(tostring(info.Text or idx), viewItems, sel, { multi = multi, key = idx }, function(a)
				if #values == 0 then return end
				if multi then o._commit(toMap(a)) else o._commit(values[a]) end
			end)
			o._dd = dd
			o._view = { set = function(v) UI.reg[idx].set(v) end }
			-- row vừa tạo là hàng cuối của section
			o._sec, o._rowI = g._sec, #g._sec.rows
		end
		Options[idx] = o
		return o
	end

	local function inputCtl(g, idx, info)
		local o = newObj("Input", idx, info)
		o.Value = tostring(info.Default or "")
		function o:SetValue(v)
			v = tostring(v or "")
			if self._view then self._view.set(v) else self._commit(v) end
		end
		if g._sec then
			local row, _, i = g._sec.row(tostring(info.Text or idx))
			local api = UI.Input(row, o.Value, info.Placeholder, idx, function(t) o._commit(t) end)
			o._sec, o._rowI = g._sec, i
			o._view = { set = function(v) api.set(v) o._commit(v) end }
		end
		Options[idx] = o
		return o
	end

	local function keyCtl(idx, info)
		local o = newObj("KeyPicker", idx, info)
		o.Value = tostring(info.Default or "None")
		function o:SetValue(v) self._commit(tostring(v)) end
		Options[idx] = o
		return o
	end

	local function labelCtl(g, a)
		local text = type(a) == "table" and a.Text or tostring(a)
		local o = newObj("Label", nil, { Text = text })
		o.Text = text
		if g._sec then
			local row, lb, i = g._sec.row(text, "full")
			o._lb, o._sec, o._rowI = lb, g._sec, i
		end
		function o:AddKeyPicker(idx, info) return keyCtl(idx, info or {}) end
		return o
	end

	local function buttonCtl(g, a, b)
		local info = type(a) == "table" and a or { Text = a, Func = b }
		local o = newObj("Button", nil, info)
		local fn = info.Func or info.Callback
		if g._sec then
			g._sec.button(tostring(info.Text or "Run"), "Run", function()
				if type(fn) == "function" then
					local ok, e = pcall(fn)
					if not ok then warn("[DxZHub] Button lỗi: " .. tostring(e)) end
				end
			end)
			o._sec, o._rowI = g._sec, #g._sec.rows
		end
		return o
	end

	local MODMAP = { house = "farm", play = "start", star = "kaitun", shield = "raid", waves = "wave", activity = "roll", shuffle = "roll", settings = "misc", crown = "pres" }
	local secCount = {}

	function Library:CreateWindow(_)
		local W = {}
		local function Group(tab, title, col)
			local g = { _tab = tab }
			if not tab._hidden then
				secCount[tab._mod] = (secCount[tab._mod] or 0) + 1
				g._sec = UI.Section(tab._mod .. "_" .. secCount[tab._mod], tostring(title), col, tab._mod)
			end
			function g:AddToggle(idx, info) return toggleCtl(self, idx, info or {}) end
			function g:AddSlider(idx, info) return sliderCtl(self, idx, info or {}) end
			function g:AddDropdown(idx, info) return dropdownCtl(self, idx, info or {}) end
			function g:AddInput(idx, info) return inputCtl(self, idx, info or {}) end
			function g:AddLabel(a) return labelCtl(self, a) end
			function g:AddButton(a, b) return buttonCtl(self, a, b) end
			function g:AddDivider() end
			function g:AddKeyPicker(idx, info) return keyCtl(idx, info or {}) end
			function g:SetVisible() end
			return g
		end
		function W:AddTab(name, icon)
			local tab = { _mod = MODMAP[icon] or "misc" }
			tab._hidden = false -- Kaitun đã hiện lại (trước đây ẩn, chờ config mới)
			function tab:AddLeftGroupbox(title) return Group(tab, title, 1) end
			function tab:AddRightGroupbox(title) return Group(tab, title, 2) end
			return tab
		end
		-- chỉ số hiện ở màn Start (Level / Prestige / Gold / Gems / Missions Played / Rank)
		function W:HomeStat(key, text)
			local o = newObj("Label", nil, { Text = text })
			o.Text = text or ""
			function o:SetText(t)
				self.Text = tostring(t)
				UI.setStat(key, self.Text)
			end
			return o
		end
		function W:HiddenLabel(text)
			local o = newObj("Label", nil, { Text = text })
			o.Text = text or ""
			return o
		end
		return W
	end

	ThemeManager = { SetLibrary = function() end, SetFolder = function() end, ApplyToTab = function() end, ApplyTheme = function() end }
	SaveManager = { Folder = "DxZHub" }
	function SaveManager:SetLibrary() end
	function SaveManager:IgnoreThemeSettings() end
	function SaveManager:SetIgnoreIndexes(list)
		for _, k in ipairs(list or {}) do UI.ignore[k] = true end
	end
	function SaveManager:SetFolder(f) self.Folder = f end
	function SaveManager:BuildConfigSection() end
	function SaveManager:Save(name) return UI.saveNamed(name) end
	function SaveManager:Load(name) return UI.loadNamed(name) end
	function SaveManager:ApplyData(t) return UI.applyData(t) end
	function SaveManager:LoadAutoloadConfig() UI.autoLoad() end

	print("[DxZHub] UI mới (DxZ UI) đã dựng xong")
end
local Options = Library.Options
local Toggles = Library.Toggles
Mode.Toggles = Toggles
Mode.Options = Options
function Mode.tog(n, d) local t = Toggles[n]; if t then return t.Value end; return d end
function Mode.opt(n, d) local o = Options[n]; if o and o.Value ~= nil then return o.Value end; return d end
-- chỉ cho 1 bản chạy: bản chạy sau tắt bản trước (tránh 2 bản cùng chạy -> bản Blade vẫn click khi đã chọn Thunder)
pcall(function()
	local g = getgenv and getgenv() or _G
	g.DxZHubStop = function()
		Mode.dead = true
		pcall(function() Mode.holdM1(false) end)
		pcall(function() Mode.setSpace(false) end)
		pcall(function() Library:Unload() end)
	end
end)
local function tog(name) return Toggles[name] and Toggles[name].Value end
local sendWebhook, dumpRewards, scanReport, TitanLabel, SessionLabel, GearLabel   -- gán ở phần dưới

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

print("[DxZHub] Đã tạo cửa sổ UI")

------------------------------------------------------------------ [UI v4] ngôn ngữ + helper dùng chung
do
	local LANG_FILE = "DxZHub/lang.txt"
    local LANG_VERSION_FILE = "DxZHub/lang_v2.txt"
	local code = "en"
    local hasV2Language = false
	pcall(function()
        hasV2Language = isfile and readfile and isfile(LANG_VERSION_FILE)
        if hasV2Language and isfile(LANG_FILE) then
            local saved = tostring(readfile(LANG_FILE)):match("%a+")
            if saved == "vi" or saved == "en" or saved == "ja" or saved == "th" or saved == "fil" then code = saved end
        elseif writefile then
            if makefolder and isfolder and not isfolder("DxZHub") then makefolder("DxZHub") end
            writefile(LANG_FILE, "en")
            writefile(LANG_VERSION_FILE, "2")
        end
	end)
	Mode.langCode = code
	Mode.langNames = { vi = "Tiếng Việt", en = "English", ja = "日本語", th = "ไทย", fil = "Filipino (Philippines)" }
	local DICT = {
		vi = {
			["Auto Farm"] = "Tự động farm", ["Auto Retry"] = "Tự thử lại",
			["Auto Start"] = "Tự vào trận", ["Auto Modifier"] = "Tự chọn Modifier",
			["Tất cả Modifier"] = "Tất cả Modifier", ["Auto Raid"] = "Tự chạy Raid",
			["Colossal Raid Preset"] = "Cấu hình Colossal Raid", ["Titan ESP"] = "ESP Titan",
			["Distance Tags"] = "Hiện khoảng cách", ["Fix Lag"] = "Giảm lag",
			["Chạy nhanh"] = "Chạy nhanh", ["Nhảy cao"] = "Nhảy cao", ["Anti AFK"] = "Chống AFK",
			["Auto Slot"] = "Tự chọn Slot", ["Auto Lobby"] = "Tự về Lobby", ["Auto Roll"] = "Tự quay", ["Auto Save / Load"] = "Tự lưu / tải",
			["Auto Reload"] = "Tự thay kiếm", ["Auto Refill"] = "Tự nạp tại trạm",
            ["Auto Skip / Finish"] = "Tự bỏ qua / kết thúc", ["Auto Retry"] = "Tự thử lại",
            ["Auto Start"] = "Tự tạo và bắt đầu trận", ["Auto Modifier"] = "Tự chọn Modifier",
            ["Auto Raid"] = "Tự tạo Raid", ["Colossal Raid Preset"] = "Cấu hình Raid Colossal",
            ["Auto Chest"] = "Tự mở rương", ["Auto Execute"] = "Tự chạy lại sau teleport",
            ["Auto Farm"] = "Tự động farm", ["Auto Roll tộc"] = "Tự quay tộc",
            ["Auto Roll"] = "Tự quay tộc", ["Auto Save / Load"] = "Tự lưu / tải",
            ["Speed"] = "Chạy nhanh", ["Jump"] = "Nhảy cao", ["Auto Prestige"] = "Tự Prestige",
            ["Auto nâng gear"] = "Tự nâng gear", ["Auto Slot"] = "Tự chọn Slot",
            ["Auto Lobby"] = "Tự về Lobby", ["Auto Thunder"] = "Tự làm nhiệm vụ Thunder Spear", ["Kaitun"] = "Kaitun tự động",
			["Auto Hide UI"] = "Tự ẩn giao diện", ["Auto Execute"] = "Tự chạy lại sau teleport",
			["Auto Skip / Finish"] = "Tự bỏ qua / kết thúc", ["Thoát lobby sau khi chơi đủ trận"] = "Thoát lobby sau số trận đặt trước",
			["Đánh đủ thời gian mới kết thúc"] = "Đánh đủ thời gian mới kết thúc", ["Chống kẹt"] = "Chống kẹt",
			["Skill slot "] = "Kỹ năng ô ", ["Dừng ở Mythical"] = "Dừng khi có Mythical",
			["Roll dù đã có"] = "Vẫn quay dù đã sở hữu", ["Webhook Roll"] = "Webhook khi quay",
			["Auto Quests Thunder Spear"] = "Tự làm nhiệm vụ Thunder Spear",
			["Auto Skill"] = "Tự dùng kỹ năng", ["Auto Defend Eren"] = "Tự bảo vệ Eren",
			["Auto Colossal"] = "Tự xử lý Colossal", ["Auto mở rương"] = "Tự mở rương",
			["Auto nâng gear"] = "Tự nâng gear", ["Gửi webhook mỗi màn"] = "Gửi webhook mỗi màn",
			["Ẩn tên"] = "Ẩn tên", ["Ping khi ra đồ"] = "Ping khi nhận đồ",
			["Tự ẩn UI khi chạy xong"] = "Tự ẩn UI khi chạy xong",
		},
		en = {
			["Raid / Skill"] = "Raid / Skill",
			["Thống kê / Webhook"] = "Stats / Webhook",
			["Setting / Config"] = "Settings / Config",
			["Vũ khí"] = "Weapon",
			["Kiểu farm"] = "Farm style",
			["Cao hơn đầu titan (stud)"] = "Height above titan head (studs)",
			["Tốc độ bay"] = "Fly speed",
			["Auto Refill"] = "Auto Refill",
			["Auto Reload"] = "Auto Reload",
			["Auto Retry"] = "Auto Retry",
			["Auto Skip / Finish"] = "Auto Skip / Finish",
			["Thoát lobby sau khi chơi đủ trận"] = "Back to lobby after N matches",
			["Số trận"] = "Matches",
			["Đánh đủ thời gian mới kết thúc"] = "Fight a minimum time before finishing",
			["Thời gian tối thiểu (giây)"] = "Minimum time (s)",
			["Chống kẹt"] = "Anti-stuck",
			["Chống kẹt sau (giây)"] = "Anti-stuck after (s)",
			["Tiện ích"] = "Utilities",
			["Join Discord"] = "Join Discord",
			["Check Shadow Ban"] = "Check Shadow Ban",
			["Return Lobby"] = "Return Lobby",
			["Auto nâng gear"] = "Auto upgrade gear",
			["Auto Execute"] = "Auto Execute",
			["Auto Quests Thunder Spear"] = "Auto Quests Thunder Spear",
			["Đã copy link Discord"] = "Discord link copied",
			["Bị shadow ban ✅"] = "Shadow banned ✅",
			["Không shadow ban ❌"] = "Not shadow banned ❌",
			["Auto Skill"] = "Auto Skill",
			["Skill slot "] = "Skill slot ",
			["loại buff"] = "buff type",
			["Buff tại chỗ"] = "Buff in place",
			["Buff diện rộng"] = "Area buff",
			["Rương / Colossal / Eren"] = "Chests / Colossal / Eren",
			["Auto mở rương"] = "Auto open chests",
			["Chọn rương"] = "Chest types",
			["Auto Colossal"] = "Auto Colossal",
			["Auto Defend Eren"] = "Auto Defend Eren",
			["Thống kê"] = "Stats",
			["Tài khoản"] = "Account",
			["Vàng"] = "Gold",
			["Gem"] = "Gems",
			["Perk Mythical"] = "Mythical perks",
			["Số mission đã chơi"] = "Missions played",
			["Dump dữ liệu tài khoản (copy)"] = "Dump account data (copy)",
			["Gửi webhook mỗi màn"] = "Send webhook each match",
			["Ẩn tên"] = "Hide name",
			["Ping khi ra đồ"] = "Ping on drops",
			["Loại đồ cần ping"] = "Items to ping",
			["Link webhook Discord"] = "Discord webhook link",
			["Gửi thử"] = "Send test",
			["Chung"] = "General",
			["Ngôn ngữ"] = "Language",
			["Tự ẩn UI khi chạy xong"] = "Auto hide UI after load",
			["Hiển thị"] = "Display",
			["Thiết lập Raid"] = "Raid setup",
			["Cần Prestige ≥ 1 và Rank ≥ A- mới bật được"] = "Requires Prestige ≥ 1 and Rank ≥ A-",
			["Không reload được - hãy chạy lại script"] = "Could not reload - re-run the script",
			["Auto Farm"] = "Auto Farm", ["Auto Start"] = "Auto Start", ["Auto Modifier"] = "Auto Modifier",
			["Tất cả Modifier"] = "All Modifiers", ["Auto Raid"] = "Auto Raid", ["Colossal Raid Preset"] = "Colossal Raid Preset",
			["Titan ESP"] = "Titan ESP", ["Distance Tags"] = "Distance Tags", ["Fix Lag"] = "Fix Lag",
			["Chạy nhanh"] = "Speed", ["Nhảy cao"] = "High Jump", ["Anti AFK"] = "Anti-AFK",
			["Auto Slot"] = "Auto Slot", ["Auto Lobby"] = "Auto Lobby", ["Auto Roll"] = "Auto Roll", ["Auto Save / Load"] = "Auto Save / Load",
			["Auto Hide UI"] = "Auto Hide UI",

			["Dừng ở Mythical"] = "Stop at Mythical", ["Roll dù đã có"] = "Roll even if owned", ["Webhook Roll"] = "Roll Webhook",
            ["Auto Roll tộc"] = "Auto Family Roll", ["Auto Chest"] = "Auto Open Chests",
            ["Auto Prestige"] = "Auto Prestige", ["Auto Lobby"] = "Auto Lobby",
            ["Auto Slot"] = "Auto Slot", ["Auto Raid"] = "Auto Raid",
            ["Auto Farm"] = "Auto Farm", ["Auto Start"] = "Auto Start",
            ["Auto Modifier"] = "Auto Modifier", ["Auto Retry"] = "Auto Retry",
            ["Auto Farm"] = "Auto Farm", ["Auto Roll"] = "Auto Family Roll",
            ["Speed"] = "Speed", ["Jump"] = "Jump", ["Anti AFK"] = "Anti-AFK",
            ["AutoDefendEren"] = "Auto Defend Eren", ["Kaitun"] = "Kaitun",

		},
		ja = {
			["Raid / Skill"] = "レイド / スキル",
			["Thống kê / Webhook"] = "統計 / Webhook",
			["Setting / Config"] = "設定 / コンフィグ",
			["Vũ khí"] = "武器",
			["Kiểu farm"] = "ファームスタイル",
			["Cao hơn đầu titan (stud)"] = "タイタンの頭上の高さ",
			["Tốc độ bay"] = "飛行速度",
			["Auto Refill"] = "自動補給",
			["Auto Retry"] = "自動リトライ",
			["Auto Skip / Finish"] = "自動スキップ / 終了",
			["Thoát lobby sau khi chơi đủ trận"] = "規定試合数でロビーへ",
			["Số trận"] = "試合数",
			["Đánh đủ thời gian mới kết thúc"] = "最低戦闘時間まで終了しない",
			["Thời gian tối thiểu (giây)"] = "最低時間(秒)",
			["Chống kẹt"] = "スタック防止",
			["Chống kẹt sau (giây)"] = "スタック防止まで(秒)",
			["Tiện ích"] = "ユーティリティ",
			["Join Discord"] = "Discordに参加",
			["Check Shadow Ban"] = "シャドウBANチェック",
			["Return Lobby"] = "ロビーへ戻る",
			["Auto nâng gear"] = "装備の自動強化",
			["Auto Execute"] = "自動実行",
			["Auto Quests Thunder Spear"] = "サンダースピア自動クエスト",
			["Đã copy link Discord"] = "Discordリンクをコピーしました",
			["Bị shadow ban ✅"] = "シャドウBANされています ✅",
			["Không shadow ban ❌"] = "シャドウBANなし ❌",
			["Auto Skill"] = "自動スキル",
			["Skill slot "] = "スキル枠 ",
			["loại buff"] = "バフの種類",
			["Buff tại chỗ"] = "その場でバフ",
			["Buff diện rộng"] = "範囲バフ",
			["Rương / Colossal / Eren"] = "宝箱 / コロッサル / エレン",
			["Auto mở rương"] = "宝箱の自動オープン",
			["Chọn rương"] = "宝箱の種類",
			["Auto Colossal"] = "コロッサル自動",
			["Auto Defend Eren"] = "エレン自動防衛",
			["Thống kê"] = "統計",
			["Tài khoản"] = "アカウント",
			["Vàng"] = "ゴールド",
			["Gem"] = "ジェム",
			["Perk Mythical"] = "ミシカルパーク",
			["Số mission đã chơi"] = "プレイ済みミッション",
			["Dump dữ liệu tài khoản (copy)"] = "アカウントデータをコピー",
			["Gửi webhook mỗi màn"] = "毎試合Webhook送信",
			["Ẩn tên"] = "名前を隠す",
			["Ping khi ra đồ"] = "ドロップ時にメンション",
			["Loại đồ cần ping"] = "メンション対象アイテム",
			["Link webhook Discord"] = "DiscordのWebhookリンク",
			["Gửi thử"] = "テスト送信",
			["Chung"] = "全般",
			["Ngôn ngữ"] = "言語",
			["Tự ẩn UI khi chạy xong"] = "起動後にUIを自動で隠す",
			["Hiển thị"] = "表示",
			["Thiết lập Raid"] = "レイド設定",
			["Cần Prestige ≥ 1 và Rank ≥ A- mới bật được"] = "プレステージ1以上かつランクA-以上が必要",
			["Không reload được - hãy chạy lại script"] = "再読み込みできません。スクリプトを再実行してください",
			["Auto Reload"] = "自動で剣を交換", ["Auto Farm"] = "自動ファーム", ["Auto Start"] = "自動開始",
			["Auto Modifier"] = "モディファイア自動選択", ["Tất cả Modifier"] = "すべてのモディファイア",
			["Auto Raid"] = "自動レイド", ["Colossal Raid Preset"] = "コロッサルレイド設定",
			["Titan ESP"] = "タイタンESP", ["Distance Tags"] = "距離表示", ["Fix Lag"] = "ラグ軽減",
			["Chạy nhanh"] = "高速移動", ["Nhảy cao"] = "ハイジャンプ", ["Anti AFK"] = "AFK防止",
			["Auto Slot"] = "スロット自動選択", ["Auto Lobby"] = "ロビーへ自動移動", ["Auto Roll"] = "自動ロール", ["Auto Save / Load"] = "自動保存 / 読み込み",
			["Auto Hide UI"] = "UIを自動で隠す",

			["Dừng ở Mythical"] = "Mythicalで停止", ["Roll dù đã có"] = "所持済みでもロール", ["Webhook Roll"] = "ロールWebhook",
            ["Auto Roll tộc"] = "種族自動ロール", ["Auto Roll"] = "種族自動ロール",
            ["Auto Chest"] = "宝箱自動オープン", ["Auto Prestige"] = "自動プレステージ",
            ["Auto Raid"] = "自動レイド", ["Auto Start"] = "自動開始",
            ["Auto Modifier"] = "モディファイア自動選択", ["Auto Retry"] = "自動リトライ",
            ["Auto Farm"] = "自動ファーム", ["Auto Execute"] = "自動実行",
            ["Auto Thunder"] = "Thunder Spear自動クエスト", ["Kaitun"] = "Kaitun自動周回",

		},
		th = {
			["Raid / Skill"] = "เรด / สกิล",
			["Thống kê / Webhook"] = "สถิติ / Webhook",
			["Setting / Config"] = "ตั้งค่า / คอนฟิก",
			["Vũ khí"] = "อาวุธ",
			["Kiểu farm"] = "รูปแบบฟาร์ม",
			["Cao hơn đầu titan (stud)"] = "ความสูงเหนือหัวไททัน",
			["Tốc độ bay"] = "ความเร็วบิน",
			["Auto Refill"] = "รีฟิลอัตโนมัติ",
			["Auto Retry"] = "ลองใหม่อัตโนมัติ",
			["Auto Skip / Finish"] = "ข้าม / จบอัตโนมัติ",
			["Thoát lobby sau khi chơi đủ trận"] = "กลับล็อบบี้เมื่อเล่นครบ",
			["Số trận"] = "จำนวนแมตช์",
			["Đánh đủ thời gian mới kết thúc"] = "สู้ครบเวลาก่อนจบ",
			["Thời gian tối thiểu (giây)"] = "เวลาขั้นต่ำ (วินาที)",
			["Chống kẹt"] = "กันค้าง",
			["Chống kẹt sau (giây)"] = "กันค้างหลัง (วินาที)",
			["Tiện ích"] = "ยูทิลิตี้",
			["Join Discord"] = "เข้า Discord",
			["Check Shadow Ban"] = "เช็ก Shadow Ban",
			["Return Lobby"] = "กลับล็อบบี้",
			["Auto nâng gear"] = "อัปเกรดเกียร์อัตโนมัติ",
			["Auto Execute"] = "รันอัตโนมัติ",
			["Auto Quests Thunder Spear"] = "เควสต์ Thunder Spear อัตโนมัติ",
			["Đã copy link Discord"] = "คัดลอกลิงก์ Discord แล้ว",
			["Bị shadow ban ✅"] = "ติด Shadow Ban ✅",
			["Không shadow ban ❌"] = "ไม่ติด Shadow Ban ❌",
			["Auto Skill"] = "สกิลอัตโนมัติ",
			["Skill slot "] = "สกิลช่อง ",
			["loại buff"] = "ประเภทบัฟ",
			["Buff tại chỗ"] = "บัฟอยู่กับที่",
			["Buff diện rộng"] = "บัฟพื้นที่กว้าง",
			["Rương / Colossal / Eren"] = "หีบ / Colossal / Eren",
			["Auto mở rương"] = "เปิดหีบอัตโนมัติ",
			["Chọn rương"] = "ชนิดหีบ",
			["Auto Colossal"] = "Colossal อัตโนมัติ",
			["Auto Defend Eren"] = "ป้องกัน Eren อัตโนมัติ",
			["Thống kê"] = "สถิติ",
			["Tài khoản"] = "บัญชี",
			["Vàng"] = "ทอง",
			["Gem"] = "เจม",
			["Perk Mythical"] = "เพิร์ก Mythical",
			["Số mission đã chơi"] = "มิชชันที่เล่นแล้ว",
			["Dump dữ liệu tài khoản (copy)"] = "คัดลอกข้อมูลบัญชี",
			["Gửi webhook mỗi màn"] = "ส่ง webhook ทุกแมตช์",
			["Ẩn tên"] = "ซ่อนชื่อ",
			["Ping khi ra đồ"] = "ping เมื่อได้ของ",
			["Loại đồ cần ping"] = "ไอเท็มที่จะ ping",
			["Link webhook Discord"] = "ลิงก์ webhook Discord",
			["Gửi thử"] = "ส่งทดสอบ",
			["Chung"] = "ทั่วไป",
			["Ngôn ngữ"] = "ภาษา",
			["Tự ẩn UI khi chạy xong"] = "ซ่อน UI อัตโนมัติหลังโหลด",
			["Hiển thị"] = "การแสดงผล",
			["Thiết lập Raid"] = "ตั้งค่าเรด",
			["Cần Prestige ≥ 1 và Rank ≥ A- mới bật được"] = "ต้องมี Prestige ≥ 1 และ Rank ≥ A-",
			["Không reload được - hãy chạy lại script"] = "รีโหลดไม่ได้ - โปรดรันสคริปต์ใหม่",
			["Auto Reload"] = "เปลี่ยนดาบอัตโนมัติ", ["Auto Farm"] = "ฟาร์มอัตโนมัติ", ["Auto Start"] = "เริ่มอัตโนมัติ",
			["Auto Modifier"] = "เลือก Modifier อัตโนมัติ", ["Tất cả Modifier"] = "Modifier ทั้งหมด",
			["Auto Raid"] = "Raid อัตโนมัติ", ["Colossal Raid Preset"] = "ตั้งค่า Colossal Raid",
			["Titan ESP"] = "ESP ไททัน", ["Distance Tags"] = "แสดงระยะทาง", ["Fix Lag"] = "ลดอาการแลค",
			["Chạy nhanh"] = "วิ่งเร็ว", ["Nhảy cao"] = "กระโดดสูง", ["Anti AFK"] = "ป้องกัน AFK",
			["Auto Slot"] = "เลือก Slot อัตโนมัติ", ["Auto Lobby"] = "กลับ Lobby อัตโนมัติ", ["Auto Roll"] = "สุ่มอัตโนมัติ", ["Auto Save / Load"] = "บันทึก / โหลดอัตโนมัติ",
			["Auto Hide UI"] = "ซ่อน UI อัตโนมัติ",

			["Dừng ở Mythical"] = "หยุดเมื่อได้ Mythical", ["Roll dù đã có"] = "สุ่มแม้มีแล้ว", ["Webhook Roll"] = "Webhook การสุ่ม",
            ["Auto Roll tộc"] = "สุ่มเผ่าอัตโนมัติ", ["Auto Roll"] = "สุ่มเผ่าอัตโนมัติ",
            ["Auto Chest"] = "เปิดหีบอัตโนมัติ", ["Auto Prestige"] = "Prestige อัตโนมัติ",
            ["Auto Raid"] = "Raid อัตโนมัติ", ["Auto Start"] = "เริ่มอัตโนมัติ",
            ["Auto Modifier"] = "เลือก Modifier อัตโนมัติ", ["Auto Retry"] = "ลองใหม่อัตโนมัติ",
            ["Auto Farm"] = "ฟาร์มอัตโนมัติ", ["Auto Execute"] = "รันอัตโนมัติ",
            ["Auto Thunder"] = "เควสต์ Thunder Spear อัตโนมัติ", ["Kaitun"] = "Kaitun อัตโนมัติ",

		},
	}
    -- English is the canonical source language. Old Vietnamese labels are aliases only;
    -- controls keep stable IDs and their displayed text is always derived from this source.
    local ALIASES = {
        ["Thống kê / Webhook"] = "Stats / Webhook", ["Setting / Config"] = "Settings / Config",
        ["Vũ khí"] = "Weapon", ["Kiểu farm"] = "Farm style", ["Cao hơn đầu titan (stud)"] = "Height above titan head (studs)",
        ["Tốc độ bay"] = "Fly speed", ["Thoát lobby sau khi chơi đủ trận"] = "Return to lobby after N matches",
        ["Số trận"] = "Matches", ["Đánh đủ thời gian mới kết thúc"] = "Fight minimum time before finish",
        ["Thời gian tối thiểu (giây)"] = "Minimum fight time (s)", ["Chống kẹt"] = "Anti-stuck",
        ["Chống kẹt sau (giây)"] = "Anti-stuck after (s)", ["Tiện ích"] = "Utilities",
        ["Auto nâng gear"] = "Auto Upgrade Gear", ["Ngôn ngữ"] = "Language", ["Chung"] = "General",
        ["Hiển thị"] = "Display", ["Thiết lập Raid"] = "Raid setup", ["Auto mở rương"] = "Auto Open Chests",
        ["Chọn rương"] = "Chest Types", ["Rương / Colossal / Eren"] = "Chests / Colossal / Eren",
        ["Tài khoản"] = "Account", ["Thống kê"] = "Stats", ["Vàng"] = "Gold", ["Gem"] = "Gems",
        ["Perk Mythical"] = "Mythical Perks", ["Số mission đã chơi"] = "Missions Played",
        ["Dump dữ liệu tài khoản (copy)"] = "Dump Account Data (Copy)", ["Gửi webhook mỗi màn"] = "Send Webhook Each Match",
        ["Ẩn tên"] = "Hide Name", ["Ping khi ra đồ"] = "Ping on Drops", ["Loại đồ cần ping"] = "Items to Ping",
        ["Link webhook Discord"] = "Discord Webhook URL", ["Gửi thử"] = "Send Test", ["Tự ẩn UI khi chạy xong"] = "Auto Hide UI After Load",
        ["Cần Prestige ≥ 1 và Rank ≥ A- mới bật được"] = "Requires Prestige ≥ 1 and Rank ≥ A-",
        ["Không reload được - hãy chạy lại script"] = "Could not reload - run the script again",
        ["Dừng ở Mythical"] = "Stop at Mythical", ["Roll dù đã có"] = "Roll Even If Owned",
        ["Auto Roll tộc"] = "Auto Family Roll", ["Webhook Roll"] = "Roll Webhook",
        ["Skill slot "] = "Skill Slot ", ["loại buff"] = "Buff Type", ["Buff tại chỗ"] = "Local Buff",
        ["Buff diện rộng"] = "Area Buff", ["Chạy nhanh"] = "Speed", ["Nhảy cao"] = "High Jump",
        ["Tất cả Modifier"] = "All Modifiers", ["Kaitun"] = "Kaitun",
        ["Auto Quests Thunder Spear"] = "Auto Thunder Spear Quests", ["Auto Colossal"] = "Auto Colossal",
        ["Auto Defend Eren"] = "Auto Defend Eren", ["Đã copy link Discord"] = "Discord link copied",
        ["Bị shadow ban ✅"] = "Shadowbanned ✅", ["Không shadow ban ❌"] = "Not shadowbanned ❌",
        ["Tự bỏ qua / kết thúc"] = "Auto Skip / Finish", ["Tự thử lại"] = "Auto Retry",
        ["Dừng ở tộc"] = "Stop at Families", ["Nghỉ roll (giây)"] = "Roll Delay (s)",
        ["Gửi thử Roll"] = "Test Roll Webhook", ["Loại trận"] = "Match Type", ["Độ khó"] = "Difficulty",
        ["Chọn Modifier"] = "Select Modifiers", ["Chờ Start (giây)"] = "Start Delay (s)",
        ["Tốc độ chạy"] = "Walk Speed", ["Lực nhảy"] = "Jump Power", ["Di chuyển"] = "Movement",
        ["Menu toggle"] = "Menu Toggle", ["Về bước 1"] = "Back to Step 1", ["Roll tộc"] = "Family Roll",
    }
    local CANON = {}
    for k, v in pairs(ALIASES) do CANON[k] = v end
    for k, v in pairs(DICT.en or {}) do CANON[k] = v end
    local TEXT_DICT = {
        vi = {
            ["Auto Farm"]="Tự động farm", ["Auto Retry"]="Tự thử lại", ["Auto Start"]="Tự bắt đầu trận",
            ["Auto Modifier"]="Tự chọn Modifier", ["All Modifiers"]="Tất cả Modifier", ["Auto Raid"]="Tự tạo Raid",
            ["Colossal Raid Preset"]="Cấu hình Colossal Raid", ["Titan ESP"]="ESP Titan", ["Distance Tags"]="Hiện khoảng cách",
            ["Fix Lag"]="Giảm lag", ["Speed"]="Chạy nhanh", ["High Jump"]="Nhảy cao", ["Anti AFK"]="Chống AFK",
            ["Auto Slot"]="Tự chọn Slot", ["Auto Lobby"]="Tự về Lobby", ["Auto Family Roll"]="Tự quay tộc",
            ["Auto Save / Load"]="Tự lưu / tải", ["Auto Reload"]="Tự thay kiếm", ["Auto Refill"]="Tự nạp tại trạm",
            ["Auto Skip / Finish"]="Tự bỏ qua / kết thúc", ["Return to lobby after N matches"]="Về Lobby sau N trận",
            ["Matches"]="Số trận", ["Fight minimum time before finish"]="Đánh đủ thời gian mới kết thúc",
            ["Minimum fight time (s)"]="Thời gian tối thiểu (giây)", ["Anti-stuck"]="Chống kẹt", ["Anti-stuck after (s)"]="Chống kẹt sau (giây)",
            ["Auto Open Chests"]="Tự mở rương", ["Chest Types"]="Chọn rương", ["Auto Colossal"]="Tự xử lý Colossal",
            ["Auto Defend Eren"]="Tự bảo vệ Eren", ["Kaitun"]="Kaitun tự động", ["Enable Kaitun"]="Bật Kaitun",
            ["Missions per cycle"]="Số mission mỗi chu kỳ", ["Prioritize bonus map"]="Ưu tiên map có buff",
            ["Kaitun Status"]="Trạng thái Kaitun", ["Gear & Prestige"]="Gear & Prestige", ["Auto Upgrade Gear"]="Tự nâng Gear",
            ["Auto Prestige"]="Tự Prestige", ["Auto Execute"]="Tự chạy lại sau teleport", ["Stop at Mythical"]="Dừng ở Mythical",
            ["Roll Even If Owned"]="Roll dù đã có", ["Auto Thunder Spear Quests"]="Tự làm nhiệm vụ Thunder Spear",
            ["Auto Skill"]="Tự dùng kỹ năng", ["Skill Slot "]="Kỹ năng ô ", ["Buff Type"]="Loại buff",
            ["Local Buff"]="Buff tại chỗ", ["Area Buff"]="Buff diện rộng", ["Weapon"]="Vũ khí", ["Farm style"]="Kiểu farm",
            ["Height above titan head (studs)"]="Cao hơn đầu titan (stud)", ["Fly speed"]="Tốc độ bay",
            ["Stats / Webhook"]="Thống kê / Webhook", ["Settings / Config"]="Cài đặt / Config", ["Raid / Skill"]="Raid / Kỹ năng",
            ["Family Roll"]="Roll tộc", ["General"]="Chung", ["Display"]="Hiển thị", ["Utilities"]="Tiện ích",
            ["Auto Hide UI After Load"]="Tự ẩn UI khi chạy xong", ["Account"]="Tài khoản", ["Stats"]="Thống kê",
            ["Gold"]="Vàng", ["Gems"]="Gem", ["Mythical Perks"]="Perk Mythical", ["Missions Played"]="Số mission đã chơi",
            ["Dump Account Data (Copy)"]="Dump dữ liệu tài khoản (copy)", ["Send Webhook Each Match"]="Gửi webhook mỗi màn",
            ["Hide Name"]="Ẩn tên", ["Ping on Drops"]="Ping khi ra đồ", ["Items to Ping"]="Loại đồ cần ping",
            ["Discord Webhook URL"]="Link webhook Discord", ["Send Test"]="Gửi thử", ["Raid setup"]="Thiết lập Raid",
            ["Chests / Colossal / Eren"]="Rương / Colossal / Eren", ["Requires Prestige ≥ 1 and Rank ≥ A-"]="Cần Prestige ≥ 1 và Rank ≥ A- mới bật được",
            ["Could not reload - run the script again"]="Không reload được - hãy chạy lại script", ["Discord link copied"]="Đã copy link Discord",
            ["Shadowbanned ✅"]="Bị shadow ban ✅", ["Not shadowbanned ❌"]="Không shadow ban ❌",
            ["Kaitun Controller"]="Điều khiển Kaitun", ["Kaitun Cycle"]="Chu kỳ Kaitun",
            ["Kaitun runs missions on Hardest when available, then falls back if the server rejects it."]="Kaitun ưu tiên Hardest; nếu server không nhận thì tự thử mức thấp hơn.",
            ["Slot & Lobby"]="Slot & Lobby", ["Family Roll"]="Roll tộc", ["Stop at Families"]="Dừng ở tộc",
            ["Roll Delay (s)"]="Nghỉ roll (giây)", ["Test Roll Webhook"]="Gửi thử Webhook Roll", ["Match Type"]="Loại trận",
            ["Difficulty"]="Độ khó", ["Select Modifiers"]="Chọn Modifier", ["Start Delay (s)"]="Chờ Start (giây)",
            ["Walk Speed"]="Tốc độ chạy", ["Jump Power"]="Lực nhảy", ["Movement"]="Di chuyển", ["Menu Toggle"]="Nút mở menu",
            ["Back to Step 1"]="Về bước 1", ["Slot Status"]="Trạng thái Slot", ["Farm"]="Farm", ["Webhook"]="Webhook",
            ["Refill"]="Nạp", ["Multi Hit"]="Đa hit", ["Map"]="Bản đồ", ["Objective"]="Mục tiêu", ["Boss"]="Boss", ["Slot"]="Slot",
            ["Menu keybind"]="Phím mở menu", ["Auto Hide UI"]="Tự ẩn UI", ["Auto Hide UI After Load"]="Tự ẩn UI khi chạy xong",
            ["Fight minimum time before finish"]="Đánh đủ thời gian mới kết thúc", ["Roll Webhook"]="Webhook Roll",
        },
        ja = {
            ["Auto Farm"]="自動ファーム", ["Auto Retry"]="自動リトライ", ["Auto Start"]="自動開始", ["Auto Modifier"]="Modifier自動選択",
            ["All Modifiers"]="すべてのModifier", ["Auto Raid"]="自動Raid", ["Colossal Raid Preset"]="Colossal Raid設定",
            ["Titan ESP"]="Titan ESP", ["Distance Tags"]="距離表示", ["Fix Lag"]="ラグ軽減", ["Speed"]="速度", ["High Jump"]="ハイジャンプ",
            ["Anti AFK"]="AFK防止", ["Auto Slot"]="Slot自動選択", ["Auto Lobby"]="Lobbyへ自動移動", ["Auto Family Roll"]="一族自動ロール",
            ["Auto Save / Load"]="自動保存 / 読み込み", ["Auto Reload"]="剣の自動交換", ["Auto Refill"]="自動補給", ["Auto Skip / Finish"]="自動スキップ / 終了",
            ["Return to lobby after N matches"]="指定試合後にLobbyへ", ["Matches"]="試合数", ["Anti-stuck"]="スタック防止",
            ["Auto Open Chests"]="宝箱自動開封", ["Chest Types"]="宝箱の種類", ["Auto Colossal"]="Colossal自動", ["Auto Defend Eren"]="Eren自動防衛",
            ["Kaitun"]="Kaitun", ["Enable Kaitun"]="Kaitunを有効化", ["Missions per cycle"]="1サイクルのミッション数",
            ["Prioritize bonus map"]="ボーナスマップ優先", ["Kaitun Status"]="Kaitun状態", ["Gear & Prestige"]="Gear & Prestige",
            ["Auto Upgrade Gear"]="Gear自動強化", ["Auto Prestige"]="Prestige自動", ["Auto Execute"]="自動再実行",
            ["Stop at Mythical"]="Mythicalで停止", ["Roll Even If Owned"]="所持済みでもロール", ["Stats / Webhook"]="統計 / Webhook",
            ["Settings / Config"]="設定 / Config", ["Raid / Skill"]="Raid / スキル", ["Family Roll"]="一族ロール", ["General"]="全般",
            ["Display"]="表示", ["Utilities"]="ユーティリティ", ["Account"]="アカウント", ["Stats"]="統計", ["Gold"]="ゴールド", ["Gems"]="ジェム",
            ["Mythical Perks"]="Mythical Perk", ["Missions Played"]="プレイ済みミッション", ["Send Webhook Each Match"]="毎試合Webhook送信",
            ["Hide Name"]="名前を隠す", ["Ping on Drops"]="ドロップ通知", ["Discord Webhook URL"]="Discord Webhook URL", ["Send Test"]="テスト送信",
            ["Kaitun Controller"]="Kaitunコントローラー", ["Kaitun Cycle"]="Kaitunサイクル",
            ["Kaitun runs missions on Hardest when available, then falls back if the server rejects it."]="Hardestを優先し、サーバーが拒否した場合は下位難易度を試します。",
            ["Slot & Lobby"]="Slot & Lobby", ["Family Roll"]="一族ロール", ["Stop at Families"]="対象の一族で停止",
            ["Roll Delay (s)"]="ロール間隔 (秒)", ["Test Roll Webhook"]="Webhookテスト", ["Match Type"]="ミッション種別",
            ["Difficulty"]="難易度", ["Select Modifiers"]="Modifier選択", ["Start Delay (s)"]="開始遅延 (秒)",
            ["Walk Speed"]="移動速度", ["Jump Power"]="ジャンプ力", ["Movement"]="移動", ["Menu Toggle"]="メニュー切替",
            ["Back to Step 1"]="ステップ1に戻る", ["Slot Status"]="Slot状態", ["Farm"]="ファーム", ["Webhook"]="Webhook",
            ["Refill"]="補給", ["Multi Hit"]="マルチヒット", ["Map"]="マップ", ["Objective"]="目標", ["Boss"]="ボス", ["Slot"]="Slot",
            ["Menu keybind"]="メニューキー", ["Auto Hide UI"]="UIを自動で隠す", ["Auto Hide UI After Load"]="起動後にUIを自動で隠す",
            ["Auto Thunder Spear Quests"]="サンダースピア自動クエスト", ["Fight minimum time before finish"]="最低戦闘時間まで終了しない",
            ["Roll Webhook"]="ロールWebhook", ["Auto Refill"]="自動補給", ["Auto Reload"]="剣を自動交換",
            ["Auto Retry"]="自動リトライ", ["Auto Skip / Finish"]="自動スキップ / 終了", ["Auto Save / Load"]="自動保存 / 読み込み",
        },
        th = {
            ["Auto Farm"]="ฟาร์มอัตโนมัติ", ["Auto Retry"]="ลองใหม่อัตโนมัติ", ["Auto Start"]="เริ่มอัตโนมัติ", ["Auto Modifier"]="เลือก Modifier อัตโนมัติ",
            ["All Modifiers"]="Modifier ทั้งหมด", ["Auto Raid"]="Raid อัตโนมัติ", ["Colossal Raid Preset"]="ตั้งค่า Colossal Raid",
            ["Titan ESP"]="Titan ESP", ["Distance Tags"]="แสดงระยะทาง", ["Fix Lag"]="ลดอาการแลค", ["Speed"]="ความเร็ว", ["High Jump"]="กระโดดสูง",
            ["Anti AFK"]="ป้องกัน AFK", ["Auto Slot"]="เลือก Slot อัตโนมัติ", ["Auto Lobby"]="กลับ Lobby อัตโนมัติ", ["Auto Family Roll"]="สุ่มเผ่าอัตโนมัติ",
            ["Auto Save / Load"]="บันทึก / โหลดอัตโนมัติ", ["Auto Reload"]="เปลี่ยนดาบอัตโนมัติ", ["Auto Refill"]="เติมของอัตโนมัติ",
            ["Auto Skip / Finish"]="ข้าม / จบอัตโนมัติ", ["Return to lobby after N matches"]="กลับ Lobby หลังครบจำนวนรอบ", ["Matches"]="จำนวนรอบ",
            ["Anti-stuck"]="ป้องกันติดค้าง", ["Auto Open Chests"]="เปิดหีบอัตโนมัติ", ["Chest Types"]="ประเภทหีบ", ["Auto Colossal"]="จัดการ Colossal อัตโนมัติ",
            ["Auto Defend Eren"]="ป้องกัน Eren อัตโนมัติ", ["Kaitun"]="Kaitun", ["Enable Kaitun"]="เปิด Kaitun", ["Missions per cycle"]="จำนวน Mission ต่อรอบ",
            ["Prioritize bonus map"]="เน้นแผนที่โบนัส", ["Kaitun Status"]="สถานะ Kaitun", ["Gear & Prestige"]="Gear & Prestige",
            ["Auto Upgrade Gear"]="อัปเกรด Gear อัตโนมัติ", ["Auto Prestige"]="Prestige อัตโนมัติ", ["Auto Execute"]="รันใหม่อัตโนมัติ",
            ["Stop at Mythical"]="หยุดเมื่อได้ Mythical", ["Roll Even If Owned"]="สุ่มแม้มีแล้ว", ["Stats / Webhook"]="สถิติ / Webhook",
            ["Settings / Config"]="ตั้งค่า / Config", ["Raid / Skill"]="Raid / สกิล", ["Family Roll"]="สุ่มเผ่า", ["General"]="ทั่วไป",
            ["Display"]="การแสดงผล", ["Utilities"]="เครื่องมือ", ["Account"]="บัญชี", ["Stats"]="สถิติ", ["Gold"]="Gold", ["Gems"]="Gems",
            ["Mythical Perks"]="Mythical Perk", ["Missions Played"]="จำนวน Mission ที่เล่น", ["Send Webhook Each Match"]="ส่ง Webhook ทุกแมตช์",
            ["Hide Name"]="ซ่อนชื่อ", ["Ping on Drops"]="แจ้งเตือนเมื่อได้รับของ", ["Discord Webhook URL"]="ลิงก์ Discord Webhook", ["Send Test"]="ส่งทดสอบ",
            ["Kaitun Controller"]="ตัวควบคุม Kaitun", ["Kaitun Cycle"]="รอบการทำงาน Kaitun",
            ["Kaitun runs missions on Hardest when available, then falls back if the server rejects it."]="เลือก Hardest ก่อน หากเซิร์ฟเวอร์ไม่รับจะลองระดับที่ต่ำลง",
            ["Slot & Lobby"]="Slot และ Lobby", ["Family Roll"]="สุ่มเผ่า", ["Stop at Families"]="หยุดเมื่อได้เผ่าที่เลือก",
            ["Roll Delay (s)"]="พักระหว่างสุ่ม (วินาที)", ["Test Roll Webhook"]="ทดสอบ Webhook Roll", ["Match Type"]="ประเภทแมตช์",
            ["Difficulty"]="ระดับความยาก", ["Select Modifiers"]="เลือก Modifier", ["Start Delay (s)"]="รอก่อนเริ่ม (วินาที)",
            ["Walk Speed"]="ความเร็วเดิน", ["Jump Power"]="แรงกระโดด", ["Movement"]="การเคลื่อนที่", ["Menu Toggle"]="ปุ่มเปิดเมนู",
            ["Back to Step 1"]="กลับไปขั้นตอน 1", ["Slot Status"]="สถานะ Slot", ["Farm"]="ฟาร์ม", ["Webhook"]="Webhook",
            ["Refill"]="เติมของ", ["Multi Hit"]="โจมตีหลายครั้ง", ["Map"]="แผนที่", ["Objective"]="เป้าหมาย", ["Boss"]="Boss", ["Slot"]="Slot",
            ["Menu keybind"]="ปุ่มเปิดเมนู", ["Auto Hide UI"]="ซ่อน UI อัตโนมัติ", ["Auto Hide UI After Load"]="ซ่อน UI อัตโนมัติหลังโหลด",
            ["Auto Thunder Spear Quests"]="เควสต์ Thunder Spear อัตโนมัติ", ["Fight minimum time before finish"]="เล่นให้ครบเวลาก่อนจบ",
            ["Roll Webhook"]="Webhook การสุ่ม", ["Auto Refill"]="เติมของอัตโนมัติ", ["Auto Reload"]="เปลี่ยนดาบอัตโนมัติ",
            ["Auto Retry"]="ลองใหม่อัตโนมัติ", ["Auto Skip / Finish"]="ข้าม / จบอัตโนมัติ", ["Auto Save / Load"]="บันทึก / โหลดอัตโนมัติ",
        },
    }
    for code, entries in pairs(TEXT_DICT) do
        DICT[code] = DICT[code] or {}
        for key, value in pairs(entries) do DICT[code][key] = value end
    end
    -- ===================================================================================================
    -- [LANG v3] Filipino (Philippines) + dịch đầy đủ Wave / Raid / Kaitun / dropdown / trạng thái động.
    -- Cách hoạt động: bảng R(en, vi, ja, th, fil, nguồn_tiếng_Việt) vừa là từ điển khớp nguyên chuỗi (DICT),
    -- vừa là "cụm từ" để dịch chuỗi động (ví dụ "Kaitun Status: Idle", "Wave 3 (vị trí 3/10) - đang nghỉ...").
    -- Chữ gốc tiếng Việt trong code (cột 6) được ánh xạ về tiếng Anh nên chế độ English cũng hiện đúng.
    -- ===================================================================================================
    local EXTRA = {}
    local function R(en, vi, ja, th, fil, src) EXTRA[#EXTRA + 1] = { en, vi, ja, th, fil, src } end
    local FIL_OLD = {}
    local function F(en, fil) FIL_OLD[en] = fil end

    -- Filipino cho toàn bộ chuỗi cũ -----------------------------------------------------------------
    F("Auto Farm", "Awtomatikong Farm") F("Auto Retry", "Awtomatikong Ulit") F("Auto Start", "Awtomatikong Simula")
    F("Auto Modifier", "Awtomatikong Modifier") F("All Modifiers", "Lahat ng Modifier") F("Auto Raid", "Awtomatikong Raid")
    F("Colossal Raid Preset", "Preset ng Colossal Raid") F("Titan ESP", "Titan ESP") F("Distance Tags", "Tag ng Distansya")
    F("Fix Lag", "Ayusin ang Lag") F("Speed", "Bilis") F("High Jump", "Mataas na Talon") F("Anti AFK", "Anti-AFK")
    F("Auto Slot", "Awtomatikong Slot") F("Auto Lobby", "Awtomatikong Lobby") F("Auto Family Roll", "Awtomatikong Roll ng Family")
    F("Auto Save / Load", "Awtomatikong Save / Load") F("Auto Reload", "Awtomatikong Palit ng Blade") F("Auto Refill", "Awtomatikong Refill")
    F("Auto Skip / Finish", "Awtomatikong Skip / Tapusin") F("Return to lobby after N matches", "Bumalik sa lobby pagkatapos ng N laban")
    F("Matches", "Mga Laban") F("Fight minimum time before finish", "Lumaban muna ng minimum na oras bago tapusin")
    F("Minimum fight time (s)", "Minimum na oras ng laban (s)") F("Anti-stuck", "Anti-stuck") F("Anti-stuck after (s)", "Anti-stuck pagkatapos ng (s)")
    F("Auto Open Chests", "Awtomatikong Buksan ang Chest") F("Chest Types", "Uri ng Chest") F("Auto Colossal", "Awtomatikong Colossal")
    F("Auto Defend Eren", "Awtomatikong Ipagtanggol si Eren") F("Kaitun", "Kaitun") F("Enable Kaitun", "I-on ang Kaitun")
    F("Missions per cycle", "Mission bawat cycle") F("Prioritize bonus map", "Unahin ang bonus map") F("Kaitun Status", "Status ng Kaitun")
    F("Gear & Prestige", "Gear at Prestige") F("Auto Upgrade Gear", "Awtomatikong Upgrade ng Gear") F("Auto Prestige", "Awtomatikong Prestige")
    F("Auto Execute", "Awtomatikong Execute") F("Stop at Mythical", "Huminto sa Mythical") F("Roll Even If Owned", "Mag-roll Kahit Meron Na")
    F("Auto Thunder Spear Quests", "Awtomatikong Thunder Spear Quest") F("Auto Skill", "Awtomatikong Skill") F("Skill Slot ", "Skill Slot ")
    F("Buff Type", "Uri ng Buff") F("Local Buff", "Buff sa Pwesto") F("Area Buff", "Buff sa Lugar") F("Weapon", "Sandata")
    F("Farm style", "Istilo ng Farm") F("Height above titan head (studs)", "Taas mula sa ulo ng titan (studs)") F("Fly speed", "Bilis ng lipad")
    F("Stats / Webhook", "Stats / Webhook") F("Settings / Config", "Settings / Config") F("Raid / Skill", "Raid / Skill")
    F("Family Roll", "Roll ng Family") F("General", "Pangkalahatan") F("Display", "Display") F("Utilities", "Mga Gamit")
    F("Auto Hide UI After Load", "Auto Itago ang UI Pagkatapos Mag-load") F("Account", "Account") F("Stats", "Stats")
    F("Gold", "Gold") F("Gems", "Gems") F("Mythical Perks", "Mythical Perks") F("Missions Played", "Mission na Nalaro")
    F("Dump Account Data (Copy)", "I-dump ang Data ng Account (Kopyahin)") F("Send Webhook Each Match", "Magpadala ng Webhook Bawat Laban")
    F("Hide Name", "Itago ang Pangalan") F("Ping on Drops", "Ping Kapag May Drop") F("Items to Ping", "Mga Item na I-ping")
    F("Discord Webhook URL", "Discord Webhook URL") F("Send Test", "Magpadala ng Test") F("Raid setup", "Setup ng Raid")
    F("Chests / Colossal / Eren", "Chest / Colossal / Eren") F("Requires Prestige ≥ 1 and Rank ≥ A-", "Kailangan ng Prestige ≥ 1 at Rank ≥ A-")
    F("Could not reload - run the script again", "Hindi ma-reload - patakbuhin muli ang script") F("Discord link copied", "Nakopya ang Discord link")
    F("Shadowbanned ✅", "Shadowbanned ✅") F("Not shadowbanned ❌", "Hindi shadowbanned ❌") F("Kaitun Controller", "Kontrol ng Kaitun")
    F("Kaitun Cycle", "Cycle ng Kaitun")
    F("Kaitun runs missions on Hardest when available, then falls back if the server rejects it.", "Inuuna ng Kaitun ang Hardest; kung tanggihan ng server, susubukan ang mas mababang antas.")
    F("Slot & Lobby", "Slot at Lobby") F("Stop at Families", "Huminto sa mga Family") F("Roll Delay (s)", "Pagitan ng Roll (s)")
    F("Test Roll Webhook", "I-test ang Roll Webhook") F("Match Type", "Uri ng Laban") F("Difficulty", "Kahirapan")
    F("Select Modifiers", "Pumili ng Modifier") F("Start Delay (s)", "Delay Bago Magsimula (s)") F("Walk Speed", "Bilis ng Lakad")
    F("Jump Power", "Lakas ng Talon") F("Movement", "Galaw") F("Menu Toggle", "Toggle ng Menu") F("Back to Step 1", "Bumalik sa Hakbang 1")
    F("Slot Status", "Status ng Slot") F("Farm", "Farm") F("Webhook", "Webhook") F("Refill", "Refill") F("Multi Hit", "Multi Hit")
    F("Map", "Mapa") F("Objective", "Layunin") F("Boss", "Boss") F("Slot", "Slot") F("Menu keybind", "Keybind ng Menu")
    F("Auto Hide UI", "Auto Itago ang UI") F("Roll Webhook", "Roll Webhook") F("Language", "Wika") F("Join Discord", "Sumali sa Discord")
    F("Check Shadow Ban", "Suriin ang Shadow Ban") F("Return Lobby", "Bumalik sa Lobby")

    -- Wave tab ---------------------------------------------------------------------------------------
    R("Wave", "Wave", "ウェーブ", "เวฟ", "Wave")
    R("Wave Map", "Bản đồ Wave", "Waveマップ", "แผนที่ Wave", "Mapa ng Wave")
    R("Auto Collect Crates (Wave)", "Tự nhặt crate (Wave)", "クレート自動回収 (Wave)", "เก็บ Crate อัตโนมัติ (Wave)", "Awtomatikong Kolektahin ang Crate (Wave)", "Auto nhặt crate (Wave)")
    R("Minimum Tier", "Tier tối thiểu", "最低ティア", "Tier ขั้นต่ำ", "Minimum na Tier", "Tier tối thiểu")
    R("Crate Fly Speed", "Tốc độ bay nhặt crate", "クレート回収の飛行速度", "ความเร็วบินเก็บ Crate", "Bilis ng Lipad sa Crate", "Tốc độ bay nhặt crate")
    R("Crate Pickup Mode", "Cách nhặt crate", "クレート回収方法", "วิธีเก็บ Crate", "Paraan ng Pagkuha ng Crate", "Cách nhặt crate")
    R("HQ Upgrades", "Nâng cấp HQ", "HQ強化", "อัปเกรด HQ", "Mga Upgrade ng HQ", "HQ upgrades")
    R("Auto HQ", "Tự nâng HQ", "HQ自動強化", "อัปเกรด HQ อัตโนมัติ", "Awtomatikong HQ")
    R("Refills per rest (0 = by wave)", "Refills mỗi lần nghỉ (0 = theo wave)", "休憩ごとのRefills (0 = Wave順)", "Refills ต่อช่วงพัก (0 = ตาม Wave)", "Refills bawat pahinga (0 = ayon sa wave)", "Refills mỗi lần nghỉ (0 = theo wave)")
    R("Auto Upgrade Gear (Wave)", "Tự nâng gear (Wave)", "Gear自動強化 (Wave)", "อัปเกรด Gear อัตโนมัติ (Wave)", "Awtomatikong Upgrade ng Gear (Wave)", "Auto nâng gear (Wave)")
    R("Auto Vote / Start Wave", "Tự vote / Bắt đầu Wave", "自動投票 / Wave開始", "โหวต / เริ่ม Wave อัตโนมัติ", "Awtomatikong Vote / Simulan ang Wave")
    R("Open NPC menu", "Mở menu NPC", "NPCメニューを開く", "เปิดเมนู NPC", "Buksan ang NPC menu")
    R("idle", "nghỉ", "待機中", "ว่าง", "naghihintay")
    R("Idle", "Chờ", "待機", "ว่าง", "Naghihintay")
    R("Fly", "Bay", "飛行", "บิน", "Lumipad")
    R("Tele", "Dịch chuyển", "テレポート", "วาร์ป", "Teleport")
    R("On-site", "Tại chỗ", "その場", "อยู่กับที่", "Sa pwesto")
    R("Hover", "Lơ lửng", "ホバー", "ลอยตัว", "Lumutang")
    R("Auto", "Tự động", "自動", "อัตโนมัติ", "Awtomatiko")
    R("Blade", "Kiếm", "ブレード", "ดาบ", "Blade", "Kiếm")
    R("Regen", "Hồi máu", "再生", "ฟื้นฟู", "Regen")
    R("Max", "Tối đa", "最大", "สูงสุด", "Pinakamataas")
    R("Replenish", "Bổ sung", "補充", "เติมเต็ม", "Replenish")
    R("Refills", "Nạp lại", "補給", "เติมของ", "Mga Refill")
    R("Revive", "Hồi sinh", "蘇生", "ชุบชีวิต", "Revive")
    R("Upgrade", "Nâng cấp", "強化", "อัปเกรด", "Upgrade")
    R("Equipment", "Trang bị", "装備", "อุปกรณ์", "Kagamitan")
    R("Market", "Chợ", "マーケット", "ตลาด", "Palengke")
    R("Blessing", "Ban phước", "祝福", "พร", "Pagpapala")
    R("Injury", "Chấn thương", "負傷", "บาดเจ็บ", "Pinsala")
    R("Skills", "Kỹ năng", "スキル", "สกิล", "Mga Skill")
    R("Common", "Phổ thông", "コモン", "ธรรมดา", "Karaniwan")
    R("Uncommon", "Ít gặp", "アンコモン", "ไม่ธรรมดา", "Hindi Karaniwan")
    R("Rare", "Hiếm", "レア", "หายาก", "Bihira")
    R("Epic", "Sử thi", "エピック", "มหากาพย์", "Epic")
    R("Legendary", "Huyền thoại", "レジェンダリー", "ตำนาน", "Alamat")
    R("Mythical", "Thần thoại", "ミシカル", "เทพนิยาย", "Mythical")

    -- Start tab / Raid / dropdown ---------------------------------------------------------------------
    R("Missions", "Nhiệm vụ", "ミッション", "ภารกิจ", "Mga Mission")
    R("Raids", "Raid", "レイド", "เรด", "Mga Raid")
    R("Waves", "Wave", "ウェーブ", "เวฟ", "Mga Wave")
    R("Mission", "Nhiệm vụ", "ミッション", "ภารกิจ", "Mission")
    R("All Raid Modifiers", "Tất cả Modifier Raid", "全Raid Modifier", "Modifier Raid ทั้งหมด", "Lahat ng Raid Modifier")
    R("Select Raid Modifiers", "Chọn Modifier Raid", "Raid Modifierを選択", "เลือก Modifier Raid", "Pumili ng Raid Modifier")
    R("All Wave Modifiers", "Tất cả Modifier Wave", "全Wave Modifier", "Modifier Wave ทั้งหมด", "Lahat ng Wave Modifier")
    R("Select Wave Modifiers", "Chọn Modifier Wave", "Wave Modifierを選択", "เลือก Modifier Wave", "Pumili ng Wave Modifier")
    R("Gear Rank", "Hạng Gear", "Gearランク", "แรงก์ Gear", "Rank ng Gear")
    R("Detecting...", "Đang dò...", "検出中...", "กำลังตรวจหา...", "Hinahanap...")
    R("Unknown", "Không rõ", "不明", "ไม่ทราบ", "Hindi alam")
    R("Skirmish", "Giao tranh", "小競り合い", "ปะทะ", "Labanan")
    R("Breach", "Đột phá", "突破", "ฝ่าด่าน", "Pagbasag")
    R("Protect", "Bảo vệ", "防衛", "ปกป้อง", "Protektahan")
    R("Escort", "Hộ tống", "護衛", "คุ้มกัน", "Ihatid")
    R("Guard", "Canh gác", "警備", "เฝ้ายาม", "Bantayan")
    R("Defend", "Phòng thủ", "防御", "ป้องกัน", "Ipagtanggol")
    R("Stall", "Cầm chân", "足止め", "ถ่วงเวลา", "Patagalin")
    R("Random", "Ngẫu nhiên", "ランダム", "สุ่ม", "Random")
    R("Easy", "Dễ", "イージー", "ง่าย", "Madali")
    R("Normal", "Bình thường", "ノーマル", "ปกติ", "Normal")
    R("Hard", "Khó", "ハード", "ยาก", "Mahirap")
    R("Severe", "Nghiêm trọng", "シビア", "รุนแรง", "Matindi")
    R("Aberrant", "Dị thể", "アベラント", "แอเบอร์แรนท์", "Aberrant")
    R("Hardest", "Khó nhất", "最難関", "ยากที่สุด", "Pinakamahirap")
    R("Freedom", "Freedom", "フリーダム", "ฟรีดอม", "Freedom")
    R("No Perks", "Không Perk", "パークなし", "ไม่มี Perk", "Walang Perk")
    R("No Skills", "Không Skill", "スキルなし", "ไม่มี Skill", "Walang Skill")
    R("No Memories", "Không Memory", "メモリーなし", "ไม่มี Memory", "Walang Memory")
    R("Nightmare", "Ác mộng", "ナイトメア", "ฝันร้าย", "Bangungot")
    R("Oddball", "Kỳ quặc", "オッドボール", "ประหลาด", "Kakaiba")
    R("Injury Prone", "Dễ bị thương", "負傷しやすい", "บาดเจ็บง่าย", "Madaling Masugatan")
    R("Chronic Injuries", "Chấn thương mãn tính", "慢性的な負傷", "บาดเจ็บเรื้อรัง", "Talamak na Pinsala")
    R("Fog", "Sương mù", "霧", "หมอก", "Hamog")
    R("Glass Cannon", "Pháo thủy tinh", "ガラスの大砲", "ปืนใหญ่แก้ว", "Glass Cannon")
    R("Time Trial", "Đua thời gian", "タイムトライアル", "ไทม์ไทรอัล", "Time Trial")
    R("Fatigue", "Mệt mỏi", "疲労", "ความเหนื่อยล้า", "Pagod")
    R("Evolution", "Tiến hóa", "進化", "วิวัฒนาการ", "Ebolusyon")
    R("Boring", "Nhàm chán", "退屈", "น่าเบื่อ", "Nakakabagot")
    R("Simple", "Đơn giản", "シンプル", "เรียบง่าย", "Simple")
    R("Primitive", "Nguyên thủy", "原始的", "ดั้งเดิม", "Primitive")
    R("Inflation", "Lạm phát", "インフレ", "เงินเฟ้อ", "Implasyon")
    R("Merchant's Greed", "Lòng tham thương nhân", "商人の強欲", "ความโลภของพ่อค้า", "Kasakiman ng Mangangalakal")
    R("Unworthy", "Bất xứng", "無価値", "ไม่คู่ควร", "Hindi Karapat-dapat")
    R("Shortage", "Thiếu hụt", "不足", "ขาดแคลน", "Kakulangan")
    R("Juggernaut", "Juggernaut", "ジャガーノート", "จักกะนอต", "Juggernaut")
    R("Tipping Point", "Điểm bùng phát", "転換点", "จุดเปลี่ยน", "Punto ng Pagbabago")
    R("Free", "Miễn phí", "無料", "ฟรี", "Libre")
    R("Premium", "Premium", "プレミアム", "พรีเมียม", "Premium")
    R("Luck", "May mắn", "運", "โชค", "Swerte")
    R("EXP", "EXP", "EXP", "EXP", "EXP")
    R("Boost", "Tăng", "ブースト", "บูสต์", "Boost")

    -- Raid / Skill / Cannon ---------------------------------------------------------------------------
    R("Awakening", "Thức tỉnh", "覚醒", "ปลุกพลัง", "Paggising")
    R("Auto adjust cooldown (read HUD)", "Tự chỉnh cooldown (đọc HUD)", "クールダウン自動調整 (HUD読み取り)", "ปรับคูลดาวน์อัตโนมัติ (อ่าน HUD)", "Awtomatikong ayusin ang cooldown (basahin ang HUD)", "Tự chỉnh cooldown (đọc HUD)")
    R("Skill: height above titan head (studs)", "Skill: cao hơn đầu titan (stud)", "スキル: ティタンの頭からの高さ (stud)", "สกิล: สูงกว่าหัวไททัน (stud)", "Skill: taas mula sa ulo ng titan (studs)", "Skill: cao hơn đầu titan (stud)")
    R("cooldown (s)", "hồi chiêu (giây)", "クールダウン (秒)", "คูลดาวน์ (วินาที)", "cooldown (s)")
    R("Cannon", "Pháo", "大砲", "ปืนใหญ่", "Kanyon")
    R("Defend Eren", "Thủ Eren", "エレン防衛", "ป้องกัน Eren", "Ipagtanggol si Eren")
    R("Off", "Tắt", "オフ", "ปิด", "Naka-off", "Tắt")
    R("Waiting for Colossal", "Đang đợi Colossal", "Colossalを待機中", "กำลังรอ Colossal", "Naghihintay sa Colossal")
    R("Phase 2: kill Colossal", "Phase 2: hạ Colossal", "フェーズ2: Colossal討伐", "เฟส 2: กำจัด Colossal", "Phase 2: patayin ang Colossal")
    R("Cannon not found", "Không thấy pháo", "大砲が見つかりません", "ไม่พบปืนใหญ่", "Walang nakitang kanyon")
    R("POST remote missing", "Thiếu remote POST", "POSTリモートなし", "ไม่พบ POST remote", "Walang POST remote")
    R("Thunder: out of spears, refilling", "Thunder: hết spear, đi nạp", "Thunder: スピア切れ、補給中", "Thunder: Spear หมด กำลังไปเติม", "Thunder: ubos na ang spear, magre-refill", "Thunder: hết spear, đi nạp")
    R("Thunder: refilling spears", "Thunder: đang nạp spear", "Thunder: スピア補給中", "Thunder: กำลังเติม Spear", "Thunder: nagre-refill ng spear", "Thunder: đang nạp spear")
    R("Thunder: cannon resting (skill / thunder / refill)", "Thunder: pháo nghỉ (skill / thunder / nạp)", "Thunder: 大砲休止 (スキル / サンダー / 補給)", "Thunder: ปืนใหญ่พัก (สกิล / thunder / เติม)", "Thunder: nagpapahinga ang kanyon (skill / thunder / refill)", "Thunder: pháo nghỉ (skill / thunder / nạp)")
    R("Thunder: waiting for skill, then mounting cannon", "Thunder: đợi skill xong rồi lên pháo", "Thunder: スキル終了後に大砲へ", "Thunder: รอสกิลเสร็จแล้วขึ้นปืนใหญ่", "Thunder: hinihintay ang skill bago sumakay sa kanyon", "Thunder: đợi skill xong rồi lên pháo")
    R("Thunder: firing cannon + exploding spears", "Thunder: bắn pháo + nổ spear", "Thunder: 大砲発射 + スピア爆発", "Thunder: ยิงปืนใหญ่ + ระเบิด Spear", "Thunder: nagpapaputok ng kanyon + sumasabog na spear", "Thunder: bắn pháo + nổ spear")
    R("Eren has titans: cannon resting, auto farm off, slaying titans", "Eren có titan: pháo nghỉ, auto farm tắt, chém hết titan", "エレンにティタン接近: 大砲休止、自動ファームOFF、討伐中", "Eren มีไททัน: ปืนใหญ่พัก ปิด auto farm กำลังฆ่าไททัน", "May titan kay Eren: pahinga ang kanyon, naka-off ang auto farm, pinapatay ang titan", "Eren có titan: pháo nghỉ, auto farm tắt, chém hết titan")
    R("Slashing", "Đang chém", "斬撃中", "กำลังฟัน", "Nagsa-slash", "Chém")
    R("Waiting to fire", "Chờ giờ bắn", "発射待ち", "รอเวลายิง", "Naghihintay bago magpaputok", "Chờ giờ bắn")
    R("Waiting for cannon release", "Chờ pháo nhả", "大砲の解放待ち", "รอปืนใหญ่ปล่อย", "Naghihintay sa paglabas ng kanyon", "Chờ pháo nhả")
    R("Firing at Colossal", "Đang bắn Colossal", "Colossalを砲撃中", "กำลังยิง Colossal", "Pinapaputukan ang Colossal", "Đang bắn Colossal")

    -- Kaitun -----------------------------------------------------------------------------------------
    R("Kaitun tries Freedom first, then Hardest and lower ranks if the server rejects it.", "Kaitun thử Freedom trước, nếu server từ chối thì xuống Hardest và các mức thấp hơn.", "KaitunはまずFreedomを試し、サーバーが拒否した場合はHardestと下位難易度を試します。", "Kaitun ลอง Freedom ก่อน หากเซิร์ฟเวอร์ปฏิเสธจะลอง Hardest และระดับที่ต่ำลง", "Susubukan muna ng Kaitun ang Freedom, tapos Hardest at mas mababang antas kung tanggihan ng server.")
    R("Enabled - preparing lobby cycle", "Đã bật - đang chuẩn bị chu kỳ lobby", "有効 - ロビーサイクルを準備中", "เปิดแล้ว - กำลังเตรียมรอบ Lobby", "Naka-on - inihahanda ang lobby cycle")
    R("Disabled", "Đã tắt", "無効", "ปิดอยู่", "Naka-off")
    R("complete", "hoàn thành", "完了", "เสร็จสิ้น", "tapos na")
    R("Bonus map:", "Map thưởng:", "ボーナスマップ:", "แมพโบนัส:", "Bonus map:")
    R("No bonus map detected - using selected map", "Không thấy map thưởng - dùng map đã chọn", "ボーナスマップなし - 選択したマップを使用", "ไม่พบแมพโบนัส - ใช้แมพที่เลือก", "Walang nakitang bonus map - gagamitin ang napiling mapa")
    R("Created", "Đã tạo", "作成済み", "สร้างแล้ว", "Nagawa")
    R("Prestige 1+ / Rank S-: starting Thunder Spear quests", "Prestige 1+ / Rank S-: bắt đầu nhiệm vụ Thunder Spear", "Prestige 1+ / Rank S-: サンダースピアのクエスト開始", "Prestige 1+ / Rank S-: เริ่มเควสต์ Thunder Spear", "Prestige 1+ / Rank S-: sinisimulan ang Thunder Spear quests")
    R("Completed: Prestige 5 + Rank S-", "Hoàn tất: Prestige 5 + Rank S-", "完了: Prestige 5 + Rank S-", "เสร็จสิ้น: Prestige 5 + Rank S-", "Tapos na: Prestige 5 + Rank S-")
    R("Gear rank S- reached - upgrade disabled", "Gear đạt rank S- - đã tắt nâng cấp", "GearランクS-に到達 - 強化を停止", "Gear ถึงแรงก์ S- แล้ว - ปิดการอัปเกรด", "Naabot ang Gear rank S- - naka-off ang upgrade")
    R("Rank not detected - upgrade paused", "Không đọc được rank - tạm dừng nâng cấp", "ランクを検出できません - 強化を一時停止", "ตรวจไม่พบแรงก์ - หยุดอัปเกรดชั่วคราว", "Hindi makita ang rank - naka-pause ang upgrade")
    R("Not enough Gold - farming one mission before retry", "Không đủ Gold - farm 1 nhiệm vụ rồi thử lại", "ゴールド不足 - 1ミッション周回後に再試行", "Gold ไม่พอ - ฟาร์ม 1 ภารกิจแล้วลองใหม่", "Kulang ang Gold - mag-farm muna ng isang mission bago ulitin")
    R("Gear check complete - starting next cycle", "Kiểm tra Gear xong - bắt đầu chu kỳ mới", "Gearチェック完了 - 次のサイクルを開始", "ตรวจ Gear เสร็จ - เริ่มรอบถัดไป", "Tapos na ang Gear check - sisimulan ang susunod na cycle")
    R("Thunder Spear quest complete - resumed mission farming", "Xong nhiệm vụ Thunder Spear - tiếp tục farm mission", "サンダースピアのクエスト完了 - ミッション周回を再開", "เควสต์ Thunder Spear เสร็จ - กลับไปฟาร์มภารกิจ", "Tapos na ang Thunder Spear quest - ipinagpatuloy ang mission farming")
    R("Weapon & Skill Tree", "Vũ khí & Cây kỹ năng", "武器 & スキルツリー", "อาวุธ & สกิลทรี", "Sandata at Skill Tree")
    R("Auto Equip Blade", "Tự trang bị Kiếm", "ブレード自動装備", "สวมดาบอัตโนมัติ", "Awtomatikong Magsuot ng Blade")
    R("Auto Equip Thunder Spears", "Tự trang bị Thunder Spear", "サンダースピア自動装備", "สวม Thunder Spear อัตโนมัติ", "Awtomatikong Magsuot ng Thunder Spears")
    R("Auto Upgrade Skills", "Tự nâng kỹ năng", "スキル自動強化", "อัปเกรดสกิลอัตโนมัติ", "Awtomatikong Upgrade ng Skills")
    R("Skill Tree: Left", "Cây kỹ năng: Trái", "スキルツリー: 左", "สกิลทรี: ซ้าย", "Skill Tree: Kaliwa")
    R("Skill Tree: Middle", "Cây kỹ năng: Giữa", "スキルツリー: 中央", "สกิลทรี: กลาง", "Skill Tree: Gitna")
    R("Skill Tree: Right", "Cây kỹ năng: Phải", "スキルツリー: 右", "สกิลทรี: ขวา", "Skill Tree: Kanan")
    R("Skill Tree", "Cây kỹ năng", "スキルツリー", "สกิลทรี", "Skill Tree")
    R("Left Path", "Nhánh trái", "左ルート", "เส้นทางซ้าย", "Kaliwang Landas")
    R("Middle Path", "Nhánh giữa", "中央ルート", "เส้นทางกลาง", "Gitnang Landas")
    R("Right Path", "Nhánh phải", "右ルート", "เส้นทางขวา", "Kanang Landas")
    R("Left Priority", "Ưu tiên trái", "左の優先度", "ลำดับซ้าย", "Prayoridad ng Kaliwa")
    R("Middle Priority", "Ưu tiên giữa", "中央の優先度", "ลำดับกลาง", "Prayoridad ng Gitna")
    R("Right Priority", "Ưu tiên phải", "右の優先度", "ลำดับขวา", "Prayoridad ng Kanan")
    R("No path enabled", "Chưa bật nhánh nào", "有効なルートなし", "ไม่ได้เปิดเส้นทาง", "Walang naka-on na landas")
    R("min gold", "vàng tối thiểu", "最低ゴールド", "ทองขั้นต่ำ", "minimum na gold", "vàng tối thiểu")
    R("stop at Rank", "dừng ở Rank", "ランクで停止", "หยุดที่แรงก์", "huminto sa Rank", "dừng ở Rank")
    R("stops when Gear reaches", "dừng khi Gear đạt", "Gear到達で停止:", "หยุดเมื่อ Gear ถึง", "hihinto kapag naabot ng Gear ang", "dừng khi Gear đạt")

    -- Stats / Roll / Thunder quest / Wave log (chuỗi động) -------------------------------------------------
    R("Titan: scanning...", "Titan: đang quét...", "Titan: スキャン中...", "Titan: กำลังสแกน...", "Titan: nag-i-scan...", "Titan: đang quét...")
    R("Session", "Phiên", "セッション", "เซสชัน", "Session", "Phiên")
    R("Durability", "Độ bền", "耐久", "ความทนทาน", "Tibay", "Bền")
    R("Not started", "Chưa bắt đầu", "未開始", "ยังไม่เริ่ม", "Hindi pa nagsisimula", "Chưa bắt đầu")
    R("Rolled", "Đã roll", "ロール済み", "สุ่มแล้ว", "Na-roll", "Đã roll")
    R("waiting...", "đang chờ...", "待機中...", "กำลังรอ...", "naghihintay...", "đang chờ...")
    R("ROLL button not found - open the Family screen", "Không thấy nút ROLL - mở màn hình Family", "ROLLボタンが見つかりません - Family画面を開いてください", "ไม่พบปุ่ม ROLL - เปิดหน้า Family", "Walang nakitang ROLL button - buksan ang Family screen", "Không thấy nút ROLL - mở màn hình Family")
    R("Reset to step 1", "Đã reset về bước 1", "ステップ1にリセットしました", "รีเซ็ตกลับไปขั้นตอน 1 แล้ว", "Na-reset sa Hakbang 1", "Đã reset về bước 1")
    R("waiting for health bar", "chờ thanh máu", "HPバー待機中", "รอแถบเลือด", "naghihintay sa health bar", "chờ thanh máu")
    R("farming titans", "farm chém titan", "ティタン周回中", "กำลังฟาร์มไททัน", "nagfa-farm ng titan", "farm chém titan")
    R("looking for zone", "đang tìm vùng", "ゾーンを探索中", "กำลังหาโซน", "naghahanap ng zone", "đang tìm vùng")
    R("Lobby: creating map for step", "Lobby: tạo map bước", "Lobby: ステップ用マップを作成", "Lobby: สร้างแมพขั้นตอนที่", "Lobby: gumagawa ng mapa para sa hakbang", "Lobby: tạo map bước")
    R("position", "vị trí", "位置", "ตำแหน่ง", "posisyon", "vị trí")
    R("- resting, upgrading HQ first", "- đang nghỉ, nâng HQ trước", "- 休憩中、先にHQ強化", "- กำลังพัก อัปเกรด HQ ก่อน", "- nagpapahinga, upgrade muna ng HQ", "- đang nghỉ, nâng HQ trước")
    R("Teleported to HQ center", "Đã tele về giữa HQ", "HQ中央へテレポート済み", "วาร์ปกลับกลาง HQ แล้ว", "Nag-teleport sa gitna ng HQ", "Đã tele về giữa HQ")
    R("Crate: collected, teleported to Zones.Skills", "Crate: nhặt xong, đã tele tới Zones.Skills", "Crate: 回収完了、Zones.Skillsへテレポート", "Crate: เก็บเสร็จ วาร์ปไป Zones.Skills แล้ว", "Crate: nakolekta na, nag-teleport sa Zones.Skills", "Crate: nhặt xong, đã tele tới Zones.Skills")
    R("not enough gold", "không đủ vàng", "ゴールド不足", "ทองไม่พอ", "kulang ang gold", "không đủ vàng")
    R("out of gold - stop upgrading in later waves", "hết vàng - dừng nâng các wave sau", "ゴールド切れ - 以降のWaveでは強化しない", "ทองหมด - หยุดอัปเกรดใน Wave ถัดไป", "ubos na ang gold - titigil sa pag-upgrade sa susunod na wave", "hết vàng - dừng nâng các wave sau")
    R("HQ / gear session stuck over 75s: releasing flags, resuming farm", "Phiên HQ / gear kẹt quá 75s: thả cờ, trả farm", "HQ / Gearセッションが75秒超で停止: フラグ解除してファーム再開", "เซสชัน HQ / gear ค้างเกิน 75 วินาที: ปล่อยแฟล็ก กลับไปฟาร์ม", "Na-stuck ang HQ / gear session ng higit 75s: inalis ang flag, balik sa farm", "Phiên HQ / gear kẹt quá 75s: thả cờ, trả farm")

    -- nạp vào từ điển ----------------------------------------------------------------------------------
    local LANG_CODES = { "vi", "ja", "th", "fil" }
    DICT.fil = DICT.fil or {}
    for en, tr in pairs(FIL_OLD) do DICT.fil[en] = tr end
    for _, row in ipairs(EXTRA) do
        local en = row[1]
        for i, code in ipairs(LANG_CODES) do
            local tr = row[i + 1]
            if type(tr) == "string" and tr ~= "" then
                DICT[code] = DICT[code] or {}
                DICT[code][en] = tr
            end
        end
        if type(row[6]) == "string" and row[6] ~= "" and row[6] ~= en then CANON[row[6]] = en end
    end

    -- dịch chuỗi động: thay cụm từ dài nhất trước (kể cả cụm tiếng Việt gốc -> ngôn ngữ đích), có kiểm tra biên từ ASCII
    local looseMemo, looseMemoN, phraseCache = {}, 0, {}
    local function isAlnum(b) return b ~= nil and ((b >= 48 and b <= 57) or (b >= 65 and b <= 90) or (b >= 97 and b <= 122)) end
    local function buildPhrases(code)
        local map = {}
        if code ~= "en" then
            for en, tr in pairs(DICT[code] or {}) do
                if type(en) == "string" and #en >= 3 and type(tr) == "string" then map[en] = tr end
            end
        end
        for src, en in pairs(CANON) do
            if type(src) == "string" and #src >= 3 and src ~= en then
                local tr
                if code == "en" then tr = en
                else tr = (DICT[code] and DICT[code][en]) or (code == "vi" and src) or en end
                map[src] = tr
            end
        end
        local buckets = {}
        for k in pairs(map) do
            local b = k:byte(1)
            buckets[b] = buckets[b] or {}
            table.insert(buckets[b], k)
        end
        for _, list in pairs(buckets) do table.sort(list, function(a, b) return #a > #b end) end
        return { map = map, buckets = buckets }
    end
    local function loose(text, code)
        if type(text) ~= "string" or #text == 0 or #text > 260 then return text end
        if code == "en" and not text:find("[\128-\255]") then return text end
        local mk = code .. "\0" .. text
        local hit = looseMemo[mk]
        if hit then return hit end
        local P = phraseCache[code]
        if not P then P = buildPhrases(code); phraseCache[code] = P end
        local out, i, n, changed = {}, 1, #text, false
        while i <= n do
            local list = P.buckets[text:byte(i)]
            local matched
            if list then
                local prevB = (i > 1) and text:byte(i - 1) or nil
                for _, k in ipairs(list) do
                    local kl = #k
                    if i + kl - 1 <= n and text:sub(i, i + kl - 1) == k
                        and not (isAlnum(k:byte(1)) and isAlnum(prevB))
                        and not (isAlnum(k:byte(kl)) and isAlnum(text:byte(i + kl))) then
                        matched = k
                        break
                    end
                end
            end
            if matched then
                out[#out + 1] = P.map[matched]
                i = i + #matched
                changed = true
            else
                out[#out + 1] = text:sub(i, i)
                i = i + 1
            end
        end
        local res = changed and table.concat(out) or text
        if looseMemoN > 3000 then looseMemo, looseMemoN = {}, 0 end
        looseMemo[mk] = res
        looseMemoN = looseMemoN + 1
        return res
    end
    Mode.looseT = loose
    Mode.clearLangCache = function() looseMemo, looseMemoN = {}, 0 end
    local function canonical(text)
        if type(text) ~= "string" then return text end
        if CANON[text] then return CANON[text] end
        for code, dict in pairs(DICT) do
            for key, value in pairs(dict) do
                local base = CANON[key] or key
                if value == text then return base end
            end
        end
        -- Dynamic labels such as "Skill Slot 1" and "Level: 42" keep their suffix.
        local bestKey, bestBase = nil, nil
        for code, dict in pairs(DICT) do
            for key, value in pairs(dict) do
                if type(value) == "string" and #value >= 4 and text:sub(1, #value) == value then
                    if not bestKey or #value > #bestKey then bestKey, bestBase = value, CANON[key] or key end
                end
            end
        end
        if bestKey then return bestBase .. text:sub(#bestKey + 1) end
        for key, base in pairs(CANON) do
            if #key >= 4 and text:sub(1, #key) == key then
                if not bestKey or #key > #bestKey then bestKey, bestBase = key, base end
            end
        end
        if bestKey then return bestBase .. text:sub(#bestKey + 1) end
        return text
    end
    Mode.canonicalText = canonical
    Mode.T = function(value)
        local key = canonical(tostring(value or ""))
        local code = Mode.langCode
        if code ~= "en" then
            local hit = (DICT[code] or {})[key]
            if hit then return hit end
        end
        return (Mode.looseT and Mode.looseT(key, code)) or key
    end
    Mode.langSet = function(name)
        for c, n in pairs(Mode.langNames) do
            if n == name then
                pcall(function()
                    if writefile then
                        if makefolder and isfolder and not isfolder("DxZHub") then makefolder("DxZHub") end
                        writefile(LANG_FILE, c)
                    end
                end)
                return c
            end
        end
        return nil
    end

    -- Smooth Hub-style source tracking: remember each label's canonical text once,
    -- observe future Text changes, and never translate an already-translated string as a new source.
    local trackedText = setmetatable({}, { __mode = "k" })
    local applyingText = false
    local textRoot, textRootConnection
    local function isUiText(obj)
        return obj and (obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox"))
    end
    local function refreshTracked(obj)
        local rec = trackedText[obj]
        if not rec then return end
        local current = obj.Text
        if current ~= rec.shown then rec.source = canonical(current) end
        local target = Mode.T(rec.source)
        rec.shown = target
        if current ~= target then
            applyingText = true
            pcall(function() obj.Text = target end)
            applyingText = false
        end
    end
    local function trackText(obj)
        if not isUiText(obj) or trackedText[obj] then return end
        local source = canonical(obj.Text)
        local rec = { source = source, shown = obj.Text }
        trackedText[obj] = rec
        obj:GetPropertyChangedSignal("Text"):Connect(function()
            if applyingText then return end
            refreshTracked(obj)
        end)
        if Mode.langCode ~= "en" then refreshTracked(obj) end
    end
    local function attachTextRoot()
        local root = Library and (Library.ScreenGui or Library.GUI)
        if not root then return end
        if root:IsA("ScreenGui") then textRoot = root else
            local ok, gui = pcall(function() return root:FindFirstAncestorOfClass("ScreenGui") end)
            textRoot = (ok and gui) or root
        end
        if textRootConnection then textRootConnection:Disconnect() end
        textRootConnection = textRoot.DescendantAdded:Connect(function(obj)
            if isUiText(obj) then task.defer(trackText, obj) end
        end)
        for _, obj in ipairs(textRoot:GetDescendants()) do if isUiText(obj) then trackText(obj) end end
    end
    Mode.applyLanguage = function()
        if Mode.clearLangCache then Mode.clearLangCache() end
        attachTextRoot()
        for obj in pairs(trackedText) do if obj and obj.Parent then refreshTracked(obj) end end
    end
    task.defer(attachTextRoot)
	-- điều khiển đã ẩn khỏi UI: vẫn giữ giá trị mặc định để logic cũ đọc được
	Mode.stubObj = function(v)
		local o = { Value = v, Visible = false }
		function o:SetValue(x) self.Value = x end
		function o:OnChanged(f) end
		function o:SetVisible() end
		function o:SetValues() end
		function o:SetText() end
		return o
	end
	Mode.stubT = function(idx, v) Library.Toggles[idx] = Mode.stubObj(v) end
	Mode.stubO = function(idx, v) Library.Options[idx] = Mode.stubObj(v) end

	-- giữ con titan cuối cùng cho tới khi đủ thời gian (Đánh đủ thời gian mới kết thúc)
	Mode.holdLastTitan = function()
		local c = Mode._hlt
		if c and os.clock() - c.t < 0.25 then return c.v end
		local hold = false
		if Mode.tog("MinFightToggle", false) then
			local folder = workspace:FindFirstChild("Titans")
			local alive = 0
			if folder then
				for _, m in ipairs(folder:GetChildren()) do
					local hum = m:FindFirstChildOfClass("Humanoid")
					if hum and hum.Health > 0 then alive += 1 end
				end
			end
			if alive == 0 then
				Mode.fightStart = nil
			else
				Mode.fightStart = Mode.fightStart or os.clock()
				if alive <= 1 then hold = os.clock() - Mode.fightStart < Mode.opt("MinFightSecs", 60) end
			end
		else
			Mode.fightStart = nil
		end
		Mode._hlt = { t = os.clock(), v = hold }
		return hold
	end

	-- buff diện rộng: tới chỗ đông titan nhất (hoặc boss), dùng skill, rồi quay lại chỗ cũ
	Mode.areaGo = function()
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local folder = workspace:FindFirstChild("Titans")
		if not (root and folder) then return nil end
		local pts, bossPos = {}, nil
		for _, m in ipairs(folder:GetChildren()) do
			local hum = m:FindFirstChildOfClass("Humanoid")
			local r = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
			if hum and hum.Health > 0 and r then
				local hd = m:FindFirstChild(Config.HeadName)
				local topY = (hd and hd:IsA("BasePart") and hd.Position.Y) or r.Position.Y
				pts[#pts + 1] = { p = r.Position, y = topY }
				local n = m.Name:lower()
				if not bossPos and (n:find("colossal") or n:find("armored") or n:find("female") or n:find("attack")
					or n:find("beast") or n:find("founding") or n:find("jaw") or n:find("cart") or n:find("boss")) then
					bossPos = r.Position
				end
			end
		end
		-- đích: boss, không có boss thì chỗ đông titan nhất
		local target = nil -- chỗ đông titan nhất (không ưu tiên boss)
		if not target then
			local best = 0
			for _, a in ipairs(pts) do
				local c = 0
				for _, b2 in ipairs(pts) do if (a.p - b2.p).Magnitude <= 120 then c += 1 end end
				if c > best then best, target = c, a.p end
			end
		end
		if not target then return nil end
		-- độ cao: đầu titan cao nhất quanh khu vực đó + SkillHeight (luôn cao hơn đầu titan)
		local topY = -math.huge
		for _, a in ipairs(pts) do
			if (Vector3.new(a.p.X, 0, a.p.Z) - Vector3.new(target.X, 0, target.Z)).Magnitude <= 120 and a.y > topY then topY = a.y end
		end
		if topY == -math.huge then topY = target.Y end
		local up = tonumber(Mode.opt and Mode.opt("SkillHeight", 100)) or 100
		local back = { cf = root.CFrame }
		Mode.skillTravel, Mode.skillTravelAt = true, os.clock()
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.new(target.X, topY + up, target.Z) * (root.CFrame - root.CFrame.Position)
		-- đứng yên tại chỗ này tới khi dùng skill xong (không rơi)
		Mode.skillHoldCF, Mode.skillHoldAt = root.CFrame, os.clock()
		if not Mode.skillHoldConn then
			Mode.skillHoldConn = RunService.Heartbeat:Connect(function()
				local cf = Mode.skillHoldCF
				if not cf then return end
				if os.clock() - (Mode.skillHoldAt or 0) > 3 then Mode.skillHoldCF = nil return end
				local c2 = player.Character
				local r2 = c2 and c2:FindFirstChild("HumanoidRootPart")
				if r2 then r2.AssemblyLinearVelocity = Vector3.zero r2.CFrame = cf end
			end)
		end
		return back
	end
	-- tới nơi: KHÔNG dựng tấm dưới chân nữa; nhân vật vẫn bị ghim đứng yên trên không (noclip bật) tới khi dùng skill xong
	Mode.areaDrop = function()
		Mode.skillHoldAt, Mode.skillTravelAt = os.clock(), os.clock()
	end
	Mode.areaBack = function(back)
		Mode.skillHoldCF = nil
		if Mode.skillPad then pcall(function() Mode.skillPad:Destroy() end) Mode.skillPad = nil end
		Mode.noclipOff = false
		Mode.noclipUntil = os.clock() + 1.5
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and back then
			-- chỉnh lại đúng độ cao hơn đầu titan rồi chém tiếp (vòng farm bay vòng lại ngay khi mở khóa)
			local top = Mode.titanTopY and Mode.titanTopY()
			local p = back.cf.Position
			local y = top and (top + Mode.farmHeight()) or p.Y
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = CFrame.new(p.X, y, p.Z) * (back.cf - p)
		end
		Mode.farmOrbit, Mode.idleY = nil, nil
		Mode.skillTravel = false
	end

	-- ping webhook theo loại đồ đã chọn (rỗng = ping mọi đồ hiếm như cũ)
	Mode.shouldPing = function(lvl, special, items)
		if not Mode.tog("WebhookPing", false) then return false end
		local sel = Library.Options.WebhookPingItems and Library.Options.WebhookPingItems.Value
		if type(sel) ~= "table" or next(sel) == nil then return lvl >= 2 end
		for _, sp in ipairs(special or {}) do
			local k = tostring(sp.kind)
			if sel.Divine and k:find("divine", 1, true) then return true end
			if sel.Mythical and k:find("mythical", 1, true) then return true end
			if sel.Legendary and k:find("legendary", 1, true) then return true end
		end
		for _, line in ipairs(items or {}) do
			local low = tostring(line):lower()
			if sel.Scroll and low:find("scroll", 1, true) then return true end
			if sel.Serum and low:find("serum", 1, true) then return true end
		end
		return false
	end
end

local Tabs = {
	Main = Window:AddTab(Mode.T("Auto Farm"), "house"),
	Start = Window:AddTab(Mode.T("Auto Start"), "play"),
	Kaitun = Window:AddTab(Mode.T("Kaitun"), "star"),
	Pres = Window:AddTab(Mode.T("Auto Prestige"), "crown"),
	Raid = Window:AddTab(Mode.T("Raid / Skill"), "shield"),
	Wave = Window:AddTab("Wave", "waves"),
	Stats = Window:AddTab(Mode.T("Stats / Webhook"), "activity"),
	Roll = Window:AddTab(Mode.T("Family Roll"), "shuffle"),
	Settings = Window:AddTab(Mode.T("Settings / Config"), "settings"),
}
Tabs.Webhook = Tabs.Stats   -- code cũ dùng Tabs.Webhook / Tabs.Config
Tabs.Config = Tabs.Settings

local function setVis(obj, v)
	if not obj then return end
	if type(obj.SetVisible) == "function" then
		pcall(obj.SetVisible, obj, v)
	else
		pcall(function() obj.Visible = v end)
	end
end

do -- UI controls: scope local group references to avoid executor register overflow
local FarmGroup = Tabs.Main:AddLeftGroupbox(Mode.T("Farm"))
local FinishGroup = Tabs.Main:AddRightGroupbox(Mode.T("Auto Skip / Finish"))
local UtilGroup = Tabs.Main:AddRightGroupbox(Mode.T("Utilities"))
Mode.UtilGroup = UtilGroup
do
	local statsGroup = Tabs.Stats:AddLeftGroupbox(Mode.T("Stats"))
	TitanLabel = statsGroup:AddLabel("Titan: đang quét...", true)
	SessionLabel = statsGroup:AddLabel("Phiên: 0 màn | 0 titan", true)
	GearLabel = statsGroup:AddLabel("HP: -- | Kiếm: -- | Bền: -- | Gas: --", true)
	local acc = Tabs.Stats:AddLeftGroupbox(Mode.T("Account"))
	Mode.StatLabels = {}
	Mode.StatOrder = { "Level", "Prestige", "Gold", "Gems", "Scroll", "Mythical Perks", "Serum", "Missions Played", "Streak", "Rank" }
	local HOME_STATS = { Level = true, Prestige = true, Gold = true, Gems = true, ["Missions Played"] = true, Rank = true }
	for _, k in ipairs(Mode.StatOrder) do
		if HOME_STATS[k] then
			Mode.StatLabels[k] = Window:HomeStat(k, Mode.T(k) .. ": ?")
		else
			Mode.StatLabels[k] = Window:HiddenLabel(Mode.T(k) .. ": ?")
		end
	end
	acc:AddButton({ Text = Mode.T("Dump Account Data (Copy)"), Func = function()
		if Mode.dumpAccount then task.spawn(Mode.dumpAccount) end
	end })
end

FarmGroup:AddDropdown("FarmMode", { Text = Mode.T("Weapon"), Values = { "Auto", "Blade", "Thunder Spear" }, Default = 1, Tooltip = "Auto: tự nhận vũ khí đang cầm" })
FarmGroup:AddDropdown("RefillMove", { Text = Mode.T("Refill"), Values = { "Fly", "Tele" }, Default = 1,
	Tooltip = "Fly: bay tới trạm | Tele: dịch chuyển tới trạm rồi về lại" })
FarmGroup:AddDropdown("FarmStyle", { Text = "Farm style", Values = { "On-site", "Tele", "Hover" }, Default = 1,
	Tooltip = "On-site: đứng ở X/Z chỗ bật farm, tele lên cao hơn đầu titan rồi chém | Tele: tele tới trên đầu titan đang đánh, khi titan ra khỏi tầm thì tele sang chỗ mới | Hover: bay bám theo titan đang đánh" })
Options.FarmStyle:OnChanged(function()
	Mode.oldAnchorXZ = nil
	gatherPoint, gatherXZ = nil, nil
end)
FarmGroup:AddSlider("HeightSlider", {
	Text = Mode.T("Height above titan head (studs)"),
	Default = math.clamp(Config.Height, 1, 1000),
	Min = 1, Max = 1000, Rounding = 0,
})
Options.HeightSlider:OnChanged(function()
	Config.Height = Options.HeightSlider.Value
	gatherPoint = nil
end)
FarmGroup:AddSlider("SpeedSlider", {
	Text = Mode.T("Fly speed"),
	Default = math.clamp(Config.Speed, 1, 1000),
	Min = 1, Max = 1000, Rounding = 0,
})
Options.SpeedSlider:OnChanged(function() Config.Speed = Options.SpeedSlider.Value end)
FarmGroup:AddSlider("MultiHitSlider", { Text = Mode.T("Multi Hit"), Default = 9, Min = 1, Max = 9, Rounding = 0,
	Tooltip = "Blade: 1-9 nape mỗi lần chém | Thunder Spear: 1-8" })
Mode.applyMultiHit = function()
	local v = math.floor(tonumber(Options.MultiHitSlider.Value) or 9)
	if Mode.thunderOn and Mode.thunderOn() then
		if v > 8 then
			v = 8
			pcall(function() Options.MultiHitSlider:SetValue(8) end)
		end
		pcall(function() Options.MultiHitSlider:SetMax(8) end)
		if Mode.thunderC then Mode.thunderC.PerShot = v end
	else
		pcall(function() Options.MultiHitSlider:SetMax(9) end)
		MultiHitCount = math.clamp(v, 1, 9)
	end
end
Options.MultiHitSlider:OnChanged(Mode.applyMultiHit)
task.spawn(function()
	while not Mode.dead do
		task.wait(1)
		pcall(Mode.applyMultiHit)
	end
end)

FarmGroup:AddToggle("AutoFarmToggle", { Text = Mode.T("Auto Farm"), Default = AutoFarm })
Toggles.AutoFarmToggle:OnChanged(function()
	AutoFarm = Toggles.AutoFarmToggle.Value
	Mode.oldAnchorXZ = nil
	gatherPoint, gatherXZ = nil, nil
	if not AutoFarm then Mode.holdM1(false) end
end)

FinishGroup:AddToggle("AutoSkipToggle", { Text = Mode.T("Auto Skip / Finish"), Default = AutoSkip })
Toggles.AutoSkipToggle:OnChanged(function() AutoSkip = Toggles.AutoSkipToggle.Value end)
Mode.stubO("LobbyAfterMatches", 10)
FinishGroup:AddToggle("MinFightToggle", { Text = Mode.T("Fight minimum time before finish"), Default = false,
	Tooltip = "Giữ lại con titan cuối cùng, chỉ hạ nó khi đã đánh đủ thời gian bên dưới" })
FinishGroup:AddSlider("MinFightSecs", { Text = Mode.T("Minimum fight time (s)"), Default = 60, Min = 1, Max = 300, Rounding = 0 })
FinishGroup:AddToggle("Watchdog", { Text = Mode.T("Anti-stuck"), Default = true,
	Tooltip = "Hết thời gian bên dưới mà không hạ được titan (và không có boss): đặt lại mục tiêu rồi farm tiếp" })
FinishGroup:AddSlider("NoKillSeconds", { Text = Mode.T("Anti-stuck after (s)"), Default = 60, Min = 1, Max = 300, Rounding = 0 })

Mode.stubT("HoldM1", true) -- tích hợp sẵn: giữ M1 suốt trận
Toggles.HoldM1:OnChanged(function() if not Toggles.HoldM1.Value then Mode.holdM1(false) end end)
-- Đã bỏ "Cách chém Mới" (teleport từng titan): khi vào phase chỉ còn 1 nape (boss),
-- kiểu Mới gửi hitList = near (đúng 1 Register/nhát) nên không multi hit được vào boss.
-- Kiểu Cũ luôn spread(near, MultiHitCount) nên vẫn multi hit kể cả khi chỉ có 1 nape thật (boss).
-- Giữ cố định "Cũ" cho cả titan con lẫn boss.
Mode.slashStyle = "Cũ"
Mode.stubT("NoclipToggle", true) -- tích hợp sẵn: noclip khi bay
Toggles.NoclipToggle:OnChanged(function() Noclip = Toggles.NoclipToggle.Value end)

FarmGroup:AddToggle("AutoReloadToggle", { Text = Mode.T("Auto Reload"), Default = AutoReload,
    Tooltip = "Tự thay kiếm khi độ bền kiếm cạn (Blade: giữ phím R, không dùng remote)" })
Toggles.AutoReloadToggle:OnChanged(function() AutoReload = Toggles.AutoReloadToggle.Value end)
FarmGroup:AddToggle("AutoRefillToggle", { Text = Mode.T("Auto Refill"), Default = AutoRefill,
    Tooltip = "Tự tới trạm nạp khi hết gas hoặc hết bộ kiếm dự trữ" })
Toggles.AutoRefillToggle:OnChanged(function() AutoRefill = Toggles.AutoRefillToggle.Value end)

-- (FarmMode đã chuyển lên đầu nhóm Farm)
FarmGroup:AddToggle("AutoRetryToggle", { Text = Mode.T("Auto Retry"), Default = AutoRetry })
Toggles.AutoRetryToggle:OnChanged(function() AutoRetry = Toggles.AutoRetryToggle.Value end)

-- (Auto Lobby sau N trận đã chuyển sang nhóm Auto Skip / Finish)

-- đếm trận: lưu file để không mất khi Retry teleport sang server mới (executor không có file thì đếm trong bộ nhớ)
Mode.matchFile = "DxZHub_matchcount.txt"
Mode.matchCount, Mode.goLobby, Mode.matchCounted = 0, false, false
Mode.saveCount = function()
	pcall(function()
		if writefile then writefile(Mode.matchFile, ("%d,%d"):format(Mode.matchCount, os.time())) end
	end)
end
if game.PlaceId == LOBBY_PLACE then
	Mode.saveCount() -- tới lobby: đếm lại từ 0
else
	pcall(function()
		if isfile and readfile and isfile(Mode.matchFile) then
			local c, t = tostring(readfile(Mode.matchFile)):match("^(%d+),(%d+)$")
			-- file cũ quá 30 phút (phiên khác) thì bỏ
			if c and t and os.time() - tonumber(t) < 1800 then Mode.matchCount = tonumber(c) end
		end
	end)
end
Mode.countMatch = function()
	Mode.matchCount += 1
	Mode.saveCount()
	local n = Options.LobbyAfterMatches.Value
    if Toggles.KaitunToggle and Toggles.KaitunToggle.Value and Mode.KaitunStatus then
        Mode.KaitunStatus(("Mission %d/%d complete"):format(Mode.matchCount, n))
    end
	local kaitunOn = Toggles.KaitunToggle and Toggles.KaitunToggle.Value
	Mode.goLobby = (kaitunOn and Mode.matchCount >= n) or false -- Kaitun: đánh đủ N trận (slider "Missions per cycle") thì thoát về lobby
	if kaitunOn then
		Library:Notify({
			Title = "Đếm trận",
			Description = Mode.goLobby and ("Đủ %d/%d trận, về lobby"):format(Mode.matchCount, n) or ("Trận %d/%d"):format(Mode.matchCount, n),
			Time = 4,
		})
	end
end
Mode.returnLobby = function()
	pcall(function() -- ghi rõ ai gọi về lobby để biết nguyên nhân nếu còn bị
		local tb = tostring(debug.traceback("", 2)):gsub("\n", " | ")
		print("[DxZ] returnLobby <- " .. tb)
		Library:Notify({ Title = "Về lobby", Description = "Gọi từ: " .. tb:sub(1, 260), Time = 12 })
	end)
	if getRemote then
		pcall(function() getRemote:InvokeServer("Functions", "Teleport", "Lobby") end)
	end
	pcall(function() TeleportService:Teleport(LOBBY_PLACE, player) end)
end

-- (Height/Speed đã chuyển lên đầu nhóm Farm)

Mode.stubO("ClickDelaySlider", Config.ClickDelay) -- tích hợp sẵn: nghỉ giữa các click = 0
Options.ClickDelaySlider:OnChanged(function() Config.ClickDelay = Options.ClickDelaySlider.Value end)

Mode.stubO("RemoteRangeSlider", Config.RemoteRange)
Options.RemoteRangeSlider:OnChanged(function() Config.RemoteRange = Options.RemoteRangeSlider.Value end)

Config.RefillSpeed = 2000
Mode.stubO("RefillSpeedSlider", 2000) -- tích hợp sẵn: tốc độ bay tới trạm refill = 2000
Options.RefillSpeedSlider:OnChanged(function() Config.RefillSpeed = Options.RefillSpeedSlider.Value end)
Options.RefillMove:OnChanged(function() setVis(Options.RefillSpeedSlider, Options.RefillMove.Value == "Fly") end)
setVis(Options.RefillSpeedSlider, Options.RefillMove.Value == "Fly")

UtilGroup:AddButton({ Text = Mode.T("Join Discord"), Func = function()
	local link = "https://discord.gg/KkyWT7Zana"
	local ok = false
	if typeof(setclipboard) == "function" then ok = pcall(setclipboard, link) end
	Library:Notify({ Title = "Discord", Description = ok and Mode.T("Đã copy link Discord") or link, Time = 5 })
end })
UtilGroup:AddButton({ Text = Mode.T("Check Shadow Ban"), Func = function()
	local bl = player:GetAttribute("Blacklisted") == true
	local ex = player:GetAttribute("Exploiter") == true
	Library:Notify({
		Title = "Shadow Ban",
		Description = (bl or ex) and Mode.T("Bị shadow ban ✅") or Mode.T("Không shadow ban ❌"),
		Time = 6,
	})
end })
UtilGroup:AddButton({ Text = Mode.T("Return Lobby"), Func = function() task.spawn(Mode.returnLobby) end })

-- Combat: skill, chống kẹt
local CombatGroup = Tabs.Raid:AddLeftGroupbox(Mode.T("Auto Skill"))
CombatGroup:AddToggle("AutoSkillCdAuto", { Text = "Tự chỉnh cooldown (đọc HUD)", Default = true,
	Tooltip = "Bật: đọc cooldown thật từ HUD (Hotbar.Skill_N.Cooldown.Label), không đọc được mới dùng slider | Tắt: bỏ qua HUD, tin hoàn toàn vào slider cooldown của từng ô" })
for i = 1, 5 do
	CombatGroup:AddToggle("AutoSkill" .. i, { Text = Mode.T("Skill Slot ") .. i, Default = false })
	CombatGroup:AddDropdown("AutoSkillType" .. i, {
		Text = Mode.T("Skill Slot ") .. i .. " - " .. Mode.T("Buff Type"),
		Values = { "Local Buff", "Area Buff", "Awakening" }, -- giá trị cố định (tiếng Anh) để config lưu/load đúng khi đổi ngôn ngữ; chữ hiển thị do bộ dịch lo
		Default = 1,
		Tooltip = "Tại chỗ: dùng ngay chỗ đang đứng | Diện rộng: tới chỗ đông titan nhất (hoặc boss), dùng xong skill (UsingSkill = false) mới quay về chỗ cũ | Awakening: cứ 3s bấm 1 lần, đang dùng (UsingSkill = true) thì dừng, hết thì lặp lại",
	})
	CombatGroup:AddSlider("AutoSkillCd" .. i, {
		Text = Mode.T("Skill Slot ") .. i .. " - cooldown (s)", Default = 30, Min = 1, Max = 600, Rounding = 0,
		Tooltip = "Bật \"Tự chỉnh cooldown\": chỉ dùng khi không đọc được HUD. Tắt: luôn dùng số này làm cooldown sau mỗi lần dùng skill.",
	})
end
CombatGroup:AddSlider("SkillHeight", { Text = "Skill: cao hơn đầu titan (stud)", Default = 100, Min = 5, Max = 1000, Rounding = 0,
	Tooltip = "Độ cao đứng khi dùng skill diện rộng, tính từ đầu titan cao nhất quanh khu vực đó" })
Mode.stubO("AutoSkillMode", "Instant")
Mode.stubO("AutoSkillHoldTime", 3)
Mode.stubO("AutoSkillDelay", 2)
do
Mode.GeneralGroup = Tabs.Settings:AddLeftGroupbox(Mode.T("General"))
Mode.GeneralGroup:AddDropdown("LanguagePick", {
	Text = Mode.T("Language"),
	Values = { "English", "Tiếng Việt", "日本語", "ไทย", "Filipino (Philippines)" },
	Default = (Mode.langCode == "vi" and 2) or (Mode.langCode == "ja" and 3) or (Mode.langCode == "th" and 4) or (Mode.langCode == "fil" and 5) or 1,
	Tooltip = "Đổi ngôn ngữ sẽ dịch giao diện ngay, không cần tải lại script",
})
Options.LanguagePick:OnChanged(function()
    local c = Mode.langSet(Options.LanguagePick.Value)
    if c and c ~= Mode.langCode then
        Mode.langCode = c
        if Mode.applyLanguage then pcall(Mode.applyLanguage) end
    end
end)
Mode.GeneralGroup:AddToggle("AutoHideUI", { Text = Mode.T("Auto Hide UI After Load"), Default = true,
	Tooltip = "Chỉ ẩn 1 lần lúc mới load. Bật lại bằng nút Toggle / phím menu thì không ẩn nữa" })
Mode.GeneralGroup:AddToggle("AutoSkipIntro", { Text = "Auto skip animation", Default = (((getgenv and getgenv()) or _G).DxZ_AutoSkip == true),
	Tooltip = "Bật: lần sau chạy script sẽ bỏ qua animation mở đầu, UI hiện thẳng. Lúc animation đang chạy vẫn có nút Bỏ qua ở góc dưới phải" })
Toggles.AutoSkipIntro:OnChanged(function()
	local on = Toggles.AutoSkipIntro.Value == true
	pcall(function() ((getgenv and getgenv()) or _G).DxZ_AutoSkip = on end)
	pcall(function() if writefile then writefile("DxZ_autoskip.txt", on and "1" or "0") end end)
end)
Mode.stubT("M1Actor", true)  -- tích hợp sẵn: M1 Actor luôn bật (lỗi thì tự lùi về signal / click ảo)
Mode.stubT("M1Signal", true) -- tích hợp sẵn: signal nút Slash luôn bật
Mode.M1UI = { label = Mode.GeneralGroup:AddLabel("M1: ...", true) }
local VisualGroup = Tabs.Settings:AddLeftGroupbox(Mode.T("Display"))
VisualGroup:AddToggle("TitanESP", { Text = Mode.T("Titan ESP"), Default = false, Tooltip = "Highlight titan qua tường" })
VisualGroup:AddToggle("TitanDistance", { Text = Mode.T("Distance Tags"), Default = false, Tooltip = "Hiện khoảng cách tới titan" })
VisualGroup:AddToggle("FixLag", { Text = Mode.T("Fix Lag"), Default = false, Tooltip = "Giảm chất lượng đồ họa và tắt hiệu ứng nặng; có thể bật lại để khôi phục" })
VisualGroup:AddToggle("FixLagDeleteAll", { Text = "Fix Lag: Deleted All", Default = false,
	Tooltip = "Xóa map cục bộ (giữ mặt đất, titan, nhân vật, trạm refill). Mỗi server chỉ xóa 1 lần, không chạy ở lobby; tắt toggle không khôi phục được, vào lại server mới có map. Bật Kaitun thì tự bật." })
Mode.fixLagDeleteAll = function(manual)
	do
		local charNow = player.Character
		local rootNow = charNow and charNow:FindFirstChild("HumanoidRootPart")
		if not rootNow then if manual then Library:Notify({ Title = "Fix Lag", Description = "Chưa có nhân vật để xác định mặt đất", Time = 4 }) end return false end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local ignored = { charNow }
		local tf = workspace:FindFirstChild("Titans"); if tf then ignored[#ignored + 1] = tf end
		local cf = workspace:FindFirstChild("Characters"); if cf then ignored[#ignored + 1] = cf end
		params.FilterDescendantsInstances = ignored
		local hit = workspace:Raycast(rootNow.Position, Vector3.new(0, -3000, 0), params)
		if not hit then if manual then Library:Notify({ Title = "Fix Lag", Description = "Không xác định được mặt đất", Time = 4 }) end return false end
		local limitY, visited, destroyList = hit.Position.Y + 6, 0, {}
		local protected = { [workspace.Terrain] = true }
		if tf then protected[tf] = true end
		if cf then protected[cf] = true end
		local function keep(node)
			if protected[node] then return true end
			if node.Name == "Refill" or node.Name == "Spears" or node:IsA("SpawnLocation") or node:IsA("ProximityPrompt") or node:IsA("ClickDetector") or node:IsA("Humanoid") then return true end
			if node:IsA("Model") and node:FindFirstChildOfClass("Humanoid") then return true end
			return false
		end
		local function plan(node)
			visited += 1
			if visited % 1200 == 0 then task.wait() end
			if keep(node) then return true end
			local keepSelf = node:IsA("BasePart") and (node.Position.Y + node.Size.Y / 2 <= limitY)
			local children, flags, any = node:GetChildren(), {}, false
			for i, child in ipairs(children) do flags[i] = plan(child); if flags[i] then any = true end end
			if not keepSelf and not any then return false end
			for i, child in ipairs(children) do if not flags[i] then destroyList[#destroyList + 1] = child end end
			return true
		end
		for _, child in ipairs(workspace:GetChildren()) do if not plan(child) then destroyList[#destroyList + 1] = child end end
		for i, obj in ipairs(destroyList) do pcall(function() obj:Destroy() end); if i % 50 == 0 then task.wait() end end
		pcall(function() local lighting = game:GetService("Lighting"); lighting.GlobalShadows = false; for _, fx in ipairs(lighting:GetChildren()) do if fx:IsA("PostEffect") then fx.Enabled = false end end end)
		Library:Notify({ Title = "Fix Lag", Description = ("Đã xóa %d đối tượng cục bộ. Vào lại server để khôi phục map."):format(#destroyList), Time = 6 })
		return true
	end
end
-- Toggle bật: đợi vào ván (có Titans + nhân vật) rồi xóa 1 lần cho mỗi server; ở lobby / lúc đang làm Thunder Spear quest (cần crate, vòng tròn) thì không xóa
task.spawn(function()
	local doneFor
	while not Mode.dead do
		task.wait(2)
		local tg = Toggles.FixLagDeleteAll
		if tg and tg.Value and doneFor ~= game.JobId and game.PlaceId ~= LOBBY_PLACE
			and not (Toggles.AutoThunder and Toggles.AutoThunder.Value)
			and workspace:FindFirstChild("Titans") and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
			task.wait(3) -- chờ map load xong
			local ok, res = pcall(Mode.fixLagDeleteAll, false)
			if ok and res then doneFor = game.JobId end
		end
	end
end)
end

-- Boss raid: chém Eyes để làm choáng (bỏ tay)
Mode.stubT("BossLimb", true)
Mode.stubO("BossLimbGap", 4)
Mode.stubO("BossLimbHits", 6)
Mode.stubT("LowBurst", true)
Mode.stubO("LowBladeSecs", 2.5)
Mode.stubO("LowSpear", 2)
Mode.stubO("LowSpearHits", 8)
Mode.ColossalGroup = Tabs.Raid:AddRightGroupbox(Mode.T("Chests / Colossal / Eren"))
Mode.ColossalGroup:AddToggle("AutoChest", { Text = Mode.T("Auto Open Chests"), Default = true })
Mode.ColossalGroup:AddDropdown("ChestPick", { Text = Mode.T("Chest Types"), Values = { "Free", "Premium" }, Default = {}, Multi = true })
pcall(function() Options.ChestPick:SetValue({ Free = true, Premium = true }) end)
Mode.ColossalGroup:AddToggle("AutoCannonDefEren", { Text = Mode.T("Auto Cannon Def Eren"), Default = false,
	Tooltip = "Logic bản Mini: Phase 1 ngồi pháo bắn Colossal liên tục + spear thủ Eren (nghỉ 60s: skill 2/3 + nạp spear); Phase 2 đứng sau lưng Colossal, spear 8 hit vào nape + thủ Eren. Cần dùng Spears" })
Mode.stubT("AutoCannon", false) -- giữ key cũ cho config cũ / code cũ, không còn tác dụng
Mode.stubT("AutoDefendEren", false)
Mode.stubO("DefendErenRadius", 120)
Mode.CannonStatusLabel = Mode.ColossalGroup:AddLabel("Cannon / Def Eren: Off", true)

-- an toàn server: dừng khi có người khác
Mode.stubT("PauseOthers", false)
Mode.stubT("IgnoreFriends", true)
Mode.stubO("OthersAction", "Tạm dừng")


Mode.stubT("SkipHarden", true)
Mode.stubT("AntiACScripts", true)
Mode.FarmGroup = FarmGroup
end -- UI controls

-- Auto execute

------------------------------------------------------------------ Auto Start (lobby) + Auto nâng gear (safe, bấm UI)
do
local StartGroup = Tabs.Start:AddLeftGroupbox(Mode.T("Auto Start"))
-- Tab Auto Start chỉ còn 1 khung bên trái. Raid setup (Auto Raid / Colossal Raid Preset / Map / Boss) nằm ở tab Raid.
local RaidStartGroup = Tabs.Raid:AddRightGroupbox(Mode.T("Raid setup"))
local WaveStartGroup = StartGroup
local MissionMaps = {
	["Shiganshina"] = { "Skirmish", "Breach", "Random" },
	["Trost"] = { "Skirmish", "Protect", "Random" },
	["Outskirts"] = { "Skirmish", "Escort", "Random" },
	["Giant Forest"] = { "Skirmish", "Guard", "Random" },
	["Utgard"] = { "Skirmish", "Defend", "Random" },
	["Loading Docks"] = { "Skirmish", "Stall", "Random" },
	["Stohess"] = { "Skirmish", "Random" },
	["Chapel"] = { "Skirmish", "Random" },
}
local MissionMapList = { "Shiganshina", "Trost", "Outskirts", "Giant Forest", "Utgard", "Loading Docks", "Stohess", "Chapel" }
local ServerMapName = { ["Giant Forest"] = "Forest", ["Loading Docks"] = "Docks" } -- tên server nhận
local ModList = { "No Perks", "No Skills", "No Memories", "Nightmare", "Oddball", "Injury Prone", "Chronic Injuries", "Fog", "Glass Cannon", "Time Trial", "Fatigue", "Evolution", "Boring", "Simple", "Primitive" }
local SkipAllMods = { Boring = true, Simple = true, Primitive = true } -- "Tất cả" không bật mấy mod này (giảm thưởng)
local DiffList = { "Easy", "Normal", "Hard", "Severe", "Aberrant", "Hardest", "Freedom" }
local RaidMapList = { "Trost", "Shiganshina", "Stohess" }
local RaidBoss = { Trost = { "Attack Titan" }, Shiganshina = { "Armored Titan", "Colossal Titan" }, Stohess = { "Female Titan" } }

StartGroup:AddToggle("AutoStartToggle", { Text = Mode.T("Auto Start"), Default = false })
local StartGearRankLabel = StartGroup:AddLabel("Gear Rank: Detecting...", true)
-- Bảng Start của Wave: chỉ dùng trong Wave, tách riêng với bảng Start ở lobby (lobby dùng chung Mission / Raid). Reset về 0 khi thoát Wave.
Mode.WaveStats = { wave = 0, gold = 0, rank = nil, spears = 0 }
Mode.inWave = function()
    return game.PlaceId ~= LOBBY_PLACE and (workspace:GetAttribute("Type") == "Waves" or workspace:FindFirstChild("Waves") ~= nil)
end
Mode.RANK_PATH = { "Interface", "Equipment", "Stat", "Inner", "Upgrade_Values", "Current" }
Mode.SetStartGearRank = function(rank)
    if Mode.inWave() then -- trong Wave: ghi vào bảng Start của Wave, không đụng bảng lobby
        Mode.WaveStats.rank = rank
        if Mode.WaveRankLabel then pcall(function() Mode.WaveRankLabel:SetText("Gear Rank (wave): " .. tostring(rank or "-")) end) end
        return
    end
    Mode.StartGearRank = rank
    if rank and Mode.setLobbyRank then pcall(Mode.setLobbyRank, rank) end
    if StartGearRankLabel then
        pcall(function()
            StartGearRankLabel:SetText("Gear Rank: " .. tostring(rank or "Unknown"))
        end)
    end
end
local KaitunGroup = Tabs.Kaitun:AddLeftGroupbox(Mode.T("Kaitun Controller"))
local KaitunFlowGroup = Tabs.Kaitun:AddRightGroupbox(Mode.T("Kaitun Cycle"))
local KaitunStatusLabel = KaitunGroup:AddLabel(Mode.T("Kaitun Status") .. ": Idle", true)
Mode.KaitunStatus = function(message)
    if KaitunStatusLabel then pcall(function() KaitunStatusLabel:SetText(Mode.T("Kaitun Status") .. ": " .. tostring(message)) end) end
end
KaitunGroup:AddToggle("KaitunToggle", { Text = Mode.T("Enable Kaitun"), Default = false,
    Tooltip = "Runs Freedom missions first, falls back through Hardest and lower ranks, prioritizes the bonus map, then checks Gear and Prestige." })
KaitunFlowGroup:AddSlider("KaitunMatches", { Text = Mode.T("Missions per cycle"), Default = 20, Min = 1, Max = 50, Rounding = 0 })
KaitunFlowGroup:AddToggle("KaitunBonusMap", { Text = Mode.T("Prioritize bonus map"), Default = true })
KaitunFlowGroup:AddLabel("Kaitun tries Freedom first, then Hardest and lower ranks if the server rejects it.", true)
Options.KaitunMatches:OnChanged(function()
    if Options.LobbyAfterMatches then Options.LobbyAfterMatches:SetValue(Options.KaitunMatches.Value) end
end)
-- Kaitun chỉ bật / tắt chu trình, không tự đổi toggle nào
Toggles.KaitunToggle:OnChanged(function()
    if Toggles.KaitunToggle.Value then
        Mode.kaitunWaitGear = (game.PlaceId == LOBBY_PLACE)
        Mode.KaitunStatus("Enabled - preparing lobby cycle")
    else
        Mode.kaitunWaitGear = false
        Mode.KaitunStatus("Disabled")
    end
end)
-- Kaitun đang bật -> lần vào game sau tự nạp lại config cố định này rồi bật lại Kaitun (cờ lưu trong file DxZHub/kaitun_on.txt)
Mode.KAITUN_FLAG = "DxZHub/kaitun_on.txt"
Mode.KAITUN_CFG_JSON = [==[{"name":"config1","data":{"AutoSkill2":false,"WavesMap":1,"sec_roll_1":{"y":0,"x":0,"open":true,"out":false},"SkillLeftPick":1,"sec_kaitun_3":{"y":0,"x":0,"open":true,"out":false},"sec_wave_1":{"y":0,"x":0,"open":true,"out":false},"MinFightSecs":60,"RaidPick":1,"HQRefillsEvery":0,"FarmMode":1,"AutoSkipToggle":true,"TitanDistance":false,"AutoExecute":false,"Watchdog":true,"Pres5Rank":16,"SkillMiddlePick":1,"AutoHideUI":true,"sec_raid_1":{"y":0,"x":0,"open":true,"out":false},"RaidAllMods":false,"MinFightToggle":false,"SkillRightPriority":3,"AllMods":false,"AutoRaidPreset":false,"SpeedOn":false,"MissionObj":1,"uiScale":0.666,"sec_misc_2":{"y":0,"x":0,"open":true,"out":false},"RaidMap":1,"AutoSkill3":false,"PresGold1":400000000,"AntiAFK":true,"PresGold3":800000000,"sec_raid_2":{"y":0,"x":0,"open":true,"out":false},"RaidObj":1,"KaitunMatches":20,"ChestPick":[1,2],"AutoSkillCd4":30,"sec_roll_3":{"y":0,"x":0,"open":true,"out":false},"TitanESP":true,"AutoSkill5":false,"WebhookPing":false,"AutoUpgradeWaves":false,"SkillMiddlePriority":2,"sec_start_1":{"y":0,"x":0,"open":true,"out":false},"AutoEquipThunder":false,"SkillMiddle":true,"AutoUpgradeLobby":false,"RaidModPick":[],"sec_farm_2":{"y":0,"x":0,"open":true,"out":false},"LobbyAfterToggle":false,"RollWebhookOn":true,"AutoSkillCd5":30,"MissionDiff":2,"AutoMods":false,"AutoStartToggle":false,"sec_raid_3":{"y":0,"x":0,"open":true,"out":false},"NpcPick":1,"sec_wave_2":{"y":0,"x":0,"open":true,"out":false},"sec_farm_1":{"y":0,"x":0,"open":true,"out":false},"SpeedSlider":500,"AutoSkillType3":1,"JumpVal":100,"AutoUpgradeSkills":false,"WebhookHideName":false,"MultiHitSlider":8,"AutoSkillType4":1,"sec_kaitun_2":{"y":0,"x":0,"open":true,"out":false},"PresBoost4":1,"RefillMove":1,"LobbyAfterMatches":10,"ColossalRaidPreset":false,"AutoVoteWaves":false,"SlotPick":1,"KaitunToggle":false,"StartDelay":0,"FarmStyle":1,"SkillRightPick":1,"AutoSlot":false,"sec_roll_4":{"y":0,"x":0,"open":true,"out":false},"AutoSkill4":false,"PresGold2":600000000,"HeightSlider":300,"AutoRefillToggle":true,"SkillLeftPriority":1,"PresBoost2":1,"AutoHQ":false,"PresBoost1":1,"WaveAllMods":false,"sec_roll_2":{"y":0,"x":0,"open":true,"out":false},"SkillRight":false,"ModPick":[],"WebhookPingItems":[],"AutoEquipBlade":false,"PresGold0":200000000,"JumpOn":false,"CrateFlySpeed":300,"SkillLeft":false,"FixLagDeleteAll":false,"WaveModPick":[1,2,3,4,5,6],"AutoCrate":false,"WebhookUrl":"","AutoPrestige":false,"TargetFamilies":[],"SkillHeight":100,"CrateMove":1,"sec_pres_1":{"y":0,"x":0,"open":true,"out":false},"AutoRetryToggle":true,"HQBuy":[1,2,4],"AutoCannonDefEren":true,"AutoChest":true,"NoKillSeconds":60,"StartType":1,"MissionMap":1,"AutoLobby":false,"AutoSkillCd3":30,"PresBoost3":1,"RollEvenIfOwned":false,"RollDelay":0.3,"sec_misc_4":{"y":0,"x":0,"open":true,"out":false},"sec_misc_3":{"y":0,"x":0,"open":true,"out":false},"AutoReloadToggle":true,"AutoSkillCd2":30,"WebhookOn":false,"PresBoost0":1,"PresGold4":1000000000,"SpeedVal":50,"KaitunBonusMap":true,"AutoSkillType2":1,"AutoSkill1":false,"CrateMinTier":1,"FixLag":false,"sec_kaitun_1":{"y":0,"x":0,"open":true,"out":false},"AutoSkillType1":1,"AutoSkillCd1":30,"StopMythical":true,"sec_farm_3":{"y":0,"x":0,"open":true,"out":false},"AutoSkillType5":1,"RaidDiff":6,"AutoSkillCdAuto":true,"sec_misc_1":{"y":0,"x":0,"open":false,"out":false}}}]==]
Mode.kaitunWasOn = false
pcall(function()
	if isfile and readfile and isfile(Mode.KAITUN_FLAG) then Mode.kaitunWasOn = tostring(readfile(Mode.KAITUN_FLAG)):match("1") ~= nil end
end)
Toggles.KaitunToggle:OnChanged(function()
	if not Mode.autoLoaded then return end -- lúc đang nạp config đầu game thì không ghi đè cờ
	pcall(function()
		if writefile then
			if makefolder and isfolder and not isfolder("DxZHub") then makefolder("DxZHub") end
			writefile(Mode.KAITUN_FLAG, Toggles.KaitunToggle.Value and "1" or "0")
		end
	end)
	-- vừa BẬT Kaitun: nạp config1 ngay (không cần vào lại game)
	if Toggles.KaitunToggle.Value and not Mode.kaitunCfgBusy then
		Mode.kaitunCfgBusy = true
		task.defer(function()
			local ok = pcall(Mode.applyKaitunConfig)
			if ok then pcall(function() Library:Notify({ Title = "Kaitun", Description = "Đã nạp config1", Time = 3 }) end) end
			Mode.kaitunCfgBusy = false
		end)
	end
end)
function Mode.applyKaitunConfig()
	local ok, data = pcall(function() return HttpService:JSONDecode(Mode.KAITUN_CFG_JSON) end)
	if not ok or type(data) ~= "table" or type(data.data) ~= "table" then return false end
	local d = data.data
	d.WebhookUrl = nil   -- không ghi đè link webhook bạn đã dán
	d.KaitunToggle = nil -- bật Kaitun riêng bên dưới
	SaveManager:ApplyData(d)
	if Toggles.KaitunToggle and not Toggles.KaitunToggle.Value then Toggles.KaitunToggle:SetValue(true) end
	return true
end
StartGroup:AddDropdown("StartType", { Text = Mode.T("Match Type"), Values = { "Missions", "Raids", "Waves" }, Default = 1 })
StartGroup:AddDropdown("RaidPick", { Text = "Raid", Values = { "Attack Titan", "Armored Titan", "Female Titan", "Colossal Titan" }, Default = 1,
	Tooltip = "Chọn nhanh Raid: tự đặt Map + Boss bên dưới (Attack = Trost, Armored / Colossal = Shiganshina, Female = Stohess)" })
WaveStartGroup:AddDropdown("WavesMap", { Text = "Wave Map", Values = { "Trost" }, Default = 1 })
local WaveModList = { "Inflation", "Merchant's Greed", "Unworthy", "Shortage", "Juggernaut", "Tipping Point" }
local WaveModNames = { ["Merchant's Greed"] = { "Merchant's Greed", "Merchants Greed", "Merchant\226						28						53s Greed" } }
StartGroup:AddDropdown("MissionMap", { Text = Mode.T("Map"), Values = MissionMapList, Default = 1 })
StartGroup:AddDropdown("MissionObj", { Text = Mode.T("Objective"), Values = { "Skirmish", "Breach", "Protect", "Escort", "Guard", "Defend", "Stall", "Random" }, Default = 1 })
StartGroup:AddDropdown("MissionDiff", { Text = Mode.T("Difficulty"), Values = DiffList, Default = 2 })
RaidStartGroup:AddDropdown("RaidMap", { Text = Mode.T("Map"), Values = RaidMapList, Default = 1 })
RaidStartGroup:AddDropdown("RaidObj", { Text = Mode.T("Boss"), Values = { "Attack Titan" }, Default = 1 })
RaidStartGroup:AddDropdown("RaidDiff", { Text = Mode.T("Difficulty"), Values = DiffList, Default = 6 })
StartGroup:AddToggle("AutoMods", { Text = Mode.T("Auto Modifier"), Default = false })
StartGroup:AddToggle("AllMods", { Text = Mode.T("All Modifiers"), Default = false, Tooltip = "Bật = lấy hết mod Mission (bỏ qua ô chọn từng mod bên dưới)" })
StartGroup:AddDropdown("ModPick", { Text = Mode.T("Select Modifiers"), Values = ModList, Default = {}, Multi = true,
	Tooltip = "Chọn từng mod cho Mission (bật Auto Modifier + Match Type = Missions)" })
StartGroup:AddToggle("RaidAllMods", { Text = "All Raid Modifiers", Default = false, Tooltip = "Bật = lấy hết mod (bỏ qua ô chọn từng mod bên dưới)" })
StartGroup:AddDropdown("RaidModPick", { Text = "Select Raid Modifiers", Values = ModList, Default = {}, Multi = true,
	Tooltip = "Chọn từng mod cho Raid (bật Auto Modifier + Match Type = Raids)" })
StartGroup:AddToggle("WaveAllMods", { Text = "All Wave Modifiers", Default = false, Tooltip = "Bật = lấy hết mod (bỏ qua ô chọn từng mod bên dưới)" })
StartGroup:AddDropdown("WaveModPick", { Text = "Select Wave Modifiers", Values = WaveModList, Default = {}, Multi = true,
	Tooltip = "Chọn từng mod cho Wave (bật Auto Modifier + Match Type = Waves)" })
pcall(function() -- mặc định tick sẵn tất cả mod Wave, muốn bỏ mod nào thì bỏ tick
	local all = {}
	for _, n in ipairs(WaveModList) do all[n] = true end
	Options.WaveModPick:SetValue(all)
end)
StartGroup:AddSlider("StartDelay", { Text = Mode.T("Start Delay (s)"), Default = 0, Min = 0, Max = 30, Rounding = 0 })
RaidStartGroup:AddToggle("AutoRaidPreset", { Text = Mode.T("Auto Raid"), Default = false, Tooltip = "Tự tạo và bắt đầu Raid theo lựa chọn Boss / độ khó bên trên" })
RaidStartGroup:AddToggle("ColossalRaidPreset", { Text = Mode.T("Colossal Raid Preset"), Default = false, Tooltip = "Shiganshina / Colossal Titan / Aberrant" })
Toggles.AutoRaidPreset:OnChanged(function()
	if Toggles.AutoRaidPreset.Value then
		Options.StartType:SetValue("Raids")
		Toggles.AutoStartToggle:SetValue(true)
		Toggles.ColossalRaidPreset:SetValue(false)
	end
end)
Toggles.ColossalRaidPreset:OnChanged(function()
	if Toggles.ColossalRaidPreset.Value then
		Options.StartType:SetValue("Raids")
		Options.RaidMap:SetValue("Shiganshina")
		pcall(function() Options.RaidObj:SetValues(RaidBoss.Shiganshina) end)
		Options.RaidObj:SetValue("Colossal Titan")
		Options.RaidDiff:SetValue("Aberrant")
		Toggles.AutoRaidPreset:SetValue(false)
		Toggles.AutoStartToggle:SetValue(true)
	end
end)

local function refreshStartVis()
	local raid = Options.StartType.Value == "Raids"
	local waves = Options.StartType.Value == "Waves"
	local mission = not raid and not waves
	local am = Toggles.AutoMods.Value
	setVis(Options.MissionMap, mission)
	setVis(Options.MissionObj, mission)
	setVis(Options.MissionDiff, mission)
	setVis(Options.WavesMap, waves)
	setVis(Options.RaidPick, raid) -- Attack / Armored / Female / Colossal: chỉ hiện khi Match Type = Raids
	-- Raid Map / Boss / Độ khó nằm ở tab Raid: luôn hiện
	-- Bật Auto Modifier: mỗi loại ván có ô chọn TỪNG mod riêng (nút "All" chỉ là lối tắt, không ẩn ô chọn)
	setVis(Toggles.AllMods, am and mission)
	setVis(Options.ModPick, am and mission)
	setVis(Toggles.RaidAllMods, am and raid)
	setVis(Options.RaidModPick, am and raid)
	setVis(Toggles.WaveAllMods, am and waves)
	setVis(Options.WaveModPick, am and waves)
end
Toggles.AutoMods:OnChanged(refreshStartVis)
Options.StartType:OnChanged(function()
	if Options.StartType.Value == "Waves" then
		pcall(function() Toggles.AutoMods:SetValue(true) end)
		pcall(function() Toggles.WaveAllMods:SetValue(true) end)
	end
	refreshStartVis()
end)
Toggles.WaveAllMods:OnChanged(refreshStartVis)
local RaidPickMap = { ["Attack Titan"] = "Trost", ["Armored Titan"] = "Shiganshina", ["Colossal Titan"] = "Shiganshina", ["Female Titan"] = "Stohess" }
Options.RaidPick:OnChanged(function()
	local boss = Options.RaidPick.Value
	local map = RaidPickMap[boss]
	if not map then return end
	pcall(function()
		Options.RaidMap:SetValue(map)
		Options.RaidObj:SetValues(RaidBoss[map])
		Options.RaidObj:SetValue(boss)
	end)
end)
Options.RaidMap:OnChanged(function()
	pcall(function()
		local list = RaidBoss[Options.RaidMap.Value] or { "Attack Titan" }
		local cur = Options.RaidObj.Value
		Options.RaidObj:SetValues(list)
		Options.RaidObj:SetValue(table.find(list, cur) and cur or list[1])
	end)
end)
Toggles.AllMods:OnChanged(refreshStartVis)
-- lọc objective theo map, giữ giá trị đang chọn nếu còn hợp lệ
Options.MissionMap:OnChanged(function()
	pcall(function()
		local list = MissionMaps[Options.MissionMap.Value] or { "Skirmish" }
		local cur = Options.MissionObj.Value
		Options.MissionObj:SetValues(list)
		Options.MissionObj:SetValue(table.find(list, cur) and cur or list[1])
	end)
end)
task.defer(refreshStartVis)

local function myMission(timeout)
	local t0 = os.clock()
	repeat
		local folder = RS:FindFirstChild("Missions")
		if folder then
			for _, m in ipairs(folder:GetChildren()) do
				local l = m:FindFirstChild("Leader")
				if l and l.Value == player.Name then return m end
			end
		end
		task.wait(0.1)
	until os.clock() - t0 > (timeout or 2)
	return nil
end

-- Detect the currently bonus/reward-boosted map from the game's own lobby labels.
local bonusMapScanAt, bonusMapCached = 0, nil
Mode.detectBonusMap = function()
    if os.clock() - bonusMapScanAt < 8 then return bonusMapCached end
    bonusMapScanAt = os.clock()
    bonusMapCached = nil
    local mapNames = { "Shiganshina", "Trost", "Outskirts", "Giant Forest", "Loading Docks", "Stohess", "Chapel", "Utgard" }
    for _, obj in ipairs(playerGui:GetDescendants()) do
        if obj:IsA("TextLabel") or obj:IsA("TextButton") then
            local text = tostring(obj.Text or ""):lower()
            if text:find("bonus", 1, true) or text:find("tăng phần thưởng", 1, true)
                or text:find("tang phan thuong", 1, true) then
                local context = text
                local parent = obj.Parent
                for _ = 1, 3 do
                    if not parent then break end
                    if parent:IsA("TextLabel") or parent:IsA("TextButton") then
                        context ..= " " .. tostring(parent.Text or ""):lower()
                    end
                    context ..= " " .. tostring(parent.Name or ""):lower()
                    parent = parent.Parent
                end
                for _, map in ipairs(mapNames) do
                    if context:find(map:lower(), 1, true) then bonusMapCached = map return map end
                end
            end
        end
    end
    return nil
end

task.spawn(function()
	local retries = 0
	while true do
		task.wait(1)
		if Library.IntroBusy or not (Toggles.AutoStartToggle.Value and getRemote and game.PlaceId == LOBBY_PLACE) then
			retries = 0
			continue
		end
        if Toggles.KaitunToggle and Toggles.KaitunToggle.Value and Mode.kaitunWaitGear then
            continue
        end
		pcall(function()
			-- bỏ mission cũ của mình (nếu có)
			if myMission(0.3) then pcall(function() getRemote:InvokeServer("S_Missions", "Leave") end) end

			local mType = Options.StartType.Value
			local waves = mType == "Waves"
			local mission = mType ~= "Raids"
			local mapName, objective, diff
			if waves then
				mapName, objective, diff = Options.WavesMap.Value or "Trost", "Waves", "Easy"
			elseif mission then
				mapName, objective, diff = Options.MissionMap.Value, Options.MissionObj.Value, Options.MissionDiff.Value
                if Toggles.KaitunToggle and Toggles.KaitunToggle.Value then
                    local bonus = (Toggles.KaitunBonusMap and Toggles.KaitunBonusMap.Value) and Mode.detectBonusMap and Mode.detectBonusMap() or nil
                    Mode.kaitunBonusMap = bonus
                    mapName = bonus or mapName
                    if Mode.KaitunStatus then Mode.KaitunStatus(bonus and ("Bonus map: " .. bonus) or "No bonus map detected - using selected map") end
                    objective, diff = "Skirmish", "Freedom"
                    if Toggles.AutoThunder and Toggles.AutoThunder.Value then
                        -- đang làm Auto Quests Thunder Spear: dùng đúng map / objective của bước (applyPlan đã đặt), độ khó Aberrant
                        mapName, objective, diff = Options.MissionMap.Value, Options.MissionObj.Value, "Aberrant"
                    end
                end
			else
				mapName, objective, diff = Options.RaidMap.Value, Options.RaidObj.Value, Options.RaidDiff.Value
			end
			mapName = ServerMapName[mapName] or mapName
			local order = { diff }
			if waves then
				order = { "Easy" }
			elseif mission and Toggles.AutoThunder and Toggles.AutoThunder.Value then
				order = { "Aberrant" } -- Thunder Spear quest: chỉ Aberrant, server từ chối thì thôi, không hạ bậc
			elseif Toggles.KaitunToggle and Toggles.KaitunToggle.Value then
                -- Kaitun: ưu tiên Freedom; nếu server từ chối thì thử Hardest rồi hạ dần
                -- theo cùng thứ tự fallback của chế độ Hardest trong Dx21Hub.
				order = { "Freedom", "Hardest", "Aberrant", "Severe", "Hard", "Normal", "Easy" }
			elseif diff == "Hardest" then
				order = mission and { "Hardest", "Aberrant", "Severe", "Hard", "Normal", "Easy" } or { "Hardest", "Aberrant", "Severe", "Hard" }
			elseif diff == "Freedom" then
				order = mission and { "Freedom", "Aberrant", "Severe", "Hard", "Normal", "Easy" } or { "Freedom", "Aberrant", "Severe", "Hard" }
			end
			-- Raid: tên boss gửi lên server chưa rõ dạng nào -> thử lần lượt, nhớ dạng chạy được
			local variants = { { mapName, objective } }
			if mType == "Raids" then
				variants = {
					{ mapName, objective },
					{ mapName, (objective:gsub(" ", "_")) },
					{ objective, objective },
					{ mapName, (objective:gsub(" Titan", "")) },
				}
			end
			local mInst
			local startV = (mType == "Raids" and Mode.raidVar) or 1
			for k = 0, #variants - 1 do
				local vi = (startV - 1 + k) % #variants + 1
				local v = variants[vi]
				for _, d in ipairs(order) do
					if not Toggles.AutoStartToggle.Value then return end
					local okc, resc = pcall(function()
						return getRemote:InvokeServer("S_Missions", "Create", {
							Difficulty = d, Type = mType, Name = v[1], Objective = v[2],
						})
					end)
					print("[DxZ Start] Create", mType, v[1], v[2], d, okc, resc)
					local mi = myMission(mission and 2 or 0.9)
					if mi then
						mInst = mi
						if not mission then Mode.raidVar = vi end
						Library:Notify({ Title = "Auto Start", Description = mType .. " | " .. v[1] .. " | " .. d, Time = 3 })
                        if Toggles.KaitunToggle and Toggles.KaitunToggle.Value and Mode.KaitunStatus then Mode.KaitunStatus("Created " .. v[1] .. " / " .. d) end
						break
					end
				end
				if mInst then break end
			end

			if not mInst then
				retries += 1
				local backoff = math.min(retries * 2, 20)
				Library:Notify({ Title = "Auto Start", Description = "Tạo không được, thử lại sau " .. backoff .. "s", Time = backoff })
				task.wait(backoff)
				return
			end
			retries = 0

			if Toggles.AutoMods.Value then
				-- Modify là TOGGLE: chỉ gọi khi modifier chưa bật; Wave dùng danh sách riêng của Dx21Hub.
				local function hasMod(n)
					local cur = mInst:GetAttribute("Modifiers")
					if type(cur) ~= "string" then return nil end
					return ("," .. cur:gsub("%s*,%s*", ",") .. ","):find("," .. n .. ",", 1, true) ~= nil
				end
				local function applyMod(names)
					for _, n in ipairs(names) do
						if hasMod(n) == true then return end
						pcall(function() getRemote:InvokeServer("S_Missions", "Modify", n) end)
						task.wait(0.15)
						local after = hasMod(n)
						if after ~= false then return end
					end
				end
				local mods = {}
				if waves then
					if Toggles.WaveAllMods.Value then
						for _, name in ipairs(WaveModList) do mods[#mods + 1] = name end
					else
						for name, on in pairs(Options.WaveModPick.Value or {}) do
							if on then mods[#mods + 1] = name end
						end
					end
				elseif mType == "Raids" then
					if Toggles.RaidAllMods.Value then
						for _, name in ipairs(ModList) do
							if not SkipAllMods[name] then mods[#mods + 1] = name end
						end
					else
						for name, on in pairs(Options.RaidModPick.Value or {}) do
							if on then mods[#mods + 1] = name end
						end
					end
				elseif Toggles.AllMods.Value then
					for _, name in ipairs(ModList) do
						if not SkipAllMods[name] then mods[#mods + 1] = name end
					end
				else
					for name, on in pairs(Options.ModPick.Value or {}) do
						if on then mods[#mods + 1] = name end
					end
				end
				for _, name in ipairs(mods) do applyMod((waves and WaveModNames[name]) or { name }) end
			end

			local delay = Options.StartDelay.Value
			if delay > 0 then task.wait(delay) end
			pcall(function() getRemote:InvokeServer("S_Missions", "Start") end)
			task.wait(15) -- đợi teleport vào map, tránh tạo lại liên tục
		end)
	end
end)

-- Auto nâng gear (lobby) bằng bấm UI (safe, không remote)
local UpGroup = Tabs.Pres:AddLeftGroupbox(Mode.T("Gear & Prestige")) -- chuyển từ Kaitun sang module Auto Prestige
UpGroup:AddToggle("AutoUpgradeLobby", { Text = Mode.T("Auto Upgrade Gear"), Default = false })
UpGroup:AddToggle("AutoPrestige", { Text = Mode.T("Auto Prestige"), Default = false,
    Tooltip = "Chỉ Prestige ở Lobby, từ Prestige 0 đến 5; Boost + vàng tối thiểu chọn riêng cho từng bậc ở khung Auto Prestige." })
-- Mỗi bậc Prestige 0-4: chọn Boost (Luck / Gold / EXP) + vàng tối thiểu (đọc ở HUD lobby) để bấm Prestige. Prestige 5: chọn Rank gear để dừng.
local PresMax = { [0] = 200000000, [1] = 400000000, [2] = 600000000, [3] = 800000000, [4] = 1000000000 }
Mode.PresMax = PresMax
local PresGroup = UpGroup -- mục Pres nằm ngay dưới toggle Auto Prestige (cột trái)
pcall(function() PresGroup:AddDivider() end)
for i = 0, 4 do
    PresGroup:AddDropdown("PresBoost" .. i, { Text = ("Pres %d: Boost"):format(i), Values = { "Luck", "Gold", "EXP" }, Default = 1 })
    PresGroup:AddSlider("PresGold" .. i, { Text = ("Pres %d: vàng tối thiểu"):format(i), Default = PresMax[i], Min = 1, Max = PresMax[i], Rounding = 0,
        Tooltip = "Chỉ Prestige khi vàng đọc ở HUD lobby >= số này (server vẫn đòi tối thiểu " .. tostring(PresMax[i]) .. ")" })
end
PresGroup:AddSlider("Pres5Rank", { Text = "Pres 5: dừng ở Rank", Default = 16, Min = 1, Max = 16, Rounding = 0,
    Tooltip = "Kéo từng nấc: E-, E, E+, D-, D, D+, C-, C, C+, B-, B, B+, A-, A, A+, S-. Ở Prestige 5, nâng gear xong quét thấy rank tới nấc này thì dừng" })
local Pres5Label = PresGroup:AddLabel("Pres 5: dừng khi Gear đạt S-", true)
Options.Pres5Rank:OnChanged(function()
    local r = Mode.RankList and Mode.RankList[math.clamp(math.floor(tonumber(Options.Pres5Rank.Value) or 16), 1, 16)] or "S-"
    pcall(function() Pres5Label:SetText("Pres 5: dừng khi Gear đạt " .. tostring(r)) end)
end)
Mode.UtilGroup:AddToggle("AutoExecute", { Text = Mode.T("Auto Execute"), Default = true, Tooltip = "Automatically rerun the script after teleport and save it to autoexec." })
Mode.stubT("AutoDailyClaim", true)
Mode.stubT("AutoAchClaim", true)
do
	local function tryGet(...)
		local args = { ... }
		if getRemote then pcall(function() getRemote:InvokeServer(unpack(args)) end) end
	end
	local function tryPost(...)
		local args = { ... }
		if postRemote then pcall(function() postRemote:FireServer(unpack(args)) end) end
	end
	local function claimDaily()
		tryGet("Daily", "Claim")
		tryGet("S_Rewards", "Daily")
		tryGet("Rewards", "Daily")
		tryGet("DailyReward", "Claim")
		tryGet("Lobby", "Daily")
		tryPost("Daily", "Claim")
	end
	local function claimAch()
		tryGet("Achievements", "ClaimAll")
		tryPost("Achievements", "ClaimAll")
		tryGet("Functions", "Achievements", "ClaimAll")
	end
	task.spawn(function()
		task.wait(8)
		while true do
			if Toggles.AutoDailyClaim and Toggles.AutoDailyClaim.Value then claimDaily() end
			if Toggles.AutoAchClaim and Toggles.AutoAchClaim.Value then claimAch() end
			task.wait(120)
		end
	end)
end
end -- do (auto start)

do
	local VIMg = game:GetService("VirtualInputManager")
	local GuiSvc = game:GetService("GuiService")
	local P_GEARUP = { "Interface", "Gear_Up", "Mission", "Main", "Interact" }
	local P_EQUIP = { "Interface", "Topbar", "Main", "Categories", "Equipment", "Interact" }
	local P_TAB = { "Interface", "Equipment", "Categories", "Equipment_Upgrades", "Inner", "Interact" }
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

	-- bấm: bắn mọi signal của nút, không được thì chạm giả vào giữa nút
	local function pressUi(btn)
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

	-- thông báo thiếu tiền: "not enough gold/coins", "insufficient", "không đủ vàng/xu"
	local function isGoldMsg(txt)
		local t = txt:lower()
		if (t:find("gold", 1, true) or t:find("coin", 1, true)) and (t:find("enough", 1, true) or t:find("insufficient", 1, true) or t:find("afford", 1, true)) then
			return true
		end
		return (t:find("vàng", 1, true) ~= nil or t:find("xu", 1, true) ~= nil) and (t:find("không đủ", 1, true) ~= nil or t:find("thiếu", 1, true) ~= nil)
	end

    local function parseGoldText(value)
        local s = tostring(value or ""):lower():gsub(",", ""):gsub("%s+", "")
        local n, suffix = s:match("([%d%.]+)([kmb]?)")
        n = tonumber(n)
        if not n then return nil end
        local mul = ({ k = 1e3, m = 1e6, b = 1e9 })[suffix or ""] or 1
        return math.floor(n * mul + 0.5)
    end
    -- Vàng hiện còn trong tài khoản (số dư ví), KHÔNG phải vàng cày được trong phiên/trận.
    -- Ưu tiên số liệu server (Data Copy -> Currency.Gold), cache 5s; dự phòng ví trên Topbar, rồi attribute.
    local goldCache, goldCacheAt = nil, 0
    local function readGoldNow()
        if goldCache and os.clock() - goldCacheAt < 5 then return goldCache end
        local ok, data = pcall(function() return getRemote and getRemote:InvokeServer("Data", "Copy") end)
        if ok and type(data) == "table" then
            local slot = data.Slots and data.Slots[player:GetAttribute("Slot") or data.Current_Slot]
            local n = slot and slot.Currency and tonumber(slot.Currency.Gold)
            if n then goldCache, goldCacheAt = n, os.clock() return n end
        end
        local lbl = findPath(playerGui, { "Interface", "Topbar", "Main", "Currencies", "Gold", "Amount" })
        if lbl and lbl.Text then
            local n = parseGoldText(lbl.Text)
            if n then goldCache, goldCacheAt = n, os.clock() return n end
        end
        for _, attr in ipairs({ "Gold", "Symbiote_Gold" }) do
            local n = tonumber(player:GetAttribute(attr))
            if n then goldCache, goldCacheAt = n, os.clock() return n end
        end
        return nil
    end
    -- Rank gear: E- ... S- (16 nấc). Prestige < 5 dừng nâng ở S-; Prestige 5 dừng ở nấc chọn bằng slider "Pres 5: dừng ở Rank"
    Mode.RankList = { "E-", "E", "E+", "D-", "D", "D+", "C-", "C", "C+", "B-", "B", "B+", "A-", "A", "A+", "S-" }
    Mode.RankIdx = {}
    for i, r in ipairs(Mode.RankList) do Mode.RankIdx[r] = i end
    Mode.RankIdx["S"] = #Mode.RankList
    function Mode.rankReached(rank, prestige)
        local idx = rank and Mode.RankIdx[rank]
        if not idx then return false end
        prestige = tonumber(prestige) or tonumber(player:GetAttribute("Prestige")) or 0
        local stopAt = #Mode.RankList
        if prestige >= 5 and Options.Pres5Rank then
            stopAt = math.clamp(math.floor(tonumber(Options.Pres5Rank.Value) or stopAt), 1, #Mode.RankList)
        end
        return idx >= stopAt
    end
    -- Quét nhãn rank trong bảng Equipment; đọc được thì ghi vào Start (lobby) hoặc bảng Start của Wave.
    local function readRankPath()
        local rl = findPath(playerGui, Mode.RANK_PATH)
        if not (rl and rl:IsA("TextLabel") and shown(rl)) then return nil end
        local txt = tostring(rl.Text or ""):gsub("<[^>]*>", ""):upper():gsub("%s+", "")
        local g = txt:match("^%[?([EDCBAS][%+%-]?)%]?$") or txt:match("RANK:?%[?([EDCBAS][%+%-]?)")
            or txt:match("GRADE:?%[?([EDCBAS][%+%-]?)") or txt:match("%[([EDCBAS][%+%-]?)%]")
        if not (g and Mode.RankIdx[g]) then return nil end
        local cur = Mode.inWave() and Mode.WaveStats.rank or Mode.StartGearRank
        if g ~= cur and Mode.SetStartGearRank then Mode.SetStartGearRank(g) end
        return g
    end
    Mode.readRankPath = readRankPath
    task.spawn(function() -- bạn tự mở Equipment cũng quét được (nhẹ: chỉ đọc đúng 1 nhãn)
        while true do
            task.wait(1)
            pcall(readRankPath)
        end
    end)
    local function readWeaponRank()
        do local pathRank = readRankPath() if pathRank then return pathRank end end
        local gradeOrder = { ["E-"] = 0, E = 1, ["E+"] = 2, ["D-"] = 3, D = 4, ["D+"] = 5,
            ["C-"] = 6, C = 7, ["C+"] = 8, ["B-"] = 9, B = 10, ["B+"] = 11,
            ["A-"] = 12, A = 13, ["A+"] = 14, ["S-"] = 15, S = 15 }
        local minLevel = tonumber(player:GetAttribute("WeaponMinLevel"))
        local levelToGrade = { [0] = "E-", [1] = "E", [2] = "E+", [3] = "D-", [4] = "D", [5] = "D+",
            [6] = "C-", [7] = "C", [8] = "C+", [9] = "B-", [10] = "B", [11] = "B+",
            [12] = "A-", [13] = "A", [14] = "A+", [15] = "S-" }
        if minLevel and levelToGrade[math.clamp(math.floor(minLevel), 0, 15)] then
            return levelToGrade[math.clamp(math.floor(minLevel), 0, 15)]
        end
        for _, attr in ipairs({ "WeaponRank", "WeaponGrade", "Rank" }) do
            local value = tostring(player:GetAttribute(attr) or ""):upper():gsub("%s+", "")
            if gradeOrder[value] ~= nil then return value end
        end
        local stat = Mode.StatLabels and Mode.StatLabels.Rank
        if stat then
            local value = tostring(stat.Text or ""):upper():gsub("%s+", "")
            local grade = value:match("RANK:?([EDCBAS][%+%-]?)") or value:match("GRADE:?([EDCBAS][%+%-]?)")
            if grade and gradeOrder[grade] ~= nil then return grade end
        end
        local equip = findPath(playerGui, { "Interface", "Equipment" })
        if equip then
            local nodes = equip:GetDescendants()
            -- Max rank must win even if the panel also lists lower grade examples.
            for _, d in ipairs(nodes) do
                if d:IsA("TextLabel") or d:IsA("TextButton") then
                    local value = tostring(d.Text or ""):upper():gsub("%s+", "")
                    local context = (tostring(d.Name) .. " " .. tostring(d.Parent and d.Parent.Name or "")):upper()
                    if value == "S-" or value:find("[S-]", 1, true) or value:find("GRADE:S-", 1, true)
                        or value:find("RANK:S-", 1, true) or ((context:find("RANK", 1, true) or context:find("GRADE", 1, true)) and value:find("S-", 1, true)) then
                        return "S-"
                    end
                end
            end
            for _, d in ipairs(nodes) do
                if d:IsA("TextLabel") or d:IsA("TextButton") then
                    local value = tostring(d.Text or ""):upper():gsub("%s+", "")
                    local grade = value:match("%[([EDCBAS][%+%-]?)%]") or value:match("GRADE:?([EDCBAS][%+%-]?)")
                        or value:match("RANK:?([EDCBAS][%+%-]?)")
                    if not grade and gradeOrder[value] ~= nil then grade = value end
                    if grade and gradeOrder[grade] ~= nil then return grade end
                end
            end
        end
        return nil
    end

    -- On execute: use the exact Topbar > Equipment button used by Auto Upgrade Gear,
    -- wait for the Equipment panel, then read the gear rank and publish it in Start.
    task.spawn(function()
        task.wait(2)
        local equipmentPanel = findPath(playerGui, { "Interface", "Equipment" })
        local allButton = findPath(playerGui, P_ALL)
        local panelOpen = equipmentPanel and shown(equipmentPanel)
        if not panelOpen then
            local equipmentButton = findPath(playerGui, P_EQUIP)
            if equipmentButton then
                -- Same click path/handler as the Auto Upgrade Gear routine.
                pcall(function() pressUi(equipmentButton) end)
            end
        end
        local started = os.clock()
        local rank
        repeat
            task.wait(0.25)
            rank = readWeaponRank()
            equipmentPanel = findPath(playerGui, { "Interface", "Equipment" })
            allButton = findPath(playerGui, P_ALL)
            panelOpen = equipmentPanel and shown(equipmentPanel)
        until (rank and panelOpen) or os.clock() - started >= 10
        if not rank then rank = readWeaponRank() end
        if Mode.SetStartGearRank then Mode.SetStartGearRank(rank) end
    end)

    local GEAR_STATE_FILE = "DxZHub/gear_block_gold_" .. tostring(player.Name):gsub("[^%w_%-]", "_") .. ".txt"
    Mode.gearBlockedGold = nil
    Mode.lobbyGearStopped = false -- bật khi thấy thông báo thiếu vàng; vào lại lobby (script chạy lại) mới nâng tiếp
    pcall(function() -- xoá file chặn cũ (bản trước chặn theo số vàng)
        if isfile and writefile and isfile(GEAR_STATE_FILE) then writefile(GEAR_STATE_FILE, "") end
    end)
    if Toggles.KaitunToggle and Toggles.KaitunToggle.Value then
        Mode.kaitunWaitGear = true
        if Mode.gearBlockedGold then pcall(function() Options.LobbyAfterMatches:SetValue(Options.KaitunMatches and Options.KaitunMatches.Value or 10) end) end
    end
    local function saveGearBlock()
        pcall(function()
            if makefolder and isfolder and not isfolder("DxZHub") then makefolder("DxZHub") end
            if writefile then
                if Mode.gearBlockedGold then writefile(GEAR_STATE_FILE, tostring(Mode.gearBlockedGold))
                else writefile(GEAR_STATE_FILE, "") end
            end
        end)
    end

	local function goldLabels()
		local set = {}
		for i, d in ipairs(playerGui:GetDescendants()) do
			if i % 1500 == 0 then task.wait() end
			if d:IsA("TextLabel") and d.Text ~= "" and isGoldMsg((d.Text:gsub("<[^>]*>", ""))) and shown(d) then set[d] = true end
		end
		return set
	end

	-- chờ nút All hiện; chưa hiện thì bấm tab Equipment_Upgrades. Trả nút All hoặc nil
	function Mode.ensureAll(secs)
		local t0, tabs = os.clock(), 0
		while os.clock() - t0 < secs do
			local all = findPath(playerGui, P_ALL)
			if all and shown(all) then return all end
			local tab = findPath(playerGui, P_TAB)
			if tab and shown(tab) and tabs < 3 and os.clock() - t0 > 0.8 * (tabs + 1) then
				tabs += 1
				pressUi(tab)
			end
			task.wait(0.2)
		end
		return nil
	end

	-- nút "nâng cấp All" đang hiện?
	function Mode.gearAllVisible()
		local all = findPath(playerGui, P_ALL)
		return all ~= nil and shown(all)
	end

	-- bấm All liên tục tới khi báo thiếu tiền. Trả "nogold" | "closed" | "timeout" | "stopped"
	function Mode.upgradeAll(keepGoing, maxSecs, maxPresses)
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
		local t0, lastScan, result = os.clock(), os.clock(), "timeout"
		local presses = 0
		while keepGoing() and os.clock() - t0 < maxSecs do
			if maxPresses and presses >= maxPresses then result = "limit" break end
            local rank = readWeaponRank()
            if Mode.rankReached(rank) then result = "maxrank" break end
            if not rank then result = "rankunknown" break end
			local all = findPath(playerGui, P_ALL)
			if not (all and shown(all)) then result = "closed" break end
			pressUi(all)
			presses += 1
			task.wait(0.25)
			if goldHit then result = "nogold" break end
			if os.clock() - lastScan >= 2 then -- dự phòng: nhãn tái sử dụng, event không bắn
				lastScan = os.clock()
				local cur, newMsg = goldLabels(), false
				for lbl in pairs(cur) do if not prev[lbl] then newMsg = true end end
				if newMsg then result = "nogold" break end
				prev = cur
			end
		end
		conn:Disconnect()
		if result == "timeout" and not keepGoing() then result = "stopped" end
		return result
	end

	local function say(t) Library:Notify({ Title = "Nâng cấp gear", Description = t, Time = 4 }) end

    -- Prestige chỉ khi đã đủ vàng theo bậc kế tiếp và nút Prestige thật sự hiện trong UI.
    local prestigeBusy, prestigeAt = false, 0
    local prestigeChoices, prestigeRolled = nil, false
    local function tryAutoPrestige()
        if prestigeBusy or (Toggles.AutoThunder and Toggles.AutoThunder.Value) or not (Toggles.AutoPrestige and Toggles.AutoPrestige.Value) or game.PlaceId ~= LOBBY_PLACE then return end
        if os.clock() - prestigeAt < 20 then return end
        local prestige = tonumber(player:GetAttribute("Prestige"))
        if not prestige then
            local ok, data = pcall(function() return getRemote and getRemote:InvokeServer("Data", "Copy") end)
            if ok and type(data) == "table" then
                local slot = data.Slots and data.Slots[player:GetAttribute("Slot") or data.Current_Slot]
                prestige = tonumber(slot and slot.Progression and slot.Progression.Prestige)
            end
        end
        if prestige == nil then return end
        prestige = math.clamp(math.floor(prestige), 0, 5)
        if prestige >= 5 then return end
        -- vàng: đọc số trên HUD lobby (Topbar), không có thì dùng số liệu server
        local hudLbl = findPath(playerGui, { "Interface", "Topbar", "Main", "Currencies", "Gold", "Amount" })
        local gold = hudLbl and hudLbl.Text and parseGoldText(hudLbl.Text) or readGoldNow()
        local goldOpt = Options["PresGold" .. prestige]
        local required = goldOpt and tonumber(goldOpt.Value) or ((prestige + 1) * 200000000)
        if not gold or gold < required then return end
        local button = findPath(playerGui, { "Interface", "Equipment", "Prestige", "B_Prestige" })
        if not (button and shown(button) and button.Visible) then return end
        prestigeBusy = true
        prestigeAt = os.clock()
        Mode.kaitunWaitGear = true
        if not prestigeRolled then
            prestigeRolled = true
            local okTalents, root, rolled = pcall(function()
                return getRemote:InvokeServer("S_Equipment", "Talents")
            end)
            prestigeChoices = rolled
            if type(prestigeChoices) ~= "table" and type(root) == "table" then
                prestigeChoices = root.Talents or root
            end
            if not okTalents then prestigeChoices = nil end
        end
        local choices = prestigeChoices
        local talent
        if type(choices) == "table" then
            local okBook, book = pcall(function()
                return require(game:GetService("ReplicatedStorage").Modules.Storage.Memories).Talents
            end)
            if okBook and type(book) == "table" then
                local stars = -1
                for _, id in pairs(choices) do
                    for _, group in pairs(book) do
                        local info = type(group) == "table" and group[tostring(id)]
                        if type(info) == "table" and info.Tag and (tonumber(info.Stars) or 0) > stars then
                            talent, stars = info.Tag, tonumber(info.Stars) or 0
                        end
                    end
                end
            end
        end
        if talent then
            local okPrestige, result, memories = pcall(function()
                return getRemote:InvokeServer("S_Equipment", "Prestige", {
                    Boosts = ((Options["PresBoost" .. prestige] and Options["PresBoost" .. prestige].Value) or "Luck") .. " Boost", Talents = talent
                })
            end)
            if okPrestige and ((type(result) == "table" and memories ~= nil) or result == true) then
                say(("Prestige %d → %d hoàn tất"):format(prestige, prestige + 1))
                task.delay(5, function()
                    local r = readWeaponRank()
                    local p = tonumber(player:GetAttribute("Prestige")) or (prestige + 1)
                    if p >= 1 and (r == "S-" or r == "S") and Toggles.KaitunToggle and Toggles.KaitunToggle.Value
                        and Toggles.AutoThunder and not Toggles.AutoThunder.Value then
                        pcall(function() Toggles.AutoThunder:SetValue(true) end)
                        if Mode.KaitunStatus then Mode.KaitunStatus("Prestige 1+ / Rank S-: starting Thunder Spear quests") end
                    end
                end)
                prestigeChoices, prestigeRolled = nil, false
                task.wait(4)
            else
                say("Server chưa chấp nhận Prestige; sẽ thử lại sau")
            end
        else
            say("Không đọc được lựa chọn Memory; bỏ qua Prestige lần này")
        end
        prestigeBusy = false
        Mode.kaitunWaitGear = false
    end

	-- Lobby: chỉ tạo vòng lặp ở lobby (Mission / Raid / Wave không chạy gì cả, đỡ lag)
	if game.PlaceId == LOBBY_PLACE then
		local cooldownUntil = 0
		task.spawn(function()
			while true do
				task.wait(1)
				pcall(tryAutoPrestige)
                if Toggles.KaitunToggle and Toggles.KaitunToggle.Value
                    and (tonumber(player:GetAttribute("Prestige")) or 0) >= 5 then
                    local finalRank = readWeaponRank()
                    if Mode.rankReached(finalRank, 5) then
                        pcall(function() Toggles.AutoUpgradeLobby:SetValue(false) end)
                        pcall(function() Toggles.AutoPrestige:SetValue(false) end)
                        if Mode.KaitunStatus then Mode.KaitunStatus("Completed: Prestige 5 + Rank S-") end
                        pcall(function() Toggles.KaitunToggle:SetValue(false) end)
                    end
                end
				local tg = Toggles.AutoUpgradeLobby
				if not (tg and tg.Value) or os.clock() < cooldownUntil then continue end
				pcall(function()
                    local kaitun = Toggles.KaitunToggle and Toggles.KaitunToggle.Value
                    local rank = readWeaponRank()
                    local currentPrestige = tonumber(player:GetAttribute("Prestige")) or 0
                    if kaitun and currentPrestige >= 5 and Mode.rankReached(rank, currentPrestige) then
                        pcall(function() Toggles.AutoUpgradeLobby:SetValue(false) end)
                        pcall(function() Toggles.AutoPrestige:SetValue(false) end)
                        if Mode.KaitunStatus then Mode.KaitunStatus("Completed: Prestige 5 + Rank S-") end
                        pcall(function() Toggles.KaitunToggle:SetValue(false) end)
                        return
                    end
                    if kaitun and currentPrestige >= 1 and (rank == "S-" or rank == "S")
                        and Toggles.AutoThunder and not Toggles.AutoThunder.Value then
                        pcall(function() Toggles.AutoThunder:SetValue(true) end)
                        if Mode.KaitunStatus then Mode.KaitunStatus("Prestige 1+ / Rank S-: starting Thunder Spear quests") end
                    end
                    if Mode.rankReached(rank) then
                        pcall(function()
                            if makefolder and isfolder and not isfolder("DxZHub") then makefolder("DxZHub") end
                            if writefile then writefile("DxZHub/kaitun_sminus_" .. tostring(player.Name):gsub("[^%w_%-]", "_") .. ".txt", tostring(player.Name) .. "|S-") end
                        end)
                        if Toggles.AutoUpgradeLobby.Value then Toggles.AutoUpgradeLobby:SetValue(false) end
                        Mode.gearBlockedGold = nil
                        saveGearBlock()
                        Mode.kaitunWaitGear = false
                        if kaitun then pcall(function() Options.LobbyAfterMatches:SetValue(Options.KaitunMatches and Options.KaitunMatches.Value or 20) end) end
                        cooldownUntil = os.clock() + 30
                        return
                    end
                    local currentGold = readGoldNow()
                    if Mode.lobbyGearStopped then -- đã báo thiếu vàng ở lobby này: không nâng nữa tới lần vào lobby sau
                        Mode.kaitunWaitGear = false
                        cooldownUntil = os.clock() + 3
                        return
                    end
                    if kaitun then Mode.kaitunWaitGear = true end
					-- 1) có nút Gear_Up không
					if not findPath(playerGui, P_GEARUP) then
                        Mode.kaitunWaitGear = false
						cooldownUntil = os.clock() + 3
						return
					end
					-- 2) chưa thấy nút All thì bấm Topbar > Equipment, đợi nút All hiện
					local all = findPath(playerGui, P_ALL)
					if not (all and shown(all)) then
						local eq = findPath(playerGui, P_EQUIP)
if not eq then
							say("Không thấy nút Equipment trên thanh trên")
                            Mode.kaitunWaitGear = false
							cooldownUntil = os.clock() + 10
							return
						end
						pressUi(eq)
						all = Mode.ensureAll(4)
						if not all then
                            Mode.kaitunWaitGear = false
							cooldownUntil = os.clock() + 1 -- vòng sau bấm lại Equipment
							return
						end
					end
                    rank = readWeaponRank()
                    if Mode.rankReached(rank) then
                        say("Gear đã đạt S- - dừng nâng cấp vĩnh viễn")
                        if Mode.KaitunStatus then Mode.KaitunStatus("Gear rank S- reached - upgrade disabled") end
                        if tg.Value then tg:SetValue(false) end
                        Mode.kaitunWaitGear = false
                        if kaitun then pcall(function() Options.LobbyAfterMatches:SetValue(Options.KaitunMatches and Options.KaitunMatches.Value or 20) end) end
                        cooldownUntil = os.clock() + 30
                        return
                    elseif not rank then
                        say("Chưa đọc được Rank trong bảng Gear - không bấm Upgrade All")
                        if Mode.KaitunStatus then Mode.KaitunStatus("Rank not detected - upgrade paused") end
                        Mode.kaitunWaitGear = false
                        cooldownUntil = os.clock() + 10
                        return
                    end
					-- 3) bấm All liên tục tới khi báo không đủ vàng
					local res = Mode.upgradeAll(function() return tg.Value and game.PlaceId == LOBBY_PLACE end, 90)
                    if res == "nogold" then
                        Mode.lobbyGearStopped = true
                        say("Không đủ vàng - dừng nâng gear tới lần vào lobby sau")
                        if Mode.KaitunStatus then Mode.KaitunStatus("Not enough Gold - farming one mission before retry") end
                        Mode.kaitunWaitGear = false
                        if kaitun then pcall(function() Options.LobbyAfterMatches:SetValue(Options.KaitunMatches and Options.KaitunMatches.Value or 10) end) end
                        cooldownUntil = os.clock() + 5
                    elseif res == "maxrank" then
                        say("Gear đã đạt S- - dừng nâng cấp vĩnh viễn")
                        if Mode.KaitunStatus then Mode.KaitunStatus("Gear rank S- reached - upgrade disabled") end
                        if tg.Value then tg:SetValue(false) end
                        Mode.kaitunWaitGear = false
                        if kaitun then pcall(function() Options.LobbyAfterMatches:SetValue(Options.KaitunMatches and Options.KaitunMatches.Value or 20) end) end
                        cooldownUntil = os.clock() + 30
                    elseif res == "rankunknown" then
                        say("Chưa đọc được Rank - không bấm nâng để tránh nâng nhầm")
                        if Mode.KaitunStatus then Mode.KaitunStatus("Rank not detected - upgrade paused") end
                        Mode.kaitunWaitGear = false
                        cooldownUntil = os.clock() + 10
                    else
                        Mode.kaitunWaitGear = false
                        if kaitun and Mode.KaitunStatus and res ~= "stopped" then Mode.KaitunStatus("Gear check complete - starting next cycle") end
                        if kaitun and res ~= "stopped" then pcall(function() Options.LobbyAfterMatches:SetValue(Options.KaitunMatches and Options.KaitunMatches.Value or 20) end) end
                        cooldownUntil = os.clock() + 5
                    end
				end)
			end
		end)
	end
end


-- Nội dung auto execute: y nguyên đoạn bạn đưa (key system Vampauth). Sửa script_key ở đây khi cần đổi key.
local EXEC_BODY = [[script_key="PASTE-YOUR-KEY-HERE";
loadstring(game:HttpGet("https://vampauth.com/v1/loaders/b0083f5a10a62a670bcadde96699b13b.lua"))()]]

do
-- tự lưu script vào thư mục autoexec của executor (chạy tự động mỗi lần mở game)
local AE_MARK = "DxZHub | by duonnezVietNam"
local AE_NAME = "DxZHub.lua"
local AE_MARKS = { AE_MARK, "Dx21Hub | by duonnne and Datevade21", "DxZHub" } -- chấp nhận cả tiêu đề cũ

local function aeFolder()
	if not (isfolder and makefolder and writefile) then return nil end
	for _, n in ipairs({ "autoexec", "Autoexec", "autoexecute", "Autoexecute", "AutoExec" }) do
		local ok, has = pcall(isfolder, n)
		if ok and has then return n end
	end
	pcall(makefolder, "autoexec")
	local ok, has = pcall(isfolder, "autoexec")
	return (ok and has) and "autoexec" or nil
end

-- tìm file script của mình trong workspace executor (file có dòng tiêu đề Dx21Hub)
local function findSelfSource()
	if not (listfiles and readfile) then return nil end
	local function scan(dir, depth)
		local okL, files = pcall(listfiles, dir)
		if not okL or type(files) ~= "table" then return nil end
		for _, f in ipairs(files) do
			local low = tostring(f):lower()
			if not low:find("autoexec", 1, true) then
				local isF = false
				pcall(function() isF = isfile and isfile(f) end)
				if isF and (low:match("%.lua$") or low:match("%.txt$") or low:match("%.luau$")) then
					local okR, src = pcall(readfile, f)
					if okR and type(src) == "string" and #src > 5000 then
						local head = src:sub(1, 1500)
						for _, m in ipairs(AE_MARKS) do
							if head:find(m, 1, true) then return src, f end
						end
					end
				elseif depth > 0 and not isF then
					local r, rf = scan(f, depth - 1)
					if r then return r, rf end
				end
			end
		end
		return nil
	end
	local r, rf = scan("", 3)
	if r then return r, rf end
	-- thử thêm vài thư mục workspace hay gặp trên mobile
	for _, d in ipairs({ "workspace", "Workspace", "scripts", "Scripts" }) do
		local okD, isD = pcall(function() return isfolder and isfolder(d) end)
		if okD and isD then
			r, rf = scan(d, 3)
			if r then return r, rf end
		end
	end
	return nil
end

local function saveAutoexec(silent)
	local function say(t, d)
		if not silent then Library:Notify({ Title = "Autoexec", Description = d, Time = 5 }) end
	end
	local folder = aeFolder()
	if not folder then say(t, "Executor không có writefile/thư mục autoexec") return false end

	local body = ("-- %s (autoexec)\nrepeat task.wait() until game:IsLoaded()\n%s\n"):format(AE_MARK, EXEC_BODY)
	if not body then
		say(t, "Không tìm thấy file script trong workspace. Lưu file script (có dòng đầu '" .. AE_MARK .. "') vào thư mục workspace của executor, hoặc điền Link raw script")
		return false
	end

	local path = folder .. "/" .. AE_NAME
	local same = false
	pcall(function() same = isfile and isfile(path) and readfile(path) == body end)
	if same then return true end
	local ok = pcall(writefile, path, body)
	if ok then say(t, "Đã lưu vào " .. path) else say(t, "Ghi file thất bại") end
	return ok
end

task.defer(function()
	task.wait(3)
	if Toggles.AutoExecute and Toggles.AutoExecute.Value then pcall(saveAutoexec, true) end
end)

end -- do (autoexec)
-- Webhook
local WebhookGroup = Tabs.Stats:AddRightGroupbox("Discord Webhook")
WebhookGroup:AddToggle("WebhookOn", { Text = Mode.T("Send Webhook Each Match"), Default = false })
WebhookGroup:AddToggle("WebhookHideName", { Text = Mode.T("Hide Name"), Default = false })
WebhookGroup:AddToggle("WebhookPing", { Text = Mode.T("Ping on Drops"), Default = false })
WebhookGroup:AddDropdown("WebhookPingItems", { Text = Mode.T("Items to Ping"),
	Values = { "Scroll", "Mythical", "Legendary", "Divine", "Serum" }, Default = {}, Multi = true,
	Tooltip = "Để trống = ping mọi đồ hiếm (Legendary trở lên)" })
WebhookGroup:AddInput("WebhookUrl", {
	Default = "",
	Text = Mode.T("Discord Webhook URL"),
	Placeholder = "",
})
WebhookGroup:AddButton({ Text = Mode.T("Send Test"), Func = function() if sendWebhook then sendWebhook(true) end end })

-- Settings: di chuyển + anti afk
local MoveGroup = Tabs.Settings:AddLeftGroupbox(Mode.T("Movement"))
MoveGroup:AddToggle("SpeedOn", { Text = Mode.T("Speed"), Default = false })
MoveGroup:AddSlider("SpeedVal", { Text = Mode.T("Walk Speed"), Default = 50, Min = 16, Max = 300, Rounding = 0 })
MoveGroup:AddToggle("JumpOn", { Text = Mode.T("High Jump"), Default = false })
MoveGroup:AddSlider("JumpVal", { Text = Mode.T("Jump Power"), Default = 100, Min = 50, Max = 500, Rounding = 0 })
MoveGroup:AddToggle("AntiAFK", { Text = Mode.T("Anti AFK"), Default = true })
-- (AutoHideUI đã chuyển sang nhóm Chung)

Mode.GeneralGroup:AddLabel(Mode.T("Menu Toggle")):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu keybind" })
Library.ToggleKeybind = Options.MenuKeybind

------------------------------------------------------------------ Auto chọn slot (Title_Screen) -> đóng bảng Roblox -> Auto Return Lobby
do
	local ENTRY_PLACES = { [13379208636] = true, [15393224326] = true } -- title/customisation places
	local CoreGui = game:GetService("CoreGui")
	local alive = true

	local SlotGroup = Tabs.Settings:AddRightGroupbox(Mode.T("Slot & Lobby"))
	SlotGroup:AddToggle("AutoSlot", { Text = Mode.T("Auto Slot"), Default = false,
		Tooltip = "Tự chọn slot khi vào màn hình Title" })
	SlotGroup:AddDropdown("SlotPick", { Text = Mode.T("Slot"), Values = { "A", "B", "C" }, Default = 1 })
	SlotGroup:AddToggle("AutoLobby", { Text = Mode.T("Auto Lobby"), Default = false,
		Tooltip = "Sau khi Auto Slot chọn xong, chuyển về Lobby (PlaceId 14916516914)" })
	Mode.stubT("SlotCloseOverlay", true)
	local slotStatus = SlotGroup:AddLabel(Mode.T("Slot Status") .. ": Idle", true)

	local function say(t)
		pcall(function() slotStatus:SetText(Mode.T("Slot Status") .. ": " .. t) end)
	end

	local function strip(t) return (tostring(t or ""):gsub("<[^>]*>", "")) end

	local function tap(kc)
		VIM:SendKeyEvent(true, kc, false, game)
		task.wait(0.05)
		VIM:SendKeyEvent(false, kc, false, game)
	end

	-- đi theo chuỗi tên con từ PlayerGui: chain("Interface", "Title_Screen", ...)
	local function chain(...)
		local cur = playerGui
		for _, n in ipairs({ ... }) do
			cur = cur and cur:FindFirstChild(n)
			if not cur then return nil end
		end
		return cur
	end

	-- hiện thật sự (mọi tổ tiên đều Visible / Enabled) trong cây gốc root
	local function shownIn(obj, root)
		local cur = obj
		while cur and cur ~= root do
			if cur:IsA("GuiObject") and not cur.Visible then return false end
			if cur:IsA("ScreenGui") and not cur.Enabled then return false end
			cur = cur.Parent
		end
		return cur == root
	end

	-- bấm nút: fire (bắn mọi signal) -> Enter -> chuột ảo, đổi kiểu theo số lần thử
	local SIGS = { "MouseButton1Click", "Activated", "MouseButton1Down", "MouseButton1Up" }
	local function fireAll(btn)
		local fired = false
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
	local function enterPress(btn)
		if GuiService.MenuIsOpen then tap(Enum.KeyCode.Escape) task.wait(0.1) end
		GuiService.SelectedObject = btn
		task.wait(0.05)
		tap(Enum.KeyCode.Return)
		task.wait(0.03)
		if GuiService.SelectedObject == btn then GuiService.SelectedObject = nil end
	end
	local function mousePress(btn)
		local sg = btn:FindFirstAncestorWhichIsA("ScreenGui")
		local dy = (sg and sg.IgnoreGuiInset) and 0 or GuiService:GetGuiInset().Y
		local p = btn.AbsolutePosition + btn.AbsoluteSize / 2
		VIM:SendMouseButtonEvent(p.X, p.Y + dy, 0, true, game, 1)
		task.wait(0.05)
		VIM:SendMouseButtonEvent(p.X, p.Y + dy, 0, false, game, 1)
	end
	local MODES = { "fire", "enter", "mouse" }
	local function press(btn, n)
		if not btn:IsA("GuiButton") then mousePress(btn) return end
		local m = MODES[((n or 1) - 1) % #MODES + 1]
		if m == "fire" then
			if not fireAll(btn) then mousePress(btn) end
		elseif m == "enter" then
			enterPress(btn)
		else
			mousePress(btn)
		end
	end

	-- nút của 1 slot: Select_<X> (đã mở) hoặc Purchase_<X> (chưa mở)
	local function slotButtons(slot)
		local sel = chain("Interface", "Title_Screen", "Slots", slot, "Select_" .. slot)
		local buy = chain("Interface", "Title_Screen", "Slots", slot, "Purchase_" .. slot)
		local selOn = sel ~= nil and sel:IsA("GuiObject") and shownIn(sel, playerGui)
		local buyOn = buy ~= nil and buy:IsA("GuiObject") and shownIn(buy, playerGui)
		return sel, selOn, buy, buyOn
	end

	-- ----- tìm nút đóng (X / Close) của bảng Roblox trong CoreGui
	local function btnText(b)
		local t = b:IsA("TextButton") and strip(b.Text) or ""
		if t == "" then
			for _, c in ipairs(b:GetDescendants()) do
				if c:IsA("TextLabel") then t = strip(c.Text) break end
			end
		end
		return t
	end
	local function closeCandidates(all)
		local ours = Library.ScreenGui
		local list = {}
		local ok, desc = pcall(function() return CoreGui:GetDescendants() end)
		if not ok then return list end
		for i, d in ipairs(desc) do
			if i % 3000 == 0 then task.wait() end
			if d:IsA("GuiButton") and not (ours and d:IsDescendantOf(ours)) and d.AbsoluteSize.X > 0 and shownIn(d, CoreGui) then
				local nm, tx = d.Name:lower(), btnText(d):lower()
				local isClose = nm:find("close", 1, true) ~= nil or nm:find("exit", 1, true) ~= nil or nm == "x"
					or tx == "x" or tx == "×" or tx == "✕" or tx == "✖" or tx == "close" or tx == "đóng" or tx == "dong"
				if isClose or all then
					local sg = d:FindFirstAncestorWhichIsA("ScreenGui")
					local sgn = sg and sg.Name:lower() or ""
					local score = 0
					if sgn:find("prompt", 1, true) or sgn:find("purchase", 1, true) or sgn:find("promo", 1, true)
						or sgn:find("modal", 1, true) or sgn:find("dialog", 1, true) or sgn:find("invite", 1, true) then
						score = 2
					end
					if isClose then score += 1 end
					list[#list + 1] = { btn = d, score = score, close = isClose, text = btnText(d), path = d:GetFullName() }
				end
			end
		end
		table.sort(list, function(a, b)
			if a.score ~= b.score then return a.score > b.score end
			return a.btn.AbsolutePosition.Y < b.btn.AbsolutePosition.Y
		end)
		return list
	end

	-- đợi bảng Roblox hiện (tối đa 6s), rồi bấm nút đóng tới khi hết (tối đa 12 lần)
	local function dismissRobloxOverlay()
		local t0 = os.clock()
		local first
		while os.clock() - t0 < 6 and alive do
			local c = closeCandidates(false)
			if #c > 0 then first = c[1] break end
			task.wait(0.4)
		end
		if not first then
			say("Roblox overlay close button not found (CoreGui)")
			return false
		end
		local pressed = 0
		while pressed < 12 and alive do
			local c = closeCandidates(false)
			if #c == 0 then break end
			pressed += 1
			say(("Đóng bảng Roblox: bấm %s"):format(c[1].btn.Name))
			pcall(press, c[1].btn, pressed)
			task.wait(0.6)
		end
		local left = #closeCandidates(false)
		say(left == 0 and "Roblox overlay closed" or "Roblox overlay is still visible - dump CoreGui and review it")
		return left == 0
	end

	-- ----- luồng chọn slot
	local slotBusy = false
	local function runSlot()
		if slotBusy then return end
		slotBusy = true
		local ok, err = pcall(function()
			do -- [v7e] chỉ chạy Auto Slot / Auto Lobby SAU khi UI đã hiện xong (đọc toggle lúc đó, không phải lúc mới load)
				local w0 = os.clock()
				while Library.IntroBusy and os.clock() - w0 < 120 and alive do task.wait(0.2) end
				if not alive then return end
				if not (Toggles.AutoSlot and Toggles.AutoSlot.Value) then return end
			end
			local slot = Options.SlotPick.Value
			local sel, selOn, buy, buyOn
			local t0 = os.clock()
			repeat
				sel, selOn, buy, buyOn = slotButtons(slot)
				if selOn or buyOn then break end
				task.wait(0.5)
			until os.clock() - t0 > 30 or not alive

			if not selOn then
				if buyOn then
					say(("Slot %s is locked (Purchase only). The script will not buy it - choose another slot."):format(slot))
					Library:Notify({ Title = "Chọn slot", Description = "Slot " .. slot .. " chưa mở (đang hiện Purchase), không tự mua", Time = 8 })
				else
					say(("Could not find the Select button for slot %s (not on the Title screen?)"):format(slot))
					Library:Notify({ Title = "Chọn slot", Description = "Không thấy màn hình chọn slot " .. slot, Time = 6 })
				end
				return
			end

			say(("Selecting slot %s..."):format(slot))
			local n = 0
			while n < 9 and alive and sel.Parent and shownIn(sel, playerGui) do
				n += 1
				pcall(press, sel, n)
				local t1 = os.clock()
				while os.clock() - t1 < 0.8 and sel.Parent and shownIn(sel, playerGui) do task.wait(0.05) end
			end
			if sel.Parent and shownIn(sel, playerGui) then
				say(("Select_%s remained visible after %d attempts"):format(slot, n))
				Library:Notify({ Title = "Chọn slot", Description = "Bấm Select không ăn", Time = 6 })
				return
			end
			say(("Selected slot %s"):format(slot))

			if Toggles.SlotCloseOverlay.Value then dismissRobloxOverlay() end

			-- Nút Select đôi khi chỉ đổi UI; gọi remote giống AOTRFree làm fallback.
			local waitSlot = os.clock() + 4
			while os.clock() < waitSlot and not player:GetAttribute("Slot") do task.wait(0.2) end
			if not player:GetAttribute("Slot") and getRemote then
				pcall(function() getRemote:InvokeServer("Functions", "Select", slot) end)
			end
			local selectedUntil = os.clock() + 5
			while os.clock() < selectedUntil and not player:GetAttribute("Slot") do task.wait(0.2) end
			if Toggles.AutoLobby and Toggles.AutoLobby.Value and game.PlaceId ~= LOBBY_PLACE then
				say("Auto Lobby: teleporting to PlaceId " .. tostring(LOBBY_PLACE) .. "...")
				task.wait(0.5)
				task.spawn(Mode.returnLobby)
			end
		end)
		if not ok then say("Script error: " .. tostring(err)) end
		slotBusy = false
	end

	-- (đã bỏ các nút bấm Chọn slot / Về lobby ngay / Dump CoreGui)

	-- tự chạy khi vào game ở place có màn hình Title (đợi config autoload xong)
	if ENTRY_PLACES[game.PlaceId] then
		task.spawn(function()
			task.wait(4) -- chờ Title_Screen và config autoload
			if alive and Toggles.AutoSlot and Toggles.AutoSlot.Value then runSlot() end
		end)
		Toggles.AutoSlot:OnChanged(function()
			if alive and Toggles.AutoSlot.Value then task.spawn(runSlot) end
		end)
	end

	Library:OnUnload(function() alive = false end)
end -- do (auto slot / auto lobby)

local T = Mode.T
------------------------------------------------------------------ [tích hợp roll.lua] Roll tộc + Auto chọn slot (màn hình Title)
-- Roll tộc: bấm nút ROLL trên giao diện, chờ animation chạy xong mới đọc tộc; ra tộc đã chọn thì dừng + webhook.
-- Auto chọn slot: Interface.Title_Screen.Slots.<A/B/C>.Select_<X> -> đóng bảng Roblox (CoreGui) -> Return Lobby.
do
local LEGENDARY = { "Yeager", "Ackerman", "Reiss", "Helos", "Fritz" }
local MYTHICAL_WORDS = { "mythical", "huyền thoại", "thần thoại" }
local SETTLE = 0.001     -- chờ kết quả đứng yên tối thiểu (giây) - CHỈ chỉnh ở đây, không có trong UI
local GRACE = 0.3        -- nếu chữ tộc chưa đổi so với trước khi bấm thì chờ tối thiểu chừng này (tránh đọc trước khi animation bắt đầu)
local MAX_WAIT = 25      -- tối đa chờ 1 lần roll (giây)
local ACCEPT_WAIT = 3    -- sau khi bấm mà không thấy gì đổi trong chừng này giây => bấm chưa ăn
local ENTRY_PLACE = 13379208636   -- place có màn hình Title / Customisation (roll tộc)
local state = { alive = true, running = false, loopActive = false, rolls = 0 }

local RollTab = Tabs.Roll
local RollGroup = RollTab:AddLeftGroupbox(T("Family Roll"))
local statusLabel = RollGroup:AddLabel("Chưa bắt đầu", true)
RollGroup:AddDropdown("TargetFamilies", {
	Text = T("Dừng ở tộc"),
	Values = LEGENDARY,
	Multi = true,
})
RollGroup:AddToggle("StopMythical", { Text = T("Stop at Mythical"), Default = true })
RollGroup:AddToggle("RollEvenIfOwned", { Text = T("Roll Even If Owned"), Default = false })
RollGroup:AddSlider("RollDelay", { Text = T("Nghỉ roll (giây)"), Default = 0.3, Min = 0.05, Max = 3, Rounding = 2 })
RollGroup:AddToggle("AutoRoll", { Text = T("Auto Family Roll"), Default = false })

-- webhook roll dùng chung ô link của tab Webhook, công tắc riêng
WebhookGroup:AddToggle("RollWebhookOn", { Text = T("Webhook Roll"), Default = true })

------------------------------------------------------------------ tiện ích
local LOG = {}
local function log(msg)
	LOG[#LOG + 1] = ("[%.1f] %s"):format(os.clock() % 10000, msg)
	if #LOG > 400 then table.remove(LOG, 1) end
	print("[DxZ Roll] " .. msg)
end
local function notify(title, desc, t)
	pcall(function() Library:Notify({ Title = title, Description = desc, Time = t or 3 }) end)
end
local function setStatus(t) pcall(function() statusLabel:SetText(t) end) end

local function stripTags(s)
	return (tostring(s or ""):gsub("<[^>]*>", ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function isShown(obj)
	local cur = obj
	while cur and cur ~= playerGui do
		if cur:IsA("GuiObject") and not cur.Visible then return false end
		if cur:IsA("ScreenGui") and not cur.Enabled then return false end
		cur = cur.Parent
	end
	return cur == playerGui
end

local function chain(...)
	local cur = playerGui
	for _, n in ipairs({ ... }) do
		cur = cur and cur:FindFirstChild(n)
	end
	return cur
end

------------------------------------------------------------------ tìm nút ROLL / số lượt / nhãn tộc
local function familyFrame() return chain("Interface", "Customisation", "Family") end

local function findRollButton()
	local b = chain("Interface", "Customisation", "Family", "Buttons_2", "Roll")
	if b and isShown(b) then return b end
	-- dự phòng: quét chữ "ROLL (n)" rồi lấy nút bao quanh
	local root = familyFrame() or playerGui
	for _, o in ipairs(root:GetDescendants()) do
		if (o:IsA("TextLabel") or o:IsA("TextButton")) and isShown(o) then
			if stripTags(o.Text):lower():find("^%s*roll%s*%(%s*%d+%s*%)") then
				if o:IsA("GuiButton") then return o end
				local cur, hops = o.Parent, 0
				while cur and cur ~= playerGui and hops < 4 do
					if cur:IsA("GuiButton") then return cur end
					cur, hops = cur.Parent, hops + 1
				end
				return o
			end
		end
	end
	return nil
end

local function readCount()
	local root = familyFrame() or playerGui
	for _, o in ipairs(root:GetDescendants()) do
		if (o:IsA("TextLabel") or o:IsA("TextButton")) and isShown(o) then
			local n = stripTags(o.Text):lower():match("^%s*roll%s*%(%s*(%d+)%s*%)")
			if n then return tonumber(n) end
		end
	end
	return nil
end

local function titleText()
	local t = chain("Interface", "Customisation", "Family", "Family", "Title")
	if t and t:IsA("TextLabel") then return stripTags(t.Text) end
	-- dự phòng: nhãn dạng "TÊN (độ hiếm)" trong khung Family
	local root = familyFrame()
	if root then
		for _, o in ipairs(root:GetDescendants()) do
			if o:IsA("TextLabel") and isShown(o) then
				local s = stripTags(o.Text)
				local name, tag = s:match("^%s*([^%(]+)%s*%(([^%)]+)%)%s*$")
				if name and tag and tag:find("%a") and not name:lower():find("roll") then return s end
			end
		end
	end
	return nil
end

local function parse(fam)
	local name = (fam:match("^%s*([^%(]-)%s*%(") or fam):gsub("^%s+", ""):gsub("%s+$", "")
	local rarity = fam:match("%((.-)%)") or ""
	return name, rarity
end

------------------------------------------------------------------ bấm nút (3 kiểu, tự đổi nếu không ăn)
local MODES = { "select", "signal", "mouse" }
local modeIdx = 1

local function tapKey(kc)
	VIM:SendKeyEvent(true, kc, false, game)
	VIM:SendKeyEvent(false, kc, false, game)
end

local function pressSelect(btn)
	if GuiService.MenuIsOpen then
		tapKey(Enum.KeyCode.Escape)
		task.wait(0.1)
	end
	GuiService.SelectedObject = btn
	task.wait(0.05)
	tapKey(Enum.KeyCode.Return)
end

local function pressSignal(btn)
	if typeof(getconnections) == "function" then
		for _, sig in ipairs({ "MouseButton1Click", "Activated", "MouseButton1Down" }) do
			local ok, conns = pcall(getconnections, btn[sig])
			if ok and #conns > 0 then
				for _, c in ipairs(conns) do pcall(function() c:Fire() end) end
				return true
			end
		end
	end
	if typeof(firesignal) == "function" then
		return pcall(firesignal, btn.MouseButton1Click)
	end
	return false
end

local function pressMouse(btn)
	local sg = btn:FindFirstAncestorWhichIsA("ScreenGui")
	local dy = (sg and sg.IgnoreGuiInset) and 0 or GuiService:GetGuiInset().Y
	local p = btn.AbsolutePosition + btn.AbsoluteSize / 2
	VIM:SendMouseButtonEvent(p.X, p.Y + dy, 0, true, game, 1)
	task.wait(0.05)
	VIM:SendMouseButtonEvent(p.X, p.Y + dy, 0, false, game, 1)
end

local function press(btn)
	if not btn then return end
	local m = MODES[modeIdx]
	if not btn:IsA("GuiButton") then pressMouse(btn) return end
	if m == "select" then pressSelect(btn)
	elseif m == "signal" then
		if not pressSignal(btn) then pressMouse(btn) end
	else pressMouse(btn) end
end

-- Bảng hỏi "có muốn bỏ không" (hiện khi tộc là Epic / Legendary / Mythical)
local function promptVisible()
	local prompt = chain("Interface", "Warning", "Prompt")
	return prompt ~= nil and prompt:IsA("GuiObject") and prompt.Visible and isShown(prompt)
end

local function findPromptYes()
	local yes = chain("Interface", "Warning", "Prompt", "Main", "Yes")
	if yes and yes:IsA("GuiObject") then return yes end
	local prompt = chain("Interface", "Warning", "Prompt")
	if not prompt then return nil end
	for _, o in ipairs(prompt:GetDescendants()) do
		if o:IsA("GuiButton") and isShown(o) then
			local txt = o:IsA("TextButton") and stripTags(o.Text):lower() or ""
			if txt == "" then
				for _, c in ipairs(o:GetDescendants()) do
					if c:IsA("TextLabel") then txt = stripTags(c.Text):lower() break end
				end
			end
			if txt:find("^yes") or txt:find("^ok") or txt:find("^có") or txt:find("đồng ý") or txt:find("xác nhận") or txt:find("^accept") or txt:find("^confirm") then
				return o
			end
		end
	end
	return nil
end

------------------------------------------------------------------ webhook
-- tìm hàm gửi HTTP của executor (nhiều tên khác nhau tuỳ executor), không có thì thử HttpService:RequestAsync
local httpReq
do
	local function pick(t, k)
		if type(t) ~= "table" then return nil end
		local ok, v = pcall(function() return t[k] end)
		if ok and type(v) == "function" then return v end
		return nil
	end
	local envs = {}
	pcall(function() envs[#envs + 1] = getgenv() end)
	pcall(function() envs[#envs + 1] = getfenv(0) end)
	envs[#envs + 1] = _G
	local cands = {
		{ "request" }, { "http_request" }, { "httprequest" }, { "HttpRequest" }, { "http", "request" }, { "syn", "request" },
		{ "fluxus", "request" }, { "krnl", "request" }, { "delta", "request" }, { "Delta", "request" }, { "arceus", "request" },
		{ "codex", "request" }, { "wave", "request" }, { "evon", "request" },
	}
	for _, e in ipairs(envs) do
		for _, c in ipairs(cands) do
			local f = (#c == 1) and pick(e, c[1]) or pick(pcall(function() return e[c[1]] end) and e[c[1]] or nil, c[2])
			if f then httpReq = f; Mode.httpName = table.concat(c, ".") break end
		end
		if httpReq then break end
	end
	if not httpReq then
		-- dự phòng: HttpService (client Roblox thường chặn, nhưng một số executor mở cho phép)
		Mode.httpName = "HttpService (dự phòng)"
		httpReq = function(o)
			local r = HttpService:RequestAsync({ Url = o.Url, Method = o.Method or "POST", Headers = o.Headers, Body = o.Body })
			return { StatusCode = r.StatusCode, Body = r.Body, Success = r.Success }
		end
	end
	Mode.httpReq = httpReq -- dùng Mode.httpReq ở mọi nơi (local httpReq chỉ sống trong khối này)
end

local function rollSendWebhook(fam, name, rarity, rolls, isTest)
	local url = Options.WebhookUrl.Value
	if not (type(url) == "string" and (url:find("discord.com/api/webhooks/", 1, true) or url:find("discordapp.com/api/webhooks/", 1, true))) then
		notify("Webhook", "Link webhook chưa đúng", 4)
		return false
	end
	if not Mode.httpReq then
		notify("Webhook", "Executor không có request/http_request", 4)
		return false
	end
	local embed
	if isTest then
		embed = { title = "DxZHub", description = Mode.WT("Webhook works") .. " ✅", color = 0x57F287, footer = { text = "by duonnezVietNam" } }
	else
		embed = {
			title = "DxZHub • " .. Mode.WT("Roll family"),
			description = Mode.WT("Got family") .. ": **" .. fam .. "**",
			color = 0xFEE75C,
			fields = {
				{ name = Mode.WT("Family"), value = name, inline = true },
				{ name = Mode.WT("Rarity"), value = rarity ~= "" and rarity or "—", inline = true },
				{ name = Mode.WT("Roll count"), value = tostring(rolls), inline = true },
				{ name = Mode.WT("Player"), value = player.Name, inline = true },
			},
			footer = { text = "by duonnezVietNam" },
		}
	end
	local ok, res = pcall(function()
		return Mode.httpReq({
			Url = url,
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json" },
			Body = HttpService:JSONEncode({ username = "DxZHub", embeds = { embed } }),
		})
	end)
	local code = (ok and type(res) == "table") and tonumber(res.StatusCode or res.status_code or (res.Success and 204) or 0) or nil
	if ok and code and code ~= 0 and (code < 200 or code >= 300) then ok = false; res = "HTTP " .. code end
	if not ok then warn("[DxZHub] Webhook lỗi (" .. tostring(Mode.httpName) .. "): " .. tostring(res)) end
	if isTest then notify("Webhook", ok and "Đã gửi" or ("Gửi lỗi [" .. tostring(Mode.httpName) .. "]: " .. tostring(res):sub(1, 90)), 8) end
	return ok
end
WebhookGroup:AddButton({ Text = T("Gửi thử Roll"), Func = function() rollSendWebhook("", "", "", 0, true) end })

------------------------------------------------------------------ chờ animation "nhảy tộc" chạy xong
local function selectedTargets()
	local set, any = {}, false
	local v = Options.TargetFamilies.Value
	if type(v) == "table" then
		for name, on in pairs(v) do
			if on then set[tostring(name):lower()] = true any = true end
		end
	end
	return set, any
end

local function isTarget(fam, targets)
	local name = parse(fam)
	if targets[name:lower()] then return true end
	local low = fam:lower()
	for t in pairs(targets) do
		if low:find(t, 1, true) then return true end
	end
	return false
end

local function isMythical(rarity)
	local low = rarity:lower()
	for _, w in ipairs(MYTHICAL_WORDS) do
		if low:find(w, 1, true) then return true end
	end
	return false
end

-- Bấm ROLL rồi đợi tới khi chữ tộc + số lượt NGỪNG đổi.
-- Thời gian đợi tự thích nghi: dài hơn khoảng nghỉ lớn nhất đã thấy trong animation (animation chậm dần về cuối).
-- Trả về: "ok", chữ_tộc | "noclick" | "stopped"
local function rollAndWait()
	local btn = findRollButton()
	if not btn then return "nobutton" end

	local before = titleText() or ""
	local beforeCount = readCount()
	log(("Bấm ROLL (kiểu %s) | tộc trước=%s | lượt=%s"):format(MODES[modeIdx], before, tostring(beforeCount)))
	press(btn)

	local t0 = os.clock()
	local sig = before .. "|" .. tostring(beforeCount)
	local lastChange, prevChange = t0, nil
	local maxGap, changes = 0, 0
	local changed = false
	local promptSince, promptTitle, promptStable = nil, nil, 0
	local pressedYesAt = 0

	while state.alive and state.running do
		task.wait()   -- mỗi khung hình (nhanh nhất có thể)
		local now = os.clock()

		local title = titleText() or ""

		-- Bảng hỏi "có muốn bỏ không" hiện = tộc Epic+ đã ra xong, chữ đang hiện chính là tộc đó.
		-- Đợi chữ đứng yên 0.4s rồi quyết định: là tộc cần giữ -> dừng (KHÔNG bấm gì), không phải -> bấm Yes (bỏ) và roll tiếp.
		if promptVisible() then
			if promptSince == nil or title ~= promptTitle then
				promptSince, promptTitle, promptStable = now, title, now
			end
			if now - promptStable >= 0.4 and now - pressedYesAt > 1.5 then
				local targets = selectedTargets()
				local _, rarity = parse(title)
				local hit = isTarget(title, targets) or (Toggles.StopMythical.Value and isMythical(rarity))
				log(("Bảng hỏi bỏ đang hiện | tộc=%s | %s"):format(title, hit and "LÀ TỘC CẦN GIỮ -> dừng, không bấm" or "không cần -> bấm Yes (bỏ)"))
				if hit then return "prompthit", title, changes, 0 end
				local yes = findPromptYes()
				if yes then
					press(yes)
					pressedYesAt = now
				else
					log("Không tìm thấy nút Yes trên bảng hỏi")
				end
				changed, lastChange = true, now   -- coi như có hoạt động, đợi animation / kết quả tiếp
			end
		else
			promptSince = nil
		end
		local cnt = readCount()
		local cur = title .. "|" .. tostring(cnt)
		if cur ~= sig then
			if prevChange then maxGap = math.max(maxGap, now - prevChange) end
			prevChange, lastChange, sig = now, now, cur
			changed = true
			changes += 1
			if changes <= 60 then log(("  t+%.2fs: %s | lượt=%s"):format(now - t0, title, tostring(cnt))) end
			setStatus(("Roll #%d ... %s"):format(state.rolls + 1, title))
		end

		if changed then
			local need = math.max(SETTLE, maxGap * 1.8)
			-- chữ chưa đổi so với lúc bấm thì có thể animation chưa bắt đầu: chờ thêm GRACE rồi mới chốt
			local moved = (title ~= before)
			if now - lastChange >= need and (moved or now - t0 >= GRACE) then
				return "ok", title, changes, need
			end
		elseif now - t0 >= ACCEPT_WAIT then
			return "noclick"
		end
		if now - t0 >= MAX_WAIT then return "ok", title, changes, MAX_WAIT end
	end
	return "stopped"
end

------------------------------------------------------------------ vòng roll
local function stopRolling(reason)
	state.running = false
	setStatus(("Đã roll: %d | %s"):format(state.rolls, reason))
	pcall(function() Toggles.AutoRoll:SetValue(false) end)
end

local function ensureFamilyOpen()
	local cust = chain("Interface", "Customisation")
	if not (cust and cust:IsA("GuiObject") and cust.Visible) then return false, "Mở màn hình Customisation trước" end
	local ff = familyFrame()
	if ff and not ff.Visible then
		local tab = chain("Interface", "Customisation", "Categories", "Family", "Interact")
		if tab then press(tab) task.wait(1) end
	end
	return true
end

local function rollLoop()
	if state.loopActive then return end
	state.loopActive = true
	local noclickStreak, nobtnStreak = 0, 0

	while state.alive and state.running do
		local targets, any = selectedTargets()
		if not any then
			notify("Roll tộc", "Chưa chọn tộc nào để dừng", 4)
			stopRolling("Chưa chọn tộc")
			break
		end

		local okOpen, why = ensureFamilyOpen()
		if not okOpen then
			setStatus(why .. " - đang chờ...")
			task.wait(1)
		else
			-- đang giữ sẵn tộc cần rồi thì không roll (tránh roll mất)
			if state.rolls == 0 and not Toggles.RollEvenIfOwned.Value then
				local cur = titleText()
				if cur and cur ~= "" and isTarget(cur, targets) then
					notify("Roll tộc", "Đang giữ sẵn " .. cur .. " rồi, không roll", 6)
					stopRolling("Đang giữ sẵn " .. cur)
					break
				end
			end

			local left = readCount()
			if left == 0 then
				notify("Roll tộc", "Hết lượt roll (ROLL (0))", 5)
				stopRolling("Hết lượt roll")
				break
			end

			local res, fam, changes, need = rollAndWait()
			if res == "stopped" then break end

			if res == "prompthit" then
				state.rolls += 1
				local name, rarity = parse(fam)
				log(("Roll #%d KẾT QUẢ (bảng hỏi): %s"):format(state.rolls, fam))
				setStatus(("Roll #%d: %s"):format(state.rolls, fam))
				notify("Roll tộc", "DỪNG: ra " .. fam .. " - bảng hỏi đang hiện, bấm KHÔNG để giữ", 10)
				if Toggles.RollWebhookOn.Value then
					task.spawn(rollSendWebhook, fam, name, rarity, state.rolls, false)
				end
				stopRolling("Dừng ở " .. fam .. " (giữ nguyên bảng hỏi)")
				break
			end

			if res == "nobutton" then
				nobtnStreak += 1
				setStatus("Không thấy nút ROLL - mở màn hình Family")
				if nobtnStreak >= 10 then stopRolling("Không thấy nút ROLL") break end
				task.wait(1)
			elseif res == "noclick" then
				nobtnStreak = 0
				noclickStreak += 1
				modeIdx = modeIdx % #MODES + 1
				log(("Bấm chưa ăn (%d lần) -> đổi sang kiểu %s"):format(noclickStreak, MODES[modeIdx]))
				setStatus(("Bấm chưa ăn, thử kiểu %s..."):format(MODES[modeIdx]))
				if noclickStreak >= 6 then
					notify("Roll tộc", "Bấm ROLL không ăn - mở màn hình Family rồi bật lại", 7)
					stopRolling("Bấm ROLL không ăn")
					break
				end
			else
				nobtnStreak, noclickStreak = 0, 0
				state.rolls += 1
				local name, rarity = parse(fam)
				log(("Roll #%d KẾT QUẢ: %s (đứng yên %.1fs, %d lần đổi)"):format(state.rolls, fam, need or 0, changes or 0))

				local hit = isTarget(fam, targets)
				local mythic = Toggles.StopMythical.Value and isMythical(rarity)

				if hit or mythic then
					-- chỉ khi nghi là tộc cần giữ mới đọc lại 1 lần cho chắc, tránh dừng nhầm ở một tên đang nhảy qua
					task.wait(0.3)
					local again = titleText() or fam
					if again ~= fam then
						log("Chữ còn đổi sau khi tưởng đã xong (" .. fam .. " -> " .. again .. ") -> đọc lại")
						fam = again
						name, rarity = parse(fam)
						hit = isTarget(fam, targets)
						mythic = Toggles.StopMythical.Value and isMythical(rarity)
					end
				end

				-- báo NGAY khi vừa đọc xong (không chặn vòng lặp), rồi roll tiếp
				setStatus(("Roll #%d: %s"):format(state.rolls, fam))
				task.spawn(notify, "Roll #" .. state.rolls, fam, 2)

				if hit or mythic then
					task.spawn(notify, "Roll tộc", "DỪNG: ra " .. fam, 8)
					if hit and Toggles.RollWebhookOn.Value then
						task.spawn(rollSendWebhook, fam, name, rarity, state.rolls, false)
					end
					stopRolling("Dừng ở " .. fam)
					break
				end
				task.wait(Options.RollDelay.Value)
			end
		end
	end

	state.loopActive = false
end

Toggles.AutoRoll:OnChanged(function()
	if Toggles.AutoRoll.Value then
		local _, any = selectedTargets()
		if not any then
			notify("Roll tộc", "Chưa chọn tộc nào để dừng", 4)
			Toggles.AutoRoll:SetValue(false)
			return
		end
		state.running = true
		state.rolls = 0
		task.spawn(rollLoop)
	else
		state.running = false
	end
end)



end -- do (roll tộc)

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind", "AutoRoll", "AutoSaveLoad", "AutoThunder", "LanguagePick", "AutoFarmToggle" })
ThemeManager:SetFolder("DxZHub")
SaveManager:SetFolder("DxZHub")
SaveManager:BuildConfigSection(Tabs.Config)

-- Auto lưu + tự load config (1 toggle): bật thì mọi thay đổi tự lưu vào config "auto", lần sau vào game tự load lại
local AUTO_CFG, AUTO_FLAG = "auto", "DxZHub/autosave.txt"
local autoOn = false
pcall(function()
	if isfile and readfile and isfile(AUTO_FLAG) then autoOn = tostring(readfile(AUTO_FLAG)):match("1") ~= nil end
end)
local AutoSaveGroup = Mode.GeneralGroup
AutoSaveGroup:AddToggle("AutoSaveLoad", { Text = Mode.T("Auto Save / Load"), Default = autoOn, Callback = function(v)
	autoOn = v
	pcall(function()
		if writefile then
			if makefolder and isfolder and not isfolder("DxZHub") then makefolder("DxZHub") end
			writefile(AUTO_FLAG, v and "1" or "0")
		end
	end)
	if v then pcall(function() SaveManager:Save(AUTO_CFG) end) end
end })
-- đọc file config: trả true / false = giá trị KaitunToggle đã lưu, nil = không đọc được
function Mode.savedKaitunOn(name)
	if not (isfile and readfile and name) then return nil end
	local bases = { "DxZHub/settings/", "DxZHub/" }
	pcall(function() if SaveManager.Folder then table.insert(bases, 1, tostring(SaveManager.Folder) .. "/settings/") end end)
	for _, b in ipairs(bases) do
		local path = b .. name .. ".json"
		local okF, has = pcall(isfile, path)
		if okF and has then
			local okR, raw = pcall(readfile, path)
			if okR then
				local okJ, data = pcall(function() return HttpService:JSONDecode(raw) end)
				if okJ and type(data) == "table" and type(data.objects) == "table" then
					for _, o in ipairs(data.objects) do
						if o.idx == "KaitunToggle" then return o.value == true end
					end
					return false
				end
			end
		end
	end
	return nil
end
function Mode.autoloadName()
	if not (isfile and readfile) then return nil end
	local bases = { "DxZHub/settings/", "DxZHub/" }
	pcall(function() if SaveManager.Folder then table.insert(bases, 1, tostring(SaveManager.Folder) .. "/settings/") end end)
	for _, b in ipairs(bases) do
		local okF, has = pcall(isfile, b .. "autoload.txt")
		if okF and has then
			local okR, raw = pcall(readfile, b .. "autoload.txt")
			if okR and raw and raw ~= "" then return (tostring(raw):gsub("%s+$", "")) end
		end
	end
	return nil
end
-- Kaitun trong config đang TẮT thì không load config (không áp lại toggle cũ); đang BẬT mới load
ThemeManager:ApplyToTab(Tabs.Settings)
ThemeManager:ApplyTheme("Jester")
-- [FIX auto save/load] Trước đây config được load ngay tại đây, TRƯỚC khi các control ở phía dưới (Wave, Weapon & Skill Tree,
-- Thunder quest...) được tạo -> chúng không được load, rồi vòng lưu 6s sau ghi đè bằng giá trị mặc định. Ngoài ra config bị
-- bỏ qua hẳn nếu Kaitun đang tắt. Giờ: load MỘT lần sau khi toàn bộ UI dựng xong (gọi ở cuối file, có timer dự phòng),
-- load luôn bất kể Kaitun, và chỉ bắt đầu lưu sau khi đã load.
Mode.autoStarted, Mode.autoLoaded = false, false
function Mode.startAutoSave()
	if Mode.autoStarted then return end
	Mode.autoStarted = true
	pcall(function()
		if makefolder and isfolder then
			for _, f in ipairs({ "DxZHub", "DxZHub/settings" }) do if not isfolder(f) then makefolder(f) end end
		end
	end)
	if autoOn then
		local okL, res, err = pcall(function() return SaveManager:Load(AUTO_CFG) end)
		if not okL then warn("[DxZHub] Auto load lỗi: " .. tostring(res))
		elseif res == false then print("[DxZHub] Auto load: chưa có config 'auto' (" .. tostring(err) .. ") - sẽ tạo mới") end
	else
		pcall(function() SaveManager:LoadAutoloadConfig() end)
	end
	if Mode.kaitunWasOn then pcall(Mode.applyKaitunConfig) end -- Kaitun đang bật từ lần trước: nạp config Kaitun + bật lại
	pcall(function() if Mode.applyLanguage then Mode.applyLanguage() end end)
	Mode.autoLoaded = true
	task.spawn(function()
		task.wait(2)
		while Library and not Library.Unloaded do
			if autoOn and Mode.autoLoaded then
				local okS, resS, errS = pcall(function() return SaveManager:Save(AUTO_CFG) end)
				if okS and resS == false and not Mode.autoSaveWarned then
					Mode.autoSaveWarned = true
					warn("[DxZHub] Auto save lỗi: " .. tostring(errS))
				end
			end
			task.wait(3)
		end
	end)
end
task.delay(15, function() pcall(Mode.startAutoSave) end) -- dự phòng nếu cuối file không chạy tới

-- Auto Farm theo nơi đang đứng (không đọc/ghi từ config): lobby / main luôn tắt, vào Mission / Raid / Wave tự bật.
-- Trước đây trạng thái Auto Farm bị lưu theo lúc ở lobby (tắt) nên vào trận load lại vẫn tắt.
task.spawn(function()
	local lastState, nonMatchSince
	while Library and not Library.Unloaded do
		task.wait(1)
		pcall(function()
			local tgl = Toggles.AutoFarmToggle
			if not tgl then return end
			local state
			if game.PlaceId == LOBBY_PLACE then
				state = "off"
			else
				local ty = workspace:GetAttribute("Type")
				if ty == "Missions" or ty == "Raids" or ty == "Waves" then
					state, nonMatchSince = "on", nil
				else
					nonMatchSince = nonMatchSince or os.clock()
					if os.clock() - nonMatchSince >= 10 then state = "off" end -- nơi không phải trận (main...) sau 10s thì tắt
				end
			end
			if not state or state == lastState then return end
			lastState = state
			if state == "on" then
				if not tgl.Value then tgl:SetValue(true) end
			elseif tgl.Value then
				tgl:SetValue(false)
			end
		end)
	end
end)
-- Apply the saved language once after every control has been created; later changes update labels in-place.
pcall(function() if Mode.applyLanguage then Mode.applyLanguage() end end)

Library:OnUnload(function()
	AutoFarm, AutoRetry, AutoReload, AutoRefill, MultiHit, Noclip, AutoSkip = false, false, false, false, false, false, false
	pcall(function() RunService:UnbindFromRenderStep("AoTFullLook") end)
end)

------------------------------------------------------------------ input ảo
-- điểm click an toàn: không nằm trên nút / UI tương tác nào (menu, setting, UI hub) nên M1 ảo không bấm nhầm menu
local CoreGuiSvc = game:GetService("CoreGui")
-- điểm click an toàn (như bản free_no_obf): chọn chỗ KHÔNG có nút / khung Active đè lên, tránh click trúng UI (nút điện thoại, menu)
Mode.SAFE = { { 0.5, 0.45 }, { 0.3, 0.5 }, { 0.7, 0.4 }, { 0.5, 0.75 }, { 0.12, 0.45 }, { 0.88, 0.55 } }
Mode.pointBlocked = function(x, y, vp)
	local inset = GuiService:GetGuiInset()
	for _, yy in ipairs({ y, y - inset.Y }) do
		for _, root in ipairs({ playerGui, CoreGuiSvc }) do
			local ok, objs = pcall(function() return root:GetGuiObjectsAtPosition(x, yy) end)
			if ok and objs then
				for _, o in ipairs(objs) do
					if o:IsA("GuiButton") then return true end
					if o:IsA("GuiObject") and o.Active and o.AbsoluteSize.X < vp.X * 0.8 and o.AbsoluteSize.Y < vp.Y * 0.8 then return true end
				end
			end
		end
	end
	return false
end
Mode.clickPoint = function()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(600, 400)
	local sp = Mode.safePt
	-- kiểm tra lại điểm cũ mỗi 0.3s (đỡ tốn), điểm bị che thì tìm điểm khác
	if sp and sp.vp == vp and os.clock() - (Mode.safeAt or 0) < 0.3 then return sp.p end
	Mode.safeAt = os.clock()
	if sp and sp.vp == vp and not Mode.pointBlocked(sp.p.X, sp.p.Y, vp) then return sp.p end
	local first = Vector2.new(vp.X * 0.5, vp.Y * 0.45)
	local pick
	if not Mode.pointBlocked(first.X, first.Y, vp) then pick = first end
	if not pick then
		for _, c in ipairs(Mode.SAFE) do
			local p = Vector2.new(vp.X * c[1], vp.Y * c[2])
			if not Mode.pointBlocked(p.X, p.Y, vp) then pick = p break end
		end
	end
	pick = pick or first
	Mode.safePt = { p = pick, vp = vp }
	return pick
end

------------------------------------------------------------------ M1 Actor: chém bằng hàm M1 thật của game (chạy trong Actor), không cần click chuột
-- Tầng 1: Actor (ODMG.M1 + Input.Slash)  ->  tầng 2: bắn signal nút Interface.Layout.Movable.Slash  ->  tầng 3: click ảo VIM (cách cũ).
-- Executor thiếu run_on_actor / create_comm_channel, hoặc Actor lỗi / không phản hồi 3 lần liên tiếp -> tự lùi xuống tầng dưới,
-- 60s sau thử lại Actor. Trạng thái hiện ở Settings > General (dòng "M1: ...").
Mode.M1 = Mode.M1 or {}
do
	local M1 = Mode.M1
	local runActor = run_on_actor or runonactor or (syn and (syn.run_on_actor or syn.runonactor))
	local getAct = getactors or (syn and syn.getactors)
	local mkChan = create_comm_channel or (syn and syn.create_comm_channel)
	M1.supported = (runActor ~= nil and mkChan ~= nil)
	M1.fail, M1.okCount, M1.pending, M1.sentAt, M1.sigAt = 0, 0, false, 0, 0
	M1.badUntil, M1.installTry, M1.ready, M1.layer, M1.lastErr = 0, 0, false, "VIM", nil

	local ACTOR_SRC = [==[
local ch = get_comm_channel(__CHAN__)
local function findHost()
	local host = _G.__CachedHost
	if type(host) == "table" and type(rawget(host, "Modules")) == "table" and type(rawget(host, "Cache")) == "table" and host.Modules.Zones then
		return host
	end
	_G.__CachedHost = nil
	for _, obj in ipairs(getgc(true)) do
		if type(obj) == "table" and type(rawget(obj, "Modules")) == "table" and type(rawget(obj, "Cache")) == "table"
			and rawget(obj, "Services") and obj.Modules.Zones then
			_G.__CachedHost = obj
			return obj
		end
	end
end
if _G.__DxM1Conn then pcall(function() _G.__DxM1Conn:Disconnect() end) end
local busy = false
local stopGen = 0
_G.__DxM1Conn = ch.Event:Connect(function(tag, strike)
	if tag == "STOP" then -- nhả M1: reload / refill / nâng HQ / gear
		stopGen += 1
		local function release()
			pcall(function()
				local h = findHost()
				local input = h and h.Modules and h.Modules.Input
				if input and typeof(input.Slashing) == "thread" then pcall(task.cancel, input.Slashing) input.Slashing = nil end
			end)
		end
		release()
		local gen = stopGen
		task.delay(0.3, function() if gen == stopGen and not busy then release() end end)
		return
	end
	if tag ~= "M1" or busy then return end
	busy = true
	local myGen = stopGen
	local ok, err = pcall(function()
		local h = findHost()
		if not h then error("khong thay host") end
		local mods = h.Modules
		local odmg, input = mods.ODMG, mods.Input
		if not (odmg and type(odmg.M1) == "function") then error("khong co ODMG.M1") end
		if h.Loadout and h.Loadout.Stats and tonumber(strike) then
			h.Loadout.Stats.Strike = math.clamp(math.floor(tonumber(strike)), 1, 9)
		end
		-- reset trạng thái chém đang dở (như RealSlash của bản gốc) rồi chém thật
		if input and typeof(input.Slashing) == "thread" then
			pcall(task.cancel, input.Slashing)
			input.Slashing = nil
		end
		if myGen ~= stopGen then return end
		odmg.M1(h, false)
		task.wait(0.08 + math.random() * 0.14)
		if myGen ~= stopGen then -- vừa có lệnh nhả: huỷ nhát này, không Slash nữa
			if input and typeof(input.Slashing) == "thread" then pcall(task.cancel, input.Slashing) input.Slashing = nil end
			return
		end
		if input and type(input.Slash) == "function" then pcall(input.Slash, h) end
	end)
	busy = false
	ch:Fire("M1R", ok, ok and "" or tostring(err))
end)
ch:Fire("M1R", true, "ready")
]==]

	local chId, chObj, installedAct
	local function myActor()
		local chars = workspace:FindFirstChild("Characters")
		local ch = (chars and chars:FindFirstChild(player.Name)) or player.Character
		local act = ch and ch:FindFirstChild("Actor")
		if not act and getAct then
			local ok, list = pcall(getAct)
			act = ok and type(list) == "table" and list[1] or nil
		end
		return act
	end
	local function install()
		local act = myActor()
		if not (act and act.Parent) then return end
		if not chObj then
			local okC = pcall(function()
				chId, chObj = mkChan()
				chObj.Event:Connect(function(tag, ok, err)
					if tag ~= "M1R" then return end
					if err == "ready" then M1.ready, M1.fail = true, 0 return end
					M1.pending = false
					if ok then M1.okCount += 1 M1.fail = 0 else M1.fail += 1 M1.lastErr = err end
				end)
			end)
			if not (okC and chObj) then chObj, M1.supported, M1.lastErr = nil, false, "khong tao duoc comm channel" return end
		end
		local idLit = type(chId) == "number" and tostring(chId) or string.format("%q", tostring(chId))
		M1.ready, installedAct = false, act
		local ok, err = pcall(runActor, act, (ACTOR_SRC:gsub("__CHAN__", function() return idLit end)))
		if not ok then M1.fail += 1 M1.lastErr = "run_on_actor: " .. tostring(err) end
	end

	-- Actor đã cài xong và sẵn sàng?
	function M1.actorActive()
		if not M1.supported or not (Toggles.M1Actor and Toggles.M1Actor.Value) then return false end
		local now = os.clock()
		if now < M1.badUntil then return false end
		if M1.fail >= 3 then
			M1.badUntil, M1.fail, M1.ready, M1.pending, installedAct = now + 60, 0, false, false, nil
			return false
		end
		if M1.ready and installedAct and installedAct.Parent then return true end
		if now - M1.installTry >= 1 then -- chưa cài / respawn đổi Actor: cài lại (tối đa 1 lần / giây)
			M1.installTry = now
			M1.ready = false
			pcall(install)
		end
		return false
	end

	function M1.fireActor()
		local now = os.clock()
		if M1.pending then
			if now - M1.sentAt < 0.8 then return end -- đang đợi Actor chém xong
			M1.pending = false
			M1.fail += 1
			M1.lastErr = "Actor khong phan hoi"
			if M1.fail >= 3 then return end
		end
		M1.pending, M1.sentAt = true, now
		pcall(function() chObj:Fire("M1", MultiHitCount) end)
	end

	-- tầng 2: bắn signal nút Slash của game (MouseButton1Down, không được thì Activated), không đụng tới chuột thật
	local slashBtn, slashScan = nil, 0
	local function findSlashBtn()
		if slashBtn and slashBtn.Parent then return slashBtn end
		if os.clock() - slashScan < 2 then return nil end
		slashScan = os.clock()
		local iface = playerGui:FindFirstChild("Interface")
		local lay = iface and iface:FindFirstChild("Layout")
		local mov = lay and lay:FindFirstChild("Movable")
		local b = mov and mov:FindFirstChild("Slash")
		slashBtn = (b and b:IsA("GuiButton")) and b or nil
		return slashBtn
	end
	function M1.fireSignal()
		if typeof(firesignal) ~= "function" then return false end
		local b = findSlashBtn()
		if not b then return false end
		if os.clock() - M1.sigAt < 0.06 then return true end
		M1.sigAt = os.clock()
		local ok = pcall(firesignal, b.MouseButton1Down)
		if not ok then ok = pcall(firesignal, b.Activated) end
		if ok then pcall(firesignal, b.MouseButton1Up) end
		return ok
	end

	-- true = đã chém bằng Actor / signal (khỏi click ảo); false = dùng click ảo VIM như cũ
	function M1.stop()
		M1.pending = false
		if chObj and M1.ready then pcall(function() chObj:Fire("STOP") end) end
	end

	function M1.press()
		if reloading or Mode.refillingNow then return true end -- reload / refill: không bắn M1
		if Mode.clickOff then return true end -- đang nâng HQ / gear: không chém, cũng không rơi xuống click ảo
		if M1.actorActive() then
			M1.layer = "Actor"
			M1.fireActor()
			return true
		end
		if Toggles.M1Signal and Toggles.M1Signal.Value and M1.fireSignal() then
			M1.layer = "Signal"
			return true
		end
		M1.layer = "VIM"
		return false
	end

	task.spawn(function()
		while not Mode.dead do
			task.wait(1)
			pcall(M1.actorActive) -- cài Actor sớm, không đợi tới cú chém đầu tiên
			local lb = Mode.M1UI and Mode.M1UI.label
			if lb then
				pcall(function()
					lb:SetText(("M1: %s | Actor ok %d, loi %d%s"):format(M1.layer, M1.okCount, M1.fail,
						M1.lastErr and (" | " .. tostring(M1.lastErr):sub(1, 50)) or ""))
				end)
			end
		end
	end)
end

-- click chuột trái tại điểm an toàn (bấm nhả liên tục theo Config.ClickDelay)
local function click()
	if Mode.dead or reloading or Mode.refillingNow or Mode.thunderOn() or Mode.taskBusy or Mode.clickOff or (Mode.skillUsing and os.clock() - (Mode.skillUsingAt or 0) < 20) then return end
	if Mode.M1.press() then return end -- M1 Actor / signal nút Slash
	local p = Mode.clickPoint()
	VIM:SendMouseButtonEvent(p.X, p.Y, 0, true, game, 1)
	VIM:SendMouseButtonEvent(p.X, p.Y, 0, false, game, 1)
end

-- GIỮ chuột trái (nhấn một lần, giữ tới khi hết điều kiện) thay cho click nhấn-nhả liên tục.
-- Giữ quá 2s thì nhả rồi nhấn lại để chắc trạng thái chuột không bị kẹt / mất.
Mode.m1 = { held = false, since = 0, p = nil }
function Mode.holdM1(want)
	local m = Mode.m1
	if want and (Mode.dead or reloading or Mode.refillingNow or Mode.thunderOn() or Mode.taskBusy or Mode.clickOff or (Mode.skillUsing and os.clock() - (Mode.skillUsingAt or 0) < 20)) then want = false end -- taskBusy = đang nâng HQ / gear: không giữ click
	if want and Mode.M1.press() then -- M1 Actor / signal: không giữ chuột ảo, nhả chuột nếu đang giữ từ trước
		if m.held then
			m.held = false
			local p0 = m.p or Mode.clickPoint()
			VIM:SendMouseButtonEvent(p0.X, p0.Y, 0, false, game, 1)
		end
		return
	end
	if want then
		local now = os.clock()
if m.held and now - m.since < 2 then return end
		if m.held then
			local p0 = m.p or Mode.clickPoint()
			VIM:SendMouseButtonEvent(p0.X, p0.Y, 0, false, game, 1)
		end
		local p = Mode.clickPoint()
		m.held, m.since, m.p = true, now, p
		VIM:SendMouseButtonEvent(p.X, p.Y, 0, true, game, 1)
	elseif m.held then
		local p = m.p or Mode.clickPoint()
		m.held = false
		VIM:SendMouseButtonEvent(p.X, p.Y, 0, false, game, 1)
	end
end
pcall(function() Library:OnUnload(function() Mode.holdM1(false) end) end)
-- nhả chuột + xoá trạng thái "đang giữ": sau mỗi lần tele / nạp / nâng / nhặt crate thì lần giữ kế tiếp nhấn ngay (không đợi vòng làm mới 2s)
function Mode.rehold()
	local m = Mode.m1
	if m.held then
		local p = m.p or Mode.clickPoint()
		m.held = false
		VIM:SendMouseButtonEvent(p.X, p.Y, 0, false, game, 1)
	end
	Mode.safeAt = 0
end

-- nhả chuột + huỷ nhát chém đang dở (gọi khi bắt đầu reload)
function Mode.stopAttack()
	pcall(Mode.holdM1, false)
	pcall(function() if postRemote then postRemote:FireServer("Attacks", "Slash", false) end end)
	pcall(function() if Mode.M1 and Mode.M1.stop then Mode.M1.stop() end end)
end

-- Nâng HQ / nâng gear trong Wave: TẮT mọi kiểu chém / click (Actor M1, signal, VIM, remote Slash / Hitboxes), nâng xong BẬT lại.
Mode.clickOff = false
function Mode.clickPause(on)
	Mode.clickOff = on and true or false
	if on then
		pcall(Mode.holdM1, false) -- nhả chuột ảo đang giữ
		pcall(function() if postRemote then postRemote:FireServer("Attacks", "Slash", false) end end) -- kết thúc nhát chém đang dở
		pcall(function() if Mode.M1 and Mode.M1.stop then Mode.M1.stop() end end) -- huỷ thread chém của game
	else
		pcall(Mode.rehold) -- lần giữ / chém kế tiếp bấm lại ngay
	end
end

local lastClick = 0
local spaceHeld = false
local function setSpace(state)
	if state and Mode.skillUsing and os.clock() - (Mode.skillUsingAt or 0) < 20 then state = false end -- đang dùng skill: không giữ space
	if spaceHeld == state then return end
	spaceHeld = state
	VIM:SendKeyEvent(state, Enum.KeyCode.Space, false, game)
end
Mode.setSpace = setSpace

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
			local lowName = (model.Name:lower():gsub("_", " "))
			local boss = model:GetAttribute("Shifter") ~= nil or model:GetAttribute("Boss") == true or model:GetAttribute("IsBoss") == true
				or lowName:find("colossal", 1, true) ~= nil or lowName:find("armored", 1, true) ~= nil
				or lowName:find("female", 1, true) ~= nil or lowName:find("attack titan", 1, true) ~= nil
				or lowName:find("eren", 1, true) ~= nil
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
								if isNape and Mode.modifyNapes and not Mode.thunderOn() then prepNape(o, data[o]) end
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
	return Vector3.new(gatherXZ.X, maxY + Mode.farmHeight(), gatherXZ.Z)
end
Mode.farmPoint = computeGatherPoint

-- titan đang harden / bất tử?
function Mode.hardenedNow(model)
	if model:FindFirstChildOfClass("ForceField") then return true end
	for _, a in ipairs(Config.HardenAttrs) do
		if model:GetAttribute(a) == true then return true end
	end
	local st = model:GetAttribute("State")
	if type(st) == "string" then
		st = st:lower()
		if st:find("harden", 1, true) or st:find("crystal", 1, true) or st:find("invul", 1, true) then return true end
	end
	local fx = model:FindFirstChild("Effects")
	if fx then
		for _, d in ipairs(fx:GetDescendants()) do
			local n = d.Name:lower()
			for _, k in ipairs(Config.HardenEffectNames) do
				if n:find(k, 1, true) then return true end
			end
		end
	end
	return false
end

Mode.hardCache = setmetatable({}, { __mode = "k" })
function Mode.isHardened(model)
	if not (Toggles.SkipHarden and Toggles.SkipHarden.Value) then return false end
	if not (model and model.Parent) then return false end
	local now = os.clock()
	local c = Mode.hardCache[model]
	if not c then
		c = { at = 0, raw = false, since = nil }
		Mode.hardCache[model] = c
	end
	if now - c.at >= 0.2 then
		c.at = now
		c.raw = Mode.hardenedNow(model)
		if c.raw then c.since = c.since or now else c.since = nil end
	end
	-- chống kẹt: harden quá lâu thì cho đánh một lúc rồi tính lại
	if c.raw and c.since and now - c.since >= Config.HardenMaxHold then
		if now - c.since >= Config.HardenMaxHold + 1.5 then c.since = now end
		return false
	end
	return c.raw
end

-- Shiganshina/Raid boss phase: once Armored or Eren boss spawns, focus those bosses
-- instead of spending hits on leftover regular titans. Both bosses remain valid targets.
local function isArmoredOrErenBoss(info)
	if not (info and info.boss and info.model and info.model.Parent) then return false end
	local name = info.model.Name:lower():gsub("_", " ")
	return name:find("armored", 1, true) ~= nil or name:match("^eren%f[%A]") ~= nil or name:find(" eren%f[%A]") ~= nil
		or name:find("attack titan", 1, true) ~= nil or name:find("attack_titan", 1, true) ~= nil
end

-- Nhiệm vụ trên HUD (Interface.HUD.Objectives.Main): "defeat" = hiện Defeat_Attack_Titan -> CHÉM boss (Eren / Attack Titan),
-- kể cả khi chữ Defend_Eren vẫn còn | "defend" = chỉ có Defend_Eren -> THỦ Eren | nil = không thấy cái nào (dùng cách nhận diện cũ)
Mode.objPhaseCache = { t = -99, v = nil }
Mode.objPhase = function()
	local c = Mode.objPhaseCache
	local now = os.clock()
	if now - c.t < 0.1 then return c.v end
	c.t, c.v = now, nil
	local function shown(name)
		local o = findPath(playerGui, { "Interface", "HUD", "Objectives", "Main", name })
		local cur = o
		while cur and cur ~= playerGui do
			if cur:IsA("GuiObject") and not cur.Visible then return false end
			if cur:IsA("ScreenGui") and not cur.Enabled then return false end
			cur = cur.Parent
		end
		return o ~= nil
	end
	if shown("Defeat_Attack_Titan") then c.v = "defeat"
	elseif shown("Defend_Eren") then c.v = "defend" end
	return c.v
end

-- Eren DẠNG TITAN (boss, nằm trong workspace.Titans) còn sống = giai đoạn CHÉM Eren. Khác hẳn Eren NPC (giai đoạn THỦ Eren)
function Mode.erenBossAlive()
	if Mode.objPhase() == "defeat" then return true end -- HUD hiện Defeat_Attack_Titan: chém boss, bỏ thủ Eren dù Defend_Eren còn hiện
	for _, nape in ipairs(napeList) do
		local info = data[nape]
		if info and info.boss and info.model and info.model.Parent and nape.Parent and not info.dead then
			local n = info.model.Name:lower():gsub("_", " ")
			if (n:match("^eren%f[%A]") or n:find(" eren%f[%A]")) and not refreshDeath(info) then return true end
		end
	end
	return false
end

local function hasArmoredOrErenBoss()
	if getMatchType and getMatchType() == "Waves" then return false end -- Wave: không ưu tiên boss, titan con trước
	for _, nape in ipairs(napeList) do
		local info = data[nape]
		if isArmoredOrErenBoss(info) and nape.Parent and not info.dead and not refreshDeath(info) then
			return true
		end
	end
	return false
end

-- WAVE có boss: trả (vị trí boss, còn titan con không). Ngoài Wave luôn trả nil, false.
-- Dùng để: bay trên đầu boss (lệch xa HQ / refills cho boss đi theo), chém HẾT titan con trước, hết titan con mới chém boss.
Mode.waveBossCache = { t = 0, pos = nil, minions = false }
Mode.waveBossInfo = function()
	local c = Mode.waveBossCache
	local now = os.clock()
	if now - c.t < 0.1 then return c.pos, c.minions end
	c.t, c.pos, c.minions = now, nil, false
	local mt = getMatchType and getMatchType()
	if mt ~= "Waves" then return nil, false end
	for _, nape in ipairs(napeList) do
		local info = data[nape]
		if info and nape.Parent and not info.limb and not info.dead and not refreshDeath(info) then
			if info.boss then
				c.pos = c.pos or anchorPos(info)
			else
				c.minions = true
			end
		end
	end
	return c.pos, c.minions
end
-- true = đang có boss + còn titan con: boss chưa được chém / gom nape
Mode.holdWaveBoss = function()
	local bp, minions = Mode.waveBossInfo()
	return bp ~= nil and minions
end

-- RAID ARMORED còn THUYỀN: trả (chế độ, vị trí armored). Chỉ armored raid; Eren / Female / Colossal không đi qua đây.
--   "minions": còn titan con -> chém titan con (vẫn bay trên đầu armored + dụ armored ra xa thuyền / refills)
--   "boss"   : hết titan con -> chém armored; từ lúc bắt đầu chém armored thì chém nốt armored, titan con mới xuất hiện cũng đợi sau
Mode.armoredShipCache = { t = 0, mode = nil, pos = nil }
Mode.armoredEngaged = false
Mode.armoredShipMode = function()
	local c = Mode.armoredShipCache
	local now = os.clock()
	if now - c.t < 0.1 then return c.mode, c.pos end
	c.t, c.mode, c.pos = now, nil, nil
	if not (Mode.isArmoredRaid and Mode.isArmoredRaid()) then Mode.armoredEngaged = false return nil end
	if Mode.armoredRaidSkipDone or not (Mode.hasShipObjective and Mode.hasShipObjective()) then Mode.armoredEngaged = false return nil end
	local anyMinion, armoredPos = false, nil
	for _, nape in ipairs(napeList) do
		local info = data[nape]
		if info and nape.Parent and not info.limb and not info.dead and not refreshDeath(info) then
			if isArmoredOrErenBoss(info) then
				armoredPos = armoredPos or anchorPos(info)
			elseif not info.boss then
				anyMinion = true
			end
		end
	end
	if not armoredPos then Mode.armoredEngaged = false return nil end -- armored chết / chưa có: logic cũ
	if not anyMinion then Mode.armoredEngaged = true end
	c.mode = (Mode.armoredEngaged or not anyMinion) and "boss" or "minions"
	if Mode.armoredMinionsOnly() then c.mode = "minions" end
	c.pos = armoredPos
	return c.mode, c.pos
end

-- boss còn sống đầu tiên (Wave + Raid): trả (vị trí đầu, độ cao đầu)
Mode.anyBossPos = function()
	for _, nape in ipairs(napeList) do
		local info = data[nape]
		if info and info.boss and nape.Parent and not info.limb and not info.dead and not refreshDeath(info) then
			local p = anchorPos(info)
			if p then return p, p.Y end
		end
	end
	return nil
end

local function updateNapes()
	local offset = Vector3.new(0, Mode.farmHeight(), 0)
	local holdBoss = Mode.holdWaveBoss()
	-- [lean] danh sách gom + dời nape xa chỉ tính lại mỗi 0.2s; mục tiêu đang nhắm và nape trong nhóm gom thì mỗi frame
	local nowT = os.clock()
	local full = nowT - (Mode.napeFullAt or 0) >= 0.2
	if full then Mode.napeFullAt = nowT end

	-- Ship escort có quyền ưu tiên cao nhất: chỉ kéo titan con theo người chơi khi thuyền còn tồn tại.
	-- Boss chỉ được mở khóa sau khi thuyền biến mất. Chế độ Mới luôn kéo nape toàn map;
	-- chế độ Cũ cũng dùng cơ chế này riêng trong Ship Raid để không bỏ sót titan bảo vệ thuyền.
	local followSet, followPoint
	if AutoFarm and hrp and hrp.Parent and not reloading and not Recovery.Blocked then
		local armoredRaid = Mode.isArmoredRaid and Mode.isArmoredRaid() or false
		local bossOnlyAfterSkip = armoredRaid and Mode.armoredRaidSkipDone
		local shipPriority = Mode.hasShipObjective and Mode.hasShipObjective() or false
		local escort = not bossOnlyAfterSkip and (Mode.hasEscortObjective and Mode.hasEscortObjective() or false)
		local minionsOnly = armoredRaid and Mode.armoredMinionsOnly()
		local priorityBossPhase = bossOnlyAfterSkip or (not minionsOnly and not escort and not Mode.phase2Active and hasArmoredOrErenBoss())
		local hasChild = false
		if (shipPriority or escort) and not Mode.phase2Active and not priorityBossPhase then
			for _, nape in ipairs(napeList) do
				local info = data[nape]
				if info and not info.boss and nape.Parent and not info.dead and not refreshDeath(info) then hasChild = true break end
			end
		end
		if escort or bossOnlyAfterSkip then
			followSet = {}
			followPoint = hrp.Position + Vector3.new(0, math.max(15, Config.Height * 0.08), 0)
			for _, nape in ipairs(napeList) do
				local info = data[nape]
				if info and not info.limb and nape.Parent and not info.dead and not refreshDeath(info) then
					local allowed
					if Mode.phase2Active then
						allowed = info.boss
					elseif minionsOnly then
						allowed = not info.boss
					elseif escort then
						local asMode = armoredRaid and shipPriority and Mode.armoredShipMode()
						if asMode == "boss" then allowed = isArmoredOrErenBoss(info)
						elseif asMode == "minions" then allowed = not info.boss
						else allowed = not info.boss or (armoredRaid and shipPriority and isArmoredOrErenBoss(info)) end
					elseif priorityBossPhase then
						allowed = isArmoredOrErenBoss(info)
					else
						allowed = not escort or (hasChild and not info.boss) or (not hasChild and info.boss)
					end
					if allowed then followSet[nape] = true end
				end
			end
		end
	end

	-- Multi Hit: chỉ gom MultiHitCount nape gần chỗ đứng nhất, còn lại ở yên trên đầu titan
	local gatherSet
	if MultiHit and gatherPoint then
		if full or not Mode.gatherSet then
			local ref = gatherXZ or gatherPoint
			local cands = {}
			for _, nape in ipairs(napeList) do
				local info = data[nape]
				if info and nape.Parent and not info.dead and not info.limb and not Mode.isHardened(info.model)
					and not (holdBoss and info.boss) then -- Wave có boss: còn titan con thì chưa gom nape boss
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
				if followSet and followSet[nape] then
					nape.Position = followPoint
				elseif gatherSet and gatherSet[nape] then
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
	if info.model and Mode.isHardened(info.model) then return false end
	if Mode.p1Reject and Mode.p1Reject(info, nape) then return false end
	if not ignoreSkip and info.skipUntil and os.clock() < info.skipUntil then return false end
	return not info.limb
end

local function nearestNape()
	if not hrp then return nil end
	-- Khi thuyền còn: tuyệt đối chỉ chọn titan thường để bảo vệ thuyền, không đụng boss.
	-- Khi thuyền mất: mở nhánh boss và dồn mục tiêu vào Armored / Eren.
	local referencePosition = hrp.Position
	local armoredRaid = Mode.isArmoredRaid and Mode.isArmoredRaid() or false
	local bossOnlyAfterSkip = armoredRaid and Mode.armoredRaidSkipDone
	local shipPriority = Mode.hasShipObjective and Mode.hasShipObjective() or false
	local escortPriority = not bossOnlyAfterSkip and (Mode.hasEscortObjective and Mode.hasEscortObjective() or false)
	local minionsOnly = armoredRaid and Mode.armoredMinionsOnly()
	local priorityBossPhase = bossOnlyAfterSkip or (not minionsOnly and not escortPriority and not Mode.phase2Active and hasArmoredOrErenBoss())
	if minionsOnly and not Mode.phase2Active then
		-- Sau skip lần 1: chỉ titan con (gần nhất), hết titan con thì đứng chờ, không chém boss
		local escortRoot = escortPriority and Mode.findEscortRoot and Mode.findEscortRoot()
		if escortRoot then referencePosition = escortRoot.Position end
		for skipPass = 1, 2 do
			local best, bestD
			for _, nape in ipairs(napeList) do
				local info = data[nape]
				if info and not info.boss and usable(nape, skipPass == 2) then
					local d = (nape.Position - referencePosition).Magnitude
					if not bestD or d < bestD then best, bestD = nape, d end
				end
			end
			if best then return best end
		end
		return nil
	end
	if escortPriority then
		local escortRoot = Mode.findEscortRoot and Mode.findEscortRoot()
		if escortRoot then referencePosition = escortRoot.Position end
		if armoredRaid and shipPriority then
			-- Armored + thuyền: titan con trước; đã chém armored thì chém nốt armored (titan con mới ra cũng đợi sau)
			local asMode = Mode.armoredShipMode()
			for _, bossPass in ipairs(asMode == "boss" and { 2, 1 } or { 1, 2 }) do
				for skipPass = 1, 2 do
					local best, bestD
					for _, nape in ipairs(napeList) do
						local info = data[nape]
						local allowed = info and ((bossPass == 1 and not info.boss) or (bossPass == 2 and isArmoredOrErenBoss(info)))
						if allowed and usable(nape, skipPass == 2) then
							local targetPos = nape.Position
							local d = (targetPos - referencePosition).Magnitude
							if not bestD or d < bestD then best, bestD = nape, d end
						end
					end
					if best then return best end
				end
			end
		else
			for skipPass = 1, 2 do
				local best, bestD
				for _, nape in ipairs(napeList) do
					local info = data[nape]
					if info and not info.boss and usable(nape, skipPass == 2) then
						local targetPos = nape.Position
						local d = (targetPos - referencePosition).Magnitude
						if not bestD or d < bestD then best, bestD = nape, d end
					end
				end
				if best then return best end
			end
		end
		return nil
	end
	if priorityBossPhase then
		for skipPass = 1, 2 do
			local best, bestD
			for _, nape in ipairs(napeList) do
				local info = data[nape]
				if isArmoredOrErenBoss(info) and usable(nape, skipPass == 2) then
					local targetPos = nape.Position
					local d = (targetPos - referencePosition).Magnitude
					if not bestD or d < bestD then best, bestD = nape, d end
				end
			end
			if best then return best end
		end
	end
	if bossOnlyAfterSkip then return nil end -- Sau E: tuyệt đối không quay lại titan con nếu boss chưa có nape dùng được.
	if escortPriority and Mode.findEscortRoot then
		local escortRoot = Mode.findEscortRoot()
		if escortRoot then referencePosition = escortRoot.Position end
	elseif Mode.DefendErenActive and Mode.findErenRoot then
		local erenPart = Mode.findErenRoot()
		if erenPart then referencePosition = erenPart.Position end
	end
	if escortPriority then
		-- Có tàu/Eren: quét titan con trước, chỉ đánh boss khi không còn titan con.
		for bossPass = 1, 2 do
			for skipPass = 1, 2 do
				local best, bestD
				for _, nape in ipairs(napeList) do
					local info = data[nape]
					if info and (info.boss == (bossPass == 2)) and usable(nape, skipPass == 2) then
						local targetPos = nape.Position
						local d = (targetPos - referencePosition).Magnitude
						if not bestD or d < bestD then best, bestD = nape, d end
					end
				end
				if best then return best end
			end
		end
	else
		-- Không có mục tiêu hộ tống: chém hết titan con trước, hết titan con mới tới boss (gần nhất trong mỗi nhóm).
		for bossPass = 1, 2 do
			for skipPass = 1, 2 do
				local best, bestD
				for _, nape in ipairs(napeList) do
					local info = data[nape]
					if info and (not not info.boss) == (bossPass == 2) and usable(nape, skipPass == 2) then
						local targetPos = nape.Position
						local d = (targetPos - referencePosition).Magnitude
						if not bestD or d < bestD then best, bestD = nape, d end
					end
				end
				if best then return best end
			end
		end
	end
	return nil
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
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hp = hum and hum.MaxHealth > 0 and math.floor(hum.Health / hum.MaxHealth * 100 + 0.5) or nil
	local hud = findPath(playerGui, { "Interface", "HUD", "Main", "Top", "7" })
	local bladeLabel = hud and findPath(hud, { "Blades", "Sets" })
	local bladeText = bladeLabel and bladeLabel:IsA("TextLabel") and bladeLabel.Text:gsub("<[^>]*>", "") or "--"
	local gasLabel = hud and findPath(hud, { "Gas", "Percentage" })
	local gasText = gasLabel and gasLabel:IsA("TextLabel") and gasLabel.Text:gsub("<[^>]*>", "") or "--"
	local gradient = hud and findPath(hud, { "Blades", "Inner", "Bar", "Gradient" })
	local durability = gradient and gradient.Offset and gradient.Offset.X
	local durText = durability and (durability < 0 and "Hỏng" or (tostring(math.floor(math.clamp(durability, 0, 1) * 100 + 0.5)) .. "%")) or "--"
	local line3 = ("HP: %s | Kiếm: %s | Bền: %s | Gas: %s"):format(hp and (hp .. "%") or "--", bladeText, durText, gasText)
	local text = line1 .. "\n" .. line2 .. "\n" .. line3
	if text == lastTitanText then return end
	lastTitanText = text
	if TitanLabel then pcall(function() TitanLabel:SetText(line1) end) end
	if SessionLabel then pcall(function() SessionLabel:SetText(line2) end) end
	if GearLabel then pcall(function() GearLabel:SetText(line3) end) end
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

------------------------------------------------------------------ UI game (Rewards / Blade)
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
	if Mode.noclipOff or not ((Noclip or (Mode.noclipUntil and os.clock() < Mode.noclipUntil)) and AutoFarm and char and char.Parent) then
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

-- chống rơi xuống void khi noclip (map chưa load kịp): không bao giờ để Y < VOID_Y, bị rơi thì kéo lên lại + triệt vận tốc rơi
local VOID_Y = 1
RunService.Heartbeat:Connect(function()
	if Mode.dead or not ((Noclip or (Mode.noclipUntil and os.clock() < Mode.noclipUntil)) and AutoFarm) then return end
	local h = hrp
	if not (h and h.Parent) then return end
	local pos = h.Position
	if pos.Y < VOID_Y then
		h.CFrame = h.CFrame + Vector3.new(0, VOID_Y - pos.Y, 0)
		local v = h.AssemblyLinearVelocity
		h.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y, 0), v.Z)
	end
end)

------------------------------------------------------------------ vòng lặp teleport + M1

-- Đến mục tiêu bằng teleport một lần, sau đó di chuyển thành vòng tròn liên tục để duy trì sát thương.
local function orbitFarm(center, radius, speed, dt)
	if not (hrp and hrp.Parent and center) then return end
	radius = math.max(8, tonumber(radius) or 50)
	speed = math.max(1, tonumber(speed) or 100) -- tốc độ tuyến tính, stud/giây
	local now = os.clock()
	local state = Mode.farmOrbit
	if not state or (state.center - center).Magnitude > 30 then
		local offset = Vector3.new(radius, 0, 0)
		local startPos = center + offset
		local rotation = hrp.CFrame - hrp.Position
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.CFrame = CFrame.new(startPos) * rotation
		state = { center = center, angle = 0, lastAt = now }
		Mode.farmOrbit = state
		return
	end
	state.center = center
	local delta = math.clamp(dt or (now - (state.lastAt or now)), 0, 0.1)
	state.lastAt = now
	state.angle = (state.angle + (speed / radius) * delta) % (math.pi * 2)
	local offset = Vector3.new(math.cos(state.angle) * radius, 0, math.sin(state.angle) * radius)
	local nextPos = center + offset
	local tangent = Vector3.new(-math.sin(state.angle), 0, math.cos(state.angle))
	hrp.CFrame = CFrame.lookAt(nextPos, nextPos + tangent)
	hrp.AssemblyLinearVelocity = tangent * speed
end

-- Colossal Raid Phase 2: sau khi mục tiêu Stall biến mất/hoàn tất, ưu tiên Colossal.
Mode.colossalSawStall = false
Mode.phase2Active = false
Mode.colossalPhase2Boss = function()
	local matchTypeNow = getMatchType and getMatchType()
	if matchTypeNow ~= nil and matchTypeNow ~= "Raids" then Mode.colossalSawStall = false return nil end
	local folder = workspace:FindFirstChild("Titans")
	local boss = folder and (folder:FindFirstChild("Colossal_Titan") or folder:FindFirstChild("Colossal Titan"))
	local hum = boss and boss:FindFirstChildOfClass("Humanoid")
	if not (boss and hum and hum.Health > 0) then Mode.colossalSawStall = false return nil end
	local objectives = RS:FindFirstChild("Objectives")
	local stall
	for _, name in ipairs({ "Stall_Colossal_Titan", "Stall_Colossal", "Stall_Bertholdt", "Stall_Bertholdt_Titan" }) do
		stall = objectives and objectives:FindFirstChild(name)
		if stall then break end
	end
	if stall then
		Mode.colossalSawStall = true
		local value = tonumber(stall.Value) or 0
		local requirement = tonumber(stall:GetAttribute("Requirement")) or 1
		if value >= requirement then return boss end
		return nil
	end
	if Mode.colossalSawStall then return boss end
	return nil
end
Mode.phase2Orbit = function(boss, pos, dt)
	local root = RefillHelpers.titanRoot(boss) or boss.PrimaryPart or boss:FindFirstChildWhichIsA("BasePart", true)
	if not root then return false end
	local bossPos = root.Position
	local station = RefillHelpers.pickStation and RefillHelpers.pickStation() or nil
	local stationPos = station and RefillHelpers.posOf(station) or nil
	local away = Vector3.new(1, 0, 0)
	if stationPos then
		local flat = Vector3.new(bossPos.X - stationPos.X, 0, bossPos.Z - stationPos.Z)
		if flat.Magnitude > 1 then away = flat.Unit end
	end
	-- Dời tâm quỹ đạo về phía đối diện trạm refill, rồi bay vòng trên boss.
	local bossNape
	for _, nape in ipairs(napeList) do
		local info = data[nape]
		if info and info.model == boss and not info.limb and nape.Parent then bossNape = nape break end
	end
	local basePos = bossNape and bossNape.Position or bossPos
	local center = basePos + away * math.max(25, Config.OrbitRadius * 0.5) + Vector3.new(0, 20, 0)
	local radial = Vector3.new(pos.X - center.X, 0, pos.Z - center.Z)
	if radial.Magnitude < 5 then radial = away end
	local angle = math.atan2(radial.Z, radial.X)
	local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
	local towardStation = stationPos and Vector3.new(stationPos.X - center.X, 0, stationPos.Z - center.Z) or Vector3.zero
	local direction = (towardStation.Magnitude > 1 and tangent:Dot(towardStation) > 0) and -1 or 1
	return center, direction
end

-- Lệch tâm vòng bay trên đầu boss để boss không đi về phía HQ / trạm refill.
-- Wave: tránh cả HQ (giữa các zone NPC) lẫn trạm refill | Raid (và map khác): chỉ tránh trạm refill.
Mode.bossAwayCache = { t = 0, boss = nil, v = Vector3.zero }
Mode.bossAway = function(bossPos)
	local c = Mode.bossAwayCache
	local now = os.clock()
	if now - c.t < 0.5 then return c.v end
	local avoid = {}
	local station = RefillHelpers.pickStation and RefillHelpers.pickStation()
	if station then avoid[#avoid + 1] = RefillHelpers.posOf(station) end
	local ty = getMatchType and getMatchType()
	if ty == "Raids" and Mode.isArmoredRaid and Mode.isArmoredRaid() and Mode.findShipRoot then
		local ship = Mode.findShipRoot()
		if ship and ship.Parent then avoid[#avoid + 1] = ship.Position end
	end
	if ty ~= "Raids" and Mode.hqCenterPos then
		local okH, hq = pcall(Mode.hqCenterPos)
		if okH and hq then avoid[#avoid + 1] = hq end
	end
	local sum = Vector3.zero
	for _, a in ipairs(avoid) do
		local flat = Vector3.new(bossPos.X - a.X, 0, bossPos.Z - a.Z)
		if flat.Magnitude > 1 then sum += flat.Unit end
	end
	local v = Vector3.zero
	if ty == "Waves" then
		-- Wave: điểm càng gần boss càng đẩy mạnh; HQ và refills nằm đối nhau thì lệch ngang
		local push = Vector3.zero
		for _, a in ipairs(avoid) do
			local flat = Vector3.new(bossPos.X - a.X, 0, bossPos.Z - a.Z)
			if flat.Magnitude > 1 then push += flat.Unit / flat.Magnitude end
		end
		if push.Magnitude > 1e-5 and sum.Magnitude > 0.5 then
			v = push.Unit
		elseif #avoid > 0 then
			local flat = Vector3.new(bossPos.X - avoid[#avoid].X, 0, bossPos.Z - avoid[#avoid].Z)
			if flat.Magnitude > 1 then v = Vector3.new(-flat.Z, 0, flat.X).Unit end
		end
		v = v * (tonumber(Config.WaveLeadDist) or 160)
	elseif sum.Magnitude > 0.1 then
		v = sum.Unit * (tonumber(Config.BossLeadDist) or 120) -- Wave + Raid: lệch xa để kéo boss ra khỏi HQ / refills
	end
	c.t, c.v = now, v
	return v
end

-- Boss chạy về phía refills (hoặc HQ ở Wave): hạ xuống cao hơn đầu boss Config.BossLureDown, tele giữ ở đó Config.BossLureHold giây
-- cho boss bám theo mình, rồi tele lên độ cao hơn đầu titan; vòng farm sau đó bay lệch BossLeadDist để dắt boss đi xa
Mode.lure = { prev = nil, last = 0, active = false }
task.spawn(function()
	while not Mode.dead do
		task.wait(0.25)
		local L = Mode.lure
		local okL, errL = pcall(function()
			if not (AutoFarm and hrp and hrp.Parent) or reloading or Mode.farmHalted() or Recovery.Blocked or Mode.paused
				or Mode.phase2Active or Mode.skillTravel or (rewardsUI and rewardsUI.Visible) then
				L.prev = nil
				return
			end
			local mt = getMatchType and getMatchType()
			if mt ~= "Waves" and mt ~= "Raids" then return end
			local asMode, asPos = Mode.armoredShipMode()
			if Mode.hasEscortObjective and Mode.hasEscortObjective() and not asMode then return end -- hộ tống thường: logic riêng
			local bpos, headY = Mode.anyBossPos()
			if asPos then bpos, headY = asPos, asPos.Y end
			if not bpos then L.prev = nil return end
			local avoid = {}
			if asMode then
				local ship = Mode.findShipRoot and Mode.findShipRoot()
				if ship and ship.Parent then avoid[#avoid + 1] = ship.Position end
			end
			local station = RefillHelpers.pickStation and RefillHelpers.pickStation()
			if station then avoid[#avoid + 1] = RefillHelpers.posOf(station) end
			if mt == "Waves" and Mode.hqCenterPos then
				local okH, hq = pcall(Mode.hqCenterPos)
				if okH and hq then avoid[#avoid + 1] = hq end
			end
			local dmin
			for _, a in ipairs(avoid) do
				local d = Vector3.new(bpos.X - a.X, 0, bpos.Z - a.Z).Magnitude
				if not dmin or d < dmin then dmin = d end
			end
			if not dmin then return end
			local approaching = L.prev ~= nil and dmin < L.prev - 0.5
			L.prev = dmin
			if dmin > Config.BossNearRefill then return end
			if not (approaching or dmin < 120) then return end
			if os.clock() - L.last < 5 then return end
			L.last, L.active = os.clock(), true
			Mode.skillTravel, Mode.skillTravelAt = true, os.clock() -- vòng farm đứng yên trong lúc mồi
			local cf = hrp.CFrame
			Mode.noclipUntil = os.clock() + 4
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.Anchored = true
			hrp.CFrame = CFrame.new(cf.Position.X, headY + Config.BossLureDown, cf.Position.Z) * (cf - cf.Position)
			task.wait(Config.BossLureHold)
			if hrp and hrp.Parent then
				local top = Mode.titanTopY and Mode.titanTopY()
				local upY = top and (top + Mode.farmHeight()) or cf.Position.Y
				local pnow = hrp.Position
				hrp.CFrame = CFrame.new(pnow.X, upY, pnow.Z) * (cf - cf.Position)
			end
		end)
		if L.active then -- dọn dù có lỗi
			L.active = false
			if hrp and hrp.Parent then hrp.Anchored = false hrp.AssemblyLinearVelocity = Vector3.zero end
			Mode.farmOrbit, Mode.idleY = nil, nil
			Mode.skillTravel = false
			if Mode.rehold then Mode.rehold() end
		end
		if not okL then warn("[DxZ] mồi boss lỗi: " .. tostring(errL)) end
	end
end)

-- Smooth Hub Colossal Raid: cannon Phase 1 + defend Eren + stop cannon in Phase 2.
do
	Mode.DefendErenActive = false
	-- phase 1 = còn Colossal sống và chưa sang phase 2
	Mode.colossalPhase1 = function()
		return Mode.findColossal ~= nil and Mode.findColossal() ~= nil and Mode.colossalPhase2Boss() == nil
	end
	-- Auto Cannon Def Eren (logic Mini) đang chạy trong raid Colossal: chỉ pháo + spear, farm / thunder / skill cũ của Lite nghỉ
	Mode.colossalP1Cannon = function()
		return Mode.miniOwns == true and Mode.colossalPhase1()
	end
	Mode.findColossal = function()
		local folder = workspace:FindFirstChild("Titans")
		local boss = folder and (folder:FindFirstChild("Colossal_Titan") or folder:FindFirstChild("Colossal Titan"))
		local hum = boss and boss:FindFirstChildOfClass("Humanoid")
		return (boss and hum and hum.Health > 0) and boss or nil
	end
	Mode.findErenRoot = function()
		-- đang chém Eren boss thì KHÔNG còn Eren để thủ: bỏ cache, tắt chế độ hộ tống (Colossal phase 2 vẫn thủ Eren)
		if Mode.erenBossAlive() then Mode.erenCache = nil return nil end
		local cached = Mode.erenCache
		if cached and cached.Parent then return cached end
		if os.clock() < (Mode.erenSearchAt or 0) then return nil end
		Mode.erenSearchAt = os.clock() + 5
		local chars, titans = workspace:FindFirstChild("Characters"), workspace:FindFirstChild("Titans")
		local exact, loose
		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("Model") and not (chars and obj:IsDescendantOf(chars)) and not (titans and obj:IsDescendantOf(titans)) then
				local name = obj.Name:lower()
				if name == "eren" or name == "eren_yeager" or name == "eren yeager" or name == "erenyeager" then
					exact = exact or obj
				elseif name:match("^eren%f[%A]") or name:find("[_ ]eren%f[%A]") then
					loose = loose or obj
				end
			end
		end
		local model = exact or loose
		local part = model and (model.PrimaryPart or model:FindFirstChild("HumanoidRootPart") or model:FindFirstChildWhichIsA("BasePart", true))
		Mode.erenCache = part
		return part
	end
	-- vị trí Eren theo node Unclimbable.Objective.Defend_Eren* (cách của bản mini)
	Mode.defendErenNodePos = function()
		local node = workspace:FindFirstChild("Unclimbable")
		node = node and node:FindFirstChild("Objective")
		if not node then return nil end
		for _, child in ipairs(node:GetChildren()) do
			if child.Name:match("^Defend_Eren") then
				if child:IsA("BasePart") then return child.Position end
				local c = child:FindFirstChild("Collider") or child:FindFirstChild("Hitbox") or child:FindFirstChild("RootPart")
				if c and c:IsA("BasePart") then return c.Position end
				local part = child:FindFirstChildWhichIsA("BasePart", true)
				if part then return part.Position end
			end
		end
		return nil
	end
	-- titan (nape) trong vùng Eren, gần Eren nhất trước: { { pos = Vector3, d = number }, ... }
	Mode.erenZoneList = function(radiusOverride)
		local eren = Mode.findErenRoot()
		local erenPos = (eren and eren.Position) or Mode.defendErenNodePos()
		if not erenPos then return {}, nil end
		local out = {}
		local folder, radius = workspace:FindFirstChild("Titans"), radiusOverride or tonumber(Options.DefendErenRadius.Value) or 120
		for _, titan in ipairs(folder and folder:GetChildren() or {}) do
			local tState = titan:GetAttribute("State")
			if titan:IsA("Model") and not titan.Name:lower():find("colossal", 1, true) and tState ~= "Roar" and tState ~= "HeatWave" then
				local hum = titan:FindFirstChildOfClass("Humanoid")
				local hitboxes = titan:FindFirstChild("Hitboxes")
				local hitFolder = hitboxes and hitboxes:FindFirstChild("Hit")
				local nape = hitFolder and hitFolder:FindFirstChild("Nape")
				local info = nape and data[nape]
				local napePos = (info and anchorPos(info)) or (nape and nape.Position)
				if not (info and info.boss) and not titan:GetAttribute("Killed") and (not hum or hum.Health > 0) and napePos then
					local d = (napePos - erenPos).Magnitude
					if d <= radius then out[#out + 1] = { pos = napePos, d = d, titan = titan } end
				end
			end
		end
		table.sort(out, function(x, y) return x.d < y.d end)
		return out, (eren or { Position = erenPos })
	end
	Mode.erenThreats = function()
		local list, eren = Mode.erenZoneList()
		return #list, eren
	end
	Mode.findShipRoot = function()
		if Mode.shipRootCache and Mode.shipRootCache.Parent then return Mode.shipRootCache end
		if os.clock() < (Mode.shipRootSearchAt or 0) then return nil end
		Mode.shipRootSearchAt = os.clock() + 0.75
		local chars, titans = workspace:FindFirstChild("Characters"), workspace:FindFirstChild("Titans")
		local best
		for _, obj in ipairs(workspace:GetDescendants()) do
			if (obj:IsA("Model") or obj:IsA("BasePart")) and not (chars and obj:IsDescendantOf(chars)) and not (titans and obj:IsDescendantOf(titans)) then
				local name = obj.Name:lower()
				if name:find("ship", 1, true) or name:find("boat", 1, true) then
					local part = obj:IsA("BasePart") and obj or (obj.PrimaryPart or obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChildWhichIsA("BasePart", true))
					if part then best = part break end
				end
			end
		end
		Mode.shipRootCache = best
		return best
	end
	Mode.hasShipObjective = function()
		if getMatchType and getMatchType() == "Waves" then return false end -- logic hộ tống chỉ dành cho Raid
		local ship = Mode.findShipRoot()
		return ship ~= nil and ship.Parent ~= nil
	end
	Mode.armoredRaidCheckAt = 0
	Mode.armoredRaidCache = false
	Mode.armoredRaidSeen = false
	Mode.isArmoredRaid = function()
		local now = os.clock()
		if not (getMatchType and getMatchType() == "Raids") then
			Mode.armoredRaidCache, Mode.armoredRaidSeen = false, false
			Mode.armoredRaidCheckAt = now + 0.5
			return false
		end
		local selectedBoss = tostring(Options.RaidObj and Options.RaidObj.Value or ""):lower()
		if selectedBoss:find("colossal", 1, true) then
			Mode.armoredRaidCache, Mode.armoredRaidSeen = false, false
			Mode.armoredRaidCheckAt = now + 0.5
			return false
		end
		if now < (Mode.armoredRaidCheckAt or 0) then return Mode.armoredRaidCache end
		Mode.armoredRaidCheckAt = now + 0.5
		Mode.armoredRaidCache = false
		if selectedBoss:find("armored", 1, true) then Mode.armoredRaidSeen = true end
		local folder = workspace:FindFirstChild("Titans")
		for _, model in ipairs(folder and folder:GetChildren() or {}) do
			if model:IsA("Model") and model.Name:lower():find("armored", 1, true) then
				Mode.armoredRaidSeen = true
				break
			end
		end
		Mode.armoredRaidCache = Mode.armoredRaidSeen
		return Mode.armoredRaidCache
	end
	Mode.findEscortRoot = function()
		-- Ship được ưu tiên làm tâm quỹ đạo trong nhiệm vụ bảo vệ thuyền.
		local ship = Mode.findShipRoot()
		if ship and ship.Parent then return ship end
		local eren = Mode.findErenRoot()
		if eren and eren.Parent then return eren end
		return nil
	end
	Mode.hasEscortObjective = function()
		if getMatchType and getMatchType() == "Waves" then return false end
		if Mode.hasShipObjective and Mode.hasShipObjective() then return true end
		if Mode.findErenRoot() then return true end
		return false
	end
		-- ===================== LOGIC PHÁO + DEF EREN CỦA BẢN MINI (1 toggle: AutoCannonDefEren) =====================
		-- Phase 1: ngồi pháo bắn Colossal LIÊN TỤC; spear chỉ để thủ Eren (S_Fire + 8 S_Explode); hết spear / qua 60s -> nghỉ: skill 2 / 3 + nạp spear rồi quay lại pháo
		-- Phase 2 (Stall xong): dừng pháo + skill, đứng sau lưng Colossal, spear 8 hit vào nape boss, vẫn thủ Eren
		-- Khi toggle bật và có Colossal: Mode.miniOwns = true -> farm / thunder / skill spam cũ của Lite nghỉ hết
		local MC = {
			SkillCd = 60, Hits = 8, ExplodeArg = 2.5,
			ErenRadius = 120, DeepRadius = 50,
			P1Min = 4, P2Min = 5, VolleyGap = 0.5,
			RestEvery = 60, MinShotGap = 1, ImpactCount = 10,
			PerchHeight = 150, BossPerchHeight = 50, BossPerchBack = 250,
		}
		local MKEYS = { [2] = Enum.KeyCode.Two, [3] = Enum.KeyCode.Three }
		local CollectionService = game:GetService("CollectionService")
		local MS = {
			refilling = false, firing = false, skillBusy = false,
			lastShot = 0, cannonNext = 0, cannonModel = nil,
			sawStall = false, p2 = false, perch = nil,
			opened = false, shootStart = nil,
		}
		local mAlive = true
		local function mOn()
			local t = Toggles.AutoCannonDefEren
			return t ~= nil and t.Value == true and not Mode.dead and mAlive
		end
		local function setCannonStatus(text)
			pcall(function() Mode.CannonStatusLabel:SetText("Cannon / Def Eren: " .. tostring(text)) end)
		end

		local function mRoot()
			local c = player.Character
			return c and c:FindFirstChild("HumanoidRootPart")
		end
		local function mHumanoid()
			local c = player.Character
			return c and c:FindFirstChildOfClass("Humanoid")
		end
		local function mMounted()
			local r = mRoot()
			return r ~= nil and r:FindFirstChild("Cannon") ~= nil
		end
		local function mTapKey(key, hold)
			pcall(function()
				VIM:SendKeyEvent(true, key, false, game)
				task.wait(hold or 0.05)
				VIM:SendKeyEvent(false, key, false, game)
			end)
		end
		local function mInvoke(...)
			if not getRemote then return false, "GET missing" end
			local args = table.pack(...)
			local done, ok, res = false, false, nil
			task.spawn(function()
				ok, res = pcall(function() return getRemote:InvokeServer(table.unpack(args, 1, args.n)) end)
				done = true
			end)
			local t0 = os.clock()
			while not done and os.clock() - t0 < 8 do task.wait(0.05) end
			if not done then return false, "timeout" end
			return ok, res
		end

		local function mFindColossal()
			local folder = workspace:FindFirstChild("Titans")
			local boss = folder and (folder:FindFirstChild("Colossal_Titan") or folder:FindFirstChild("Colossal Titan"))
			local hum = boss and boss:FindFirstChildOfClass("Humanoid")
			if boss and hum and hum.Health > 0 then return boss end
			return nil
		end
		-- phase 2 = mục tiêu Stall của Colossal đã xong (hoặc đã từng thấy Stall rồi biến mất)
		local function mIsPhase2(boss)
			if not boss then MS.sawStall = false return false end
			local obj = RS:FindFirstChild("Objectives")
			local stall
			for _, n in ipairs({ "Stall_Colossal_Titan", "Stall_Colossal", "Stall_Bertholdt", "Stall_Bertholdt_Titan" }) do
				stall = obj and obj:FindFirstChild(n)
				if stall then break end
			end
			if stall then
				MS.sawStall = true
				return (tonumber(stall.Value) or 0) >= (tonumber(stall:GetAttribute("Requirement")) or 1)
			end
			return MS.sawStall
		end
		local function mNapeOf(model)
			local h = model:FindFirstChild("Hitboxes")
			local hit = h and h:FindFirstChild("Hit")
			local n = hit and hit:FindFirstChild("Nape")
			if n and n:IsA("BasePart") then return n end
			return nil
		end
		-- hướng "sau lưng" Colossal trên mặt phẳng ngang (nape nằm ở lưng nên dùng để kiểm tra lại hướng nhìn)
		local function mBackDir(boss)
			local pp = boss.PrimaryPart or boss:FindFirstChild("HumanoidRootPart")
			if not pp then return Vector3.new(0, 0, -1) end
			local back = -pp.CFrame.LookVector
			back = Vector3.new(back.X, 0, back.Z)
			local nape = mNapeOf(boss)
			if nape then
				local off = nape.Position - pp.Position
				off = Vector3.new(off.X, 0, off.Z)
				if off.Magnitude > 3 and back.Magnitude > 0.01 and off:Dot(back) < 0 then back = -back end
			end
			if back.Magnitude < 0.01 then return Vector3.new(0, 0, -1) end
			return back.Unit
		end
		local function mBossPositions(boss)
			local nape = mNapeOf(boss)
			local base = (nape and nape.Position) or (boss.PrimaryPart and boss.PrimaryPart.Position)
			if not base then return {} end
			local out = {}
			for i = 1, MC.Hits do
				out[i] = base + Vector3.new((math.random() - 0.5) * 0.1, (math.random() - 0.5) * 0.1, (math.random() - 0.5) * 0.1)
			end
			return out
		end
		local function mImpactPos(boss)
			if not boss then return nil end
			if boss.PrimaryPart then return boss.PrimaryPart.Position end
			local n = mNapeOf(boss)
			return n and n.Position or nil
		end

		-- vị trí Eren: node Unclimbable.Objective.Defend_Eren*, dự phòng model tên eren
		local mErenCache, mErenSearchAt = nil, 0
		local function mErenPos()
			local node = workspace:FindFirstChild("Unclimbable")
			node = node and node:FindFirstChild("Objective")
			if node then
				for _, child in ipairs(node:GetChildren()) do
					if child.Name:match("^Defend_Eren") then
						if child:IsA("BasePart") then return child.Position end
						local c = child:FindFirstChild("Collider") or child:FindFirstChild("Hitbox") or child:FindFirstChild("RootPart")
						if c and c:IsA("BasePart") then return c.Position end
						local part = child:FindFirstChildWhichIsA("BasePart", true)
						if part then return part.Position end
					end
				end
			end
			if mErenCache and mErenCache.Parent then return mErenCache.Position end
			if os.clock() < mErenSearchAt then return nil end
			mErenSearchAt = os.clock() + 5
			local chars, titans = workspace:FindFirstChild("Characters"), workspace:FindFirstChild("Titans")
			for _, obj in ipairs(workspace:GetDescendants()) do
				if obj:IsA("Model") and not (chars and obj:IsDescendantOf(chars)) and not (titans and obj:IsDescendantOf(titans)) then
					local name = obj.Name:lower()
					if name == "eren" or name == "eren_yeager" or name == "eren yeager" or name == "erenyeager" then
						mErenCache = obj.PrimaryPart or obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChildWhichIsA("BasePart", true)
						break
					end
				end
			end
			return mErenCache and mErenCache.Position or nil
		end
		local MBOSS_NAMES = { Attack_Titan = true, Armored_Titan = true, Female_Titan = true }
		-- titan con trong bán kính quanh Eren, gần Eren nhất trước
		local function mZoneTitans(radius)
			local ep = mErenPos()
			if not ep then return {} end
			local out = {}
			local folder = workspace:FindFirstChild("Titans")
			for _, t in ipairs(folder and folder:GetChildren() or {}) do
				if t:IsA("Model") and not t.Name:lower():find("colossal", 1, true) and not MBOSS_NAMES[t.Name] then
					local st = t:GetAttribute("State")
					if st ~= "Roar" and st ~= "HeatWave" and not t:GetAttribute("Killed") then
						local hum = t:FindFirstChildOfClass("Humanoid")
						local nape = mNapeOf(t)
						if nape and (not hum or hum.Health > 0) then
							local d = (nape.Position - ep).Magnitude
							if d <= radius then out[#out + 1] = { pos = nape.Position, d = d, titan = t } end
						end
					end
				end
			end
			table.sort(out, function(a, b) return a.d < b.d end)
			return out
		end

		-------------------------------------------------------------- spear
		local function mSpears()
			local c = player.Character
			local a = c and c:GetAttribute("Spears")
			if type(a) ~= "number" then return nil end
			return a
		end
		-- chỉ số spear thật trên tay (16 -> 1); 0 = hết; nil = không đọc được
		local function mSpearIndex()
			local chars = workspace:FindFirstChild("Characters")
			local ch = (chars and chars:FindFirstChild(player.Name)) or player.Character
			local rig = ch and ch:FindFirstChild("Rig_" .. player.Name)
			if not rig then return nil end
			local L = rig:FindFirstChild("LeftLowerArm") and rig.LeftLowerArm:FindFirstChild("Spears")
			local R = rig:FindFirstChild("RightLowerArm") and rig.RightLowerArm:FindFirstChild("Spears")
			if not (L or R) then return nil end
			for i = 16, 1, -1 do
				local h = (i % 2 == 0) and R or L
				local sp = h and h:FindFirstChild(tostring(i))
				if sp and sp:GetAttribute("Used") ~= true and sp.Transparency < 0.9 then return i end
			end
			return 0
		end
		Mode.spearIndex = mSpearIndex
		local function mBodyHasSpear()
			local i = mSpearIndex()
			if i == nil then return nil end
			return i > 0
		end
		-- 1 spear: S_Fire rồi đúng 8 lần S_Explode (positions lặp lại nếu ít hơn 8)
		local function mVolley(positions)
			if not (getRemote and postRemote) or #positions == 0 then return false end
			local idx = mSpearIndex()
			local ok, res = pcall(function() return getRemote:InvokeServer("Spears", "S_Fire", tostring(idx or MC.Hits)) end)
			if not (ok and res == true) then
				ok, res = pcall(function() return getRemote:InvokeServer("Spears", "S_Fire", tostring(MC.Hits)) end)
			end
			if ok and res == true then
				task.wait(0.03)
				for i = 1, MC.Hits do
					postRemote:FireServer("Spears", "S_Explode", positions[((i - 1) % #positions) + 1], MC.ExplodeArg)
				end
				return true
			end
			postRemote:FireServer("Spears", "Reset")
			return false
		end

		local mHitSet, mDeepSet = {}, {}
		local mLastVolley = 0
		task.spawn(function()
			while mAlive and not Mode.dead do
				task.wait(0.1)
				pcall(function()
					if not mOn() or MS.refilling or game.PlaceId == LOBBY_PLACE then return end
					local boss = mFindColossal()
					if not boss then mHitSet, mDeepSet = {}, {} return end
					if os.clock() - mLastVolley < MC.VolleyGap then return end
					local p2 = mIsPhase2(boss)
					local idx = mSpearIndex()
					if idx == nil then
						local a = mSpears()
						if a and a <= 0 then idx = 0 end
					end
					if idx == 0 then return end -- hết spear: luồng nạp lo

					local zoneAll = mZoneTitans(MC.ErenRadius)
					local inZone = {}
					for _, e in ipairs(zoneAll) do inZone[e.titan] = true end
					for t in pairs(mHitSet) do if not inZone[t] then mHitSet[t] = nil end end
					for t in pairs(mDeepSet) do if not inZone[t] then mDeepSet[t] = nil end end
					local fresh = {}
					for _, e in ipairs(zoneAll) do if not mHitSet[e.titan] then fresh[#fresh + 1] = e end end
					local deepT
					for _, e in ipairs(zoneAll) do
						if e.d <= MC.DeepRadius and not mDeepSet[e.titan] then deepT = e break end
					end

					local list, mode
					if idx == 1 then -- còn đúng 1 spear: dùng cho titan con (cả map, gần Eren trước)
						local m = mZoneTitans(math.huge)
						if #m > 0 then list, mode = m, "last" end
					end
					if not mode and deepT then
						local m = mZoneTitans(math.huge)
						if #m > 0 then list, mode = m, "deep" end
					end
					if not mode and #fresh >= (p2 and MC.P2Min or MC.P1Min) then list, mode = fresh, "zone" end
					if not mode and p2 then mode = "boss" end -- phase 2: hết việc thủ Eren thì đánh boss
					if not mode then return end

					local pos = {}
					if mode == "boss" then
						pos = mBossPositions(boss)
						if #pos == 0 then return end
						local r0 = mRoot()
						if MS.perch and r0 and (r0.Position - MS.perch).Magnitude > 12 then return end -- chờ tele ra sau lưng Colossal xong mới S_Fire
					else
						for i, e in ipairs(list) do pos[i] = e.pos end
					end

					mLastVolley = os.clock()
					if mVolley(pos) then
						if list then
							for i = 1, math.min(#list, MC.Hits) do
								local t = list[i].titan
								if t then mHitSet[t] = true end
							end
						end
						if mode == "deep" and deepT then mDeepSet[deepT.titan] = true end
					end
				end)
			end
		end)

		-------------------------------------------------------------- nạp spear (tele tới trạm, bấm R, tele về)
		local mStations, mStationsAt = {}, 0
		local function mPosOf(inst)
			if inst:IsA("Model") then return inst:GetPivot().Position end
			return inst.Position
		end
		local function mFindStations()
			if os.clock() - mStationsAt < 30 and #mStations > 0 then return mStations end
			local list, models = {}, {}
			for i, d in ipairs(workspace:GetDescendants()) do
				if i % 1500 == 0 then task.wait() end
				if d.Name == "Refill" and d:IsA("BasePart") then
					if d:FindFirstAncestor("GasTanks") or d:FindFirstAncestor("Unclimbable") then list[#list + 1] = d end
				elseif d.Parent and d.Parent.Name == "GasTanks" and d:IsA("Model") then
					models[#models + 1] = d
				end
			end
			if #list == 0 then list = models end
			mStations, mStationsAt = list, os.clock()
			return list
		end
		local function mBoardLeft(st)
			local t = st:FindFirstChild("Title", true)
			if t and (t:IsA("TextLabel") or t:IsA("TextButton")) then
				local txt = tostring(t.Text):gsub("<[^>]*>", "")
				return tonumber(txt:match("(%d+)%s*/%s*%d+"))
			end
			return nil
		end
		local function mHasRoof(st)
			local ok, hit = pcall(function()
				local ex = {}
				if player.Character then ex[#ex + 1] = player.Character end
				local tf = workspace:FindFirstChild("Titans")
				if tf then ex[#ex + 1] = tf end
				local ch = workspace:FindFirstChild("Characters")
				if ch then ex[#ex + 1] = ch end
				local rp = RaycastParams.new()
				rp.FilterType = Enum.RaycastFilterType.Exclude
				rp.FilterDescendantsInstances = ex
				return workspace:Raycast(mPosOf(st) + Vector3.new(0, 4, 0), Vector3.new(0, 600, 0), rp)
			end)
			return ok and hit ~= nil
		end
		-- ưu tiên: còn lượt -> không mái -> cao nhất; hòa thì gần mình nhất
		local function mPickStation()
			local list = mFindStations()
			if #list == 0 then return nil end
			local cands = {}
			for _, st in ipairs(list) do
				if st.Parent then
					local left = mBoardLeft(st)
					if left == nil or left > 0 then cands[#cands + 1] = st end
				end
			end
			if #cands == 0 then
				for _, st in ipairs(list) do if st.Parent then cands[#cands + 1] = st end end
			end
			local r = mRoot()
			local best, bRoof, bY, bDist
			for _, st in ipairs(cands) do
				local p = mPosOf(st)
				local roof = mHasRoof(st)
				local dist = r and (p - r.Position).Magnitude or 0
				local better
				if not best then better = true
				elseif roof ~= bRoof then better = not roof
				elseif math.abs(p.Y - bY) > 3 then better = p.Y > bY
				else better = dist < bDist end
				if better then best, bRoof, bY, bDist = st, roof, p.Y, dist end
			end
			return best
		end

		-------------------------------------------------------------- pháo (phase 1)
		-- chọn pháo theo tag "Cannon" (không có chủ hoặc của mình, trong bán kính 4000 quanh Colossal), gần mình nhất
		local function mChooseCannon(boss)
			local bossPos = boss and boss.PrimaryPart and boss.PrimaryPart.Position
			local best, bestD
			for _, obj in ipairs(CollectionService:GetTagged("Cannon")) do
				local base = obj:FindFirstChild("Base")
				if base then
					local owner = obj:GetAttribute("Player")
					local fromBoss = bossPos and (bossPos - base.Position).Magnitude or 0
					if (not owner or owner == player.Name) and (not bossPos or fromBoss <= 4000) then
						local r = mRoot()
						local d = r and (r.Position - base.Position).Magnitude or 0
						if not bestD or d < bestD then best, bestD = obj, d end
					end
				end
			end
			return best
		end
		Mode.chooseCannon = mChooseCannon

		local function mDismount(model)
			model = model or MS.cannonModel
			if model then
				local base = model:FindFirstChild("Base")
				local barrel = model:FindFirstChild("Barrel")
				local wood = barrel and barrel:FindFirstChild("BarrelWood")
				for _ = 1, 3 do
					mInvoke("Cannon", "State", model, false, {
						SFX = {}, Object = model, Base = base, BarrelWood = wood,
						Angles = { Base = 0, BarrelWood = 0 }, Directions = {},
					})
					local dl = os.clock() + 3
					while mMounted() and os.clock() < dl do task.wait(0.1) end
					if not mMounted() then break end
					local h = mHumanoid()
					if h then h.Sit = false end
				end
			elseif mMounted() then
				local h = mHumanoid()
				if h then h.Sit = false end
			end
			MS.cannonModel = nil
		end
		Mode.exitCannon = function() if mMounted() or MS.cannonModel then pcall(mDismount, MS.cannonModel) end end

		-- bắn pháo liên tục: lên pháo 1 lần rồi ngồi luôn, pháo nhả (hết Cooldown / Firing) là bắn tiếp, không hẹn giờ
		local mFailShots = 0
		local function mCannonStep(boss)
			if os.clock() < MS.cannonNext then return false end
			local model = MS.cannonModel
			local seated = model ~= nil and model.Parent ~= nil and mMounted()
			if not seated then
				model = mChooseCannon(boss)
				if not model then MS.cannonNext = os.clock() + 2 setCannonStatus("Cannon not found") return false end
			end
			if model:GetAttribute("Cooldown") ~= nil or model:GetAttribute("Firing") ~= nil then return false end -- pháo đang nhả
			if os.clock() - MS.lastShot < MC.MinShotGap then return false end
			MS.firing = true
			local ok = pcall(function()
				if not seated then
					local r, base = mRoot(), model:FindFirstChild("Base")
					if not (r and base) then error("no base") end
					if (r.Position - base.Position).Magnitude > 14 then
						r.CFrame = CFrame.new(base.Position + Vector3.new(0, 6, 0))
						r.AssemblyLinearVelocity = Vector3.zero
						task.wait(0.15)
					end
					MS.cannonModel = model
					mInvoke("Cannon", "Claim", model)
					mInvoke("Cannon", "State", model, true)
					local md = os.clock() + 3
					while not mMounted() and os.clock() < md do task.wait(0.05) end
					if not mMounted() then error("mount") end
				end
				mInvoke("Cannon", "Shoot", { Base = 0, BarrelWood = 40 })
				MS.lastShot = os.clock()
				local bossPos = mImpactPos(boss)
				if not bossPos then return end
				local projectile
				for _ = 1, 20 do
					for _, c in ipairs(workspace:GetChildren()) do
						if c.Name == "Cannon" and c:IsA("Model") and c:GetAttribute("Player") == player.Name then projectile = c break end
					end
					if projectile then break end
					task.wait(0.1)
				end
				if not projectile then mFailShots += 1 return end
				mFailShots = 0
				for _ = 1, MC.ImpactCount do
					pcall(function() postRemote:FireServer("S_Skills", "Impact", projectile, bossPos) end)
				end
			end)
			MS.firing = false
			if not ok then
				MS.cannonNext = os.clock() + 2
				mFailShots = 0
				mDismount(model)
			elseif mFailShots >= 2 then -- bắn 2 lần liền không ra đạn: xuống pháo, lần sau lên lại
				mFailShots = 0
				mDismount(model)
			end
			return ok
		end

		-- mỗi sự kiện Impact của server: báo thêm 1 lần vào tâm Colossal
		local mImpactConn
		if postRemote then
			mImpactConn = postRemote.OnClientEvent:Connect(function(a1, a2, obj)
				if a1 ~= "Skills" or a2 ~= "Impact" or not mOn() then return end
				local boss = mFindColossal()
				local ref = obj or workspace:FindFirstChild("Cannon")
				local pos = boss and mImpactPos(boss)
				if not (ref and pos) then return end
				pcall(function() postRemote:FireServer("S_Skills", "Impact", ref, pos) end)
			end)
		end

		local function mDoRefill()
			local st = mPickStation()
			if not st then task.wait(1.5) return end
			MS.refilling = true
			pcall(function()
				if mMounted() then mDismount(MS.cannonModel) end
				local r = mRoot()
				if not r then return end
				local back = r.CFrame
				local spos = mPosOf(st)
				local base = st:IsA("BasePart") and st or st:FindFirstChildWhichIsA("BasePart", true)
				local front = base and base.CFrame.LookVector or Vector3.new(0, 0, 1)
				front = Vector3.new(front.X, 0, front.Z)
				front = front.Magnitude > 0.01 and front.Unit or Vector3.new(0, 0, 1)
				local stand = spos + front * 2 + Vector3.new(0, 2, 0)
				r.AssemblyLinearVelocity = Vector3.zero
				r.Anchored = true
				r.CFrame = CFrame.lookAt(stand, Vector3.new(spos.X, stand.Y, spos.Z))
				task.wait(0.03)
				r.Anchored = false
				task.wait(1) -- thả xuống rồi mới bấm R
				for _ = 1, 3 do
					mTapKey(Enum.KeyCode.R)
					task.wait(0.3)
					local hs = mBodyHasSpear()
					if hs == nil then hs = (mSpears() or 0) > 0 end
					if hs then break end -- có spear trên tay là đi luôn, không đợi đầy
					task.wait(0.3)
				end
				r = mRoot()
				if r then
					r.AssemblyLinearVelocity = Vector3.zero
					r.CFrame = back
				end
			end)
			local r2 = mRoot()
			if r2 then r2.Anchored = false end
			MS.refilling = false
		end

		-------------------------------------------------------------- skill 2 / 3 (chỉ phase 1)
		local function mSkillCd(i)
			local cur = player:FindFirstChild("PlayerGui")
			for _, n in ipairs({ "Interface", "HUD", "Main", "Top", "7", "Hotbar", "Skill_" .. i, "Cooldown", "Label" }) do
				cur = cur and cur:FindFirstChild(n)
			end
			if not (cur and cur:IsA("TextLabel")) then return nil end
			local o = cur
			while o and o ~= player.PlayerGui do
				if o:IsA("GuiObject") and not o.Visible then return 0 end
				o = o.Parent
			end
			local t = tostring(cur.Text or ""):gsub("<[^>]*>", "")
			local m, sec = t:match("(%d+):(%d+)")
			if m then return tonumber(m) * 60 + tonumber(sec) end
			local n = t:match("%d+%.?%d*")
			return n and tonumber(n) or 0
		end
		local function mUsingSkill()
			local c = player.Character
			return (c and c:GetAttribute("UsingSkill") == true) or player:GetAttribute("UsingSkill") == true
		end
		local mSkillNext = { [2] = 0, [3] = 0 }
		local function mUseSkill(i)
			local used = false
			for _ = 1, 20 do -- spam phím tới khi dùng được (UsingSkill = true / HUD báo hồi)
				local boss = mFindColossal()
				if not mOn() or MS.firing or MS.refilling or not boss or mIsPhase2(boss) then break end
				mTapKey(MKEYS[i], 0.06)
				task.wait(0.08)
				local c2 = mSkillCd(i)
				if mUsingSkill() or (c2 and c2 > 0.05) then used = true break end
			end
			if used then
				mSkillNext[i] = os.clock() + MC.SkillCd -- true -> cooldown 60s
				local t0, started = os.clock(), false
				while os.clock() - t0 < 6 and mOn() do -- đợi skill chạy xong
					if mUsingSkill() then started = true
					elseif started then break
					else
						local cd = mSkillCd(i)
						if cd and cd > 0.05 then started = true end
						if os.clock() - t0 > 1.5 then break end
					end
					task.wait(0.05)
				end
			else
				mSkillNext[i] = os.clock() + 1 -- chưa dùng được: 1s sau spam tiếp
			end
		end
		local function mSkillRound()
			for _, i in ipairs({ 2, 3 }) do
				local boss = mFindColossal()
				if mOn() and boss and not mIsPhase2(boss) and os.clock() >= mSkillNext[i] then
					local cd = mSkillCd(i)
					if cd and cd > 0.05 then
						mSkillNext[i] = os.clock() + cd -- đang hồi sẵn: bỏ qua lượt này
					else
						MS.skillBusy = true
						pcall(mUseSkill, i) -- true -> cooldown 60s
						MS.skillBusy = false
					end
				end
			end
		end

		-------------------------------------------------------------- vòng chính: nhận phase, bắn pháo liên tục, nghỉ (skill + nạp) khi hết spear / qua 60s
		local function mRestRoutine()
			setCannonStatus("Rest: skill 2/3 + refill")
			if mMounted() or MS.cannonModel then mDismount(MS.cannonModel) end
			mSkillRound()
			mDoRefill()
			MS.shootStart = os.clock()
		end
		local function mReset()
			MS.p2, MS.perch, MS.shootStart, MS.opened = false, nil, nil, false
		end

		task.spawn(function()
			local zeroSince
			while mAlive and not Mode.dead do
				task.wait(0.1)
				pcall(function()
					if not mOn() or game.PlaceId == LOBBY_PLACE then
						Mode.miniOwns = false
						zeroSince = nil
						mReset()
						setCannonStatus(mOn() and "Waiting" or "Off")
						return
					end
					local boss = mFindColossal()
					if not boss then
						Mode.miniOwns = false
						zeroSince = nil
						mReset()
						setCannonStatus("Waiting for Colossal")
						return
					end
					Mode.miniOwns = true -- có Colossal + toggle bật: Mini lo hết, logic farm cũ của Lite nghỉ
					Mode.DefendErenActive = false
					local r = mRoot()
					if not r then return end
					local p2 = mIsPhase2(boss)
					MS.p2 = p2
					local ep = mErenPos()
					local bn = mNapeOf(boss)
					local bp = (bn and bn.Position) or (boss.PrimaryPart and boss.PrimaryPart.Position)
					if p2 and bp then
						-- phase 2: tele ra SAU LƯNG Colossal (xa BossPerchBack stud, cao hơn đầu BossPerchHeight stud); spear không giới hạn tầm nên vẫn thủ Eren được
						MS.perch = bp + mBackDir(boss) * MC.BossPerchBack + Vector3.new(0, MC.BossPerchHeight, 0)
					else
						local anchor = ep or bp
						MS.perch = anchor and (anchor + Vector3.new(0, MC.PerchHeight, 0)) or nil
					end

					-- hết spear liên tục >= 0.4s (perk hồi spear làm số nháy qua 0) thì tính là hết
					local a = mSpears()
					local has = mBodyHasSpear()
					if has == nil then has = not (a and a <= 0) end -- chỉ khi không đọc được rig mới dùng số của nhân vật
					if not has then zeroSince = zeroSince or os.clock() else zeroSince = nil end
					local outOfSpears = zeroSince ~= nil and os.clock() - zeroSince >= 0.4

					if p2 then
						setCannonStatus(string.format("Phase 2: kill boss + def Eren | spears %s", (has and "on hands" or "none")))
						if mMounted() then mDismount(MS.cannonModel) end
						if outOfSpears then
							zeroSince = nil
							setCannonStatus("Refilling spears")
							mDoRefill()
						end
						return
					end

					if not MS.opened then
						MS.opened = true
						setCannonStatus("Opening: skill 2 + 3")
						mSkillRound()
						MS.shootStart = os.clock()
						return
					end
					MS.shootStart = MS.shootStart or os.clock()
					if outOfSpears or os.clock() - MS.shootStart >= MC.RestEvery then
						zeroSince = nil
						mRestRoutine()
						return
					end
					setCannonStatus(string.format("Phase 1: cannon + def Eren | spears %s | rest in %ds", (has and "on hands" or "none"), math.max(0, math.floor(MC.RestEvery - (os.clock() - MS.shootStart)))))
					mCannonStep(boss)
				end)
			end
			Mode.miniOwns = false
		end)

		-- phase 2: đứng yên trên cao sau lưng Colossal (spear nổ không giới hạn tầm)
		local mHbConn = RunService.Heartbeat:Connect(function()
			if not mOn() or not MS.p2 or MS.refilling or MS.firing or not MS.perch then return end
			local r = mRoot()
			if not r then return end
			r.AssemblyLinearVelocity = Vector3.zero
			if (r.Position - MS.perch).Magnitude > 3 then r.CFrame = CFrame.new(MS.perch) end
		end)

		-- tắt toggle: xuống pháo, trả lại quyền cho logic Lite
		pcall(function()
			Toggles.AutoCannonDefEren:OnChanged(function()
				if not Toggles.AutoCannonDefEren.Value then
					Mode.miniOwns = false
					mReset()
					setCannonStatus("Off")
					if mMounted() or MS.cannonModel then task.spawn(mDismount, MS.cannonModel) end
				end
			end)
		end)

		Library:OnUnload(function()
			mAlive = false
			Mode.miniOwns = false
			pcall(function() mHbConn:Disconnect() end)
			if mImpactConn then pcall(function() mImpactConn:Disconnect() end) end
			if mMounted() or MS.cannonModel then pcall(mDismount, MS.cannonModel) end
		end)

		-- tương thích với phần còn lại của Lite (các hàm cũ gọi tới)
		Mode.dropImpactListener = function() end
		Mode.setHover = function() end
		Mode.cannonOwnsThunder = function() return false end
		Mode.cannonThunderPhase = function() return false end
		Mode.cannonResting = function() return false end
		Mode.colossalNapePos = function(boss)
			boss = boss or mFindColossal()
			if not boss then return nil end
			local n = mNapeOf(boss)
			return n and n.Position or (boss.PrimaryPart and boss.PrimaryPart.Position) or nil
		end
		Mode.colossalImpactPos = function(boss) return mImpactPos(boss or mFindColossal()) end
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
		Mode.idleY = (maxY > -math.huge) and math.max(maxY + Mode.farmHeight(), pos.Y) or (pos.Y + Mode.farmHeight())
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

RunService.Heartbeat:Connect(function(dt)
	if Mode.dead then Mode.holdM1(false) return end
	if Mode.skillTravel and os.clock() - (Mode.skillTravelAt or 0) < 3 then return end -- đang đi dùng buff diện rộng
	if not hrp or not hrp.Parent then refreshChar() end
	if Mode.thunderOn() then -- Thunder có vòng bay riêng: không dời nape, không bay kiểu Blade
		Mode.holdM1(false)
		setSpace(false)
		currentTarget, engagedSince = nil, nil
		return
	end
	updateNapes()

	local rewardsOpen = rewardsUI and rewardsUI.Visible
	if rewardsOpen then gatherPoint, gatherXZ = nil, nil end

	-- đang thay kiếm / nạp gas: giữ nhân vật đứng yên, không cho rơi
	if reloadPin and hrp and hrp.Parent then
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.CFrame = reloadPin
	end

	-- Blade + Auto Colossal: AUTO FARM TẮT khi bắn pháo và khi thủ Eren. Sau khi thoát pháo (hoặc khi thủ Eren):
	-- bay lên Config.CannonHoverHeight stud với tốc độ = slider "Fly speed", rồi dao động LÊN XUỐNG tốc độ Config.CannonOscSpeed + auto click chém
	local hov = Mode.cannonHover
	if hov and os.clock() < (hov.untilAt or 0) + 0.5 and AutoFarm and hrp and not rewardsOpen and not reloading
		and not Recovery.Blocked and not Mode.farmHalted() and not Mode.paused then
		local center = hov.base + Vector3.new(0, Config.CannonHoverHeight, 0)
		local flySpeed = math.max(1, tonumber(Config.Speed) or 300)
		local step = math.min(dt, 0.1)
		pcall(function()
			local rot = hrp.CFrame - hrp.CFrame.Position
			local pos = hrp.Position
			local nextPos
			if not hov.arrived then
				local to = center - pos
				local move = flySpeed * step
				if to.Magnitude <= math.max(move, 2) then
					hov.arrived, hov.oy, hov.dir = true, 0, 1
					nextPos = center
				else
					nextPos = pos + to.Unit * move
				end
			else
				local amp = math.max(0.5, tonumber(Config.CannonOscAmp) or 10)
				hov.oy = (hov.oy or 0) + (hov.dir or 1) * (tonumber(Config.CannonOscSpeed) or 500) * step
				if hov.oy >= amp then hov.oy, hov.dir = amp, -1 elseif hov.oy <= -amp then hov.oy, hov.dir = -amp, 1 end
				nextPos = Vector3.new(center.X, center.Y + hov.oy, center.Z)
			end
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.CFrame = CFrame.new(nextPos) * rot
		end)
		setSpace(false)
		if Toggles.HoldM1 and Toggles.HoldM1.Value then Mode.holdM1(true)
		elseif os.clock() - lastClick >= Config.ClickDelay then lastClick = os.clock() click() end
		currentTarget, engagedSince = nil, nil
		return
	end
	if not (AutoFarm and hrp and not rewardsOpen) or reloading or Mode.farmHalted() or Recovery.Blocked then -- nâng HQ / gear / nhặt crate: vòng farm nhường chỗ, KHÔNG click
		-- đang thay kiếm / nạp gas (reloading): ngừng click hoàn toàn; xong thì click lại
		local wantA = AutoFarm and not reloading and not rewardsOpen and not Mode.noClick and not Mode.paused and not Mode.farmHalted()
		if Toggles.HoldM1 and Toggles.HoldM1.Value then
			Mode.holdM1(wantA)
		elseif wantA and os.clock() - lastClick >= Config.ClickDelay then
			lastClick = os.clock()
			click()
		end
		Mode.idleY = nil -- đang nạp / nhặt hộp / màn thưởng / bị tóm...: tính lại độ cao chờ sau khi xong
		setSpace(false)
		currentTarget = nil
		engagedSince = nil
		return
	end

	local pos = hrp.Position

	-- tạm dừng do an toàn server: thả chuột, bay lên cao chờ
	if Mode.paused then
		Mode.holdM1(false)
		setSpace(false)
		idleFlyUp(pos)
		return
	end

	---------------------------------------------------------- Blade target farm
	-- Giữ cách bay vòng quanh titan như DxZ gốc (kiểu "Mới" đã bỏ: multi hit không hoạt động
	-- đúng khi chỉ còn 1 nape thật, ví dụ lúc đánh boss).
	local armoredRaid = Mode.isArmoredRaid and Mode.isArmoredRaid() or false
	local bossOnlyAfterSkip = armoredRaid and Mode.armoredRaidSkipDone
	local shipPriorityNow = Mode.hasShipObjective and Mode.hasShipObjective() or false
	local escortPriorityNow = not bossOnlyAfterSkip and (Mode.hasEscortObjective and Mode.hasEscortObjective() or false)
	local minionsOnlyNow = armoredRaid and Mode.armoredMinionsOnly()
	local bossPriorityNow = bossOnlyAfterSkip or (not minionsOnlyNow and not escortPriorityNow and not Mode.phase2Active and hasArmoredOrErenBoss())
	local targetNape = nearestNape()
	-- Thuyền còn thì tuyệt đối không khóa boss; thuyền mất thì bỏ titan thường và chuyển ngay sang boss.
	local lockedInfo = targetNape and data[targetNape]
	if targetNape and ((shipPriorityNow and not armoredRaid and lockedInfo and lockedInfo.boss)
		or (bossPriorityNow and lockedInfo and not isArmoredOrErenBoss(lockedInfo))) then
		targetNape = nearestNape()
	end
	local phase2Boss = Mode.colossalPhase2Boss()
	-- Phase 2 vẫn thủ Eren: titan nhỏ áp sát Eren thì xử chúng trước (nhánh hộ tống bên dưới), hết thì quay lại Colossal
	local defendingEren = Mode.DefendErenActive and Mode.findErenRoot and Mode.findErenRoot() ~= nil
	Mode.phase2Active = phase2Boss ~= nil and not defendingEren
	if phase2Boss and not defendingEren then
		local bossRoot = RefillHelpers.titanRoot(phase2Boss) or phase2Boss.PrimaryPart or phase2Boss:FindFirstChildWhichIsA("BasePart", true)
		if bossRoot then
			local center, direction = Mode.phase2Orbit(phase2Boss, pos, dt)
			currentTarget = nil
			Mode.idleY = nil
			setSpace(true)
			orbitFarm(center, Config.OrbitRadius, Config.OrbitSpeed, dt)
			local inRange = (center - pos).Magnitude <= Config.ClickRange
			if Toggles.HoldM1 and Toggles.HoldM1.Value then Mode.holdM1(true)
			elseif os.clock() - lastClick >= Config.ClickDelay then lastClick = os.clock() click() end
			return
		end
	end
	Mode.phase2Active = false
	if not targetNape then
		Mode.farmOrbit = nil
		-- Thuyền vẫn còn nhưng chưa có titan con: tiếp tục bám quỹ đạo trên thuyền,
		-- không tự ý chuyển sang boss. Độ cao luôn lấy đầu titan cao nhất + Height.
		local escortRoot = escortPriorityNow and Mode.findEscortRoot and Mode.findEscortRoot() or nil
		if escortRoot and escortRoot.Parent then
			local maxY = -math.huge
			for _, nape in ipairs(napeList) do
				local info = data[nape]
				local base = info and anchorPos(info)
				if base and base.Y > maxY then maxY = base.Y end
			end
			local centerY = Mode.cannonDefendY or ((maxY > -math.huge and maxY or escortRoot.Position.Y) + math.max(20, Config.Height))
			local center = Vector3.new(escortRoot.Position.X, centerY, escortRoot.Position.Z)
			currentTarget = nil
			gatherXZ = Vector3.new(escortRoot.Position.X, 0, escortRoot.Position.Z)
			gatherPoint = center
			Mode.idleY = nil
			setSpace(true)
			orbitFarm(center, Config.OrbitRadius, Config.OrbitSpeed, dt)
			Mode.holdM1(false)
			return
		end
		currentTarget = nil
		Mode.holdM1(false)
		setSpace(false)
		idleFlyUp(pos)
		return
	end
	currentTarget = targetNape
	Mode.idleY = nil
	setSpace(true)
	local targetInfo = data[targetNape]
	local targetBase = (targetInfo and anchorPos(targetInfo)) or targetNape.Position
	local height = math.max(20, Config.Height)
	local shipActive = Mode.hasShipObjective and Mode.hasShipObjective() or false
	local escortActive = not bossOnlyAfterSkip and (Mode.hasEscortObjective and Mode.hasEscortObjective() or false)
	local bossPriority = bossOnlyAfterSkip or (armoredRaid and shipActive and targetInfo and targetInfo.boss)
		or (not escortActive and not Mode.phase2Active and hasArmoredOrErenBoss())
	local escortRoot = escortActive and Mode.findEscortRoot and Mode.findEscortRoot() or nil

	-- Raid hộ tống: cả hai kiểu chém đều bay vòng quanh thuyền (ưu tiên) hoặc Eren,
	-- cao hơn đầu titan cao nhất; chỉ chém titan con cho tới khi cả hai mục tiêu biến mất.
	local armoredShipNow, armoredShipPos = Mode.armoredShipMode()
	if escortActive and escortRoot and escortRoot.Parent and not armoredShipNow and not (armoredRaid and targetInfo and targetInfo.boss) then
		local maxY = -math.huge
		for _, nape in ipairs(napeList) do
			local info = data[nape]
			local base = info and anchorPos(info)
			if base and base.Y > maxY then maxY = base.Y end
		end
		local shipY = Mode.cannonDefendY or ((maxY > -math.huge and maxY or escortRoot.Position.Y) + height)
		local center = Vector3.new(escortRoot.Position.X, shipY, escortRoot.Position.Z)
		currentTarget = targetNape
		gatherXZ = Vector3.new(escortRoot.Position.X, 0, escortRoot.Position.Z)
		gatherPoint = center
		Mode.idleY = nil
		setSpace(true)
		orbitFarm(center, Config.OrbitRadius, Config.OrbitSpeed, dt)
		if Toggles.HoldM1 and Toggles.HoldM1.Value then Mode.holdM1(true)
		elseif os.clock() - lastClick >= Config.ClickDelay then lastClick = os.clock() click() end
		return
	end

	-- Giữ nguyên X/Z tại nơi bật farm, teleport lên điểm gom phía trên titan.
	-- Khi có Eren/tàu, chuyển điểm neo sang vị trí hộ tống để quỹ đạo bám theo và bảo vệ trước.
	-- Chỉ còn On-site: giữ X/Z chỗ đang đứng, tele lên cao hơn đầu titan rồi chém (đã bỏ Tele / Hover)
	Config.RemoteRange = Mode.opt("RemoteRangeSlider", 300)
	if armoredShipNow and armoredShipPos then
		-- Armored + thuyền: luôn bay trên đầu armored, lệch xa thuyền / refills (dụ armored ra xa); chém titan con hay armored tuỳ chế độ
		local away = Mode.bossAway(armoredShipPos)
		gatherXZ = Vector3.new(armoredShipPos.X + away.X, 0, armoredShipPos.Z + away.Z)
	elseif targetInfo and targetInfo.boss and (bossPriority or not escortRoot) then
		-- Boss: bay vòng trên đầu boss, lệch ra xa HQ / trạm refill để boss không kéo về phía đó.
		local away = Mode.bossAway(targetBase)
		gatherXZ = Vector3.new(targetBase.X + away.X, 0, targetBase.Z + away.Z)
	elseif escortRoot and escortRoot.Parent then
		local ep = escortRoot.Position
		gatherXZ = Vector3.new(ep.X, 0, ep.Z)
	else
		if not Mode.oldAnchorXZ then Mode.oldAnchorXZ = Vector3.new(pos.X, 0, pos.Z) end
		-- Wave có boss: bay trên đầu boss, lệch sang phía xa HQ / refills để boss đi theo mình ra xa; chém hết titan con trước
		local waveBossPos = Mode.waveBossInfo()
		if waveBossPos then
			local away = Mode.bossAway(waveBossPos)
			gatherXZ = Vector3.new(waveBossPos.X + away.X, 0, waveBossPos.Z + away.Z)
		else
			-- Farm style: On-site = giữ X/Z chỗ bật farm | Tele = đổi chỗ khi titan ra xa tầm remote | Hover = bám theo titan đang đánh
			local style = Options.FarmStyle and Options.FarmStyle.Value or "On-site"
			local tXZ = Vector3.new(targetBase.X, 0, targetBase.Z)
			if style == "Hover" then
				Mode.oldAnchorXZ = tXZ
			elseif style == "Tele" and (tXZ - Mode.oldAnchorXZ).Magnitude > math.max(40, Config.RemoteRange * 0.6) then
				Mode.oldAnchorXZ = tXZ -- orbitFarm thấy tâm đổi xa > 30 stud thì tele luôn
			end
			gatherXZ = Mode.oldAnchorXZ
		end
	end
	gatherPoint = computeGatherPoint()
	if not gatherPoint then
		Mode.holdM1(false)
		setSpace(false)
		idleFlyUp(pos)
		return
	end
	local center = gatherPoint
	orbitFarm(center, Config.OrbitRadius, Config.OrbitSpeed, dt)
	local inRange = (center - pos).Magnitude <= Config.ClickRange
	local holdFire = Mode.holdLastTitan()
	if Toggles.HoldM1 and Toggles.HoldM1.Value then Mode.holdM1(inRange and not holdFire)
	elseif inRange and not holdFire and os.clock() - lastClick >= Config.ClickDelay then
		lastClick = os.clock()
		click()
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

------------------------------------------------------------------ đánh bằng remote (Multi Hit: 9 nape / 1 lần chém)
do
local function registerHit(nape)
	if not (postRemote and nape and nape.Parent) then return end
	postRemote:FireServer("Hitboxes", "Register", nape, 200 + math.random() * 40, 0.25 + math.random() * 0.4)
end

local function strikeBlades(napes)
	if Mode.clickOff or Mode.taskBusy or reloading or Mode.refillingNow then return end -- nâng HQ / gear / reload / refill: không chém
	postRemote:FireServer("Attacks", "Slash", true)
	task.wait(0.03)
	for _, n in ipairs(napes) do registerHit(n) end
	task.wait(0.12)
	postRemote:FireServer("Attacks", "Slash", false)
end

-- danh sách nape trong tầm 3D, gần nhất trước
local function napesInRange()
	if not hrp then return {} end
	local p = hrp.Position
	local list = {}
	local r2 = Config.RemoteRange * Config.RemoteRange
	local armoredRaid = Mode.isArmoredRaid and Mode.isArmoredRaid() or false
	local bossOnlyAfterSkip = armoredRaid and Mode.armoredRaidSkipDone
	local shipPriority = Mode.hasShipObjective and Mode.hasShipObjective() or false
	local escortPriority = not bossOnlyAfterSkip and (Mode.hasEscortObjective and Mode.hasEscortObjective() or false)
	local minionsOnly = armoredRaid and Mode.armoredMinionsOnly()
	local priorityBossPhase = bossOnlyAfterSkip or (not minionsOnly and not escortPriority and not Mode.phase2Active and hasArmoredOrErenBoss())
	local holdBoss = Mode.holdWaveBoss() -- Wave có boss + còn titan con: không gửi đòn vào boss
	for _, nape in ipairs(napeList) do
		local info = data[nape]
		local phaseBossOnly = Mode.phase2Active and info and info.boss
		local escortAllowed
		if escortPriority then
			local asMode = armoredRaid and shipPriority and Mode.armoredShipMode()
			if asMode == "boss" then escortAllowed = info and isArmoredOrErenBoss(info)
			elseif asMode == "minions" then escortAllowed = info and not info.boss
			else escortAllowed = info and (not info.boss or (armoredRaid and shipPriority and isArmoredOrErenBoss(info))) end
		elseif priorityBossPhase then
			escortAllowed = isArmoredOrErenBoss(info)
		else
			escortAllowed = true
		end
		if (holdBoss or (minionsOnly and not Mode.phase2Active)) and info and info.boss then escortAllowed = false end
		if usable(nape, true) and (not Mode.phase2Active or phaseBossOnly) and escortAllowed then
			local d2 = (nape.Position - p).Magnitude ^ 2
			if d2 <= r2 then list[#list + 1] = { nape = nape, d = d2 } end
		end
	end
	table.sort(list, function(a, b)
		if armoredRaid and shipPriority and not bossOnlyAfterSkip then
			local ai, bi = data[a.nape], data[b.nape]
			if ai and bi and ai.boss ~= bi.boss then return not ai.boss end
		end
		return a.d < b.d
	end)
	local out = {}
	for i, e in ipairs(list) do out[i] = e.nape end
	return out
end

-- n lần Register / 1 lần chém, chia đều cho các nape trong tầm (ít nape thì lặp lại nape gần nhất)
local function spread(list, n)
	local out = {}
	for i = 1, n do out[i] = list[(i - 1) % #list + 1] end
	return out
end

task.spawn(function()
	while true do
		local gap = 0.2
		if not Mode.dead and Mode.remote and AutoFarm and postRemote and hrp and hrp.Parent
			and not reloading and not Mode.farmHalted() and not Recovery.Blocked and not Mode.paused and not (rewardsUI and rewardsUI.Visible)
			and not (Mode.skillUsing and os.clock() - (Mode.skillUsingAt or 0) < 20) then
			pcall(function()
				if not Mode.thunderOn() and not Mode.limbBusy then -- chế độ Thunder có vòng lặp riêng
					local dur = getDurability()
					if not (dur and dur < 0) then -- kiếm hỏng thì chờ auto reload
						local near = napesInRange()
						if #near > 0 and Mode.holdLastTitan() then near = {} end
						if #near > 0 then
							local hitList = spread(near, MultiHitCount)
							strikeBlades(hitList)
							gap = Config.RemoteSlashGap
						end
					end
				end
			end)
		end
		task.wait(gap)
	end
end)

-- ===== Boss raid: chém Eyes (bỏ tay) để làm choáng =====
Mode.limb = { lastAt = 0, burstAt = 0, bursts = 0, strikes = 0, busy = false }
Mode.bl = { s = {}, eta = nil, dur = nil }

-- chỉ lấy part Eyes còn sống của boss (Shifter) trong tầm; chỉ Raid
function Mode.bossLimbs(maxDist)
	local out = {}
	local titans = workspace:FindFirstChild("Titans")
	if not (titans and hrp) then return out end
	local t = getMatchType and getMatchType()
	if t ~= nil and t ~= "Raids" then return out end
	for _, m in ipairs(titans:GetChildren()) do
		if m:IsA("Model") and m:GetAttribute("Shifter") ~= nil
			and not (m:GetAttribute("Killed") or m:GetAttribute("Dead")) and not Mode.isHardened(m) then
			local hum = m:FindFirstChildOfClass("Humanoid")
			local hb = m:FindFirstChild("Hitboxes")
			local hit = hb and hb:FindFirstChild("Hit")
			if hit and (not hum or hum.Health > 0) then
				for _, nm in ipairs({ "Eyes" }) do
					local p = hit:FindFirstChild(nm)
					if p and p:IsA("BasePart") and p.Parent and (not maxDist or (p.Position - hrp.Position).Magnitude <= maxDist) then
						out[#out + 1] = p
					end
				end
			end
		end
	end
	return out
end

-- điểm nhắm cho spear cuối (Eyes hoặc chân gần nhất); nil nếu không phải raid / không thấy
function Mode.limbAim(model)
	local t = getMatchType and getMatchType()
	if t ~= nil and t ~= "Raids" then return nil end
	local hb = model and model:FindFirstChild("Hitboxes")
	local hit = hb and hb:FindFirstChild("Hit")
	if not hit then return nil end
	local order = { "Eyes" }
	for _, nm in ipairs(order) do
		local p = hit:FindFirstChild(nm)
		if p and p:IsA("BasePart") and p.Parent then return p.Position end
	end
	return nil
end

-- ước lượng độ bền kiếm còn bao lâu: lấy tốc độ tụt trong 4s gần nhất
task.spawn(function()
	while not Mode.dead do
		task.wait(0.1)
		pcall(function()
			local B = Mode.bl
			local dur = getDurability()
			if not dur or dur < 0 then B.s, B.eta, B.dur = {}, nil, dur return end
			local now = os.clock()
			local s = B.s
			local last = s[#s]
			if last and dur > last.d + 0.05 then s = {}; B.s = s end -- vừa thay kiếm: bắt đầu lại
			s[#s + 1] = { t = now, d = dur }
			while #s > 1 and now - s[1].t > 4 do table.remove(s, 1) end
			B.dur = dur
			if #s >= 8 then
				local rate = (s[1].d - dur) / math.max(now - s[1].t, 0.01)
				B.eta = (rate > 0.01) and (dur / rate) or nil
			else
				B.eta = nil
			end
		end)
	end
end)

-- sắp phải đi thay kiếm / nạp gas?
function Mode.bladeLow()
	local B = Mode.bl
	if B.eta and B.eta <= Mode.opt("LowBladeSecs", 2.5) then return true end
	local g = getGas()
	if g and g <= 8 then return true end
	return false
end

task.spawn(function()
	while not Mode.dead do
		task.wait(0.2)
		pcall(function()
			if not Mode.tog("BossLimb", true) then return end
			if not (Mode.remote and AutoFarm and postRemote and hrp and hrp.Parent) then return end
			if reloading or Mode.farmHalted() or Recovery.Blocked or Mode.paused or Mode.thunderOn() or (rewardsUI and rewardsUI.Visible) then return end
			local dur = getDurability()
			if dur and dur < 0 then return end
			local L, now = Mode.limb, os.clock()
			local burst = false -- đã bỏ: sắp hết kiếm thì dồn hit vào Eyes
			local due = now - L.lastAt >= Mode.opt("BossLimbGap", 4)
			if not (burst or due) then return end
			local parts = Mode.bossLimbs(Config.RemoteRange)
			if #parts == 0 then return end
			L.busy, Mode.limbBusy = true, true
			pcall(function()
				if burst then
					-- sắp hết kiếm: 2 đợt, mỗi đợt đủ số nape dồn hết vào Eyes
					L.burstAt = now
					for i = 1, 2 do
						strikeBlades(spread(parts, MultiHitCount))
						if i == 1 then task.wait(0.35) end
					end
					L.bursts += 1
				else
					strikeBlades(spread(parts, Mode.opt("BossLimbHits", 6)))
					L.strikes += 1
				end
			end)
			L.busy, Mode.limbBusy = false, false
			L.lastAt = os.clock()
		end)
	end
end)

end -- do (attack)

------------------------------------------------------------------ an toàn server: dừng khi có người khác
do
	local S = {
		othersN = 0, othersOn = false, othersSince = nil, clearSince = nil, lobbyAt = 0,
		friend = {}, lastKey = nil,
	}
	Mode.safe = S

	local function countOthers()
		local n = 0
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= player then
				local skip = false
				if Mode.tog("IgnoreFriends", true) then
					local f = S.friend[p.UserId]
					if f == nil then
						S.friend[p.UserId] = false
						task.spawn(function()
							local ok, r = pcall(function() return player:IsFriendsWith(p.UserId) end)
							S.friend[p.UserId] = (ok and r == true)
						end)
					end
					skip = S.friend[p.UserId] == true
				end
				if not skip then n += 1 end
			end
		end
		return n
	end

	local function say(t, d) pcall(function() Library:Notify({ Title = t, Description = d, Time = 4 }) end) end

		task.spawn(function()
		task.wait(6) -- chờ config tự load xong rồi mới đọc công tắc
		while not Mode.dead do
			task.wait(0.3)
			pcall(function()
				local now = os.clock()
				local ingame = game.PlaceId ~= LOBBY_PLACE
				-- 2) người khác trong server
				local n = (ingame and Mode.tog("PauseOthers", false)) and countOthers() or 0
				S.othersN = n
				if n > 0 then
					S.clearSince = nil
					S.othersSince = S.othersSince or now
					if not S.othersOn and now - S.othersSince >= 3 then
						S.othersOn = true
						if Mode.opt("OthersAction", "Tạm dừng") == "Về lobby" and Mode.returnLobby and now - S.lobbyAt > 30 then
							S.lobbyAt = now
							task.spawn(Mode.returnLobby)
						end
					end
				else
					S.othersSince = nil
					if S.othersOn then
						S.clearSince = S.clearSince or now
						if now - S.clearSince >= 5 then S.othersOn, S.clearSince = false, nil end
					end
				end

				local why, key
				if S.othersOn then
					key, why = "others", ("có %d người khác trong server"):format(S.othersN)
				end
				Mode.paused, Mode.pauseWhy = (why ~= nil), why
				if key ~= S.lastKey then
					if key then say("Tạm dừng", why) elseif S.lastKey then say("Chạy lại", "Hết lý do tạm dừng") end
					S.lastKey = key
				end


			end)
		end
	end)
end

------------------------------------------------------------------ trạm gas (refill bằng R, không remote)
-- Dùng cơ chế DxZ gốc: Fly hoặc Tele tới trạm -> hạ xuống bấm R -> quay về vị trí cũ ở độ cao trên đầu titan.
local lastReload = 0
local stations, stationsAt = {}, 0
local REFILL_SPEED = 2000  -- tốc độ bay tới trạm (mặc định; chỉnh bằng slider)
local REFILL_CLEAR = 40    -- bay cao hơn đầu titan cao nhất bấy nhiêu stud

local function titanRoot(m)
	return m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
end

local function posOf(inst)
	if inst:IsA("Model") then return inst:GetPivot().Position end
	return inst.Position
end

-- Giữ API nội bộ cho Phase 2 / Thunder, nhưng toàn bộ chọn trạm và di chuyển dùng logic DxZ gốc.
RefillHelpers.titanRoot = titanRoot
RefillHelpers.posOf = posOf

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

-- bảng trên trạm: "REFILLS: n / m [BTN]" (Display.Main.Top.Title)
Mode.boardText = function(st)
	local t = st:FindFirstChild("Title", true)
	if t and (t:IsA("TextLabel") or t:IsA("TextButton")) then return (tostring(t.Text):gsub("<[^>]*>", "")) end
	return nil
end
Mode.boardHasBtn = function(st)
	local t = Mode.boardText(st)
	return t ~= nil and t:find("[BTN]", 1, true) ~= nil
end
Mode.boardLeft = function(st) -- số lượt còn lại (nil nếu không đọc được)
	local t = Mode.boardText(st)
	return t and tonumber(t:match("(%d+)%s*/%s*%d+"))
end
-- trạm có mái không: bắn tia thẳng lên trên, trúng gì (không phải nhân vật/titan) là có mái
Mode.hasRoof = function(st)
	local ok, hit = pcall(function()
		local ex = {}
		if player.Character then ex[#ex + 1] = player.Character end
		local tf = workspace:FindFirstChild("Titans")
		if tf then ex[#ex + 1] = tf end
		local ch = workspace:FindFirstChild("Characters")
		if ch then ex[#ex + 1] = ch end
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = ex
		return workspace:Raycast(posOf(st) + Vector3.new(0, 4, 0), Vector3.new(0, 600, 0), rp)
	end)
	return ok and hit ~= nil
end

-- ưu tiên: còn lượt (n > 0) -> KHÔNG mái -> CAO nhất; hòa thì gần mình nhất
local function pickStation()
	local list = findStations()
	if #list == 0 then return nil end
	local cands = {}
	for _, st in ipairs(list) do
		if st.Parent then
			local left = Mode.boardLeft(st)
			if left == nil or left > 0 then cands[#cands + 1] = st end
		end
	end
	if #cands == 0 then
		for _, st in ipairs(list) do if st.Parent then cands[#cands + 1] = st end end
	end
	local best, bRoof, bY, bDist
	for _, st in ipairs(cands) do
		local p = posOf(st)
		local roof = Mode.hasRoof(st)
		local dist = hrp and (p - hrp.Position).Magnitude or 0
		local better
		if not best then better = true
		elseif roof ~= bRoof then better = not roof
		elseif math.abs(p.Y - bY) > 3 then better = p.Y > bY
		else better = dist < bDist end
		if better then best, bRoof, bY, bDist = st, roof, p.Y, dist end
	end
	return best
end

RefillHelpers.pickStation = pickStation

-- thay kiếm bằng remote: GET Blades, Reload -> true là thành công; remote không được thì lùi về giữ R
function Mode.reloadBladeRemote()
	Mode.stopAttack()
	-- đang cầm Blade: KHÔNG BAO GIỜ dùng remote, chỉ giữ phím R
	if not (Mode.thunderOn and Mode.thunderOn()) then
		holdR(0.5)
		return false
	end
	if getRemote then
		local ok, res = pcall(function() return getRemote:InvokeServer("Blades", "Reload") end)
		if not Mode.reloadLogged then Mode.reloadLogged = true; print("[DxZ Reload] Blades Reload ->", ok, res) end
		if ok and res == true then return true end
	end
	holdR(0.5)
	return false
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

-- nạp xong chưa: đủ bộ kiếm (vd 3/3) và còn gas
local function refillDone()
	local gas = getGas()
	local sets, mx = getSets()
	return sets ~= nil and sets == (mx or 3) and gas ~= nil and gas > 0
end

-- độ cao đầu titan cao nhất đang thấy (chưa thấy titan nào thì nil)
local function titanTopY()
	local maxY = -math.huge
	for _, n in ipairs(napeList) do
		local i = data[n]
		if i and n.Parent then
			local b = anchorPos(i)
			if b and b.Y > maxY then maxY = b.Y end
			if i.head and i.head.Parent and i.head.Position.Y > maxY then maxY = i.head.Position.Y end
		end
	end
	return maxY > -math.huge and maxY or nil
end
Mode.titanTopY = titanTopY

-- bay bằng vận tốc tới target (noclip), tốc độ REFILL_SPEED
local function flyPoint(target, tol, timeout, spdCap)
	local t0 = os.clock()
	while os.clock() - t0 < timeout do
		Mode.noclipUntil = os.clock() + 1.5
		if not (hrp and hrp.Parent) then return false end
		local d = target - hrp.Position
		if d.Magnitude <= tol then return true end
		hrp.AssemblyLinearVelocity = d.Unit * math.min(spdCap or math.max(Config.RefillSpeed or REFILL_SPEED, 1), d.Magnitude * 6)
		task.wait()
	end
	return false
end

-- ===== REFILL (logic mới) =====
-- độ cao bay chung của chuyến refill: đầu titan cao nhất (hoặc trạm nếu cao hơn) + Config.Height
Mode.refillTop = function(station)
	local spos = posOf(station)
	local top = titanTopY() or -math.huge
	local folder = workspace:FindFirstChild("Titans")
	if folder then
		for _, m in ipairs(folder:GetChildren()) do
			local hum = m:IsA("Model") and m:FindFirstChildOfClass("Humanoid")
			if m:IsA("Model") and not (hum and hum.Health <= 0) then
				local hd = m:FindFirstChild(Config.HeadName)
				local r = titanRoot(m)
				local y = (hd and hd:IsA("BasePart") and hd.Position.Y) or (r and r.Position.Y)
				if y and y > top then top = y end
			end
		end
	end
	if top == -math.huge then top = (hrp and hrp.Position.Y) or spos.Y end
	return math.max(top, spos.Y) + Config.Height
end

-- ĐẾN khu refill (Blade + Thunder dùng chung)
--  Fly : bay tới ngay trên trạm (cao hơn đầu titan) -> bay xuống sát chỗ đứng
--  Tele: tele thẳng tới sát chỗ đứng
Mode.flyToStation = function(station, stand, tele)
	Mode.noclipOff = false
	if hrp and hrp.Parent then hrp.Anchored = false end
	if not (hrp and hrp.Parent and station and stand) then return end
	local spos = posOf(station)
	local cruiseY = Mode.refillTop(station)
	Mode.cruiseY = cruiseY
	if tele then
		Mode.noclipUntil = os.clock() + 2
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.CFrame = CFrame.new(stand + Vector3.new(0, 8, 0))
		return
	end
	local spd = math.max(Config.RefillSpeed or REFILL_SPEED, 1)
	local function go(target, tol)
		if not (hrp and hrp.Parent) then return end
		flyPoint(target, tol, math.clamp((target - hrp.Position).Magnitude / spd + 3, 3, 90))
	end
	go(Vector3.new(spos.X, cruiseY, spos.Z), 8) -- 1) bay tới trên trạm
	go(stand + Vector3.new(0, 6, 0), 3)         -- 2) bay xuống sát trạm
	if hrp and hrp.Parent then hrp.AssemblyLinearVelocity = Vector3.zero end
end

-- Fly : bay tới trạm -> bay xuống -> tele chỉnh lại chỗ -> thả nhân vật -> đợi 1s -> bấm R 1 lần -> đợi 0.25s
--       -> bay lên cao hơn đầu titan -> bay về chỗ cũ -> chém tiếp
-- Tele: tele tới trạm -> tele chỉnh lại chỗ -> thả nhân vật -> đợi 1s -> bấm R 1 lần -> đợi 0.25s
--       -> tele thẳng về chỗ cũ -> chém tiếp
-- (maxPressAttempts giữ lại cho đúng chữ ký hàm cũ nhưng không dùng nữa: luôn bấm R đúng 1 lần)
Mode.refillAtRaw = function(station, pressOnce, isDone, back, maxPressAttempts, forceTeleBack)
	if not (hrp and hrp.Parent and station) then return false end
	local tele = forceTeleBack or (Options.RefillMove and Options.RefillMove.Value == "Tele") or false
	local spd = math.max(Config.RefillSpeed or REFILL_SPEED, 1)
	local spos = posOf(station)
	local base = station:IsA("BasePart") and station or station:FindFirstChildWhichIsA("BasePart", true)
	local front = base and base.CFrame.LookVector or Vector3.new(0, 0, 1)
	front = Vector3.new(front.X, 0, front.Z)
	front = front.Magnitude > 0.01 and front.Unit or Vector3.new(0, 0, 1)
	local stand = spos + front * 2 + Vector3.new(0, 2, 0)
	local standCF = CFrame.lookAt(stand, Vector3.new(spos.X, stand.Y, spos.Z))

	-- 1) tới khu refill (vẫn click trong lúc bay / tele tới)
	Mode.flyToStation(station, stand, tele)
	if not (hrp and hrp.Parent) then return false end

	-- 2) tele chỉnh lại đúng chỗ đứng (giữ cứng 1 nhịp), rồi thả nhân vật xuống
	Mode.noClick = true -- tới nơi: ngừng click cho tới khi bấm R xong
	Mode.noclipUntil = os.clock() + 3
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.Anchored = true
	hrp.CFrame = standCF
	task.wait(0.03)
	if (hrp.Position - stand).Magnitude > 0.3 then hrp.CFrame = standCF end
	hrp.Anchored = false
	Mode.noclipOff = true -- gỡ noclip để chân đứng được
	hrp.AssemblyLinearVelocity = Vector3.zero

	-- 3) tới nơi (Fly lẫn Tele): thả xuống đợi 1s -> bấm R đúng 1 lần -> đợi 0.25s
	task.wait(1)
	if not (hrp and hrp.Parent) then Mode.noClick = false return false end
	pressOnce()
	task.wait(0.25)
	local ok = isDone() and true or false
	Mode.noClick = false -- bấm R xong: click lại ngay khi bay lên / về
	Mode.noclipOff = false
	Mode.noclipUntil = os.clock() + 3
	if not (hrp and hrp.Parent) then return ok end

	-- 4) bấm R xong quay lại ngay: Tele = tele thẳng về chỗ cũ | Fly = bay lên cao hơn đầu titan rồi bay về
	local upY = Mode.refillTop(station)
	Mode.cruiseY = upY
	if not tele then
		local here = hrp.Position
		flyPoint(Vector3.new(here.X, upY, here.Z), 6, math.clamp(math.abs(upY - here.Y) / spd + 3, 3, 30))
		if not (hrp and hrp.Parent) then return ok end
	end

	-- 5) về chỗ cũ: Fly = bay ngang rồi chỉnh lại | Tele = tele thẳng
	if back then
		if not tele then
			local d = Vector3.new(back.Position.X - hrp.Position.X, 0, back.Position.Z - hrp.Position.Z).Magnitude
			flyPoint(Vector3.new(back.Position.X, upY, back.Position.Z), 8, math.clamp(d / spd + 3, 3, 40))
			if not (hrp and hrp.Parent) then return ok end
		end
		Mode.noclipUntil = os.clock() + 1.5
		local topNow = titanTopY()
		local returnY = topNow and (topNow + Config.Height) or back.Position.Y
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.Anchored = true -- giữ nhân vật 1 nhịp khi về chỗ cũ
		hrp.CFrame = CFrame.new(back.Position.X, returnY, back.Position.Z) * (back - back.Position)
		task.wait(0.03)
		hrp.Anchored = false
		hrp.AssemblyLinearVelocity = Vector3.zero
	end
	return ok
end

-- bọc an toàn: lỗi giữa chừng cũng nhả cờ ngừng click + bật lại noclip (tránh kẹt)
Mode.refillAt = function(...)
	Mode.refillingNow = true
	Mode.stopAttack() -- nhả M1 Actor / chuột trong suốt chuyến refill
	local ok, res = pcall(Mode.refillAtRaw, ...)
	Mode.refillingNow = false
	Mode.noClick = false
	Mode.noclipOff = false
	Mode.noclipUntil = os.clock() + 1.5
	if hrp and hrp.Parent then hrp.Anchored = false end
	Mode.rehold()
	if not ok then warn("[DxZ] refill lỗi: " .. tostring(res)) return false end
	return res
end

-- refill KHÔNG remote: tele tới trạm + thả xuống, bấm R 2 lần trong 0.35s, kiểm tra, xong tele lên chỗ cũ
local function refillTrip()
	if not hrp then return false end
	local station = pickStation()
	if not station then return false end
	local spos = posOf(station)
	local back = hrp.CFrame
	reloadPin = nil
	local before = getSets()
	local function refilled()
		if refillDone() then return true end
		local sets = getSets()
		return before and sets and sets ~= before and (getGas() or 0) > 0
	end
	-- Fly: bay tới -> tele xuống -> bỏ giữ + thả -> R | Tele: tele tới -> bỏ giữ + thả -> R -> giữ lại -> tele về
	local ok = Mode.refillAt(station, function()
		-- bấm R đúng 1 lần (refillAtRaw tự đợi 0.15s trước và 0.25s sau)
		VIM:SendKeyEvent(true, Enum.KeyCode.R, false, game)
		task.wait(0.05)
		VIM:SendKeyEvent(false, Enum.KeyCode.R, false, game)
	end, refilled, back, 1, false) -- Fly/Tele theo ô Refill

	-- lắp kiếm mới vào tay nếu kiếm đang hỏng: remote Blades Reload
	local dur = getDurability()
	if dur and dur < 0 then
		Mode.reloadBladeRemote()
		task.wait(0.4)
		local d2 = getDurability()
		if d2 and d2 < 0 then Mode.reloadBladeRemote() task.wait(0.4) end
	end

	return ok
end

-- nút Refill
runRefillNow = function()
	if reloading or not hrp or not hrp.Parent then return end
	reloading = true
	Mode.stopAttack()
	setSpace(false)
	reloadPin = hrp.CFrame
	local ok, res = pcall(refillTrip)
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

	local sets, gas, dur = getSets(), getGas(), getDurability()
	local broken = dur ~= nil and dur < 0

	local needRefill = (gas ~= nil and gas <= 0) or (sets == 0 and broken)
	local needReload = broken and sets ~= nil and sets > 0
	local doRefill = AutoRefill and needRefill
	local doReload = AutoReload and needReload
	if not (doRefill or doReload) then return end

	reloading = true
	Mode.stopAttack()
	setSpace(false)
	reloadPin = hrp.CFrame -- đứng yên trong lúc thay kiếm (không rơi)
	if doRefill then
		pcall(refillTrip)
	else
		-- còn bộ kiếm dự trữ: thay kiếm ngay tại chỗ bằng remote Blades Reload
		Mode.reloadBladeRemote()
		if not waitDurabilityFull(1.5) then
			Mode.reloadBladeRemote()
			waitDurabilityFull(4)
		end
	end
	reloadPin = nil
	reloading = false
	lastReload = math.max(lastReload, os.clock())
end

-- ===== nhặt crate (Wave/Raid) lấy nguyên từ Dx21Hub_Prem_fix11 =====
do
Mode.TIERS = Mode.TIERS or { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical" }
local TIERS = Mode.TIERS
local crateIgnore = setmetatable({}, { __mode = "k" })

local function tierOf(inst)
	local blob = inst.Name:lower()
	for _, a in ipairs({ "Tier", "Rarity", "Rank", "Type" }) do
		local v = inst:GetAttribute(a)
		if v ~= nil then blob = blob .. " " .. tostring(v):lower() end
	end
	for i = #TIERS, 1, -1 do
		if blob:find(TIERS[i]:lower(), 1, true) then return i end
	end
	if blob:find("myth", 1, true) then return 6 end
	if blob:find("legend", 1, true) then return 5 end
	return nil
end

-- (part để bay tới, cách nhặt: prompt / click / touch)
local function crateAction(inst)
	local part = inst:IsA("BasePart") and inst or (inst:IsA("Model") and (inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)))
	if not part or not part.Parent then return nil end
	local pp = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
	if pp and pp.Enabled then return part, "prompt", pp end
	local cd = inst:FindFirstChildWhichIsA("ClickDetector", true)
	if cd then return part, "click", cd end
	local ti = inst:FindFirstChildWhichIsA("TouchTransmitter", true)
	if ti then return part, "touch", part end
	return nil
end

local function isCrateName(n)
	n = n:lower()
	return n:find("crate", 1, true) or n:find("supplybox", 1, true) or n:find("loot", 1, true)
		or n == "box" or n:find("box", 1, true)
end

local crateScanAt, crateRaw = 0, {}
local function findCrates()
	local out = {}
	if not hrp then return out end
	-- quét cả workspace tối đa 1 lần / giây, giữa các lần chỉ tính lại khoảng cách
	if os.clock() - crateScanAt >= 1 then
		crateScanAt = os.clock()
		crateRaw = {}
		local titans = workspace:FindFirstChild("Titans")
		local chr = player.Character
		for _, o in ipairs(workspace:GetDescendants()) do
			if (o:IsA("Model") or o:IsA("BasePart")) and isCrateName(o.Name) and not crateIgnore[o]
				and not (chr and o:IsDescendantOf(chr)) and not (titans and o:IsDescendantOf(titans)) then
				local part, how, handle = crateAction(o)
				if part then
					crateRaw[#crateRaw + 1] = { inst = o, part = part, how = how, handle = handle, tier = tierOf(o) }
				end
			end
		end
	end
	local minTier = table.find(TIERS, Options.CrateMinTier and Options.CrateMinTier.Value) or 1
	for _, c in ipairs(crateRaw) do
		if c.inst.Parent and c.part.Parent and not crateIgnore[c.inst] then
			local d = (c.part.Position - hrp.Position).Magnitude
			if not c.tier or c.tier >= minTier then -- thấy crate là nhặt, không giới hạn tầm
				out[#out + 1] = { inst = c.inst, part = c.part, how = c.how, handle = c.handle, d = d, tier = c.tier }
			end
		end
	end
	table.sort(out, function(a, b) return a.d < b.d end)
	return out
end

local function pickCrate(c)
	if c.how == "prompt" and fireproximityprompt then
		pcall(fireproximityprompt, c.handle)
		pcall(function() c.handle.HoldDuration = 0 end)
	elseif c.how == "click" and fireclickdetector then
		pcall(fireclickdetector, c.handle)
	elseif c.how == "touch" and firetouchinterest and hrp then
		pcall(function() firetouchinterest(hrp, c.part, 0); task.wait(); firetouchinterest(hrp, c.part, 1) end)
	end
	-- dự phòng: giữ phím E
	pcall(function()
		VIM:SendKeyEvent(true, Enum.KeyCode.E, false, game)
		task.wait(0.4)
		VIM:SendKeyEvent(false, Enum.KeyCode.E, false, game)
	end)
end

-- điểm giao: workspace.Waves.Zones.Skills.Hitbox (vùng "Skills" trong Wave)
local function findDropoff()
	local w = workspace:FindFirstChild("Waves")
	local z = w and w:FindFirstChild("Zones")
	local sk = z and z:FindFirstChild("Skills")
	local hb = sk and sk:FindFirstChild("Hitbox")
	if hb and hb:IsA("BasePart") then return hb.Position, hb end
	for _, o in ipairs(workspace:GetDescendants()) do
		if o:IsA("BasePart") and o.Name == "Hitbox" and o.Parent and o.Parent.Name == "Skills"
			and o:FindFirstAncestor("Zones") then
			return o.Position, o
		end
	end
	return nil
end

-- bay thẳng tới đích (bước CFrame theo từng frame: không rơi xuống rồi bay lên)
local function flyStraight(target, timeout, arrive)
	local t0 = os.clock()
	local speed = math.max((Options.CrateFlySpeed and Options.CrateFlySpeed.Value) or Config.Speed, 30) -- tốc độ riêng khi đi nhặt crate
	while os.clock() - t0 < timeout do
		Mode.noclipUntil = os.clock() + 1.5 -- bay nhặt crate: luôn noclip
		if not (hrp and hrp.Parent) then return false end
		local d = target - hrp.Position
		if d.Magnitude <= (arrive or 4) then return true end
		local dt = RunService.Heartbeat:Wait()
		local step = math.min(speed * dt, d.Magnitude)
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.CFrame = hrp.CFrame + d.Unit * step
	end
	return false
end

-- độ cao bay chung: đầu titan cao nhất + Config.Height (cùng độ cao với điểm gom nape của Multi Hit)
local function cruiseY()
	local base = hrp and hrp.Position.Y or 0
	local maxY = -math.huge
	for _, nape in ipairs(napeList) do
		local info = data[nape]
		if info and nape.Parent then
			local p = anchorPos(info)
			if p and p.Y > maxY then maxY = p.Y end
		end
	end
	if maxY == -math.huge then return base end -- chưa có titan: giữ độ cao hiện tại
	return math.max(maxY + Config.Height, base)
end

local function teleTo(pos)
	Mode.noclipUntil = os.clock() + 3 -- tele tới crate / zone: luôn noclip
	if hrp and hrp.Parent then
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.CFrame = CFrame.new(pos)
	end
end

-- còn bao nhiêu crate chưa nhặt (vòng vote dùng để biết đã nhặt xong chưa)
Mode.cratesLeft = function() return #findCrates() end

-- thời điểm bắt đầu hết titan (nil = còn titan); Mode.waveResting(s) = đã hết titan liên tục >= s giây
Mode.restAt = nil
task.spawn(function()
	while not Mode.dead do
		if TitanInfo.alive > 0 then Mode.restAt = nil else Mode.restAt = Mode.restAt or os.clock() end
		task.wait(0.2)
	end
end)
Mode.waveResting = function(secs) return Mode.restAt ~= nil and os.clock() - Mode.restAt >= (secs or 1.5) end

Mode.lootingNow = false
task.spawn(function()
	while true do
		task.wait(1.5)
		-- chỉ chạy trong Wave / Raid (lobby và Mission không quét workspace)
		local mt = getMatchType and getMatchType()
		local tgc = Toggles.AutoCrate
		local active = tgc and tgc.Value and AutoFarm and hrp and hrp.Parent
			and game.PlaceId ~= LOBBY_PLACE and (mt == "Waves" or mt == "Raids")
		if not active then
			if Mode.crateMode then Mode.crateMode = false; pcall(syncMode) end
			continue
		end
		-- thấy crate là nhặt luôn (không cần đợi hết titan)
		if reloading or Mode.lootingNow or Recovery.Blocked then continue end
		if Mode.hqBlockNpc and Mode.hqBlockNpc() then continue end -- đang nâng HQ: chưa tương tác NPC / zone
		pcall(function()
			local list = findCrates()
			local c = list[1]
			-- có crate: nape trả về đầu titan như farm cũ; hết crate: gom lại
			local want = c ~= nil
			if want ~= Mode.crateMode then
				Mode.crateMode = want
				pcall(syncMode)
			end
			if not c then return end

			Mode.lootingNow = true -- không set reloading nữa: vẫn chém titan bình thường trong lúc đi nhặt crate
			setSpace(false)
			task.wait(0.3)
			reloadPin = nil

			if Options.CrateMove and Options.CrateMove.Value == "Tele" and Mode.teleCrate and Mode.teleCrate() then
				crateIgnore[c.inst] = true
				reloadPin = nil
				Mode.lootingNow = false
				lastReload = os.clock()
				if #findCrates() == 0 then Mode.crateMode = false; pcall(syncMode) end
				return
			end
			local fly = not (Options.CrateMove and Options.CrateMove.Value == "Tele")
			local cpos = c.part.Position

			-- 1) tới crate, game tự vác lên người
			--    Fly: lên độ cao trên đầu titan -> bay ngang tới trên crate -> hạ xuống nhặt | Tele: dịch chuyển thẳng
			if fly then
				flyStraight(Vector3.new(hrp.Position.X, cruiseY(), hrp.Position.Z), 15, 3)
				flyStraight(Vector3.new(cpos.X, cruiseY(), cpos.Z), 40, 3)
				flyStraight(cpos + Vector3.new(0, 2, 0), 20, 3)
			else
				teleTo(cpos + Vector3.new(0, 2, 0))
			end
			if hrp and hrp.Parent then
				reloadPin = hrp.CFrame
				task.spawn(function() pcall(pickCrate, c) end)
				task.wait(0.75) -- đứng ở crate đúng 0.75s
			end
			crateIgnore[c.inst] = true
			reloadPin = nil
			if fly and hrp and hrp.Parent then -- bay lên lại độ cao chung
				flyStraight(Vector3.new(hrp.Position.X, cruiseY(), hrp.Position.Z), 15, 3)
			end

			-- 2) tới Waves.Zones.Skills.Hitbox: Fly = bay ngang ở độ cao chung -> hạ xuống zone -> lên lại | Tele: dịch chuyển thẳng
			local dest = findDropoff()
			if dest then
				if fly then
					flyStraight(Vector3.new(dest.X, cruiseY(), dest.Z), 40, 3)
					flyStraight(dest + Vector3.new(0, 3, 0), 20, 5)
				else
					teleTo(dest + Vector3.new(0, 3, 0))
				end
				if hrp and hrp.Parent then
					reloadPin = hrp.CFrame
					task.wait(0.75) -- đứng ở zone Skills đúng 0.75s
				end
				reloadPin = nil
				if fly and hrp and hrp.Parent then -- bay lên lại độ cao chung rồi mới về farm
					flyStraight(Vector3.new(hrp.Position.X, cruiseY(), hrp.Position.Z), 15, 3)
				end
			else
				Library:Notify({ Title = "Crate", Description = "Không thấy Waves.Zones.Skills.Hitbox", Time = 5 })
			end
			reloadPin = nil

			-- 3) về trạng thái farm: còn crate thì lượt sau nhặt tiếp, hết crate thì gom nape lại
			Mode.lootingNow = false
			Mode.rehold()
			lastReload = os.clock()
			if #findCrates() == 0 then Mode.crateMode = false; pcall(syncMode) end
		end)
		reloadPin = nil
		if Mode.lootingNow then Mode.lootingNow = false end
	end
end)
end -- do (crate)

------------------------------------------------------------------ chặn Kick / báo cáo + che velocity (nhẹ, không hook __namecall)
-- hookfunction đúng 2 hàm Kick và ReportAbuse (chỉ chặn lời gọi từ script GAME). __index so key trước, chỉ đụng tới
-- AssemblyLinearVelocity / Velocity của HRP mình: game đọc thì thấy tối đa 75. Tắt LocalScript tên anticheat + gửi log lỗi.
Mode.blocked = 0
do
	local G = getgenv and getgenv() or _G
	G.DxZGuard = G.DxZGuard or {}
	local GD = G.DxZGuard
	if not GD.hooked and hookfunction and hookmetamethod and checkcaller then
		local wrap = newcclosure or function(f) return f end
		local function block(inst, name)
			pcall(function()
				local f = inst[name]
				if type(f) ~= "function" then return end
				local old
				old = hookfunction(f, wrap(function(self, ...)
					if checkcaller() then return old(self, ...) end
					Mode.blocked += 1
					return nil
				end))
			end)
		end
		block(player, "Kick")
		block(Players, "ReportAbuse")
		pcall(function()
			local oldIdx
			oldIdx = hookmetamethod(game, "__index", wrap(function(self, key)
				if (key == "AssemblyLinearVelocity" or key == "Velocity") and self == hrp and not checkcaller() then
					local v = oldIdx(self, key)
					if typeof(v) == "Vector3" and v.Magnitude > 75 then return v.Unit * 75 end
					return v
				end
				return oldIdx(self, key)
			end))
		end)
		GD.hooked = true
	end
	local function isAC(n)
		n = tostring(n):lower()
		for _, k in ipairs({ "anticheat", "anti_cheat", "antiexploit", "cheatdetect", "securitycheck", "tamper", "sanitycheck", "flagcheck", "telemetry", "errorreport", "crashreport", "watchdog" }) do
			if n:find(k, 1, true) then return true end
		end
		return false
	end
	task.spawn(function()
		task.wait(5) -- chờ config tự load xong rồi mới đọc công tắc
		while not Mode.dead do
			local acOn = not (Toggles.AntiACScripts and not Toggles.AntiACScripts.Value)
			pcall(function()
				local ps = player:FindFirstChild("PlayerScripts")
				if acOn and ps then
					for _, d in ipairs(ps:GetDescendants()) do
						if d:IsA("LocalScript") and isAC(d.Name) and not d.Disabled then d.Disabled = true end
					end
				end
			end)
			if acOn and type(getconnections) == "function" and not GD.silenced then
				GD.silenced = true
				pcall(function()
					for _, sig in ipairs({ game:GetService("ScriptContext").Error, game:GetService("LogService").MessageOut }) do
						for _, c in ipairs(getconnections(sig)) do
							local okE, env = pcall(function() return c.Function and getfenv(c.Function) end)
							local src = okE and type(env) == "table" and rawget(env, "script")
							if typeof(src) == "Instance" and not src:IsA("CoreScript") and not src:IsDescendantOf(game:GetService("CoreGui")) then
								pcall(function() c:Disable() end)
							end
						end
					end
				end)
			end
			task.wait(30)
		end
	end)
end

------------------------------------------------------------------ chế độ THUNDER (cách bắn của bản Senden: S_Fire chỉ số spear -> S_Explode pos,2.5): bay vòng cao 300
-- chạy khi Thunder được chọn (dropdown "Chế độ farm": Auto tự nhận vũ khí đang cầm) và Auto Farm bật. Dùng được cả raid.
-- refill: tele tới trạm + thả xuống, bấm R 2 lần trong 0.35s, đủ spear thì tele lên bắn tiếp (không remote).
do
	local TH = { angle = 0, refilling = false, maxSeen = 0, target = nil, center = nil }
	local C = { Height = 300, OrbitRadius = 60, OrbitSpeed = 1.2, RemoteRange = 450, PerShot = 8, BossHits = 8, Gap = 0.25 }
	Mode.thunderC = C
	local BOSSES = { Attack_Titan = true, Armored_Titan = true, Female_Titan = true }
	Mode.TH = TH

	local function spears()
		local a = player.Character and player.Character:GetAttribute("Spears")
		if type(a) ~= "number" then return nil end
		if a > TH.maxSeen then TH.maxSeen = a end -- số spear tối đa = lớn nhất từng thấy
		return a
	end

	local function active()
		return AutoFarm and Mode.thunderOn() and hrp and hrp.Parent and not Recovery.Blocked
			and not (rewardsUI and rewardsUI.Visible)
			and not Mode.miniOwns and not (Mode.colossalP1Cannon and Mode.colossalP1Cannon()) -- phase 1 Colossal + Auto Colossal: chỉ pháo; thunder do luồng pháo lo (>= 7 titan con)
			and not (Mode.cannonOwnsThunder and Mode.cannonOwnsThunder()) -- đang ngồi pháo Colossal: vòng Thunder bay riêng nghỉ
	end

	local function napeOf(model)
		local h = model:FindFirstChild("Hitboxes")
		local hit = h and h:FindFirstChild("Hit")
		return hit and hit:FindFirstChild("Nape")
	end

	local function titanAlive(model)
		if not model.Parent then return false end
		if model:GetAttribute("Killed") or model:GetAttribute("Dead") then return false end
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health <= 0 then return false end
		local fake = model:FindFirstChild("Fake")
		local col = fake and fake:FindFirstChild("Collision")
		if col and col:IsA("BasePart") and not col.CanCollide then return false end -- titan giả
		if BOSSES[model.Name] then
			local a = model:GetAttribute("Attack")
			if a == "Roar" or a == "Berserk_Mode" then return false end -- đang gầm / berserk: chưa đánh (bỏ điều kiện State == nil: boss không có State vẫn đánh)
		end
		return true
	end

	-- nhận diện boss: tên (Attack/Armored/Female/Colossal/Beast...), attribute Boss/IsBoss/Shifter/RaidBoss, thư mục cha Boss/Bosses/Shifters/Raid,
	-- hoặc trùng tên boss đang hiện trên UI Raids (vd "ATTACK TITAN")
	local BOSS_WORDS = { "attack_titan", "attack titan", "armored", "eren", "female", "colossal", "beast", "jaw", "cart", "warhammer", "founding", "shifter", "raidboss", "boss" }
	local uiBossAt, uiBossName = 0, nil
	local function uiBoss()
		if os.clock() - uiBossAt < 2 then return uiBossName end
		uiBossAt = os.clock()
		uiBossName = nil
		pcall(function()
			local l = findPath(playerGui, { "Interface", "Raids", "Health", "Boss" })
if l and l:IsA("TextLabel") and l.Text ~= "" then uiBossName = l.Text:lower():gsub("_", " ") end
		end)
		return uiBossName
	end
	local function isBoss(model)
		if BOSSES[model.Name] then return true end
		local p = model.Parent
		if p and (p.Name == "Boss" or p.Name == "Bosses" or p.Name == "Shifters" or p.Name == "Raid") then return true end
		if model:GetAttribute("Boss") == true or model:GetAttribute("IsBoss") == true or model:GetAttribute("Shifter") == true
			or model:GetAttribute("IsShifter") == true or model:GetAttribute("RaidBoss") == true then return true end
		local ty = tostring(model:GetAttribute("TitanType") or model:GetAttribute("Type") or ""):lower()
		if ty == "boss" or ty == "shifter" or ty == "raid" then return true end
		local nm = model.Name:lower():gsub("_", " ")
		for _, w in ipairs(BOSS_WORDS) do
			if nm:find(w, 1, true) then return true end
		end
		local ub = uiBoss()
		if ub and ub ~= "" and nm:find(ub, 1, true) then return true end
		return false
	end

	-- danh sách còn sống, gần nhất trước (nape bị chế độ Blade dời đi thì lấy theo đầu titan)
	local function scan()
		local out, total = {}, 0
		local seenM = {}
		for _, fname in ipairs({ "Titans", "Boss", "Bosses", "Shifters", "Raid" }) do
			local folder = workspace:FindFirstChild(fname)
			if folder then
				for _, m in ipairs(folder:GetChildren()) do
					if m:IsA("Model") and not seenM[m] and not (m.Name:lower():find("colossal", 1, true) and Mode.colossalPhase1 and Mode.colossalPhase1()) then
						seenM[m] = true
						local n = napeOf(m)
						if n and titanAlive(m) then
							total += 1
							local info = data[n]
							local pos = (info and info.modified and anchorPos(info)) or n.Position
							out[#out + 1] = { nape = n, model = m, pos = pos, boss = isBoss(m), d = hrp and (pos - hrp.Position).Magnitude or 0 }
						end
					end
				end
			end
		end
		-- Colossal phase 2 + Thunder: vẫn thủ Eren, có >= ThunderCannonMin titan con trong vùng Eren (hoặc 1 con lọt <= ThunderCannonDeep) thì nổ vào titan con trước, hết thì quay lại Colossal
			if Mode.colossalPhase2Boss and Mode.colossalPhase2Boss() ~= nil and Mode.findErenRoot then
				local er = Mode.findErenRoot()
				local epos = (er and er.Position) or (Mode.defendErenNodePos and Mode.defendErenNodePos())
				if epos then
					local rad = tonumber(Options.DefendErenRadius and Options.DefendErenRadius.Value) or 120
					local minors, deepHit = {}, false
					for _, e in ipairs(out) do
						if not e.boss and not e.model.Name:lower():find("colossal", 1, true) then
							local d = (e.pos - epos).Magnitude
							if d <= rad then
								minors[#minors + 1] = e
								if d <= (tonumber(Config.ThunderCannonDeep) or 35) then deepHit = true end
							end
						end
					end
					if #minors >= (tonumber(Config.ThunderCannonMin) or 5) or (#minors > 0 and deepHit) then
						table.sort(minors, function(a, b) return a.d < b.d end)
						return minors, total
					end
				end
			end
			-- Khi Armored/Eren xuất hiện ở phase boss: dồn spear vào hai boss này trước.
		local priorityBosses, bosses = {}, {}
		for _, e in ipairs(out) do
			if e.boss then
				bosses[#bosses + 1] = e
				local name = e.model.Name:lower():gsub("_", " ")
				if name:find("armored", 1, true) or name:find("eren", 1, true) or name:find("attack titan", 1, true) then priorityBosses[#priorityBosses + 1] = e end
			end
		end
		if #priorityBosses > 0 then out = priorityBosses elseif #bosses > 0 then out = bosses end
		table.sort(out, function(a, b) return a.d < b.d end)
		return out, total
	end

	-- Teleport tới gần titan, sau đó bay vòng tròn quanh mục tiêu trong lúc phóng Thunder Spear.
	RunService.Heartbeat:Connect(function(dt)
		if Mode.dead or TH.refilling or not active() then return end
		local c = TH.center
		if c and hrp and hrp.Parent then
			local orbitCenter = c + Vector3.new(0, math.max(25, C.Height), 0)
			local now = os.clock()
			local moved = (not TH.orbitCenter) and math.huge or (orbitCenter - TH.orbitCenter).Magnitude
			if not TH.orbitAngle or moved > 30 then
				TH.orbitAngle = 0
				local destination = orbitCenter + Vector3.new(C.OrbitRadius, 0, 0)
				local rotation = hrp.CFrame - hrp.Position
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.CFrame = CFrame.new(destination) * rotation
				TH.orbitCenter, TH.teleAt, TH.telePos = orbitCenter, now, destination
			else
				TH.orbitCenter = orbitCenter
				local delta = math.clamp(dt or 0, 0, 0.1)
				TH.orbitAngle = (TH.orbitAngle + C.OrbitSpeed * delta) % (math.pi * 2)
				local offset = Vector3.new(math.cos(TH.orbitAngle) * C.OrbitRadius, 0, math.sin(TH.orbitAngle) * C.OrbitRadius)
				local nextPos = orbitCenter + offset
				local tangent = Vector3.new(-math.sin(TH.orbitAngle), 0, math.cos(TH.orbitAngle))
				hrp.CFrame = CFrame.lookAt(nextPos, nextPos + tangent)
				hrp.AssemblyLinearVelocity = tangent * (C.OrbitSpeed * C.OrbitRadius)
			end
		end
	end)

	local function tapR()
		VIM:SendKeyEvent(true, Enum.KeyCode.R, false, game)
		task.wait(0.05)
		VIM:SendKeyEvent(false, Enum.KeyCode.R, false, game)
	end

	-- tele tới trạm + thả xuống; R 2 lần trong 0.35s; đủ spear thì tele lên chỗ cũ
	local function refill()
		if not AutoRefill then task.wait(1) return end
		local station = RefillHelpers.pickStation()
		if not (station and hrp and hrp.Parent) then task.wait(1.5) return end
		TH.refilling = true
		local back = hrp.CFrame
		local spos = RefillHelpers.posOf(station)
		local p1 = Mode.colossalPhase1 and Mode.colossalPhase1() and Mode.cannonThunderPhase and Mode.cannonThunderPhase()
		local pressOnce = function() tapR() end
		if p1 then
			-- Colossal phase 1: tele tới trạm -> bấm R -> tele lại chỗ pháo bắn tiếp
			local cm = Mode.chooseCannon and Mode.chooseCannon(Mode.findColossal())
			local cb = cm and cm:FindFirstChild("Base")
			if cb then back = CFrame.new(cb.Position + Vector3.new(0, 6, 0)) end
			pressOnce = function() tapR() end -- luôn bấm phím R tại trạm (không remote)
		end
		Mode.refillAt(station, pressOnce, function() return (spears() or 0) > 0 end, back)
		TH.refilling = false
		if p1 then return end -- phase 1: không đợi đủ spear, về pháo bắn tiếp luôn
		-- đã tele về: có spear (> 0) là phóng luôn, không đợi đầy, không chờ thêm
		local tw = os.clock()
		while AutoFarm and (spears() or 0) <= 0 and os.clock() - tw < 3 do task.wait(0.05) end
	end

	Mode.thunderRefillTrip = refill -- luồng pháo gọi khi hết spear (phase 1 Colossal): tele nạp rồi tele lại

	do -- scope crit / boss animation helpers
	-- ép crit: chạy trong Actor của nhân vật (run_on_actor): Crit_Chance = 100, Strike = số mục tiêu, Zones.Damage_Check luôn truyền cờ crit = true
	local runActor = run_on_actor or runonactor or (syn and (syn.run_on_actor or syn.runonactor))
	local getAct = getactors or (syn and syn.getactors)
	local CRIT_SRC = [==[
local host = _G.__CachedHost
if type(host) ~= "table" or type(rawget(host, "Modules")) ~= "table" or type(rawget(host, "Cache")) ~= "table" or not host.Modules.Zones then
	host = nil
	_G.__CachedHost = nil
	for _, obj in ipairs(getgc(true)) do
		if type(obj) == "table" and type(rawget(obj, "Modules")) == "table" and type(rawget(obj, "Cache")) == "table"
			and rawget(obj, "Services") and obj.Modules.Zones then
			host = obj
			_G.__CachedHost = obj
			break
		end
	end
end
if host then
	if host.Loadout and host.Loadout.Stats then
		host.Loadout.Stats.Crit_Chance = 100
		host.Loadout.Stats.Strike = %d
	end
	local zones = host.Modules.Zones
	if zones and not zones.__DxCritHooked and type(zones.Damage_Check) == "function" then
		zones.__DxCritHooked = true
		local orig = zones.Damage_Check
		zones.Damage_Check = function(p2, p3, p4, p5, p6, p7, p8, p9)
			return orig(p2, p3, p4, true, p6, p7, p8, p9)
		end
	end
end
]==]
	local lastCrit, lastCritN = 0, -1
	Mode.patchCrit = function(n)
		if not runActor then return end
		if n == lastCritN and os.clock() - lastCrit < 3 then return end
		lastCrit, lastCritN = os.clock(), n
		pcall(function()
			local chars = workspace:FindFirstChild("Characters")
			local ch = (chars and chars:FindFirstChild(player.Name)) or player.Character
			local act = (ch and ch:FindFirstChild("Actor")) or (getAct and getAct()[1])
			if act then runActor(act, string.format(CRIT_SRC, n)) end
		end)
	end

	-- boss đang roar / chuyển dạng / dùng skill (đấm, đá, sút, húc...) -> tạm ngưng phóng, boss xong mới phóng tiếp
	-- (không xét giáp / hardening). Nhận diện bằng attribute + tên animation đang chạy trên boss.
	local Busy = {
		Attr = { "Roaring", "Transforming", "Cutscene", "InCutscene", "Charging", "Attacking", "IsAttacking", "UsingSkill", "Casting", "Stunned" },
		State = { "roar", "scream", "shout", "transform", "attack", "punch", "kick", "stomp", "charge", "ram", "slam", "smash", "swing", "throw", "skill", "ability", "jump", "dash", "cast" },
		Anim = { "roar", "scream", "shout", "transform", "punch", "kick", "stomp", "charge", "ram", "slam", "smash", "swing", "attack", "throw", "skill", "ability", "dash", "cast", "slap", "sweep", "bite", "rush" },
		Calm = { "idle", "walk", "run", "move", "death", "die", "hit", "flinch", "stagger", "fall", "getup" },
		Seen = {},
	}
	local function bossBusy(model)
		if not (model and model.Parent) then return false end
		for _, a in ipairs(Busy.Attr) do
			if model:GetAttribute(a) == true then return true end
		end
		local st = tostring(model:GetAttribute("State") or ""):lower()
		if st ~= "" then
			for _, k in ipairs(Busy.State) do
				if st:find(k, 1, true) then return true end
			end
		end
		local an = model:FindFirstChildWhichIsA("Animator", true)
		if an then
			local ok, tracks = pcall(function() return an:GetPlayingAnimationTracks() end)
			if ok and tracks then
				for _, tr in ipairs(tracks) do
					if tr.IsPlaying ~= false then
						local nm = tostring(tr.Name or ""):lower()
						if not Busy.Seen[nm] then
							Busy.Seen[nm] = true
							print("[DxZ boss anim] " .. tostring(tr.Name) .. " (" .. tostring(model.Name) .. ")")
						end
						local calm = false
						for _, k in ipairs(Busy.Calm) do
							if nm:find(k, 1, true) then calm = true break end
						end
						if not calm then
							for _, k in ipairs(Busy.Anim) do
								if nm:find(k, 1, true) then return true end
							end
						end
					end
				end
			end
		end
		return false
	end
	Mode.anyBossBusy = function(list)
		local seen = {}
		for _, e in ipairs(list) do
			if e.boss and e.model and not seen[e.model] then
				seen[e.model] = true
				if bossBusy(e.model) then return true end
			end
		end
		return false
	end
	end -- scope crit / boss animation helpers

	local function strike(list)
		-- phase 1 Colossal: không phóng vào boss, chỉ nổ 1 thunder khi có >= ThunderCannonMin titan con
		if Mode.colossalPhase1 and Mode.colossalPhase1() and #list < (tonumber(Config.ThunderCannonMin) or 7) then return end
		-- boss đang bận: đợi xong (+0.3s) mới phóng; bận liên tục quá 8s thì thôi chờ để không đứng mãi
		if Mode.anyBossBusy(list) then
			TH.busyAt = TH.busyAt or os.clock()
			TH.busyEnd = os.clock()
			if os.clock() - TH.busyAt < 8 then return end
		else
			if TH.busyEnd and os.clock() - TH.busyEnd < 0.3 then return end
			TH.busyAt, TH.busyEnd = nil, nil
		end
		local cur = spears()
		if not cur then return end
		if cur > 0 then
			TH.zeroAt = nil
		else
			-- chỉ coi là hết spear khi = 0 liên tục >= 0.4s (perk hồi 1 spear làm số nháy qua 0)
			TH.zeroAt = TH.zeroAt or os.clock()
			if os.clock() - TH.zeroAt < 0.4 then return end
			TH.zeroAt = nil
			task.wait(0.1)
			if (spears() or 0) > 0 then return end -- đọc lại ngay trước khi tele: > 0 thì huỷ chuyến
			refill()
			return
		end
		-- cách phóng spear của SpearMini_7: chỉ số spear THẬT trên tay (16 -> 1) -> S_Fire (không true thì thử theo số mục tiêu)
		-- -> chờ 0.03s -> S_Explode(pos, 2.5) tối đa 8 con gần nhất, mỗi con 1 phát; S_Fire hỏng thì Spears Reset
		local function nextIndex()
			local chars = workspace:FindFirstChild("Characters")
			local ch = (chars and chars:FindFirstChild(player.Name)) or player.Character
			local rig = ch and ch:FindFirstChild("Rig_" .. player.Name)
			if not rig then return nil end
			local L = rig:FindFirstChild("LeftLowerArm") and rig.LeftLowerArm:FindFirstChild("Spears")
			local R = rig:FindFirstChild("RightLowerArm") and rig.RightLowerArm:FindFirstChild("Spears")
			if not (L or R) then return nil end
			for i = 16, 1, -1 do
				local h = (i % 2 == 0) and R or L
				local sp = h and h:FindFirstChild(tostring(i))
				if sp and sp:GetAttribute("Used") ~= true and sp.Transparency < 0.9 then return i end
			end
			return 0
		end
		local n = math.min(#list, C.PerShot)
		local bosses = {}
		for _, e in ipairs(list) do
			if e.boss then bosses[#bosses + 1] = e end
		end
		local hasBoss = #bosses > 0
		Mode.patchCrit(hasBoss and C.BossHits or n)
		local idx = nextIndex()
		if idx == 0 then
			-- tay hết spear thật: chỉ đi nạp khi liên tục >= 0.4s (tránh nhận nhầm lúc perk hồi spear)
			TH.rigZero = TH.rigZero or os.clock()
			if os.clock() - TH.rigZero >= 0.4 then
				TH.rigZero = nil
				refill()
			end
			return
		end
		TH.rigZero = nil
		local okc, res = pcall(function() return getRemote:InvokeServer("Spears", "S_Fire", tostring(idx or n)) end)
		if not (okc and res == true) then
			okc, res = pcall(function() return getRemote:InvokeServer("Spears", "S_Fire", tostring(n)) end)
		end
		if okc and res == true then
			task.wait(0.03)
			if hasBoss then
				-- có boss: dồn 9 hit vào gáy boss (nhiều boss thì chia đều), lệch nhẹ vị trí mỗi phát
				-- S_Fire 1 lần rồi ĐÚNG 8 lần S_Explode vào nape boss (nhiều boss thì chia đều)
				for k = 1, C.BossHits do
					local e = bosses[(k - 1) % #bosses + 1]
					local np = (e.nape and e.nape.Parent and e.nape.Position) or e.pos
					local jp = np + Vector3.new((math.random() - 0.5) * 0.1, (math.random() - 0.5) * 0.1, (math.random() - 0.5) * 0.1)
					postRemote:FireServer("Spears", "S_Explode", jp, Config.ExplodeArg or 2.5)
				end
			else
				for i = 1, n do
					postRemote:FireServer("Spears", "S_Explode", list[i].pos, 2.5)
				end
			end
		else
			postRemote:FireServer("Spears", "Reset")
		end
	end

	task.spawn(function()
		while true do
			task.wait(C.Gap)
			if Mode.dead then return end
			if active() and not Mode.paused and not TH.refilling and getRemote and postRemote then
				local list = scan()
				if #list == 0 then
					TH.target, TH.center, TH.telePos, TH.orbitCenter, TH.orbitAngle = nil, nil, nil, nil, nil
				else
					-- giữ mục tiêu cũ nếu còn sống (đỡ giật), không thì lấy gần nhất
					local keep
					if TH.target then
						for _, e in ipairs(list) do
							if e.model == TH.target.model then keep = e break end
						end
					end
					TH.target = keep or list[1]
					TH.center = TH.target.pos
					pcall(strike, list) -- tầm nổ không giới hạn (như SpearMini_7); list đã sắp gần nhất trước
				end
			elseif not (AutoFarm and Mode.thunderOn()) then
				TH.target, TH.center, TH.telePos, TH.orbitCenter, TH.orbitAngle = nil, nil, nil, nil, nil
			end
		end
	end)
end

------------------------------------------------------------------ chế độ cố định: Blade + Multi Hit 9 nape (đã bỏ Thunder Spear / farm remote / Safe Farm)
syncMode = function()
	local newMulti = not Mode.crateMode -- đang đi nhặt crate: nape trả về đầu titan như farm cũ
	if newMulti ~= MultiHit then gatherPoint, gatherXZ = nil, nil end
	MultiHit = newMulti
	MultiHitCount = math.clamp(math.floor(tonumber(Options.MultiHitSlider and Options.MultiHitSlider.Value) or 9), 1, 9)
	Mode.weapon, Mode.remote, Mode.modifyNapes = "Blades", postRemote ~= nil, true
end

------------------------------------------------------------------ hồi phục (chết / thiếu nhân vật) - ĐÃ BỎ dò ragdoll theo HumanoidStateType
-- (Ragdoll/GettingUp/FallingDown/Physics): bay bằng velocity thường xuyên đi qua mấy trạng thái này dù không hề
-- ragdoll, làm farm tự dưng khựng lại giữa chừng. Giờ chỉ còn chặn khi thật sự thiếu nhân vật hoặc đã chết.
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
	end

	if reason then
		if not Recovery.Blocked then Recovery.Blocked, Recovery.Reason, Recovery.StableAt = true, reason, nil end
		return
	end
	if Recovery.Blocked then
		Recovery.StableAt = Recovery.StableAt or now
		if now - Recovery.StableAt < 0.4 then return end
		Recovery.Blocked, Recovery.Reason = false, nil
	end
end

RunService.Heartbeat:Connect(function()
	pcall(recoveryTick)
end)

------------------------------------------------------------------ skill người (hotbar 1-5)

------------------------------------------------------------------ auto skip
local Chest = {} -- chỉ còn hàm bấm nút UI (dùng cho rương)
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
	local armoredRaid = Mode.isArmoredRaid and Mode.isArmoredRaid() or false
	if not armoredRaid then Mode.armoredRaidSkipDone, Mode.armoredSkipCount = false, 0 end
	if not AutoSkip then return end
	if Mode.taskBusy or (Mode.skillUsing and os.clock() - (Mode.skillUsingAt or 0) < 20) then return end -- đang dùng skill: dừng skip -- đang nâng HQ / nâng gear: tắt auto skip/finish (phím E sẽ làm hỏng thao tác NPC)
	local now = os.clock()
	if now - lastSkip < 0.05 then return end
	if not findSkipButton() then return end
	lastSkip = now
	if armoredRaid then
		-- mỗi lần nút Skip hiện (cách lần bấm trước > 3s) tính là 1 lần skip: lần 1 = chém titan con, lần 2 = dồn vào boss
		if now - (Mode.armoredSkipAt or -99) > 3 then Mode.armoredSkipCount = (Mode.armoredSkipCount or 0) + 1 end
		Mode.armoredSkipAt = now
		if Mode.armoredSkipCount >= 2 then Mode.armoredRaidSkipDone = true end
	end
	tapKey(Config.SkipKey) -- thấy nút Skip / Bỏ qua là bấm E
end

------------------------------------------------------------------ webhook Discord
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
	if not Mode.httpReq then return false, "no request" end
	local body = HttpService:JSONEncode(payload)
	for attempt = 1, 2 do
		local ok, res = pcall(Mode.httpReq, {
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
-- ===== chữ trong webhook theo ngôn ngữ đang chọn (en / vi / ja / th / fil); khoá = chữ tiếng Anh =====
do
	local D = {
		["Stage complete"] = { vi = "Hoàn thành màn", ja = "ステージクリア", th = "จบด่าน", fil = "Tapos na ang stage" },
		["Player"] = { vi = "Người chơi", ja = "プレイヤー", th = "ผู้เล่น", fil = "Manlalaro" },
		["Stats"] = { vi = "Thống kê", ja = "統計", th = "สถิติ", fil = "Stats" },
		["Rare items"] = { vi = "Vật phẩm hiếm", ja = "レアアイテム", th = "ไอเทมหายาก", fil = "Mga bihirang item" },
		["Items"] = { vi = "Vật phẩm", ja = "アイテム", th = "ไอเทม", fil = "Mga item" },
		["Account"] = { vi = "Tài khoản", ja = "アカウント", th = "บัญชี", fil = "Account" },
		["Gold"] = { vi = "Vàng", ja = "ゴールド", th = "ทอง", fil = "Ginto" },
		["Gems"] = { vi = "Gem", ja = "ジェム", th = "เจม", fil = "Gems" },
		["Level"] = { vi = "Cấp độ", ja = "レベル", th = "เลเวล", fil = "Level" },
		["Prestige"] = { vi = "Prestige", ja = "プレステージ", th = "เพรสทีจ", fil = "Prestige" },
		["Title"] = { vi = "Danh hiệu", ja = "称号", th = "ฉายา", fil = "Titulo" },
		["Matches tracked"] = { vi = "Số trận đã theo dõi", ja = "記録した試合数", th = "จำนวนแมตช์ที่บันทึก", fil = "Mga match na na-track" },
		["Gold earned (session)"] = { vi = "Vàng kiếm được (phiên)", ja = "獲得ゴールド（セッション）", th = "ทองที่ได้ (รอบนี้)", fil = "Ginto na nakuha (session)" },
		["Gems earned (session)"] = { vi = "Gem kiếm được (phiên)", ja = "獲得ジェム（セッション）", th = "เจมที่ได้ (รอบนี้)", fil = "Gems na nakuha (session)" },
		["Mythical Perks (session)"] = { vi = "Perk Mythical (phiên)", ja = "ミシカルパーク（セッション）", th = "Perk Mythical (รอบนี้)", fil = "Mythical Perks (session)" },
		["Serum (session)"] = { vi = "Serum (phiên)", ja = "セラム（セッション）", th = "เซรั่ม (รอบนี้)", fil = "Serum (session)" },
		["Scroll (session)"] = { vi = "Scroll (phiên)", ja = "スクロール（セッション）", th = "สกรอลล์ (รอบนี้)", fil = "Scroll (session)" },
		["Rank"] = { vi = "Hạng", ja = "ランク", th = "แรงก์", fil = "Rank" },
		["Streak"] = { vi = "Chuỗi", ja = "連続記録", th = "สตรีค", fil = "Streak" },
		["Tracked"] = { vi = "Thời gian theo dõi", ja = "記録時間", th = "เวลาที่บันทึก", fil = "Oras na na-track" },
		["Status"] = { vi = "Trạng thái", ja = "状態", th = "สถานะ", fil = "Status" },
		["Flagged"] = { vi = "Bị gắn cờ", ja = "フラグあり", th = "ถูกติดธง", fil = "Na-flag" },
		["Safe"] = { vi = "An toàn", ja = "安全", th = "ปลอดภัย", fil = "Ligtas" },
		["Titans Killed"] = { vi = "Titan đã hạ", ja = "倒したタイタン", th = "ไททันที่ฆ่า", fil = "Mga Titan na napatay" },
		["Time Taken"] = { vi = "Thời gian", ja = "所要時間", th = "เวลาที่ใช้", fil = "Tagal" },
		["… +%d more"] = { vi = "… +%d mục nữa", ja = "… 他 %d 件", th = "… อีก %d รายการ", fil = "… +%d pa" },
		["Chest"] = { vi = "Rương", ja = "チェスト", th = "หีบ", fil = "Chest" },
		["DIVINE DROP!"] = { vi = "RỚT DIVINE!", ja = "ディバインドロップ！", th = "ดรอป DIVINE!", fil = "DIVINE DROP!" },
		["MYTHICAL DROP!"] = { vi = "RỚT MYTHICAL!", ja = "ミシカルドロップ！", th = "ดรอป MYTHICAL!", fil = "MYTHICAL DROP!" },
		["LEGENDARY DROP!"] = { vi = "RỚT LEGENDARY!", ja = "レジェンダリードロップ！", th = "ดรอป LEGENDARY!", fil = "LEGENDARY DROP!" },
		["DROP!"] = { vi = "RỚT ĐỒ!", ja = "ドロップ！", th = "ดรอป!", fil = "DROP!" },
		["Roll family"] = { vi = "Roll tộc", ja = "一族ロール", th = "สุ่มเผ่า", fil = "Family Roll" },
		["Got family"] = { vi = "Đã ra tộc", ja = "獲得した一族", th = "ได้เผ่า", fil = "Nakuha ang family" },
		["Family"] = { vi = "Tộc", ja = "一族", th = "เผ่า", fil = "Family" },
		["Rarity"] = { vi = "Độ hiếm", ja = "レア度", th = "ความหายาก", fil = "Pambihira" },
		["Roll count"] = { vi = "Số lần roll", ja = "ロール回数", th = "จำนวนครั้งที่สุ่ม", fil = "Bilang ng roll" },
		["Webhook works"] = { vi = "Webhook hoạt động", ja = "Webhook は正常に動作しています", th = "Webhook ใช้งานได้", fil = "Gumagana ang Webhook" },
	}
	function Mode.WT(key)
		local c = Mode.langCode or "en"
		local d = D[key]
		return (d and c ~= "en" and d[c]) or key
	end
end
Mode.WH = { perkRarity = {} }
Mode.PerkRaritySource = {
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
}
for rarity, names in pairs(Mode.PerkRaritySource) do
	for _, n in ipairs(names) do Mode.WH.perkRarity[n] = rarity end
end

function Mode.WH.commas(v)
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

function Mode.WH.fetch()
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
				local low = tostring(nm):lower()
				local c = rar.BackgroundColor3
				local h, s, vv = c:ToHSV()
				h = h * 360
				if low:find("divine", 1, true) then
					out.red[#out.red + 1] = { name = nm, kind = "divine" }
				elseif c == Color3.fromRGB(255, 0, 0) or low:find("mythical", 1, true) or (s > 0.8 and vv > 0.6 and (h < 12 or h > 348)) then
					out.red[#out.red + 1] = { name = nm, kind = "mythical" }
				elseif low:find("legendary", 1, true) or (s > 0.5 and vv > 0.6 and h >= 20 and h <= 65) then
					out.red[#out.red + 1] = { name = nm, kind = "legendary" }
				end
			end
		end
	end
	return out
end

-- Bộ đếm phần thưởng tích lũy từ lúc script bắt đầu; lưu qua các lần Retry/teleport.
Mode.SessionLootFile = "DxZHub/session_loot.json"
Mode.SessionLoot = {
    matches = 0, gold = 0, gems = 0, mythicalPerks = 0, serum = 0, scroll = 0,
    startedAt = os.time()
}
pcall(function()
    if isfile and readfile and isfile(Mode.SessionLootFile) then
        local saved = HttpService:JSONDecode(readfile(Mode.SessionLootFile))
        if type(saved) == "table" then
            for _, k in ipairs({ "matches", "gold", "gems", "mythicalPerks", "serum", "scroll", "startedAt" }) do
                local n = tonumber(saved[k])
                if n then Mode.SessionLoot[k] = n end
            end
        end
    end
end)
Mode.saveSessionLoot = function()
    pcall(function()
        if makefolder and isfolder and not isfolder("DxZHub") then makefolder("DxZHub") end
        if writefile then writefile(Mode.SessionLootFile, HttpService:JSONEncode(Mode.SessionLoot)) end
    end)
end
local function addCountFromValue(v)
    if type(v) == "number" then return math.max(0, math.floor(v)) end
    if type(v) == "string" then
        local n = tonumber(v:gsub(",", "")) or tonumber(v:gsub("[^%d]", ""))
        return n and math.max(0, math.floor(n)) or 0
    end
    if type(v) == "table" then
        local n = 0
        for _ in pairs(v) do n += 1 end
        return n
    end
    return 0
end
Mode.recordSessionLoot = function()
    local ok, fetched = pcall(Mode.WH.fetch)
    if not ok or type(fetched) ~= "table" then return end
    local ob = fetched.obtained
    Mode.SessionLoot.matches += 1
    local hasObtained = type(ob) == "table" and next(ob) ~= nil
    if hasObtained then
        Mode.SessionLoot.gold += addCountFromValue(ob.Gold or ob.gold)
        Mode.SessionLoot.gems += addCountFromValue(ob.Gems or ob.Gem or ob.gems)
        local perks = ob.Perks or ob.perks
        if type(perks) == "table" then
            for key, value in pairs(perks) do
                local name = (type(key) == "string" and tonumber(value) ~= nil) and key or value
                local qty = (type(key) == "string" and tonumber(value)) or 1
                local rarity = Mode.WH.perkRarity[tostring(name)]
                if rarity == "Mythical" then Mode.SessionLoot.mythicalPerks += math.max(1, math.floor(tonumber(qty) or 1)) end
            end
        end
        -- Chỉ đếm key cụ thể ở tầng reward để tránh cộng trùng khi duyệt bảng lồng nhau.
        Mode.SessionLoot.serum += addCountFromValue(ob.Serum or ob.serum)
        Mode.SessionLoot.scroll += addCountFromValue(ob.Scroll or ob.Scrolls or ob.scroll or ob.scrolls)
        local drops = ob.Drops or ob.drops
        if type(drops) == "table" then
            for _, name in pairs(drops) do
                local low = tostring(name):lower()
                if low:find("serum", 1, true) then Mode.SessionLoot.serum += 1 end
                if low:find("scroll", 1, true) then Mode.SessionLoot.scroll += 1 end
                if low:find("mythical", 1, true) and low:find("perk", 1, true) then Mode.SessionLoot.mythicalPerks += 1 end
            end
        end
        local uiRewards = collectRewards()
        if ob.Gold == nil and ob.gold == nil then
            for _, name in ipairs(uiRewards.money or {}) do
                local amount = tonumber(tostring(name):gsub("[^%d]", ""))
                if amount then Mode.SessionLoot.gold += amount end
            end
        end
        if ob.Gems == nil and ob.Gem == nil and ob.gems == nil then
            for _, name in ipairs(uiRewards.gem or {}) do
                local amount = tonumber(tostring(name):gsub("[^%d]", ""))
                if amount then Mode.SessionLoot.gems += amount end
            end
        end
        if type(perks) ~= "table" or next(perks) == nil then
            for _, name in ipairs(uiRewards.perk or {}) do
                if tostring(name):lower():find("mythical", 1, true) then Mode.SessionLoot.mythicalPerks += 1 end
            end
        end
        if ob.Serum == nil and ob.serum == nil and type(drops) ~= "table" then
            for _, name in ipairs(uiRewards.item or {}) do
                if tostring(name):lower():find("serum", 1, true) then Mode.SessionLoot.serum += 1 end
            end
        end
        if ob.Scroll == nil and ob.Scrolls == nil and ob.scroll == nil and ob.scrolls == nil and type(drops) ~= "table" then
            for _, name in ipairs(uiRewards.item or {}) do
                if tostring(name):lower():find("scroll", 1, true) then Mode.SessionLoot.scroll += 1 end
            end
        end
    else
        -- Fallback từ dòng chữ phần thưởng nếu server không trả dữ liệu reward hữu ích.
        local rewards = collectRewards()
        for _, name in ipairs(rewards.money or {}) do
            local amount = tonumber(tostring(name):gsub("[^%d]", ""))
            if amount then Mode.SessionLoot.gold += amount end
        end
        for _, name in ipairs(rewards.gem or {}) do
            local amount = tonumber(tostring(name):gsub("[^%d]", ""))
            if amount then Mode.SessionLoot.gems += amount end
        end
        for _, list in ipairs({ rewards.item, rewards.perk }) do
            for _, name in ipairs(list) do
                local low = tostring(name):lower()
                if low:find("serum", 1, true) then Mode.SessionLoot.serum += 1 end
                if low:find("scroll", 1, true) then Mode.SessionLoot.scroll += 1 end
                if low:find("mythical", 1, true) then Mode.SessionLoot.mythicalPerks += 1 end
            end
        end
    end
    Mode.saveSessionLoot()
end

Mode.buildEmbed = function(isTest)
	local snap = (not isTest and Stage.final) or snapshot()
	local f = Mode.WH.fetch()
	local ob, data0 = f.obtained, f.data

	-- tiêu đề: Map - Objective
	local map = data0 and type(data0.Map) == "table" and data0.Map or nil
	local mapName = map and (map.Name or map.Map) or nil
	local objective = map and (map.Objective or map.Type) or nil
	local title = (mapName and objective) and (tostring(mapName) .. " - " .. tostring(objective))
		or (mapName and tostring(mapName)) or Mode.WT("Stage complete")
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
			{ name = Mode.WT("Titans Killed"), val = tostring(snap.killed), icon = "💀" },
			{ name = Mode.WT("Time Taken"), val = fmtTime(snap.duration), icon = "⏱️" },
		}
	end

	-- Items
	local items, special = {}, {}
	local nMyth, nLeg, nDiv = 0, 0, 0
	local countedByName = {}
	local function addItem(icon, name, qty)
		items[#items + 1] = ("• %s %s: `x%s`"):format(icon, esc(name), Mode.WH.commas(qty))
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
				local r = Mode.WH.perkRarity[nm]
				local label = r and ("%s (%s)"):format(nm, r) or nm
				if r == "Mythical" then nMyth += cnt[nm] elseif r == "Legendary" then nLeg += cnt[nm] end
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
				if low:find("divine", 1, true) then nDiv += cnt[nm] countedByName[low] = true
				elseif low:find("mythical", 1, true) then nMyth += cnt[nm] countedByName[low] = true
				elseif low:find("legendary", 1, true) then nLeg += cnt[nm] countedByName[low] = true end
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
				if type(q) == "number" and q > 0 then addItem("🧰", Mode.WT("Chest") .. " " .. tostring(nm), q) end
			end
		end
	else
		-- không đọc được remote: dùng chữ trên UI phần thưởng
		local r = collectRewards()
		for _, group in ipairs({ r.money, r.exp, r.gem, r.perk, r.item }) do
			for _, t in ipairs(group) do items[#items + 1] = "• " .. esc(t) end
		end
	end
	for _, rr in ipairs(f.red) do
		special[#special + 1] = { name = rr.name, kind = rr.kind }
		if not countedByName[tostring(rr.name):lower()] then -- chưa đếm qua tên trong Drops: đếm theo màu độ hiếm trên UI
			local k = tostring(rr.kind)
			if k:find("divine", 1, true) then nDiv += 1
			elseif k:find("mythical", 1, true) then nMyth += 1
			elseif k:find("legendary", 1, true) then nLeg += 1 end
		end
	end
	if #items == 0 then items[1] = "• —" end
	if #items > 40 then
		local rest = #items - 40
		for i = #items, 41, -1 do items[i] = nil end
		items[#items + 1] = (Mode.WT("… +%d more")):format(rest)
	end

	-- Account
	local acc = {}
	local sd
	if data0 and type(data0.Slots) == "table" then
		sd = data0.Slots[player:GetAttribute("Slot") or data0.Current_Slot]
	end
	local cur = sd and sd.Currency or {}
	local prog = sd and sd.Progression or {}
	acc[#acc + 1] = ("• 🪙 " .. Mode.WT("Gold") .. ": `%s`"):format(Mode.WH.commas(cur.Gold or 0))
	acc[#acc + 1] = ("• 💎 " .. Mode.WT("Gems") .. ": `%s`"):format(Mode.WH.commas(cur.Gems or 0))
	acc[#acc + 1] = ("• 🏆 " .. Mode.WT("Level") .. ": `%s`"):format(tostring(prog.Level or "—"))
	if prog.Prestige then acc[#acc + 1] = ("• 👑 " .. Mode.WT("Prestige") .. ": `%s`"):format(tostring(prog.Prestige)) end
	acc[#acc + 1] = ("• 🏷️ " .. Mode.WT("Title") .. ": `%s`"):format(tostring((sd and sd.Title) or player:GetAttribute("Title") or "—"))
    local loot = Mode.SessionLoot or {}
    acc[#acc + 1] = ("• 📦 " .. Mode.WT("Matches tracked") .. ": `%s`"):format(Mode.WH.commas(loot.matches or 0))
    acc[#acc + 1] = ("• 🪙 " .. Mode.WT("Gold earned (session)") .. ": `%s`"):format(Mode.WH.commas(loot.gold or 0))
    acc[#acc + 1] = ("• 💎 " .. Mode.WT("Gems earned (session)") .. ": `%s`"):format(Mode.WH.commas(loot.gems or 0))
    acc[#acc + 1] = ("• 🔴 " .. Mode.WT("Mythical Perks (session)") .. ": `%s`"):format(Mode.WH.commas(loot.mythicalPerks or 0))
    acc[#acc + 1] = ("• 🧪 " .. Mode.WT("Serum (session)") .. ": `%s`"):format(Mode.WH.commas(loot.serum or 0))
    acc[#acc + 1] = ("• 📜 " .. Mode.WT("Scroll (session)") .. ": `%s`"):format(Mode.WH.commas(loot.scroll or 0))
    acc[#acc + 1] = ("• 🏅 " .. Mode.WT("Rank") .. ": `%s`"):format(tostring(player:GetAttribute("Rank") or "—"))
    acc[#acc + 1] = ("• 🔥 " .. Mode.WT("Streak") .. ": `%s`"):format(tostring(player:GetAttribute("Streak") or player:GetAttribute("KillStreak") or "—"))
    acc[#acc + 1] = ("• ⏱️ " .. Mode.WT("Tracked") .. ": `%s`"):format(fmtTime(math.max(0, os.time() - (tonumber(loot.startedAt) or os.time()))))
	local flagged = player:GetAttribute("Blacklisted") == true or player:GetAttribute("Exploiter") == true
	acc[#acc + 1] = ("• 🛡️ " .. Mode.WT("Status") .. ": `%s`"):format(flagged and Mode.WT("Flagged") or Mode.WT("Safe"))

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
		elseif sp.kind == "legendary-perk" or sp.kind == "legendary" then
			lvl = math.max(lvl, 2); banner[#banner + 1] = "🟡 **Legendary** — " .. esc(sp.name)
		end
	end
	local color = (lvl == 4 and 0xFF4DFF) or (lvl == 3 and 0xE74C3C) or (lvl == 2 and 0xF1C40F) or 0x9B59B6

	local lines = {}
	if #banner > 0 then
		lines[#lines + 1] = table.concat(banner, "\n")
		lines[#lines + 1] = ""
	end
	lines[#lines + 1] = "🧍 **" .. Mode.WT("Player") .. ":** " .. who
	lines[#lines + 1] = ""
	lines[#lines + 1] = "**" .. Mode.WT("Stats") .. "**"
	for _, st in ipairs(stats) do
		lines[#lines + 1] = ("• %s %s: `%s`"):format(st.icon, esc(st.name), Mode.WH.commas(st.val))
	end
	lines[#lines + 1] = ""
	lines[#lines + 1] = "**" .. Mode.WT("Rare items") .. "**"
	lines[#lines + 1] = ("• Mythical 🔴: `%d`"):format(nMyth)
	lines[#lines + 1] = ("• Legendary 🌟: `%d`"):format(nLeg)
	lines[#lines + 1] = ("• Divine 🧬: `%d`"):format(nDiv)
	lines[#lines + 1] = ""
	lines[#lines + 1] = "**" .. Mode.WT("Items") .. "**"
	for _, l in ipairs(items) do lines[#lines + 1] = l end
	lines[#lines + 1] = ""
	lines[#lines + 1] = "**" .. Mode.WT("Account") .. "**"
	for _, l in ipairs(acc) do lines[#lines + 1] = l end

	local content
	local pingNow = Mode.shouldPing(lvl, special, items)
	if lvl >= 2 or pingNow then
		content = (lvl == 4 and ("🌈 " .. Mode.WT("DIVINE DROP!")) or (lvl == 3 and ("🔴 " .. Mode.WT("MYTHICAL DROP!")) or (lvl == 2 and ("🟡 " .. Mode.WT("LEGENDARY DROP!")) or ("🎁 " .. Mode.WT("DROP!"))))) .. (pingNow and " @everyone" or "")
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
	if not Mode.httpReq then
		Library:Notify({ Title = "Webhook", Description = "Executor không có request/http_request", Time = 4 })
		return
	end
	local okBuild, embed, content = pcall(Mode.buildEmbed, isTest)
	if not okBuild then
		warn("[DxZHub] Lỗi tạo nội dung webhook: " .. tostring(embed))
		Library:Notify({ Title = "Webhook", Description = "Lỗi tạo nội dung (xem F9)", Time = 4 })
		return
	end
	local ok, info = postWebhook(url, {
		username = "DxZHub",
		content = content,
		allowed_mentions = { parse = (content and pingNow) and { "everyone" } or {} },
		embeds = { embed },
	})
	if isTest or not ok then
		Library:Notify({
			Title = "Webhook",
			Description = ok and "Đã gửi" or ("Gửi lỗi [" .. tostring(Mode.httpName) .. "]: " .. tostring(info):sub(1, 90)),
			Time = ok and 4 or 8,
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
Mode.RW = { since = nil, sent = false }
Mode.rewardsReady = function(open)
	local now = os.clock()
	if not open then
		Mode.RW.since, Mode.RW.sent = nil, false
		return false
	end
	Mode.RW.since = Mode.RW.since or now
	if not tog("WebhookOn") then return true end
	if not Mode.RW.sent and now - Mode.RW.since >= 0.15 then
		Mode.RW.sent = true
		task.spawn(function() pcall(sendWebhook, false) end)
	end
	return Mode.RW.sent
end

------------------------------------------------------------------ Settings: chạy nhanh / nhảy cao / anti afk
player.Idled:Connect(function()
	if not tog("AntiAFK") then return end
	pcall(function()
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new())
	end)
end)

Mode.moveOrig = { char = nil }
RunService.Heartbeat:Connect(function()
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	if Mode.moveOrig.char ~= char then Mode.moveOrig = { char = char } end

	if tog("SpeedOn") then
		Mode.moveOrig.ws = Mode.moveOrig.ws or hum.WalkSpeed
		hum.WalkSpeed = Options.SpeedVal.Value
	elseif Mode.moveOrig.ws then
		hum.WalkSpeed = Mode.moveOrig.ws
		Mode.moveOrig.ws = nil
	end

	if tog("JumpOn") then
		Mode.moveOrig.jp = Mode.moveOrig.jp or hum.JumpPower
		hum.UseJumpPower = true
		hum.JumpPower = Options.JumpVal.Value
	elseif Mode.moveOrig.jp then
		hum.JumpPower = Mode.moveOrig.jp
		Mode.moveOrig.jp = nil
	end
end)

-- auto execute: xếp hàng script chạy lại sau teleport
Mode.reloadSelf = function()
	local f = EXEC_BODY and loadstring(EXEC_BODY)
	if not f then
		Library:Notify({ Title = "Language", Description = Mode.T("Could not reload - run the script again"), Time = 6 })
		return
	end
	task.spawn(function() task.wait(0.3) f() end)
end
player.OnTeleport:Connect(function()
	if not tog("AutoExecute") then return end
	local q = (syn and syn.queue_on_teleport) or queue_on_teleport or (fluxus and fluxus.queue_on_teleport)
	if not q then return end
	pcall(q, EXEC_BODY)
end)

------------------------------------------------------------------ chống kẹt: dừng toàn bộ chức năng rồi dịch chuyển tới titan
Mode.stuckRecoveryDone = false
-- Auto Skill replacement (Smooth Hub style): slot 1-5, Instant/Hold, configurable delay.
do
	Mode.skillKeys = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five }
	Mode.skillNextAt = { 0, 0, 0, 0, 0 }
	Mode.awakeNextAt = { 0, 0, 0, 0, 0 }

	-- Interface.HUD.Main.Top.7.Hotbar.Skill_N.Cooldown.Label: nil = không đọc được HUD, 0 = sẵn sàng, >0 = số giây còn hồi
	Mode.skillCdSeconds = function(i)
		local cur = playerGui
		for _, n in ipairs({ "Interface", "HUD", "Main", "Top", "7", "Hotbar", "Skill_" .. i, "Cooldown", "Label" }) do
			cur = cur and cur:FindFirstChild(n)
		end
		if not (cur and cur:IsA("TextLabel")) then return nil end
		local o = cur
		while o and o ~= playerGui do
			if o:IsA("GuiObject") and not o.Visible then return 0 end -- nhãn / khung cooldown đang ẩn = sẵn sàng
			o = o.Parent
		end
		local t = tostring(cur.Text or ""):gsub("<[^>]*>", "")
		local m, sec = t:match("(%d+):(%d+)")
		if m then return tonumber(m) * 60 + tonumber(sec) end
		local n = t:match("%d+%.?%d*")
		return n and tonumber(n) or 0
	end
	-- trạng thái đang dùng skill (attribute UsingSkill, thử cả Character lẫn Player)
	Mode.usingSkill = function()
		local c = player.Character
		return (c and c:GetAttribute("UsingSkill") == true) or player:GetAttribute("UsingSkill") == true
	end
	Mode.skillCdAuto = function() return Toggles.AutoSkillCdAuto == nil or Toggles.AutoSkillCdAuto.Value end
	-- cooldown đọc từ HUD chỉ khi bật "Tự chỉnh cooldown"; tắt thì nil -> luôn dùng slider
	Mode.skillCdRead = function(i) if Mode.skillCdAuto() then return Mode.skillCdSeconds(i) end return nil end
	Mode.skillReady = function(i)
		if os.clock() < Mode.skillNextAt[i] then return false end
		if not Mode.skillCdAuto() then return true end -- tin slider: hết bộ đếm là dùng
		local cd = Mode.skillCdSeconds(i)
		return cd == nil or cd <= 0.05 -- HUD báo còn hồi thì không tele, không bấm
	end
	local function pressKey(key)
		pcall(function()
			VIM:SendKeyEvent(true, key, false, game)
			task.wait(0.06)
			VIM:SendKeyEvent(false, key, false, game)
		end)
	end
	-- nút skill trên HUD: Interface.HUD.Main.Top.7.Hotbar.Skill_N.Inner.Backing.State
	local function skillBtn(i)
		local cur = playerGui
		for _, n in ipairs({ "Interface", "HUD", "Main", "Top", "7", "Hotbar", "Skill_" .. i, "Inner", "Backing", "State" }) do
			cur = cur and cur:FindFirstChild(n)
		end
		if not (cur and cur:IsA("GuiObject")) then return nil end
		local o = cur
		while o and o ~= playerGui do
			if o:IsA("GuiObject") and not o.Visible then return nil end
			if o:IsA("ScreenGui") and not o.Enabled then return nil end
			o = o.Parent
		end
		return cur.AbsoluteSize.X > 0 and cur or nil
	end
	-- dùng skill = bấm phím 1 / 2 / 3 / 4 / 5 như trên PC (không bấm nút UI)
	local function pressSkill(i)
		pressKey(Mode.skillKeys[i])
	end
	-- chờ UsingSkill true rồi tới false. keepHold: giữ nhân vật đứng yên chỗ dùng skill. Trả true nếu skill đã thật sự chạy
	local function waitSkill(i, keepHold, maxSecs)
		local t0, started = os.clock(), false
		while os.clock() - t0 < maxSecs and not Mode.dead do
			if Mode.usingSkill() then started = true
			elseif started then break
			else
				local cd = Mode.skillCdSeconds(i)
				if cd and cd > 0.05 then started = true end -- skill ngắn: bắt qua cooldown vừa nhảy lên
				if os.clock() - t0 > 1.5 then break end
			end
			if keepHold then Mode.skillHoldAt, Mode.skillTravelAt = os.clock(), os.clock() end
			task.wait(0.05)
		end
		return started
	end

	-- Colossal raid, phase 1: mọi slot skill đang bật (1-5) spam phím ngay khi vào; skill nào "dùng được" (UsingSkill = true / HUD báo hồi) thì để cooldown 80s và dừng spam skill đó;
	-- skill kia khi nào dùng được cũng 80s; hết 80s spam lại. Sang phase 2: dừng hẳn (các slot trong raid Colossal không còn tự dùng)
	Mode.colSkillNext = { 0, 0, 0, 0, 0 }
	Mode.colSkillOwns = function(i) return Mode.findColossal ~= nil and Mode.findColossal() ~= nil end -- trong raid Colossal mọi slot đang bật do luồng spam này lo
	task.spawn(function()
		while not Mode.dead do
			task.wait(0.15)
			local boss = Mode.findColossal and Mode.findColossal()
			if not boss then
				for k = 1, 5 do Mode.colSkillNext[k] = 0 end -- ván mới: spam lại từ đầu
			elseif not Mode.miniOwns and Mode.colossalPhase2Boss and Mode.colossalPhase2Boss() == nil
				and game.PlaceId ~= LOBBY_PLACE and not (rewardsUI and rewardsUI.Visible) and not (Mode.taskBusy or Mode.lootingNow)
				and not reloading and not (Mode.TH and Mode.TH.refilling) and not Mode.thunderRefill and not Mode.thunderTripBusy
				and not Mode.firingCycle and not (hrp and hrp.Parent and hrp:FindFirstChild("Cannon")) then -- skill luôn dùng lúc đã xuống pháo (State false)
				for i = 1, 5 do
					local toggle = Toggles["AutoSkill" .. i]
					if toggle and toggle.Value and os.clock() >= Mode.colSkillNext[i] then
						local cd = Mode.skillCdSeconds(i)
						if cd and cd > 0.05 then
							Mode.colSkillNext[i] = os.clock() + cd -- đang hồi sẵn (không phải do mình bấm): đợi hết rồi mới spam
						else
							Mode.skillUsing, Mode.skillUsingAt = true, os.clock()
							pcall(Mode.holdM1, false)
							pcall(setSpace, false)
							local used = false
							for _ = 1, 20 do -- spam bấm tới khi trạng thái true
								if Mode.dead or (Mode.colossalPhase2Boss and Mode.colossalPhase2Boss() ~= nil) then break end
								pressKey(Mode.skillKeys[i])
								task.wait(0.08)
								local c2 = Mode.skillCdSeconds(i)
								if Mode.usingSkill() or (c2 and c2 > 0.05) then used = true break end
							end
							if used then
								Mode.colSkillNext[i] = os.clock() + (tonumber(Config.ColossalSkillCd) or 80) -- true -> cooldown 80s, dừng spam skill này
								waitSkill(i, false, 6) -- đợi skill chạy xong rồi mới tới skill kia
							else
								Mode.colSkillNext[i] = os.clock() + 1 -- chưa dùng được: 1s sau spam tiếp ("bao giờ dùng được")
							end
							Mode.skillUsing = false
							if Mode.rehold then Mode.rehold() end
							task.wait(0.1)
						end
					end
				end
			end
		end
	end)

	task.spawn(function()
		while not Mode.dead do
			task.wait(0.2)
			-- không dùng farmHalted() vì nó gồm inCannon: skill phải dùng được cả lúc đang ngồi pháo
			local canUse = game.PlaceId ~= LOBBY_PLACE and not (rewardsUI and rewardsUI.Visible) and not (Mode.taskBusy or Mode.lootingNow)
			-- đang đi refill / thay kiếm / nạp spear: dừng auto skill (không bấm, không tele), xong mới dùng lại
			canUse = canUse and not reloading and not Mode.noClick and not (Mode.TH and Mode.TH.refilling) and not Mode.thunderRefill and not Mode.thunderTripBusy
			canUse = canUse and (not (Mode.cannonThunderPhase and Mode.cannonThunderPhase()) or (Mode.cannonResting and Mode.cannonResting())) -- Colossal phase 1 + Thunder: chỉ dùng skill lúc pháo nghỉ cooldown
			-- hết thunder spear lúc pháo nghỉ: nạp trước, skill sau (nạp xong / lỗi quá 8s thì skill dùng lại bình thường)
			if Mode.cannonThunderPhase and Mode.cannonThunderPhase() and AutoRefill and Mode.spearIndex and Mode.spearIndex() == 0
				and os.clock() - (Mode.thunderTripEndAt or -99) > 8 then canUse = false end
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			canUse = canUse and hum and hum.Health > 0 and not UIS:GetFocusedTextBox()
			if canUse then
				for i = 1, 5 do
					local toggle = Toggles["AutoSkill" .. i]
					if toggle and toggle.Value and not Mode.colSkillOwns(i) and (not Mode.inCannon or (Config.CannonSkillSlots and Config.CannonSkillSlots[i])) then
						local key = Mode.skillKeys[i]
						local typeOpt = Options["AutoSkillType" .. i]
						local tv = typeOpt and typeOpt.Value
						if tv == "Awakening" then
							-- cứ 3s bấm 1 lần; UsingSkill = true thì dừng, hết (false) thì lặp lại
							if not Mode.usingSkill() and os.clock() >= Mode.awakeNextAt[i] then
								local cd = Mode.skillCdRead(i)
								if not cd or cd <= 0.05 then pressSkill(i) end
								Mode.awakeNextAt[i] = os.clock() + 3
							end
						elseif Mode.skillReady(i) and not Mode.usingSkill() then -- UsingSkill = false mới dùng; đang hồi thì bỏ qua: không tele, không bấm
							-- dùng skill: dừng giữ space, dừng giữ click, dừng skip cho tới khi xong
							Mode.skillUsing, Mode.skillUsingAt = true, os.clock()
							pcall(Mode.holdM1, false)
							pcall(setSpace, false)
							local isArea = tv == "Area Buff" and not Mode.inCannon -- đang ngồi pháo: không tele, bấm skill tại chỗ
							local back = nil
							if isArea then
								local okGo, res = pcall(Mode.areaGo)
								if okGo then back = res end
							end
							if not isArea or back then
								if back then pcall(Mode.areaDrop) task.wait(0.25) end
								pressSkill(i)
								waitSkill(i, back ~= nil, isArea and 12 or 6) -- dùng xong (UsingSkill = false) mới quay về
								if back then pcall(Mode.areaBack, back) end
								task.wait(0.3)
								Mode.skillUsing = false
								if Mode.rehold and not Mode.inCannon then Mode.rehold() end
								-- đọc cooldown thật của skill vừa dùng rồi tự đặt bộ đếm
								local cd = Mode.skillCdRead(i)
								if cd and cd > 0.05 then
									Mode.skillNextAt[i] = os.clock() + cd
								elseif cd == nil then
									local cdOpt = Options["AutoSkillCd" .. i]
									Mode.skillNextAt[i] = os.clock() + math.clamp(tonumber(cdOpt and cdOpt.Value) or 30, 1, 600)
								else
									Mode.skillNextAt[i] = os.clock() + 3 -- HUD chưa báo hồi (skill không ăn?): nghỉ 3s rồi thử lại
								end
							end
							Mode.skillUsing = false -- (cả nhánh areaGo lỗi / không có đích) luôn trả lại input
							task.wait(0.12)
						end
					end
				end
			end
		end
		for _, key in ipairs(Mode.skillKeys) do pcall(function() VIM:SendKeyEvent(false, key, false, game) end) end
	end)
end

-- Titan ESP + distance tags (client-side only).
do
	Mode.isBossModel = function(model)
		local low = (tostring(model.Name):lower():gsub("_", " "))
		return model:GetAttribute("Shifter") ~= nil or model:GetAttribute("Boss") == true or model:GetAttribute("IsBoss") == true
			or low:find("colossal", 1, true) ~= nil or low:find("armored", 1, true) ~= nil or low:find("female", 1, true) ~= nil
			or low:find("attack titan", 1, true) ~= nil or low:find("eren", 1, true) ~= nil
	end
	Mode.trackedESP = setmetatable({}, { __mode = "k" })
	Mode.clearESP = function(model)
		local data0 = Mode.trackedESP[model]
		if data0 then
			pcall(function() if data0.highlight then data0.highlight:Destroy() end end)
			pcall(function() if data0.tag then data0.tag:Destroy() end end)
			pcall(function() if data0.box then data0.box:Destroy() end end)
			Mode.trackedESP[model] = nil
		end
	end
	task.spawn(function()
		while not Mode.dead do
			task.wait(0.35)
			local folder = workspace:FindFirstChild("Titans")
			if not folder then
				for model in pairs(Mode.trackedESP) do Mode.clearESP(model) end
				continue
			end
			local wantESP = Toggles.TitanESP and Toggles.TitanESP.Value
			local wantTag = Toggles.TitanDistance and Toggles.TitanDistance.Value
			-- boss xử trước (Roblox giới hạn số Highlight: titan con chiếm hết chỗ thì boss mất ESP)
			local models, minions = {}, {}
			local function add(m)
				if not m:IsA("Model") then return end
				if Mode.isBossModel(m) then models[#models + 1] = m else minions[#minions + 1] = m end
			end
			for _, m in ipairs(folder:GetChildren()) do add(m) end
			-- shifter nằm ngoài workspace.Titans
			for _, m in ipairs(workspace:GetChildren()) do
				if m ~= folder and m:IsA("Model") and m:FindFirstChildOfClass("Humanoid")
					and not Players:GetPlayerFromCharacter(m) and Mode.isBossModel(m) then add(m) end
			end
			local nBoss = #models
			for _, m in ipairs(minions) do models[#models + 1] = m end
			local shown, maxMinion = 0, math.max(0, 28 - nBoss)
			for _, model in ipairs(models) do
				if model:IsA("Model") then
					local root = RefillHelpers.titanRoot(model) or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
					local entry = Mode.trackedESP[model] or {}
					local isB = Mode.isBossModel(model)
					local wantH = wantESP
					if wantH and not isB then
						shown += 1
						wantH = shown <= maxMinion
					end
					-- game xoá mất thì tạo lại
					if entry.highlight and entry.highlight.Parent ~= model then pcall(function() entry.highlight:Destroy() end) entry.highlight = nil end
					if entry.tag and entry.tag.Parent ~= model then pcall(function() entry.tag:Destroy() end) entry.tag, entry.label = nil, nil end
					if entry.box and (entry.box.Parent ~= root or not root) then pcall(function() entry.box:Destroy() end) entry.box = nil end
					-- boss: thêm khung hộp xuyên tường (không phụ thuộc Highlight)
					if wantESP and isB and root and not entry.box then
						local bx = Instance.new("BoxHandleAdornment")
						bx.Name = "DxZ_BossBox"; bx.Adornee = root; bx.AlwaysOnTop = true; bx.ZIndex = 5
						bx.Size = model:GetExtentsSize(); bx.Color3 = Color3.fromRGB(255, 255, 255); bx.Transparency = 0.8; bx.Parent = root
						entry.box = bx
					elseif not wantESP and entry.box then pcall(function() entry.box:Destroy() end) entry.box = nil end
					local showTag = wantTag or (wantESP and isB) -- boss luôn có tên khi bật ESP
					local fillC = isB and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(255, 70, 50)
					local textC = isB and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(255, 190, 90)
					if wantH and not entry.highlight then
						local h = Instance.new("Highlight")
						h.Name = "DxZ_TitanESP"; h.Adornee = model; h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
						h.FillColor = fillC; h.OutlineColor = isB and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(255, 120, 60)
						h.FillTransparency = isB and 0.55 or 0.75; h.OutlineTransparency = 0; h.Parent = model -- viền sáng đặc, không mờ
						entry.highlight = h
					elseif not wantH and entry.highlight then pcall(function() entry.highlight:Destroy() end) entry.highlight = nil end
					if showTag and root and not entry.tag then
						local bb = Instance.new("BillboardGui")
						bb.Name = "DxZ_TitanDistance"; bb.Adornee = root; bb.AlwaysOnTop = true; bb.Size = UDim2.fromOffset(220, 26); bb.StudsOffset = Vector3.new(0, 5, 0); bb.Parent = model
						local label = Instance.new("TextLabel")
						label.BackgroundTransparency = 1; label.Size = UDim2.fromScale(1, 1); label.Font = Enum.Font.GothamBold; label.TextSize = 14
						label.TextWrapped = false; label.RichText = false; label.TextColor3 = textC
						label.TextStrokeTransparency = 1
						local glow = Instance.new("UIStroke") -- viền phát sáng quanh chữ
						glow.Color = textC; glow.Thickness = isB and 2.5 or 2; glow.Transparency = isB and 0.35 or 0.5
						glow.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual; glow.Parent = label
						label.Parent = bb
						entry.tag = bb; entry.label = label
					elseif not showTag and entry.tag then pcall(function() entry.tag:Destroy() end) entry.tag = nil entry.label = nil end
					if entry.label and root and hrp then
						-- Titan con: "Titan"; Boss: tên boss. Bỏ mọi ký tự lạ ngoài ASCII (nguyên nhân icon mặt đen/trắng cuối tên)
						local nm = "Titan"
						if isB then
							nm = tostring(model.Name):gsub("[^\32-\126]", ""):gsub("^%s+", ""):gsub("%s+$", "")
							if nm == "" then nm = "Boss" end
						end
						entry.label.Text = nm .. " | " .. math.floor((root.Position - hrp.Position).Magnitude) .. "m"
					end
Mode.trackedESP[model] = entry
				end
			end
			for model in pairs(Mode.trackedESP) do if not model.Parent then Mode.clearESP(model) end end
		end
		for model in pairs(Mode.trackedESP) do Mode.clearESP(model) end
	end)
end

-- Fix Lag: giảm chất lượng và tắt PostEffect, khôi phục trạng thái cũ khi tắt.
do
	Mode.fixLagSaved = { quality = nil, shadows = nil, decoration = nil, effects = setmetatable({}, { __mode = "k" }) }
	Mode.fixLagApplied = false
	Mode.applyFixLag = function(on)
		if on == Mode.fixLagApplied then return end
		Mode.fixLagApplied = on
		pcall(function()
			local lighting = game:GetService("Lighting")
			if on then
				pcall(function() Mode.fixLagSaved.quality = settings().Rendering.QualityLevel; settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
				Mode.fixLagSaved.shadows = lighting.GlobalShadows; lighting.GlobalShadows = false
				pcall(function() Mode.fixLagSaved.decoration = workspace.Terrain.Decoration; workspace.Terrain.Decoration = false end)
				for _, fx in ipairs(lighting:GetChildren()) do if fx:IsA("PostEffect") then Mode.fixLagSaved.effects[fx] = fx.Enabled; fx.Enabled = false end end
			else
				if Mode.fixLagSaved.quality then pcall(function() settings().Rendering.QualityLevel = Mode.fixLagSaved.quality end) end
				if Mode.fixLagSaved.shadows ~= nil then lighting.GlobalShadows = Mode.fixLagSaved.shadows end
				if Mode.fixLagSaved.decoration ~= nil then pcall(function() workspace.Terrain.Decoration = Mode.fixLagSaved.decoration end) end
				for fx, was in pairs(Mode.fixLagSaved.effects) do if fx and fx.Parent then pcall(function() fx.Enabled = was end) end end
			end
		end)
	end
	Toggles.FixLag:OnChanged(function() Mode.applyFixLag(Toggles.FixLag.Value) end)
	Library:OnUnload(function() Mode.applyFixLag(false) end)
end

-- Chống kẹt: chỉ đặt lại mục tiêu / điểm neo, KHÔNG tắt chức năng nào
Mode.softUnstick = function()
	currentTarget, engagedSince = nil, nil
	Mode.farmOrbit, Mode.idleY, Mode.oldAnchorXZ, Mode.gatherSet = nil, nil, nil, nil
	for _, info in pairs(data) do info.skipUntil = nil end
	pcall(Mode.rehold)
	Library:Notify({ Title = "Chống kẹt", Description = "Đã đặt lại mục tiêu, farm tiếp", Time = 4 })
end

Mode.watchdogTick = function(rewardsOpen)
	local idle = reloading or Mode.farmHalted() or Recovery.Blocked or rewardsOpen or not AutoFarm
		or TitanInfo.bosses > 0 -- đánh boss lâu không có kill là bình thường
	if idle or not (Toggles.Watchdog and Toggles.Watchdog.Value) then
		Stats.LastKillAt = os.clock()
		return
	end
	local limit = math.clamp(tonumber(Options.NoKillSeconds.Value) or 60, 1, 300)
	if os.clock() - Stats.LastKillAt >= limit then
		Stats.LastKillAt = os.clock()
		Mode.softUnstick()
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
			if (AutoReload or AutoRefill) and AutoFarm and not rewardsOpen and not Mode.thunderOn() and not Mode.farmHalted() then
				supplyTick()
			end
			Mode.watchdogTick(rewardsOpen)

		end)
		if not ok then
			warn("[AutoFarm] Lỗi trong vòng lặp: " .. tostring(err))
			reloading = false
			if hrp then hrp.Anchored = false end
		end
		task.wait(0.1)
	end
end)

------------------------------------------------------------------ bấm nút bằng UI (dùng cho rương)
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
			-- tìm lại UI thưởng ngay khi chưa có
			if not rewardsUI or not rewardsUI.Parent then
				refreshUI()
			end

			skipTick() -- thấy nút Skip / Bỏ qua là bấm E ngay

			if not rewardsUI then return end
			if not rewardsUI.Visible then
				once = false
				rwSeenAt = nil
				Mode.matchCounted = false
				return
			end
			rwSeenAt = rwSeenAt or os.clock()
			if not Mode.matchCounted then -- mỗi màn thưởng đếm đúng 1 lần
				Mode.matchCounted = true
				Mode.countMatch()
				local gold0 = Mode.SessionLoot and tonumber(Mode.SessionLoot.gold) or 0
				if Mode.recordSessionLoot then pcall(Mode.recordSessionLoot) end
				local goldGained = (Mode.SessionLoot and tonumber(Mode.SessionLoot.gold) or 0) - gold0
				if Mode.statsAfterStage then pcall(Mode.statsAfterStage, goldGained) end
				if Mode.onRewards then pcall(Mode.onRewards) end
			end
			-- Kaitun: đủ N trận thì thoát về lobby (không Retry nữa); sang lobby thì bộ đếm tự về 0
			if Mode.goLobby and not Library.IntroBusy and Toggles.KaitunToggle and Toggles.KaitunToggle.Value and not once and not Mode.paused and not Mode.chestBusy and Mode.rewardsReady(true) then
				once = true
				setSpace(false)
				currentTarget = nil
				print(("[DxZ] Kaitun đủ %d trận -> về lobby"):format(Mode.matchCount))
				task.spawn(function()
					while game.PlaceId ~= LOBBY_PLACE and not Mode.dead do
						pcall(Mode.returnLobby)
						task.wait(8)
					end
				end)
			end
			if AutoRetry and not Library.IntroBusy and not once and not Mode.noRetry and not Mode.paused and not Mode.chestBusy and Mode.rewardsReady(true) then
				once = true
				print(("[DxZ Retry] remote Retry Add: màn thưởng hiện cách đây %.2fs | loại ván: %s"):format(
					os.clock() - rwSeenAt, tostring(getMatchType and getMatchType() or "?")))
				setSpace(false)
				currentTarget = nil
				gatherPoint, gatherXZ = nil, nil
				missionLabel = nil
				Progress.cur, Progress.max = nil, nil
				-- Retry bằng remote (như bản Roll): chỉ GET Functions Retry Add, KHÔNG gửi Teleport
				-- gửi lại mỗi 1.5s tới khi màn thưởng biến mất (tối đa 25s)
				task.spawn(function()
					local tStart = os.clock()
					while rewardsUI and rewardsUI.Parent and rewardsUI.Visible and os.clock() - tStart < 25 and getRemote and AutoRetry do
						task.spawn(function()
							local ok, res = pcall(function() return getRemote:InvokeServer("Functions", "Retry", "Add") end)
							if not Mode.retryLogged then Mode.retryLogged = true; print("[DxZ Retry] Retry Add ->", ok, res) end
						end)
						local t0 = os.clock()
						while os.clock() - t0 < 1.5 and rewardsUI and rewardsUI.Visible and AutoRetry do task.wait(0.05) end
					end
					once = false -- màn thưởng vẫn còn thì thử lại
				end)
			end
		end)
	end
end)

------------------------------------------------------------------ auto mở rương: nhớ rương đã mở trong file, chưa đủ thì bấm tiếp, Finish xong thì xoá file
;(function()
	local CHEST_FILE = "DxZHub_chests_" .. tostring(player.Name):gsub("[^%w_]", "_") .. ".txt"
	local opened, pressed, at, gaveUp = {}, {}, {}, {}
	local prog, act, lastOpen, finishAt, finishPressed, wasOpen, premSnap = os.clock(), 0, 0, nil, false, false, nil
	local lastP = {}
	local function cbtn(n) return findPath(playerGui, { "Interface", "Chests", n }) end
	local function shownB(b) return b and b.Parent and isShown(b) end
	local function press(b) pcall(Chest.uiPress, b, "fire") end
	local function saveFile()
		pcall(function()
			if not writefile then return end
			local t = {}
			for k in pairs(opened) do t[#t + 1] = k end
			writefile(CHEST_FILE, table.concat(t, ",") .. "|" .. os.time())
		end)
	end
	local function clearAll()
		opened, pressed, at, lastP, premSnap, finishAt, finishPressed, lastOpen, gaveUp = {}, {}, {}, {}, nil, nil, false, 0, {}
		pcall(function() if delfile and isfile and isfile(CHEST_FILE) then delfile(CHEST_FILE) elseif writefile then writefile(CHEST_FILE, "") end end)
	end
	-- đọc file còn sót (quá 10 phút thì bỏ)
	pcall(function()
		if isfile and readfile and isfile(CHEST_FILE) then
			local list, ts = tostring(readfile(CHEST_FILE)):match("^(.-)|(%d+)$")
			if list and ts and os.time() - tonumber(ts) < 600 then
				for n in list:gmatch("[^,]+") do opened[n] = true end
			else
				clearAll()
			end
		end
	end)
	-- thông báo thiếu key: chữ có "key" nằm ngoài bảng Chests
	local function keyLabels()
		local set = {}
		local ui = playerGui:FindFirstChild("Interface")
		local ch = ui and ui:FindFirstChild("Chests")
		if not ui then return set end
		for _, o in ipairs(ui:GetDescendants()) do
			if o:IsA("TextLabel") and not (ch and o:IsDescendantOf(ch)) and isShown(o) then
				local t = tostring(o.Text):lower()
				if t:find("key", 1, true) and (t:find("enough", 1, true) or t:find("need", 1, true) or t:find("require", 1, true) or t:find("not ", 1, true) or t:find("no ", 1, true) or t:find("thiếu", 1, true) or t:find("không đủ", 1, true) or t:find("are", 1, true)) then
					set[o] = true
				end
			end
		end
		return set
	end
	task.spawn(function()
		while task.wait(0.1) do
			pcall(function()
				local now = os.clock()
				local ch = findPath(playerGui, { "Interface", "Chests" })
				local open = ch and isShown(ch) and true or false
				local on = tog("AutoChest")
				local pick = (Options.ChestPick and Options.ChestPick.Value) or {}
				local order = {}
				if pick.Free then order[#order + 1] = "Free" end
				if pick.Premium then order[#order + 1] = "Premium" end
				local anyState = next(opened) ~= nil or next(pressed) ~= nil
				Mode.chestBusy = on and (open or (anyState and not finishPressed and now - act < 12)) or false
				if not on then return end
				-- Finish đã bấm và bảng đã đóng: xoá file, xong một lượt rương
				if finishPressed then
					if not open then clearAll() end
					return
				end
				if open and not wasOpen then prog = now end
				wasOpen = open
				-- rương đã bấm mà nút mất (hoặc cả bảng ẩn khi chạy animation) -> ghi vào file là đã mở
				for _, name in ipairs(order) do
					if pressed[name] and not opened[name] and not shownB(cbtn(name)) then
						opened[name] = true
						act, prog, lastOpen = now, now, now
						saveFile()
					end
				end
				if not open then return end
				-- bấm tiếp rương nào chưa mở (quét liên tục)
				for _, name in ipairs(order) do
					if not opened[name] then
						local b = cbtn(name)
						if shownB(b) then
							if not pressed[name] then
								pressed[name], at[name] = true, now
								if name == "Premium" then premSnap = keyLabels() end
							end
							prog, act = now, now
							if now - (lastP[name] or 0) >= (name == "Premium" and 0.5 or 0.4) then
								lastP[name] = now
								press(b)
							end
							local skip = name == "Premium" and now - at[name] > 8 -- Premium bấm mãi không mất nút (hết key); Free thì cứ bấm tiếp
							if name == "Premium" and premSnap then
								for o in pairs(keyLabels()) do
									if not premSnap[o] then skip, finishAt = true, now + 0.2 end -- thiếu key -> Finish luôn
								end
							end
							if skip then opened[name], gaveUp[name] = true, true; lastOpen = now; saveFile() else return end
						elseif now - prog > 15 then
							opened[name] = true -- không thấy nút quá 15s (đã mở từ trước?): bỏ qua
							lastOpen = now
							saveFile()
						else
							return -- chờ nút hiện
						end
					end
				end
				-- đủ rương: đợi 2s (Auto Skip bỏ animation) rồi Finish
				local still = false
				for _, name in ipairs(order) do if not gaveUp[name] and shownB(cbtn(name)) then still = true end end
				if still then return end -- còn nút mở rương: chưa Finish
				local fa = finishAt or (lastOpen + 2)
				if now >= fa then
					local fb = cbtn("Finish")
					if shownB(fb) and now - (lastP.Finish or 0) >= 0.5 then
						lastP.Finish = now
						press(fb)
						finishPressed = true
					end
				end
			end)
		end
	end)
end)()


------------------------------------------------------------------ Auto Thunder Spear (3 bước: Forest -> Outskirts -> Utgard)
task.spawn(function()
local TS_FILE = "DxZThunder_" .. tostring(player.Name):gsub("[^%w_]", "_") .. ".txt"
local PLAN = {
	[1] = { map = "Giant Forest", obj = "Skirmish", mods = { Simple = true, Boring = true } },
	[2] = { map = "Outskirts", obj = "Skirmish", mods = { Simple = true, Boring = true } },
	[3] = { map = "Utgard", obj = "Skirmish", mods = {}, allMods = true }, -- Utgard: bật full mod (nút All Modifiers)
}
local TS_DIFF = "Aberrant" -- Auto Quests Thunder Spear luôn tạo map Aberrant, không Freedom / bậc khác
local ZONE_SECS, ZONE_HEIGHT, ZONE_RADIUS, ZONE_SPEED, ATK_RANGE, NEED_MISSIONS = 25, 100, 40, 200, 500, 3
local CRATES_NEED = 3

local TS = { stage = 1, n = 0, on = false }
local function tsLoad()
	pcall(function()
		if isfile and readfile and isfile(TS_FILE) then
			local st, n, on = tostring(readfile(TS_FILE)):match("^(%d+)|(%d+)|(%d)")
			if st then TS.stage, TS.n, TS.on = tonumber(st), tonumber(n), on == "1" end
		end
	end)
end
local function tsSave()
	pcall(function() if writefile then writefile(TS_FILE, ("%d|%d|%d"):format(TS.stage, TS.n, TS.on and 1 or 0)) end end)
end
tsLoad()

local ENTRY_PLACE_TS = 13379208636
local G = Mode.UtilGroup
local statusL = G:AddLabel("Tắt", true)
local function status(t) pcall(function() statusL:SetText(t) end) end
local runId = 0
local leaving = false
G:AddToggle("AutoThunder", { Text = Mode.T("Auto Thunder Spear Quests"), Default = TS.on, Tooltip = "Cần Prestige 1 và Rank A- trở lên", Callback = function(v)
	if v and Mode.thunderEligible then
		local okE, whyE = Mode.thunderEligible()
		if not okE then
			Library:Notify({ Title = "Thunder Spear", Description = whyE or Mode.T("Requires Prestige ≥ 1 and Rank ≥ A-"), Time = 7 })
			TS.on = false
			task.defer(function() pcall(function() Toggles.AutoThunder:SetValue(false) end) end)
			return
		end
	end
	TS.on = v
	runId += 1
	leaving = false
	if v and TS.stage >= 4 then TS.stage, TS.n = 1, 0 end
	if not v then Mode.noRetry = false end
	tsSave()
end })
G:AddButton({ Text = "Về bước 1", Func = function() TS.stage, TS.n = 1, 0 runId += 1 leaving = false tsSave() status("Đã reset về bước 1") end })

local function setTog(n, v) pcall(function() Toggles[n]:SetValue(v) end) end
local function setOpt(n, v) pcall(function() Options[n]:SetValue(v) end) end
local function alive(id) return TS.on and runId == id and not leaving end
local function myHrp() return player.Character and player.Character:FindFirstChild("HumanoidRootPart") end

local function finishStage(nextStage)
	if leaving then return end
	leaving = true
	Mode.noRetry = true
	TS.stage = nextStage
	if nextStage == 4 then
		TS.on = false
		setTog("AutoThunder", false) -- callback chạy: on=false
		setTog("AutoStartToggle", false)
		setTog("AutoMods", false)
		Mode.noRetry = false
	end
	TS.n = (nextStage == 3) and 0 or TS.n
	tsSave()
	status(nextStage == 4 and "Xong 3 màn Utgard - đã tắt" or ("Xong bước, về lobby -> bước " .. nextStage))
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < 4 and not Mode.rewardsReady(true) do task.wait(0.2) end
		setSpace(false)
		while game.PlaceId ~= LOBBY_PLACE do
			pcall(Mode.returnLobby)
			task.wait(8)
		end
		if Toggles.KaitunToggle and Toggles.KaitunToggle.Value and nextStage == 4 then -- xong cả 3 bước mới trả về Freedom; giữa các bước vẫn Aberrant
			task.wait(3)
			pcall(function() Options.StartType:SetValue("Missions") end)
			pcall(function() Options.MissionObj:SetValue("Skirmish") end)
			pcall(function() Options.MissionDiff:SetValue("Freedom") end)
			pcall(function() Toggles.AutoStartToggle:SetValue(true) end)
			if Mode.KaitunStatus then Mode.KaitunStatus("Thunder Spear quest complete - resumed mission farming") end
		end
	end)
end

-- khi màn thưởng hiện (hook trong vòng Retry/Skip)
Mode.onRewards = function()
	if not TS.on or leaving or game.PlaceId == LOBBY_PLACE then return end
	if TS.stage == 3 then
		TS.n += 1
		tsSave()
		status(("Utgard: %d/%d màn"):format(TS.n, NEED_MISSIONS))
		if TS.n >= NEED_MISSIONS then Mode.noRetry = true finishStage(4) end
	elseif TS.stage == 1 or TS.stage == 2 then
		finishStage(TS.stage + 1)
	end
end

-- chém titan lại gần bằng remote (tầm ATK_RANGE)
local guardOn = false
task.spawn(function()
	while true do
		task.wait(0.25)
		local h = myHrp()
		local folder = workspace:FindFirstChild("Titans")
		if guardOn and h and folder and postRemote then
			local list = {}
			for _, t in ipairs(folder:GetChildren()) do
				if t:GetAttribute("Dead") ~= true then
					local hb = t:FindFirstChild("Hitboxes")
					local hit = hb and hb:FindFirstChild("Hit")
					local nape = hit and hit:FindFirstChild("Nape")
					if nape then
						local d = (nape.Position - h.Position).Magnitude
						if d <= ATK_RANGE then list[#list + 1] = { n = nape, d = d } end
					end
				end
			end
			if #list > 0 then
				table.sort(list, function(a, b) return a.d < b.d end)
				pcall(function()
					postRemote:FireServer("Attacks", "Slash", true)
					task.wait(0.03)
					for i = 1, math.min(#list, 9) do
						postRemote:FireServer("Hitboxes", "Register", list[i].n, 200 + math.random() * 40, 0.25 + math.random() * 0.4)
					end
					task.wait(0.12)
					postRemote:FireServer("Attacks", "Slash", false)
				end)
			end
		end
	end
end)

local function noclipConn()
	return RunService.Stepped:Connect(function()
		local ch = player.Character
		if ch then for _, p in ipairs(ch:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false end end end
	end)
end
local function touch(h, part)
	if firetouchinterest and h and part then pcall(function() firetouchinterest(h, part, 0) firetouchinterest(h, part, 1) end) end
end
local function tapE()
	pcall(function() VIM:SendKeyEvent(true, Enum.KeyCode.E, false, game) task.wait(0.35) VIM:SendKeyEvent(false, Enum.KeyCode.E, false, game) end)
end

-- thanh máu "MISSING SUPPLIES"
local function visibleDeep(g)
	local o = g
	while o and o ~= game do
		if o:IsA("GuiObject") and not o.Visible then return false end
		if o:IsA("ScreenGui") and not o.Enabled then return false end
		o = o.Parent
	end
	return true
end
local barLabel, barScan = nil, 0
local function barVisible()
	if barLabel and barLabel.Parent and visibleDeep(barLabel) then return true end
	barLabel = nil
	if os.clock() - barScan < 1 then return false end
	barScan = os.clock()
	for _, g in ipairs(player.PlayerGui:GetDescendants()) do
		if g:IsA("TextLabel") and g.Text ~= "" and g.Text:lower():find("missing supplies", 1, true) and visibleDeep(g) then
			barLabel = g
			return true
		end
	end
	return false
end

-- bước 1: Forest - nhặt 3 crate đưa về Supplies_Circle, thấy thanh máu thì bật farm chém titan
local function stage1(id)
	local conn = noclipConn()
	guardOn = true
	setTog("AutoFarmToggle", false)
	Mode.noRetry = true
	local ignore, delivered = {}, 0
	while alive(id) and delivered < CRATES_NEED do
		status(("Forest: crate %d/%d"):format(delivered, CRATES_NEED))
		local crate
		for _, o in ipairs(workspace:GetDescendants()) do
			if o:IsA("Model") and o.Name:match("^ThunderSpear_Supplies") and not ignore[o] and o:FindFirstChild("Hitbox") then
				local h = myHrp()
				if not crate or (h and (o.Hitbox.Position - h.Position).Magnitude < (crate.Hitbox.Position - h.Position).Magnitude) then crate = o end
			end
		end
		local circle
		for _, o in ipairs(workspace:GetDescendants()) do
			if o.Name == "Supplies_Circle" then circle = o:FindFirstChild("Hitbox") if circle then break end end
		end
		local h = myHrp()
		if crate and circle and h then
			local hb = crate.Hitbox
			-- tele tới crate, đứng đó tối thiểu 0.75s (chạm + bấm E) rồi tele tới chỗ để crate, đứng tối thiểu 0.75s
			h = myHrp()
			if h and alive(id) and crate.Parent then
				h.AssemblyLinearVelocity = Vector3.zero
				h.CFrame = CFrame.new(hb.Position + Vector3.new(0, 3, 0))
				local t1 = os.clock()
				touch(h, hb)
				task.wait(0.25)
				tapE()
				while os.clock() - t1 < 0.8 do task.wait(0.05) end
			end
			h = myHrp()
			if h and alive(id) then
				h.AssemblyLinearVelocity = Vector3.zero
				h.CFrame = CFrame.new(circle.Position + Vector3.new(0, 3, 0)) -- đưa về đúng chỗ
				local t2 = os.clock()
				touch(h, circle)
				while os.clock() - t2 < 0.8 do task.wait(0.05) end
			end
			ignore[crate] = true
			delivered += 1
		else
			task.wait(1)
		end
	end
	-- đủ crate: chờ thanh máu
	local t0 = os.clock()
	while alive(id) and not barVisible() and os.clock() - t0 < 120 do
		status("Forest: chờ thanh máu")
		guardOn = true
		task.wait(0.5)
	end
	conn:Disconnect()
	if not alive(id) then return end
	guardOn = false
	status("Forest: farm chém titan")
	setTog("AutoFarmToggle", true) -- farm của script bay lên chém
	local seen, goneAt = barVisible(), nil
	while alive(id) do
		task.wait(0.5)
		if barVisible() then seen, goneAt = true, nil
		elseif seen then
			goneAt = goneAt or os.clock()
			if os.clock() - goneAt > 5 then break end
		end
	end
	if alive(id) then finishStage(2) end
end

-- bước 2: Outskirts - 3 vùng, mỗi vùng ZONE_SECS giây (cao 100, bay vòng, click, chém titan gần)
local function zonesList()
	local out, seenZ = {}, {}
	for _, o in ipairs(workspace:GetDescendants()) do
		if o:IsA("BasePart") and o.Name == "Hitbox" and o.Parent and (o.Parent.Name == "Circle" or o.Parent.Name:find("_Circle$")) and not seenZ[o] then
			seenZ[o] = true
			out[#out + 1] = o
		end
	end
	table.sort(out, function(a, b) return (a.Parent.Parent and a.Parent.Parent.Name or "") < (b.Parent.Parent and b.Parent.Parent.Name or "") end)
	return out
end
local function stage2(id)
	local conn = noclipConn()
	setTog("AutoFarmToggle", false)
	Mode.noRetry = true
	guardOn = true
	local visited, done = {}, 0
	local waitT = os.clock()
	while alive(id) and done < 3 do
		local z
		for _, c in ipairs(zonesList()) do if not visited[c] then z = c break end end
		if not z then
			status("Outskirts: đang tìm vùng")
			if os.clock() - waitT > 120 then break end
			task.wait(1)
		else
			visited[z] = true
			status(("Outskirts: vùng %d/3"):format(done + 1))
			local h = myHrp()
			if h then
				h.AssemblyLinearVelocity = Vector3.zero
				h.CFrame = CFrame.new(z.Position + Vector3.new(ZONE_RADIUS, ZONE_HEIGHT, 0))
			end
			setSpace(true)
			local t0, ang, lastC = os.clock(), 0, 0
			while alive(id) and os.clock() - t0 < ZONE_SECS do
				local dt = RunService.Heartbeat:Wait()
				h = myHrp()
				if not h then break end
				if not z.Parent then break end
				local c = z.Position + Vector3.new(0, ZONE_HEIGHT, 0)
				ang += ZONE_SPEED / ZONE_RADIUS * dt
				local want = c + Vector3.new(math.cos(ang), 0, -math.sin(ang)) * ZONE_RADIUS
				local v = Vector3.new(math.sin(ang), 0, math.cos(ang)) * ZONE_SPEED + (want - h.Position) * 8
				if v.Magnitude > ZONE_SPEED * 1.5 then v = v.Unit * ZONE_SPEED * 1.5 end
				h.AssemblyLinearVelocity = v
				touch(h, z)
				if os.clock() - lastC > 0.1 then lastC = os.clock() pcall(click) end
			end
			setSpace(false)
			if alive(id) then done += 1 end
		end
	end
	conn:Disconnect()
	if not alive(id) then return end
	guardOn = false
	status("Outskirts: 3/3 xong, farm tới hết màn")
	setTog("AutoFarmToggle", true) -- bật farm của script; hết màn -> onRewards chuyển bước 3
end

local function stage3(id)
	guardOn = false
	Mode.noRetry = false
	setTog("AutoFarmToggle", true)
	setTog("AutoRetryToggle", true)
	status(("Utgard: %d/%d màn"):format(TS.n, NEED_MISSIONS))
end

local function applyPlan(stage)
	local p = PLAN[stage]
	if not p then return end
	setOpt("StartType", "Missions")
	setOpt("MissionMap", p.map)
	task.wait(0.4)
	setOpt("MissionObj", p.obj)
	setOpt("MissionDiff", TS_DIFF)
	setTog("AutoMods", true)
	setTog("AllMods", p.allMods == true)
	setOpt("ModPick", p.mods)
	setTog("AutoStartToggle", true)
end

-- vòng chính
task.spawn(function()
	task.wait(1) -- chờ config autoload xong
	local startedFor, lobbyAt = nil, 0
	while true do
		task.wait(1)
		if not TS.on then
			startedFor = nil
		elseif TS.stage >= 4 then
			TS.on = false
			setTog("AutoThunder", false)
		elseif game.PlaceId == LOBBY_PLACE then
			Mode.noRetry = false
			startedFor = nil
			leaving = false
			if os.clock() - lobbyAt > 10 then
				lobbyAt = os.clock()
				status("Lobby: tạo map bước " .. TS.stage)
				pcall(applyPlan, TS.stage)
			end
		elseif game.PlaceId ~= ENTRY_PLACE_TS and workspace:FindFirstChild("Titans") and myHrp() and not leaving then
			local key = TS.stage .. ":" .. runId
			if startedFor ~= key then
				startedFor = key
				local id = runId
				task.spawn(function()
					task.wait(2)
					if not alive(id) then return end
					local ok, err = pcall(function()
						if TS.stage == 1 then stage1(id) elseif TS.stage == 2 then stage2(id) elseif TS.stage == 3 then stage3(id) end
					end)
					if not ok then warn("[ThunderSpear] lỗi:", err) end
				end)
			end
		end
	end
end)
end) -- Auto Thunder Spear worker

------------------------------------------------------------------ [UI v4] thống kê tài khoản + điều kiện Auto Quests Thunder Spear
do
	local RANKS = { "F", "E", "D-", "D", "D+", "C-", "C", "C+", "B-", "B", "B+", "A-", "A", "A+", "S-", "S", "S+", "SS", "SSS" }
	local function rankIndex(r)
		r = tostring(r or ""):upper():gsub("%s", "")
		for i, v in ipairs(RANKS) do if v == r then return i end end
		return nil
	end
	local function walk(t, fn, path, depth)
		depth = depth or 0
		if type(t) ~= "table" or depth > 5 then return end
		for k, v in pairs(t) do
			local p = (path and (path .. ".") or "") .. tostring(k)
			if fn(tostring(k), v, p) then return v, p end
			if type(v) == "table" then
				local rv, rp = walk(v, fn, p, depth + 1)
				if rv ~= nil then return rv, rp end
			end
		end
	end
	local function findNum(t, pats)
		local found
		walk(t, function(k, v)
			if type(v) == "number" then
				local low = k:lower()
				for _, p in ipairs(pats) do
					if low:find(p, 1, true) then found = v return true end
				end
			end
		end)
		return found
	end
	local function findStr(t, pats)
		local found
		walk(t, function(k, v)
			if type(v) == "string" then
				local low = k:lower()
				for _, p in ipairs(pats) do
					if low:find(p, 1, true) then found = v return true end
				end
			end
		end)
		return found
	end
	local function countMythicPerks(sd)
		local rarity = Mode.WH and Mode.WH.perkRarity
		if not rarity then return nil end
		local total, seen = 0, false
		walk(sd, function(k, v)
			if k:lower():find("perk", 1, true) and type(v) == "table" then
				seen = true
				for kk, vv in pairs(v) do
					if type(vv) == "string" and rarity[vv] == "Mythical" then total += 1
					elseif type(kk) == "string" and rarity[kk] == "Mythical" then total += (type(vv) == "number" and vv or 1) end
				end
				return true
			end
		end)
		return seen and total or nil
	end

	Mode.account = function(force)
		local c = Mode._acc
		if c and not force and os.clock() - c.t < 20 then return c.sd end
		local sd, raw
		if getRemote then
			local ok, d = pcall(function() return getRemote:InvokeServer("Data", "Copy") end)
			if ok and type(d) == "table" then
				raw = d
				if type(d.Slots) == "table" then sd = d.Slots[player:GetAttribute("Slot") or d.Current_Slot] end
			end
		end
		Mode._acc = { t = os.clock(), sd = sd, raw = raw }
		return sd
	end
	Mode.dumpAccount = function()
		local sd = Mode.account(true)
		if not sd then
			Library:Notify({ Title = "Dump", Description = "Không đọc được dữ liệu tài khoản", Time = 5 })
			return
		end
		local lines = {}
		walk(sd, function(k, v, p)
			if type(v) ~= "table" then lines[#lines + 1] = p .. " = " .. tostring(v) end
			return false
		end)
		table.sort(lines)
		local text = table.concat(lines, "\n")
		local copied = false
		if typeof(setclipboard) == "function" then copied = pcall(setclipboard, text) end
		print("[DxZHub] Account dump:\n" .. text)
		Library:Notify({ Title = "Dump", Description = copied and "Đã copy" or "Xem trong F9", Time = 4 })
	end
	Mode.thunderEligible = function()
		local sd = Mode.account(true)
		if not sd then return true end -- không đọc được dữ liệu thì không chặn
		local prestige = findNum(sd.Progression or sd, { "prestige" })
		local rank = findStr(sd, { "rank" })
		if prestige and prestige < 1 then return false, Mode.T("Requires Prestige ≥ 1 and Rank ≥ A-") end
		local ri, need = rankIndex(rank), rankIndex("A-")
		if ri and need and ri < need then return false, Mode.T("Requires Prestige ≥ 1 and Rank ≥ A-") end
		return true
	end

	local function setStat(key, val)
		local lab = Mode.StatLabels and Mode.StatLabels[key]
		if lab then pcall(function() lab:SetText(Mode.T(key) .. ": " .. tostring(val == nil and "?" or val)) end) end
	end
	-- AOTRFree/Smooth Hub đọc Level + Prestige từ Player Attributes và tiền từ HUD.
	-- Data Copy có thể trả về nil hoặc đổi schema, nên không để toàn bộ bảng stats bị kẹt ở '?'.
	local function parseAmount(v)
		if v == nil then return nil end
		local n, suffix = tostring(v):gsub(",", ""):gsub("%s", ""):match("^([%d%.]+)([KkMmBb]?)$")
		n = tonumber(n)
		if not n then return nil end
		suffix = (suffix or ""):lower()
		local mult = { k = 1e3, m = 1e6, b = 1e9 }
		return math.floor(n * (mult[suffix] or 1) + 0.5)
	end
	local function readGuiAmount(path)
		local cur = playerGui
		for part in tostring(path):gmatch("[^%.]+") do cur = cur and cur:FindFirstChild(part) end
		if cur and (cur:IsA("TextLabel") or cur:IsA("TextButton") or cur:IsA("TextBox")) then
			return parseAmount(cur.Text)
		end
	end
	local function attrNumber(...)
		for i = 1, select("#", ...) do
			local v = tonumber(player:GetAttribute(select(i, ...)))
			if v ~= nil then return v end
		end
	end
	;(function() -- bọc trong hàm riêng: biến local mới không cộng vào chunk chính
	-- ===== Lưu thống kê tài khoản ra file (kèm tên) =====
	-- Lobby: quét thật rồi ghi file. Trong Mission / Raid / Wave: đọc file ra hiện luôn, KHÔNG quét lại.
	-- Xong màn (có cộng vàng) mới quét lại giống webhook rồi ghi đè file.
	local STAT_KEYS = { "Level", "Prestige", "Gold", "Gems", "Rank", "Streak" }
	local STAT_FILE = "DxZHub/stats_" .. tostring(player.Name):gsub("[^%w_%-]", "_") .. ".json"
	local inLobby = game.PlaceId == LOBBY_PLACE
	Mode.cachedStats = nil
	local function saveStats(t)
		pcall(function()
			if Mode.inWave() then return end -- Wave có bảng riêng, không ghi đè file lobby
			if not writefile then return end
			if makefolder and isfolder and not isfolder("DxZHub") then makefolder("DxZHub") end
			local out = { name = player.Name, userId = player.UserId, savedAt = os.time(), place = inLobby and "lobby" or "match" }
			for _, k in ipairs(STAT_KEYS) do out[k] = t[k] end
			writefile(STAT_FILE, HttpService:JSONEncode(out))
		end)
	end
	local function loadStats()
		local ok, t = pcall(function()
			if not (isfile and readfile and isfile(STAT_FILE)) then return nil end
			local d = HttpService:JSONDecode(readfile(STAT_FILE))
			if type(d) == "table" and d.name == player.Name then return d end
		end)
		return ok and t or nil
	end
	local function showStats(t)
		if not t or Mode.inWave() then return end
		setStat("Level", t.Level)
		setStat("Prestige", t.Prestige)
		setStat("Gold", t.Gold and Mode.WH.commas(t.Gold) or nil)
		setStat("Gems", t.Gems and Mode.WH.commas(t.Gems) or nil)
		setStat("Streak", t.Streak)
		setStat("Rank", t.Rank)
	end
	-- quét thật (remote Data/Copy + HUD). Trong ván ưu tiên dữ liệu server, ở lobby ưu tiên số trên HUD.
	local function readLive(force)
		local sd = Mode.account(force)
		local cur = sd and type(sd.Currency) == "table" and sd.Currency or {}
		local prog = sd and type(sd.Progression) == "table" and sd.Progression or {}
		local hudGold = readGuiAmount("Interface.Topbar.Main.Currencies.Gold.Amount") or readGuiAmount("Interface.HUD.Main.Top.2.Gold.Title")
		local hudGems = readGuiAmount("Interface.Topbar.Main.Currencies.Gems.Amount") or readGuiAmount("Interface.HUD.Main.Top.2.Gems.Title")
		local gold, gems
		if inLobby then
			gold = hudGold or attrNumber("Symbiote_Gold", "Gold") or tonumber(cur.Gold) or findNum(sd, { "gold" })
			gems = hudGems or attrNumber("Symbiote_Gems", "Gems") or tonumber(cur.Gems) or findNum(sd, { "gems" })
		else
			gold = tonumber(cur.Gold) or attrNumber("Symbiote_Gold", "Gold") or findNum(sd, { "gold" })
			gems = tonumber(cur.Gems) or attrNumber("Symbiote_Gems", "Gems") or findNum(sd, { "gems" })
		end
		return {
			Level = tonumber(player:GetAttribute("Level")) or tonumber(prog.Level) or findNum(sd, { "level" }),
			Prestige = tonumber(player:GetAttribute("Prestige")) or tonumber(prog.Prestige) or findNum(sd, { "prestige" }),
			Gold = gold, Gems = gems,
			Streak = attrNumber("Streak", "KillStreak", "Kill_Streak", "TitansStreak") or findNum(sd, { "streak" }),
			Rank = Mode.StartGearRank or player:GetAttribute("Rank") or findStr(sd, { "rank" }),
		}
	end
	local function mergeStats(live)
		local c = Mode.cachedStats or {}
		for _, k in ipairs(STAT_KEYS) do if live[k] ~= nil then c[k] = live[k] end end
		Mode.cachedStats = c
		return c
	end
	Mode.setLobbyRank = function(rank) -- rank gear vừa đọc từ Equipment -> thống kê lobby + file
		if Mode.inWave() then return end
		local c = Mode.cachedStats or {}
		Mode.cachedStats = c
		c.Rank = rank
		showStats(c)
		saveStats(c)
	end
	Mode.refreshStats = function(force)
		if Mode.inWave() then return end
		local ok, live = pcall(readLive, force)
		if not ok or type(live) ~= "table" then return end
		local c = mergeStats(live)
		showStats(c)
		saveStats(c)
	end
	-- gọi sau khi màn thưởng hiện: cộng ngay số vàng vừa nhận rồi quét lại như webhook để lấy số chính xác
	Mode.statsAfterStage = function(gained)
		if Mode.inWave() then return end
		local c = Mode.cachedStats
		if c and tonumber(gained) and gained > 0 and tonumber(c.Gold) then
			c.Gold = c.Gold + gained
			showStats(c)
			saveStats(c)
		end
		task.delay(2, function() Mode.refreshStats(true) end)
	end
	-- vào Mission / Raid / Wave: đọc file, hiện luôn
	if not inLobby then
		Mode.cachedStats = loadStats()
		if Mode.cachedStats then
			task.defer(function() task.wait(1) showStats(Mode.cachedStats) end)
		else
			task.spawn(function() task.wait(3) Mode.refreshStats(false) end) -- chưa có file thì quét 1 lần cho có số
		end
	end
	task.spawn(function()
		local firstLobbyScan = true
		while not Mode.dead do
			task.wait(5)
			pcall(function()
				if inLobby then
					-- lobby: quét thật và ghi file (kể cả khi menu đang đóng để file luôn có số mới nhất)
					if Library.Toggled or firstLobbyScan then
						firstLobbyScan = false
						Mode.refreshStats(false)
					else
						local c = Mode.cachedStats
						local live = readLive(false)
						c = mergeStats(live)
						saveStats(c)
					end
				elseif Library.Toggled then
					if Mode.inWave() then -- Wave: chỉ hiện bảng Start của Wave (vàng wave + rank trong wave)
						local w = Mode.WaveStats
						setStat("Level", "-") setStat("Prestige", "-") setStat("Gems", "-") setStat("Streak", "-")
						setStat("Gold", Mode.WH.commas(w.gold or 0))
						setStat("Rank", w.rank or "-")
					elseif Mode.cachedStats then
						showStats(Mode.cachedStats) -- Mission / Raid: chỉ hiện số đã lưu từ lobby, không quét
					end
				end
				if Library.Toggled and Mode.StatLabels then
					local loot = Mode.SessionLoot or {}
					setStat("Scroll", loot.scroll or 0)
					setStat("Mythical Perks", loot.mythicalPerks or 0)
					setStat("Serum", loot.serum or 0)
					setStat("Missions Played", loot.matches or 0)
				end
			end)
		end
	end)
	end)() -- đóng hàm bọc (tránh vượt giới hạn 200 biến local của chunk chính)
end

-- Quét lại sau khi mọi tab/toggle (kể cả Auto Thunder) đã được dựng xong.
task.defer(function()
    task.wait(1)
    pcall(function() if Mode.applyLanguage then Mode.applyLanguage() end end)
end)

------------------------------------------------------------------ tự ẩn UI sau khi load xong (chỉ 1 lần)
task.spawn(function()
	task.wait(0) -- chờ UI + config autoload dựng xong
	local w0 = os.clock()
	while Library.IntroBusy and os.clock() - w0 < 90 do task.wait(0.1) end -- đợi intro xong
	if Toggles.AutoHideUI and Toggles.AutoHideUI.Value then
		for _ = 1, 3 do
			if not Library.Toggled then break end
			pcall(function() Library:Toggle() end) -- đang hiện thì bật/tắt = ẩn
			task.wait(0)
		end
	end
end)


------------------------------------------------------------------ Smooth Hub integrations: weapon switching + skill tree
;(function()
    local EquipGroup = Tabs.Kaitun:AddRightGroupbox("Weapon & Skill Tree")
    EquipGroup:AddToggle("AutoEquipBlade", { Text = "Auto Equip Blade", Default = false })
    EquipGroup:AddToggle("AutoEquipThunder", { Text = "Auto Equip Thunder Spears", Default = false })
    EquipGroup:AddToggle("AutoUpgradeSkills", { Text = "Auto Upgrade Skills", Default = false })
    EquipGroup:AddToggle("SkillLeft", { Text = "Skill Tree: Left", Default = false })
    EquipGroup:AddDropdown("SkillLeftPick", { Text = "Left Path", Values = { "Regen VI", "Injury III" }, Default = 1 })
    EquipGroup:AddSlider("SkillLeftPriority", { Text = "Left Priority", Default = 1, Min = 1, Max = 3, Rounding = 0 })
    EquipGroup:AddToggle("SkillMiddle", { Text = "Skill Tree: Middle", Default = false })
    EquipGroup:AddDropdown("SkillMiddlePick", { Text = "Middle Path", Values = { "Damage V", "Crit Damage V" }, Default = 1 })
    EquipGroup:AddSlider("SkillMiddlePriority", { Text = "Middle Priority", Default = 2, Min = 1, Max = 3, Rounding = 0 })
    EquipGroup:AddToggle("SkillRight", { Text = "Skill Tree: Right", Default = false })
    EquipGroup:AddDropdown("SkillRightPick", { Text = "Right Path", Values = { "Tank VIII", "Health XI" }, Default = 1 })
    EquipGroup:AddSlider("SkillRightPriority", { Text = "Right Priority", Default = 3, Min = 1, Max = 3, Rounding = 0 })
    local skillStatus = EquipGroup:AddLabel("Skill Tree: Idle", true)
    local function status(s) pcall(function() skillStatus:SetText("Skill Tree: " .. tostring(s)) end) end

    local equipBusy = false
    local function equip(kind)
        if equipBusy or not getRemote then return end
        equipBusy = true
        local ok, result = pcall(function() return getRemote:InvokeServer("S_Equipment", "Weapon", kind) end)
        status(ok and (kind == "Blades" and "Blade equipped" or "Thunder Spears equipped") or ("Equip failed: " .. tostring(result)))
        equipBusy = false
    end
    Toggles.AutoEquipBlade:OnChanged(function(v)
        if v then
            if Toggles.AutoEquipThunder.Value then Toggles.AutoEquipThunder:SetValue(false) end
            task.spawn(equip, "Blades")
        end
    end)
    Toggles.AutoEquipThunder:OnChanged(function(v)
        if v then
            if Toggles.AutoEquipBlade.Value then Toggles.AutoEquipBlade:SetValue(false) end
            task.spawn(equip, "Spears")
        end
    end)
    player.CharacterAdded:Connect(function()
        task.delay(3, function()
            if Toggles.AutoEquipThunder and Toggles.AutoEquipThunder.Value then equip("Spears")
            elseif Toggles.AutoEquipBlade and Toggles.AutoEquipBlade.Value then equip("Blades") end
        end)
    end)

local SKILL_PATHS = {
        Left = {
            ["Regen VI"] = { "89", "88", "87", "86", "85", "84", "83", "82", "81", "80", "79", "78", "77", "76", "75", "154", "73", "72", "71", "70" },
            ["Injury III"] = { "98", "97", "96", "95", "94", "93", "92", "91", "90", "80", "79", "78", "77", "76", "75", "154", "73", "72", "71", "70" },
        },
        Middle = {
            ["Damage V"] = { "149", "148", "147", "146", "145", "144", "143", "142", "141", "140", "139", "138", "125", "124", "123", "122", "121", "120", "119", "118", "117", "116", "115", "114", "113" },
            ["Crit Damage V"] = { "137", "136", "135", "134", "133", "132", "131", "130", "129", "128", "127", "126", "125", "124", "123", "122", "121", "120", "119", "118", "117", "116", "115", "114", "113" },
        },
        Right = {
            ["Tank VIII"] = { "69", "68", "67", "66", "65", "64", "63", "62", "61", "60", "151", "58", "45", "44", "43", "42", "41", "150", "39", "38" },
            ["Health XI"] = { "57", "56", "55", "54", "53", "52", "51", "50", "49", "48", "47", "46", "45", "44", "43", "42", "41", "150", "39", "38" },
        },
    }

    local skillBusy = false
    local function upgradeSkills()
        if skillBusy or not getRemote or not Toggles.AutoUpgradeSkills.Value then return end
        skillBusy = true
        local lanes = {
            { key = "SkillLeft", pick = "SkillLeftPick", pri = "SkillLeftPriority", name = "Left", order = 1 },
            { key = "SkillMiddle", pick = "SkillMiddlePick", pri = "SkillMiddlePriority", name = "Middle", order = 2 },
            { key = "SkillRight", pick = "SkillRightPick", pri = "SkillRightPriority", name = "Right", order = 3 },
        }
        table.sort(lanes, function(a, b)
            local pa = Options[a.pri] and Options[a.pri].Value or a.order
            local pb = Options[b.pri] and Options[b.pri].Value or b.order
            if pa ~= pb then return pa < pb end
            return a.order < b.order
        end)
        local sent = 0
        for _, lane in ipairs(lanes) do
            if not Toggles.AutoUpgradeSkills.Value then break end
            if Toggles[lane.key] and Toggles[lane.key].Value then
                local choice = Options[lane.pick] and Options[lane.pick].Value
                local ids = SKILL_PATHS[lane.name] and SKILL_PATHS[lane.name][choice]
                if ids then
                    local ok, result = pcall(function()
                        return getRemote:InvokeServer("S_Equipment", "Unlock", table.clone(ids))
                    end)
                    status(ok and (lane.name .. " path sent") or (lane.name .. " failed: " .. tostring(result)))
                    if ok then sent += 1 end
                    task.wait(1.5)
                end
            end
        end
        if sent == 0 then status("No path enabled") end
        skillBusy = false
    end
    task.spawn(function()
        while true do
            task.wait(10)
            if game.PlaceId == LOBBY_PLACE and Toggles.AutoUpgradeSkills and Toggles.AutoUpgradeSkills.Value then
                pcall(upgradeSkills)
            end
        end
    end)
end)()


------------------------------------------------------------------ WAVE: Auto HQ (nâng HQ ngay trong lúc nghỉ giữa các wave) + NPC
;(function()
	local LOGF = "DxZ_wave.log"
	local IDS = { "Crit_Damage", "Crit_Chance", "ODM_Damage", "ODM_Control", "ODM_Gas", "ODM_Speed", "ODM_Range",
		"Blade_Durability", "Blast_Radius", "TS_Control", "TS_Range", "TS_Damage", "TS_Gas", "TS_Speed" }
	local lbl
	local function L(msg)
		local line = ("[%s] %s"):format(os.date("%H:%M:%S"), msg)
		print("[DxZ Wave] " .. line)
		pcall(function()
			if appendfile then appendfile(LOGF, line .. "\n")
			else writefile(LOGF, (isfile(LOGF) and readfile(LOGF) or "") .. line .. "\n") end
		end)
		if lbl then pcall(function() lbl:SetText(msg) end) end
	end
	local function sub(root, ...)
		local cur = root
		for _, n in ipairs({ ... }) do cur = cur and cur:FindFirstChild(n) end
		return cur
	end
	local function vis(o)
		local cur = o
		while cur and cur ~= playerGui do
			if cur:IsA("GuiObject") and not cur.Visible then return false end
			if cur:IsA("ScreenGui") and not cur.Enabled then return false end
			cur = cur.Parent
		end
		return o ~= nil
	end
	local function alive()
		refreshChar()
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		return hrp and hrp.Parent and hum and hum.Health > 0
	end
	local function tele(pos)
		Mode.noclipUntil = os.clock() + 4
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.CFrame = CFrame.new(pos)
		hrp.AssemblyLinearVelocity = Vector3.zero
	end
	-- tele tới pos rồi KHOÁ nhân vật (Anchored) secs giây, hết giờ thả ra
	local function teleLock(pos, secs)
		local h = hrp
		if not (h and h.Parent) then return end
		Mode.noclipUntil = os.clock() + 4
		h.AssemblyLinearVelocity = Vector3.zero
		h.Anchored = true
		h.CFrame = CFrame.new(pos)
		task.wait(secs or 0.5)
		if h.Parent then
			h.Anchored = false
			h.AssemblyLinearVelocity = Vector3.zero
		end
	end

	------------------------------------------------ đường dẫn (lấy từ UI Scan của bạn)
	local PATHS = {
		["Close HQ"] = { "Interface", "Upgrade", "Upgrade_Close", "Interact" },
		["Max"] = { "Interface", "Upgrade", "Main", "Upgrades", "Max", "Max_Use" },
		["Regen"] = { "Interface", "Upgrade", "Main", "Upgrades", "Regen", "Regen_Use" },
		["Replenish"] = { "Interface", "Upgrade", "Main", "Upgrades", "Replenish", "Replenish_Use" },
		["Refills"] = { "Interface", "Upgrade", "Main", "Upgrades", "Refills", "Refills_Use" },
		["Revive"] = { "Interface", "Upgrade", "Main", "Upgrades", "Revive", "Revive_Use" },
		["Icon Upgrade"] = { "Interact_Upgrade", "Button", "Main", "Icon" },
		["Icon Equipment"] = { "Interact_Equipment", "Button", "Main", "Icon" },
		["Icon Market"] = { "Interact_Market", "Button", "Main", "Icon" },
		["Icon Blessing"] = { "Interact_Blessing", "Button", "Main", "Icon" },
		["Icon Injury"] = { "Interact_Injury", "Button", "Main", "Icon" },
		["Icon Skills"] = { "Interact_Skills", "Button", "Main", "Icon" },
		["Reply Upgrade"] = { "Interface", "Dialogue", "Responses", "Response_Upgrade", "Interact" },
		["Reply Equipment"] = { "Interface", "Dialogue", "Responses", "Response_Equipment", "Interact" },
		["Reply Market"] = { "Interface", "Dialogue", "Responses", "Response_Market", "Interact" },
		["Reply Blessing"] = { "Interface", "Dialogue", "Responses", "Response_Blessing", "Interact" },
		["Reply Injury"] = { "Interface", "Dialogue", "Responses", "Response_Injury", "Interact" },
		["Reply Skills"] = { "Interface", "Dialogue", "Responses", "Response_Skills", "Interact" },
	}
	local function getPath(name) return findPath(playerGui, PATHS[name]) end

	-- bấm kiểu "signal" (bắn cả 4 signal giống một cú chạm thật: Down, Up, Activated, Click)
	local function fire(btn)
		if not btn then return false end
		local did = false
		if btn:IsA("GuiButton") then
			if typeof(firesignal) == "function" then
				for _, sig in ipairs({ "MouseButton1Down", "MouseButton1Up", "Activated", "MouseButton1Click" }) do
					if pcall(firesignal, btn[sig]) then did = true end
				end
			end
			if not did and typeof(getconnections) == "function" then
				for _, sig in ipairs({ "MouseButton1Down", "MouseButton1Up", "Activated", "MouseButton1Click" }) do
					local ok, conns = pcall(getconnections, btn[sig])
					if ok and type(conns) == "table" then
						for _, c in ipairs(conns) do if pcall(function() c:Fire() end) then did = true end end
					end
				end
			end
		end
		return did
	end
	-- signal trước, không ăn thì chạm giả, rồi Enter
	local function press(btn, n)
		if not btn then return end
		n = n or 1
		if n == 1 and fire(btn) then return end
		if n <= 2 then Chest.uiPress(btn, "mouse") return end
		Chest.uiPress(btn, "enter")
	end

	local function hqOpen()
		local U = sub(playerGui, "Interface", "Upgrade")
		local b = sub(U, "Main", "Upgrades", "Max", "Max_Use")
		local c = workspace.CurrentCamera
		local v = c and c.ViewportSize
		if not (U and b and v and U:IsA("GuiObject")) or not vis(U) or not vis(b) then return false end
		if U:IsA("CanvasGroup") and U.GroupTransparency > 0.5 then return false end
		local p = b.AbsolutePosition + b.AbsoluteSize / 2
		return p.X > 0 and p.Y > 0 and p.X < v.X and p.Y < v.Y and b.AbsoluteSize.X > 0
	end
	local function readGold()
		local t = sub(playerGui, "Interface", "Upgrade", "Gold", "Title")
		return t and tonumber((tostring(t.Text):gsub("[^%d]", ""))) or nil
	end
	local function titleOf(btn)
		local t = btn and btn:FindFirstChild("Title")
		return t and (t.Text:gsub("<[^>]*>", "")) or (btn and btn:IsA("TextButton") and btn.Text) or ""
	end

	------------------------------------------------ menu của NPC bất kỳ: Interface.<Tên> hiện thật và nằm trong màn hình
	local function menuOpen(name)
		if name == "Upgrade" then return hqOpen() end
		local U = sub(playerGui, "Interface", name)
		local c = workspace.CurrentCamera
		local v = c and c.ViewportSize
		if not (U and v and U:IsA("GuiObject")) or not vis(U) then return false end
		if U:IsA("CanvasGroup") and U.GroupTransparency > 0.5 then return false end
		local p = U.AbsolutePosition + U.AbsoluteSize / 2
		return U.AbsoluteSize.X > 0 and p.X > 0 and p.Y > 0 and p.X < v.X and p.Y < v.Y
	end
	local function closePath(name) -- Interface.<Tên>.<Tên>_Close.Interact (Upgrade / Equipment đã xác nhận, còn lại đoán theo quy luật)
		return sub(playerGui, "Interface", name, name .. "_Close", "Interact")
	end
	-- menu đang mở? Giữa bảng nằm trong màn hình, HOẶC nút đóng đang hiện trong màn hình, HOẶC nút All hiện (Equipment).
	-- (trước đây chỉ xét giữa bảng: lệch một chút là tưởng đã đóng nên không bấm đóng, bảng mở mãi chặn M1 / chém)
	local function menuUp(name)
		if menuOpen(name) then return true end
		local cb = closePath(name)
		if cb and cb:IsA("GuiObject") and vis(cb) and cb.AbsoluteSize.X > 0 then
			local cam = workspace.CurrentCamera
			local v = cam and cam.ViewportSize
			local p = cb.AbsolutePosition + cb.AbsoluteSize / 2
			if v and p.X > 0 and p.Y > 0 and p.X < v.X and p.Y < v.Y then return true end
		end
		if name == "Equipment" then
			local all = sub(playerGui, "Interface", "Equipment", "Stats", "All")
			if all and vis(all) then return true end
		end
		return false
	end
	local function closeMenu(name)
		for try = 1, 6 do
			if not menuUp(name) then break end
			press(closePath(name), ((try - 1) % 3) + 1) -- signal -> chạm giả -> Enter, rồi lặp lại
			task.wait(0.6)
		end
		if menuUp(name) then
			-- nút close không ăn: ép ẩn bảng phía client (bảng đang mở chặn M1 / chém)
			local U = sub(playerGui, "Interface", name)
			if U then pcall(function() U.Visible = false end) end
			task.wait(0.2)
			L(("Đóng %s: nút close không ăn -> đã ép ẩn bảng"):format(name))
		else
			L(("Đóng %s: đã đóng"):format(name))
		end
	end

	-- dừng farm CHỈ trong lúc đi mở menu; menu lên rồi thì trả farm về (mua nâng cấp xong mới đóng, không bắt đứng chờ)
	local function hold(fn)
		local t0 = os.clock()
		while reloading and os.clock() - t0 < 15 do task.wait(0.2) end
		reloading = true
		Mode.taskBusy = true
		setSpace(false)
		currentTarget = nil
		local ok, err = pcall(fn)
		reloading = false
		Mode.taskBusy = false
		lastReload = os.clock()
		if not ok then L("LỖI: " .. tostring(err)) end
	end

	-- phím E như người chơi
	local function tapE()
		VIM:SendKeyEvent(true, Enum.KeyCode.E, false, game)
		task.wait(0.15)
		VIM:SendKeyEvent(false, Enum.KeyCode.E, false, game)
	end
	-- gửi đường dẫn: Reply (nếu đang hiện) không thì Icon; mỗi lần đổi cách bấm (signal -> chạm giả -> Enter)
	local function sendPath(name, step)
		local reply, icon = getPath("Reply " .. name), getPath("Icon " .. name)
		if reply and vis(reply) then press(reply, step) return true end
		if icon and vis(icon) then press(icon, step) return true end
		return false
	end
	-- đã thấy đường dẫn nâng cấp chưa: Upgrade = các nút nâng HQ | Equipment = nút nâng cấp All (hoặc bảng Equipment đã mở) | NPC khác = bảng đã lên
	local function npcReady(name)
		if name == "Equipment" then return Mode.gearAllVisible() or menuUp("Equipment") end
		return menuOpen(name)
	end

	-- mở NPC: tele tới zone -> gửi đường dẫn 1-2 lần -> quét
	--   thấy rồi: dừng gửi đường dẫn, bấm E
	--   chưa thấy: bấm E 1-2 lần (mỗi lần E xong thử gửi đường dẫn nếu hội thoại hiện)
	local function openNpc(name)
		if npcReady(name) then return true end
		local zone = sub(workspace, "Waves", "Zones", name, "Hitbox")
		if not (zone and zone:IsA("BasePart")) then L("Không thấy Waves.Zones." .. name .. " (chỉ có trong Wave)") return false end
		if not alive() then return false end
		teleLock(zone.Position, 0.4) -- tele tới NPC (nâng HQ / gear): khoá 0.4s rồi thả
		local seen = false
		for n = 1, 2 do
			if not alive() then return false end
			sendPath(name, n)
			task.wait(0.6)
			if npcReady(name) then seen = true break end
		end
		if seen then
			tapE()
			task.wait(0.4)
			if not npcReady(name) then -- E làm bảng ẩn: gửi đường dẫn lại 1 lần
				sendPath(name, 1)
				task.wait(0.6)
			end
		else
			for n = 1, 2 do
				if not alive() then return false end
				tapE()
				task.wait(0.6)
				if npcReady(name) then break end
				sendPath(name, n)
				task.wait(0.6)
				if npcReady(name) then break end
			end
		end
		local opened = npcReady(name)
		L(("Mở %s: %s (%s)"):format(name, opened and "đã thấy" or "chưa thấy", seen and "thấy sau khi gửi đường dẫn" or "phải bấm E"))
		return opened
	end

	------------------------------------------------ kế hoạch vòng lặp 10 wave
	-- wave 1-6: nâng gear (wave 5: Refills HQ trước, còn tiền mới nâng gear)
	-- wave 7-10: HQ Regen x2 + Max x2 (+ thứ khác trong dropdown, trừ Refills); wave 10 thêm Refills x1; rồi lặp lại
	local ORDER = { "Regen", "Max", "Replenish", "Refills", "Revive" }
	local function pos10(r) return ((r - 1) % 10) + 1 end
	-- Refills mỗi lần nghỉ: >= 1 thì hết titan là xuống nâng Refills luôn (không theo wave nữa); 0 = theo wave như cũ
	local function refillsEvery()
		local o = Options.HQRefillsEvery
		return math.max(0, math.floor(tonumber(o and o.Value) or 0))
	end
	local function planFor(r)
		local p, hq = pos10(r), {}
		local rf = refillsEvery()
		if rf >= 1 then hq.Refills = 1 -- cài từ 1 trở lên: mỗi lần hết titan chỉ nâng Refills đúng 1 lần
		elseif p == 5 then hq.Refills = 1 end
		if p >= 7 then
			hq.Regen, hq.Max, hq.Replenish, hq.Revive = 2, 2, 1, 1
			if rf < 1 and p == 10 then hq.Refills = 1 end
		end
		return hq
	end
	local function selected(kind)
		local v = Options.HQBuy and Options.HQBuy.Value
		if type(v) ~= "table" then return false end
		return v[kind] == true or table.find(v, kind) ~= nil
	end
	local function round()
		local t = sub(playerGui, "Interface", "HUD", "Objectives", "Main", "Clearance")
		local n = t and string.match(t.Text or "", "Waves Cleared%s*%[(%d+)%s*/")
		return n and tonumber(n) + 1 or nil
	end

	local R = {
		round = nil,        -- wave đang nâng HQ cho (wave sắp tới trong lúc nghỉ, hoặc wave đang đánh)
		bought = {}, maxed = {}, nextTry = 0, busy = false,
		npcOk = true,       -- false từ lúc bắt đầu nâng HQ tới khi nâng xong + đã tele về giữa HQ: lúc đó mới cho tương tác NPC
		waveRound = nil,    -- wave đang đánh (đọc từ HUD lúc còn titan)
		hadTitans = false,
		idleSince = nil,    -- lúc bắt đầu hết titan (= thời gian nghỉ)
	}
	Mode.hqBlockNpc = function() return R.busy or not R.npcOk end

	------------------------------------------------ bảng Start của Wave (chỉ dùng trong Wave, thoát Wave là reset về 0)
	local SPEAR_PATH = { "Interface", "Equipment", "Stat", "Gears", "Spears", "Inner", "Interact" }
	local YES_PATH = { "Interface", "Warning", "Prompt", "Main", "Yes" }
	local WS = Mode.WaveStats
	local wl, wlast = {}, {}
	local function setWL(k, text)
		if wlast[k] == text then return end
		wlast[k] = text
		pcall(function() if wl[k] then wl[k]:SetText(text) end end)
	end
	local function showWave()
		setWL("wave", "Wave: " .. tostring(WS.wave))
		setWL("gold", "Gold (wave): " .. tostring(Mode.WH and Mode.WH.commas and Mode.WH.commas(WS.gold or 0) or WS.gold))
		setWL("rank", "Gear Rank (wave): " .. tostring(WS.rank or "-"))
		setWL("spears", "Thunder Spear mua: " .. tostring(WS.spears))
	end
	function Mode.resetWaveStats()
		if WS.wave == 0 and WS.gold == 0 and WS.rank == nil and WS.spears == 0 then return end
		WS.wave, WS.gold, WS.rank, WS.spears = 0, 0, nil, 0
		R.goldRound, R.spearTried = nil, false
		showWave()
	end
	local function parseAmt(txt)
		local t = tostring(txt or ""):gsub("<[^>]*>", ""):lower():gsub(",", ""):gsub("%s+", "")
		local n, suf = t:match("([%d%.]+)([kmb]?)")
		n = tonumber(n)
		if not n then return nil end
		return math.floor(n * (({ k = 1e3, m = 1e6, b = 1e9 })[suf or ""] or 1) + 0.5)
	end
	-- vàng của wave (HUD trong ván / bảng HQ), KHÔNG dùng ví lobby
	function Mode.scanWaveGold()
		local g
		local t = sub(playerGui, "Interface", "HUD", "Main", "Top", "2", "Gold", "Title")
		if t and t:IsA("TextLabel") then g = parseAmt(t.Text) end
		if not g then
			local u = sub(playerGui, "Interface", "Upgrade", "Gold", "Title")
			if u and u:IsA("TextLabel") and vis(u) then g = parseAmt(u.Text) end
		end
		if g then WS.gold = g; showWave() end
		return g
	end

	-- giữa HQ: trung bình vị trí các zone NPC (Waves.Zones.*.Hitbox)
	local function hqCenter()
		local zones = sub(workspace, "Waves", "Zones")
		if not zones then return nil end
		local sum, n = Vector3.zero, 0
		for _, z in ipairs(zones:GetChildren()) do
			local hb = z:FindFirstChild("Hitbox")
			if hb and hb:IsA("BasePart") then sum += hb.Position; n += 1 end
		end
		if n == 0 then return nil end
		return sum / n + Vector3.new(0, 4, 0)
	end
	Mode.hqCenterPos = hqCenter
	-- tele về HQ xong thì bay lên điểm chém (cao hơn đầu titan) rồi mới trả farm; chưa có titan thì để vòng farm tự bay lên
	local function flyUpToFarm()
		Mode.farmOrbit, Mode.idleY = nil, nil
		if not alive() then return end
		local target = Mode.farmPoint and Mode.farmPoint()
		if not target then return end
		local spd = math.max(tonumber(Config.RefillSpeed) or 300, 100)
		local t0 = os.clock()
		while os.clock() - t0 < 6 and alive() do
			Mode.noclipUntil = os.clock() + 1.5
			local d = target - hrp.Position
			if d.Magnitude <= 8 then break end
			hrp.AssemblyLinearVelocity = d.Unit * math.min(spd, d.Magnitude * 6)
			task.wait()
		end
		if hrp and hrp.Parent then hrp.AssemblyLinearVelocity = Vector3.zero end
	end
	local function remaining(kind, plan) -- còn bao nhiêu lần phải mua
		if not selected(kind) or R.maxed[kind] then return 0 end
		return math.max(0, (plan[kind] or 0) - (R.bought[kind] or 0))
	end
	local function hqPending(plan)
		for _, k in ipairs(ORDER) do if remaining(k, plan) > 0 then return true end end
		return false
	end

	-- một phiên HQ: mở menu (farm tiếp ngay khi menu lên), mua, đóng. Trả "done" | "gold" | "fail"
	local function hqSession(plan)
		local t0 = os.clock()
		while reloading and os.clock() - t0 < 15 do task.wait(0.2) end
		R.npcOk = false -- đang nâng HQ: chưa cho tương tác NPC
		pcall(Mode.clickPause, true) -- ngừng chém / click tới khi nâng xong
		reloading = true -- đứng yên tới khi nâng cấp xong
		Mode.taskBusy = true -- đồng thời tắt auto skip/finish + auto giữ click (xem skipTick / holdM1 / click)
		pcall(Mode.holdM1, false)
		setSpace(false)
		currentTarget = nil
		local status = "done"
		local okRun, errRun = pcall(function()
		if not openNpc("Upgrade") then status = "fail" return end
		for _, kind in ipairs(ORDER) do
			if status ~= "done" then break end
			while remaining(kind, plan) > 0 and alive() do
				if not hqOpen() then L("HQ: menu tự đóng giữa chừng (có thể do rời xa NPC)") status = "fail" break end
				local btn = getPath(kind)
				local t = titleOf(btn)
				if string.match(t, "^MAX") then R.maxed[kind] = true L(kind .. ": MAX (" .. t .. ") -> bỏ qua") break end
				local price = tonumber(((string.match(t, "%(([%d,]+)%)") or ""):gsub(",", "")))
				if not price then L(kind .. ": không đọc được giá (" .. t .. ")") status = "fail" break end
				local g = readGold()
				if not g or g < price then
					L(("%s: không đủ vàng (%s < %d) -> đóng menu"):format(kind, tostring(g), price))
					status = "gold"
					break
				end
				local ok = false
				for try = 1, 3 do
					press(btn, try)
					for _ = 1, 8 do
						task.wait(0.15)
						local now = readGold()
						if now and now < g then ok = true break end
					end
					if ok then L(("%s: MUA được (cách %d) %d -> %s | %s"):format(kind, try, g, tostring(readGold()), table.concat(PATHS[kind], "."))) break end
				end
				if not ok then L(kind .. ": bấm 3 cách mà vàng không giảm") status = "fail" break end
				R.bought[kind] = (R.bought[kind] or 0) + 1
				task.wait(0.4)
			end
		end
		end)
		if not okRun then L("LỖI HQ: " .. tostring(errRun)) status = "fail" end
		-- nâng xong: đóng menu, tele về giữa HQ, rồi mới cho tương tác NPC và trả farm
		local okEnd, errEnd = pcall(function()
			closeMenu("Upgrade")
			local center = hqCenter()
			if center and alive() then
				teleLock(center, 0.1) -- tele về giữa HQ: khoá 0.1s rồi thả
				L("Đã tele về giữa HQ")
			else
				L("Không tính được giữa HQ (thiếu Waves.Zones), giữ nguyên chỗ đứng")
			end
			flyUpToFarm()
			if Mode.rehold then Mode.rehold() end
		end)
		if not okEnd then L("LỖI dọn HQ: " .. tostring(errEnd)) end
		pcall(Mode.clickPause, false) -- nâng xong: bật lại chém / click
		R.npcOk = true
		reloading = false
		Mode.taskBusy = false
		lastReload = os.clock()
		return status
	end

	-- một phiên nâng gear: bay tới NPC Equipment, mở bảng, bấm "All" tới khi hết xu, đóng, tele về giữa HQ. Trả "done" | "fail"
	local function gearSession()
		local t0 = os.clock()
		while reloading and os.clock() - t0 < 15 do task.wait(0.2) end
		R.npcOk = false
		pcall(Mode.clickPause, true) -- ngừng chém / click tới khi nâng xong
		reloading = true
		Mode.taskBusy = true -- đồng thời tắt auto skip/finish + auto giữ click (xem skipTick / holdM1 / click)
		pcall(Mode.holdM1, false)
		setSpace(false)
		currentTarget = nil
		local status = "done"
		local okRun, errRun = pcall(function()
			if not openNpc("Equipment") then status = "fail" return end
			local all = Mode.ensureAll(5)
			if not all then L("Gear: thấy nút close mà không có nút nâng cấp All = đã max rank - không nâng gear nữa") status = "stop" return end
			local res = Mode.upgradeAll(function() return alive() end, 25, 5) -- bấm tối đa 5 lần rồi thoát
			L("Gear: bấm All xong (" .. res .. ")")
			if res == "nogold" then status = "stop" L("Gear: hết vàng - dừng nâng các wave sau")
			elseif res == "maxrank" then status = "stop"
			elseif res == "closed" then status = "stop" L("Gear: mất nút All - dừng nâng các wave sau")
			elseif res == "rankunknown" then status = "fail" end
		end)
		if not okRun then L("LỖI gear: " .. tostring(errRun)) status = "fail" end
		-- dọn dẹp trong pcall: closeMenu / tele lỗi cũng PHẢI trả farm (trước đây lỗi ở đây làm reloading kẹt true = bay mà không chém)
		local okEnd, errEnd = pcall(function()
			closeMenu("Equipment")
			local center = hqCenter()
			if center and alive() then
				teleLock(center, 0.1) -- tele về giữa HQ: khoá 0.1s rồi thả
				L("Đã tele về giữa HQ")
			end
			flyUpToFarm()
			if Mode.rehold then Mode.rehold() end
		end)
		if not okEnd then L("LỖI dọn gear: " .. tostring(errEnd)) end
		pcall(Mode.clickPause, false) -- nâng xong: bật lại chém / click
		R.npcOk = true
		reloading = false
		Mode.taskBusy = false
		lastReload = os.clock()
		return status
	end

	-- mua Thunder Spear: mở Equipment -> Spears -> Yes (xác nhận). Rank wave được quét khi bảng Equipment mở.
	local function spearSession()
		local t0 = os.clock()
		while reloading and os.clock() - t0 < 15 do task.wait(0.2) end
		R.npcOk = false
		pcall(Mode.clickPause, true)
		reloading = true
		Mode.taskBusy = true
		pcall(Mode.holdM1, false)
		setSpace(false)
		currentTarget = nil
		local status = "fail"
		local okRun, errRun = pcall(function()
			if not openNpc("Equipment") then return end
			pcall(Mode.readRankPath)
			local sp
			local w0 = os.clock()
			while os.clock() - w0 < 4 do
				sp = findPath(playerGui, SPEAR_PATH)
				if sp and vis(sp) then break end
				sp = nil
				task.wait(0.2)
			end
			if not sp then L("Spear: không thấy nút Spears trong Equipment") return end
			local before = Mode.scanWaveGold() or WS.gold
			local yes
			for try = 1, 3 do
				press(sp, try)
				local w1 = os.clock()
				while os.clock() - w1 < 1.5 do
					yes = findPath(playerGui, YES_PATH)
					if yes and vis(yes) then break end
					yes = nil
					task.wait(0.1)
				end
				if yes then break end
			end
			if not yes then L("Spear: bấm Spears mà không thấy bảng xác nhận (Yes)") return end
			for try = 1, 3 do
				press(yes, try)
				task.wait(0.6)
				local y2 = findPath(playerGui, YES_PATH)
				if not (y2 and vis(y2)) then break end
			end
			task.wait(0.5)
			local after = Mode.scanWaveGold()
			if after and before and after < before then
				WS.spears += 1
				showWave()
				status = "done"
				L(("Spear: MUA được Thunder Spear (%d -> %d)"):format(before, after))
			else
				status = "nobuy"
				L("Spear: đã bấm Yes nhưng vàng không giảm (chưa đủ vàng hoặc đã có spear)")
			end
		end)
		if not okRun then L("LỖI mua spear: " .. tostring(errRun)) end
		local okEnd, errEnd = pcall(function()
			closeMenu("Equipment")
			local center = hqCenter()
			if center and alive() then
				teleLock(center, 0.1)
				L("Đã tele về giữa HQ")
			end
			flyUpToFarm()
			if Mode.rehold then Mode.rehold() end
		end)
		if not okEnd then L("LỖI dọn spear: " .. tostring(errEnd)) end
		pcall(Mode.clickPause, false)
		R.npcOk = true
		reloading = false
		Mode.taskBusy = false
		lastReload = os.clock()
		return status
	end

	------------------------------------------------ UI
	local G = Tabs.Wave:AddLeftGroupbox("HQ")
	G:AddToggle("AutoCrate", { Text = "Auto nhặt crate (Wave)", Default = false,
		Tooltip = "Nhặt crate rồi giao ở Waves.Zones.Skills.Hitbox (logic của Dx21Hub fix11)" })
	G:AddDropdown("CrateMinTier", { Text = "Tier tối thiểu", Values = Mode.TIERS, Default = 1,
		Tooltip = "Bỏ qua hộp thấp hơn tier này (hộp không đọc được tier vẫn nhặt)" })
	G:AddSlider("CrateFlySpeed", { Text = "Tốc độ bay nhặt crate", Default = 300, Min = 30, Max = 1000, Rounding = 0 })
	G:AddDropdown("CrateMove", { Text = "Cách nhặt crate", Values = { "Fly", "Tele" }, Default = 1,
		Tooltip = "Fly: bay trên đầu titan tới crate rồi tới zone Skills | Tele: dịch chuyển thẳng" })
	G:AddDropdown("HQBuy", { Text = "HQ upgrades", Values = ORDER, Default = 1, Multi = true })
	pcall(function() Options.HQBuy:SetValue({ Regen = true, Max = true, Replenish = false, Refills = true, Revive = false }) end)
	G:AddToggle("AutoHQ", { Text = "Auto HQ", Default = false, Tooltip = "Hết titan (thời gian nghỉ) thì nâng HQ luôn cho wave kế tiếp, nâng xong tele về giữa HQ" })
	G:AddSlider("HQRefillsEvery", { Text = "Refills mỗi lần nghỉ (0 = theo wave)", Default = 0, Min = 0, Max = 5, Rounding = 0,
		Tooltip = "Từ 1 trở lên: chém hết titan là xuống nâng Refills ĐÚNG 1 lần (không đợi wave 5/10). 0 = giữ thứ tự theo wave như cũ" })
	G:AddToggle("AutoUpgradeWaves", { Text = "Auto nâng gear (Wave)", Default = false })
	G:AddToggle("AutoVoteWaves", { Text = "Auto vote / Start Wave", Default = false })
	lbl = G:AddLabel("Wave: idle", true)
	local WSG = Tabs.Wave:AddRightGroupbox("Wave Start")
	WSG:AddToggle("AutoBuySpear", { Text = "Auto mua Thunder Spear", Default = false,
		Tooltip = "Mỗi wave quét vàng wave 1 lần (lúc hết titan); đủ vàng thì mở Equipment > Spears > Yes để mua" })
	WSG:AddSlider("SpearGold", { Text = "Vàng tối thiểu mua spear", Default = 250000, Min = 10000, Max = 5000000, Rounding = 0 })
	wl.wave = WSG:AddLabel("Wave: 0", true)
	wl.gold = WSG:AddLabel("Gold (wave): 0", true)
	wl.rank = WSG:AddLabel("Gear Rank (wave): -", true)
	wl.spears = WSG:AddLabel("Thunder Spear mua: 0", true)
	Mode.WaveRankLabel = wl.rank

	local N = Tabs.Wave:AddRightGroupbox("NPC")
	N:AddDropdown("NpcPick", { Text = "NPC", Values = { "Upgrade", "Equipment", "Market", "Blessing", "Injury", "Skills" }, Default = 1 })
	N:AddButton({ Text = "Open NPC menu", Func = function()
		if Mode.hqBlockNpc and Mode.hqBlockNpc() then L("Đang nâng HQ: chờ nâng xong + tele về giữa HQ mới tương tác NPC") return end
		R.manualAt = os.clock() -- bạn tự mở: chốt chặn không tự đóng trong 5 phút
		task.spawn(function() hold(function() openNpc(Options.NpcPick.Value) end) end)
	end })

	------------------------------------------------ vòng lặp chính
	-- hết titan >= 3s = thời gian nghỉ -> nâng HQ luôn cho wave kế tiếp (qua wave khỏi nâng nữa), nâng xong tele về giữa HQ
	task.spawn(function()
		while true do
			task.wait(1)
			pcall(function()
				if not workspace:FindFirstChild("Waves") then
					R.round, R.waveRound, R.hadTitans, R.idleSince = nil, nil, false, nil
					Mode.resetWaveStats() -- thoát Wave: bảng Start của Wave về 0
					return
				end
				if rewardsUI and rewardsUI.Visible then Mode.resetWaveStats() return end -- hết màn: reset
				local hud = round()
				if not hud then return end
				local now = os.clock()

				-- còn titan = đang đánh wave; hết titan = thời gian nghỉ
				if TitanInfo.alive > 0 then
					R.hadTitans, R.idleSince, R.waveRound = true, nil, hud
				else
					R.idleSince = R.idleSince or now
				end
				local resting = R.idleSince ~= nil and now - R.idleSince >= 1.5

				-- wave cần nâng HQ cho: đang nghỉ mà HUD chưa nhảy sang wave mới thì lấy wave kế tiếp
				local target = hud
				if resting and R.hadTitans and R.waveRound and hud <= R.waveRound then target = R.waveRound + 1 end
				if target ~= R.round then
					R.round, R.bought, R.maxed, R.nextTry = target, {}, {}, 0
					R.gearDone, R.gearNext = false, 0
					R.hqDone, R.hqTries, R.gearTries = false, 0, 0
					L(("Wave %d (vị trí %d/10)%s"):format(target, pos10(target), resting and " - đang nghỉ, nâng HQ trước" or ""))
				end

				-- bảng Start của Wave: mỗi wave quét vàng wave 1 lần (lúc hết titan = nghỉ)
				WS.wave = target
				if resting and R.hadTitans and R.goldRound ~= target then
					R.goldRound, R.spearTried = target, false
					Mode.scanWaveGold()
					L(("Wave %d: vàng wave = %s"):format(target, tostring(WS.gold)))
				end
				showWave()
				-- Auto mua Thunder Spear: đủ vàng wave -> mở Equipment mua (1 lần / wave)
				if Toggles.AutoBuySpear and Toggles.AutoBuySpear.Value and resting and R.hadTitans and R.goldRound == target and not R.spearTried
					and not R.busy and not Mode.lootingNow and alive() and not Recovery.Blocked
					and (WS.gold or 0) >= (tonumber(Options.SpearGold and Options.SpearGold.Value) or 250000) then
					R.spearTried = true
					R.busy, R.busySince = true, os.clock()
					local okSp, stSp = pcall(spearSession)
					R.busy = false
					L("Spear: " .. tostring(okSp and stSp or ("lỗi " .. tostring(stSp))))
				end

				if not (Toggles.AutoHQ and Toggles.AutoHQ.Value) or R.busy or Mode.lootingNow or not alive() or Recovery.Blocked then return end
				if not resting or not R.hadTitans then return end -- chỉ nâng khi đã đánh xong một wave (hết titan); chưa qua wave nào thì không nâng
				local plan = planFor(target)
				if hqPending(plan) and now >= R.nextTry and not R.hqDone then
					R.busy, R.busySince = true, os.clock()
					local okS, st = pcall(hqSession, plan)
					R.busy = false
					if not okS then
						L("LỖI phiên HQ: " .. tostring(st))
						R.npcOk, reloading, st, Mode.taskBusy = true, false, "fail", false
					end
					-- mỗi wave chỉ nâng HQ 1 lần: xong / thiếu vàng / hết đồ đều thôi, không mở lại.
					-- Chỉ khi lỗi (menu không lên...) mới thử lại 1 lần nữa
					R.hqTries = (R.hqTries or 0) + 1
					R.hqDone = true -- mỗi wave chỉ nâng HQ đúng 1 lần (kể cả lỗi)
				end
			end)
		end
	end)

	------------------------------------------------ Auto nâng gear (Wave) bằng UI: lúc nghỉ giữa các wave, mỗi wave 1 lần (xong hoặc hết xu thì thôi tới wave sau)
	task.spawn(function()
		while true do
			task.wait(1)
			pcall(function()
				local tg = Toggles.AutoUpgradeWaves
				if not (tg and tg.Value) or game.PlaceId == LOBBY_PLACE then return end
				if Mode.waveGearOff then return end -- đã hết vàng / mất nút All: không nâng nữa ở các wave sau
				if not workspace:FindFirstChild("Waves") then return end
				local ty = workspace:GetAttribute("Type")
				if ty == "Missions" or ty == "Raids" then return end
				if R.busy or Mode.lootingNow or not alive() or Recovery.Blocked or (rewardsUI and rewardsUI.Visible) then return end
				if not R.round or R.gearDone or os.clock() < (R.gearNext or 0) then return end
				if not (R.idleSince and os.clock() - R.idleSince >= 3) then return end -- chỉ lúc nghỉ, không dừng farm giữa trận
				if Mode.waveGearAllowed and not Mode.waveGearAllowed() then return end
				R.busy, R.busySince = true, os.clock()
				local okS, st = pcall(gearSession)
				R.busy = false
				if not okS then
					L("LỖI phiên gear: " .. tostring(st))
					R.npcOk, reloading, st, Mode.taskBusy = true, false, "fail", false
				end
				if st == "stop" then Mode.waveGearOff, R.gearDone = true, true
				elseif st == "done" then R.gearDone = true
				else
					R.gearTries = (R.gearTries or 0) + 1
					if R.gearTries >= 2 then R.gearDone = true else R.gearNext = os.clock() + 10 end -- lỗi: chỉ thử lại 1 lần
				end
			end)
		end
	end)

	------------------------------------------------ chốt chặn Wave
	-- (1) bảng Equipment / Upgrade đang mở mà không có phiên HQ / gear nào dùng (tự mở do bấm E / đứng trong zone, hoặc mở xong chưa đóng)
	--     thì tự đóng: bảng đang mở chặn M1 / chém nên nhân vật bay mà không đánh
	-- (2) phiên HQ / gear kẹt quá 75s (reloading / busy / npcOk kẹt) thì thả cờ, trả farm
	task.spawn(function()
		local seen = {}
		while true do
			task.wait(1)
			pcall(function()
				-- chống kẹt: không còn phiên HQ / gear nào mà vẫn đang tắt click thì bật lại
				if Mode.clickOff and not R.busy and not Mode.taskBusy then pcall(Mode.clickPause, false) end
				if not workspace:FindFirstChild("Waves") then seen, R.busySince = {}, nil return end
				if R.busy then
					R.busySince = R.busySince or os.clock()
					if os.clock() - R.busySince > 75 then
						R.busy, R.npcOk, reloading, R.busySince, Mode.taskBusy = false, true, false, nil, false
						L("Phiên HQ / gear kẹt quá 75s: thả cờ, trả farm")
					end
					return
				end
				R.busySince = nil
				if os.clock() - (R.manualAt or 0) < 300 then return end -- bạn tự mở bằng nút Open NPC menu: giữ nguyên
				for _, name in ipairs({ "Equipment", "Upgrade" }) do
					if menuUp(name) then
						seen[name] = seen[name] or os.clock()
						if os.clock() - seen[name] >= 2.5 then
							seen[name] = nil
							L(("Bảng %s đang mở mà không có phiên nào dùng -> đóng"):format(name))
							closeMenu(name)
						end
					else
						seen[name] = nil
					end
				end
			end)
		end
	end)

	------------------------------------------------ cho vòng lặp nâng gear của hub (Auto nâng gear (Wave)) hỏi: được nâng gear chưa
	-- (vòng lặp gear ở trên hỏi hàm này) chỉ sau khi nâng HQ xong + đã tele về giữa HQ; wave 1-6 (wave 5: Refills HQ xong mới tới gear), wave 7-10 không
	Mode.waveGearAllowed = function()
		if R.busy or not R.npcOk then return false end
		if not (Toggles.AutoHQ and Toggles.AutoHQ.Value) then return true end
		local r = R.round
		if not r then return false end
		local p = pos10(r)
		if p > 6 then return false end
		if p == 5 or refillsEvery() >= 1 then return R.hqDone or not hqPending(planFor(r)) end
		return true
	end

	-- nhặt crate kiểu Tele (đã thử ngon): chạm Hitbox crate của mình rồi tele về Zones.Skills. Trả true nếu đã xử lý
	-- tele tới crate: khoá 0.1s -> thả -> đứng 0.75s -> tele về Zones.Skills: khoá 0.1s -> thả -> đợi 0.75s
	Mode.teleCrate = function()
		local crate = sub(workspace, "Waves", "Crates", "Crate_" .. player.Name)
		local hb = crate and crate:FindFirstChild("Hitbox")
		local z = sub(workspace, "Waves", "Zones", "Skills", "Hitbox")
		if not (hb and hb:IsA("BasePart") and z and z:IsA("BasePart") and alive()) then return false end
		teleLock(Vector3.new(hb.Position.X, hb.Position.Y + hb.Size.Y / 2 + 4, hb.Position.Z), 0.1)
		task.wait(0.75) -- thả ra rồi đứng 0.75s ở crate
		if not alive() then return true end
		teleLock(z.Position, 0.1)
		task.wait(0.75) -- thả ra rồi đứng 0.75s ở Zones.Skills
		if Mode.rehold then Mode.rehold() end
		L("Crate: nhặt xong, đã tele tới Zones.Skills")
		return true
	end

	-- vote / Start Wave: thứ tự mỗi lần nghỉ = hết titan -> (nâng HQ / gear nếu bật) -> nhặt crate -> VOTE
	-- chờ tối đa VOTE_MAX_WAIT giây kể từ lúc hết titan, quá thì vote luôn (chống kẹt không bao giờ vote)
	local VOTE_MAX_WAIT = 60
	task.spawn(function()
		while true do
			task.wait(1)
			if Toggles.AutoVoteWaves and Toggles.AutoVoteWaves.Value and postRemote
				and game.PlaceId ~= LOBBY_PLACE then
				local ty = workspace:GetAttribute("Type")
				if ty == nil or ty == "Waves" then
					pcall(function()
						-- 1) còn titan: chưa vote
						if not Mode.waveResting(3) then return end
						local waited = os.clock() - (Mode.restAt or os.clock())
						if waited < VOTE_MAX_WAIT then
							-- 2) đang nhặt crate / còn crate chưa nhặt: chưa vote
							if Mode.lootingNow then return end
							if Toggles.AutoCrate and Toggles.AutoCrate.Value and AutoFarm and Mode.cratesLeft() > 0 then return end
							-- 3) đang nâng HQ / gear, hoặc còn việc nâng chưa làm: chưa vote
							if R.busy or not R.npcOk or Mode.taskBusy then return end
							if R.hadTitans and Toggles.AutoHQ and Toggles.AutoHQ.Value and R.round
								and not R.hqDone and hqPending(planFor(R.round)) then return end
							if Toggles.AutoUpgradeWaves and Toggles.AutoUpgradeWaves.Value and R.round and not Mode.waveGearOff
								and not R.gearDone and not (Toggles.AutoHQ and Toggles.AutoHQ.Value and pos10(R.round) > 6) then return end
						end
						postRemote:FireServer("Waves", "Update")
					end)
				end
			end
		end
	end)

end)()



-- Toàn bộ UI đã dựng xong: bây giờ mới load / bắt đầu lưu config
pcall(Mode.startAutoSave)

-- [7d3] mọi chức năng đã load xong -> chạy màn load giả (Eren) 5-7s rồi mới mở UI; Retry / Auto Start chỉ bật sau khi UI hiện
pcall(function() Library.StartIntro() end)
pcall(function() Library.StartIntro() end)
do -- [7d4] gỡ màn chờ + in thời gian test
	local env = (getgenv and getgenv()) or _G
	print(string.format("[DxZ test] màn chờ hiện ngay lúc execute | load THẬT xong sau %.2fs -> bắt đầu load giả", os.clock() - (env.DxZ_T0 or os.clock())))
	-- [v7e] có intro thì runIntro tự gỡ màn chờ khi Eren sẵn sàng; chỉ gỡ ngay khi tắt intro / bỏ qua animation
	if env.DxZ_NoIntro or env.DxZ_AutoSkip == true then
		if env.DxZBootKill then pcall(env.DxZBootKill) end
	end
end
