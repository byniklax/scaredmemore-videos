-- Menüs: Welt-Auswahl, Shop (mit 3D-Vorschau, Tagesangeboten und Robux-Seite),
-- Tagesbonus und Spielzeit-Geschenke.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Items = require(Shared.Items)
local Themes = require(Shared.Themes)
local UIKit = require(script.Parent.UIKit)
local Effects = require(script.Parent.Effects)

local player = Players.LocalPlayer
local request = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Request")
local C = UIKit.Colors
local new, label, panel, button = UIKit.new, UIKit.label, UIKit.panel, UIKit.button
local rgb = Color3.fromRGB

local Menus = {}

local gui: ScreenGui
local backdrop, window, content, titleLabel
local currentMenu = nil
local profile = nil
local toast = function(_text, _color) end
local onChanged = function() end

-- Anfrage an den Server (im Test ersetzbar)
function Menus.invoke(action, ...)
	return request:InvokeServer(action, ...)
end

local function ask(action, ...)
	local ok, result = pcall(Menus.invoke, action, ...)
	if ok then
		return result
	end
	return nil
end

function Menus.request(action, ...)
	return ask(action, ...)
end

function Menus.setProfile(p)
	profile = p
end

function Menus.isOpen()
	return currentMenu ~= nil
end

function Menus.current()
	return currentMenu
end

function Menus.close()
	currentMenu = nil
	if window then
		window.Visible = false
		backdrop.Visible = false
	end
	for _, c in content:GetChildren() do
		c:Destroy()
	end
end

local function openWindow(name, title, accent)
	Menus.close()
	currentMenu = name
	titleLabel.Text = title
	local s = window:FindFirstChildOfClass("UIStroke")
	if s then
		s.Color = accent or C.Gold
	end
	window.Visible = true
	backdrop.Visible = true
	UIKit.pop(window, 0.85)
end

function Menus.init(opts)
	toast = opts.toast or toast
	onChanged = opts.onChanged or onChanged
	gui = new("ScreenGui", {
		Name = "PuttPartyMenus",
		ResetOnSpawn = false,
		DisplayOrder = 5,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = UIKit.playerGui(),
	})
	backdrop = new("TextButton", {
		Name = "Hintergrund",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = rgb(0, 0, 0),
		BackgroundTransparency = 0.45,
		Text = "",
		AutoButtonColor = false,
		Visible = false,
		Parent = gui,
	})
	UIKit.onClick(backdrop, Menus.close)
	window = panel({
		Name = "Fenster",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromOffset(860, 560),
		BackgroundTransparency = 0.02,
		Visible = false,
		Parent = gui,
	}, 24)
	UIKit.stroke(window, C.Gold, 4)
	UIKit.gradient(window, rgb(255, 255, 255), rgb(200, 210, 235))
	UIKit.autoScale(window, 680, 0.42, 1)
	titleLabel = label({ Position = UDim2.fromOffset(20, 10), Size = UDim2.new(1, -100, 0, 46), Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Gold, Stroke = 2.5, Parent = window })
	button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(46, 46), Text = "✕", Color = C.Red, Parent = window }, Menus.close)
	content = new("Frame", { Name = "Inhalt", Position = UDim2.fromOffset(16, 64), Size = UDim2.new(1, -32, 1, -80), BackgroundTransparency = 1, Parent = window })
end

local function grid(parent, cellSize, padding)
	local scroll = new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = C.Gold,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = parent,
	})
	new("UIGridLayout", {
		CellSize = cellSize,
		CellPadding = UDim2.fromOffset(padding or 10, padding or 10),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = scroll,
	})
	UIKit.padding(scroll, 6)
	return scroll
end

---------------------------------------------------------------------------
-- Welt-Auswahl
---------------------------------------------------------------------------
function Menus.openPlay(onPlay)
	openWindow("play", "🎮 Wähle deine Welt", C.Green)
	local courses = ask("Courses") or (profile and profile.courses) or {}
	local holder = new("Frame", { Size = UDim2.new(1, 0, 1, -64), BackgroundTransparency = 1, Parent = content })
	local scroll = grid(holder, UDim2.fromOffset(255, 150), 10)
	local bar = panel({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 56), BackgroundColor3 = C.Panel, BackgroundTransparency = 0.1, Parent = content }, 14)
	local info = label({ Position = UDim2.fromOffset(14, 6), Size = UDim2.new(0.42, -14, 1, -12), Text = "Tippe auf eine Welt", TextXAlignment = Enum.TextXAlignment.Left, Stroke = 1.5, Parent = bar })
	local selected = nil
	local soloBtn = button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -236, 0.5, 0), Size = UDim2.fromOffset(200, 44), Text = "▶ Solo spielen", Color = C.Green, Parent = bar }, function()
		if selected and onPlay then
			onPlay("solo", selected.id)
		end
	end)
	local portalBtn = button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(214, 44), Text = "👥 Mit Freunden", Color = C.Purple, Parent = bar }, function()
		if selected and onPlay then
			onPlay("portal", selected.id)
		end
	end)
	soloBtn.Visible = false
	portalBtn.Visible = false

	local cards = {}
	for i, c in courses do
		local theme = Themes.get(c.theme)
		local card = new("TextButton", {
			LayoutOrder = i,
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = theme.accent,
			Parent = scroll,
		})
		UIKit.corner(card, 16)
		UIKit.gradient(card, theme.accent:Lerp(rgb(255, 255, 255), 0.25), theme.accent:Lerp(rgb(0, 0, 0), 0.35))
		local stroke = UIKit.stroke(card, rgb(255, 255, 255), 3, 0.6)
		label({ Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(60, 60), Text = c.icon or theme.icon, Parent = card })
		label({ Position = UDim2.fromOffset(70, 10), Size = UDim2.new(1, -78, 0, 30), Text = c.name, TextXAlignment = Enum.TextXAlignment.Left, Stroke = 2, Parent = card })
		label({ Position = UDim2.fromOffset(70, 42), Size = UDim2.new(1, -78, 0, 36), Text = c.tagline or "", TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Font = UIKit.FontBody, Stroke = 1, Parent = card })
		local stats = `Par {c.par}`
		if c.best then
			stats ..= ` · Bestes: {c.best}`
		end
		label({ Position = UDim2.fromOffset(10, 112), Size = UDim2.new(1, -20, 0, 26), Text = stats, TextXAlignment = Enum.TextXAlignment.Left, Stroke = 1.5, Parent = card })
		if c.completed then
			label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 84), Size = UDim2.fromOffset(28, 28), Text = "✅", Parent = card })
		end
		if not c.unlocked or not c.ready then
			local lock = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(0, 0, 0), BackgroundTransparency = 0.45, ZIndex = 3, Parent = card })
			UIKit.corner(lock, 16)
			label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -20, 0, 40), Text = c.unlocked and "⏳ Wird gebaut …" or `🔒 Ab Level {c.unlockLevel}`, ZIndex = 4, Stroke = 2, Parent = lock })
		end
		cards[c.id] = stroke
		UIKit.onClick(card, function()
			UIKit.playClick()
			selected = c
			for _, s in cards do
				s.Transparency = 0.6
				s.Color = rgb(255, 255, 255)
			end
			stroke.Transparency = 0
			stroke.Color = C.Gold
			info.Text = `{c.icon or ""} {c.name}`
			soloBtn.Visible = c.unlocked and c.ready
			portalBtn.Visible = true
			if not c.unlocked then
				info.Text = `🔒 {c.name}: ab Level {c.unlockLevel}. Mit einem Freund, der sie hat, geht's schon jetzt!`
			end
		end)
	end
end

---------------------------------------------------------------------------
-- Shop
---------------------------------------------------------------------------
local function viewport(parent, item)
	local vp = new("ViewportFrame", {
		Size = UDim2.new(1, -16, 0, 92),
		Position = UDim2.fromOffset(8, 8),
		BackgroundTransparency = 1,
		Ambient = rgb(200, 200, 200),
		LightColor = rgb(255, 255, 255),
		LightDirection = Vector3.new(-1, -1, -1),
		Parent = parent,
	})
	local world = new("WorldModel", { Parent = vp })
	local cam = new("Camera", { FieldOfView = 40, Parent = vp })
	vp.CurrentCamera = cam
	local function part(props)
		props.Anchored = true
		props.Parent = world
		return new("Part", props)
	end
	if item.category == "ball" then
		local b = item.ball
		local p = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2, Color = b.Color, Material = b.Material, Transparency = b.Transparency or 0, Reflectance = b.Reflectance or 0, CFrame = CFrame.new() })
		if b.Special == "fin" then
			part({ Size = Vector3.new(0.2, 1, 1.2), Color = rgb(90, 115, 145), CFrame = CFrame.new(0, 1.2, 0) })
		elseif b.Special == "eye" then
			part({ Shape = Enum.PartType.Ball, Size = Vector3.one, Color = rgb(60, 140, 255), CFrame = CFrame.new(0, 0, 0.62) })
			part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.55, Color = rgb(15, 15, 20), CFrame = CFrame.new(0, 0, 0.95) })
		end
		if b.Special == "rainbow" then
			task.spawn(function()
				while p.Parent do
					p.Color = Color3.fromHSV(os.clock() * 0.35 % 1, 0.85, 1)
					task.wait(0.05)
				end
			end)
		end
		cam.CFrame = CFrame.lookAt(Vector3.new(2.2, 1.4, 4.2), Vector3.zero)
	elseif item.category == "club" then
		local c = item.club
		part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 0.25, 0.25), Color = c.Shaft, Material = c.ShaftMaterial, CFrame = CFrame.new(0, 0.3, 0) * CFrame.Angles(0, 0, math.rad(70)) })
		part({ Size = Vector3.new(0.5, 0.45, 1.4), Color = c.Head, Material = c.HeadMaterial, CFrame = CFrame.new(0.7, -1.6, 0.3) })
		cam.CFrame = CFrame.lookAt(Vector3.new(0, 0, 6.2), Vector3.new(0, -0.3, 0))
	end
	-- langsam drehen
	local angle = math.random() * 6
	task.spawn(function()
		while vp.Parent do
			angle += 0.03
			local r = item.category == "club" and 6.2 or 4.6
			cam.CFrame = CFrame.lookAt(Vector3.new(math.sin(angle) * r, 1.2, math.cos(angle) * r), Vector3.new(0, -0.2, 0))
			task.wait(0.03)
		end
	end)
	return vp
end

local function preview(parent, item)
	if item.category == "ball" or item.category == "club" then
		return viewport(parent, item)
	end
	local box = panel({ Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 92), BackgroundColor3 = C.Darker, BackgroundTransparency = 0.3, Parent = parent }, 12)
	if item.category == "trail" then
		local t = item.trail
		if t.Off then
			label({ Size = UDim2.fromScale(1, 1), Text = "—", Parent = box })
		else
			local strip = panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.85, 0, 0, 22 * (t.Width or 1)), BackgroundColor3 = C.White, BackgroundTransparency = 0, Parent = box }, 11)
			if t.Rainbow then
				new("UIGradient", {
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, rgb(255, 60, 60)),
						ColorSequenceKeypoint.new(0.25, rgb(255, 220, 60)),
						ColorSequenceKeypoint.new(0.5, rgb(60, 220, 90)),
						ColorSequenceKeypoint.new(0.75, rgb(60, 140, 255)),
						ColorSequenceKeypoint.new(1, rgb(190, 80, 255)),
					}),
					Parent = strip,
				})
			else
				UIKit.gradient(strip, t.Colors[1], t.Colors[2], 0)
			end
		end
	elseif item.category == "effect" then
		local icons = { sparkle = "✨", confetti = "🎊", fireworks = "🎆", lightning = "⚡" }
		label({ Size = UDim2.fromScale(1, 0.7), Text = icons[item.effect.Style] or "✨", Parent = box })
		local dots = new("Frame", { Position = UDim2.fromScale(0, 0.72), Size = UDim2.fromScale(1, 0.22), BackgroundTransparency = 1, Parent = box })
		UIKit.list(dots, Enum.FillDirection.Horizontal, 4)
		for _, col in item.effect.Colors do
			local d = new("Frame", { Size = UDim2.fromOffset(14, 14), BackgroundColor3 = col, Parent = dots })
			UIKit.corner(d, 7)
		end
	elseif item.category == "title" then
		label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.92, 0, 0, 36), Text = item.title.Text, TextColor3 = item.title.Color, Stroke = 2, Parent = box })
	end
	return box
end

local shopTab = "featured"

function Menus.openShop(tab)
	shopTab = tab or shopTab
	openWindow("shop", "🛒 Pro-Shop", C.Blue)
	local inv = ask("Inventory")
	if not inv then
		label({ Size = UDim2.fromScale(1, 1), Text = "Daten werden geladen …", Parent = content })
		return
	end
	local tabs = new("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, Parent = content })
	UIKit.list(tabs, Enum.FillDirection.Horizontal, 6)
	local body = new("Frame", { Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 1, -54), BackgroundTransparency = 1, Parent = content })

	local tabDefs = { { key = "featured", name = "⭐ Angebote" } }
	for _, cat in Items.Categories do
		table.insert(tabDefs, { key = cat.key, name = cat.icon .. " " .. cat.name })
	end
	table.insert(tabDefs, { key = "robux", name = "💎 Robux" })
	for i, t in tabDefs do
		local active = t.key == shopTab
		button({ LayoutOrder = i, Size = UDim2.fromOffset(t.key == "effect" and 150 or 112, 42), Text = t.name, Color = active and C.Gold or C.PanelLight, TextColor3 = active and C.Darker or C.White, Parent = tabs }, function()
			Menus.openShop(t.key)
		end)
	end

	if shopTab == "robux" then
		Menus.robuxPage(body)
		return
	end

	local featuredPrice = {}
	for _, f in inv.featured do
		featuredPrice[f.id] = f.price
	end
	local list = {}
	if shopTab == "featured" then
		for _, f in inv.featured do
			table.insert(list, Items.get(f.id))
		end
	else
		for _, item in Items.List do
			if item.category == shopTab then
				table.insert(list, item)
			end
		end
	end

	local scroll
	if shopTab == "featured" then
		label({ Size = UDim2.new(1, 0, 0, 30), Text = `Heute 25 % billiger! Neue Angebote in {UIKit.time(inv.secondsToNewDay)}`, TextColor3 = C.Gold, Stroke = 1.5, Parent = body })
		local inner = new("Frame", { Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 1, -36), BackgroundTransparency = 1, Parent = body })
		scroll = grid(inner, UDim2.fromOffset(180, 214), 12)
	else
		scroll = grid(body, UDim2.fromOffset(150, 196), 10)
	end

	for i, item in list do
		local rarity = Items.Rarities[item.rarity] or Items.Rarities.common
		local cell = panel({ LayoutOrder = i, BackgroundColor3 = C.Panel, BackgroundTransparency = 0.05, Parent = scroll }, 14)
		UIKit.stroke(cell, rarity.color, 3, 0.1)
		UIKit.gradient(cell, rgb(255, 255, 255), rarity.color:Lerp(rgb(255, 255, 255), 0.5))
		preview(cell, item)
		label({ Position = UDim2.new(0, 6, 1, -92), Size = UDim2.new(1, -12, 0, 24), Text = item.name, Stroke = 1.5, Parent = cell })
		label({ Position = UDim2.new(0, 6, 1, -68), Size = UDim2.new(1, -12, 0, 16), Text = rarity.name, TextColor3 = rarity.color, Stroke = 1, Parent = cell })
		local owned = inv.owned[item.id] == true
		local isEquipped = inv.equipped[item.category] == item.id
		local text, color
		if isEquipped then
			text, color = "✔ Ausgerüstet", C.GreenDark
		elseif owned then
			text, color = "Ausrüsten", C.Blue
		elseif item.unlock then
			text, color = "🔒 " .. (Items.unlockText(item) or ""), C.Grey
		else
			local price = featuredPrice[item.id] or item.price
			text, color = "🪙 " .. UIKit.format(price), (inv.coins >= price) and C.Green or C.Orange
		end
		local b = button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -16, 0, 40), Text = text, Color = color, Parent = cell }, function()
			if isEquipped then
				return
			end
			if owned then
				local r = ask("Equip", item.id)
				if r and r.ok then
					toast(`{item.name} ausgerüstet!`, C.Green)
					onChanged()
					Menus.openShop(shopTab)
				end
				return
			end
			if item.unlock then
				toast(Items.unlockText(item) or "Noch gesperrt", C.Orange)
				return
			end
			local r = ask("Buy", item.id)
			if r and r.ok then
				Effects.play("Coins", 0.7, 1.2)
				toast(`🎉 {item.name} gekauft und ausgerüstet!`, C.Gold)
				onChanged()
				Menus.openShop(shopTab)
			else
				toast((r and r.reason) or "Kauf fehlgeschlagen", C.Orange)
				if r and r.reason and r.reason:find("fehlen") then
					task.delay(0.6, function()
						if currentMenu == "shop" then
							Menus.openShop("robux")
						end
					end)
				end
			end
		end)
		if featuredPrice[item.id] and not owned and item.price then
			local tag = panel({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(58, 24), BackgroundColor3 = C.Red, BackgroundTransparency = 0, ZIndex = 5, Parent = cell }, 8)
			label({ Size = UDim2.fromScale(1, 1), Text = "-25 %", ZIndex = 6, Parent = tag })
			label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -50), Size = UDim2.new(1, -16, 0, 16), RichText = true, Text = `<s>{UIKit.format(item.price)}</s>`, TextColor3 = C.Grey, Parent = cell })
		end
		b.ZIndex = 2
	end
end

-- Robux-Seite: Gamepasses und Münzpakete
function Menus.robuxPage(body)
	local M = Config.Monetization
	local scroll = grid(body, UDim2.fromOffset(250, 170), 12)
	local entries = {
		{ kind = "pass", key = "VIP", name = "⭐ VIP", text = "Goldener Ball, Schläger & Schweif, VIP-Titel, +50 % XP", color = C.Gold },
		{ kind = "pass", key = "DoubleCoins", name = "🪙 x2 Münzen", text = "Für immer doppelte Münzen nach jeder Runde", color = C.Green },
	}
	local packs = {}
	for key, p in M.Products do
		table.insert(packs, { key = key, coins = p.coins, id = p.id })
	end
	table.sort(packs, function(a, b)
		return a.coins < b.coins
	end)
	for _, p in packs do
		table.insert(entries, { kind = "product", key = p.key, id = p.id, name = `🪙 {UIKit.format(p.coins)} Münzen`, text = "Sofort auf dein Konto", color = C.Blue })
	end
	for i, e in entries do
		local id = e.kind == "pass" and M.GamePasses[e.key] or e.id
		local cell = panel({ LayoutOrder = i, BackgroundColor3 = C.Panel, BackgroundTransparency = 0.05, Parent = scroll }, 16)
		UIKit.stroke(cell, e.color, 3)
		label({ Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 36), Text = e.name, TextColor3 = e.color, Stroke = 2, Parent = cell })
		label({ Position = UDim2.fromOffset(12, 48), Size = UDim2.new(1, -24, 0, 56), Text = e.text, TextWrapped = true, Font = UIKit.FontBody, Parent = cell })
		local owned = e.kind == "pass" and player:GetAttribute("Pass_" .. e.key) == true
		local available = id and id ~= 0
		local text = owned and "✔ Gekauft" or (available and "Kaufen" or "Bald verfügbar")
		button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -24, 0, 42), Text = text, Color = (available and not owned) and C.Green or C.Grey, Parent = cell }, function()
			if owned or not available then
				return
			end
			pcall(function()
				if e.kind == "pass" then
					MarketplaceService:PromptGamePassPurchase(player, id)
				else
					MarketplaceService:PromptProductPurchase(player, id)
				end
			end)
		end)
		-- Preis aus dem Marktplatz holen
		if available then
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfo(id, e.kind == "pass" and Enum.InfoType.GamePass or Enum.InfoType.Product)
				end)
				if ok and info and info.PriceInRobux and cell.Parent and not owned then
					local b = cell:FindFirstChildOfClass("TextButton")
					if b then
						UIKit.setButtonText(b, ` {info.PriceInRobux} Robux`)
					end
				end
			end)
		end
	end
end

---------------------------------------------------------------------------
-- Tagesbonus
---------------------------------------------------------------------------
function Menus.openDaily()
	openWindow("daily", "📅 Tagesbonus", C.Orange)
	local status = ask("DailyStatus")
	if not status then
		label({ Size = UDim2.fromScale(1, 1), Text = "Daten werden geladen …", Parent = content })
		return
	end
	label({ Size = UDim2.new(1, 0, 0, 34), Text = `Jeden Tag reinschauen! Serie: {status.streak} {status.streak == 1 and "Tag" or "Tage"} 🔥`, Stroke = 1.5, Parent = content })
	local row = new("Frame", { Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 0, 200), BackgroundTransparency = 1, Parent = content })
	UIKit.list(row, Enum.FillDirection.Horizontal, 10)
	for day, coins in status.rewards do
		local isNext = day == status.nextDay
		local done = day < status.nextDay or (not status.available and day == status.nextDay - 1)
		local cell = panel({ LayoutOrder = day, Size = UDim2.fromOffset(day == 7 and 130 or 102, day == 7 and 190 or 160), BackgroundColor3 = isNext and C.Orange or C.Panel, BackgroundTransparency = 0.05, Parent = row }, 14)
		UIKit.stroke(cell, isNext and C.Gold or C.PanelLight, 3)
		label({ Position = UDim2.fromOffset(6, 8), Size = UDim2.new(1, -12, 0, 26), Text = `Tag {day}`, Stroke = 1.5, Parent = cell })
		label({ Position = UDim2.fromOffset(6, 40), Size = UDim2.new(1, -12, 0, 56), Text = day == 7 and "💰" or "🪙", Parent = cell })
		label({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -10), Size = UDim2.new(1, -12, 0, 30), Text = UIKit.format(coins), TextColor3 = C.Gold, Stroke = 1.5, Parent = cell })
		if done then
			label({ Size = UDim2.fromScale(1, 1), Text = "✅", TextTransparency = 0.1, ZIndex = 3, Parent = cell })
		end
	end
	local claim = button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(320, 64),
		Text = status.available and "🎁 Abholen!" or `Nächster Bonus in {UIKit.time(status.secondsUntil)}`,
		Color = status.available and C.Green or C.Grey,
		Parent = content,
	}, function()
		if not status.available then
			return
		end
		local r = ask("ClaimDaily")
		if r and r.ok then
			Effects.play("Coins", 0.8, 1.1)
			toast(`🎉 +{r.amount} Münzen! Serie: {r.streak} Tage`, C.Gold)
			onChanged()
			Menus.openDaily()
		elseif r then
			toast(r.reason or "Schon abgeholt", C.Orange)
		end
	end)
	if status.available then
		UIKit.pop(claim, 0.7)
	end
end

---------------------------------------------------------------------------
-- Spielzeit-Geschenke
---------------------------------------------------------------------------
function Menus.openGifts()
	openWindow("gifts", "🎁 Geschenke fürs Spielen", C.Pink)
	local gifts = ask("GiftStatus") or {}
	local fetched = os.clock()
	label({ Size = UDim2.new(1, 0, 0, 30), Text = "Je länger du spielst, desto mehr Geschenke!", Stroke = 1.5, Parent = content })
	local row = new("Frame", { Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 1, -50), BackgroundTransparency = 1, Parent = content })
	UIKit.list(row, Enum.FillDirection.Horizontal, 12)
	for _, g in gifts do
		local cell = panel({ LayoutOrder = g.index, Size = UDim2.fromOffset(148, 260), BackgroundColor3 = C.Panel, BackgroundTransparency = 0.05, Parent = row }, 16)
		UIKit.stroke(cell, C.Pink, 3, 0.2)
		label({ Position = UDim2.fromOffset(6, 10), Size = UDim2.new(1, -12, 0, 70), Text = g.claimed and "📭" or "🎁", Parent = cell })
		label({ Position = UDim2.fromOffset(6, 86), Size = UDim2.new(1, -12, 0, 34), Text = "🪙 " .. UIKit.format(g.coins), TextColor3 = C.Gold, Stroke = 1.5, Parent = cell })
		label({ Position = UDim2.fromOffset(6, 124), Size = UDim2.new(1, -12, 0, 22), Text = `nach {math.floor(g.seconds / 60)} Min.`, Font = UIKit.FontBody, Parent = cell })
		local b
		b = button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(1, -20, 0, 46), Text = "", Color = C.Grey, Parent = cell }, function()
			local left = g.remaining - (os.clock() - fetched)
			if g.claimed or left > 0 then
				return
			end
			local r = ask("ClaimGift", g.index)
			if r and r.ok then
				Effects.play("Coins", 0.8, 1.2)
				toast(`🎁 +{r.amount} Münzen!`, C.Gold)
				onChanged()
				Menus.openGifts()
			end
		end)
		task.spawn(function()
			while b.Parent do
				local left = g.remaining - (os.clock() - fetched)
				if g.claimed then
					UIKit.setButtonText(b, "Abgeholt")
					b.BackgroundColor3 = C.Grey
				elseif left <= 0 then
					UIKit.setButtonText(b, "Abholen!")
					b.BackgroundColor3 = C.Green
				else
					UIKit.setButtonText(b, UIKit.time(left))
					b.BackgroundColor3 = C.Grey
				end
				task.wait(0.5)
			end
		end)
	end
end

return Menus
