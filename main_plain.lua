-- Dah Aim Trainer hub. Built against place 97314337060060, place version 2425.
-- Menu: built-in Nosr UI, no downloads. RightCtrl hides it. Q selects a player, End unloads.
local UNIVERSE_ID = 10215335810
if game.GameId ~= UNIVERSE_ID then
	warn("[dat_hub] wrong game, universe " .. tostring(game.GameId))
	return
end
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()
-------------------------------------------------- MOBILE DETECT
-- Phones get taller rows and the menu scales to fit the screen.
-------------------------------------------------- EXECUTOR CHECK
-- Asks the executor what it can actually do instead of guessing from its
-- name, supplies safe stand-ins for common gaps, and records what is missing
-- so those features can be locked with a reason.
local X: any = (function()
	local function fn(value: any): any
		return if typeof(value) == "function" then value else nil
	end
	local sync: any = typeof(syn) == "table" and syn or {}
	local flux: any = typeof(fluxus) == "table" and fluxus or {}
	local api: any = {
		getgenv = fn(getgenv),
		gethui = fn(gethui),
		hookmetamethod = fn(hookmetamethod),
		getnamecallmethod = fn(getnamecallmethod),
		filtergc = fn(filtergc),
		getgc = fn(getgc),
		fireclickdetector = fn(fireclickdetector),
		mouse1click = fn(mouse1click),
		mousemoverel = fn(mousemoverel),
		isrbxactive = fn(isrbxactive) or fn(iswindowactive),
		writefile = fn(writefile),
		readfile = fn(readfile),
		isfile = fn(isfile),
		isfolder = fn(isfolder),
		makefolder = fn(makefolder),
		listfiles = fn(listfiles),
		delfile = fn(delfile),
		getcustomasset = fn(getcustomasset) or fn(getsynasset),
		queue = fn(queue_on_teleport) or fn(queueonteleport) or fn(sync.queue_on_teleport) or fn(flux.queue_on_teleport),
		identify = fn(identifyexecutor) or fn(getexecutorname),
	}
	local X: any = { api = api, caps = {} }
	X.t0, X.marks = os.clock(), {}
	function X.mark(name: string)
		table.insert(X.marks, string.format("%s %.2fs", name, os.clock() - X.t0))
	end
	local caps = X.caps
	local input = game:GetService("UserInputService")

	-- who and where
	local okPlatform, platform = pcall(function()
		return input:GetPlatform()
	end)
	X.platform = "Unknown"
	if okPlatform then
		X.platform = (string.gsub(tostring(platform), "Enum%.Platform%.", ""))
	end
	X.mobile = (okPlatform and (platform == Enum.Platform.Android or platform == Enum.Platform.IOS))
		or (input.TouchEnabled and not input.KeyboardEnabled)
	X.mobile = X.mobile == true
	X.name, X.version = "Unknown executor", ""
	if api.identify then
		local ok, a, b = pcall(api.identify)
		if ok and a ~= nil then
			X.name = tostring(a)
			X.version = b ~= nil and tostring(b) or ""
		end
	end

	-- what it can really do (probed, not assumed from the name)
	caps.hook = api.hookmetamethod ~= nil and api.getnamecallmethod ~= nil
	caps.gc = api.filtergc ~= nil or api.getgc ~= nil
	caps.queue = api.queue ~= nil
	caps.fireclick = api.fireclickdetector ~= nil
	caps.mouse = api.mousemoverel ~= nil
	caps.drawing = false
	if typeof(Drawing) == "table" and typeof(Drawing.new) == "function" then
		caps.drawing = (pcall(function()
			local probe = Drawing.new("Square")
			probe:Remove()
		end))
	end
	caps.files = false
	if api.writefile and api.readfile and api.isfile and api.makefolder and api.isfolder then
		caps.files = (pcall(function()
			if not api.isfolder("DatHub") then
				api.makefolder("DatHub")
			end
			api.writefile("DatHub/.probe", "ok")
			assert(api.readfile("DatHub/.probe") == "ok")
			if api.delfile then
				api.delfile("DatHub/.probe")
			end
		end))
	end
	caps.assets = caps.files and api.getcustomasset ~= nil and api.listfiles ~= nil

	-- stand-ins
	function X.getgenv(): any
		if api.getgenv then
			return api.getgenv()
		end
		return _G
	end
	function X.gethui(): Instance
		if api.gethui then
			local ok, result = pcall(api.gethui)
			if ok and result then
				return result
			end
		end
		local ok, core = pcall(function()
			return game:GetService("CoreGui")
		end)
		if ok and pcall(function()
			local probe = Instance.new("Folder")
			probe.Parent = core
			probe:Destroy()
		end) then
			return core
		end
		return LocalPlayer:WaitForChild("PlayerGui")
	end
	function X.isActive(): boolean
		if api.isrbxactive then
			local ok, result = pcall(api.isrbxactive)
			if ok then
				return result
			end
		end
		return true
	end
	function X.click(tool: Instance?)
		if api.mouse1click then
			api.mouse1click()
		elseif tool then
			pcall(function()
				(tool :: any):Activate()
			end)
		end
	end
	function X.hook(target: any, meta: string, replacement: any): any
		if not api.hookmetamethod then
			return nil
		end
		local ok, old = pcall(api.hookmetamethod, target, meta, replacement)
		if ok then
			return old
		end
		caps.hook = false
		return nil
	end
	function X.gcFind(keys: { string }): { any }
		if api.filtergc then
			local ok, found = pcall(api.filtergc, "table", { Keys = keys }, false)
			if ok and type(found) == "table" then
				return found
			end
		end
		local out = {}
		if api.getgc then
			local ok, all = pcall(api.getgc, true)
			if ok and type(all) == "table" then
				for _, value in all do
					if type(value) == "table" then
						local good = true
						for _, key in keys do
							if rawget(value, key) == nil then
								good = false
								break
							end
						end
						if good then
							out[#out + 1] = value
						end
					end
				end
			end
		end
		return out
	end
	-- phones have no mouse: aim from the middle of the screen
	function X.aimPoint(): Vector2
		if X.mobile then
			local camera = workspace.CurrentCamera
			local size = camera and camera.ViewportSize or Vector2.new(960, 540)
			return Vector2.new(size.X / 2, size.Y / 2)
		end
		return input:GetMouseLocation()
	end
	function X.centerTarget(): Instance?
		local camera = workspace.CurrentCamera
		if not camera then
			return nil
		end
		local size = camera.ViewportSize
		local ray = camera:ViewportPointToRay(size.X / 2, size.Y / 2)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { LocalPlayer.Character }
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
		return hit and hit.Instance
	end

	-- game overlays always draw above menus: hide the few that would land on ours
	function X.hideIfCovered(object: any, kind: string, low: Vector2, high: Vector2)
		if not object.Visible then
			return
		end
		local p = object.Position
		local x1, y1, x2, y2
		if kind == "Circle" then
			local r = object.Radius
			x1, y1, x2, y2 = p.X - r, p.Y - r, p.X + r, p.Y + r
		else
			local s = object.TextBounds
			local half = object.Center and s.X / 2 or 0
			x1, y1, x2, y2 = p.X - half, p.Y, p.X - half + s.X, p.Y + s.Y
		end
		if x2 >= low.X and x1 <= high.X and y2 >= low.Y and y1 <= high.Y then
			object.Visible = false
		end
	end
	X.prof = { render = 0, frames = 0 }

	-- without a Drawing library the circle and text overlays still work, drawn as GUI
	local overlay: ScreenGui? = nil
	local inset = 0
	local function layer(): ScreenGui
		if overlay and overlay.Parent then
			return overlay
		end
		local gui = Instance.new("ScreenGui")
		gui.Name = "NosrOverlay"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = false
		gui.DisplayOrder = 400
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.Parent = X.gethui()
		overlay = gui
		pcall(function()
			inset = game:GetService("GuiService"):GetGuiInset().Y
		end)
		return gui
	end
	local function shimObject(kind: string): any
		local store: any = {
			Visible = false, Color = Color3.new(1, 1, 1), Transparency = 1, Thickness = 1, Filled = false,
			Position = Vector2.zero, Size = 14, Text = "", Center = false, Outline = false, Radius = 8,
		}
		local view: any, edge: any = nil, nil
		if kind == "Circle" then
			view = Instance.new("Frame")
			view.BackgroundTransparency = 1
			view.BorderSizePixel = 0
			view.AnchorPoint = Vector2.new(0.5, 0.5)
			Instance.new("UICorner", view).CornerRadius = UDim.new(1, 0)
			edge = Instance.new("UIStroke", view)
		elseif kind == "Text" then
			view = Instance.new("TextLabel")
			view.BackgroundTransparency = 1
			view.BorderSizePixel = 0
			view.Font = Enum.Font.BuilderSansMedium
			view.TextXAlignment = Enum.TextXAlignment.Left
			view.TextYAlignment = Enum.TextYAlignment.Top
			view.AutomaticSize = Enum.AutomaticSize.XY
			view.Size = UDim2.fromOffset(0, 0)
		end
		local function apply()
			if not view then
				return
			end
			if not store.Visible then
				view.Visible = false
				return
			end
			if not view.Parent then
				view.Parent = layer()
			end
			view.Visible = true
			local p = store.Position
			if kind == "Circle" then
				local r = store.Radius
				view.Size = UDim2.fromOffset(r * 2, r * 2)
				view.Position = UDim2.fromOffset(p.X, p.Y - inset)
				edge.Color = store.Color
				edge.Thickness = store.Thickness
				edge.Transparency = 1 - store.Transparency
				view.BackgroundColor3 = store.Color
				view.BackgroundTransparency = store.Filled and (1 - store.Transparency) or 1
			else
				view.Text = tostring(store.Text)
				view.TextSize = store.Size
				view.TextColor3 = store.Color
				view.TextTransparency = 1 - store.Transparency
				view.TextStrokeTransparency = store.Outline and 0.4 or 1
				view.AnchorPoint = Vector2.new(store.Center and 0.5 or 0, 0)
				view.Position = UDim2.fromOffset(p.X, p.Y - inset)
			end
		end
		local object: any = {}
		setmetatable(object, {
			__index = function(_, key)
				if key == "Remove" or key == "Destroy" then
					return function()
						if view then
							view:Destroy()
							view = nil
						end
					end
				elseif key == "TextBounds" and view then
					return view.TextBounds
				end
				return store[key]
			end,
			__newindex = function(_, key, value)
				store[key] = value
				apply()
			end,
		})
		return object
	end
	X.Drawing = caps.drawing and Drawing or { new = shimObject }
	function X.cleanup()
		if overlay then
			overlay:Destroy()
			overlay = nil
		end
	end
	return X
end)()
local IS_MOBILE, MOBILE_REASON = X.mobile, X.name
-- Forward declaration: pickCenter is defined much later in the file (after
-- getRig, Selected, setMode, etc. are all in scope), but the Targets tab
-- "Pick centered target" button needs to reference it at tab-build time.
-- Luau captures this upvalue at closure creation; the assignment happens
-- later and the closure resolves it correctly at click time.
local pickCenter: (() -> ())? = nil
-------------------------------------------------- MENU LIBRARY
local Fluent = (function()
-- Self-contained menu. It answers the same calls the hub made to Fluent
-- (CreateWindow/AddTab/Add*/Notify/OnChanged/SetValue), with no downloads.
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local C = {
	bg = Color3.fromRGB(17, 18, 20),
	side = Color3.fromRGB(12, 13, 15),
	panel = Color3.fromRGB(23, 24, 28),
	card = Color3.fromRGB(23, 24, 28),
	hover = Color3.fromRGB(29, 31, 35),
	field = Color3.fromRGB(38, 40, 46),
	line = Color3.fromRGB(34, 36, 40),
	stroke = Color3.fromRGB(46, 49, 54),
	text = Color3.fromRGB(230, 231, 233),
	sub = Color3.fromRGB(162, 166, 173),
	dim = Color3.fromRGB(107, 111, 118),
	accent = Color3.fromRGB(230, 231, 233),
	accentText = Color3.fromRGB(230, 231, 233),
	accentSoft = Color3.fromRGB(38, 40, 46),
	danger = Color3.fromRGB(232, 98, 108),
	dangerSoft = Color3.fromRGB(52, 27, 31),
	white = Color3.fromRGB(255, 255, 255),
	black = Color3.fromRGB(0, 0, 0),
}
local REG = Enum.Font.BuilderSans
local MED = Enum.Font.BuilderSansMedium
local BOLD = Enum.Font.BuilderSansBold
local CENTER = Enum.TextXAlignment.Center
local RIGHT = Enum.TextXAlignment.Right
local TRUNCATE = Enum.TextTruncate.AtEnd
local AUTO_Y = Enum.AutomaticSize.Y

local function new(class: string, props: { [string]: any }): any
	local inst = Instance.new(class)
	for key, value in props do
		if key ~= "Parent" then
			(inst :: any)[key] = value
		end
	end
	inst.Parent = props.Parent
	return inst
end
local function merge(base: { [string]: any }, extra: { [string]: any }?): { [string]: any }
	if extra then
		for key, value in extra do
			base[key] = value
		end
	end
	return base
end
local function box(parent, props)
	return new("Frame", merge({ Parent = parent, BorderSizePixel = 0, BackgroundColor3 = C.card }, props))
end
local function clear(parent, props)
	return box(parent, merge({ BackgroundTransparency = 1 }, props))
end
local function press(parent, props)
	return new("TextButton", merge({
		Parent = parent, BorderSizePixel = 0, BackgroundTransparency = 1,
		AutoButtonColor = false, Text = "", BackgroundColor3 = C.card,
	}, props))
end
local function label(parent, str, props)
	return new("TextLabel", merge({
		Parent = parent, Text = str, BackgroundTransparency = 1, BorderSizePixel = 0,
		Font = REG, TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left,
	}, props))
end
local function textbox(parent, props)
	return new("TextBox", merge({
		Parent = parent, Text = "", BackgroundTransparency = 1, BorderSizePixel = 0, Font = REG,
		TextSize = 13, TextColor3 = C.text, PlaceholderColor3 = C.dim, ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, props))
end
local function corner(inst, radius: number?)
	new("UICorner", { Parent = inst, CornerRadius = radius and UDim.new(0, radius) or UDim.new(1, 0) })
	return inst
end
local function stroke(inst, color: Color3?, transparency: number?, thickness: number?)
	return new("UIStroke", {
		Parent = inst, Color = color or C.stroke, Transparency = transparency or 0,
		Thickness = thickness or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end
local function tween(inst, time: number, goal, style: Enum.EasingStyle?, direction: Enum.EasingDirection?)
	local t = TweenService:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Quint,
		direction or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end
local function safe(fn, ...)
	if fn then
		local ok, err = pcall(fn, ...)
		if not ok then
			warn("[Nosr UI] " .. tostring(err))
		end
	end
end
local function isPress(i: InputObject): boolean
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end
local function isMove(i: InputObject): boolean
	return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch
end
local function textHeight(str: string, size: number, font: Enum.Font, width: number): number
	local ok, result = pcall(function()
		return TextService:GetTextSize(str, size, font, Vector2.new(width, 1000))
	end)
	return ok and result.Y or size
end

---------------------------------------------------------------- icons (drawn, no glyphs or images)
local function icon(parent, name: string, color: Color3, px: number?)
	local size = px or 20
	local root = clear(parent, { Size = UDim2.fromOffset(size, size) })
	local parts = {}
	local function shape(x, y, w, h, rot: number?, radius: number?)
		local f = box(root, {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x / 20, y / 20),
			Size = UDim2.fromScale(w / 20, h / 20), Rotation = rot or 0, BackgroundColor3 = color,
		})
		corner(f, radius)
		table.insert(parts, { f, "BackgroundColor3" })
	end
	local function ring(x, y, w, h)
		local f = clear(root, {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x / 20, y / 20),
			Size = UDim2.fromScale(w / 20, h / 20),
		})
		corner(f)
		table.insert(parts, { stroke(f, color, 0, math.max(1.5, size / 11)), "Color" })
	end
	if name == "home" then
		shape(6.2, 6.6, 10.5, 2, -39); shape(13.8, 6.6, 10.5, 2, 39)
		shape(5, 13.4, 2, 9); shape(15, 13.4, 2, 9); shape(10, 17, 12, 2)
	elseif name == "crosshair" then
		ring(10, 10, 10, 10); shape(10, 10, 3.5, 3.5)
		shape(10, 2.5, 2, 5); shape(10, 17.5, 2, 5); shape(2.5, 10, 5, 2); shape(17.5, 10, 5, 2)
	elseif name == "person" then
		shape(10, 5.5, 7.5, 7.5); shape(10, 15, 14, 7.5, 0, 4)
	elseif name == "eye" then
		ring(10, 10, 15, 9); shape(10, 10, 5, 5)
	elseif name == "chevrons" then
		shape(6, 7.2, 8, 2.2, 45); shape(6, 12.8, 8, 2.2, -45)
		shape(13, 7.2, 8, 2.2, 45); shape(13, 12.8, 8, 2.2, -45)
	elseif name == "grid" then
		shape(6, 6, 6.5, 6.5, 0, 2); shape(14, 6, 6.5, 6.5, 0, 2)
		shape(6, 14, 6.5, 6.5, 0, 2); shape(14, 14, 6.5, 6.5, 0, 2)
	elseif name == "signal" then
		shape(3.5, 15.5, 3, 5, 0, 1); shape(8, 13.5, 3, 9, 0, 1)
		shape(12.5, 11.5, 3, 13, 0, 1); shape(17, 10, 3, 16, 0, 1)
	elseif name == "sliders" then
		shape(10, 4.5, 17, 2); shape(10, 10, 17, 2); shape(10, 15.5, 17, 2)
		shape(13, 4.5, 5.5, 5.5); shape(6.5, 10, 5.5, 5.5); shape(12, 15.5, 5.5, 5.5)
	elseif name == "search" then
		ring(8.5, 8.5, 9, 9); shape(14.8, 14.8, 7, 2.2, 45)
	elseif name == "close" then
		shape(10, 10, 15, 2.2, 45); shape(10, 10, 15, 2.2, -45)
	elseif name == "minimize" then
		shape(10, 10, 14, 2.2)
	elseif name == "down" then
		shape(7, 10, 8, 2.2, 45); shape(13, 10, 8, 2.2, -45)
	elseif name == "right" then
		shape(10, 7, 8, 2.2, 45); shape(10, 13, 8, 2.2, -45)
	elseif name == "check" then
		shape(6, 11.5, 6.5, 2.6, 45); shape(12.6, 9.8, 11.5, 2.6, -48)
	elseif name == "stop" then
		shape(10, 10, 11, 11, 0, 3)
	end
	local handle = { Root = root }
	function handle.Color(c: Color3, time: number?)
		for _, part in parts do
			if time then
				tween(part[1], time, { [part[2]] = c })
			else
				(part[1] :: any)[part[2]] = c
			end
		end
	end
	return handle
end
local function centre(handle)
	handle.Root.AnchorPoint = Vector2.new(0.5, 0.5)
	handle.Root.Position = UDim2.fromScale(0.5, 0.5)
	return handle
end
local function rightAlign(handle, inset: number)
	handle.Root.AnchorPoint = Vector2.new(1, 0.5)
	handle.Root.Position = UDim2.new(1, -inset, 0.5, 0)
	return handle
end

---------------------------------------------------------------- core
local Library = { Options = {}, Unloaded = false }
local connections, guis = {}, {}
local drag = nil
local inputBound = false
local toastStack, toastCount = nil, 0
local painters = {} -- re-run when the accent colour changes
local panels, panelAlpha = {}, 0.12 -- solid backing behind options

local function bind(signal, fn)
	local c = signal:Connect(fn)
	table.insert(connections, c)
	return c
end
local function bindInput()
	if inputBound then
		return
	end
	inputBound = true
	bind(UserInputService.InputChanged, function(i)
		if drag and isMove(i) then
			safe(drag.move, i)
		end
	end)
	bind(UserInputService.InputEnded, function(i)
		if drag and isPress(i) then
			local finished = drag
			drag = nil
			safe(finished.done)
		end
	end)
end
local function newGui(name: string, order: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = order
	local ok = pcall(function()
		gui.Parent = (typeof(gethui) == "function" and gethui()) or game:GetService("CoreGui")
	end)
	if not ok then
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	end
	table.insert(guis, gui)
	return gui
end
local function draggable(handle, target, blocked)
	local state = { moved = false }
	handle.InputBegan:Connect(function(i)
		if not isPress(i) or (blocked and blocked(i)) then
			return
		end
		local from, at = i.Position, target.Position
		state.moved = false
		drag = {
			move = function(m)
				local d = m.Position - from
				if math.abs(d.X) + math.abs(d.Y) > 5 then
					state.moved = true
				end
				target.Position = UDim2.new(at.X.Scale, at.X.Offset + d.X, at.Y.Scale, at.Y.Offset + d.Y)
			end,
		}
	end)
	return state
end
local function logo(parent, size: number, position: UDim2)
	local mark = corner(box(parent, {
		Size = UDim2.fromOffset(size, size), Position = position, BackgroundColor3 = C.accent,
	}), math.floor(size * 0.3))
	-- the N is drawn, not typed: a font's own spacing never centres it exactly
	local wide, tall = 2 * math.floor(size * 0.2 + 0.5), 2 * math.floor(size * 0.23 + 0.5)
	local thick = math.max(2, math.floor(size * 0.1 + 0.5))
	local left, top = (size - wide) / 2, (size - tall) / 2
	for _, x in { left, left + wide - thick } do
		box(mark, { Position = UDim2.fromOffset(x, top), Size = UDim2.fromOffset(thick, tall), BackgroundColor3 = C.bg })
	end
	local run, rise = wide - thick, tall - thick
	box(mark, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = C.bg,
		Size = UDim2.fromOffset(math.floor(math.sqrt(run * run + rise * rise) + 0.5), thick), Rotation = math.deg(math.atan2(rise, run)),
	})
	return mark
end
local function newOption(kind: string, id: string, o)
	local opt = { Type = kind, Title = o.Title, Callback = o.Callback, _listeners = {} }
	function opt:OnChanged(fn)
		table.insert(self._listeners, fn)
		safe(fn, self.Value)
	end
	function opt:_fire()
		safe(self.Callback, self.Value)
		for _, fn in self._listeners do
			safe(fn, self.Value)
		end
	end
	Library.Options[id] = opt
	return opt
end

---------------------------------------------------------------- key screen
function Library:KeyPrompt(opts)
	bindInput()
	local gui = newGui("NosrKeyPrompt", 2000)
	local shade = box(gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.black, BackgroundTransparency = 1 })
	tween(shade, 0.25, { BackgroundTransparency = 0.45 })
	local card = corner(box(gui, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(360, 206), BackgroundColor3 = C.bg, Active = true,
	}), 14)
	stroke(card)
	local camera = workspace.CurrentCamera
	local fit = camera and math.min(1, (camera.ViewportSize.X - 24) / 360, (camera.ViewportSize.Y - 24) / 206) or 1
	local scale = new("UIScale", { Parent = card, Scale = fit * 0.9 })
	tween(scale, 0.35, { Scale = fit }, Enum.EasingStyle.Back)
	logo(card, 36, UDim2.fromOffset(20, 20))
	label(card, opts.Title, { Position = UDim2.fromOffset(68, 20), Size = UDim2.fromOffset(260, 19), Font = BOLD, TextSize = 19 })
	label(card, "Enter your access key", { Position = UDim2.fromOffset(68, 40), Size = UDim2.fromOffset(260, 16), TextSize = 13, TextColor3 = C.sub })
	local field = corner(box(card, { Position = UDim2.fromOffset(20, 74), Size = UDim2.new(1, -40, 0, 40), BackgroundColor3 = C.panel }), 9)
	local edge = stroke(field, C.line)
	local entry = textbox(field, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0), PlaceholderText = "DAT_...", TextSize = 15 })
	local problem = label(card, "", { Position = UDim2.fromOffset(20, 120), Size = UDim2.new(1, -40, 0, 16), TextSize = 12, TextColor3 = C.danger })
	local result = nil
	local function submit()
		local typed = (entry.Text:gsub("^%s+", ""):gsub("%s+$", ""))
		if typed == opts.Key then
			result = true
		else
			problem.Text = "That key didn't work."
			edge.Color = C.danger
			entry.Text = ""
		end
	end
	local function choice(text, position, size, color, textColor, fn)
		local b = corner(press(card, {
			Position = position, Size = size, BackgroundTransparency = 0, BackgroundColor3 = color,
			Text = text, Font = BOLD, TextSize = 14, TextColor3 = textColor,
		}), 9)
		b.Activated:Connect(fn)
	end
	choice("Cancel", UDim2.new(0, 20, 1, -56), UDim2.fromOffset(100, 36), C.field, C.sub, function()
		result = false
	end)
	choice("Unlock", UDim2.new(1, -170, 1, -56), UDim2.fromOffset(150, 36), C.accent, C.bg, submit)
	entry.Focused:Connect(function()
		edge.Color = C.accent
	end)
	entry.FocusLost:Connect(function(enter)
		if enter then
			submit()
		end
	end)
	task.delay(0.15, function()
		if entry.Parent then
			entry:CaptureFocus()
		end
	end)
	while result == nil and gui.Parent do
		task.wait(0.05)
	end
	gui:Destroy()
	return result == true
end

---------------------------------------------------------------- notifications
function Library:Notify(o)
	if self.Unloaded then
		return
	end
	if not toastStack then
		local gui = newGui("NosrToasts", 1100)
		toastStack = clear(gui, {
			AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16), Size = UDim2.new(0, 286, 1, -32),
		})
		new("UIListLayout", {
			Parent = toastStack, SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 8),
		})
	end
	local duration = o.Duration or 5
	toastCount += 1
	local slot = clear(toastStack, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, LayoutOrder = toastCount })
	local card = corner(press(slot, {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, Position = UDim2.fromOffset(320, 0),
		BackgroundTransparency = 0.03, BackgroundColor3 = C.panel,
	}), 10)
	stroke(card)
	new("UIPadding", {
		Parent = card, PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14),
	})
	new("UIListLayout", { Parent = card, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) })
	label(card, tostring(o.Title or ""), { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 17), Font = BOLD, TextSize = 14, TextTruncate = TRUNCATE })
	label(card, tostring(o.Content or ""), { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, TextSize = 13, TextColor3 = C.sub, TextWrapped = true })
	local track = clear(card, { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 6) })
	local fill = corner(box(track, { Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = C.accent }))
	tween(fill, duration, { Size = UDim2.new(0, 0, 0, 2) }, Enum.EasingStyle.Linear)
	tween(card, 0.35, { Position = UDim2.new() })
	local gone = false
	local function dismiss()
		if gone then
			return
		end
		gone = true
		tween(card, 0.25, { Position = UDim2.fromOffset(320, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		task.delay(0.27, function()
			slot:Destroy()
		end)
	end
	card.Activated:Connect(dismiss)
	task.delay(duration, dismiss)
	local live = {}
	for _, child in toastStack:GetChildren() do
		if child:IsA("Frame") then
			table.insert(live, child)
		end
	end
	if #live > 5 then
		table.sort(live, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		live[1]:Destroy()
	end
end

---------------------------------------------------------------- window
local STYLE = {
	crosshair = { icon = "crosshair", color = Color3.fromRGB(244, 102, 114), soft = Color3.fromRGB(54, 25, 33), desc = "Aim, kill styles, godmode" },
	users = { icon = "person", color = Color3.fromRGB(246, 182, 82), soft = Color3.fromRGB(54, 40, 22), desc = "Who you hit and watch" },
	eye = { icon = "eye", color = Color3.fromRGB(76, 214, 160), soft = Color3.fromRGB(19, 48, 39), desc = "Boxes, names, colours" },
	move = { icon = "chevrons", color = Color3.fromRGB(90, 172, 255), soft = Color3.fromRGB(21, 39, 63), desc = "Speed, fly, noclip" },
	settings = { icon = "grid", color = Color3.fromRGB(172, 142, 255), soft = Color3.fromRGB(39, 32, 66), desc = "Stomps, grab, hide, staff" },
	radio = { icon = "signal", color = Color3.fromRGB(240, 118, 196), soft = Color3.fromRGB(54, 25, 46), desc = "Chat commands, staff list" },
	save = { icon = "sliders", color = Color3.fromRGB(167, 180, 206), soft = Color3.fromRGB(35, 40, 52), desc = "Saves, loadout, menu size" },
}
local PRESETS = {
	Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 170, 40), Color3.fromRGB(255, 255, 0),
	Color3.fromRGB(80, 220, 120), Color3.fromRGB(60, 200, 255), Color3.fromRGB(90, 120, 255),
	Color3.fromRGB(190, 90, 255), Color3.fromRGB(255, 90, 200), Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(160, 160, 160), Color3.fromRGB(0, 255, 200), Color3.fromRGB(255, 0, 0),
}

function Library:CreateWindow(opts)
	bindInput()
	local mobile = opts.Mobile == true
	local W, H, SIDE, TOP = 720, 468, 150, 46
	local ROW = mobile and 42 or 34
	local COLUMN = math.floor((W - SIDE - 32 - 22) / 2) - 20
	local userScale, current, stamp = 1, "home", 0
	local tabs, cards = {}, {}
	local popup = nil

	local gui = newGui("NosrUI", 1000)
	local holder = clear(gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H) })
	local scaler = new("UIScale", { Parent = holder })
	for _, layer in { { 4, 0.78 }, { 10, 0.87 }, { 20, 0.95 } } do
		local grow = layer[1]
		corner(box(holder, {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, grow / 2),
			Size = UDim2.new(1, grow * 2, 1, grow * 2), BackgroundColor3 = C.black,
			BackgroundTransparency = layer[2], ZIndex = 0,
		}), 12 + grow)
	end
	-- A button, so clicks on the menu never reach the game.
	local win = corner(press(holder, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, BackgroundColor3 = C.bg, ClipsDescendants = true, ZIndex = 1 }), 12)
	stroke(win)

	local function closePopup()
		if popup then
			popup.catcher:Destroy()
			popup = nil
		end
	end
	local function openPopup(anchor, width: number, height: number, owner, build)
		closePopup()
		local catcher = press(gui, { Size = UDim2.fromScale(1, 1), ZIndex = 50 })
		catcher.Activated:Connect(closePopup)
		local s = scaler.Scale
		local at = anchor.AbsolutePosition - catcher.AbsolutePosition
		local size, area = anchor.AbsoluteSize, catcher.AbsoluteSize
		local pw, ph = width * s, height * s
		local x = math.clamp(at.X + size.X - pw, 8, math.max(8, area.X - pw - 8))
		local y = at.Y + size.Y + 6
		if y + ph > area.Y - 8 then
			y = math.max(8, at.Y - ph - 6)
		end
		local panel = corner(press(catcher, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, height), BackgroundTransparency = 0, BackgroundColor3 = C.panel }), 10)
		stroke(panel)
		local panelScale = new("UIScale", { Parent = panel, Scale = s * 0.95 })
		tween(panelScale, 0.16, { Scale = s })
		popup = { catcher = catcher, owner = owner }
		build(panel)
	end

	-- which hub section lives on which page and sub-tab
	local LAYOUT = {
		{ group = "Aim", name = "Combat", source = "Combat", subs = {
			{ "Aim", "Silent Aim", "Aim Assist", "Triggerbot" }, { "Weapon", "Force Hit", "Rapid Fire", "Weapon" },
			{ "Kill styles", "Kill Aura", "Kill Styles" }, { "Godmode", "Godmode", "General" } } },
		{ group = "Aim", name = "Targets", source = "Targets", subs = {
			{ "Selection", "Target Mode", "Selection", "Quick Selection", "Actions" }, { "Spectate", "Spectate" } } },
		{ group = "World", name = "Visuals", source = "ESP", subs = {
			{ "Players", "Master", "Text", "Body", "Lines" }, { "Filters and colours", "Filters", "Colors" } } },
		{ group = "World", name = "Movement", source = "Movement", subs = { { "Movement", "Ground", "Fly", "Noclip" } } },
		{ group = "Automation", name = "Stomps", source = "Misc", subs = {
			{ "Stomp", "Auto-Stomp", "Stomp Mode" }, { "Grab", "Auto-Grab" },
			{ "Defence", "Anti-Stomp", "Armor", "Survivability" } } },
		{ group = "Automation", name = "Utility", source = "Misc", subs = {
			{ "Hide", "Hide / Desync" }, { "Alerts", "Mod / Staff Detection", "Chat Spy" },
			{ "Other", "Snowflake Farm", "FPS Spoof", "Visuals", "Session" } } },
		{ group = "System", name = "Remote", source = "Remote", subs = {
			{ "Control", "Remote Control" }, { "Staff list", "Custom Staff List" } } },
		{ group = "System", name = "Settings", source = "Config", subs = {
			{ "Configs", "Configs" }, { "Appearance", "Theme", "Background", "Window" }, { "Loadout", "Loadout" }, { "Executor", "Executor", "Functions", "Unavailable here" } } },
	}

	local side = box(win, { Size = UDim2.new(0, SIDE, 1, 0), BackgroundColor3 = C.side })
	corner(side, 10)
	box(win, { Position = UDim2.fromOffset(SIDE, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = C.line })
	local brand = clear(side, { Size = UDim2.new(1, 0, 0, TOP), Active = true })
	label(brand, "Nosr", { Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -18, 1, 0), Font = BOLD, TextSize = 18 })
	draggable(brand, holder)

	local top = clear(win, { Position = UDim2.fromOffset(SIDE + 1, 0), Size = UDim2.new(1, -(SIDE + 1), 0, TOP), Active = true })
	box(win, { Position = UDim2.fromOffset(SIDE + 1, TOP), Size = UDim2.new(1, -(SIDE + 1), 0, 1), BackgroundColor3 = C.line })
	local function headButton(glyph: string, offset: number, hoverColor: Color3)
		local b = corner(press(top, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, offset, 0.5, 0), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = hoverColor }), 6)
		local mark = centre(icon(b, glyph, C.dim, 12))
		b.MouseEnter:Connect(function()
			tween(b, 0.12, { BackgroundTransparency = 0 })
			mark.Color(C.white, 0.12)
		end)
		b.MouseLeave:Connect(function()
			tween(b, 0.12, { BackgroundTransparency = 1 })
			mark.Color(C.dim, 0.12)
		end)
		return b
	end
	local closeBtn = headButton("close", -8, C.danger)
	local minBtn = headButton("minimize", -40, C.field)
	local searchBg = corner(box(top, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -76, 0.5, 0), Size = UDim2.fromOffset(140, 28), BackgroundColor3 = C.side }), 6)
	local searchEdge = stroke(searchBg, C.line)
	local searchBox = textbox(searchBg, { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 1, 0), PlaceholderText = "Search" })
	searchBox.Focused:Connect(function()
		tween(searchEdge, 0.15, { Color = C.dim })
	end)
	searchBox.FocusLost:Connect(function()
		tween(searchEdge, 0.15, { Color = C.line })
	end)
	draggable(top, holder, function(i)
		return i.Position.X >= searchBg.AbsolutePosition.X
	end)

	local body = clear(win, { Position = UDim2.fromOffset(SIDE + 1, TOP + 1), Size = UDim2.new(1, -(SIDE + 1), 1, -(TOP + 1)), ClipsDescendants = true })
	local function scroller(parent, props)
		local sf = new("ScrollingFrame", merge({
			Parent = parent, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1),
			CanvasSize = UDim2.new(), AutomaticCanvasSize = AUTO_Y, ScrollingDirection = Enum.ScrollingDirection.Y,
			ScrollBarThickness = mobile and 5 or 2, ScrollBarImageColor3 = C.dim, Active = true,
		}, props))
		new("UIPadding", {
			Parent = sf, PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 14),
			PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16),
		})
		sf:GetPropertyChangedSignal("CanvasPosition"):Connect(closePopup)
		return sf
	end
	local results = scroller(body, { Visible = false })
	new("UIListLayout", { Parent = results, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 12) })

	local pageList, current = {}, nil
	local function showSub(page, sub)
		page.open = sub
		for _, other in page.subs do
			local on = other == sub
			other.scroll.Visible = on
			other.line.Visible = on
			other.button.TextColor3 = on and C.text or C.dim
		end
		closePopup()
	end
	local function show(page)
		if searchBox.Text ~= "" then
			searchBox.Text = ""
		end
		current = page
		for _, other in pageList do
			local on = other == page
			other.bar.Visible = on
			other.body.Visible = on
			tween(other.item, 0.12, { BackgroundTransparency = on and 0 or 1, TextColor3 = on and C.white or C.sub })
		end
		showSub(page, page.open or page.subs[1])
	end

	local y, lastGroup = TOP - 4, nil
	for _, spec in LAYOUT do
		if spec.group ~= lastGroup then
			lastGroup = spec.group
			label(side, spec.group, { Position = UDim2.fromOffset(18, y + 8), Size = UDim2.new(1, -18, 0, 14), TextSize = 11, TextColor3 = C.dim })
			y += 25
		end
		local item = corner(press(side, {
			Position = UDim2.fromOffset(8, y), Size = UDim2.new(1, -16, 0, 27), BackgroundColor3 = C.hover,
			Text = spec.name, Font = MED, TextSize = 14, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left,
		}), 6)
		new("UIPadding", { Parent = item, PaddingLeft = UDim.new(0, 10) })
		y += 28
		local page = { name = spec.name, source = spec.source, item = item, subs = {} }
		page.bar = clear(top, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -240, 1, 0), Visible = false, ClipsDescendants = true })
		new("UIListLayout", { Parent = page.bar, FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 16) })
		page.body = clear(body, { Size = UDim2.fromScale(1, 1), Visible = false })
		for i, entry in spec.subs do
			local width = textHeight and TextService:GetTextSize(entry[1], 13, MED, Vector2.new(400, 40)).X or 60
			local button = press(page.bar, { LayoutOrder = i, Size = UDim2.new(0, width + 2, 1, 0), Text = entry[1], Font = MED, TextSize = 13, TextColor3 = C.dim })
			local line = box(button, { Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = C.accent, Visible = false })
			table.insert(painters, function()
				line.BackgroundColor3 = C.accent
			end)
			local scroll = scroller(page.body, { Visible = false })
			local columns = {}
			for c = 1, 2 do
				local column = clear(scroll, { Position = UDim2.new((c - 1) * 0.5, (c - 1) * -5, 0, 0), Size = UDim2.new(0.5, -27, 0, 0), AutomaticSize = AUTO_Y })
				new("UIListLayout", { Parent = column, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 16) })
				columns[c] = { frame = column, weight = 0 }
			end
			local sections = {}
			for k = 2, #entry do
				sections[entry[k]] = true
			end
			local sub = { where = spec.name .. " / " .. entry[1], button = button, line = line, scroll = scroll, columns = columns, sections = sections }
			table.insert(page.subs, sub)
			button.Activated:Connect(function()
				showSub(page, sub)
			end)
		end
		item.Activated:Connect(function()
			show(page)
		end)
		table.insert(pageList, page)
	end

	-- minimised pill
	-- minimised: one slim line, sized to its own text and centred
	local orb = corner(press(gui, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 0, BackgroundColor3 = C.bg, Visible = false }), 8)
	stroke(orb, C.stroke)
	new("UIPadding", { Parent = orb, PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) })
	new("UIListLayout", { Parent = orb, FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10) })
	local dot = corner(box(orb, { LayoutOrder = 1, Size = UDim2.fromOffset(7, 7), BackgroundColor3 = C.accent }))
	table.insert(painters, function()
		dot.BackgroundColor3 = C.accent
	end)
	label(orb, "Nosr", { LayoutOrder = 2, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = BOLD, TextSize = 14 })
	box(orb, { LayoutOrder = 3, Size = UDim2.fromOffset(1, 14), BackgroundColor3 = C.stroke })
	local orbText = label(orb, "menu", { LayoutOrder = 4, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextSize = 13, TextColor3 = C.sub })
	local orbScale = new("UIScale", { Parent = orb })
	local orbDrag = draggable(orb, orb)

	local pending = false
	local function recount()
		if pending then
			return
		end
		pending = true
		task.defer(function()
			pending = false
			local total = 0
			for _, tab in tabs do
				for _, o in tab.toggles do
					if o.Value then
						total += 1
					end
				end
			end
			orbText.Text = total == 0 and "menu" or total .. " active"
		end)
	end

	local function fit(): number
		local camera = workspace.CurrentCamera
		local view = camera and camera.ViewportSize or Vector2.new(1280, 720)
		local roomy = math.clamp(view.Y / 920, 1, 1.35) -- a little larger on tall screens
		return math.min(userScale * roomy, (view.X - 28) / W, (view.Y - 28) / H)
	end
	local function openWindow()
		stamp += 1
		orb.Visible = false
		holder.Visible = true
		local s = fit()
		scaler.Scale = s * 0.93
		tween(scaler, 0.3, { Scale = s }, Enum.EasingStyle.Back)
	end
	local function minimise()
		closePopup()
		stamp += 1
		local mine = stamp
		tween(scaler, 0.14, { Scale = fit() * 0.88 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.14, function()
			if mine ~= stamp then
				return
			end
			holder.Visible = false
			orb.Visible = true
			orbScale.Scale = 0.6
			tween(orbScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		end)
	end
	minBtn.Activated:Connect(minimise)
	orb.Activated:Connect(function()
		if not orbDrag.moved then
			openWindow()
		end
	end)
	bind(UserInputService.InputBegan, function(i)
		if i.KeyCode ~= (opts.MinimizeKey or Enum.KeyCode.RightControl) or UserInputService:GetFocusedTextBox() then
			return
		end
		if holder.Visible or orb.Visible then
			closePopup()
			stamp += 1
			holder.Visible = false
			orb.Visible = false
		else
			openWindow()
		end
	end)
	if workspace.CurrentCamera then
		bind(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), function()
			scaler.Scale = fit()
		end)
	end
	closeBtn.Activated:Connect(function()
		openPopup(closeBtn, 214, 100, "close", function(panel)
			label(panel, "Unload the script?", { Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 0, 18), Font = BOLD, TextSize = 15 })
			label(panel, "Every feature turns off.", { Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -24, 0, 16), TextSize = 12, TextColor3 = C.sub })
			local function choice(text, x, color, fn)
				local b = corner(press(panel, {
					Position = UDim2.fromOffset(x, 58), Size = UDim2.fromOffset(91, 30), BackgroundTransparency = 0,
					BackgroundColor3 = color, Text = text, Font = BOLD, TextSize = 13, TextColor3 = C.white,
				}), 8)
				b.Activated:Connect(fn)
			end
			choice("Keep", 12, C.field, closePopup)
			choice("Unload", 111, C.danger, function()
				closePopup()
				safe(opts.OnClose)
				Library:Destroy()
			end)
		end)
	end)

	-- sections and rows
	local function sectionCard(parent, title: string, order: number)
		local card = corner(box(parent, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, LayoutOrder = order, BackgroundColor3 = C.panel, BackgroundTransparency = panelAlpha }), 8)
		new("UIListLayout", { Parent = card, SortOrder = Enum.SortOrder.LayoutOrder })
		new("UIPadding", { Parent = card, PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) })
		table.insert(panels, card)
		local heading = clear(card, { Size = UDim2.new(1, 0, 0, 24), LayoutOrder = 0 })
		label(heading, title, { Size = UDim2.fromScale(1, 1), Font = BOLD, TextSize = 14, TextTruncate = TRUNCATE })
		return { card = card, toggles = {}, title = title }
	end
	local function place(source: string, title: string)
		local fallback
		for _, page in pageList do
			if page.source == source then
				for _, sub in page.subs do
					if sub.sections[title] then
						return sub
					end
					fallback = fallback or sub
				end
			end
		end
		return fallback or pageList[1].subs[1]
	end
	local function addSection(tab, title: string)
		tab.order += 1
		local sub = place(tab.title, title)
		local left, right = sub.columns[1], sub.columns[2]
		local column = left.weight <= right.weight and left or right
		local section = sectionCard(column.frame, title, tab.order)
		section.column = column
		section.where = sub.where
		column.weight += 1.5
		tab.section = section
		return section
	end
	-- a row an executor can't support: controls hide, the reason shows on tap
	local function lockEntry(entry, reason: string)
		if entry.locked then
			return
		end
		local opt = entry.opt
		if opt and opt.Type == "Toggle" and opt.Value then
			opt:SetValue(false)
		end
		entry.locked = true
		if opt then
			opt.Locked = true
		end
		local row = entry.row
		for _, child in row:GetChildren() do
			if child:IsA("GuiObject") and child.Name ~= "Title" and child.Name ~= "Rule" then
				child.Visible = false
			end
		end
		local name = row:FindFirstChild("Title")
		if name then
			name.TextColor3 = C.dim
			name.Size = UDim2.new(1, -90, name.Size.Y.Scale, name.Size.Y.Offset)
		end
		local function say()
			Library:Notify({ Title = entry.title, Content = reason, Duration = 9 })
		end
		local tag = corner(press(row, {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0), Size = UDim2.fromOffset(80, 22),
			BackgroundTransparency = 0, BackgroundColor3 = C.field, Text = "Unavailable", Font = MED, TextSize = 11,
			TextColor3 = C.sub,
		}), 6)
		tag.Activated:Connect(say)
		row.Activated:Connect(say)
	end
	local function makeRow(tab, title: string, height: number)
		local section = tab.section or addSection(tab, "General")
		tab.order += 1
		section.column.weight += height / ROW
		local row = press(section.card, { Size = UDim2.new(1, 0, 0, height), LayoutOrder = tab.order, BackgroundColor3 = C.hover })
		box(row, { Name = "Rule", Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.line })
		row.MouseEnter:Connect(function()
			row.BackgroundColor3 = C.hover
			tween(row, 0.1, { BackgroundTransparency = 0.3 })
		end)
		row.MouseLeave:Connect(function()
			tween(row, 0.2, { BackgroundTransparency = 1 })
		end)
		local entry = { row = row, home = section.card, title = title, section = section.title, where = section.where }
		entry.lock = function(reason: string)
			lockEntry(entry, reason)
		end
		table.insert(tab.controls, entry)
		return row, section, entry
	end
	local function fitHeight(title: string, reserve: number): number
		return math.max(ROW, textHeight(title, 13, REG, COLUMN - reserve - 4) + 16)
	end
	local function rowTitle(row, title: string, reserve: number)
		return label(row, title, { Name = "Title", Position = UDim2.fromOffset(2, 0), Size = UDim2.new(1, -(reserve + 4), 1, 0), TextSize = 13, TextWrapped = true })
	end

	local Tab = {}
	Tab.__index = Tab

	function Tab:AddToggle(id, o)
		local tab = self._tab
		local opt = newOption("Toggle", id, o)
		opt.Value = o.Default == true
		local title = o.Title or id
		local row, section, entry = makeRow(tab, title, fitHeight(title, 46))
		opt._entry, entry.opt = entry, opt
		rowTitle(row, title, 46)
		local track = corner(box(row, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0), Size = UDim2.fromOffset(38, 21), BackgroundColor3 = C.field }))
		local knob = corner(box(track, { AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(15, 15), BackgroundColor3 = C.sub }))
		local function render(animate: boolean)
			local on = opt.Value
			local trackColor = on and C.accent or C.field
			local knobColor = on and C.bg or C.sub
			local place = on and UDim2.new(1, -18, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
			if animate then
				tween(track, 0.18, { BackgroundColor3 = trackColor })
				tween(knob, 0.2, { Position = place, BackgroundColor3 = knobColor })
			else
				track.BackgroundColor3 = trackColor
				knob.Position = place
				knob.BackgroundColor3 = knobColor
			end
		end
		function opt:SetValue(v)
			if self.Locked then
				return
			end
			self.Value = not not v
			render(true)
			recount()
			self:_fire()
		end
		render(false)
		table.insert(painters, function()
			render(false)
		end)
		row.Activated:Connect(function()
			opt:SetValue(not opt.Value)
		end)
		if string.sub(id, 1, 3) ~= "UI_" then
			table.insert(tab.toggles, opt)
		end
		recount()
		safe(opt.Callback, opt.Value)
		return opt
	end

	function Tab:AddSlider(id, o)
		local tab = self._tab
		local opt = newOption("Slider", id, o)
		local low, high, places = o.Min, o.Max, o.Rounding or 0
		local function snap(v: number): number
			local m = 10 ^ places
			return math.floor(math.clamp(v, low, high) * m + 0.5) / m
		end
		opt.Value = snap(tonumber(o.Default) or low)
		local title = o.Title or id
		local row, _, entry = makeRow(tab, title, mobile and 54 or 46)
		opt._entry, entry.opt = entry, opt
		label(row, title, { Name = "Title", Position = UDim2.fromOffset(2, 6), Size = UDim2.new(1, -62, 0, 18), TextSize = 13, TextTruncate = TRUNCATE })
		local valueBox = corner(textbox(row, {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 6), Size = UDim2.fromOffset(52, 18),
			BackgroundTransparency = 0, BackgroundColor3 = C.field, Font = MED, TextXAlignment = CENTER,
		}), 6)
		local hit = press(row, { Position = UDim2.new(0, 7, 1, -19), Size = UDim2.new(1, -14, 0, 16) })
		local track = corner(box(hit, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = C.field }))
		local fill = corner(box(track, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.accent }))
		table.insert(painters, function()
			fill.BackgroundColor3 = C.accent
		end)
		local knob = corner(box(track, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(13, 13), BackgroundColor3 = C.white, ZIndex = 2 }))
		local function render()
			local a = high > low and (opt.Value - low) / (high - low) or 0
			fill.Size = UDim2.fromScale(a, 1)
			knob.Position = UDim2.fromScale(a, 0.5)
			valueBox.Text = tostring(opt.Value)
		end
		function opt:SetValue(v)
			if self.Locked then
				return
			end
			local number = tonumber(v)
			if not number then
				render()
				return
			end
			number = snap(number)
			local changed = number ~= self.Value
			self.Value = number
			render()
			if changed then
				self:_fire()
			end
		end
		local function fromX(x: number)
			local a = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
			opt:SetValue(low + a * (high - low))
		end
		hit.InputBegan:Connect(function(i)
			if not isPress(i) then
				return
			end
			local scroll = row:FindFirstAncestorWhichIsA("ScrollingFrame")
			if scroll then
				scroll.ScrollingEnabled = false
			end
			drag = {
				move = function(m)
					fromX(m.Position.X)
				end,
				done = function()
					if scroll then
						scroll.ScrollingEnabled = true
					end
				end,
			}
			fromX(i.Position.X)
		end)
		valueBox.FocusLost:Connect(function()
			opt:SetValue(valueBox.Text)
		end)
		render()
		safe(opt.Callback, opt.Value)
		return opt
	end

	function Tab:AddDropdown(id, o)
		local tab = self._tab
		local opt = newOption("Dropdown", id, o)
		opt.Values = table.clone(o.Values or {})
		opt.Multi = o.Multi == true
		local function normalise(v)
			if opt.Multi then
				local out = {}
				if type(v) == "table" then
					for key, val in v do
						local name = type(key) == "number" and val or (val and key)
						if name and table.find(opt.Values, name) then
							out[name] = true
						end
					end
				end
				return out
			end
			if type(v) == "number" then
				v = opt.Values[v]
			end
			if v ~= nil and table.find(opt.Values, v) then
				return v
			end
			return nil
		end
		opt.Value = normalise(o.Default)
		local title = o.Title or id
		local row, _, entry = makeRow(tab, title, ROW + 2)
		opt._entry, entry.opt = entry, opt
		rowTitle(row, title, 120)
		local button = corner(press(row, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0), Size = UDim2.fromOffset(112, 25), BackgroundTransparency = 0, BackgroundColor3 = C.field }), 7)
		local shown = label(button, "", { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -34, 1, 0), TextSize = 13, TextTruncate = TRUNCATE })
		rightAlign(icon(button, "down", C.sub, 11), 9)
		function opt:Display()
			local str = "None"
			if self.Multi then
				local names = {}
				for name, on in self.Value or {} do
					if on then
						table.insert(names, name)
					end
				end
				table.sort(names)
				if #names > 2 then
					str = #names .. " selected"
				elseif #names > 0 then
					str = table.concat(names, ", ")
				end
			elseif self.Value ~= nil then
				str = tostring(self.Value)
			end
			shown.Text = str
			shown.TextColor3 = str == "None" and C.dim or C.text
		end
		local list, filter = nil, ""
		function opt:BuildDropdownList()
			if not (list and list.Parent) then
				return
			end
			for _, child in list:GetChildren() do
				if not child:IsA("UIListLayout") then
					child:Destroy()
				end
			end
			local count = 0
			for i, value in self.Values do
				if filter ~= "" and not string.find(string.lower(tostring(value)), filter, 1, true) then
					continue
				end
				count += 1
				local on
				if self.Multi then
					on = type(self.Value) == "table" and self.Value[value] == true
				else
					on = self.Value == value
				end
				local item = corner(press(list, { LayoutOrder = i, Size = UDim2.new(1, -6, 0, 28), BackgroundColor3 = C.accentSoft, BackgroundTransparency = on and 0 or 1 }), 6)
				label(item, tostring(value), { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -36, 1, 0), TextSize = 13, Font = on and MED or REG, TextColor3 = on and C.white or C.sub, TextTruncate = TRUNCATE })
				if on then
					rightAlign(icon(item, "check", C.accentText, 13), 9)
				else
					item.MouseEnter:Connect(function()
						item.BackgroundColor3 = C.hover
						item.BackgroundTransparency = 0
					end)
					item.MouseLeave:Connect(function()
						item.BackgroundTransparency = 1
					end)
				end
				item.Activated:Connect(function()
					if self.Multi then
						local nextValue = table.clone(self.Value or {})
						nextValue[value] = if nextValue[value] then nil else true
						self:SetValue(nextValue)
					else
						closePopup()
						self:SetValue(value)
					end
				end)
			end
			if count == 0 then
				label(list, "No options", { Size = UDim2.new(1, -6, 0, 28), TextSize = 13, TextColor3 = C.dim, TextXAlignment = CENTER })
			end
		end
		function opt:Open()
			if self.Locked then
				return
			end
			if popup and popup.owner == self then
				closePopup()
				return
			end
			local count = #self.Values
			local searchable = count > 8
			local height = math.clamp(count, 1, 7) * 30 + 12 + (searchable and 34 or 0)
			openPopup(button, 210, height, self, function(panel)
				filter = ""
				if searchable then
					local bg = corner(box(panel, { Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 28), BackgroundColor3 = C.field }), 6)
					local query = textbox(bg, { Position = UDim2.fromOffset(9, 0), Size = UDim2.new(1, -18, 1, 0), PlaceholderText = "Filter" })
					query:GetPropertyChangedSignal("Text"):Connect(function()
						filter = string.lower(query.Text)
						self:BuildDropdownList()
					end)
				end
				list = new("ScrollingFrame", {
					Parent = panel, BackgroundTransparency = 1, BorderSizePixel = 0,
					Position = UDim2.fromOffset(6, searchable and 40 or 6), Size = UDim2.new(1, -8, 1, searchable and -46 or -12),
					CanvasSize = UDim2.new(), AutomaticCanvasSize = AUTO_Y, ScrollBarThickness = 3, ScrollBarImageColor3 = C.dim,
				})
				new("UIListLayout", { Parent = list, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) })
				self:BuildDropdownList()
			end)
		end
		function opt:SetValue(v)
			if self.Locked then
				return
			end
			self.Value = normalise(v)
			self:Display()
			self:_fire()
			self:BuildDropdownList()
		end
		function opt:SetValues(values)
			self.Values = table.clone(values)
			self:Display()
			self:BuildDropdownList()
		end
		button.Activated:Connect(function()
			opt:Open()
		end)
		opt:Display()
		return opt
	end

	function Tab:AddColorpicker(id, o)
		local tab = self._tab
		local opt = newOption("Colorpicker", id, o)
		opt.Value = o.Default or C.white
		local title = o.Title or id
		local row, _, entry = makeRow(tab, title, ROW)
		opt._entry, entry.opt = entry, opt
		rowTitle(row, title, 52)
		local swatch = corner(press(row, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0), Size = UDim2.fromOffset(42, 22), BackgroundTransparency = 0, BackgroundColor3 = opt.Value }), 7)
		stroke(swatch, C.white, 0.82)
		local redraw = nil
		function opt:SetValueRGB(c)
			self.Value = c
			swatch.BackgroundColor3 = c
			safe(redraw)
			self:_fire()
		end
		opt.SetValue = opt.SetValueRGB
		function opt:Open()
			openPopup(swatch, 220, 180, opt, function(panel)
				local h, s, v = opt.Value:ToHSV()
				local painters = {}
				local hex = label(panel, "", { Position = UDim2.fromOffset(12, 156), Size = UDim2.new(1, -24, 0, 16), TextSize = 12, TextColor3 = C.sub, TextXAlignment = CENTER })
				for i, preset in PRESETS do
					local column, line = (i - 1) % 6, math.floor((i - 1) / 6)
					local chip = corner(press(panel, { Position = UDim2.fromOffset(12 + column * 34, 10 + line * 28), Size = UDim2.fromOffset(26, 22), BackgroundTransparency = 0, BackgroundColor3 = preset }), 6)
					chip.Activated:Connect(function()
						h, s, v = preset:ToHSV()
						opt:SetValueRGB(preset)
					end)
				end
				local function bar(y: number, get, set, colours)
					local hit = press(panel, { Position = UDim2.fromOffset(14, y), Size = UDim2.new(1, -28, 0, 18) })
					local strip = corner(box(hit, { Position = UDim2.fromOffset(0, 5), Size = UDim2.new(1, 0, 0, 8), BackgroundColor3 = C.white }))
					local gradient = new("UIGradient", { Parent = strip })
					local knob = corner(box(hit, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(13, 13), BackgroundColor3 = C.white, ZIndex = 2 }))
					stroke(knob, C.black, 0.55)
					table.insert(painters, function()
						gradient.Color = colours()
						knob.Position = UDim2.fromScale(get(), 0.5)
					end)
					hit.InputBegan:Connect(function(i)
						if not isPress(i) then
							return
						end
						local function at(x: number)
							set(math.clamp((x - hit.AbsolutePosition.X) / math.max(hit.AbsoluteSize.X, 1), 0, 1))
							opt:SetValueRGB(Color3.fromHSV(h, s, v))
						end
						drag = {
							move = function(m)
								at(m.Position.X)
							end,
						}
						at(i.Position.X)
					end)
				end
				bar(70, function() return h end, function(x) h = x end, function()
					local keys = {}
					for k = 0, 6 do
						keys[k + 1] = ColorSequenceKeypoint.new(k / 6, Color3.fromHSV((k / 6) % 1, 1, 1))
					end
					return ColorSequence.new(keys)
				end)
				bar(98, function() return s end, function(x) s = x end, function()
					return ColorSequence.new(Color3.fromHSV(h, 0, v), Color3.fromHSV(h, 1, v))
				end)
				bar(126, function() return v end, function(x) v = x end, function()
					return ColorSequence.new(C.black, Color3.fromHSV(h, s, 1))
				end)
				redraw = function()
					if not hex.Parent then
						return
					end
					for _, paint in painters do
						paint()
					end
					hex.Text = "#" .. string.upper(opt.Value:ToHex())
				end
				redraw()
			end)
		end
		swatch.Activated:Connect(function()
			opt:Open()
		end)
		return opt
	end

	function Tab:AddInput(id, o)
		local tab = self._tab
		local opt = newOption("Input", id, o)
		opt.Value = o.Default or ""
		local title = o.Title or id
		local row, _, entry = makeRow(tab, title, ROW + 2)
		opt._entry, entry.opt = entry, opt
		rowTitle(row, title, 120)
		local bg = corner(box(row, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0), Size = UDim2.fromOffset(112, 25), BackgroundColor3 = C.field }), 7)
		local edge = stroke(bg, C.accent, 1)
		local field = textbox(bg, { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 1, 0), Text = opt.Value, PlaceholderText = o.Placeholder or "", ClipsDescendants = true })
		field.Focused:Connect(function()
			edge.Transparency = 0
		end)
		field.FocusLost:Connect(function()
			edge.Transparency = 1
		end)
		function opt:SetValue(v)
			field.Text = tostring(v or "")
		end
		field:GetPropertyChangedSignal("Text"):Connect(function()
			opt.Value = field.Text
			opt:_fire()
		end)
		return opt
	end

	function Tab:AddButton(o)
		local tab = self._tab
		local title = o.Title or "Button"
		local lowered = string.lower(title)
		local danger = string.find(lowered, "panic", 1, true) or string.find(lowered, "unload", 1, true)
		local row = makeRow(tab, title, fitHeight(title, 26))
		local name = rowTitle(row, title, 26)
		name.TextColor3 = danger and C.danger or C.text
		local arrow = rightAlign(icon(row, "right", danger and C.danger or C.dim, 10), 6)
		row.Activated:Connect(function()
			row.BackgroundColor3 = danger and C.dangerSoft or C.accentSoft
			row.BackgroundTransparency = 0
			tween(row, 0.6, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
			arrow.Root.Position = UDim2.new(1, -1, 0.5, 0)
			tween(arrow.Root, 0.35, { Position = UDim2.new(1, -6, 0.5, 0) })
			task.spawn(safe, o.Callback)
		end)
		return { SetTitle = function(_, t) name.Text = t end }
	end

	function Tab:AddParagraph(o)
		local tab = self._tab
		if not o.Content or o.Content == "" then
			addSection(tab, o.Title or "")
			return { SetDesc = function() end, SetTitle = function() end }
		end
		local section = tab.section or addSection(tab, "General")
		tab.order += 1
		section.column.weight += 3
		local row = clear(section.card, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, LayoutOrder = tab.order })
		local inner = clear(row, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y })
		new("UIListLayout", { Parent = inner, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) })
		new("UIPadding", {
			Parent = inner, PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 10),
			PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2),
		})
		local top = label(inner, o.Title or "", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, Font = MED, TextSize = 13, TextWrapped = true })
		local desc = label(inner, o.Content, { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, TextSize = 12, TextColor3 = C.sub, TextWrapped = true })
		table.insert(tab.controls, { row = row, home = section.card, title = o.Title or "", section = section.title })
		return {
			SetDesc = function(_, t) desc.Text = t end,
			SetTitle = function(_, t) top.Text = t end,
		}
	end

	-- search: borrow the real rows, then hand them back
	local moved, groups = {}, {}
	local function search(query: string)
		for _, entry in moved do
			entry.row.Parent = entry.home
		end
		table.clear(moved)
		for _, group in groups do
			group:Destroy()
		end
		table.clear(groups)
		closePopup()
		local q = (string.lower(query):gsub("^%s+", ""):gsub("%s+$", ""))
		results.Visible = q ~= ""
		if current then
			current.bar.Visible = q == ""
			current.body.Visible = q == ""
		end
		if q == "" then
			return
		end
		results.CanvasPosition = Vector2.zero
		for i, tab in tabs do
			local byPlace = {}
			for _, entry in tab.controls do
				local haystack = string.lower(entry.title .. " " .. entry.section .. " " .. (entry.where or ""))
				if string.find(haystack, q, 1, true) then
					local heading = entry.where or tab.title
					local group = byPlace[heading]
					if not group then
						group = sectionCard(results, heading, #groups + 1)
						byPlace[heading] = group
						table.insert(groups, group.card)
					end
					entry.row.Parent = group.card
					table.insert(moved, entry)
				end
			end
		end
		if #moved == 0 then
			table.insert(groups, label(results, 'Nothing matches "' .. query .. '"', { Size = UDim2.new(1, 0, 0, 40), TextColor3 = C.sub, TextXAlignment = CENTER }))
		end
	end
	searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		search(searchBox.Text)
	end)

	local Window = { Options = Library.Options }
	function Window:AddTab(info)
		local tab = { title = info.Title, order = 0, controls = {}, toggles = {} }
		table.insert(tabs, tab)
		return setmetatable({ _tab = tab }, Tab)
	end
	function Window:SelectTab() end
	function Window:ShowTab(key: string)
		local name, subName = string.match(key, "^([^/]+)/?(.*)$")
		for _, page in pageList do
			if page.name == name then
				show(page)
				for _, sub in page.subs do
					if sub.button.Text == subName then
						showSub(page, sub)
					end
				end
			end
		end
	end
	function Window:Search(query: string)
		searchBox.Text = query
	end
	function Window:Minimise()
		minimise()
	end
	function Window:Open()
		openWindow()
	end
	function Window:Lock(target: string, reason: string): boolean
		local option = Library.Options[target]
		if option and option._entry then
			option._entry.lock(reason)
			return true
		end
		for _, tab in tabs do
			for _, entry in tab.controls do
				if entry.title == target and entry.lock then
					entry.lock(reason)
					return true
				end
			end
		end
		return false
	end

	-- floating buttons for touch screens (anyone can switch them on in Appearance)
	local quick, quickOn = nil, mobile
	local function applyQuick()
		if quick then
			quick.frame.Visible = quickOn
		end
	end
	function Window:AddQuick(title: string, onPress, onRelease)
		if not quick then
			local quickGui = newGui("NosrQuick", 1050)
			local frame = clear(quickGui, {
				AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(62, 0),
				AutomaticSize = AUTO_Y, Visible = quickOn,
			})
			new("UIListLayout", { Parent = frame, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) })
			quick = { frame = frame, count = 0 }
		end
		quick.count += 1
		local b = corner(press(quick.frame, {
			LayoutOrder = quick.count, Size = UDim2.fromOffset(62, 38), BackgroundTransparency = 0.08, BackgroundColor3 = C.bg,
			Text = title, Font = BOLD, TextSize = 13, TextColor3 = C.text,
		}), 9)
		stroke(b, C.stroke)
		b.InputBegan:Connect(function(i)
			if not isPress(i) then
				return
			end
			b.BackgroundColor3, b.TextColor3 = C.accent, C.bg
			safe(onPress)
			drag = {
				move = function() end,
				done = function()
					b.BackgroundColor3, b.TextColor3 = C.bg, C.text
					if onRelease then
						safe(onRelease)
					end
				end,
			}
		end)
	end

	function Window:SetPanic(callback)
		local panic = corner(press(side, {
			Position = UDim2.new(0, 8, 1, -35), Size = UDim2.new(1, -16, 0, 27), BackgroundTransparency = 0,
			BackgroundColor3 = C.dangerSoft, Text = "Panic", Font = MED, TextSize = 13, TextColor3 = C.danger,
		}), 6)
		panic.Activated:Connect(function()
			safe(callback)
		end)
	end
	local BW, BH = W - 4, H - 4
	local backdrop = clear(win, { Position = UDim2.fromOffset(2, 2), Size = UDim2.fromOffset(BW, BH), ZIndex = 0, ClipsDescendants = true })
	local topShade = box(win, { Position = UDim2.fromOffset(SIDE + 6, 6), Size = UDim2.new(1, -(SIDE + 12), 0, TOP - 10), BackgroundColor3 = C.panel, ZIndex = 0 })
	corner(topShade, 8)
	local edge = win:FindFirstChildOfClass("UIStroke")
	local edgeSpin = nil
	local fx = { style = "None", speed = 1, amount = 1, bright = 1, rainbow = false, mouse = true, glow = false,
		first = Color3.fromRGB(230, 231, 233), second = Color3.fromRGB(122, 104, 255) }
	local clock, dirty = 0, true
	local actors, tints = {}, {}
	local random = Random.new()
	local function rand(a: number, b: number): number
		return random:NextNumber(a, b)
	end
	local function alpha(base: number): number
		return math.clamp(1 - (1 - base) * fx.bright, 0, 1)
	end
	local function tint(inst, prop: string, which: number)
		inst[prop] = which == 2 and fx.second or fx.first
		table.insert(tints, { inst, prop, which })
		return inst
	end
	local function blob(size: number, base: number, which: number, parent)
		local f = corner(box(parent or backdrop, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size), BackgroundTransparency = alpha(base) }))
		return tint(f, "BackgroundColor3", which)
	end
	local function segment(base: number, which: number)
		local f = box(backdrop, { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = alpha(base) })
		return tint(f, "BackgroundColor3", which)
	end
	local function stretch(f, x1: number, y1: number, x2: number, y2: number, thick: number?)
		local dx, dy = x2 - x1, y2 - y1
		f.Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2)
		f.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), thick or 1)
		f.Rotation = math.deg(math.atan2(dy, dx))
	end

	local build, step = {}, {}
	local function count(n: number): number
		return math.max(1, math.floor(n * fx.amount))
	end

	function build.Particles()
		for i = 1, count(55) do
			table.insert(actors, { f = blob(random:NextInteger(2, 6), rand(0.25, 0.75), i % 4 == 0 and 2 or 1), x = rand(0, BW), y = rand(0, BH), v = rand(8, 34), p = rand(0, 6.28) })
		end
	end
	function step.Particles(dt, mx, my)
		for _, a in actors do
			a.y = (a.y - a.v * dt) % BH
			local x = a.x + math.sin(clock * 0.8 + a.p) * 14
			local y = a.y
			local dx, dy = x - mx, y - my
			local d = math.sqrt(dx * dx + dy * dy)
			if d < 80 and d > 0 then
				x += dx / d * (80 - d) * 0.6
				y += dy / d * (80 - d) * 0.6
			end
			a.f.Position = UDim2.fromOffset(x, y)
		end
	end

	function build.Constellation()
		local data = { nodes = {}, lines = {} }
		for i = 1, count(34) do
			table.insert(data.nodes, { f = blob(4, 0.15, 1), x = rand(0, BW), y = rand(0, BH), vx = rand(-18, 18), vy = rand(-18, 18) })
		end
		for _ = 1, count(70) do
			table.insert(data.lines, segment(0.6, 2))
		end
		actors.data = data
	end
	function step.Constellation(dt, mx, my)
		local data = actors.data
		for _, n in data.nodes do
			n.x += n.vx * dt
			n.y += n.vy * dt
			if n.x < 0 or n.x > BW then
				n.vx = -n.vx
				n.x = math.clamp(n.x, 0, BW)
			end
			if n.y < 0 or n.y > BH then
				n.vy = -n.vy
				n.y = math.clamp(n.y, 0, BH)
			end
			n.f.Position = UDim2.fromOffset(n.x, n.y)
		end
		local used = 0
		local function link(x1, y1, x2, y2, reach)
			local dx, dy = x2 - x1, y2 - y1
			local d = math.sqrt(dx * dx + dy * dy)
			if d < reach and used < #data.lines then
				used += 1
				local l = data.lines[used]
				stretch(l, x1, y1, x2, y2)
				l.BackgroundTransparency = alpha(0.25 + 0.7 * d / reach)
				l.Visible = true
			end
		end
		for i, a in data.nodes do
			if mx > 0 and my > 0 and mx < BW and my < BH then
				link(a.x, a.y, mx, my, 130)
			end
			for j = i + 1, #data.nodes do
				local b = data.nodes[j]
				link(a.x, a.y, b.x, b.y, 95)
			end
		end
		for i = used + 1, #data.lines do
			data.lines[i].Visible = false
		end
	end

	function build.Snow()
		for i = 1, count(70) do
			local size = random:NextInteger(2, 7)
			table.insert(actors, { f = blob(size, 0.75 - size * 0.08, i % 5 == 0 and 2 or 1), x = rand(0, BW), y = rand(0, BH), v = 10 + size * 7, p = rand(0, 6.28) })
		end
	end
	function step.Snow(dt)
		for _, a in actors do
			a.y = (a.y + a.v * dt) % BH
			a.f.Position = UDim2.fromOffset(a.x + math.sin(clock + a.p) * 22, a.y)
		end
	end

	function build.Rain()
		for i = 1, count(70) do
			local f = segment(rand(0.35, 0.75), i % 6 == 0 and 2 or 1)
			f.Size = UDim2.fromOffset(random:NextInteger(10, 24), 1)
			f.Rotation = 100
			table.insert(actors, { f = f, x = rand(20, BW), y = rand(0, BH), v = rand(280, 460) })
		end
	end
	function step.Rain(dt)
		for _, a in actors do
			a.y += a.v * dt
			a.x -= a.v * dt * 0.17
			if a.y > BH - 14 or a.x < 4 then
				a.y, a.x = rand(8, 30), rand(30, BW)
			end
			a.f.Position = UDim2.fromOffset(a.x, a.y)
		end
	end

	function build.Matrix()
		local symbols = "01<>[]{}#$%&*+=?ABCDEFXZ"
		for i = 1, count(30) do
			local rows = {}
			for _ = 1, random:NextInteger(7, 16) do
				local k = random:NextInteger(1, #symbols)
				table.insert(rows, string.sub(symbols, k, k))
			end
			local column = label(backdrop, table.concat(rows, "\n"), {
				Font = Enum.Font.Code, TextSize = 13, Size = UDim2.fromOffset(14, #rows * 14),
				TextXAlignment = CENTER, TextTransparency = alpha(0.3),
			})
			new("UIGradient", { Parent = column, Rotation = 90, Transparency = NumberSequence.new(1, 0) })
			tint(column, "TextColor3", i % 5 == 0 and 2 or 1)
			table.insert(actors, { f = column, x = rand(0, BW - 14), y = rand(-BH, BH), v = rand(45, 150), h = #rows * 14 })
		end
	end
	function step.Matrix(dt)
		for _, a in actors do
			a.y += a.v * dt
			if a.y > BH then
				a.y, a.x = -a.h, rand(0, BW - 14)
			end
			a.f.Position = UDim2.fromOffset(a.x, a.y)
		end
	end

	function build.Stars()
		for i = 1, count(80) do
			local f = blob(random:NextInteger(1, 4), 0.3, i % 6 == 0 and 2 or 1)
			f.Position = UDim2.fromOffset(rand(0, BW), rand(0, BH))
			table.insert(actors, { f = f, p = rand(0, 6.28), v = rand(0.8, 3) })
		end
		local shooter = segment(0.1, 2)
		new("UIGradient", { Parent = shooter, Transparency = NumberSequence.new(1, 0) })
		actors.shoot = { f = shooter, t = 2, x = 0, y = 0 }
	end
	function step.Stars(dt)
		for _, a in actors do
			if a.p then
				a.f.BackgroundTransparency = alpha(0.55 + math.sin(clock * a.v + a.p) * 0.45)
			end
		end
		local s = actors.shoot
		s.t += dt
		if s.t > 2.5 then
			s.t, s.x, s.y = 0, rand(0, BW * 0.5), rand(10, BH * 0.4)
		end
		local travel = s.t * 420
		local x, y = s.x + travel, s.y + travel * 0.4
		s.f.Visible = x < BW - 10 and y < BH - 10
		if s.f.Visible then
			stretch(s.f, x - 60, y - 24, x, y, 2)
		end
	end

	function build.Fireflies()
		for i = 1, count(26) do
			local which = i % 3 == 0 and 2 or 1
			local halo = blob(18, 0.88, which)
			local core = blob(4, 0.05, which)
			table.insert(actors, { halo = halo, core = core, x = rand(0, BW), y = rand(0, BH), a = rand(0, 6.28), p = rand(0, 6.28) })
		end
	end
	function step.Fireflies(dt, mx, my)
		for _, a in actors do
			a.a += math.sin(clock * 0.9 + a.p) * dt * 2.5
			a.x = (a.x + math.cos(a.a) * 26 * dt) % BW
			a.y = (a.y + math.sin(a.a) * 26 * dt) % BH
			local dx, dy = mx - a.x, my - a.y
			if dx * dx + dy * dy < 120 * 120 then
				a.x += dx * dt * 0.8
				a.y += dy * dt * 0.8
			end
			local pulse = 0.5 + math.sin(clock * 2 + a.p) * 0.5
			a.halo.Position = UDim2.fromOffset(a.x, a.y)
			a.core.Position = a.halo.Position
			a.halo.BackgroundTransparency = alpha(0.95 - pulse * 0.18)
			a.core.BackgroundTransparency = alpha(0.55 - pulse * 0.5)
		end
	end

	function build.Bubbles()
		for i = 1, count(28) do
			local size = random:NextInteger(10, 44)
			local f = corner(clear(backdrop, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size) }))
			local ring = stroke(f, fx.first, alpha(0.55), 1.5)
			tint(ring, "Color", i % 3 == 0 and 2 or 1)
			table.insert(actors, { f = f, x = rand(24, BW - 24), y = rand(24, BH - 24), v = rand(10, 30), p = rand(0, 6.28) })
		end
	end
	function step.Bubbles(dt)
		for _, a in actors do
			a.y -= a.v * dt
			if a.y < 24 then
				a.y, a.x = BH - 24, rand(24, BW - 24)
			end
			a.f.Position = UDim2.fromOffset(a.x + math.sin(clock + a.p) * 8, a.y)
		end
	end

	function build.Waves()
		local n = math.clamp(count(48), 16, 90)
		for w = 1, 3 do
			for i = 0, n - 1 do
				table.insert(actors, { f = blob(5 - w, 0.15 + w * 0.17, w == 2 and 2 or 1), u = i / (n - 1), w = w })
			end
		end
	end
	function step.Waves()
		for _, a in actors do
			local y = BH * (0.55 + a.w * 0.1) + math.sin(a.u * 9 + clock * (1.6 - a.w * 0.3) + a.w * 2) * (26 + a.w * 8)
			a.f.Position = UDim2.fromOffset(4 + a.u * (BW - 8), math.min(y, BH - 4))
		end
	end

	function build.Aurora()
		for i = 1, 3 do
			local sheet = tint(corner(box(backdrop, { Size = UDim2.fromScale(1, 1) }), 10), "BackgroundColor3", i == 2 and 2 or 1)
			local gradient = new("UIGradient", { Parent = sheet, Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, alpha(0.7)), NumberSequenceKeypoint.new(1, 1),
			}) })
			table.insert(actors, { g = gradient, turn = i % 2 == 0 and -16 or 12, p = i * 2.1 })
		end
	end
	function step.Aurora()
		for _, a in actors do
			a.g.Rotation = (clock * a.turn + a.p * 57) % 360
			a.g.Offset = Vector2.new(math.sin(clock * 0.5 + a.p) * 0.4, math.cos(clock * 0.37 + a.p) * 0.3)
		end
	end

	function build.Grid()
		local sheet = clear(backdrop, { Size = UDim2.fromOffset(BW + 80, BH + 80) })
		for i = 0, 22 do
			tint(box(sheet, { Position = UDim2.fromOffset(i * 40, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundTransparency = alpha(0.82) }), "BackgroundColor3", 1)
			tint(box(sheet, { Position = UDim2.fromOffset(0, i * 40), Size = UDim2.new(1, 0, 0, 1), BackgroundTransparency = alpha(0.82) }), "BackgroundColor3", 2)
		end
		actors.sheet = sheet
	end
	function step.Grid()
		local shift = (clock * 18) % 40
		actors.sheet.Position = UDim2.fromOffset(-40 + shift, -40 + shift)
	end

	function build.Synthwave()
		local horizon = BH * 0.52
		local sun = blob(120, 0.35, 2)
		sun.Position = UDim2.fromOffset(BW * 0.55, horizon - 46)
		new("UIGradient", { Parent = sun, Rotation = 90, Transparency = NumberSequence.new(0, 0.9) })
		for i = 0, 14 do
			stretch(segment(0.55, 1), BW * 0.55 + (i - 7) * 14, horizon, math.clamp(BW * 0.55 + (i - 7) * 90, 4, BW - 4), BH - 3)
		end
		stretch(segment(0.3, 2), 4, horizon, BW - 4, horizon, 2)
		actors.rows = {}
		for i = 1, 10 do
			table.insert(actors.rows, segment(0.5, 1))
		end
		actors.horizon = horizon
	end
	function step.Synthwave()
		for i, f in actors.rows do
			local depth = ((i / 10) + clock * 0.16) % 1
			local y = actors.horizon + (BH - 4 - actors.horizon) * depth * depth
			stretch(f, 4, y, BW - 4, y)
			f.BackgroundTransparency = alpha(0.9 - depth * 0.55)
		end
	end

	local FOLDER = "DatHub/backgrounds"
	local EXTENSIONS = { png = "image", jpg = "image", jpeg = "image", gif = "gif" }
	local function mediaFiles(): { string }
		local names = {}
		pcall(function()
			if not isfolder("DatHub") then
				makefolder("DatHub")
			end
			if not isfolder(FOLDER) then
				makefolder(FOLDER)
			end
			for _, path in listfiles(FOLDER) do
				local name = string.match(path, "([^/\\]+)$")
				local ext = name and string.match(string.lower(name), "%.(%w+)$")
				if ext and EXTENSIONS[ext] then
					table.insert(names, name)
				end
			end
		end)
		table.sort(names)
		return names
	end
	local function sniff(data: string): string?
		if string.sub(data, 1, 4) == "\137PNG" then
			return "png"
		elseif string.sub(data, 1, 3) == "\255\216\255" then
			return "jpg"
		elseif string.sub(data, 1, 4) == "GIF8" then
			return "gif"
		end
		return nil
	end

	-- Roblox cannot play GIFs, so unpack one into PNG frames and flip through them
	local function lzw(stream: string, minCode: number, total: number)
		local out = buffer.create(total)
		local clearCode = bit32.lshift(1, minCode)
		local stop = clearCode + 1
		local prefix, suffix, first, length = {}, {}, {}, {}
		for i = 0, clearCode - 1 do
			suffix[i], first[i], length[i] = i, i, 1
		end
		local size, nextCode, old = minCode + 1, stop + 1, nil
		local bits, held, at, n = 0, 0, 1, 0
		while n < total do
			while held < size do
				local byte = string.byte(stream, at)
				if not byte then
					return out
				end
				bits = bit32.bor(bits, bit32.lshift(byte, held))
				held += 8
				at += 1
			end
			local code = bit32.band(bits, bit32.lshift(1, size) - 1)
			bits = bit32.rshift(bits, size)
			held -= size
			if code == clearCode then
				size, nextCode, old = minCode + 1, stop + 1, nil
			elseif code == stop then
				break
			else
				if old and nextCode < 4096 then
					prefix[nextCode] = old
					suffix[nextCode] = first[code < nextCode and code or old]
					first[nextCode] = first[old]
					length[nextCode] = length[old] + 1
					nextCode += 1
					if nextCode == bit32.lshift(1, size) and size < 12 then
						size += 1
					end
				end
				local len = length[code]
				if not len then
					return out
				end
				local c = code
				for i = n + len - 1, n, -1 do
					if i < total then
						buffer.writeu8(out, i, suffix[c])
					end
					c = prefix[c]
				end
				n += len
				old = code
			end
		end
		return out
	end
	local function decodeGif(data: string, onFrame)
		local function u16(i: number): number
			local a, b = string.byte(data, i, i + 1)
			return a + b * 256
		end
		local width, height = u16(7), u16(9)
		local packed = string.byte(data, 11)
		local at, shared = 14, nil
		if packed >= 128 then
			local n = 3 * 2 ^ (packed % 8 + 1)
			shared = string.sub(data, at, at + n - 1)
			at += n
		end
		local canvas = buffer.create(width * height * 3)
		local delay, clearIndex, disposal = 10, nil, 0
		local function blocks(keep: boolean): string
			local parts = {}
			while true do
				local n = string.byte(data, at)
				at += 1
				if not n or n == 0 then
					break
				end
				if keep then
					parts[#parts + 1] = string.sub(data, at, at + n - 1)
				end
				at += n
			end
			return table.concat(parts)
		end
		while at <= #data do
			local kind = string.byte(data, at)
			at += 1
			if kind == 0x21 then
				local label_ = string.byte(data, at)
				at += 1
				if label_ == 0xF9 then
					local flags = string.byte(data, at + 1)
					delay = u16(at + 2)
					disposal = math.floor(flags / 4) % 8
					clearIndex = flags % 2 == 1 and string.byte(data, at + 4) or nil
				end
				blocks(false)
			elseif kind == 0x2C then
				local left, top, w, h = u16(at), u16(at + 2), u16(at + 4), u16(at + 6)
				local flags = string.byte(data, at + 8)
				at += 9
				local colours = shared
				if flags >= 128 then
					local n = 3 * 2 ^ (flags % 8 + 1)
					colours = string.sub(data, at, at + n - 1)
					at += n
				end
				local minCode = string.byte(data, at)
				at += 1
				local indices = lzw(blocks(true), minCode, w * h)
				local rows = {}
				if flags % 128 >= 64 then -- interlaced
					for _, pass in { { 0, 8 }, { 4, 8 }, { 2, 4 }, { 1, 2 } } do
						for y = pass[1], h - 1, pass[2] do
							rows[#rows + 1] = y
						end
					end
				end
				local before = nil
				if disposal == 3 then
					before = buffer.create(buffer.len(canvas))
					buffer.copy(before, 0, canvas)
				end
				local palette = buffer.fromstring(colours)
				for row = 0, h - 1 do
					local y = top + (rows[row + 1] or row)
					if y < height then
						for x = 0, math.min(w, width - left) - 1 do
							local index = buffer.readu8(indices, row * w + x)
							if index ~= clearIndex and index * 3 + 2 < buffer.len(palette) then
								buffer.copy(canvas, (y * width + left + x) * 3, palette, index * 3, 3)
							end
						end
					end
				end
				if onFrame(canvas, width, height, math.max(delay, 2) / 100) == false then
					return
				end
				if disposal == 2 then
					for y = top, math.min(top + h, height) - 1 do
						buffer.fill(canvas, (y * width + left) * 3, 0, math.max(0, math.min(w, width - left)) * 3)
					end
				elseif before then
					canvas = before
				end
				delay, clearIndex, disposal = 10, nil, 0
			else
				break
			end
		end
	end
	local crcTable = {}
	for i = 0, 255 do
		local c = i
		for _ = 1, 8 do
			c = c % 2 == 1 and bit32.bxor(bit32.rshift(c, 1), 0xEDB88320) or bit32.rshift(c, 1)
		end
		crcTable[i] = c
	end
	local function be(n: number): string
		return string.pack(">I4", n)
	end
	local function chunk(kind: string, body: string): string
		local c = 0xFFFFFFFF
		local joined = buffer.fromstring(kind .. body)
		for i = 0, buffer.len(joined) - 1 do
			c = bit32.bxor(crcTable[bit32.band(bit32.bxor(c, buffer.readu8(joined, i)), 255)], bit32.rshift(c, 8))
		end
		return be(#body) .. kind .. body .. be(bit32.bxor(c, 0xFFFFFFFF))
	end
	local function png(canvas, width: number, height: number): string
		local shrink = math.min(1, 384 / width, 270 / height)
		local w, h = math.max(1, math.floor(width * shrink)), math.max(1, math.floor(height * shrink))
		local raw = buffer.create(h * (w * 3 + 1))
		for y = 0, h - 1 do
			local from = math.floor(y / shrink) * width
			local to = y * (w * 3 + 1) + 1
			for x = 0, w - 1 do
				buffer.copy(raw, to + x * 3, canvas, (from + math.floor(x / shrink)) * 3, 3)
			end
		end
		local a, b = 1, 0
		for i = 0, buffer.len(raw) - 1 do
			a = (a + buffer.readu8(raw, i)) % 65521
			b = (b + a) % 65521
		end
		local pieces, total, offset = { "\120\1" }, buffer.len(raw), 0
		while offset < total do
			local n = math.min(65535, total - offset)
			pieces[#pieces + 1] = string.pack("<BI2I2", offset + n >= total and 1 or 0, n, 65535 - n)
			pieces[#pieces + 1] = buffer.readstring(raw, offset, n)
			offset += n
		end
		pieces[#pieces + 1] = be(b * 65536 + a)
		return "\137PNG\r\n\26\n" .. chunk("IHDR", be(w) .. be(h) .. "\8\2\0\0\0")
			.. chunk("IDAT", table.concat(pieces)) .. chunk("IEND", "")
	end

	local generation = 0
	local function gifFrames(name: string, mine: number)
		local data = readfile(FOLDER .. "/" .. name)
		local folder = "DatHub/gifcache/" .. (name:gsub("[^%w]", "_"))
		local metaPath = folder .. "/meta.json"
		local ok, meta = pcall(function()
			return HttpService:JSONDecode(readfile(metaPath))
		end)
		if ok and meta.bytes == #data then
			return folder, meta.delays
		end
		if not isfolder("DatHub/gifcache") then
			makefolder("DatHub/gifcache")
		end
		if not isfolder(folder) then
			makefolder(folder)
		end
		Library:Notify({ Title = "Background", Content = "Preparing your GIF, give it a moment", Duration = 4 })
		local delays = {}
		decodeGif(data, function(canvas, width, height, delay)
			if mine ~= generation or #delays >= 150 then
				return false
			end
			writefile(folder .. "/" .. (#delays + 1) .. ".png", png(canvas, width, height))
			table.insert(delays, delay)
			task.wait()
			return true
		end)
		if mine ~= generation then
			return nil
		end
		writefile(metaPath, HttpService:JSONEncode({ bytes = #data, delays = delays }))
		return folder, delays
	end
	local function shadeOver()
		local shade = corner(box(backdrop, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.black, ZIndex = 2 }), 10)
		shade.BackgroundTransparency = math.clamp(0.7 + (fx.bright - 1) * 0.5, 0, 1)
	end
	local function picture(asset: string)
		return corner(new("ImageLabel", { Parent = backdrop, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = asset, ScaleType = Enum.ScaleType.Crop }), 10)
	end
	function build.Media()
		generation += 1
		local mine, name = generation, fx.file
		if not name then
			return
		end
		local kind = EXTENSIONS[string.match(string.lower(name), "%.(%w+)$") or ""]
		if kind == "image" then
			local ok, asset = pcall(getcustomasset, FOLDER .. "/" .. name)
			if ok then
				picture(asset)
				shadeOver()
			end
		elseif kind == "gif" then
			task.spawn(function()
				local ok, folder, delays = pcall(gifFrames, name, mine)
				if mine ~= generation then
					return
				end
				if not ok or not folder or #delays == 0 then
					Library:Notify({ Title = "Background", Content = "Couldn't read that GIF" })
					return
				end
				local frames = {}
				for i = 1, #delays do
					frames[i] = picture(getcustomasset(folder .. "/" .. i .. ".png"))
					frames[i].ImageTransparency = i == 1 and 0 or 1
				end
				shadeOver()
				actors.gif = { frames = frames, delays = delays, index = 1, time = 0 }
			end)
		end
	end
	function step.Media(dt)
		local gif = actors.gif
		if not gif then
			return
		end
		gif.time += dt
		local upcoming = gif.frames[gif.index % #gif.frames + 1]
		if upcoming.ImageTransparency == 1 then
			upcoming.ImageTransparency = 0.99 -- loads it before it is needed
		end
		if gif.time >= gif.delays[gif.index] and upcoming.IsLoaded then
			gif.time = 0
			gif.frames[gif.index].ImageTransparency = 1
			gif.index = gif.index % #gif.frames + 1
			gif.frames[gif.index].ImageTransparency = 0
		end
	end

	local function rebuild()
		dirty = false
		backdrop:ClearAllChildren()
		table.clear(actors)
		table.clear(tints)
		local key = fx.style == "My picture or GIF" and "Media" or fx.style
		if build[key] then
			build[key]()
		end
	end
	local frameDebt = 0
	bind(game:GetService("RunService").RenderStepped, function(dt)
		if not holder.Visible then
			return
		end
		frameDebt += dt
		if frameDebt < 0.033 then
			return
		end
		dt, frameDebt = math.min(frameDebt, 0.1) * fx.speed, 0
		clock += dt
		if fx.glow and edgeSpin then
			edgeSpin.Rotation = (clock * 110) % 360
			edge.Color = C.white
			local a = fx.rainbow and Color3.fromHSV((clock * 0.08) % 1, 0.7, 1) or fx.first
			local b = fx.rainbow and Color3.fromHSV((clock * 0.08 + 0.4) % 1, 0.7, 1) or fx.second
			edgeSpin.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(0.5, b), ColorSequenceKeypoint.new(1, a) })
		end
		if dirty then
			rebuild()
		end
		local key = fx.style == "My picture or GIF" and "Media" or fx.style
		if not step[key] then
			return
		end
		if fx.rainbow then
			local a = Color3.fromHSV((clock * 0.08) % 1, 0.65, 1)
			local b = Color3.fromHSV((clock * 0.08 + 0.35) % 1, 0.65, 1)
			for _, t in tints do
				t[1][t[2]] = t[3] == 2 and b or a
			end
		end
		local mx, my = -999, -999
		if fx.mouse then
			local inset = game:GetService("GuiService"):GetGuiInset()
			local at = (UserInputService:GetMouseLocation() - inset - backdrop.AbsolutePosition) / math.max(scaler.Scale, 0.1)
			mx, my = at.X, at.Y
		end
		step[key](dt, mx, my)
	end)

	local insetStamp, insetCache = -10, Vector2.zero
	function Window:Bounds()
		if not holder.Visible or not gui.Parent then
			return nil
		end
		if os.clock() - insetStamp > 1 then
			insetStamp, insetCache = os.clock(), game:GetService("GuiService"):GetGuiInset()
		end
		local low = win.AbsolutePosition + insetCache
		return low, low + win.AbsoluteSize
	end

	function Window:BuildInterface(tabApi)
		local rgb = Color3.fromRGB
		local THEMES = {
			{ "Graphite", rgb(230, 231, 233), rgb(230, 231, 233), rgb(122, 104, 255), rgb(17, 18, 20), rgb(12, 13, 15), "Particles" },
			{ "Midnight", rgb(96, 165, 255), rgb(96, 165, 255), rgb(150, 110, 255), rgb(11, 15, 28), rgb(8, 11, 21), "Constellation" },
			{ "Sakura", rgb(255, 135, 190), rgb(255, 160, 205), rgb(255, 235, 245), rgb(26, 16, 23), rgb(19, 11, 17), "Snow" },
			{ "Terminal", rgb(74, 222, 128), rgb(74, 222, 128), rgb(190, 255, 210), rgb(7, 14, 10), rgb(4, 9, 6), "Matrix" },
			{ "Outrun", rgb(255, 84, 190), rgb(70, 220, 255), rgb(255, 84, 190), rgb(20, 10, 34), rgb(14, 7, 24), "Synthwave" },
			{ "Ember", rgb(255, 140, 66), rgb(255, 140, 66), rgb(255, 215, 90), rgb(22, 14, 10), rgb(15, 9, 7), "Fireflies" },
			{ "Deep sea", rgb(64, 214, 214), rgb(64, 214, 214), rgb(90, 140, 255), rgb(7, 19, 26), rgb(5, 13, 19), "Bubbles" },
			{ "Black", rgb(255, 255, 255), rgb(255, 255, 255), rgb(120, 120, 130), rgb(0, 0, 0), rgb(0, 0, 0), "Stars" },
		}
		local names = {}
		for _, t in THEMES do
			table.insert(names, t[1])
		end
		local STYLES = { "None", "My picture or GIF", "Particles", "Constellation", "Snow", "Rain", "Matrix", "Stars", "Fireflies", "Bubbles", "Waves", "Aurora", "Grid", "Synthwave" }
		if Library.Caps and Library.Caps.assets == false then
			table.remove(STYLES, 2) -- no picture/GIF option without file access
		end

		tabApi:AddParagraph({ Title = "Theme", Content = "" })
		local theme = tabApi:AddDropdown("UI_Theme", { Title = "Ready-made theme", Values = names })
		local accent = tabApi:AddColorpicker("UI_Accent", { Title = "Accent colour", Default = C.accent })
		local window = tabApi:AddColorpicker("UI_Window", { Title = "Window colour", Default = C.bg })
		local sidebar = tabApi:AddColorpicker("UI_Sidebar", { Title = "Sidebar colour", Default = C.side })

		tabApi:AddParagraph({ Title = "Background", Content = "" })
		local background = tabApi:AddDropdown("UI_Background", { Title = "Animation", Values = STYLES, Default = "Particles" })
		local first = tabApi:AddColorpicker("UI_First", { Title = "First colour", Default = fx.first })
		local second = tabApi:AddColorpicker("UI_Second", { Title = "Second colour", Default = fx.second })
		local rainbow = tabApi:AddToggle("UI_Rainbow", { Title = "Rainbow", Default = false })
		local follow = tabApi:AddToggle("UI_Mouse", { Title = "Reacts to the mouse", Default = true })
		local motion = tabApi:AddSlider("UI_Speed", { Title = "Speed (%)", Min = 10, Max = 300, Default = 100 })
		local amount = tabApi:AddSlider("UI_Amount", { Title = "Amount (%)", Min = 25, Max = 200, Default = 100 })
		local bright = tabApi:AddSlider("UI_Bright", { Title = "Brightness (%)", Min = 20, Max = 160, Default = 100 })
		local picture = tabApi:AddDropdown("UI_File", { Title = "Your file", Values = mediaFiles() })
		local openPicture = picture.Open
		picture.Open = function(dropdown)
			dropdown.Values = mediaFiles()
			openPicture(dropdown)
		end
		local link = tabApi:AddInput("UI_Link", { Title = "Paste a direct link", Placeholder = "ends in .gif .jpg .png" })
		local download = tabApi:AddButton({ Title = "Download and use link", Callback = function()
			local url = (link.Value:gsub("%s+", ""))
			local function say(message)
				Library:Notify({ Title = "Background", Content = message, Duration = 7 })
			end
			if not string.match(url, "^https://") then
				say("Paste a link that starts with https://")
				return
			end
			local ok, data = pcall(function()
				return game:HttpGet(url)
			end)
			if not ok then
				say("That link didn't download")
				return
			end
			local ext = sniff(data)
			if not ext then
				say("That link isn't a GIF or picture file. Use the direct file link.")
				return
			end
			mediaFiles()
			local name = "download_" .. os.time() .. "." .. ext
			if not pcall(writefile, FOLDER .. "/" .. name, data) then
				say("Couldn't save the file")
				return
			end
			picture:SetValues(mediaFiles())
			picture:SetValue(name)
			Library.Options.UI_Background:SetValue("My picture or GIF")
			say("Background set")
		end })
		tabApi:AddParagraph({ Title = "Your own files", Content = "Or drop .gif, .png or .jpg files into your executor's workspace/DatHub/backgrounds folder." })
		if Library.Caps and Library.Caps.assets == false then
			local why = "Needs file access and getcustomasset, which this executor does not have."
			Window:Lock("UI_File", why)
			Window:Lock("UI_Link", why)
			Window:Lock("Download and use link", why)
		end

		tabApi:AddParagraph({ Title = "Window", Content = "" })
		local solid = tabApi:AddSlider("UI_Panels", { Title = "Panel solidity (%)", Min = 0, Max = 100, Default = 88 })
		local glass = tabApi:AddSlider("UI_Glass", { Title = "See-through (%)", Min = 0, Max = 45, Default = 0 })
		local glow = tabApi:AddToggle("UI_Glow", { Title = "Glowing border", Default = false })
		local quickToggle = tabApi:AddToggle("UI_Quick", { Title = "On-screen buttons", Default = mobile })
		local latest = 0
		tabApi:AddSlider("UI_Scale", {
			Title = "Menu size (%)", Min = 70, Max = 130, Default = 100, Rounding = 0,
			Callback = function(v)
				userScale = v / 100
				latest += 1
				local mine = latest
				-- resize once the drag settles, so the slider doesn't slide away mid-drag
				task.delay(0.4, function()
					if mine == latest and holder.Visible then
						tween(scaler, 0.2, { Scale = fit() })
					end
				end)
			end,
		})
		local reset
		local path = "DatHub/ui.json"
		local look = {
			accent = accent, window = window, sidebar = sidebar, background = background, first = first, second = second,
			rainbow = rainbow, mouse = follow, speed = motion, amount = amount, bright = bright, panels = solid,
			glass = glass, glow = glow, size = Library.Options.UI_Scale, file = picture, quick = quickToggle,
		}
		local defaults = {}
		for key, option in look do
			defaults[key] = option.Value
		end
		local function put(option, value)
			if option.Type == "Colorpicker" then
				option:SetValueRGB(typeof(value) == "Color3" and value or Color3.fromHex(value))
			else
				option:SetValue(value)
			end
		end
		pcall(function()
			local saved = HttpService:JSONDecode(readfile(path))
			for key, option in look do
				if saved[key] ~= nil then
					safe(put, option, saved[key])
				end
			end
		end)
		local queued = false
		local function remember()
			if queued then
				return
			end
			queued = true
			task.delay(0.6, function()
				queued = false
				pcall(function()
					if not isfolder("DatHub") then
						makefolder("DatHub")
					end
					local data = {}
					for key, option in look do
						data[key] = option.Type == "Colorpicker" and option.Value:ToHex() or option.Value
					end
					writefile(path, HttpService:JSONEncode(data))
				end)
			end)
		end
		local function watch(option, apply)
			option:OnChanged(function(value)
				apply(value)
				remember()
			end)
		end
		watch(accent, function(colour)
			C.accent, C.accentText = colour, colour
			for _, paint in painters do
				safe(paint)
			end
		end)
		watch(window, function(colour)
			win.BackgroundColor3 = colour
			orb.BackgroundColor3 = colour
		end)
		watch(sidebar, function(colour)
			side.BackgroundColor3 = colour
		end)
		watch(background, function(value)
			fx.style = value or "None"
			side.BackgroundTransparency = fx.style == "None" and 0 or 0.25
			if fx.style == "My picture or GIF" and solid.Value > 70 then
				solid:SetValue(58)
			end
			dirty = true
		end)
		watch(first, function(colour)
			fx.first = colour
			dirty = true
		end)
		watch(second, function(colour)
			fx.second = colour
			dirty = true
		end)
		watch(rainbow, function(on)
			fx.rainbow = on
			dirty = true
		end)
		watch(follow, function(on)
			fx.mouse = on
		end)
		watch(motion, function(value)
			fx.speed = value / 100
		end)
		watch(amount, function(value)
			fx.amount = value / 100
			dirty = true
		end)
		watch(picture, function(name)
			fx.file = name
			dirty = true
		end)
		watch(bright, function(value)
			fx.bright = value / 100
			dirty = true
		end)
		watch(solid, function(value)
			panelAlpha = 1 - value / 100
			topShade.BackgroundTransparency = panelAlpha
			for _, panel in panels do
				panel.BackgroundTransparency = panelAlpha
			end
		end)
		watch(glass, function(value)
			win.BackgroundTransparency = value / 100
		end)
		watch(glow, function(on)
			fx.glow = on
			if on and not edgeSpin then
				edgeSpin = new("UIGradient", { Parent = edge })
				edge.Thickness, edge.Transparency = 2, 0
			elseif not on and edgeSpin then
				edgeSpin:Destroy()
				edgeSpin = nil
				edge.Thickness, edge.Color = 1, C.stroke
			end
		end)
		watch(look.size, function() end)
		watch(quickToggle, function(on)
			quickOn = on
			applyQuick()
		end)
		theme:OnChanged(function(name)
			for _, t in THEMES do
				if t[1] == name then
					put(accent, t[2])
					put(first, t[3])
					put(second, t[4])
					put(window, t[5])
					put(sidebar, t[6])
					put(background, t[7])
				end
			end
		end)
		tabApi:AddParagraph({ Title = "Window", Content = "Changes save on this device as you make them." })
		reset = tabApi:AddButton({ Title = "Reset appearance", Callback = function()
			for key, option in look do
				put(option, defaults[key])
			end
			theme:SetValue(nil)
		end })
	end

	show(pageList[1])
	openWindow()
	recount()
	return Window
end

function Library:Destroy()
	if self.Unloaded then
		return
	end
	self.Unloaded = true
	drag = nil
	for _, c in connections do
		c:Disconnect()
	end
	table.clear(connections)
	for _, gui in guis do
		gui:Destroy()
	end
	table.clear(guis)
	toastStack = nil
end

---------------------------------------------------------------- saved configs (same files Fluent's SaveManager wrote)
local Save = { Folder = "DatHub", Ignore = { SM_Name = true, SM_List = true } }
Library.SaveManager = Save

local function makeDir(path: string)
	if typeof(makefolder) == "function" and typeof(isfolder) == "function" and not isfolder(path) then
		makefolder(path)
	end
end
function Save:SetLibrary() end
function Save:IgnoreThemeSettings() end
function Save:SetFolder(folder: string)
	self.Folder = folder
	pcall(function()
		makeDir(folder)
		makeDir(folder .. "/settings")
	end)
end
function Save:SetIgnoreIndexes(list)
	for _, idx in list do
		self.Ignore[idx] = true
	end
end
function Save:Path(name: string): string
	return self.Folder .. "/settings/" .. (name:gsub("[^%w _%-]", "")) .. ".json"
end
function Save:Save(name: string): boolean
	local objects = {}
	for idx, o in Library.Options do
		if self.Ignore[idx] or string.sub(idx, 1, 3) == "UI_" then
			continue
		end
		local entry = { type = o.Type, idx = idx }
		if o.Type == "Slider" then
			entry.value = tostring(o.Value)
		elseif o.Type == "Colorpicker" then
			entry.value = o.Value:ToHex()
		elseif o.Type == "Input" then
			entry.text = o.Value
		else
			entry.value = o.Value
			entry.mutli = o.Multi
		end
		table.insert(objects, entry)
	end
	return (pcall(function()
		makeDir(self.Folder)
		makeDir(self.Folder .. "/settings")
		writefile(self:Path(name), HttpService:JSONEncode({ objects = objects }))
	end))
end
function Save:Load(name: string): boolean
	local ok, data = pcall(function()
		return HttpService:JSONDecode(readfile(self:Path(name)))
	end)
	if not ok or type(data) ~= "table" or type(data.objects) ~= "table" then
		return false
	end
	for _, entry in data.objects do
		local o = Library.Options[entry.idx]
		if not o or o.Type ~= entry.type or self.Ignore[entry.idx] or string.sub(entry.idx, 1, 3) == "UI_" then
			continue
		end
		safe(function()
			if entry.type == "Colorpicker" then
				o:SetValueRGB(Color3.fromHex(entry.value))
			elseif entry.type == "Input" then
				o:SetValue(entry.text)
			else
				o:SetValue(entry.value)
			end
		end)
	end
	return true
end
function Save:List(): { string }
	local names = {}
	pcall(function()
		for _, path in listfiles(self.Folder .. "/settings") do
			local name = string.match(path, "([^/\\]+)%.json$")
			if name then
				table.insert(names, name)
			end
		end
	end)
	table.sort(names)
	return names
end
function Save:LoadAutoloadConfig()
	pcall(function()
		local path = self.Folder .. "/settings/autoload.txt"
		if isfile(path) then
			local name = readfile(path)
			if self:Load(name) then
				Library:Notify({ Title = "Config", Content = "Loaded '" .. name .. "' on startup", Duration = 3 })
			end
		end
	end)
end
function Save:BuildConfigSection(tab)
	tab:AddParagraph({ Title = "Configs", Content = "" })
	local nameField = tab:AddInput("SM_Name", { Title = "Config name", Placeholder = "e.g. pvp" })
	local list = tab:AddDropdown("SM_List", { Title = "Saved configs", Values = self:List() })
	local open = list.Open
	list.Open = function(dropdown)
		dropdown.Values = self:List()
		open(dropdown)
	end
	local function say(text: string)
		Library:Notify({ Title = "Config", Content = text, Duration = 3 })
	end
	local function typed(): string?
		local name = (nameField.Value:gsub("^%s+", ""):gsub("%s+$", ""))
		return name ~= "" and name or nil
	end
	tab:AddButton({ Title = "Save current settings", Callback = function()
		local name = typed() or list.Value
		if not name then
			say("Type a name first")
			return
		end
		say(self:Save(name) and ("Saved '" .. name .. "'") or "Couldn't write the file")
		list:SetValues(self:List())
	end })
	tab:AddButton({ Title = "Load config", Callback = function()
		local name = list.Value or typed()
		if not name then
			say("Pick a config first")
			return
		end
		say(self:Load(name) and ("Loaded '" .. name .. "'") or "Couldn't read that config")
	end })
	tab:AddButton({ Title = "Load this config on startup", Callback = function()
		local name = list.Value or typed()
		if not name then
			say("Pick a config first")
			return
		end
		local ok = pcall(writefile, self.Folder .. "/settings/autoload.txt", name)
		say(ok and ("'" .. name .. "' will load on startup") or "Couldn't write the file")
	end })
end

return Library
end)()
Fluent.Caps = X.caps
X.mark("menu library")
X.notify = function(title: string, body: string, duration: number?)
	pcall(function()
		Fluent:Notify({ Title = title, Content = body, Duration = duration or 8 })
		end)
end
-------------------------------------------------- KEY GATE
-- Single hardcoded access key. On first correct entry, written to disk so
-- returning users skip the prompt. To rotate (invalidate every cached key
-- on every machine), bump SCRIPT_KEY and redistribute - old caches won't
-- match the new value and the prompt comes back.
local SCRIPT_KEY = "DAT_gdfngjdfbgjk435j3kb54k3j5b3"
local KEY_CACHE_PATH = "DatHub/access.key"
local function hasCachedKey(): boolean
	if typeof(isfile) ~= "function" or typeof(readfile) ~= "function" then
		return false
	end
	local ok, body = pcall(function()
		if not isfile(KEY_CACHE_PATH) then return nil end
		return readfile(KEY_CACHE_PATH)
	end)
	if not ok or typeof(body) ~= "string" then return false end
	body = (body:gsub("[\r\n]+$", ""))
	return body == SCRIPT_KEY
end
local function cacheKey()
	pcall(function()
		if typeof(makefolder) == "function" and typeof(isfolder) == "function"
			and not isfolder("DatHub") then
			makefolder("DatHub")
		end
		if typeof(writefile) == "function" then
			writefile(KEY_CACHE_PATH, SCRIPT_KEY)
		end
	end)
end
if not hasCachedKey() then
	if not Fluent:KeyPrompt({ Title = "Nosr Script", Key = SCRIPT_KEY }) then
		warn("[Nosr] cancelled at key prompt")
		return
	end
	cacheKey()
end
local MainRemote = ReplicatedStorage.Storage.Remotes.Main
local StompAnimationAsset = ReplicatedStorage.Storage.Animations:FindFirstChild("Stomp")
-------------------------------------------------- GODMODE via CompleteLoading drop
-- Confirmed mechanism per user's intel from another hub:
-- 1. Block MainRemote:FireServer("CompleteLoading") from reaching server
-- 2. This must happen BEFORE the game's LoadingHandler fires it, which
-- means on a fresh join we can't retroactively un-send it
-- 3. Result: server-side "loaded" flag stays false, spawn-shield (new
-- player invulnerability) stays active indefinitely
--
-- Why the earlier "no rejoin" approach failed: LoadingHandler.Init runs
-- ONCE per player session, not per respawn. ResetNew triggers CharacterAdded
-- but doesn't re-run Init. Once CompleteLoading fires, there's no client-
-- reachable remote to un-set the server flag.
--
-- The correct method is a rejoin loop:
-- - Toggle ON: queue a minimal hook install via queue_on_teleport
-- (executes before ANY game script on the next join), then teleport to
-- the same place. On arrival, queued script hooks __namecall BEFORE
-- LoadingHandler.Init runs. When Init calls FireServer("CompleteLoading"),
-- the hook drops it. Shield stays active.
-- - Toggle OFF: clear the queue + teleport to re-enter normally.
--
-- Trade-off (also confirmed by user's other hub): guns stop working while
-- godmode is on. Server gates outbound damage on the same loaded flag.
-- Stomps still work (different code path).
local godmodeCfg = { enabled = false }
_G.__NosrGodmodeCfg = _G.__NosrGodmodeCfg or godmodeCfg
godmodeCfg = _G.__NosrGodmodeCfg
-- Hub-ready gate stays false during entire hub initialization, including
-- UI build, SaveManager autoload, forced UI value overrides, and tab select.
-- Set to true at the very end of the script. Until then, the Godmode toggle
-- callback never triggers teleports, so no "re-execute the hub = rejoin loop"
-- regardless of what loads the toggle.
local hubReady = false
-- Dynamic filter pattern: the actual __namecall hook is installed ONCE
-- via the sentinel, but the filter function it calls lives in _G and gets
-- updated on every live-reload. Without this, a live-reload skips the
-- install (sentinel is true) and the OLD hook logic keeps running
-- breaking every new bypass added after the first install.
_G.__NosrGodmodeFilter = function(self: any, method: string, firstArg: any): (boolean, any)
	if not godmodeCfg.enabled then return false, nil end
	-- Drop CompleteLoading fires to keep shield state
	-- Escape hatch: _G.__NosrAllowCompleteLoading lets the "Fix empty hotbar"
	-- button fire through without this filter swallowing it.
	if _G.__NosrAllowCompleteLoading then return false, nil end
	if method == "FireServer" and self == MainRemote and firstArg == "CompleteLoading" then
		return true, nil
	end
	local char = LocalPlayer and LocalPlayer.Character
	-- Spoof ForceField lookups on our character CanActivate sees "no shield"
	if method == "FindFirstChildOfClass" or method == "FindFirstChildWhichIsA" then
		if firstArg == "ForceField" and self == char then
			return true, nil
		end
	end
	-- Named lookup for the SpawnProtection ForceField variants
	if method == "FindFirstChild" then
		if (firstArg == "SpawnProtection" or firstArg == "ForceField")
			and self == char
		then
			return true, nil
		end
	end
	-- GodModeNoWeapons attribute: if server sets it to true, OnShoot refuses
	-- to shoot. Spoof it to nil on our character.
	if method == "GetAttribute" and self == char then
		if firstArg == "GodModeNoWeapons" then
			return true, nil
		end
	end
	-- Weapon attribute spoofs: OnShoot's :CanActivate() checks Ammo > 0 and
	-- TempAmmo > 0 BEFORE the actual shot logic (which is where the hub's
	-- GunManager.Raycast hook applies Force Hit / Range Infinity / silent
	-- aim). In godmode the server may reset these to 0 (we're still
	-- "loading" in its eyes) faster than the HoldFire tick can pin them,
	-- so every existing combat feature downstream of that check silently
	-- fails. Spoofing at __namecall level makes the check always see a
	-- healthy weapon so every hub feature behaves identically in godmode.
	if method == "GetAttribute" and typeof(self) == "Instance" and self:IsA("Tool") then
		if firstArg == "Ammo" or firstArg == "TempAmmo" or firstArg == "RealAmmo" then
			return true, 999
		end
		if firstArg == "Cooldown" or firstArg == "ShotCooldownStarted" then
			return true, 0
		end
		if firstArg == "ReloadingWeapon" then
			return true, nil
		end
	end
	return false, nil
end
-- Shared FPS spoof config read by the __namecall hook below.
_G.__NosrFpsSpoof = _G.__NosrFpsSpoof or { enabled = false, value = 240 }
if X.caps.hook and not _G.__NosrGodmodeHookInstalled then
	_G.__NosrGodmodeHookInstalled = true
	local oldNamecall
	oldNamecall = X.hook(game, "__namecall", function(self, ...)
		-- FPS spoof: fpstag fires FPSShare:FireServer(measuredFPS) every 0.8s.
		-- Rewrite the first arg to the user-configured spoof value before it
		-- hits the server. Zero cost when disabled (one boolean check).
		local fpsCfg = _G.__NosrFpsSpoof
		if fpsCfg and fpsCfg.enabled and typeof(self) == "Instance"
			and self.Name == "FPSShare" and self.ClassName == "RemoteEvent" then
			local m = getnamecallmethod()
			if m == "FireServer" then
				return oldNamecall(self, fpsCfg.value or 240)
			end
		end
		local filterFn = _G.__NosrGodmodeFilter
		if filterFn then
			local method = getnamecallmethod()
			local arg1 = (select(1, ...))
			local ok, blocked, retVal = pcall(filterFn, self, method, arg1)
			if ok and blocked then
				return retVal
			end
		end
		return oldNamecall(self, ...)
	end)
end
-- EARLY GODMODE ARM for executors whose queue_on_teleport silently
-- drops the payload (Opium especially). If the breadcrumb file survives,
-- queue failed  but our __namecall hook above is already installed. If
-- we flip godmodeCfg.enabled NOW, the filter arms, and if LoadingHandler
-- hasn't fired CompleteLoading yet (it waits for LOAD_SAVE_DATA, ~2 5 s)
-- we still block in time. Racing the rejoin load window is the only
-- fallback for executors where the proper queue path is broken.
if typeof(isfile) == "function" then
	local okCheck, pending = pcall(function()
		return isfile("DatHub/godmode_pending.txt")
	end)
	if okCheck and pending then
		godmodeCfg.enabled = true
		_G.__NosrGodmodePersistent = true
	end
end
-- Fake FULLY_LOADED_CHAR + LOAD_SAVE_DATA when godmode is on. Many input
-- handlers wait for these two sentinel instances before enabling actions
-- (knife attack, weapon reload, food consume, mask equip, aura equip, etc).
-- In godmode the server never creates them because CompleteLoading is
-- blocked. Creating them client-side unlocks every input handler without
-- un-blocking the server's loading state (shield stays active).
local function ensureFakeLoaded()
	if not godmodeCfg.enabled then return end
	pcall(function()
		if not LocalPlayer:FindFirstChild("LOAD_SAVE_DATA") then
			local v = Instance.new("BoolValue")
			v.Name = "LOAD_SAVE_DATA"
			v.Value = true
			v.Parent = LocalPlayer
		end
	end)
	local char = LocalPlayer.Character
	if char and not char:FindFirstChild("FULLY_LOADED_CHAR") then
		pcall(function()
			local v = Instance.new("BoolValue")
			v.Name = "FULLY_LOADED_CHAR"
			v.Value = true
			v.Parent = char
		end)
	end
end
task.spawn(function()
	while true do
		ensureFakeLoaded()
		task.wait(1)
	end
end)
LocalPlayer.CharacterAdded:Connect(function()
	task.wait(0.3)
	ensureFakeLoaded()
end)
-- DIRECT PATCH: InfoModule.CanActivate is the client-side shoot gate the
-- OnShoot module queries before firing the damage remote. Hooking it to
-- return true unconditionally (when godmode is on) bypasses every state
-- check the function does ForceField, Fly, GRABBING_CONSTRAINT,
-- FULLY_LOADED_CHAR, Parachute all in one shot. Much more reliable than
-- namecall-level spoofing because it doesn't matter HOW the caller reaches
-- those checks (direct call, cached reference, metatable lookup, etc).
if not _G.__NosrInfoCanActivateHooked then
	task.spawn(function()
		local ok, err = pcall(function()
			local ReplicatedStorage = game:GetService("ReplicatedStorage")
			local Storage = ReplicatedStorage:WaitForChild("Storage", 10)
			if not Storage then return end
			local Modules = Storage:WaitForChild("Modules", 10)
			if not Modules then return end
			local InfoModuleScript = Modules:WaitForChild("InfoModule", 10)
			if not InfoModuleScript then return end
			local InfoModule = require(InfoModuleScript)
			if typeof(InfoModule) == "table" and typeof(InfoModule.CanActivate) == "function" then
				_G.__NosrInfoCanActivateHooked = true
				_G.__NosrOriginalCanActivate = InfoModule.CanActivate
				InfoModule.CanActivate = function(...)
					if godmodeCfg.enabled then
						return true
					end
					return _G.__NosrOriginalCanActivate(...)
				end
			end
		end)
	end)
end
-- The payload that queue_on_teleport runs BEFORE any game scripts on the
-- next join. Must be self-contained (fresh executor state after teleport).
local GODMODE_QUEUE_PAYLOAD = [=[
	task.spawn(function()
		-- First action: eat the breadcrumb file so the hub knows the
		-- payload actually ran on this executor. If this script never
		-- reaches here (queue_on_teleport silently failed), the file
		-- survives and the hub detects a broken executor on next load.
		pcall(function()
			if typeof(delfile) == "function" and typeof(isfile) == "function"
				and isfile("DatHub/godmode_pending.txt") then
				delfile("DatHub/godmode_pending.txt")
			end
		end)
		local ok, err = pcall(function()
			local ReplicatedStorage = game:GetService("ReplicatedStorage")
			local Players = game:GetService("Players")
			local LocalPlayer = Players.LocalPlayer
			local Storage = ReplicatedStorage:WaitForChild("Storage", 30)
			if not Storage then return end
			local Remotes = Storage:WaitForChild("Remotes", 30)
			if not Remotes then return end
			local MainRemote = Remotes:WaitForChild("Main", 30)
			if not MainRemote then return end
			if typeof(hookmetamethod) ~= "function" then return end
			-- Install the full godmode hook stack.
			local oldNamecall
			oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
				local method = getnamecallmethod()
				local char = LocalPlayer and LocalPlayer.Character
				if method == "FireServer" and self == MainRemote then
					local arg1 = (select(1, ...))
					-- Escape hatch: when Fix Hotbar button is pressed we let
					-- CompleteLoading through to unlock the SpawnLoadout.
					if arg1 == "CompleteLoading" and not _G.__NosrAllowCompleteLoading then
						return nil
					end
				elseif method == "FindFirstChildOfClass" or method == "FindFirstChildWhichIsA" then
					local arg1 = (select(1, ...))
					if arg1 == "ForceField" and self == char then
						return nil
					end
				elseif method == "FindFirstChild" then
					local arg1 = (select(1, ...))
					if (arg1 == "SpawnProtection" or arg1 == "ForceField") and self == char then
						return nil
					end
				elseif method == "GetAttribute" and self == char then
					local arg1 = (select(1, ...))
					if arg1 == "GodModeNoWeapons" then
						return nil
					end
				elseif method == "GetAttribute" and typeof(self) == "Instance" and self:IsA("Tool") then
					local arg1 = (select(1, ...))
					if arg1 == "Ammo" or arg1 == "TempAmmo" or arg1 == "RealAmmo" then
						return 999
					end
					if arg1 == "Cooldown" or arg1 == "ShotCooldownStarted" then
						return 0
					end
					if arg1 == "ReloadingWeapon" then
						return nil
					end
				end
				return oldNamecall(self, ...)
			end)
			_G.__NosrGodmodePersistent = true
			_G.__NosrGodmodeHookInstalled = true
			-- Install direct InfoModule.CanActivate patch for guaranteed shoot bypass.
			task.spawn(function()
				local ok2 = pcall(function()
					local Modules = Storage:WaitForChild("Modules", 30)
					if not Modules then return end
					local InfoModuleScript = Modules:WaitForChild("InfoModule", 30)
					if not InfoModuleScript then return end
					local InfoModule = require(InfoModuleScript)
					if typeof(InfoModule) == "table" and typeof(InfoModule.CanActivate) == "function" then
						_G.__NosrInfoCanActivateHooked = true
						_G.__NosrOriginalCanActivate = InfoModule.CanActivate
						InfoModule.CanActivate = function(...)
							if _G.__NosrGodmodePersistent then
								return true
							end
							return _G.__NosrOriginalCanActivate(...)
						end
					end
				end)
			end)
			-- ForceField handler hide visual + reparent out of character.
			local function handleFF(ff)
				pcall(function() ff.Visible = false end)
				pcall(function() ff.Parent = workspace end)
			end
			local function watchChar(char)
				for _, c in char:GetChildren() do
					if c:IsA("ForceField") then handleFF(c) end
				end
				char.ChildAdded:Connect(function(c)
					if c:IsA("ForceField") then
						task.wait()
						handleFF(c)
					end
				end)
			end
			if LocalPlayer.Character then
				watchChar(LocalPlayer.Character)
			end
			LocalPlayer.CharacterAdded:Connect(watchChar)
			-- Fake loading sentinels so Vanilla LocalHandler, Aura, Reload,
			-- Stomp, Knife + food handlers don't hang waiting for real ones.
			local function fakeLoaded()
				pcall(function()
					if not LocalPlayer:FindFirstChild("LOAD_SAVE_DATA") then
						local v = Instance.new("BoolValue")
						v.Name = "LOAD_SAVE_DATA"
						v.Value = true
						v.Parent = LocalPlayer
					end
				end)
				local char = LocalPlayer.Character
				if char and not char:FindFirstChild("FULLY_LOADED_CHAR") then
					pcall(function()
						local v = Instance.new("BoolValue")
						v.Name = "FULLY_LOADED_CHAR"
						v.Value = true
						v.Parent = char
					end)
				end
			end
			task.spawn(function()
				while true do
					fakeLoaded()
					task.wait(1)
				end
			end)
			LocalPlayer.CharacterAdded:Connect(function()
				task.wait(0.3)
				fakeLoaded()
			end)
		end)
	end)
]=]
-- If we arrive in-game and the persistent flag is set, this is a rejoin
-- triggered by the godmode toggle auto-enable the UI toggle so the user
-- sees the state.
if _G.__NosrGodmodePersistent then
	godmodeCfg.enabled = true
end
-- Executor-sanity check: if the user pressed godmode and rejoined, we
-- wrote DatHub/godmode_pending.txt before teleport. The queued payload
-- deletes the file as its first action. If the file still exists here on
-- hub re-load, queue_on_teleport silently dropped the payload meaning
-- the user's executor cannot persist godmode across rejoin. Warn them
-- plainly and delete the breadcrumb so we don't warn again.
task.spawn(function()
	task.wait(3)
	if typeof(isfile) ~= "function" then return end
	local okCheck, pending = pcall(function()
		return isfile("DatHub/godmode_pending.txt")
	end)
	if not okCheck or not pending then return end
	-- File survived. Clean it up and warn.
	pcall(function()
		if typeof(delfile) == "function" then
			delfile("DatHub/godmode_pending.txt")
		end
	end)
	-- Only warn if persistent is NOT set (if it is set somehow, the
	-- payload clearly ran but didn't clean up due to disk I/O glitch;
	-- no need to scare the user).
	if _G.__NosrGodmodePersistent then return end
	X.notify(
		"Godmode failed to persist",
		"your executor dropped queue_on_teleport silently godmode's hook never installed on rejoin. Try another executor for full godmode support.",
		15
	)
end)
-- ForceField handler: when godmode is active the server attaches a
-- ForceField child named "SpawnProtection" to the character. This
-- instance (1) renders Roblox's blue sphere FX and (2) is checked by
-- InfoModule.CanActivate if present, shots are blocked client-side.
-- We fix both by setting Visible = false (hides sphere) AND reparenting
-- out of Character (makes FindFirstChildOfClass return nil client
-- CanActivate passes shot remote fires). The ForceField instance
-- itself stays alive in workspace so server's own replicated reference
-- is untouched; server still treats us as shield-protected.
local ffWatchedChars = setmetatable({}, { __mode = "k" }) :: { [Instance]: boolean }
local function handleForceField(ff: Instance)
	if not godmodeCfg.enabled then return end
	pcall(function()
		(ff :: any).Visible = false
	end)
	-- Reparent out of character so the InfoModule check reads nil.
	pcall(function()
		ff.Parent = workspace
	end)
end
local function watchCharacter(char: Instance)
	if ffWatchedChars[char] then return end
	ffWatchedChars[char] = true
	for _, c in char:GetChildren() do
		if c:IsA("ForceField") then
			handleForceField(c)
		end
	end
	char.ChildAdded:Connect(function(c)
		if c:IsA("ForceField") then
			task.wait()
			handleForceField(c)
		end
	end)
end
if LocalPlayer.Character then
	watchCharacter(LocalPlayer.Character)
end
LocalPlayer.CharacterAdded:Connect(watchCharacter)
---------------------------------------------------------------- lifetime
local cleanups: { () -> () } = {}
local running = true
local function onCleanup(fn: () -> ())
	table.insert(cleanups, fn)
end
local function connect(signal: RBXScriptSignal, fn: (...any) -> ())
	local connection = signal:Connect(fn)
	onCleanup(function()
		connection:Disconnect()
	end)
end
local function unload()
	if not running then
		return
	end
	running = false
	for index = #cleanups, 1, -1 do
		local ok, err = pcall(cleanups[index])
		if not ok then
			warn("[dat_hub] cleanup: " .. tostring(err))
		end
	end
end
local env = X.getgenv()
if env.DatHubUnload then
	env.DatHubUnload()
end
if env.DatHub and env.DatHub.Unload then
	env.DatHub.Unload()
end
env.DatHubUnload = unload
if STATE then
	STATE.onCleanup(unload)
end
---------------------------------------------------------------- config
local Config: { [string]: any } = {
	SilentAim = false,
	SilentAimWallbang = false,
	HitChance = 100,
	TargetMode = "Everyone",
	LockSelected = true,
	AimPart = "Head",
	AimFovPixels = 150,
	ShowFov = true,
	AimAssist = false,
	AimRate = 12,
	TriggerBot = false,
	TriggerDelayMs = 0,
	HoldFire = false,
	HoldFireRate = 120,
	KillAura = false,
	KillAuraRate = 60,
	KillAuraWallbang = true,
	AutoKillSelected = false,
	NoSpread = false,
	NoRecoil = false,
	Esp = true,
	EspBoxStyle = "Corner",
	EspNames = true,
	EspInfo = true,
	EspHealth = true,
	EspArmor = true,
	EspSkeleton = false,
	EspHeadDot = true,
	EspFacing = false,
	EspTracers = false,
	EspArrows = true,
	EspChams = false,
	EspTeammates = false,
	EspStatus = true,
	EspDead = true,
	EspMaxDistance = 2000,
	DownedColor = Color3.fromRGB(190, 90, 255),
	DeadColor = Color3.fromRGB(160, 160, 160),
	EnemyColor = Color3.fromRGB(255, 80, 80),
	VisibleColor = Color3.fromRGB(255, 170, 40),
	SelectedColor = Color3.fromRGB(255, 255, 0),
	Fullbright = false,
	CameraFov = false,
	FieldOfView = 110,
	Speed = false,
	ExtraSpeed = 30,
	Fly = false,
	FlySpeed = 60,
	Noclip = false,
	InfiniteJump = false,
	AntiStomp = false,
	AntiStompHealth = 40,
	AutoArmor = false,
	ArmorThreshold = 180,
	AutoStomp = false,
	AutoStompSelected = false,
	AutoStompDelayMs = 150,
	StompSpam = false,
	StompSpamRate = 60,
	StompSpamMultiplier = 1,
	StompSpamHideLocalFX = true,
	StompMode = "Single",
	StompCircleRadius = 4,
	StompCircleSpeed = 6,
	StompDragDistance = 12,
	StompLaunchHeight = 80,
	StompDragCycleMs = 400,
	HideDesync = false,
	HideDesyncExtreme = false,
	HideDesyncJitter = true,
	SelfStompLoop = false,
	SelfStompDelayMs = 0,
	SelfShootBurst = 10,
	FpsSpoof = false,
	FpsSpoofValue = 240,
	KillMode = "Default",
	AutoStompOnDowned = false,
	InstantRespawn = false,
	SpectateTarget = false,
	RangeInfinity = true,
	MultiHit = false,
	MultiHitCount = 4,
	MultiHitRadius = 25,
	MultiHitDebug = false,
	AutoEquipDB = true,
	TpToDeath = false,
	RemoteControl = false,
	Controllers = {} :: { [string]: boolean },
	CustomStaff = {} :: { [string]: boolean },
	ModDetect = true,
	SpectatorAlert = false,
	ChatSpy = false,
	Godmode = false,
	AutoGrab = false,
	AutoGrabDelayMs = 1500,
	AutoGrabAlive = false,
}
local TEAM_COLOR = Color3.fromRGB(80, 220, 120)
local WHITE = Color3.fromRGB(255, 255, 255)
-- Precomputed Color3 constants for hot-path ESP/HUD draws so we never allocate
-- a new Color3 inside a per-frame loop.
local _HEALTH_RED = Color3.fromRGB(255, 0, 0)
local _HEALTH_YELLOW = Color3.fromRGB(255, 220, 0)
local _HEALTH_GREEN = Color3.fromRGB(0, 255, 0)
local _KO_RED = Color3.fromRGB(255, 60, 60)
local _BLACK = Color3.new(0, 0, 0)
local _DIM = Color3.new(0.2, 0.2, 0.2)
local TARGET_MODES = { "Everyone", "Single", "Multi" }
local Selected: { [string]: boolean } = {}
local Stats = { silentRedirects = 0, frameErrors = 0, remoteStomps = 0, killAuraShots = 0, launches = 0, dragLoops = 0 }
---------------------------------------------------------------- game queries
local function getRig(player: Player): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	if not character or not character.Parent then
		return nil, nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		return nil, nil, nil
	end
	return character, humanoid, root
end
local function bodyValue(character: Model, name: string): any
	local effects = character:FindFirstChild("BodyEffects")
	local value = effects and effects:FindFirstChild(name)
	if value and value:IsA("ValueBase") then
		return (value :: any).Value
	end
	return nil
end
-- Cached variant: when you already have the BodyEffects folder in hand (e.g.
-- after the first ESP/update call for the frame), skip the FindFirstChild
-- lookup. Hot path: ESP reads 3-4 body values per player per frame, every
-- single bodyValue call otherwise re-walks the character's children tree.
local function bodyValueCached(be: Instance?, name: string): any
	if not be then return nil end
	local value = be:FindFirstChild(name)
	if value and value:IsA("ValueBase") then
		return (value :: any).Value
	end
	return nil
end
local function infoValue(player: Player, name: string): any
	local folder = player:FindFirstChild("DataFolder")
	local info = folder and folder:FindFirstChild("Information")
	local value = info and info:FindFirstChild(name)
	if value and value:IsA("ValueBase") then
		return (value :: any).Value
	end
	return nil
end
local function statusOf(character: Model, humanoid: Humanoid): string?
	if bodyValue(character, "Dead") == true or humanoid.Health <= 0 then
		return "DEAD"
	end
	if bodyValue(character, "K.O") == true then
		return "DOWNED"
	end
	return nil
end
-- Same as statusOf but takes a pre-fetched BodyEffects folder, saving two
-- FindFirstChild("BodyEffects") calls per ESP update.
local function statusOfCached(be: Instance?, humanoid: Humanoid): string?
	if bodyValueCached(be, "Dead") == true or humanoid.Health <= 0 then
		return "DEAD"
	end
	if bodyValueCached(be, "K.O") == true then
		return "DOWNED"
	end
	return nil
end
-- isTeammate was pulling my BRTeam + Crew every single call (once per player
-- per frame in ESP). Those two values rarely change, so cache them on a short
-- TTL. _myTeamCache is checked then refreshed every 0.5s.
local _myTeamT, _myTeam, _myCrew = 0, nil :: any, nil :: any
local function _refreshMyTeam()
	local now = os.clock()
	if now - _myTeamT < 0.5 then return end
	_myTeamT = now
	_myTeam = LocalPlayer:GetAttribute("BRTeam")
	_myCrew = infoValue(LocalPlayer, "Crew")
end
local function isTeammate(player: Player): boolean
	_refreshMyTeam()
	if _myTeam ~= nil and _myTeam == player:GetAttribute("BRTeam") then
		return true
	end
	if type(_myCrew) == "string" and _myCrew ~= "" then
		return _myCrew == infoValue(player, "Crew")
	end
	return false
end
-- Catches shielded targets even when the shield is hidden the same way our
-- own godmode hides ours (reparented out of character for cleaner visuals)
-- OR named `SpawnProtection` instead of being a vanilla ForceField class
-- OR flagged by server attribute (GodModeNoWeapons / Invulnerable / Loading).
-- If any of these are true, the server will refuse damage to this target no
-- matter what the shooter does, so targeting code should skip them.
local function isTargetShielded(character: Model, humanoid: Humanoid?): boolean
	if character:FindFirstChildOfClass("ForceField") then return true end
	if character:FindFirstChild("SpawnProtection") then return true end
	if character:GetAttribute("GodModeNoWeapons") == true then return true end
	if character:GetAttribute("Invulnerable") == true then return true end
	if character:GetAttribute("Loading") == true then return true end
	if character:GetAttribute("IsLoading") == true then return true end
	if humanoid then
		if humanoid:GetAttribute("GodModeNoWeapons") == true then return true end
		if humanoid:GetAttribute("Invulnerable") == true then return true end
	end
	return false
end
-- Visibility raycast is one of the hottest per-frame ops in ESP (one cast per
-- player per frame). Hot-path optimizations:
--   * Reuse a single RaycastParams instance instead of allocating one per call
--   * Reuse a 2-slot ignore list; we only ever ignore the local character +
--     the "Blacklisted" workspace folder
--   * Cache results per-player for ~80ms (16Hz of fresh rays, 60Hz of reads)
local _visParams = RaycastParams.new()
_visParams.FilterType = Enum.RaycastFilterType.Exclude
local _visIgnore: { Instance } = table.create(2)
local _visCache: { [Model]: { t: number, v: boolean } } = {}
local VIS_CACHE_TTL = 0.08
local function isVisible(character: Model, part: BasePart): boolean
	local now = os.clock()
	local cached = _visCache[character]
	if cached and (now - cached.t) < VIS_CACHE_TTL then
		return cached.v
	end
	table.clear(_visIgnore)
	local myChar = LocalPlayer.Character
	if myChar then _visIgnore[#_visIgnore + 1] = myChar end
	local blacklisted = workspace:FindFirstChild("Blacklisted")
	if blacklisted then _visIgnore[#_visIgnore + 1] = blacklisted end
	_visParams.FilterDescendantsInstances = _visIgnore
	local origin = workspace.CurrentCamera.CFrame.Position
	local hit = workspace:Raycast(origin, part.Position - origin, _visParams)
	local v = hit == nil or hit.Instance:IsDescendantOf(character)
	_visCache[character] = { t = now, v = v }
	return v
end
local function screenDistance(part: BasePart): (number, boolean)
	local screen, onScreen = workspace.CurrentCamera:WorldToViewportPoint(part.Position)
	return (Vector2.new(screen.X, screen.Y) - X.aimPoint()).Magnitude, onScreen
end
local function getAimPart(character: Model): BasePart?
	if Config.AimPart ~= "Closest" then
		local part = character:FindFirstChild(Config.AimPart)
		return if part and part:IsA("BasePart") then part else nil
	end
	local best: BasePart? = nil
	local bestDistance = math.huge
	for _, name in { "Head", "UpperTorso", "LowerTorso", "HumanoidRootPart" } do
		local part = character:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			local distance = screenDistance(part)
			if distance < bestDistance then
				best, bestDistance = part, distance
			end
		end
	end
	return best
end
local function isValidTarget(player: Player): (boolean, BasePart?)
	if player == LocalPlayer then
		return false, nil
	end
	local picked = Config.TargetMode ~= "Everyone" and Selected[player.Name] == true
	if Config.TargetMode ~= "Everyone" and not picked then
		return false, nil
	end
	if isTeammate(player) and not picked then
		return false, nil
	end
	local character, humanoid = getRig(player)
	if not character or not humanoid or statusOf(character, humanoid) then
		return false, nil
	end
	if isTargetShielded(character, humanoid) then
		return false, nil
	end
	local part = getAimPart(character)
	return part ~= nil, part
end
local function findTarget(requireOnScreen: boolean): (BasePart?, Player?)
	local best: BasePart? = nil
	local bestPlayer: Player? = nil
	local bestScore = math.huge
	for _, player in Players:GetPlayers() do
		local valid, part = isValidTarget(player)
		if not valid or not part then
			continue
		end
		local distance, onScreen = screenDistance(part)
		local locked = Config.TargetMode ~= "Everyone" and Config.LockSelected
		if (requireOnScreen or not locked) and not onScreen then
			continue
		end
		if not locked and distance > Config.AimFovPixels then
			continue
		end
		local score = if locked then distance - 1e9 else distance
		-- SilentAimWallbang: skip the LoS check so silent aim targets players
		-- behind walls / terrain / the whole map.
		local vis = Config.SilentAimWallbang or isVisible(player.Character :: Model, part)
		if score < bestScore and vis then
			best, bestPlayer, bestScore = part, player, score
		end
	end
	return best, bestPlayer
end
---------------------------------------------------------------- weapons
local found = X.gcFind({ "Raycast", "Shoot", "ReconcileDamageBatch" })
local GunManager: any = #found == 1 and found[1] or nil
local originalRaycast: any = GunManager and rawget(GunManager, "Raycast")
if type(originalRaycast) ~= "function" then
	GunManager = nil
end
X.caps.gun = GunManager ~= nil
-- Kill target picker. KillAura: any living enemy anywhere, no FOV, no
-- visibility. AutoKillSelected: only players in the Selected set (ignores
-- teammate filter so a selected teammate can still be targeted). Returns the
-- preferred aim part on that player.
local function pickKillPart(character: Model): BasePart?
	local aimName = Config.AimPart
	if aimName and aimName ~= "Closest" then
		local p = character:FindFirstChild(aimName)
		if p and p:IsA("BasePart") then
			return p
		end
	end
	for _, name in { "Head", "UpperTorso", "LowerTorso", "HumanoidRootPart" } do
		local p = character:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			return p
		end
	end
	return nil
end
local function findKillTarget(): (BasePart?, Player?)
	local myRoot: BasePart? = nil
	local myChar = LocalPlayer.Character
	if myChar then
		local root = myChar:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			myRoot = root
		end
	end
	local origin = myRoot and myRoot.Position or workspace.CurrentCamera.CFrame.Position
	local best: BasePart? = nil
	local bestPlayer: Player? = nil
	local bestDistance = math.huge
	local selectedOnly = Config.AutoKillSelected and not Config.KillAura
	for _, player in Players:GetPlayers() do
		if player == LocalPlayer then
			continue
		end
		if selectedOnly then
			if not Selected[player.Name] then
				continue
			end
		else
			if isTeammate(player) and not Selected[player.Name] then
				continue
			end
		end
		local character, humanoid = getRig(player)
		if not character or not humanoid then
			continue
		end
		if statusOf(character, humanoid) then
			continue
		end
		if isTargetShielded(character, humanoid) then
			continue
		end
		local part = pickKillPart(character)
		if not part then
			continue
		end
		local d = (part.Position - origin).Magnitude
		if d < bestDistance then
			best, bestPlayer, bestDistance = part, player, d
		end
	end
	return best, bestPlayer
end
local function hookedRaycast(self, tool, mousePoint, player, range, ...)
	-- Instant-kill override: when a burst is active, lock the raycast onto
	-- the named victim regardless of other targeting toggles. Wallbang +
	-- faked Distance=1 so the server's weapon-range check always passes,
	-- no matter how far the actual target is.
	if _G.__DatHubKillState.name and player == LocalPlayer then
		local vp = Players:FindFirstChild(_G.__DatHubKillState.name)
		if vp and vp:IsA("Player") then
			local vc, _, vr = getRig(vp :: Player)
			local hitPart = vc and (vc:FindFirstChild("Head") or vr) or vr
			if hitPart then
				Stats.silentRedirects += 1
				local hitPos = hitPart.Position
				return {
					Position = hitPos,
					Instance = hitPart,
					Normal = Vector3.new(0, 1, 0),
					Material = Enum.Material.Plastic,
					-- Lie about distance so any weapon with a range cap accepts.
					Distance = 1,
				}
			end
		end
	end
	if (Config.KillAura or Config.AutoKillSelected) and player == LocalPlayer then
		local target = findKillTarget()
		if target then
			mousePoint = target.Position
			Stats.silentRedirects += 1
			-- Fire multi-hit follow-up shots in parallel if enabled
			if Config.MultiHit and _G.__DatHubHooks and _G.__DatHubHooks.fireMultiHit then
				task.spawn(_G.__DatHubHooks.fireMultiHit, target)
			end
			if Config.KillAuraWallbang or Config.RangeInfinity then
				local hitPos = target.Position
				return {
					Position = hitPos,
					Instance = target,
					Normal = Vector3.new(0, 1, 0),
					Material = Enum.Material.Plastic,
					Distance = Config.RangeInfinity and 1 or 0,
				}
			end
		end
	end
	if Config.SilentAim and player == LocalPlayer and math.random() * 100 < Config.HitChance then
		local ok, target = pcall(findTarget, false)
		if ok and target then
			mousePoint = target.Position
			Stats.silentRedirects += 1
			-- Fire multi-hit here too so ricochet works with silent aim, not
			-- only kill aura.
			if Config.MultiHit and _G.__DatHubHooks and _G.__DatHubHooks.fireMultiHit then
				task.spawn(_G.__DatHubHooks.fireMultiHit, target)
			end
			if Config.RangeInfinity then
				return {
					Position = target.Position,
					Instance = target,
					Normal = Vector3.new(0, 1, 0),
					Material = Enum.Material.Plastic,
					Distance = 1,
				}
			end
		end
	end
	-- RangeInfinity fallback: applies to ANY shot from LocalPlayer, including
	-- manual aim (no silent aim). Runs the real raycast, keeps the real hit
	-- point, lies about Distance so server range caps pass. Fixes the
	-- "Q-lock + manual click = range caps still apply" case.
	if Config.RangeInfinity and player == LocalPlayer then
		local realResult = originalRaycast(self, tool, mousePoint, player, range, ...)
		if realResult then
			return {
				Position = realResult.Position,
				Instance = realResult.Instance,
				Normal = realResult.Normal,
				Material = realResult.Material,
				Distance = 1,
			}
		end
	end
	return originalRaycast(self, tool, mousePoint, player, range, ...)
end
if GunManager then
	GunManager.Raycast = hookedRaycast
end
onCleanup(function()
	if GunManager and GunManager.Raycast == hookedRaycast then
		GunManager.Raycast = originalRaycast
	end
end)
local spreadTable = GunManager and rawget(GunManager, "[Double-Barrel SG]")
local savedSpread: { { Vector3 } }? = nil
local function setNoSpread(enabled: boolean)
	if type(spreadTable) ~= "table" then
		warn("[dat_hub] pellet pattern table is missing")
		return
	end
	if enabled and not savedSpread then
		local saved = {}
		for i, pattern in spreadTable do
			saved[i] = table.clone(pattern)
			for j in pattern do
				pattern[j] = Vector3.zero
			end
		end
		savedSpread = saved
	elseif not enabled and savedSpread then
		for i, pattern in savedSpread do
			for j, offset in pattern do
				spreadTable[i][j] = offset
			end
		end
		savedSpread = nil
	end
end
local recoilOriginals: { [any]: any } = {}
local function noRecoil() end
-- Walk the GC for every weapon-handler table (CameraRecoil / Init / TweenReticle
-- is the distinctive signature) and replace CameraRecoil with a no-op. Keep the
-- original so we can restore. Safe to call repeatedly already-hooked tables
-- are skipped, and new tables (after respawn or weapon swap) get picked up.
local function rehookRecoil()
	local ok, classes = pcall(X.gcFind, { "CameraRecoil", "Init", "TweenReticle" })
	if not ok or type(classes) ~= "table" then
		return
	end
	for _, class in classes do
		local current = rawget(class, "CameraRecoil")
		if type(current) == "function" and current ~= noRecoil then
			if recoilOriginals[class] == nil then
				recoilOriginals[class] = current
			end
			rawset(class, "CameraRecoil", noRecoil)
		end
	end
end
local function setNoRecoil(enabled: boolean)
	if enabled then
		rehookRecoil()
	else
		for class, original in recoilOriginals do
			if rawget(class, "CameraRecoil") == noRecoil then
				rawset(class, "CameraRecoil", original)
			end
		end
		table.clear(recoilOriginals)
	end
end
onCleanup(function()
	setNoSpread(false)
	setNoRecoil(false)
end)
-- Persistent watchdog: rehook every 0.5s while NoRecoil is on. The gun modules
-- are re-required on respawn and on weapon swap, so a one-shot hook on init
-- misses the new tables. Polling closes the gap without a permanent cost when
-- the toggle is off.
task.spawn(function()
	while running do
		if Config.NoRecoil then
			pcall(rehookRecoil)
		end
		task.wait(1)
	end
end)
-- Also rehook aggressively right after respawn, since the window between
-- CharacterAdded and the next 0.5s tick is where a shot could still kick the
-- camera.
connect(LocalPlayer.CharacterAdded, function()
	for _ = 1, 8 do
		task.wait(0.25)
		if not running then
			return
		end
		if Config.NoRecoil then
			pcall(rehookRecoil)
		end
	end
end)
---------------------------------------------------------------- stomp animation
-- Loaded once per character. The server accepts the AnimationTrack reference
-- even when we never play it, so no animation ever shows on us.
local stompTrack: AnimationTrack? = nil
local function getStompTrack(): AnimationTrack?
	if stompTrack and (stompTrack :: any).Parent then
		return stompTrack
	end
	if not StompAnimationAsset then
		return nil
	end
	local _, humanoid = getRig(LocalPlayer)
	if not humanoid then
		return nil
	end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return nil
	end
	local ok, track = pcall(function()
		return animator:LoadAnimation(StompAnimationAsset)
	end)
	if ok and track then
		stompTrack = track
		return track
	end
	return nil
end
connect(LocalPlayer.CharacterAdded, function()
	stompTrack = nil
end)
---------------------------------------------------------------- drawing
local function newDrawing(kind: string, properties: { [string]: any }?): any
	local object = (X.Drawing.new :: any)(kind)
	object.Visible = false
	if properties then
		for key, value in properties do
			object[key] = value
		end
	end
	return object
end
local BONES = {
	{ "Head", "UpperTorso" },
	{ "UpperTorso", "LowerTorso" },
	{ "UpperTorso", "LeftUpperArm" },
	{ "LeftUpperArm", "LeftLowerArm" },
	{ "LeftLowerArm", "LeftHand" },
	{ "UpperTorso", "RightUpperArm" },
	{ "RightUpperArm", "RightLowerArm" },
	{ "RightLowerArm", "RightHand" },
	{ "LowerTorso", "LeftUpperLeg" },
	{ "LeftUpperLeg", "LeftLowerLeg" },
	{ "LeftLowerLeg", "LeftFoot" },
	{ "LowerTorso", "RightUpperLeg" },
	{ "RightUpperLeg", "RightLowerLeg" },
	{ "RightLowerLeg", "RightFoot" },
}
local espObjects: { [Player]: any } = {}
local function getEsp(player: Player): any
	local esp = espObjects[player]
	if esp then
		return esp
	end
	esp = {
		box = newDrawing("Square", { Thickness = 1, Filled = false }),
		boxOutline = newDrawing("Square", { Thickness = 3, Filled = false, Color = Color3.new(0, 0, 0), Transparency = 0.6 }),
		name = newDrawing("Text", { Size = 14, Center = true, Outline = true }),
		status = newDrawing("Text", { Size = 18, Center = true, Outline = true }),
		info = newDrawing("Text", { Size = 13, Center = true, Outline = true }),
		health = newDrawing("Line", { Thickness = 2 }),
		healthBg = newDrawing("Line", { Thickness = 4, Color = Color3.new(0, 0, 0), Transparency = 0.6 }),
		armor = newDrawing("Line", { Thickness = 2, Color = Color3.fromRGB(70, 150, 255) }),
		armorBg = newDrawing("Line", { Thickness = 4, Color = Color3.new(0, 0, 0), Transparency = 0.6 }),
		healthText = newDrawing("Text", { Size = 11, Center = true, Outline = true, Color = WHITE }),
		tracer = newDrawing("Line", { Thickness = 1 }),
		head = newDrawing("Circle", { Thickness = 1, Filled = false, Radius = 4 }),
		arrow = newDrawing("Triangle", { Filled = true }),
		-- Selection highlighters
		targetArrow = newDrawing("Triangle", { Filled = true }),
		targetTag = newDrawing("Text", { Size = 18, Center = true, Outline = true }),
		ringOuter = newDrawing("Circle", { Thickness = 2, Filled = false, Radius = 14, NumSides = 32 }),
		ringInner = newDrawing("Circle", { Thickness = 1, Filled = false, Radius = 7, NumSides = 24 }),
		-- Status icon above head when downed
		koBar1 = newDrawing("Line", { Thickness = 3, Color = Color3.fromRGB(255, 60, 60) }),
		koBar2 = newDrawing("Line", { Thickness = 3, Color = Color3.fromRGB(255, 60, 60) }),
		-- Facing direction indicator (line pointing where the enemy looks)
		facing = newDrawing("Line", { Thickness = 2 }),
		corners = {},
		bones = {},
	}
	for index = 1, 8 do
		esp.corners[index] = newDrawing("Line", { Thickness = 2 })
	end
	for index = 1, #BONES do
		esp.bones[index] = newDrawing("Line", { Thickness = 1 })
	end
	espObjects[player] = esp
	return esp
end
local eachDrawing: (any, (any) -> ()) -> ()
do
	local KEYS = {
		"box", "boxOutline", "name", "status", "info", "health", "healthBg", "armor", "armorBg", "healthText", "tracer",
		"head", "arrow", "targetArrow", "targetTag", "ringOuter", "ringInner", "koBar1", "koBar2", "facing",
	}
	eachDrawing = function(esp: any, fn: (any) -> ())
		for _, key in KEYS do
			fn(esp[key])
		end
		for _, line in esp.corners do
			fn(line)
		end
		for _, line in esp.bones do
			fn(line)
		end
	end
end
local function hideDrawing(object: any)
	if object.Visible then
		object.Visible = false
	end
end
local function removeDrawing(object: any)
	object:Remove()
end
local function removeEsp(player: Player)
	local esp = espObjects[player]
	if esp then
		eachDrawing(esp, removeDrawing)
		if esp.highlight then
			esp.highlight:Destroy()
		end
		espObjects[player] = nil
	end
end
local function setLine(line: any, from: Vector2, to: Vector2, color: Color3)
	line.From = from
	line.To = to
	line.Color = color
	line.Visible = true
end
local function updateEsp(player: Player, myRoot: BasePart?)
	local esp = getEsp(player)
	if esp.shown then
		eachDrawing(esp, hideDrawing)
		esp.shown = false
		if esp.highlight then
			esp.highlight.Enabled = false
		end
	end
	if not Config.Esp then
		return
	end

	local character, humanoid, root = getRig(player)
	if not character or not humanoid or not root then
		return
	end
	-- Hot-path caches: look up each child ONCE and reuse everywhere below.
	-- Per-player per-frame this saves ~6 FindFirstChild calls into the C++
	-- instance tree (BE three times, Head twice, UpperTorso, Tool). With 10
	-- players that's 60 fewer roundtrips per frame.
	local be = character:FindFirstChild("BodyEffects")
	local _head = character:FindFirstChild("Head")
	local headPart: BasePart? = nil
	if _head and _head:IsA("BasePart") then
		headPart = _head :: BasePart
	end
	local tool = character:FindFirstChildOfClass("Tool")
	local status = statusOfCached(be, humanoid)
	if status == "DEAD" and not Config.EspDead then
		return
	end
	local selected = Selected[player.Name] == true
	local clock = os.clock()
	if clock - (esp.teamAt or 0) > 0.5 then
		esp.team, esp.teamAt = isTeammate(player), clock
	end
	local teammate = esp.team
	if teammate and not Config.EspTeammates and not selected then
		return
	end

	local camera = workspace.CurrentCamera
	local distance = (root.Position - (myRoot and myRoot.Position or camera.CFrame.Position)).Magnitude
	if distance > Config.EspMaxDistance and not selected then
		return
	end
	esp.shown = true

	local anchor: BasePart = root
	if status then
		local torso = character:FindFirstChild("UpperTorso")
		if torso and torso:IsA("BasePart") then
			anchor = torso
		end
	end

	local statusColor = if status == "DEAD" then Config.DeadColor else Config.DownedColor
	local visible = isVisible(character, root)
	local color = Config.EnemyColor
	if selected then
		-- Pulse between SelectedColor and bright white for high contrast
		local t = (math.sin(os.clock() * 6) + 1) * 0.5
		color = Config.SelectedColor:Lerp(Color3.new(1, 1, 1), t * 0.6)
	elseif status then
		color = statusColor
	elseif teammate then
		color = TEAM_COLOR
	elseif visible then
		color = Config.VisibleColor
	end
	-- Dim color when behind walls (non-selected only selected stays bright)
	if not selected and not visible and not status and not teammate then
		color = color:Lerp(_DIM, 0.35)
	end

	if Config.EspChams then
		if not esp.highlight then
			local highlight = Instance.new("Highlight")
			highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			highlight.OutlineColor = WHITE
			highlight.Parent = X.gethui()
			esp.highlight = highlight
		end
		esp.highlight.Adornee = character
		esp.highlight.FillColor = color
		esp.highlight.FillTransparency = selected and 0.25 or 0.6
		esp.highlight.OutlineColor = selected and color or WHITE
		esp.highlight.OutlineTransparency = selected and 0 or 0.3
		esp.highlight.Enabled = true
	end

	local viewport = camera.ViewportSize
	local screen, onScreen = camera:WorldToViewportPoint(anchor.Position)

	if not onScreen then
		if Config.EspArrows and status ~= "DEAD" then
			local relative = camera.CFrame:PointToObjectSpace(anchor.Position)
			local direction = Vector2.new(relative.X, -relative.Y)
			direction = if direction.Magnitude > 0.001 then direction.Unit else Vector2.new(0, 1)
			local tip = viewport / 2 + direction * math.min(viewport.X, viewport.Y) * 0.35
			local side = Vector2.new(-direction.Y, direction.X)
			esp.arrow.PointA = tip + direction * 12
			esp.arrow.PointB = tip + side * 7
			esp.arrow.PointC = tip - side * 7
			esp.arrow.Color = color
			esp.arrow.Visible = true
		end
		return
	end

	local top = camera:WorldToViewportPoint(anchor.Position + Vector3.new(0, 3, 0))
	local bottom = camera:WorldToViewportPoint(anchor.Position - Vector3.new(0, 3.2, 0))
	local height = math.abs(bottom.Y - top.Y)
	local width = height * 0.55
	local left, right = screen.X - width / 2, screen.X + width / 2
	local high, low = top.Y, top.Y + height
	local menuLow = X.menuLow
	if menuLow and left - 24 <= X.menuHigh.X and right + 24 >= menuLow.X
		and high - 50 <= X.menuHigh.Y and low + 44 >= menuLow.Y then
		return -- behind the open menu
	end

	local boxThickness = selected and 3 or 1
	if Config.EspBoxStyle == "Full" then
		-- Black outline under the colored box for readability on bright backgrounds
		esp.boxOutline.Position = Vector2.new(left - 1, high - 1)
		esp.boxOutline.Size = Vector2.new(width + 2, height + 2)
		esp.boxOutline.Thickness = boxThickness + 2
		esp.boxOutline.Visible = true
		esp.box.Position = Vector2.new(left, high)
		esp.box.Size = Vector2.new(width, height)
		esp.box.Color = color
		esp.box.Thickness = boxThickness
		esp.box.Visible = true
	elseif Config.EspBoxStyle == "Corner" then
		local w, h = width * 0.3, height * 0.2
		local points = {
			{ left, high, w, 0 },
			{ left, high, 0, h },
			{ right, high, -w, 0 },
			{ right, high, 0, h },
			{ left, low, w, 0 },
			{ left, low, 0, -h },
			{ right, low, -w, 0 },
			{ right, low, 0, -h },
		}
		for index, point in points do
			local from = Vector2.new(point[1], point[2])
			setLine(esp.corners[index], from, from + Vector2.new(point[3], point[4]), color)
			esp.corners[index].Thickness = boxThickness
		end
	end

	-- SELECTED target markers: large downward arrow above head + bright tag.
	if selected then
		local tagY = high - 42
		-- Big down-pointing triangle
		local tipY = high - 10
		local sz = 14
		esp.targetArrow.PointA = Vector2.new(screen.X, tipY)
		esp.targetArrow.PointB = Vector2.new(screen.X - sz, tipY - sz * 1.3)
		esp.targetArrow.PointC = Vector2.new(screen.X + sz, tipY - sz * 1.3)
		esp.targetArrow.Color = color
		esp.targetArrow.Visible = true
		-- Pulsing text tag
		if not esp.tagSet then
			esp.tagSet = true
			esp.targetTag.Text = " TARGET "
		end
		esp.targetTag.Position = Vector2.new(screen.X, tagY)
		esp.targetTag.Color = color
		esp.targetTag.Visible = true
		-- Double ring on head region for extreme visibility
		if headPart then
			local hp, hv = camera:WorldToViewportPoint(headPart.Position)
			if hv then
				local pulseRadius = 14 + math.sin(os.clock() * 8) * 4
				esp.ringOuter.Position = Vector2.new(hp.X, hp.Y)
				esp.ringOuter.Radius = pulseRadius
				esp.ringOuter.Color = color
				esp.ringOuter.Visible = true
				esp.ringInner.Position = Vector2.new(hp.X, hp.Y)
				esp.ringInner.Radius = pulseRadius * 0.5
				esp.ringInner.Color = WHITE
				esp.ringInner.Visible = true
			end
		end
	end

	if Config.EspNames then
		local prefix = selected and " " or ""
		local suffix = selected and " " or ""
		local nameText = prefix .. player.DisplayName .. " (@" .. player.Name .. ")" .. suffix
		if esp.nameText ~= nameText then
			esp.nameText = nameText
			esp.name.Text = nameText
		end
		local nameSize = selected and 16 or 14
		if esp.nameSize ~= nameSize then
			esp.nameSize = nameSize
			esp.name.Size = nameSize
		end
		esp.name.Position = Vector2.new(screen.X, high - (selected and 22 or 18))
		esp.name.Color = color
		esp.name.Visible = true
	end

	if Config.EspStatus and status then
		if esp.statusText ~= status then
			esp.statusText = status
			esp.status.Text = "[ " .. status .. " ]"
		end
		esp.status.Position = Vector2.new(screen.X, high - (if Config.EspNames then 40 else 22))
		esp.status.Color = statusColor
		esp.status.Visible = true
		-- Giant red X when KO'd for instant readability from across the map
		if status == "DOWNED" then
			local cx, cy = screen.X, (high + low) * 0.5
			local xs = math.max(14, width * 0.35)
			setLine(esp.koBar1, Vector2.new(cx - xs, cy - xs), Vector2.new(cx + xs, cy + xs), _KO_RED)
			setLine(esp.koBar2, Vector2.new(cx - xs, cy + xs), Vector2.new(cx + xs, cy - xs), _KO_RED)
			esp.koBar1.Thickness = 3
			esp.koBar2.Thickness = 3
		end
	end

	local armor = tonumber(bodyValueCached(be, "Armor")) or 0

	if Config.EspInfo then
		local text = string.format("%d hp %d armor %dm", math.floor(humanoid.Health), armor, math.floor(distance))
		if tool then
			text ..= "\n" .. tool.Name
		end
		if clock - (esp.infoAt or 0) > 0.5 then
			esp.streak, esp.wanted, esp.infoAt = infoValue(player, "Streak"), infoValue(player, "Wanted"), clock
		end
		local streak, wanted = esp.streak, esp.wanted
		if streak or wanted then
			text ..= "\nstreak " .. tostring(streak or 0) .. " wanted " .. tostring(wanted or 0)
		end
		if esp.infoText ~= text then
			esp.infoText = text
			esp.info.Text = text
		end
		esp.info.Position = Vector2.new(screen.X, low + 2)
		esp.info.Color = color
		esp.info.Visible = true
	end

	if Config.EspHealth then
		local maxHealth = math.max(humanoid.MaxHealth, 1)
		local ratio = math.clamp(humanoid.Health / maxHealth, 0, 1)
		-- Smoother gradient: red yellow green (precomputed constants to avoid
		-- Color3.fromRGB allocations every frame)
		local healthColor: Color3
		if ratio < 0.5 then
			healthColor = _HEALTH_RED:Lerp(_HEALTH_YELLOW, ratio * 2)
		else
			healthColor = _HEALTH_YELLOW:Lerp(_HEALTH_GREEN, (ratio - 0.5) * 2)
		end
		setLine(esp.healthBg, Vector2.new(left - 5, low), Vector2.new(left - 5, low - height), _BLACK)
		esp.healthBg.Transparency = 0.6
		setLine(esp.health, Vector2.new(left - 5, low), Vector2.new(left - 5, low - height * ratio), healthColor)
		local healthString = string.format("%d", math.floor(humanoid.Health))
		if esp.healthString ~= healthString then
			esp.healthString = healthString
			esp.healthText.Text = healthString
		end
		esp.healthText.Position = Vector2.new(left - 14, low - height - 2)
		esp.healthText.Visible = true
	end

	if Config.EspArmor and armor > 0 then
		local ratio = math.clamp(armor / 200, 0, 1)
		setLine(esp.armorBg, Vector2.new(right + 5, low), Vector2.new(right + 5, low - height), _BLACK)
		esp.armorBg.Transparency = 0.6
		esp.armor.From = Vector2.new(right + 5, low)
		esp.armor.To = Vector2.new(right + 5, low - height * ratio)
		esp.armor.Visible = true
	end

	-- Tracer always on for selected target (ignores EspTracers toggle) + thicker + brighter
	if Config.EspTracers or selected then
		setLine(esp.tracer, Vector2.new(viewport.X / 2, viewport.Y), Vector2.new(screen.X, low), color)
		esp.tracer.Thickness = selected and 2 or 1
	end

	if Config.EspHeadDot and headPart then
		local point, hvisible = camera:WorldToViewportPoint(headPart.Position)
		if hvisible then
			esp.head.Position = Vector2.new(point.X, point.Y)
			esp.head.Color = color
			esp.head.Radius = selected and 7 or 4
			esp.head.Thickness = selected and 2 or 1
			esp.head.Visible = true
		end
	end

	-- Facing-direction indicator: line out of the head in the enemy's look direction.
	if Config.EspFacing and headPart then
		local hp, hv = camera:WorldToViewportPoint(headPart.Position)
		local fp, fv = camera:WorldToViewportPoint(headPart.Position + headPart.CFrame.LookVector * 5)
		if hv and fv then
			setLine(esp.facing, Vector2.new(hp.X, hp.Y), Vector2.new(fp.X, fp.Y), WHITE)
		end
	end

	if Config.EspSkeleton then
		for index, bone in BONES do
			local a, b = character:FindFirstChild(bone[1]), character:FindFirstChild(bone[2])
			if a and b and a:IsA("BasePart") and b:IsA("BasePart") then
				local from, fromVisible = camera:WorldToViewportPoint(a.Position)
				local to, toVisible = camera:WorldToViewportPoint(b.Position)
				if fromVisible and toVisible then
					setLine(esp.bones[index], Vector2.new(from.X, from.Y), Vector2.new(to.X, to.Y), color)
				end
			end
		end
	end
end
local hud = newDrawing("Text", { Size = 14, Outline = true, Position = Vector2.new(10, 200), Color = WHITE })
local fovCircle = newDrawing("Circle", { Thickness = 1, Filled = false, Color = WHITE })
onCleanup(function()
	hud:Remove()
	fovCircle:Remove()
	for player in table.clone(espObjects) do
		removeEsp(player)
	end
end)
connect(Players.PlayerRemoving, removeEsp)
---------------------------------------------------------------- actions
-- Armor stands have ClickDetector.MaxActivationDistance = 9 studs and the
-- server validates it, so the character's HumanoidRootPart must briefly be
-- within range of the stand at click-time. Minimize that visible window by:
-- 1. skipping the TP entirely if a stand is already in range,
-- 2. holding the TP for exactly 1 Heartbeat (just enough for the server to
-- receive our new position in the physics replication packet before the
-- click arrives),
-- 3. TPing back home immediately after firing the click,
-- 4. doing all armor-change verification + retries AT HOME, not at the stand.
-- Net: ~33ms visible at the stand per cycle vs ~300ms before.
local armorBusy = false
-- Set true while CharacterAdded is pending its TP to the death spot. Auto-
-- armor gates on this so the armor loop can't save the respawn-point CFrame
-- as "home", warp to the stand, buy armor, then warp BACK to the respawn
-- point right as the death-spot TP tries to move us the two races would
-- otherwise end at whichever ran last (usually the respawn point, visible
-- as a bounce). CharacterAdded flips this true at the start of its TP path
-- and false right after assigning the death-spot CFrame.
local tpToDeathInProgress = false
local function nearestArmorStand(root: BasePart): (ClickDetector?, BasePart?, number)
	-- The ClickDetector lives on BuyClickHitbox, and the server's distance
	-- check is against ClickDetector.Parent.Position NOT the Head sign (which
	-- floats 2 studs below the hitbox). Pick stands by hitbox distance.
	local store = workspace:FindFirstChild("Store")
	if not store then
		return nil, nil, math.huge
	end
	local bestDetector: ClickDetector? = nil
	local bestHitbox: BasePart? = nil
	local bestDistance = math.huge
	for _, model in store:GetChildren() do
		if model.Name == "[Armor]" then
			local hitbox = model:FindFirstChild("BuyClickHitbox")
			local detector = hitbox and (hitbox :: Instance):FindFirstChildOfClass("ClickDetector")
			if hitbox and hitbox:IsA("BasePart") and detector then
				local d = (hitbox.Position - root.Position).Magnitude
				if d < bestDistance then
					bestDetector, bestHitbox, bestDistance = detector, hitbox, d
				end
			end
		end
	end
	return bestDetector, bestHitbox, bestDistance
end
local function tryArmorFast(character: Model, root: BasePart): boolean
	-- Save state for restore
	local armorHome = hideHome or root.CFrame
	local homeVel = root.AssemblyLinearVelocity
	-- Find nearest stand against the home position (not hidden Y=1e13 pos)
	local probe = { Position = armorHome.Position } :: any
	local detector, hitbox, distance = nearestArmorStand(probe)
	if not detector or not hitbox then
		return false
	end
	local before = tonumber(bodyValue(character, "Armor")) or 0
	local target = CFrame.new(hitbox.Position + Vector3.new(0, 2, 0))
	local needTP = distance > 6.0 or (hideHome ~= nil)

	-- CRITICAL: temporarily freeze the kill-aura / hold-fire loops so they
	-- don't fire tool:Activate() during our TP cycle (which can slide the
	-- character via recoil animation or trigger reload animations that
	-- interfere with the server's distance validation).
	local wasKillAura = Config.KillAura
	local wasAuto = Config.AutoKillSelected
	local wasHold = Config.HoldFire
	Config.KillAura = false
	Config.AutoKillSelected = false
	Config.HoldFire = false

	local success = false
	local attempt = 0
	-- Try up to 3 times, each attempt is a fresh TP hold click cycle.
	while attempt < 3 and not success do
		attempt += 1
		if not running or not root.Parent then
			break
		end
		if needTP then
			root.CFrame = target
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			-- Hard pin for 8 heartbeats so the server definitely sees us at
			-- the stand. On high ping, 5 wasn't enough 8 is the known
			-- reliable count. Do NOT reduce without testing on high ping.
			for _ = 1, 8 do
				RunService.Heartbeat:Wait()
				if not running or not root.Parent then
					break
				end
				root.CFrame = target
				root.AssemblyLinearVelocity = Vector3.zero
			end
		end
		-- Fire the click. Both signatures in case the executor is picky
		-- about the distance argument some reject the single-arg form,
		-- some reject the (detector, dist) form, so we try both.
		pcall(function()
			(X.api.fireclickdetector :: any)(detector, 0)
		end)
		pcall(function()
			(X.api.fireclickdetector :: any)(detector)
		end)
		-- Keep pinned for 3 more heartbeats so the server's distance check
		-- (which may run after the click receipt) still sees us there.
		for _ = 1, 3 do
			RunService.Heartbeat:Wait()
			if not running or not root.Parent then
				break
			end
			root.CFrame = target
		end
		-- Verify: did armor increase? Up to 12 frames (~200ms).
		for _ = 1, 12 do
			RunService.Heartbeat:Wait()
			if not running or not root.Parent then
				break
			end
			local now = tonumber(bodyValue(character, "Armor")) or 0
			if now > before then
				success = true
				break
			end
		end
		if not success then
			-- Stand may have a server-side cooldown; wait briefly before retry.
			task.wait(0.15)
		end
	end
	-- Restore position and the fire-loop toggles
	if needTP and root.Parent then
		root.CFrame = armorHome
		root.AssemblyLinearVelocity = homeVel
	end
	Config.KillAura = wasKillAura
	Config.AutoKillSelected = wasAuto
	Config.HoldFire = wasHold
	return success
end
local function buyArmor()
	if not X.api.fireclickdetector then
		X.notify("Armor", "your executor can't click detectors (fireclickdetector)", 4)
		return
	end
	if armorBusy then
		return
	end
	local character, humanoid, root = getRig(LocalPlayer)
	if not character or not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	if bodyValue(character, "K.O") == true then
		return
	end
	armorBusy = true
	for attempt = 1, 3 do
		if not running or not root.Parent then
			break
		end
		if tryArmorFast(character, root) then
			break
		end
	end
	armorBusy = false
end
-- Dedicated loop: watches armor and triggers buyArmor the instant it drops
-- below threshold but only when armor is actually missing (< MAX_ARMOR), and
-- with a cooldown after any attempt so a failed buy can't spam the stand.
local MAX_ARMOR = 200
local lastArmorAttemptAt = 0
task.spawn(function()
	while running do
		-- Four gates on the outer check: toggle on, no buy in flight, not
		-- mid-respawn-TP (the death-spot handler owns the HRP during that
		-- window), character alive and not downed.
		if Config.AutoArmor and not armorBusy and not tpToDeathInProgress then
			local character, humanoid = getRig(LocalPlayer)
			if character and humanoid and humanoid.Health > 0 and bodyValue(character, "K.O") ~= true then
				local armor = tonumber(bodyValue(character, "Armor")) or 0
				-- Three gates: must be missing armor, must be below the user's
				-- rebuy threshold, must have waited the cooldown. The cooldown
				-- is what stops spam when a buy silently fails (stand cooldown,
				-- out-of-range click dropped, etc).
				if
					armor < MAX_ARMOR
					and armor <= Config.ArmorThreshold
					and os.clock() - lastArmorAttemptAt > 0.35
				then
					lastArmorAttemptAt = os.clock()
					buyArmor()
				end
			end
		end
		task.wait(0.03)
	end
end)
local function firstSelectedRig(): (Humanoid?, BasePart?)
	for name in Selected do
		local player = Players:FindFirstChild(name)
		if player and player:IsA("Player") then
			local _, humanoid, root = getRig(player)
			if humanoid and root then
				return humanoid, root
			end
		end
	end
	return nil, nil
end
local resetting = false
-- Weak keys so dead characters are GC'd. One reset per character ever. The
-- Heartbeat trigger fires every frame while K.O. is true, so without this a
-- reset on respawn-in-progress would double-send ResetNew, briefly re-killing
-- the newly alive character.
local alreadyReset: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local lastResetAt = 0
local function forceReset()
	if resetting then
		return
	end
	if os.clock() - lastResetAt < 1.5 then
		return
	end
	local character, humanoid = getRig(LocalPlayer)
	if not character or not humanoid then
		return
	end
	-- Already dead or already handled this character.
	if humanoid.Health <= 0 or bodyValue(character, "Dead") == true then
		return
	end
	if alreadyReset[character] then
		return
	end
	resetting = true
	lastResetAt = os.clock()
	alreadyReset[character] = true

	local function stillHere(): boolean
		return running
			and LocalPlayer.Character == character
			and character.Parent ~= nil
			and bodyValue(character, "Dead") ~= true
	end

	MainRemote:FireServer("ResetNew")
	task.wait(0.15)
	if stillHere() then
		local ok, err = pcall(function()
			replicatesignal((LocalPlayer :: any).Kill)
		end)
		if not ok then
			warn("[dat_hub] replicated kill: " .. tostring(err))
		end
		task.wait(0.15)
	end
	if stillHere() then
		pcall(function()
			humanoid:ChangeState(Enum.HumanoidStateType.Dead)
			humanoid.Health = 0
			character:BreakJoints()
		end)
	end
	task.wait(0.7)
	resetting = false
end
local spectating = false
local function stopSpectating()
	if spectating then
		local _, humanoid = getRig(LocalPlayer)
		if humanoid then
			workspace.CurrentCamera.CameraSubject = humanoid
		end
		spectating = false
	end
end
onCleanup(stopSpectating)
---------------------------------------------------------------- menu
if not running then
	Fluent:Destroy()
	return
end
onCleanup(function()
	if not Fluent.Unloaded then
		Fluent:Destroy()
	end
end)
onCleanup(X.cleanup)
---------------------------------------------------------------- mod + chat setup (before UI, so UI callbacks can reference them)
local STAFF_EMOJIS: { [string]: string } = {
	Overseer = "Overseer (Owner)",
	["Senior Moderator"] = "Senior Moderator",
	Moderator = "Moderator",
	Staff = "Staff",
	["Content Creator"] = "Content Creator",
	Developer = "Developer",
	Owner = "Owner",
	Admin = "Admin",
}
-- DAT's groups. 1200769 is the MAIN (public) group members get beta
-- cosmetics but aren't necessarily staff. 176899208 is DAT's INTERNAL
-- moderator group ("DAT | Test") confirmed via web API: mako67 is in it
-- with role "Moderator" rank 249. Mods live here, so this is the real check.
-- The game's own ALLOWED_USERS list doesn't reference 176899208 which is
-- why script-grep didn't surface it.
local DAT_GROUP_ID = 1200769
local DAT_MOD_GROUP_ID = 176899208
-- Hardcoded owner / dev UserIds we know for sure.
local KNOWN_STAFF_USERIDS: { [number]: string } = {
	[22507135] = "DAT Developer",
}
-- Keywords that mark a name as likely staff when a dev doesn't equip the emoji.
local STAFF_NAME_KEYWORDS = {
	"developer",
	"official",
	"[dev]",
	"[mod]",
	"[admin]",
	"[staff]",
}
local HttpService = game:GetService("HttpService")
local TextChatService = game:GetService("TextChatService")
local notifiedMods: { [Player]: boolean } = {}
local function fluentNotify(title: string, body: string, duration: number?)
	pcall(function()
		Fluent:Notify({ Title = title, Content = body, Duration = duration or 8 })
	end)
end
local function detectMod(player: Player): string?
	if player == LocalPlayer then
		return nil
	end
	-- 1. Hardcoded UserId check (owners we already know)
	if KNOWN_STAFF_USERIDS[player.UserId] then
		return KNOWN_STAFF_USERIDS[player.UserId]
	end
	-- 2. User's custom staff list (added via Remote tab UI)
	if Config.CustomStaff and Config.CustomStaff[player.Name] then
		return "Custom-flagged staff"
	end
	-- 3a. MOD GROUP CHECK "DAT | Test" (176899208) is where actual mods
	-- live. Rank > 0 in this group = confirmed staff. This catches mako67.
	local okModRank, modRank = pcall(function()
		return player:GetRankInGroup(DAT_MOD_GROUP_ID)
	end)
	if okModRank and type(modRank) == "number" and modRank > 0 then
		local okRole, role = pcall(function()
			return player:GetRoleInGroup(DAT_MOD_GROUP_ID)
		end)
		local roleStr = (okRole and type(role) == "string") and role or ("rank " .. modRank)
		return "DAT MOD group: " .. roleStr
	end
	-- 3b. Main DAT group dev/admin ranks are high (255 = Owner, 200+ = devs).
	-- Low ranks here are just beta testers, not staff, so filter to high-rank
	-- roles only. This catches devs with Developer rank.
	local okRank, rank = pcall(function()
		return player:GetRankInGroup(DAT_GROUP_ID)
	end)
	if okRank and type(rank) == "number" and rank >= 100 then
		local okRole, role = pcall(function()
			return player:GetRoleInGroup(DAT_GROUP_ID)
		end)
		local roleStr = (okRole and type(role) == "string") and role or ("rank " .. rank)
		return "DAT group: " .. roleStr
	end
	-- 4. Equipped emoji / tag (original check)
	local df = player:FindFirstChild("DataFolder")
	local info = df and df:FindFirstChild("Information")
	local eq = info and info:FindFirstChild("Equipped")
	if eq and eq:IsA("ValueBase") then
		local ok, data = pcall(HttpService.JSONDecode, HttpService, (eq :: any).Value)
		if ok and type(data) == "table" then
			for _, sec in data do
				if type(sec) == "table" then
					for name in sec do
						if type(name) == "string" and STAFF_EMOJIS[name] then
							return "Staff emoji: " .. STAFF_EMOJIS[name]
						end
					end
				elseif type(sec) == "string" and STAFF_EMOJIS[sec] then
					return "Staff tag: " .. STAFF_EMOJIS[sec]
				end
			end
		end
	end
	-- 5. Attribute flags (various names games use)
	for _, attr in { "IsAdmin", "Staff", "IsStaff", "ModLevel", "AdminLevel", "Role", "Rank" } do
		local val = player:GetAttribute(attr)
		if val and val ~= false and val ~= 0 and val ~= "" then
			return attr .. "=" .. tostring(val)
		end
	end
	-- 6. Name/DisplayName contains staff keyword
	local lowerName = player.Name:lower()
	local lowerDisplay = player.DisplayName:lower()
	for _, kw in STAFF_NAME_KEYWORDS do
		if lowerName:find(kw, 1, true) or lowerDisplay:find(kw, 1, true) then
			return "Name keyword: " .. kw
		end
	end
	-- 7. Crew tag is "Staff" or similar
	local crewInfo = info and info:FindFirstChild("Crew")
	if crewInfo and crewInfo:IsA("ValueBase") then
		local crew = tostring((crewInfo :: any).Value):lower()
		if crew == "staff" or crew == "dev" or crew == "developer" or crew == "mod" or crew == "moderator" then
			return "Crew: " .. crew
		end
	end
	return nil
end
local function scanForMod(player: Player)
	if player == LocalPlayer or notifiedMods[player] then
		return
	end
	task.delay(2, function()
		if not running or notifiedMods[player] or not player.Parent then
			return
		end
		local reason = detectMod(player)
		if reason then
			notifiedMods[player] = true
			if Config.ModDetect then
				fluentNotify("MOD DETECTED", player.DisplayName .. " (@" .. player.Name .. ") " .. reason, 12)
				warn(string.format("[dat_hub] MOD: %s (%d) %s", player.Name, player.UserId, reason))
			end
		end
	end)
end
---------------------------------------------- spectator alert (mod watching you)
-- Heuristic spectator detection. The game has NO built-in spectate-reporting
-- remote (verified via script-grep of all 428 scripts the only matches are
-- BattleRoyale's serverclient notifier that tells the SPECTATING client who
-- they're watching, nothing tells the WATCHED player). So we infer from state:
--
-- Signals (per mod, per 2s poll):
-- 1. HRP stationary for 8+ consecutive seconds real players move constantly
-- 2. Position at origin (<10 studs from 0,0,0) or off-map (|y| > 5000)
-- some games park spectator characters in sentinel coords
-- 3. Character has no HumanoidRootPart (hidden / destroyed on spectate)
-- 4. Humanoid Health <= 0 while mod is still "in-game" (spectating dead)
-- 5. Character transparency ~= 0 across all body parts (invisible bodies)
--
-- 2+ signals flag as likely spectator. One notify per mod per session (so
-- it doesn't spam on every tick while they stay stationary).
local lastModPositions: { [Player]: { pos: Vector3, since: number } } = {}
local notifiedSpectators: { [Player]: boolean } = {}
local function likelySpectator(player: Player): (boolean, string?)
	local char = player.Character
	if not char then
		-- No character AT ALL is a strong signal mods often go to spectator
		-- mode which removes their character from workspace.
		return true, "no character in workspace"
	end
	local hrp = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("LowerTorso")
	local hum = char:FindFirstChildOfClass("Humanoid")
	local signals: { string } = {}
	if not hrp then
		table.insert(signals, "no HRP")
	else
		-- Stationary check compare to last recorded position
		local now = os.clock()
		local prev = lastModPositions[player]
		if prev then
			if (hrp.Position - prev.pos).Magnitude < 2 then
				local heldFor = now - prev.since
				if heldFor >= 8 then
					table.insert(signals, string.format("stationary %.0fs", heldFor))
				end
			else
				lastModPositions[player] = { pos = hrp.Position, since = now }
			end
		else
			lastModPositions[player] = { pos = hrp.Position, since = now }
		end
		-- Sentinel position
		if hrp.Position.Magnitude < 10 then
			table.insert(signals, "origin pos")
		elseif math.abs(hrp.Position.Y) > 5000 then
			table.insert(signals, "off-map Y")
		end
	end
	-- Invisibility check walk body parts, see if they're all transparent
	local visibleParts = 0
	local hiddenParts = 0
	for _, part in char:GetDescendants() do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			if part.Transparency >= 0.95 then
				hiddenParts = hiddenParts + 1
			else
				visibleParts = visibleParts + 1
			end
		end
	end
	if visibleParts == 0 and hiddenParts > 0 then
		table.insert(signals, "invisible body")
	end
	-- Humanoid state
	if hum and hum.Health <= 0 then
		table.insert(signals, "humanoid dead")
	end
	if #signals >= 2 then
		return true, table.concat(signals, " ")
	end
	return false, nil
end
task.spawn(function()
	while running do
		task.wait(2)
		if not Config.SpectatorAlert then
			continue
		end
		for player in pairs(notifiedMods) do
			if notifiedSpectators[player] or not player.Parent then
				continue
			end
			local likely, reason = likelySpectator(player)
			if likely then
				notifiedSpectators[player] = true
				fluentNotify(
					" MOD SPECTATING",
					player.DisplayName .. " (@" .. player.Name .. ") " .. (reason or "?"),
					15
				)
				warn(string.format(
					"[dat_hub] SPECTATE: %s (%d) %s",
					player.Name, player.UserId, reason or "?"
				))
			end
		end
	end
end)
connect(Players.PlayerRemoving, function(player)
	lastModPositions[player] = nil
	notifiedSpectators[player] = nil
end)
local chatSpyWindowOriginal: boolean? = nil
local chatSpyTabsOriginal: boolean? = nil
local function setChatSpyWindow(on: boolean)
	pcall(function()
		local window = TextChatService:FindFirstChild("ChatWindowConfiguration")
		local tabs = TextChatService:FindFirstChild("ChannelTabsConfiguration")
		if window then
			if chatSpyWindowOriginal == nil then
				chatSpyWindowOriginal = (window :: any).Enabled
			end
			if on then
				(window :: any).Enabled = true
			else
				(window :: any).Enabled = chatSpyWindowOriginal or false
			end
		end
		if tabs then
			if chatSpyTabsOriginal == nil then
				chatSpyTabsOriginal = (tabs :: any).Enabled
			end
			if on then
				(tabs :: any).Enabled = true
			else
				(tabs :: any).Enabled = chatSpyTabsOriginal or false
			end
		end
	end)
end
onCleanup(function()
	setChatSpyWindow(false)
end)
local chatLog: { string } = {}
local CHAT_LOG_MAX = 12
local chatDraw = newDrawing("Text", {
	Size = 13,
	Outline = true,
	Position = Vector2.new(10, 500),
	Color = Color3.fromRGB(255, 255, 160),
})
onCleanup(function()
	chatDraw:Remove()
end)
local function logChat(speaker: string, text: string, channel: string?)
	local prefix = channel and ("[" .. channel .. "] ") or ""
	table.insert(chatLog, 1, prefix .. speaker .. ": " .. text)
	while #chatLog > CHAT_LOG_MAX do
		table.remove(chatLog)
	end
end
local Window = Fluent:CreateWindow({
	Title = "Nosr Script",
	SubTitle = X.name .. "  v" .. game.PlaceVersion,
	Mobile = IS_MOBILE,
	OnClose = unload,
	MinimizeKey = Enum.KeyCode.RightControl,
})
local Tabs = {
	Combat = Window:AddTab({ Title = "Combat", Icon = "crosshair" }),
	Targets = Window:AddTab({ Title = "Targets", Icon = "users" }),
	Esp = Window:AddTab({ Title = "ESP", Icon = "eye" }),
	Movement = Window:AddTab({ Title = "Movement", Icon = "move" }),
	Misc = Window:AddTab({ Title = "Misc", Icon = "settings" }),
	Remote = Window:AddTab({ Title = "Remote", Icon = "radio" }),
	Config = Window:AddTab({ Title = "Config", Icon = "save" }),
}
local function trim(s: string): string
	s = s:gsub("^\xEF\xBB\xBF", "")
	return s:gsub("^%s+", ""):gsub("%s+$", "")
end
local toggles: { [string]: any } = {}
local function addToggle(tab: any, field: string, title: string, onChange: ((boolean) -> ())?)
	local toggle = tab:AddToggle(field, { Title = title, Default = Config[field] })
	toggle:OnChanged(function()
		Config[field] = toggle.Value
		if onChange then
			onChange(toggle.Value)
		end
	end)
	toggles[field] = toggle
end
local function addSlider(tab: any, field: string, title: string, min: number, max: number, onChange: ((number) -> ())?)
	tab:AddSlider(field, {
		Title = title,
		Default = Config[field],
		Min = min,
		Max = max,
		Rounding = 0,
		Callback = function(value)
			Config[field] = value
			if onChange then
				onChange(value)
			end
		end,
	})
end
local function addChoice(tab: any, field: string, title: string, values: { string })
	local dropdown = tab:AddDropdown(field, {
		Title = title,
		Values = values,
		Multi = false,
		Default = Config[field],
	})
	dropdown:OnChanged(function(value)
		Config[field] = value
	end)
	return dropdown
end
local function addColor(tab: any, field: string, title: string)
	local picker = tab:AddColorpicker(field, { Title = title, Default = Config[field] })
	picker:OnChanged(function()
		Config[field] = picker.Value
	end)
end
local function section(tab: any, title: string, note: string?)
	-- Descriptions removed by request: feature names are self-explanatory.
	tab:AddParagraph({ Title = title, Content = "" })
end
-- COMBAT --------------------------------------------------------------------
Tabs.Combat:AddButton({
	Title = "PANIC - turn everything off",
	Callback = function()
		if _G.__DatHubHooks and _G.__DatHubHooks.panicOff then
			_G.__DatHubHooks.panicOff()
		end
	end,
})

section(Tabs.Combat, "Godmode", "queues hook + rejoins so server keeps spawn shield active immune to damage, BUT guns stop working (stomps still fire)")
addToggle(Tabs.Combat, "Godmode", "Godmode (block CompleteLoading + rejoin)", function(v)
	-- HARD GATE: block ALL teleport actions until the hub is fully
	-- loaded. SaveManager's autoload, Fluent's internal value setters,
	-- our own force-set-to-true, and other startup events all fire the
	-- callback during init. The `hubReady` flag goes true only after the
	-- entire hub finishes loading (set at the very end of the script).
	-- Until then, the callback only syncs internal state no teleports.
	if not hubReady then
		if _G.__NosrGodmodePersistent then
			-- We're godmoded. Internal flag stays on regardless of what
			-- SaveManager tries to restore.
			godmodeCfg.enabled = true
		else
			godmodeCfg.enabled = v
		end
		return
	end
	godmodeCfg.enabled = v
	-- If we're already in a godmoded session, a v=true callback is a UI
	-- reaffirmation no new rejoin.
	if v and _G.__NosrGodmodePersistent then
		fluentNotify("Godmode", "already active no re-teleport needed", 3)
		return
	end
	if v then
		-- Queue hook install BEFORE any game script runs on next join.
		if not X.api.queue then
			fluentNotify("Godmode", "executor doesn't support queue_on_teleport can't persist hook across rejoin", 8)
			return
		end
		local okQ, errQ = pcall(function()
			X.api.queue(GODMODE_QUEUE_PAYLOAD)
		end)
		if not okQ then
			fluentNotify("Godmode", "queue_on_teleport failed: " .. tostring(errQ), 8)
			return
		end
		-- Breadcrumb: drop a disk file so the hub's next-load detection
		-- can distinguish between "fresh join" (no file) and "intended
		-- godmode but queue_on_teleport didn't actually run the payload".
		-- The queued payload deletes this file as its first action; if the
		-- payload never ran the file survives and the hub knows the
		-- executor silently dropped queue_on_teleport.
		if typeof(writefile) == "function" then
			pcall(function()
				if typeof(makefolder) == "function" and typeof(isfolder) == "function"
					and not isfolder("DatHub") then
					makefolder("DatHub")
				end
				writefile("DatHub/godmode_pending.txt", tostring(os.time()))
			end)
		end
		fluentNotify("GODMODE ON", "rejoining same server spawn shield will persist. Re-execute hub after load. Guns won't hit, stomps still work.", 10)
		-- Teleport to the SAME server instance using current JobId.
		-- Falls back to generic place teleport (random server) if same-
		-- server teleport is refused (full server, instance closing, etc.)
		task.wait(1)
		local TeleportService = game:GetService("TeleportService")
		local currentJobId = game.JobId
		local okSame, errSame = pcall(function()
			TeleportService:TeleportToPlaceInstance(game.PlaceId, currentJobId, LocalPlayer)
		end)
		if not okSame then
			fluentNotify("Godmode", "same-server teleport refused, falling back to random server: " .. tostring(errSame), 6)
			pcall(function()
				TeleportService:Teleport(game.PlaceId, LocalPlayer)
			end)
		end
	else
		-- Toggle off: if we're currently godmoded (hook queued + rejoined),
		-- the server has us shield-locked and we need to rejoin to clear.
		-- Otherwise it's just a flag flip.
		if _G.__NosrGodmodePersistent then
			_G.__NosrGodmodePersistent = nil
			fluentNotify("GODMODE OFF", "rejoining same server CompleteLoading will fire, guns return online", 8)
			task.wait(0.5)
			local TeleportService = game:GetService("TeleportService")
			local currentJobId = game.JobId
			local okSame = pcall(function()
				TeleportService:TeleportToPlaceInstance(game.PlaceId, currentJobId, LocalPlayer)
			end)
			if not okSame then
				pcall(function()
					TeleportService:Teleport(game.PlaceId, LocalPlayer)
				end)
			end
		else
			fluentNotify("GODMODE OFF", "hook disabled for next CompleteLoading fire", 4)
		end
	end
end)

section(Tabs.Combat, "Silent Aim", "server-accepted hits redirected through the Raycast hook")
addToggle(Tabs.Combat, "SilentAim", "Silent aim (F2)")
addToggle(Tabs.Combat, "SilentAimWallbang", "Silent aim through walls (skip LoS check)")
addSlider(Tabs.Combat, "HitChance", "Hit chance %", 0, 100)
addChoice(Tabs.Combat, "AimPart", "Aim part", { "Head", "UpperTorso", "LowerTorso", "HumanoidRootPart", "Closest" })
addSlider(Tabs.Combat, "AimFovPixels", "FOV radius (px)", 20, 800)
addToggle(Tabs.Combat, "ShowFov", "Show FOV circle")

section(Tabs.Combat, "Aim Assist", "soft lock while RMB is held")
addToggle(Tabs.Combat, "AimAssist", IS_MOBILE and "Aim assist (always on while enabled)" or "Aim assist, hold RMB (F3)")
addSlider(Tabs.Combat, "AimRate", "Aim assist speed", 2, 40)

section(Tabs.Combat, "Triggerbot", "auto-fires when hovering a valid target")
addToggle(Tabs.Combat, "TriggerBot", "Triggerbot (F4)")
addSlider(Tabs.Combat, "TriggerDelayMs", "Trigger delay (ms)", 0, 300)

section(Tabs.Combat, "Kill Aura", "auto-fire, no range cap, synthetic hit")
addToggle(Tabs.Combat, "KillAura", "Kill aura (F9) any enemy")
addToggle(Tabs.Combat, "AutoKillSelected", "Auto-kill selected only (F10)")
addSlider(Tabs.Combat, "KillAuraRate", "Rate (rps)", 10, 300)
addToggle(Tabs.Combat, "KillAuraWallbang", "Wallbang (fake hit, ignore walls)")
_G.__DatHubHooks = _G.__DatHubHooks or {}
section(Tabs.Combat, "Kill Styles",
	"how the INSTANT KILL button executes. Each mode looks totally different from the victim's POV "
	.. "default is the DB-burst-then-stomp you already know, the rest are new flavors.")
addChoice(Tabs.Combat, "KillMode", "Kill Mode", {
	"Default", "Executioner", "Combo", "Sniper", "Launch", "Teleport-Stomp"
})
Tabs.Combat:AddButton({
	Title = "INSTANT KILL selected (uses chosen Kill Mode)",
	Callback = function()
		local mode = Config.KillMode or "Default"
		local modes = _G.__DatHubKillModes
		if modes and modes[mode] then
			modes[mode]()
		elseif _G.__DatHubHooks.instantKill then
			_G.__DatHubHooks.instantKill()
		end
	end,
})
Tabs.Combat:AddButton({
	Title = "MELEE SNIPE selected",
	Callback = function()
		if _G.__DatHubHooks.meleeSnipe then
			_G.__DatHubHooks.meleeSnipe()
		end
	end,
})
Tabs.Combat:AddButton({
	Title = "SHOOT YOURSELF",
	Callback = function()
		if _G.__DatHubHooks.shootYourself then
			_G.__DatHubHooks.shootYourself()
		end
	end,
})

section(Tabs.Combat, "Force Hit", "server-trusted shot shaping")
addToggle(Tabs.Combat, "RangeInfinity", "Range Infinity (fake Distance=1 on every shot)")
addToggle(Tabs.Combat, "MultiHit", "Pierce / Ricochet (hits N nearest around target)")
addSlider(Tabs.Combat, "MultiHitCount", "Multi-hit count", 1, 12)
addSlider(Tabs.Combat, "MultiHitRadius", "Multi-hit radius (studs)", 5, 100)
addToggle(Tabs.Combat, "MultiHitDebug", "Multi-hit debug (notify on fire)")
addToggle(Tabs.Combat, "AutoEquipDB", "Auto-equip DB while AutoKill is on")

section(Tabs.Combat, "Rapid Fire", "hold LMB, no reload, infinite ammo")
addToggle(Tabs.Combat, "HoldFire", "Hold-fire")
addSlider(Tabs.Combat, "HoldFireRate", "Rate (rps)", 20, 1000)

section(Tabs.Combat, "Weapon", "kick and spread removal")
addToggle(Tabs.Combat, "NoSpread", "No shotgun spread", setNoSpread)
addToggle(Tabs.Combat, "NoRecoil", "No camera recoil", setNoRecoil)
local function rebuildRows(dropdown: any)
	dropdown.Stale = false
	dropdown:BuildDropdownList()
end
local function rebuildOnOpen(dropdown: any)
	local open = dropdown.Open
	dropdown.Open = function(self)
		if self.Stale then
			rebuildRows(self)
		end
		open(self)
	end
end
local function showValue(dropdown: any, value: any)
	dropdown.Value = value
	dropdown.Stale = true
	dropdown:Display()
end
local selectionList: any = nil
local function syncSelection()
	if selectionList then
		showValue(selectionList, table.clone(Selected))
	end
end
local function selectOnly(name: string?)
	table.clear(Selected)
	if name then
		Selected[name] = true
	end
	syncSelection()
end
local function firstSelectedName(): string?
	local names = {}
	for name in Selected do
		table.insert(names, name)
	end
	table.sort(names)
	return names[1]
end
-- TARGETS -------------------------------------------------------------------
section(Tabs.Targets, "Target Mode", "who silent-aim and aim-assist consider")
local modeList = Tabs.Targets:AddDropdown("TargetMode", {
	Title = "Target mode (B)",
	Values = TARGET_MODES,
	Multi = false,
	Default = Config.TargetMode,
})
local function applyMode(mode: string)
	Config.TargetMode = mode
	if mode == "Single" then
		selectOnly(firstSelectedName())
	end
end
local function setMode(mode: string)
	showValue(modeList, mode)
	applyMode(mode)
end
rebuildOnOpen(modeList)
modeList:OnChanged(applyMode)
addToggle(Tabs.Targets, "LockSelected", "Selected ignore FOV")
local function playerNames(): { string }
	local names = {}
	for _, player in Players:GetPlayers() do
		if player ~= LocalPlayer then
			table.insert(names, player.Name)
		end
	end
	table.sort(names)
	return names
end
section(Tabs.Targets, "Selection", "Q on a player while aiming used by auto-kill and auto-stomp selected")
selectionList = Tabs.Targets:AddDropdown("Selection", {
	Title = "Selected players",
	Values = playerNames(),
	Multi = true,
	AllowNull = true,
	Default = {},
})
rebuildOnOpen(selectionList)
selectionList:OnChanged(function(value)
	local previous = table.clone(Selected)
	local newest: string? = nil
	local count = 0
	table.clear(Selected)
	for name, state in value do
		if state then
			Selected[name] = true
			count += 1
			if not previous[name] then
				newest = name
			end
		end
	end
	if Config.TargetMode == "Single" and count > 1 then
		selectOnly(newest or firstSelectedName())
		rebuildRows(selectionList)
	end
end)
local function selectAllEnemies()
	setMode("Multi")
	table.clear(Selected)
	for _, player in Players:GetPlayers() do
		if player ~= LocalPlayer and not isTeammate(player) then
			Selected[player.Name] = true
		end
	end
	syncSelection()
end
local function selectInCircle()
	setMode("Multi")
	for _, player in Players:GetPlayers() do
		local _, _, root = getRig(player)
		if player ~= LocalPlayer and root and not isTeammate(player) then
			local distance, onScreen = screenDistance(root)
			if onScreen and distance <= Config.AimFovPixels then
				Selected[player.Name] = true
			end
		end
	end
	syncSelection()
end
local function refreshPlayerList(leaving: Player?)
	local names = playerNames()
	if leaving then
		Selected[leaving.Name] = nil
		local index = table.find(names, leaving.Name)
		if index then
			table.remove(names, index)
		end
	end
	selectionList.Values = names
	syncSelection()
end
connect(Players.PlayerAdded, function()
	refreshPlayerList(nil)
end)
connect(Players.PlayerRemoving, refreshPlayerList)
section(Tabs.Targets, "Quick Selection")
Tabs.Targets:AddButton({ Title = "Select all enemies", Callback = selectAllEnemies })
Tabs.Targets:AddButton({ Title = "Add everyone in FOV circle (V)", Callback = selectInCircle })
Tabs.Targets:AddButton({
	Title = "Pick centered target (mobile / no keybind)",
	Callback = function()
		if pickCenter then pickCenter() end
	end,
})
Tabs.Targets:AddButton({
	Title = "Cycle target mode (B)",
	Callback = function() (env.DatHub :: any).CycleMode() end,
})
Tabs.Targets:AddButton({
	Title = "Clear selection",
	Callback = function()
		table.clear(Selected)
		syncSelection()
	end,
})

section(Tabs.Targets, "Actions")
Tabs.Targets:AddButton({
	Title = "Teleport to selected",
	Callback = function()
		local _, targetRoot = firstSelectedRig()
		local _, _, root = getRig(LocalPlayer)
		if targetRoot and root then
			-- Kill velocity first so a fling / knockback / parachute dive
			-- doesn't carry you straight back out of the destination. Clear
			-- AssemblyLinearVelocity and AssemblyAngularVelocity on the
			-- HumanoidRootPart AND on every BasePart of the character
			-- (fling exploits drive velocity on arbitrary limbs, not just
			-- the root). Humanoid.Sit=false resets any seat-based yank;
			-- ChangeState(Running) cancels FallingDown/Ragdoll states that
			-- leave velocity hot after landing.
			local char = root.Parent
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local function zero()
				for _, p in char:GetDescendants() do
					if p:IsA("BasePart") then
						pcall(function()
							p.AssemblyLinearVelocity = Vector3.zero
							p.AssemblyAngularVelocity = Vector3.zero
						end)
					end
				end
			end
			zero()
			if hum then
				pcall(function() hum.Sit = false end)
				pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
			end
			root.CFrame = targetRoot.CFrame * CFrame.new(0, 0, 3)
			-- Second pass after CFrame lands  some fling attacks push
			-- velocity on the frame after position changes, so clear
			-- again to keep the landing still.
			task.defer(zero)
		end
	end,
})
Tabs.Targets:AddButton({
	Title = "Spectate selected / stop",
	Callback = function()
		if spectating then
			stopSpectating()
			return
		end
		local humanoid = firstSelectedRig()
		if humanoid then
			workspace.CurrentCamera.CameraSubject = humanoid
			spectating = true
		end
	end,
})
-- ESP -----------------------------------------------------------------------
section(Tabs.Esp, "Master")
addToggle(Tabs.Esp, "Esp", "ESP (F1)")
addChoice(Tabs.Esp, "EspBoxStyle", "Box style", { "Corner", "Full", "Off" })

section(Tabs.Esp, "Text")
addToggle(Tabs.Esp, "EspNames", "Names")
addToggle(Tabs.Esp, "EspInfo", "Health, armor, distance, tool, streak")
addToggle(Tabs.Esp, "EspStatus", "DOWNED / DEAD tags")

section(Tabs.Esp, "Body")
addToggle(Tabs.Esp, "EspHealth", "Health bar")
addToggle(Tabs.Esp, "EspArmor", "Armor bar")
addToggle(Tabs.Esp, "EspSkeleton", "Skeleton")
addToggle(Tabs.Esp, "EspHeadDot", "Head dot")
addToggle(Tabs.Esp, "EspFacing", "Facing direction line")
addToggle(Tabs.Esp, "EspChams", "Chams (wall-visible)")

section(Tabs.Esp, "Lines")
addToggle(Tabs.Esp, "EspTracers", "Tracers")
addToggle(Tabs.Esp, "EspArrows", "Off-screen arrows")

section(Tabs.Esp, "Filters")
addToggle(Tabs.Esp, "EspTeammates", "Show teammates")
addToggle(Tabs.Esp, "EspDead", "Show dead players")
addSlider(Tabs.Esp, "EspMaxDistance", "Max distance (studs)", 100, 5000)

section(Tabs.Esp, "Colors")
addColor(Tabs.Esp, "EnemyColor", "Enemy behind cover")
addColor(Tabs.Esp, "VisibleColor", "Enemy visible")
addColor(Tabs.Esp, "SelectedColor", "Selected")
addColor(Tabs.Esp, "DownedColor", "Downed")
addColor(Tabs.Esp, "DeadColor", "Dead")

-- MOVEMENT ------------------------------------------------------------------
section(Tabs.Movement, "Ground")
addToggle(Tabs.Movement, "Speed", "Speed boost (F5)")
addSlider(Tabs.Movement, "ExtraSpeed", "Extra speed (studs/s)", 5, 200)
addToggle(Tabs.Movement, "InfiniteJump", "Infinite jump")

section(Tabs.Movement, "Fly")
addToggle(Tabs.Movement, "Fly", "Fly (F7)")
addSlider(Tabs.Movement, "FlySpeed", "Fly speed", 10, 300)

section(Tabs.Movement, "Noclip")
addToggle(Tabs.Movement, "Noclip", "Noclip (F6)")

-- MISC ----------------------------------------------------------------------
section(Tabs.Misc, "Anti-Stomp", "resets before the stomp can land")
addToggle(Tabs.Misc, "AntiStomp", "Anti-stomp, 3-stage reset (F8)")
addSlider(Tabs.Misc, "AntiStompHealth", "Reset at health", 1, 90)
addToggle(Tabs.Misc, "TpToDeath", "TP back to where you died on respawn")
Tabs.Misc:AddButton({
	Title = "Force reset now",
	Callback = function()
		task.spawn(forceReset)
	end,
})

section(Tabs.Misc, "Armor", "re-buys when below the threshold")
addToggle(Tabs.Misc, "AutoArmor", "Auto armor (teleports to stand)")
addSlider(Tabs.Misc, "ArmorThreshold", "Rebuy at armor", 0, 190)
Tabs.Misc:AddButton({
	Title = "Get armor now (Home)",
	Callback = function()
		task.spawn(buyArmor)
	end,
})

section(Tabs.Misc, "Auto-Stomp", "fires StompRemote directly, any range")
addToggle(Tabs.Misc, "AutoStomp", "Auto-stomp (any downed enemy)")
addToggle(Tabs.Misc, "AutoStompSelected", "Auto-stomp selected only")
addSlider(Tabs.Misc, "AutoStompDelayMs", "Per-target stomp delay (ms)", 50, 1000)
addToggle(Tabs.Misc, "StompSpam", "Stomp spam (fire StompRemote at max rate)")
addSlider(Tabs.Misc, "StompSpamRate", "Spam rate (stomps per sec per target)", 10, 5000)
addSlider(Tabs.Misc, "StompSpamMultiplier", "Stomp multiplier (fires per owed-tick)", 1, 6)
addToggle(Tabs.Misc, "StompSpamHideLocalFX", "Hide stomp FX on YOUR screen while spamming (saves FPS)")
section(Tabs.Misc, "Stomp Mode")
addChoice(Tabs.Misc, "StompMode", "Movement style", {
	"Single", "Circle", "Drag", "Launch"
})
addSlider(Tabs.Misc, "StompCircleRadius", "Circle: radius around victim (studs)", 2, 20)
addSlider(Tabs.Misc, "StompCircleSpeed", "Circle: orbit speed", 1, 30)
addSlider(Tabs.Misc, "StompDragDistance", "Drag: step per cycle (studs)", 5, 50)
addSlider(Tabs.Misc, "StompLaunchHeight", "Launch: fling height (studs)", 20, 300)
addSlider(Tabs.Misc, "StompDragCycleMs", "Drag/Launch: cycle delay (ms)", 150, 2000)

section(Tabs.Misc, "Auto-Grab", "TPs to a selected target, fires Grabbing, carries them back to your feet, releases stomp or shoot them while they ragdoll next to you")
addToggle(Tabs.Misc, "AutoGrab", "Auto-grab selected")
addToggle(Tabs.Misc, "AutoGrabAlive", "Also grab alive targets (default downed only)")
addSlider(Tabs.Misc, "AutoGrabDelayMs", "Per-target grab cycle delay (ms)", 500, 5000)

section(Tabs.Misc, "Snowflake Farm",
	"Server awards +25 Snowflakes for stomping yourself. Only 1 stomp per character the flag resets on respawn, "
	.. "so each cycle must die and come back. ~3s/cycle with InstantRespawn on, ~6s without. "
	.. "~500/min ~30k/hour AFK. Looks very obviously botted, use at your own risk.")
Tabs.Misc:AddButton({
	Title = "Self-stomp once (+25 snowflakes)",
	Callback = function()
		if _G.__DatHubSelfStompOnce then _G.__DatHubSelfStompOnce() end
	end,
})
addToggle(Tabs.Misc, "SelfStompLoop", "ULTRA-FAST auto self-stomp loop (fires + kills + respawns)")
addSlider(Tabs.Misc, "SelfStompDelayMs", "Per-cycle delay (ms) 0 = max speed", 0, 2000)
Tabs.Misc:AddButton({
	Title = "Self-shoot (DB spam) auto-equips Double-Barrel and unloads it at yourself",
	Callback = function()
		if _G.__DatHubSelfShootBurst then _G.__DatHubSelfShootBurst() end
	end,
})
addSlider(Tabs.Misc, "SelfShootBurst", "Self-shoot burst count (shots per click)", 1, 50)
local snowflakeStatusParagraph = Tabs.Misc:AddParagraph({
	Title = "Snowflake Farm stats",
	Content = "Current: ? | Session gained: 0 | Cycles: 0",
})

section(Tabs.Misc, "Hide / Desync", "warps you out of range so others can't render you; kill aura still lands")
addToggle(Tabs.Misc, "HideDesync", "Hide at Y=1e9 (F11) basic stream-out")
addToggle(Tabs.Misc, "HideDesyncExtreme", "EXTREME: Y=1e13 (anti-forcehit, standalone)")
addToggle(Tabs.Misc, "HideDesyncJitter", "Jitter X/Z 1e5 (extreme only)")

-- Forward-declared hooks; the spectate block (defined after the UI) assigns
-- these so the UI callback routes through them without capturing nil.
local spectateStart: (() -> ())? = nil
local spectateStop: (() -> ())? = nil
_G.__DatHubGodHooks = {
	setSpecStart = function(f)
		spectateStart = f
	end,
	setSpecStop = function(f)
		spectateStop = f
	end,
}

section(Tabs.Misc, "Survivability", "")
addToggle(Tabs.Misc, "InstantRespawn", "Instant respawn on death (<500ms)")

section(Tabs.Targets, "Spectate", "camera follows selected target; auto-hops if they die or leave")
addToggle(Tabs.Targets, "SpectateTarget", "Spectate selected target", function(on: boolean)
	if on and spectateStart then
		spectateStart()
	elseif not on and spectateStop then
		spectateStop()
	end
end)

section(Tabs.Misc, "Mod / Staff Detection", "notifies when a player wearing a staff emoji joins")
addToggle(Tabs.Misc, "ModDetect", "Detect mods on join")
addToggle(Tabs.Misc, "SpectatorAlert", "Alert if a detected mod is likely spectating (heuristic)")
Tabs.Misc:AddButton({
	Title = "Rescan server for mods",
	Callback = function()
		table.clear(notifiedMods)
		table.clear(notifiedSpectators)
		-- Run the scan INLINE here (no 2s delay) so we can report the result
		-- back to the user. Otherwise a mod-free server looks silent and reads
		-- like a broken button.
		local hits: { string } = {}
		local checked = 0
		for _, p in Players:GetPlayers() do
			if p ~= LocalPlayer then
				checked = checked + 1
				local reason = detectMod(p)
				if reason then
					notifiedMods[p] = true
					table.insert(hits, p.DisplayName .. " (" .. reason .. ")")
				end
			end
		end
		if #hits > 0 then
			fluentNotify(
				"RESCAN: " .. #hits .. " MOD(S)",
				table.concat(hits, " "),
				12
			)
		else
			fluentNotify(
				"Rescan complete",
				"checked " .. checked .. " players no mods detected in this server",
				5
			)
		end
	end,
})
Tabs.Misc:AddButton({
	Title = "Reset spectator alerts (re-fire if they move + re-stop)",
	Callback = function()
		table.clear(notifiedSpectators)
		fluentNotify("Spectator", "cleared alert memory will re-fire on next detection", 3)
	end,
})

section(Tabs.Misc, "Chat Spy", "re-enables Roblox chat window + logs every message received")
addToggle(Tabs.Misc, "ChatSpy", "Chat spy", setChatSpyWindow)

section(Tabs.Misc, "FPS Spoof",
	"intercepts FPSShare:FireServer(measuredFPS) before it hits the server and replaces the value. "
	.. "Shows up on the player list and ESP as whatever you set. "
	.. "Hook runs at __namecall level zero cost when off.")
addToggle(Tabs.Misc, "FpsSpoof", "FPS spoof enabled", function(v)
	_G.__NosrFpsSpoof = _G.__NosrFpsSpoof or {}
	_G.__NosrFpsSpoof.enabled = v
end)
addSlider(Tabs.Misc, "FpsSpoofValue", "Reported FPS", 1, 999, function(v)
	_G.__NosrFpsSpoof = _G.__NosrFpsSpoof or {}
	_G.__NosrFpsSpoof.value = v
end)

section(Tabs.Misc, "Visuals")
addToggle(Tabs.Misc, "Fullbright", "Fullbright")
addToggle(Tabs.Misc, "CameraFov", "Camera FOV override")
addSlider(Tabs.Misc, "FieldOfView", "Camera FOV", 60, 120)

section(Tabs.Misc, "Session")
Tabs.Misc:AddButton({ Title = "Unload (End)", Callback = unload })

---------------------------------------------------------------- config save/load
-- Saved configs live in workspace/DatHub/settings as JSON.
local SaveManager = Fluent.SaveManager
Window:BuildInterface(Tabs.Config)
-- Panic button turns off every toggle in the hub at once. Pre-saves the
-- current state to a "pre_panic" config so the user can "Load pre_panic"
-- after the dust settles to restore their exact previous setup.
local function panicOff()
	-- Save current state first
	if SaveManager and (SaveManager :: any).Save then
		pcall(function()
			(SaveManager :: any):Save("pre_panic")
		end)
	end
	-- Flip every registered toggle off
	local count = 0
	for _, toggle in toggles do
		if toggle and toggle.Value == true then
			pcall(function()
				toggle:SetValue(false)
			end)
			count += 1
		end
	end
	fluentNotify("PANIC", string.format("%d toggles off, state saved as 'pre_panic'", count), 4)
end
_G.__DatHubHooks = _G.__DatHubHooks or {}
_G.__DatHubHooks.panicOff = panicOff
Window:SetPanic(panicOff)
if SaveManager then
	pcall(function()
		SaveManager:SetLibrary(Fluent)
		SaveManager:SetFolder("DatHub")
		-- Don't restore hotkey-only options (they'd re-fire on load)
		SaveManager:IgnoreThemeSettings()
		SaveManager:SetIgnoreIndexes({})
		SaveManager:BuildConfigSection(Tabs.Config)
		-- Flag the whole autoload window so any toggle callback fired
		-- during restore can tell it's SaveManager restoring state, not
		-- a user click.
		_G.__NosrConfigLoading = true
		SaveManager:LoadAutoloadConfig()
		_G.__NosrConfigLoading = false
	end)
	-- If we rejoined via the godmode toggle, force the Godmode UI toggle
	-- ON so it reflects the actual shield state (otherwise the autoload
	-- just restored whatever the saved config had, usually off). The
	-- callback short-circuits on the persistent flag so no second rejoin.
	if _G.__NosrGodmodePersistent and toggles.Godmode then
		pcall(function()
			if typeof((toggles.Godmode :: any).SetValue) == "function" then
				(toggles.Godmode :: any):SetValue(true)
			else
				(toggles.Godmode :: any).Value = true
			end
		end)
		Config.Godmode = true
		godmodeCfg.enabled = true
	end
	-- PANIC button in Config tab
	Tabs.Config:AddButton({
		Title = "PANIC - turn everything off",
		Callback = panicOff,
	})
	-- Convenience: a single "quick save as 'last'" button that always writes
	-- to a known name, so a fast toggle sweep followed by one click works.
	Tabs.Config:AddButton({
		Title = "Quick save as 'last'",
		Callback = function()
			if (SaveManager :: any).Save then
				pcall(function()
					(SaveManager :: any):Save("last")
				end)
			end
			fluentNotify("Config saved", "Saved as 'last'", 3)
		end,
	})
	Tabs.Config:AddButton({
		Title = "Quick load 'last'",
		Callback = function()
			if (SaveManager :: any).Load then
				local ok = pcall(function()
					(SaveManager :: any):Load("last")
				end)
				if ok then
					fluentNotify("Config loaded", "Loaded 'last'", 3)
				end
			end
		end,
	})
end

------------------------------------------------- in-game loadout (avatar+settings)
-- Snapshot and restore the GAME's state the avatar outfit
-- (DataFolder.Information.Equipped.Value, a JSON map of categoryitem)
-- AND the in-game Settings menu state (DataFolder.Information.
-- SettingsTableNew.Value, a JSON object with every toggle: DisableCameraShake,
-- AutoSprint, AntiFling, DisableHitmarker, LowGFX, DisableAuras, Night,
-- DarkChat, FocusHead, GunSounds slider, Time slider, etc.).
--
-- SettingsTable is server-authoritative. To restore: for each toggle key
-- where saved != current, fire Main:FireServer("UpdateSettings", <key>)
-- which TOGGLES the server-side value (verified: that's the exact same
-- remote the game's own Settings menu uses when you click a toggle).
-- Server writes back, SettingsTableNew.Value replicates, game's own
-- PropertyChangedSignal watcher updates _G.* and re-renders the UI for free.
--
-- For non-boolean settings (slider values like GunSounds volume, Time),
-- the toggle remote doesn't apply. V1 restores booleans only; numeric
-- sliders are captured in the snapshot but not auto-restored.
--
-- Avatar outfit: same flow as before iterate decoded Equipped JSON,
-- fire EquipA / EquipAura per item. Server-authoritative ownership check
-- silently rejects items you no longer own.
--
-- Persistence: single-slot JSON at DatHub/Loadout.json via writefile.
section(Tabs.Config, "Loadout")
Tabs.Config:AddParagraph({
	Title = "In-game loadout",
	Content = "Snapshots your equipped avatar + every in-game Settings menu toggle (Disable Camera Shake, AutoSprint, Hitmarker, LowGFX, etc.). Save to capture, Apply to restore. Items you no longer own are skipped by the server silently.",
})
do
	local LOADOUT_PATH = "DatHub/Loadout.json"
	-- Categories that are stored in Equipped.Value (JSON) and set via EquipA.
	-- Auras are SEPARATE (EquippedAura StringValue + EquipAura remote).
	-- Mask lives in SettingsTableNew.Settings.Mask (boolean) handled by the
	-- settings-restore pass.
	-- Pull raw string from DataFolder.Information.<name>.Value, or nil if
	-- absent. Keeping raw so Apply can restore every category the game
	-- defines, even new ones added after this hub ships.
	local function readInfoJSON(name: string): string?
		local df = LocalPlayer:FindFirstChild("DataFolder")
		if not df then return nil end
		local info = df:FindFirstChild("Information")
		if not info then return nil end
		local v = info:FindFirstChild(name)
		if not v then return nil end
		return (v :: any).Value
	end
	local function decodeOrNil(raw: string?): any?
		if not raw or raw == "" then return nil end
		local ok, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
		if ok then return decoded end
		return nil
	end
	local function readInfoNum(name: string): number?
		local df = LocalPlayer:FindFirstChild("DataFolder")
		if not df then return nil end
		local info = df:FindFirstChild("Information")
		if not info then return nil end
		local v = info:FindFirstChild(name)
		if not v then return nil end
		local raw = (v :: any).Value
		if type(raw) == "number" then return raw end
		return nil
	end
	-- The game spreads equipped state across MANY individual StringValues
	-- under DataFolder.Information, not just one Equipped blob. Capture
	-- each one that actually holds equip state so Apply can restore all.
	-- "Cosmetics" = your Roblox AVATAR (hats, shirt, pants, face, body
	-- parts, scales, skin colors). Captured via HumanoidDescription.
	-- NOTE: Roblox games can't change the server-side avatar  your account
	-- is authoritative. ApplyDescription is a client-side visual override:
	-- YOU see it, other players still see your real Roblox avatar.
	local function captureAvatar(): { [string]: any }?
		local char = LocalPlayer.Character
		if not char then return nil end
		local humanoid = char:FindFirstChildOfClass("Humanoid")
		if not humanoid then return nil end
		local ok, desc = pcall(function()
			return humanoid:GetAppliedDescription()
		end)
		if not ok or not desc then return nil end
		local a: { [string]: any } = {}
		local scalarFields = {
			"Face", "Head", "LeftArm", "LeftLeg", "RightArm", "RightLeg",
			"Torso", "Pants", "Shirt", "GraphicTShirt",
			"ClimbAnimation", "FallAnimation", "IdleAnimation",
			"JumpAnimation", "RunAnimation", "SwimAnimation", "WalkAnimation",
			"BodyTypeScale", "DepthScale", "HeadScale", "HeightScale",
			"ProportionScale", "WidthScale",
			"HatAccessory", "HairAccessory", "FaceAccessory", "NeckAccessory",
			"ShouldersAccessory", "FrontAccessory", "BackAccessory",
			"WaistAccessory",
		}
		for _, f in scalarFields do
			local okF, v = pcall(function() return (desc :: any)[f] end)
			if okF then a[f] = v end
		end
		local colorFields = {
			"HeadColor", "LeftArmColor", "LeftLegColor",
			"RightArmColor", "RightLegColor", "TorsoColor",
		}
		for _, f in colorFields do
			local okC, c = pcall(function() return (desc :: any)[f] end)
			if okC and typeof(c) == "Color3" then
				a[f] = { c.R, c.G, c.B }
			end
		end
		local okAcc, accs = pcall(function()
			return desc:GetAccessories(true)
		end)
		if okAcc and type(accs) == "table" then
			a.Accessories = accs
		end
		return a
	end
	local function snapshot(): { [string]: any }
		return {
			savedAt = os.time(),
			placeVersion = game.PlaceVersion,
			settingsJSON = readInfoJSON("SettingsTableNew"),
			avatar = captureAvatar(),
			equippedJSON = readInfoJSON("Equipped"),
			equippedAura = readInfoJSON("EquippedAura"),
			stompFX = readInfoJSON("StompFX"),
			streakTag = readInfoJSON("StreakTag"),
			equippedEmoji = readInfoJSON("EquippedEmoji"),
			equipSkins = readInfoJSON("EquipSkins"),
			fov = readInfoNum("FOV"),
		}
	end
	local function ensureFolder()
		if typeof(makefolder) == "function"
			and typeof(isfolder) == "function"
			and not isfolder("DatHub") then
			makefolder("DatHub")
		end
	end
	local function save()
		if typeof(writefile) ~= "function" then
			fluentNotify("Loadout", "writefile unavailable in this executor", 3)
			return
		end
		ensureFolder()
		local snap = snapshot()
		local ok, err = pcall(function()
			writefile(LOADOUT_PATH, HttpService:JSONEncode(snap))
		end)
		if not ok then
			fluentNotify("Loadout save failed", tostring(err), 4)
			return
		end
		-- Avatar accessories count
		local avatarCount = 0
		if type(snap.avatar) == "table" then
			if type(snap.avatar.Accessories) == "table" then
				for _ in pairs(snap.avatar.Accessories) do avatarCount = avatarCount + 1 end
			end
			if type(snap.avatar.Shirt) == "number" and snap.avatar.Shirt ~= 0 then avatarCount = avatarCount + 1 end
			if type(snap.avatar.Pants) == "number" and snap.avatar.Pants ~= 0 then avatarCount = avatarCount + 1 end
			if type(snap.avatar.Face) == "number" and snap.avatar.Face ~= 0 then avatarCount = avatarCount + 1 end
		end
		local settingsCount = 0
		local stDecoded = decodeOrNil(snap.settingsJSON)
		if type(stDecoded) == "table" and type(stDecoded.Settings) == "table" then
			for _ in pairs(stDecoded.Settings) do settingsCount = settingsCount + 1 end
		end
		fluentNotify(
			"Loadout SAVED",
			string.format("%d avatar item(s), %d in-game setting(s)", avatarCount, settingsCount),
			4
		)
	end
	local function apply()
		if typeof(readfile) ~= "function" then
			fluentNotify("Loadout", "readfile unavailable in this executor", 3)
			return
		end
		local ok, data = pcall(function()
			return HttpService:JSONDecode(readfile(LOADOUT_PATH))
		end)
		if not ok or type(data) ~= "table" then
			fluentNotify("Loadout", "no saved loadout found press Save first", 4)
			return
		end
		-- Restore in-game Settings: iterate saved.Settings, compare each
		-- boolean key against current state, fire UpdateSettings toggle
		-- when they differ. Server owns the StringValue and will
		-- replicate back game's own PropertyChangedSignal re-syncs _G
		-- and the UI buttons for free.
		local toggledCount = 0
		local skippedCount = 0
		local savedSettings = decodeOrNil(data.settingsJSON)
		local currentSettings = decodeOrNil(readInfoJSON("SettingsTableNew"))
		if type(savedSettings) == "table" and type(savedSettings.Settings) == "table"
			and type(currentSettings) == "table" and type(currentSettings.Settings) == "table"
		then
			for key, savedVal in pairs(savedSettings.Settings) do
				if type(savedVal) == "boolean" then
					local curVal = currentSettings.Settings[key]
					if curVal ~= savedVal then
						pcall(function()
							MainRemote:FireServer("UpdateSettings", key)
						end)
						toggledCount = toggledCount + 1
						task.wait(0.05)
					end
				else
					-- Numeric sliders (GunSounds volume, Time) don't fit
					-- UpdateSettings' toggle semantics skip for V1.
					skippedCount = skippedCount + 1
				end
			end
		end
		-- Restore equipped cosmetics. Equipped.Value supports two shapes
		-- per category: a table of items ({"Jolly" = true, ...}) or a
		-- single string ("Jolly"). Send EquipA for every one we find.
		-- Do NOT whitelist categories: the game adds new ones over time
		-- and a hardcoded list silently skips them. EquipA server-side
		-- rejects unknowns, so a bad category is a no-op, not a crash.
		local sentCount = 0
		local auraCount = 0
		local eqDecoded = decodeOrNil(data.equippedJSON)
		if type(eqDecoded) == "table" then
			for category, items in pairs(eqDecoded) do
				if type(items) == "table" then
					for itemName in pairs(items) do
						pcall(function()
							MainRemote:FireServer("EquipA", category, itemName)
						end)
						sentCount = sentCount + 1
						task.wait(0.05)
					end
				elseif type(items) == "string" and items ~= "" and items ~= "Default" then
					pcall(function()
						MainRemote:FireServer("EquipA", category, items)
					end)
					sentCount = sentCount + 1
					task.wait(0.05)
				end
			end
		end
		-- Aura lives in a separate StringValue (EquippedAura) and uses the
		-- EquipAura remote. Server format: FireServer("EquipAura", name, "Equip").
		if type(data.equippedAura) == "string" and data.equippedAura ~= "" then
			pcall(function()
				MainRemote:FireServer("EquipAura", data.equippedAura, "Equip")
			end)
			auraCount = 1
			task.wait(0.05)
		end
		-- Restore AVATAR via the game's own AvatarEditor system. The game has
		-- an in-game avatar editor (ReplicatedStorage.Storage.Public.AvatarEditor)
		-- with a RemoteEvent that handles "create" (new saved costume from
		-- a HumanoidDescription) and "wear" (equip a saved costume). The
		-- server-authored costume replicates to every other player  real
		-- server-side avatar swap, not a client-side visual.
		--
		-- Flow: build a HumanoidDescription from the saved fields, fire
		-- "create", wait for AE_Costumes ChildAdded, fire "wear" with the
		-- new child. If the player's costume slots are full (MAX_COSTUME),
		-- re-use the most recently created slot by firing "wear" on the
		-- last existing child after a failed create.
		local avatarApplied = 0
		if type(data.avatar) == "table" then
			local okAE, avatarRemote = pcall(function()
				return game:GetService("ReplicatedStorage")
					.Storage.Public.AvatarEditor:WaitForChild("RemoteEvent", 2)
			end)
			local costumeFolder = LocalPlayer:FindFirstChild("AE_Costumes")
			if okAE and avatarRemote and costumeFolder then
				-- Build the HumanoidDescription
				local desc = Instance.new("HumanoidDescription")
				for field, value in pairs(data.avatar) do
					if field == "Accessories" then
						if type(value) == "table" then
							pcall(function() desc:SetAccessories(value, true) end)
						end
					elseif type(value) == "table" and #value == 3 then
						pcall(function()
							(desc :: any)[field] = Color3.new(value[1], value[2], value[3])
						end)
					else
						pcall(function() (desc :: any)[field] = value end)
					end
				end
				-- Snapshot existing children so we can detect the new one
				local existingSet = {}
				for _, c in costumeFolder:GetChildren() do
					existingSet[c] = true
				end
				local newChild: Instance? = nil
				local conn
				conn = costumeFolder.ChildAdded:Connect(function(c)
					if not existingSet[c] then
						newChild = c
					end
				end)
				pcall(function()
					avatarRemote:FireServer("create", desc)
				end)
				-- Wait up to 3s for the new child
				local deadline = os.clock() + 3
				while not newChild and os.clock() < deadline do
					task.wait(0.1)
				end
				if conn then conn:Disconnect() end
				-- Determine which costume to wear
				local target = newChild
				if not target then
					-- Create may have failed (slot limit). Fall back to the
					-- most recent existing costume if any.
					local kids = costumeFolder:GetChildren()
					target = kids[#kids]
				end
				if target then
					pcall(function()
						avatarRemote:FireServer("wear", target)
					end)
					avatarApplied = 1
				end
				desc:Destroy()
			end
		end
		fluentNotify(
			"Loadout APPLIED",
			string.format(
				"%d setting(s), %d shop item(s) + %d aura, %s",
				toggledCount, sentCount, auraCount,
				avatarApplied == 1 and "avatar sent to server" or "no avatar"
			),
			5
		)
	end
	Tabs.Config:AddButton({
		Title = "Save current avatar + settings Loadout",
		Callback = save,
	})
	Tabs.Config:AddButton({
		Title = "Apply saved Loadout",
		Callback = apply,
	})
	Tabs.Config:AddButton({
		Title = "View loadout file path",
		Callback = function()
			fluentNotify("Loadout path", "workspace/" .. LOADOUT_PATH, 6)
		end,
	})
end
X.mark("controls built")
do
	local caps = X.caps
	local locked: { string } = {}
	local function lockAll(needs: { { any } }, ids: { string }, titles: { string }, note: string?)
		local missing = {}
		for _, need in needs do
			if not need[1] then
				table.insert(missing, need[2])
			end
		end
		if #missing == 0 then
			return
		end
		local reason = "Needs " .. table.concat(missing, " and ") .. ", which " .. X.name
			.. " doesn't have. This executor isn't strong enough for it." .. (note and (" " .. note) or "")
		for _, id in ids do
			local option = Window.Options[id]
			if Window:Lock(id, reason) then
				table.insert(locked, option and option.Title or id)
			end
		end
		for _, title in titles do
			if Window:Lock(title, reason) then
				table.insert(locked, title)
			end
		end
	end
	lockAll({ { caps.gun, "getgc or filtergc" } },
		{ "SilentAim", "SilentAimWallbang", "HitChance", "RangeInfinity", "MultiHit", "MultiHitCount", "MultiHitRadius",
			"MultiHitDebug", "KillAura", "AutoKillSelected", "KillAuraRate", "KillAuraWallbang", "AutoEquipDB", "NoSpread", "KillMode" },
		{ "INSTANT KILL selected (uses chosen Kill Mode)", "MELEE SNIPE selected", "SHOOT YOURSELF",
			"Self-shoot (DB spam) auto-equips Double-Barrel and unloads it at yourself" })
	lockAll({ { caps.gc, "getgc or filtergc" } }, { "NoRecoil" }, {})
	lockAll({ { caps.hook, "hookmetamethod" }, { caps.queue, "queue_on_teleport" } }, { "Godmode" }, {})
	lockAll({ { caps.hook, "hookmetamethod" } }, { "FpsSpoof", "FpsSpoofValue" }, {})
	lockAll({ { caps.drawing, "the Drawing library" } },
		{ "EspBoxStyle", "EspNames", "EspInfo", "EspStatus", "EspHealth", "EspArmor", "EspSkeleton", "EspHeadDot",
			"EspFacing", "EspTracers", "EspArrows" }, {}, "Chams still work.")
	lockAll({ { caps.fireclick, "fireclickdetector" } }, { "AutoArmor", "ArmorThreshold" }, { "Get armor now (Home)" })
	lockAll({ { caps.files, "file access (writefile and readfile)" } }, {},
		{ "Save current settings", "Load config", "Load this config on startup", "Quick save as 'last'", "Quick load 'last'",
			"Save current avatar + settings Loadout", "Apply saved Loadout", "View loadout file path" })

	local total = #locked
	local rating = "Full support: everything in this menu can run."
	if total > 12 then
		rating = "Basic: this executor is not strong enough for most combat features."
	elseif total > 4 then
		rating = "Partial: " .. total .. " features are locked."
	elseif total > 0 then
		rating = "Mostly supported: " .. total .. " feature" .. (total == 1 and " is" or "s are") .. " locked."
	end
	local function yn(value: boolean): string
		return value and "yes" or "no"
	end
	Tabs.Config:AddParagraph({ Title = "Executor", Content = "" })
	Tabs.Config:AddParagraph({
		Title = X.name .. (X.version ~= "" and ("  " .. X.version) or ""),
		Content = (IS_MOBILE and "Phone or tablet" or "Computer") .. " (" .. X.platform .. ")\n" .. rating,
	})
	Tabs.Config:AddParagraph({ Title = "Functions", Content = "" })
	Tabs.Config:AddParagraph({
		Title = "What it provides",
		Content = table.concat({
			"Hooking (hookmetamethod): " .. yn(caps.hook),
			"Weapon code access (getgc / filtergc): " .. yn(caps.gc),
			"Drawing overlay: " .. yn(caps.drawing),
			"File access: " .. yn(caps.files),
			"Pictures and GIFs from files: " .. yn(caps.assets),
			"Rejoin scripts (queue_on_teleport): " .. yn(caps.queue),
			"Click detectors: " .. yn(caps.fireclick),
			"Mouse movement: " .. yn(caps.mouse) .. (caps.mouse and "" or " (the camera is turned instead)"),
		}, "\n"),
	})
	Tabs.Config:AddParagraph({ Title = "Unavailable here", Content = "" })
	Tabs.Config:AddParagraph({
		Title = total == 0 and "Nothing is locked" or (total .. " locked"),
		Content = total == 0 and "Every feature in this menu can run on your executor." or table.concat(locked, "\n"),
	})
	fluentNotify("Executor: " .. X.name,
		total == 0 and "Everything in this menu is available." or (total .. " features are unavailable on this executor. See Settings, then Executor."), 9)
end
Window:SelectTab(1)
-- Everything above this line is hub init. Wait briefly to let Fluent flush
-- any pending internal callbacks (SetValue OnChanged runs on next heartbeat),
-- THEN flip hubReady so user clicks on the Godmode toggle actually trigger
-- teleports. Nothing before this line can cause a rejoin even if SaveManager
-- or the force-ON code fires the callback, it bails because hubReady is false.
task.spawn(function()
	task.wait(2)
	hubReady = true
end)
---------------------------------------------------------------- loops
local savedLighting: { [string]: any }? = nil
local savedCollision: { [BasePart]: boolean } = {}
local savedFov: number? = nil
local function restoreLighting()
	if savedLighting then
		for key, value in savedLighting do
			(Lighting :: any)[key] = value
		end
		savedLighting = nil
	end
end
local function restoreCollision()
	for part in savedCollision do
		if part.Parent then
			part.CanCollide = true
		end
	end
	table.clear(savedCollision)
end
local function restoreFov()
	if savedFov then
		workspace.CurrentCamera.FieldOfView = savedFov
		savedFov = nil
	end
end
onCleanup(restoreLighting)
onCleanup(restoreCollision)
onCleanup(restoreFov)
local lastShot = 0
local holdingFire = false
-- Rate limiter for the HoldFire idle ammo/cooldown pin: when LMB isn't held,
-- the renderFrame loop pins attributes at 10 Hz instead of 60 Hz. Game never
-- rewrites ammo faster than that; running every frame was free CPU burn.
local _lastHoldFireIdlePin = 0
-- Rate limiter for HUD text updates (see renderFrame).
local _lastHudAt = 0
local lastStompPerPlayer: { [Player]: number } = {}
local hoverStart: number? = nil
connect(Players.PlayerRemoving, function(player)
	lastStompPerPlayer[player] = nil
end)
connect(RunService.Stepped, function()
	local character = LocalPlayer.Character
	if Config.Noclip and character then
		for _, part in character:GetDescendants() do
			if part:IsA("BasePart") and part.CanCollide then
				savedCollision[part] = true
				part.CanCollide = false
			end
		end
	elseif next(savedCollision) then
		restoreCollision()
	end
end)
-- Hide / desync: anchors you at Y=1e9. Other players' clients hit float
-- precision limits and either don't render you or draw you on a wrong frame of
-- reference, but the server still processes your FireServer calls kill aura,
-- stomp remote, armor buys all still go through. On toggle-off, the saved
-- home position is restored. Respawning while on re-anchors the new character.
local hideHome: CFrame? = nil
local hideCharacter: Model? = nil
local HIDE_Y_NORMAL = 1e9
-- Extreme Y: 1e13 keeps float noise while staying below the magnitude that
-- made the server disconnect us during testing at 1e14. 1e13 is still 10^10x
-- any weapon's reach, so incoming shots still fail the server-side range gate.
local HIDE_Y_EXTREME = 1e13
-- Jitter radius applied to X/Z every ~85ms in extreme mode (not every frame
-- 60Hz position scrambling tripped the server's replication limits).
local HIDE_JITTER_XZ = 1e5
local HIDE_JITTER_PERIOD = 0.085
local function hideTargetCFrame(): CFrame
	local y = Config.HideDesyncExtreme and HIDE_Y_EXTREME or HIDE_Y_NORMAL
	if Config.HideDesyncJitter and Config.HideDesyncExtreme then
		local jx = (math.random() - 0.5) * 2 * HIDE_JITTER_XZ
		local jz = (math.random() - 0.5) * 2 * HIDE_JITTER_XZ
		return CFrame.new(jx, y, jz)
	end
	return CFrame.new(0, y, 0)
end
task.spawn(function()
	while running do
		local character, _, root = getRig(LocalPlayer)
		-- EITHER toggle activates hide. Extreme is a flavor, not a dependency.
		local hideActive = Config.HideDesync or Config.HideDesyncExtreme
		if hideActive and not armorBusy then
			if character and root then
				if character ~= hideCharacter then
					hideHome = root.CFrame
					hideCharacter = character
				end
				local activeY = Config.HideDesyncExtreme and HIDE_Y_EXTREME or HIDE_Y_NORMAL
				-- Re-anchor if dropped out of the zone (respawn, knockback, mode swap)
				-- OR if extreme-mode jitter is on (re-roll every tick).
				local needReanchor = math.abs(root.Position.Y - activeY)
					> (Config.HideDesyncExtreme and 1e13 or 1000)
				if needReanchor or (Config.HideDesyncExtreme and Config.HideDesyncJitter) then
					pcall(function()
						root.CFrame = hideTargetCFrame()
						root.AssemblyLinearVelocity = Vector3.zero
					end)
				end
			end
		elseif not hideActive and hideHome and hideCharacter then
			if character == hideCharacter and root then
				pcall(function()
					root.CFrame = hideHome :: CFrame
					root.AssemblyLinearVelocity = Vector3.zero
				end)
			end
			hideHome = nil
			hideCharacter = nil
		end
		-- Extreme jitter still runs at 12Hz (not per-heartbeat) faster than
		-- that and the server starts complaining about replication volume.
		if Config.HideDesyncExtreme and Config.HideDesyncJitter then
			task.wait(HIDE_JITTER_PERIOD)
		else
			task.wait(0.05)
		end
	end
end)
onCleanup(function()
	-- Try to leave the player somewhere valid if the hub unloads while hidden.
	if hideHome and hideCharacter and hideCharacter.Parent then
		local root = hideCharacter:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			pcall(function()
				root.CFrame = hideHome :: CFrame
			end)
		end
	end
end)
-- Kill-aura loop: while active, pins ammo/cooldown attributes then activates
-- the equipped tool at KillAuraRate. The Raycast hook does the targeting this
-- loop only pulls the trigger. Nothing happens if no valid target exists.
local function killAuraLoop()
	while running do
		if not (Config.KillAura or Config.AutoKillSelected) then
			task.wait(0.1)
			continue
		end
		local character, humanoid = getRig(LocalPlayer)
		if not character or not humanoid or humanoid.Health <= 0 then
			task.wait(0.1)
			continue
		end
		if bodyValue(character, "K.O") == true then
			task.wait(0.1)
			continue
		end
		local tool = character:FindFirstChildOfClass("Tool")
		if not tool then
			task.wait(0.1)
			continue
		end
		local target = findKillTarget()
		if not target then
			task.wait(0.05)
			continue
		end
		pcall(function()
			tool:SetAttribute("Cooldown", 0)
			tool:SetAttribute("ShotCooldownStarted", 0)
			local maxAmmo = tool:GetAttribute("MaxAmmo") or tool:GetAttribute("DefaultAmmo") or 999
			tool:SetAttribute("Ammo", maxAmmo)
			tool:SetAttribute("TempAmmo", maxAmmo)
			tool:SetAttribute("RealAmmo", maxAmmo)
			local be = character:FindFirstChild("BodyEffects")
			if be then
				local reload = be:FindFirstChild("Reload")
				if reload and reload:IsA("ValueBase") and (reload :: any).Value ~= false then
					(reload :: any).Value = false
				end
			end
		end)
		local rate = math.max(Config.KillAuraRate or 60, 1)
		local now = os.clock()
		if now - lastShot >= 1 / rate then
			lastShot = now
			local ok = pcall(function()
				tool:Activate()
			end)
			if ok then
				Stats.killAuraShots += 1
			end
		end
		task.wait(1 / math.max(rate * 2, 20))
	end
end
task.spawn(killAuraLoop)
-- Auto-equip DB whenever AutoKill (aura or selected) is on. If DB is in the
-- backpack and we're holding anything else (or nothing), equip it. Cooldown
-- prevents equip-spam that would fight manual weapon swaps.
local lastDBEquipAt = 0
task.spawn(function()
	while running do
		if Config.AutoEquipDB and (Config.KillAura or Config.AutoKillSelected) then
			local character = LocalPlayer.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
			if character and humanoid and bp and os.clock() - lastDBEquipAt > 0.25 then
				local equipped = character:FindFirstChildOfClass("Tool")
				if not equipped or equipped.Name ~= "[Double-Barrel SG]" then
					local db = bp:FindFirstChild("[Double-Barrel SG]")
					if db then
						pcall(function()
							humanoid:EquipTool(db)
						end)
						lastDBEquipAt = os.clock()
					end
				end
			end
		end
		task.wait(0.08)
	end
end)
-- TP-to-death-spot: track our HRP position every tick. If we die (Humanoid
-- transitions to 0 health or Dead state) save the last-known position. On
-- respawn (CharacterAdded fires), wait for the character to fully load, then
-- TP the new character back to that saved spot. Only fires when TpToDeath
-- toggle is on.
local lastLivingPosition: CFrame? = nil
local deathSpotFromLastLife: CFrame? = nil
task.spawn(function()
	while running do
		local character, humanoid, root = getRig(LocalPlayer)
		if character and humanoid and root and humanoid.Health > 0 then
			lastLivingPosition = root.CFrame
		end
		task.wait(0.1)
	end
end)
-- On death, promote the last-living-position to the saved death spot
local function trackDeath()
	local _, humanoid = getRig(LocalPlayer)
	if not humanoid then
		return
	end
	humanoid.Died:Connect(function()
		if lastLivingPosition then
			deathSpotFromLastLife = lastLivingPosition
		end
	end)
end
trackDeath()
connect(LocalPlayer.CharacterAdded, function(character: Model)
	if not Config.TpToDeath then
		return
	end
	if not deathSpotFromLastLife then
		return
	end
	-- Hold off auto-armor until we've moved to the death spot. Any early
	-- return below also clears the flag so the armor loop can resume.
	tpToDeathInProgress = true
	-- Wait for character to be fully loaded before TPing
	local root = character:WaitForChild("HumanoidRootPart", 5)
	local humanoid = character:WaitForChild("Humanoid", 5)
	if not root or not humanoid then
		tpToDeathInProgress = false
		return
	end
	-- Game spawns us with a loaded weapon/animation; give it a short window
	-- to finish before we yank the HRP.
	task.wait(0.3)
	-- Wait for FULLY_LOADED_CHAR marker (the game adds this once the spawn
	-- flow completes). Bounded wait so we don't hang forever.
	local waited = 0
	while not character:FindFirstChild("FULLY_LOADED_CHAR") and waited < 2 do
		task.wait(0.1)
		waited += 0.1
	end
	-- TP to the saved spot
	if root.Parent and deathSpotFromLastLife then
		pcall(function()
			root.CFrame = deathSpotFromLastLife
			root.AssemblyLinearVelocity = Vector3.zero
		end)
		-- Seed lastLivingPosition with the death spot so the very next auto-
		-- armor cycle uses that as its "home" instead of a stale respawn
		-- CFrame that the 0.1s position tracker hasn't overwritten yet.
		lastLivingPosition = deathSpotFromLastLife
		fluentNotify("TP To Death", "back at the death spot", 2)
	end
	tpToDeathInProgress = false
	-- Rebind death tracker for the new character
	trackDeath()
end)
-- Remote-based auto-stomp: fires StompRemote directly on any downed enemy
-- regardless of distance. Server trusts the Humanoid reference, no range check.
local function autoStompLoop()
	while running do
		if not (Config.AutoStomp or Config.AutoStompSelected) then
			task.wait(0.1)
			continue
		end
		local character, humanoid = getRig(LocalPlayer)
		if not character or not humanoid or humanoid.Health <= 0 then
			task.wait(0.1)
			continue
		end
		local be = character:FindFirstChild("BodyEffects")
		local track = getStompTrack()
		if not be or not track then
			task.wait(0.1)
			continue
		end
		local now = os.clock()
		local delay = math.max(Config.AutoStompDelayMs / 1000, 0.05)
		-- Selected-only mode: pick only players in the Selected set. Teammate
		-- filter is intentionally skipped so a selected teammate still gets it.
		local selectedOnly = Config.AutoStompSelected and not Config.AutoStomp
		for _, player in Players:GetPlayers() do
			if not running or not (Config.AutoStomp or Config.AutoStompSelected) then
				break
			end
			if player == LocalPlayer then
				continue
			end
			if selectedOnly then
				if not Selected[player.Name] then
					continue
				end
			else
				if isTeammate(player) and not Selected[player.Name] then
					continue
				end
			end
			local other, otherHum = getRig(player)
			if not other or not otherHum then
				continue
			end
			local downed = bodyValue(other, "K.O") == true and bodyValue(other, "Dead") ~= true
			if not downed then
				continue
			end
			if now - (lastStompPerPlayer[player] or 0) < delay then
				continue
			end
			lastStompPerPlayer[player] = now
			local ok, err = pcall(function()
				MainRemote:FireServer("StompRemote", track, be, otherHum, true)
			end)
			if ok then
				Stats.remoteStomps += 1
			else
				warn("[dat_hub] stomp remote: " .. tostring(err))
			end
		end
		task.wait(0.03)
	end
end
task.spawn(autoStompLoop)
-- Stomp-effect spam: fires StompRemote at up to 200Hz on any downed enemy
-- so the server's PlayStompFX broadcast replays per-call. The damage is
-- capped by the game's own K.O. logic (a downed humanoid can only die
-- once) but the visual + audio effect is per-fire, so 120 stomps/sec on
-- one downed body is 120 stacked thunder FX. Shares the per-target
-- cooldown table with the regular auto-stomp loop so they don't interfere.
-- Target filter is piggybacked off AutoStomp / AutoStompSelected: if
-- selected-only is on, only targets in the Selected set qualify; if plain
-- AutoStomp is on (or neither), any non-teammate downed enemy qualifies.
-- (Note: this fires INDEPENDENTLY of whether AutoStomp is enabled; the
-- two toggles cover "steady stream of singles" vs "flood".)
-- Stomp spam loop: fires StompRemote at the configured rate per target.
-- No local FX replay the client-side visual flood was ripped. Pure remote
-- spam only.
--
-- Rate handling: at rates above the heartbeat (~60-120Hz), one fire per tick
-- isn't enough. Each tick we compute how many fires are OWED since the last
-- tick (delta * rate), floor to an integer, and fire that many in a tight
-- inner loop with NO yields between fires. Cap at 200 anything higher
-- hits Roblox's outbound-remote throttle and the server freezes the player.
--
-- Local FX suppression: the game's VFX LocalScript gates on
-- LocalPlayer:GetAttribute("LocalStompFXMode"). When "None", the handler
-- returns before cloning the Thunder model, so our client doesn't render
-- any of the broadcast stomp effects massive FPS save when spamming at
-- multi rate targets. Other clients render normally (the server
-- broadcast is unaffected). We cache the previous value and restore it
-- when spam stops or the hub unloads.
local cachedStompFXMode: any = nil
local attrMuted = false
local function muteLocalStompFX()
	if attrMuted then
		return
	end
	cachedStompFXMode = LocalPlayer:GetAttribute("LocalStompFXMode")
	LocalPlayer:SetAttribute("LocalStompFXMode", "None")
	attrMuted = true
end
local function restoreLocalStompFX()
	if not attrMuted then
		return
	end
	LocalPlayer:SetAttribute("LocalStompFXMode", cachedStompFXMode)
	cachedStompFXMode = nil
	attrMuted = false
end
onCleanup(restoreLocalStompFX)
task.spawn(function()
	while running do
		if not Config.StompSpam then
			if attrMuted then
				restoreLocalStompFX()
			end
			task.wait(0.1)
			continue
		end
		-- Flip the attribute on if the user wants local FX hidden while
		-- spam is active; flip it off if they want to still see their
		-- own stomps (lower multiplier/rate combos they can afford).
		-- Re-assert "None" every tick in case the server re-set it on
		-- respawn/round-start (game writes to this attribute from server
		-- on character spawn; our write then wins at the next tick).
		if Config.StompSpamHideLocalFX then
			if not attrMuted then
				muteLocalStompFX()
			elseif LocalPlayer:GetAttribute("LocalStompFXMode") ~= "None" then
				LocalPlayer:SetAttribute("LocalStompFXMode", "None")
			end
		else
			if attrMuted then
				restoreLocalStompFX()
			end
		end
		local character, humanoid = getRig(LocalPlayer)
		if not character or not humanoid or humanoid.Health <= 0 then
			task.wait(0.1)
			continue
		end
		local be = character:FindFirstChild("BodyEffects")
		local track = getStompTrack()
		if not be or not track then
			task.wait(0.1)
			continue
		end
		local rate = math.clamp(Config.StompSpamRate, 10, 5000)
		local now = os.clock()
		local selectedOnly = Config.AutoStompSelected and not Config.AutoStomp
		for _, player in Players:GetPlayers() do
			if not running or not Config.StompSpam then
				break
			end
			if player == LocalPlayer then
				continue
			end
			if selectedOnly then
				if not Selected[player.Name] then
					continue
				end
			else
				if isTeammate(player) and not Selected[player.Name] then
					continue
				end
			end
			local other, otherHum = getRig(player)
			if not other or not otherHum then
				continue
			end
			-- Accept K.O. OR dead targets server may refuse Dead ones, but
			-- we keep spamming anyway (free attempts cost nothing client-side
			-- and if there's any edge case where it accepts, we win).
			local ko = bodyValue(other, "K.O") == true
			local dead = bodyValue(other, "Dead") == true
			if not (ko or dead) then
				continue
			end
			-- Circle mode: orbit our character around the victim between fires.
			-- Pure cosmetic - stomp FX ends up ringing the body from all angles.
			-- Only the LOCAL player's CFrame moves; victim stays put.
			if Config.StompMode == "Circle" then
				local vRoot = other:FindFirstChild("HumanoidRootPart") :: BasePart?
				local myRoot = character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if vRoot and myRoot then
					local angle = (os.clock() * (Config.StompCircleSpeed or 6)) % (math.pi * 2)
					local r = Config.StompCircleRadius or 4
					local offset = Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
					pcall(function()
						myRoot.CFrame = CFrame.lookAt(vRoot.Position + offset, vRoot.Position)
					end)
				end
			end
			-- Owed-fires model: how many stomps SHOULD have fired since we
			-- last looked at this target? Normally 3-4 per tick at 200Hz /
			-- 60fps. Two critical safety nets:
			-- 1. First-ever touch of a target: `last` is nil. Seed it to
			-- `now` and fire exactly 1 if we fall through to the
			-- delta math with last=0, (os.clock() - 0) * rate becomes
			-- tens of thousands of fires in ONE TICK, freezing the
			-- client while Roblox throttles the remote flood.
			-- 2. Per-tick budget cap: at worst rate/30 fires per tick,
			-- enough to catch up from a 33ms stall but not so much
			-- that a long gap (target invisible/dead for 10s) tries
			-- to dump 2000 fires at once.
			local last = lastStompPerPlayer[player]
			local owed: number
			if not last then
				owed = 1
			else
				owed = math.max(1, math.floor((now - last) * rate))
				local perTickBudget = math.max(1, math.ceil(rate / 30))
				if owed > perTickBudget then
					owed = perTickBudget
				end
			end
			lastStompPerPlayer[player] = now
			-- Multiplier: each owed-tick fires `multiplier` back-to-back
			-- StompRemotes. If the server broadcasts PlayStompFX per
			-- accepted call, multiplier=3 3x the thunder cracks on every
			-- client's speakers per visible stomp. If server dedupes, the
			-- extras are harmless wasted RPC within budget.
			local multiplier = math.clamp(Config.StompSpamMultiplier or 1, 1, 6)
			for _ = 1, owed do
				for _ = 1, multiplier do
					pcall(function()
						MainRemote:FireServer("StompRemote", track, be, otherHum, true)
					end)
					Stats.remoteStomps += 1
				end
			end
		end
		-- Yield one frame. We can't fire faster than once per frame in a
		-- WHILE loop anyway, but batching above lets each frame fire many
		-- per target, so the effective rate matches what the user picked
		-- (up to whatever the client+network can actually push).
		RunService.Heartbeat:Wait()
	end
end)
-- Drag / Launch stomp modes: use the server's Grabbing remote to physically
-- move the downed body around. Grab -> TP our character -> release. The
-- victim's root stays attached to our GRABBING_CONSTRAINT while we TP, so
-- they come with us. Release drops them where we end up. Separate loop from
-- the spam one because grab/release has server round-trip latency - we can't
-- do this at 200Hz. One cycle per StompDragCycleMs instead.
--
-- Drag: TP forward relative to our character's look direction. Body moves in
-- a trail.
--
-- Launch: TP straight up by StompLaunchHeight. Release at apex -> body ragdolls
-- back down.
--
-- Only runs when StompSpam is on AND StompMode is Drag or Launch. Shares the
-- same target filter (AutoStomp / AutoStompSelected / teammate rules).
local lastDragPerPlayer: { [Player]: number } = {}
onCleanup(function() table.clear(lastDragPerPlayer) end)
task.spawn(function()
	while running do
		Stats.dragLoops += 1
		local mode = Config.StompMode
		if mode ~= "Drag" and mode ~= "Launch" then
			task.wait(0.2)
			continue
		end
		-- Need SOME stomp source on so user explicitly opted in. Any of
		-- StompSpam / AutoStomp / AutoStompSelected works.
		if not (Config.StompSpam or Config.AutoStomp or Config.AutoStompSelected) then
			task.wait(0.2)
			continue
		end
		local character, humanoid = getRig(LocalPlayer)
		local myRoot = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not character or not humanoid or humanoid.Health <= 0 or not myRoot then
			task.wait(0.15)
			continue
		end
		-- Selected-only filter: only applies if AutoStompSelected is on AND
		-- at least one player IS selected. Prevents the "AutoStompSelected on
		-- + empty Selected list = nothing fires" trap.
		local selectedCount = 0
		for _ in Selected do selectedCount += 1 end
		local selectedOnly = Config.AutoStompSelected and not Config.AutoStomp and selectedCount > 0
		local cycle = math.max(Config.StompDragCycleMs / 1000, 0.15)
		local now = os.clock()
		for _, player in Players:GetPlayers() do
			if not running then break end
			if player == LocalPlayer then continue end
			if selectedOnly then
				if not Selected[player.Name] then continue end
			else
				if isTeammate(player) and not Selected[player.Name] then continue end
			end
			local other, otherHum = getRig(player)
			if not other or not otherHum then continue end
			if bodyValue(other, "K.O") ~= true then continue end
			if bodyValue(other, "Dead") == true then continue end
			if now - (lastDragPerPlayer[player] or 0) < cycle then continue end
			lastDragPerPlayer[player] = now
			local victimRoot = other:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not victimRoot then continue end
			Stats.launches += 1
			-- Snapshot BE + track for the inner coroutine so the StompRemote
			-- fire during the launch doesn't race a character respawn.
			local beSnap = character:FindFirstChild("BodyEffects")
			local trackSnap = getStompTrack()
			task.spawn(function()
				-- Grab opens a brief network-ownership window on the victim's
				-- root. During that window writing victim.HumanoidRootPart.CFrame
				-- directly moves them (confirmed by the Combo kill-style path).
				pcall(function()
					MainRemote:FireServer("Grabbing", otherHum)
				end)
				-- Short, fixed wait tested in the Combo pattern - 0.15s is
				-- enough for the server to accept the grab and hand us ownership.
				task.wait(0.15)
				-- Verify victim still exists + is still K.O.'d.
				if not victimRoot.Parent then
					pcall(function() MainRemote:FireServer("Grabbing") end)
					return
				end
				-- Compute destination AT GRAB TIME (not before) so the TP
				-- lands relative to the victim's current position.
				local vDest: CFrame
				if mode == "Launch" then
					local height = Config.StompLaunchHeight or 80
					vDest = CFrame.new(victimRoot.Position + Vector3.new(0, height, 0))
				else
					local dist = Config.StompDragDistance or 12
					local look = myRoot.CFrame.LookVector
					vDest = CFrame.new(victimRoot.Position
						+ look * dist + Vector3.new(0, 2, 0))
				end
				-- Move the VICTIM, not us. CFrame write overrides server-side
				-- anchoring for the frame it lands, and the server replicates
				-- the new position to all clients.
				pcall(function()
					victimRoot.CFrame = vDest
				end)
				-- Fire StompRemote WHILE the victim is mid-air. User wants
				-- the stomp effect to play on the launched body - this makes
				-- the launch and the stomp one visual event.
				if beSnap and trackSnap then
					for _ = 1, 3 do
						pcall(function()
							MainRemote:FireServer(
								"StompRemote", trackSnap, beSnap, otherHum, true
							)
						end)
						Stats.remoteStomps += 1
						task.wait(0.02)
					end
				end
				-- Release so we don't hold the grab on the next cycle (would
				-- refuse the next grab request on the same target).
				pcall(function()
					MainRemote:FireServer("Grabbing")
				end)
			end)
		end
		task.wait(0.1)
	end
end)
---------------------------------------------------------------- self-stomp farm
-- Snowflake farm via self-stomp. Live-tested on build 2425 (Dec 2026):
-- firing StompRemote with your own BodyEffects + own Humanoid awards +25
-- Snowflakes2026 IF BodyEffects["K.O"].Value is true at the moment of fire.
-- Server tracks per-character "already stomped", so each cycle needs a new
-- character respawn pairs best with InstantRespawn toggled on.
-- Wrapped in do...end for Luau's 200-local register budget. Closures keep
-- selfStompBusy/Cycles/SessionStart alive as upvalues after the block.
do
local selfStompBusy = false
local selfStompSessionStart: number? = nil
local selfStompCycles = 0
local function _selfStompStatusLine(): string
	local lp = LocalPlayer
	local info = lp:FindFirstChild("DataFolder")
	info = info and info:FindFirstChild("Information")
	local snow = info and info:FindFirstChild("Snowflakes2026")
	local current = snow and tonumber((snow :: any).Value) or nil
	local gained = ""
	if current and selfStompSessionStart then
		gained = tostring(current - selfStompSessionStart)
	else
		gained = "0"
	end
	return "Current: " .. tostring(current or "?")
		.. " | Session gained: " .. gained
		.. " | Cycles: " .. tostring(selfStompCycles)
end
local function _refreshSelfStompStatus()
	pcall(function()
		if snowflakeStatusParagraph and snowflakeStatusParagraph.SetDesc then
			snowflakeStatusParagraph:SetDesc(_selfStompStatusLine())
		end
	end)
end
local function _snowflakeNow(): number?
	local lp = LocalPlayer
	local info = lp:FindFirstChild("DataFolder")
	info = info and info:FindFirstChild("Information")
	local snow = info and info:FindFirstChild("Snowflakes2026")
	return snow and tonumber((snow :: any).Value) or nil
end
-- Cache the stomp animation template once; LoadAnimation is per-humanoid so
-- the track itself is still created per cycle but the template lookup is free.
local _selfStompAnimTemplate = ReplicatedStorage.Storage.Animations:FindFirstChild("Stomp")
-- ULTRA-FAST self-stomp cycle. Zero propagate wait, zero award-poll, fire-and-
-- forget. In loop mode we kill the character the instant after FireServer so
-- the respawn pipeline starts at the earliest possible moment server still
-- processes the queued stomp before the kill registers.
local function doSelfStompOnce(killAfter: boolean): boolean
	local character, humanoid = getRig(LocalPlayer)
	if not character or not humanoid or humanoid.Health <= 0 then
		return false
	end
	local be = character:FindFirstChild("BodyEffects")
	if not be then return false end
	local ko = be:FindFirstChild("K.O")
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not (_selfStompAnimTemplate and animator) then return false end
	local track
	local okT = pcall(function()
		track = animator:LoadAnimation(_selfStompAnimTemplate)
	end)
	if not okT or not track then return false end
	-- Measured timing floor (ms): 100 for K.O. replication and 100 for server
	-- stomp validation. Below either, server rejects (K.O.=false at validate,
	-- or Dead-already at validate). 150ms each gives margin against jitter.
	pcall(function()
		if ko and ko:IsA("ValueBase") then (ko :: any).Value = true end
	end)
	task.wait(0.15)
	local before = _snowflakeNow() or 0
	pcall(function()
		MainRemote:FireServer("StompRemote", track, be, humanoid, true)
	end)
	Stats.remoteStomps += 1
	if killAfter then
		-- ULTRA-FAST path: fire-and-forget. Wait just long enough for server
		-- to validate (0.15s), then kill and start the respawn. Snowflakes
		-- tracking happens off-cycle via the Snowflakes2026.Changed watcher.
		task.wait(0.15)
		pcall(function() humanoid.Health = 0 end)
		pcall(function() character:BreakJoints() end)
		pcall(function() humanoid:ChangeState(Enum.HumanoidStateType.Dead) end)
		return true
	else
		-- One-shot button: poll for +25 so we can report confirmation.
		local deadline = os.clock() + 0.6
		while os.clock() < deadline do
			if (_snowflakeNow() or before) > before then
				selfStompCycles += 1
				_refreshSelfStompStatus()
				return true
			end
			task.wait(0.03)
		end
		return false
	end
end
_G.__DatHubSelfStompOnce = function()
	if selfStompBusy then
		fluentNotify("Self-stomp", "already running cycle be patient dipshit", 3)
		return
	end
	selfStompBusy = true
	task.spawn(function()
		if not selfStompSessionStart then
			selfStompSessionStart = _snowflakeNow() or 0
		end
		local ok = doSelfStompOnce(false)
		fluentNotify(
			"Self-stomp",
			ok and ("+25 confirmed cycle " .. selfStompCycles) or "no award (already-stomped this char)",
			3
		)
		selfStompBusy = false
	end)
end
-- ULTRA-FAST loop. Uses LocalPlayer.CharacterAdded signal to wake the exact
-- moment a new character arrives, instead of polling getRig every 0.1s.
-- Snowflake delta is computed off-cycle (Snowflakes2026.Changed watcher)
-- so we don't need to poll between stomps to update the counter.
task.spawn(function()
	-- Install a one-time Snowflakes2026.Changed listener to update cycles
	-- counter without any polling. Re-installs when DataFolder rebuilds on
	-- rejoin (rare).
	local function hookSnowflakeListener()
		local info = LocalPlayer:FindFirstChild("DataFolder")
		info = info and info:FindFirstChild("Information")
		local snow = info and info:FindFirstChild("Snowflakes2026")
		if snow and snow:IsA("ValueBase") then
			local snowAny = snow :: any
			local prev = snowAny.Value
			snowAny.Changed:Connect(function(newV)
				if typeof(newV) == "number" and newV > prev then
					selfStompCycles += 1
					_refreshSelfStompStatus()
				end
				prev = newV
			end)
		end
	end
	task.spawn(hookSnowflakeListener)
	LocalPlayer.CharacterAdded:Connect(function()
		task.wait(0.5)
		hookSnowflakeListener()
	end)
	-- Main loop
	while running do
		if not Config.SelfStompLoop then
			task.wait(0.15)
			continue
		end
		if not selfStompSessionStart then
			selfStompSessionStart = _snowflakeNow() or 0
		end
		-- Fastest possible wait-for-character: check once, if not alive wait
		-- for CharacterAdded signal with short timeout, then re-check.
		local _, h = getRig(LocalPlayer)
		if not h or h.Health <= 0 then
			-- Wait for CharacterAdded with timeout (3s max per cycle to avoid
			-- hanging forever on dead sessions).
			local waited = false
			local conn
			local done = Instance.new("BindableEvent")
			conn = LocalPlayer.CharacterAdded:Connect(function()
				waited = true
				done:Fire()
			end)
			task.spawn(function()
				task.wait(3)
				if not waited then done:Fire() end
			end)
			done.Event:Wait()
			if conn then conn:Disconnect() end
			done:Destroy()
			-- Give humanoid one frame to finish building
			RunService.Heartbeat:Wait()
		end
		if not Config.SelfStompLoop then continue end
		-- Fire stomp + immediate kill
		doSelfStompOnce(true)
		-- Optional inter-cycle delay for recovery / humanoid-build time
		local extra = math.max(Config.SelfStompDelayMs or 0, 0) / 1000
		if extra > 0 then
			task.wait(extra)
		end
	end
end)
-- Periodic status refresh (so the paragraph updates even between cycles).
task.spawn(function()
	while running do
		if selfStompSessionStart then
			_refreshSelfStompStatus()
		end
		task.wait(1)
	end
end)
end  -- end self-stomp do-block
---------------------------------------------------------------- self-shoot (DB)
-- Server rejects the signed shot path for self-hits (hit.Humanoid ==
-- shooter.Humanoid). To actually SHOOT yourself we have to break the problem
-- into (1) visual: tool:Activate() so the DB bangs and the animation plays,
-- and (2) damage: we own the character so Humanoid.Health writes replicate
-- authoritatively; each "shot" subtracts a chunk of HP. End result looks and
-- feels like rapid self-DB.
do
local selfShootBusy = false
_G.__DatHubSelfShootBurst = function()
	if selfShootBusy then
		fluentNotify("Self-shoot", "already running cocksucker", 2)
		return
	end
	selfShootBusy = true
	task.spawn(function()
		local character, humanoid = getRig(LocalPlayer)
		if not character or not humanoid or humanoid.Health <= 0 then
			fluentNotify("Self-shoot", "no live character", 2)
			selfShootBusy = false
			return
		end
		-- Auto-equip DB if available in backpack
		do
			local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
			local db = bp and bp:FindFirstChild("[Double-Barrel SG]")
			local equipped = character:FindFirstChildOfClass("Tool")
			if db and (not equipped or equipped.Name ~= "[Double-Barrel SG]") then
				pcall(function() humanoid:EquipTool(db) end)
				for _ = 1, 10 do
					RunService.Heartbeat:Wait()
					local e = character:FindFirstChildOfClass("Tool")
					if e and e.Name == "[Double-Barrel SG]" then break end
				end
			end
		end
		local tool = character:FindFirstChildOfClass("Tool")
		if not tool then
			fluentNotify("Self-shoot", "no tool equipped and no DB in backpack", 3)
			selfShootBusy = false
			return
		end
		local burst = math.clamp(Config.SelfShootBurst or 10, 1, 50)
		-- Each DB shell does ~50 HP in-game. Simulate per-shot damage.
		local perShot = 50
		fluentNotify("Self-shoot", "unloading " .. burst .. " shells (" .. tool.Name .. ") on yourself", 2)
		for i = 1, burst do
			if not humanoid.Parent or humanoid.Health <= 0 then break end
			-- Clear cooldown + refill ammo so the tool fires every tick
			pcall(function()
				tool:SetAttribute("Cooldown", 0)
				tool:SetAttribute("ShotCooldownStarted", 0)
				local maxAmmo = tool:GetAttribute("MaxAmmo") or tool:GetAttribute("DefaultAmmo") or 999
				tool:SetAttribute("Ammo", maxAmmo)
				tool:SetAttribute("TempAmmo", maxAmmo)
				tool:SetAttribute("RealAmmo", maxAmmo)
				LocalPlayer:SetAttribute("DuelReload", false)
				local be = character:FindFirstChild("BodyEffects")
				if be then
					local reload = be:FindFirstChild("Reload")
					if reload and reload:IsA("ValueBase") and (reload :: any).Value ~= false then
						(reload :: any).Value = false
					end
				end
				tool:Activate()
			end)
			-- Apply the damage client-authoritatively (we own the character)
			pcall(function()
				humanoid.Health = math.max(humanoid.Health - perShot, 0)
			end)
			Stats.killAuraShots += 1
			task.wait(0.008)  -- ~120Hz spam rate
		end
		-- Finisher: BreakJoints so the character actually dies if HP race ties
		if humanoid.Parent and humanoid.Health <= 0.1 then
			pcall(function() character:BreakJoints() end)
		end
		selfShootBusy = false
	end)
end
end  -- end self-shoot do-block
---------------------------------------------------------------- instant kill
-- One-shot nuke on the first selected target: forces the tool through 40
-- shots at max rate (bypassing cooldown/ammo/reload each frame) then fires
-- the stomp remote if the target goes down. If no selected target exists,
-- notifies and no-ops. Uses the Raycast hook's targeting indirectly: during
-- this burst we set a flag so the hook picks the instant-kill target over
-- any other candidate. The flags are kept in a shared _G table so every
-- dependent function (hookedRaycast, Kill Modes, auto-grab, shoot-self,
-- melee snipe) can read/write without upvalue capture no top-level
-- `local` entries contribute to Luau's 200-register function budget.
_G.__DatHubKillState = _G.__DatHubKillState or { name = nil, busy = false }
local function instantKill()
	if _G.__DatHubKillState.busy then
		return
	end
	-- Pick first selected enemy that's alive and not already dead/downed.
	local victim: Player? = nil
	for name in Selected do
		local p = Players:FindFirstChild(name)
		if p and p:IsA("Player") and p ~= LocalPlayer then
			local pc, ph = getRig(p)
			if pc and ph and ph.Health > 0 and bodyValue(pc, "Dead") ~= true then
				victim = p
				break
			end
		end
	end
	if not victim then
		fluentNotify("Instant Kill", "No valid selected target", 2.5)
		return
	end
	local character, humanoid = getRig(LocalPlayer)
	if not character or not humanoid or humanoid.Health <= 0 then
		fluentNotify("Instant Kill", "You're dead/downed", 2.5)
		return
	end
	-- Auto-equip DB if in backpack and we're not holding it already.
	-- Short synchronous wait for the equip to land before the burst starts.
	do
		local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
		local db = bp and bp:FindFirstChild("[Double-Barrel SG]")
		local equipped = character:FindFirstChildOfClass("Tool")
		if db and (not equipped or equipped.Name ~= "[Double-Barrel SG]") then
			pcall(function()
				humanoid:EquipTool(db)
			end)
			for _ = 1, 10 do
				RunService.Heartbeat:Wait()
				local e = character:FindFirstChildOfClass("Tool")
				if e and e.Name == "[Double-Barrel SG]" then
					break
				end
			end
		end
	end
	local tool = character:FindFirstChildOfClass("Tool")
	if not tool then
		fluentNotify("Instant Kill", "No weapon equipped", 2.5)
		return
	end
	_G.__DatHubKillState.busy = true
	_G.__DatHubKillState.name = victim.Name
	fluentNotify("Instant Kill", "firing on " .. victim.Name .. " (" .. tool.Name .. ")", 1.5)
	task.spawn(function()
		local be = character:FindFirstChild("BodyEffects")
		-- Burst: 80 shots as fast as possible at ~120Hz. Each iteration zeroes
		-- cooldown and ammo attributes so the tool doesn't throttle itself.
		-- Also clears the global DuelReload attribute and BodyEffects.Reload.
		for i = 1, 80 do
			if not running or not tool.Parent then
				break
			end
			local vc, vh = getRig(victim :: Player)
			if not vc or not vh or vh.Health <= 0 then
				break
			end
			pcall(function()
				tool:SetAttribute("Cooldown", 0)
				tool:SetAttribute("ShotCooldownStarted", 0)
				local maxAmmo = tool:GetAttribute("MaxAmmo") or tool:GetAttribute("DefaultAmmo") or 999
				tool:SetAttribute("Ammo", maxAmmo)
				tool:SetAttribute("TempAmmo", maxAmmo)
				tool:SetAttribute("RealAmmo", maxAmmo)
				LocalPlayer:SetAttribute("DuelReload", false)
				if be then
					local reload = be:FindFirstChild("Reload")
					if reload and reload:IsA("ValueBase") and (reload :: any).Value ~= false then
						(reload :: any).Value = false
					end
				end
				tool:Activate()
			end)
			Stats.killAuraShots += 1
			task.wait(0.008)
		end
		-- Follow up: fire StompRemote regardless of K.O status. Server may
		-- accept stomp on alive targets too, and if downed it finishes.
		task.wait(0.1)
		local vc, vh = getRig(victim :: Player)
		if vc and vh then
			local track = getStompTrack()
			if track and be then
				for _ = 1, 5 do
					pcall(function()
						MainRemote:FireServer("StompRemote", track, be, vh, true)
					end)
					task.wait(0.06)
				end
				Stats.remoteStomps += 5
			end
		end
		_G.__DatHubKillState.name = nil
		_G.__DatHubKillState.busy = false
	end)
end
_G.__DatHubHooks = _G.__DatHubHooks or {}
_G.__DatHubHooks.instantKill = instantKill
---------------------------------------------------------------- Kill Modes
-- Stylized kill variants. Each takes the first selected alive enemy and
-- executes a distinct sequence that LOOKS different from the victim's POV.
-- Server-accepted primitives: DB-burst, StompRemote, Grabbing, TP via CFrame.
-- All modes share the same reject conditions as instantKill (no victim, no
-- weapon, caller dead). Wrapped in `do...end` so the 13 helper locals free
-- after the block only _G.__DatHubKillModes escapes (Luau's 200-local
-- function limit was hit without this).
local function _pickAliveEnemy(): Player?
	for name in Selected do
		local p = Players:FindFirstChild(name)
		if p and p:IsA("Player") and p ~= LocalPlayer then
			local pc, ph = getRig(p)
			if pc and ph and ph.Health > 0 and bodyValue(pc, "Dead") ~= true then
				return p
			end
		end
	end
	return nil
end
local function _ensureDbEquipped(character: Model, humanoid: Humanoid): boolean
	local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
	local db = bp and bp:FindFirstChild("[Double-Barrel SG]")
	local equipped = character:FindFirstChildOfClass("Tool")
	if db and (not equipped or equipped.Name ~= "[Double-Barrel SG]") then
		pcall(function() humanoid:EquipTool(db) end)
		for _ = 1, 10 do
			RunService.Heartbeat:Wait()
			local e = character:FindFirstChildOfClass("Tool")
			if e and e.Name == "[Double-Barrel SG]" then return true end
		end
	end
	return character:FindFirstChildOfClass("Tool") ~= nil
end
local function _dbBurst(victim: Player, shots: number)
	local character, humanoid = getRig(LocalPlayer)
	if not character or not humanoid then return end
	local tool = character:FindFirstChildOfClass("Tool")
	if not tool then return end
	local be = character:FindFirstChild("BodyEffects")
	_G.__DatHubKillState.name = victim.Name
	for _ = 1, shots do
		if not tool.Parent then break end
		local vc, vh = getRig(victim)
		if not vc or not vh or vh.Health <= 0 then break end
		pcall(function()
			tool:SetAttribute("Cooldown", 0)
			tool:SetAttribute("ShotCooldownStarted", 0)
			local maxAmmo = tool:GetAttribute("MaxAmmo") or tool:GetAttribute("DefaultAmmo") or 999
			tool:SetAttribute("Ammo", maxAmmo)
			tool:SetAttribute("TempAmmo", maxAmmo)
			tool:SetAttribute("RealAmmo", maxAmmo)
			LocalPlayer:SetAttribute("DuelReload", false)
			if be then
				local reload = be:FindFirstChild("Reload")
				if reload and reload:IsA("ValueBase") and (reload :: any).Value ~= false then
					(reload :: any).Value = false
				end
			end
			tool:Activate()
		end)
		Stats.killAuraShots += 1
		task.wait(0.008)
	end
	_G.__DatHubKillState.name = nil
end
local function _stompOnce(victim: Player)
	local character = LocalPlayer.Character
	local be = character and character:FindFirstChild("BodyEffects")
	local track = getStompTrack()
	local _, vh = getRig(victim)
	if be and track and vh then
		pcall(function()
			MainRemote:FireServer("StompRemote", track, be, vh, true)
		end)
		Stats.remoteStomps += 1
	end
end
local function _stompBurst(victim: Player, count: number)
	for _ = 1, count do
		_stompOnce(victim)
		task.wait(0.05)
	end
end
local function _tpBehind(victim: Player, offset: number)
	local myChar, _ = getRig(LocalPlayer)
	local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local vc, _ = getRig(victim)
	local vhrp = vc and vc:FindFirstChild("HumanoidRootPart")
	if myHRP and vhrp then
		local vcf = (vhrp :: BasePart).CFrame
		local behind = vcf * CFrame.new(0, 0, offset or 4)
		pcall(function()
			(myHRP :: BasePart).CFrame = behind * CFrame.Angles(0, math.pi, 0)
		end)
	end
end
local function _fireGrab(victim: Player)
	local vc, vh = getRig(victim)
	if not vc or not vh then return end
	pcall(function()
		MainRemote:FireServer("Grabbing", vh)
	end)
end
local function _killModeDefault()
	-- Standard DB-burst-then-stomp
	instantKill()
end
local function _killModeExecutioner()
	-- TP behind victim → dramatic 0.4s pause → single stomp burst (5x for drama)
	local victim = _pickAliveEnemy()
	if not victim then fluentNotify("Execution", "no target", 2); return end
	local character, humanoid = getRig(LocalPlayer)
	if not character or not humanoid or humanoid.Health <= 0 then
		fluentNotify("Execution", "you're dead", 2); return
	end
	if _G.__DatHubKillState.busy then return end
	_G.__DatHubKillState.busy = true
	task.spawn(function()
		fluentNotify("Executioner", "sentencing " .. victim.Name, 1.5)
		_tpBehind(victim, 4)
		task.wait(0.4)  -- dramatic pause the victim sees you teleport in
		-- Verdict: 5 rapid stomps (server accepts only first; animation plays regardless)
		_stompBurst(victim, 5)
		-- One final DB bang for the sound/visual finisher
		_ensureDbEquipped(character, humanoid)
		_dbBurst(victim, 6)
		_G.__DatHubKillState.busy = false
	end)
end
local function _killModeCombo()
	-- Grab → ragdoll → tp victim to feet → stomp burst. The "wrestle" combo.
	local victim = _pickAliveEnemy()
	if not victim then fluentNotify("Combo", "no target", 2); return end
	local character, humanoid = getRig(LocalPlayer)
	if not character or not humanoid or humanoid.Health <= 0 then
		fluentNotify("Combo", "you're dead", 2); return
	end
	if _G.__DatHubKillState.busy then return end
	_G.__DatHubKillState.busy = true
	task.spawn(function()
		fluentNotify("Combo", "grabbing " .. victim.Name, 1.5)
		_tpBehind(victim, 3)
		task.wait(0.1)
		_fireGrab(victim)
		task.wait(0.3)
		-- TP victim to our feet via CFrame (works if we have network ownership)
		local myHRP = character:FindFirstChild("HumanoidRootPart")
		local vc = victim.Character
		local vhrp = vc and vc:FindFirstChild("HumanoidRootPart")
		if myHRP and vhrp then
			pcall(function()
				(vhrp :: BasePart).CFrame = (myHRP :: BasePart).CFrame * CFrame.new(0, 0, -2)
			end)
		end
		task.wait(0.15)
		-- Fire the signature finisher: DB point-blank + stomp
		_ensureDbEquipped(character, humanoid)
		_dbBurst(victim, 20)
		task.wait(0.1)
		_stompBurst(victim, 5)
		_G.__DatHubKillState.busy = false
	end)
end
local function _killModeSniper()
	-- Stay put. Range-infinity headshot DB from current position. No TP, no
	-- stomp just the shot, maximum "how the fuck did they hit me from there".
	local victim = _pickAliveEnemy()
	if not victim then fluentNotify("Sniper", "no target", 2); return end
	local character, humanoid = getRig(LocalPlayer)
	if not character or not humanoid or humanoid.Health <= 0 then
		fluentNotify("Sniper", "you're dead", 2); return
	end
	if _G.__DatHubKillState.busy then return end
	_G.__DatHubKillState.busy = true
	task.spawn(function()
		_ensureDbEquipped(character, humanoid)
		fluentNotify("Sniper", "surgical " .. victim.Name, 1.5)
		-- One full-mag burst with RangeInfinity assumed (Instance=Head, Distance=1)
		_dbBurst(victim, 40)
		task.wait(0.1)
		-- Finisher stomp if they survived
		local _, vh = getRig(victim)
		if vh and vh.Health <= 0 then
			_stompOnce(victim)
		end
		_G.__DatHubKillState.busy = false
	end)
end
local function _killModeLaunch()
	-- TP victim UP to Y+200 via CFrame (we own them briefly after Grabbing),
	-- then rain DB down. They fall screaming.
	local victim = _pickAliveEnemy()
	if not victim then fluentNotify("Launch", "no target", 2); return end
	local character, humanoid = getRig(LocalPlayer)
	if not character or not humanoid or humanoid.Health <= 0 then
		fluentNotify("Launch", "you're dead", 2); return
	end
	if _G.__DatHubKillState.busy then return end
	_G.__DatHubKillState.busy = true
	task.spawn(function()
		fluentNotify("Launch", "yeeting " .. victim.Name, 1.5)
		_tpBehind(victim, 3)
		task.wait(0.1)
		_fireGrab(victim)
		task.wait(0.2)
		-- Fling victim UP
		local vc = victim.Character
		local vhrp = vc and vc:FindFirstChild("HumanoidRootPart")
		if vhrp then
			pcall(function()
				(vhrp :: BasePart).CFrame = (vhrp :: BasePart).CFrame + Vector3.new(0, 150, 0)
			end)
		end
		task.wait(0.4)  -- let them fall
		_ensureDbEquipped(character, humanoid)
		_dbBurst(victim, 25)
		task.wait(0.2)
		_stompBurst(victim, 3)
		_G.__DatHubKillState.busy = false
	end)
end
local function _killModeTeleportStomp()
	-- Rapid TP + stomp cycle. TP to victim, stomp, TP away, TP back, stomp,
	-- repeat 4x. Looks like a strobing ghost from victim's POV.
	local victim = _pickAliveEnemy()
	if not victim then fluentNotify("TP-Stomp", "no target", 2); return end
	local character, humanoid = getRig(LocalPlayer)
	if not character or not humanoid or humanoid.Health <= 0 then
		fluentNotify("TP-Stomp", "you're dead", 2); return
	end
	if _G.__DatHubKillState.busy then return end
	_G.__DatHubKillState.busy = true
	task.spawn(function()
		fluentNotify("TP-Stomp", "ghost-striking " .. victim.Name, 1.5)
		local myHRP = character:FindFirstChild("HumanoidRootPart")
		local origin = myHRP and (myHRP :: BasePart).CFrame
		for i = 1, 4 do
			local _, vh = getRig(victim)
			if not vh or vh.Health <= 0 then break end
			_tpBehind(victim, 2 + i)  -- slightly different angle each time
			task.wait(0.08)
			_stompOnce(victim)
			if origin and myHRP then
				pcall(function()
					(myHRP :: BasePart).CFrame = origin * CFrame.new(math.random(-5, 5), 3, math.random(-5, 5))
				end)
			end
			task.wait(0.15)
		end
		-- Finish with DB point-blank
		_tpBehind(victim, 2)
		task.wait(0.05)
		_ensureDbEquipped(character, humanoid)
		_dbBurst(victim, 15)
		if origin and myHRP then
			pcall(function() (myHRP :: BasePart).CFrame = origin end)
		end
		_G.__DatHubKillState.busy = false
	end)
end
_G.__DatHubKillModes = {
	Default = _killModeDefault,
	Executioner = _killModeExecutioner,
	Combo = _killModeCombo,
	Sniper = _killModeSniper,
	Launch = _killModeLaunch,
	["Teleport-Stomp"] = _killModeTeleportStomp,
}
---------------------------------------------------------------- shoot yourself
-- The game's server-side shot validator filters self-hits (hit.Humanoid ==
-- shooter.Humanoid reject), so you can't actually gun yourself down through
-- the signed shot path. Working self-kill primitives:
-- 1. Main:FireServer("StormDamage") the storm handler on the server
-- deals damage to the caller. Normally triggered by walking on dark-grey
-- SmoothPlastic; firing it manually repeats the damage tick.
-- 2. Character:BreakJoints() snaps every joint, humanoid detects it,
-- dies instantly. Hard-reset suicide, respawns within a few seconds.
-- We fire the tool once for the visual/sound (so it looks like you shot
-- yourself), then StormDamage x25 for the damage, then BreakJoints as the
-- guaranteed finisher.
do
local MainRemoteSelf = game:GetService("ReplicatedStorage").Storage.Remotes:FindFirstChild("Main")
local function shootYourself()
	if _G.__DatHubKillState.busy then
		return
	end
	local character, humanoid = getRig(LocalPlayer)
	if not character or not humanoid or humanoid.Health <= 0 then
		fluentNotify("Shoot Self", "You're dead/downed", 2)
		return
	end
	local tool = character:FindFirstChildOfClass("Tool")
	_G.__DatHubKillState.busy = true
	fluentNotify("Shoot Self", "bye " .. LocalPlayer.DisplayName, 1.5)
	task.spawn(function()
		-- 1. The bang play the shot visual + sound once
		if tool then
			pcall(function()
				tool:SetAttribute("Cooldown", 0)
				local maxAmmo = tool:GetAttribute("MaxAmmo") or 999
				tool:SetAttribute("Ammo", maxAmmo)
				tool:SetAttribute("TempAmmo", maxAmmo)
				tool:Activate()
			end)
		end
		-- 2. Instant death. Three layers in the same frame so SOMETHING sticks:
		-- a) Humanoid.Health = 0 we own the character via network ownership,
		-- so writing Health replicates and lands authoritatively.
		-- b) BreakJoints snaps every joint, humanoid detects loss, fires
		-- Died event server-side.
		-- c) Humanoid:ChangeState(Dead) forces state machine to Dead even
		-- if (a) and (b) are somehow blocked.
		task.wait(0.05)
		if character.Parent and humanoid.Parent then
			pcall(function()
				humanoid.BreakJointsOnDeath = true
			end)
			pcall(function()
				humanoid.Health = 0
			end)
			pcall(function()
				character:BreakJoints()
			end)
			pcall(function()
				humanoid:ChangeState(Enum.HumanoidStateType.Dead)
			end)
		end
		_G.__DatHubKillState.busy = false
	end)
end
_G.__DatHubHooks.shootYourself = shootYourself
end  -- end shoot-yourself do-block
---------------------------------------------------------------- melee snipe
-- Fire StompRemote directly on a selected target's humanoid regardless of
-- distance. Server validates against the credibility=true flag (which bypasses
-- client-side distance checks) and the humanoid reference. One click = one
-- stomp from across the map.
do
local function meleeSnipe()
	local victim: Player? = nil
	for name in Selected do
		local p = Players:FindFirstChild(name)
		if p and p:IsA("Player") and p ~= LocalPlayer then
			local pc, ph = getRig(p)
			if pc and ph and ph.Health > 0 then
				victim = p
				break
			end
		end
	end
	if not victim then
		fluentNotify("Melee Snipe", "No selected target", 2)
		return
	end
	local character = LocalPlayer.Character
	local be = character and character:FindFirstChild("BodyEffects")
	local track = getStompTrack()
	local _, vh = getRig(victim :: Player)
	if not be or not track or not vh then
		fluentNotify("Melee Snipe", "Can't fire (no weapon/track)", 2)
		return
	end
	for _ = 1, 5 do
		pcall(function()
			MainRemote:FireServer("StompRemote", track, be, vh, true)
		end)
		task.wait(0.05)
	end
	Stats.remoteStomps += 5
	fluentNotify("Melee Snipe", "stomped " .. (victim :: Player).Name, 1.5)
end
_G.__DatHubHooks.meleeSnipe = meleeSnipe
end  -- end melee snipe do-block
---------------------------------------------------------------- multi-hit (pierce / ricochet)
-- After each shot we fire, queue N follow-up shots at the N nearest enemies
-- around the primary target. Server receives N signed shots back to back,
-- each landing on a different humanoid. Pierce Through and Ricochet are the
-- same mechanism the "direction" (line vs cone) is enforced by the pick.
do
local multiHitBusy = false
local function fireMultiHit(primaryTarget: Instance)
	if multiHitBusy or not Config.MultiHit then
		return
	end
	local character, humanoid = getRig(LocalPlayer)
	if not character or not humanoid then
		return
	end
	local tool = character:FindFirstChildOfClass("Tool")
	if not tool then
		return
	end
	multiHitBusy = true
	task.spawn(function()
		-- Collect candidates: enemies within MultiHitRadius of primary target,
		-- excluding the primary itself. Sort by distance ascending.
		local primaryPos = (primaryTarget :: any).Position
		local candidates: { { part: BasePart, dist: number } } = {}
		for _, p in Players:GetPlayers() do
			if p == LocalPlayer then
				continue
			end
			if isTeammate(p) and not Selected[p.Name] then
				continue
			end
			local pc, ph = getRig(p)
			if not pc or not ph or ph.Health <= 0 then
				continue
			end
			if bodyValue(pc, "Dead") == true then
				continue
			end
			local hitPart = pc:FindFirstChild("Head") or pc:FindFirstChild("HumanoidRootPart")
			if not hitPart or hitPart == primaryTarget then
				continue
			end
			local d = (hitPart.Position - primaryPos).Magnitude
			if d <= Config.MultiHitRadius then
				table.insert(candidates, { part = hitPart :: BasePart, dist = d })
			end
		end
		table.sort(candidates, function(a, b)
			return a.dist < b.dist
		end)
		-- Fire up to MultiHitCount follow-up shots, one per candidate, routed
		-- through the raycast hook via a temporary _G.__DatHubKillState.name swap
		-- so each shot's hit is forged on a different enemy.
		local count = math.min(#candidates, math.max(1, Config.MultiHitCount))
		if count == 0 then
			-- Diagnostic: tell the user WHY nothing happened. Most common cause
			-- is no enemies within MultiHitRadius of the primary target.
			if Config.MultiHitDebug then
				fluentNotify("Ricochet", "no candidates within " .. Config.MultiHitRadius .. " studs", 2)
			end
			multiHitBusy = false
			return
		end
		if Config.MultiHitDebug then
			fluentNotify("Ricochet", count .. " candidates, firing", 1.5)
		end
		local be = character:FindFirstChild("BodyEffects")
		for i = 1, count do
			local cand = candidates[i]
			-- Find the player owner of this part to set targetName
			local ownerName: string? = nil
			for _, p in Players:GetPlayers() do
				if p.Character and cand.part:IsDescendantOf(p.Character) then
					ownerName = p.Name
					break
				end
			end
			if not ownerName then
				continue
			end
			_G.__DatHubKillState.name = ownerName
			pcall(function()
				tool:SetAttribute("Cooldown", 0)
				tool:SetAttribute("ShotCooldownStarted", 0)
				local maxAmmo = tool:GetAttribute("MaxAmmo") or tool:GetAttribute("DefaultAmmo") or 999
				tool:SetAttribute("Ammo", maxAmmo)
				tool:SetAttribute("TempAmmo", maxAmmo)
				tool:SetAttribute("RealAmmo", maxAmmo)
				if be then
					local reload = be:FindFirstChild("Reload")
					if reload and reload:IsA("BoolValue") and reload.Value then
						reload.Value = false
					end
				end
				LocalPlayer:SetAttribute("DuelReload", false)
				tool:Activate()
			end)
			Stats.killAuraShots += 1
			-- Longer wait so OnShoot's internal pipeline fully completes before
			-- the next activate. 12ms was fighting the per-weapon cooldown.
			task.wait(0.03)
		end
		_G.__DatHubKillState.name = nil
		multiHitBusy = false
	end)
end
-- Hook into the raycast hit to trigger multi-hit after the primary shot lands.
_G.__DatHubHooks.fireMultiHit = fireMultiHit
end  -- end multi-hit do-block
---------------------------------------------------------------- auto-grab
-- TPs to a selected target (any range), fires the Grabbing remote with their
-- Humanoid (server-validated 8-stud check satisfied by the TP), TPs back,
-- then fires the release so the victim drops at your feet. By default only
-- grabs downed enemies; AutoGrabAlive flips it to grab alive ones too.
do
local lastGrabPerPlayer: { [Player]: number } = {}
local grabbingNow = false
local function pickGrabTarget(): (Player?, Model?, Humanoid?, BasePart?)
	-- Prefer a KO'd selected enemy; fall back to any selected enemy if
	-- AutoGrabAlive is on. Teammate filter respects Selected.
	local bestPlayer: Player? = nil
	local bestChar: Model? = nil
	local bestHum: Humanoid? = nil
	local bestRoot: BasePart? = nil
	for name in Selected do
		local player = Players:FindFirstChild(name)
		if not player or not player:IsA("Player") or player == LocalPlayer then
			continue
		end
		local other, otherHum, otherRoot = getRig(player)
		if not other or not otherHum or not otherRoot then
			continue
		end
		if otherHum.Health <= 0 or bodyValue(other, "Dead") == true then
			continue
		end
		-- Already in a grab constraint server rejects, skip.
		if other:FindFirstChild("GRABBING_CONSTRAINT") then
			continue
		end
		-- ForceField grants immunity, skip.
		if other:FindFirstChildOfClass("ForceField") then
			continue
		end
		local downed = bodyValue(other, "K.O") == true
		if not downed and not Config.AutoGrabAlive then
			continue
		end
		bestPlayer, bestChar, bestHum, bestRoot = player :: Player, other, otherHum, otherRoot
		if downed then
			break -- prefer downed targets immediately
		end
	end
	return bestPlayer, bestChar, bestHum, bestRoot
end
local function autoGrabOnce()
	if grabbingNow then
		return
	end
	local target, _targetChar, targetHum, targetRoot = pickGrabTarget()
	if not target or not targetHum or not targetRoot then
		return
	end
	-- Must not be hiding; grab needs the TP to actually move us.
	if Config.HideDesync then
		return
	end
	local myChar, myHum, myRoot = getRig(LocalPlayer)
	if not myChar or not myHum or myHum.Health <= 0 or not myRoot then
		return
	end
	-- Self-side gates the game's own CanUse enforces client-side. Server may
	-- replicate the same, so clear them before trying.
	local myBE = myChar:FindFirstChild("BodyEffects")
	if myBE then
		local attacking = myBE:FindFirstChild("Attacking")
		if attacking and attacking:IsA("ValueBase") and (attacking :: any).Value then
			return
		end
	end
	if bodyValue(myChar, "K.O") == true then
		return
	end
	if myChar:FindFirstChild("GRABBING_CONSTRAINT") then
		return
	end
	-- Cooldown per-victim so we don't rip the same body every frame.
	local now = os.clock()
	local delay = math.max(Config.AutoGrabDelayMs / 1000, 0.3)
	if now - (lastGrabPerPlayer[target] or 0) < delay then
		return
	end
	lastGrabPerPlayer[target] = now
	grabbingNow = true
	task.spawn(function()
		local home = myRoot.CFrame
		local homeVel = myRoot.AssemblyLinearVelocity
		-- TP right next to the target (6 studs behind their facing dir, under
		-- the 8-stud server gate). Facing-direction offset lands us behind them
		-- so they're grabbed from behind, matching normal play.
		local approach = targetRoot.CFrame
			* CFrame.new(0, 0, 3)
		pcall(function()
			myRoot.CFrame = approach
			myRoot.AssemblyLinearVelocity = Vector3.zero
		end)
		-- Wait a frame or two for the server to accept our new position before
		-- firing Grabbing too fast and the server sees us still at home and
		-- rejects on the 8-stud check.
		for _ = 1, 3 do
			RunService.Heartbeat:Wait()
			if not running or not Config.AutoGrab then
				grabbingNow = false
				return
			end
		end
		local ok, err = pcall(function()
			MainRemote:FireServer("Grabbing", targetHum)
		end)
		if not ok then
			warn("[dat_hub] grab remote: " .. tostring(err))
		end
		-- Wait for the GRABBING_CONSTRAINT to attach client-side before TPing
		-- back this is what drags the victim along to our feet.
		local attached = false
		for _ = 1, 20 do
			RunService.Heartbeat:Wait()
			if not running or not Config.AutoGrab then
				break
			end
			if myChar:FindFirstChild("GRABBING_CONSTRAINT") then
				attached = true
				break
			end
		end
		-- TP back to original position; constraint drags victim with us.
		pcall(function()
			myRoot.CFrame = home
			myRoot.AssemblyLinearVelocity = homeVel
		end)
		-- Let them arrive and settle for a moment before release so they
		-- actually land at our feet instead of floating.
		for _ = 1, 10 do
			RunService.Heartbeat:Wait()
			if not running or not Config.AutoGrab then
				break
			end
		end
		-- Release same remote, no arg.
		if attached then
			pcall(function()
				MainRemote:FireServer("Grabbing")
			end)
		end
		Stats.autoGrabs = (Stats.autoGrabs or 0) + 1
		grabbingNow = false
	end)
end
task.spawn(function()
	while running do
		if Config.AutoGrab then
			autoGrabOnce()
		end
		task.wait(0.1)
	end
end)
end  -- end auto-grab do-block
---------------------------------------------------------------- instant respawn
-- LocalPlayer:LoadCharacter() is server-only on modern Roblox, so we can't
-- just call it. The approach: when health drops below a small threshold (or
-- Died fires), we BreakJoints() on the character to force the server-side
-- death handler to trigger IMMEDIATELY (skips any downed timer). The game's
-- CharacterAutoLoads (default true) then respawns us. Combined with god mode,
-- a kill that does land puts you back in play in ~1-2s instead of 10+.
connect(LocalPlayer.CharacterAdded, function()
	if not Config.InstantRespawn then
		return
	end
	local humanoid = LocalPlayer.Character and LocalPlayer.Character:WaitForChild("Humanoid", 3)
	if not humanoid then
		return
	end
	humanoid.HealthChanged:Connect(function(h: number)
		if not Config.InstantRespawn or not running then
			return
		end
		if h <= 0 and humanoid.Parent then
			-- Force immediate respawn cycle. BreakJoints replicates to the
			-- server and triggers CharacterAutoLoads.
			pcall(function()
				LocalPlayer.Character:BreakJoints()
			end)
		end
	end)
	humanoid.Died:Connect(function()
		if not Config.InstantRespawn or not running then
			return
		end
		if humanoid.Parent then
			pcall(function()
				LocalPlayer.Character:BreakJoints()
			end)
		end
		-- Belt-and-suspenders: try LoadCharacter in case the executor supports
		-- it. On most it's a no-op from client side.
		pcall(function()
			LocalPlayer:LoadCharacter()
		end)
	end)
end)
-- Also fire for the current character if the user toggles it on after spawn.
task.spawn(function()
	local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.HealthChanged:Connect(function(h: number)
			if Config.InstantRespawn and h <= 0 and humanoid.Parent then
				pcall(function()
					LocalPlayer.Character:BreakJoints()
				end)
			end
		end)
	end
end)
---------------------------------------------------------------- spectate target
-- Camera.CameraSubject = selected player's Humanoid. Esc or toggle-off
-- returns the camera to self. Only one target spectated at a time picks the
-- first Selected player; if none, picks the AutoKillSelected target.
do
local originalCameraSubject: Instance? = nil
local spectateConn: RBXScriptConnection? = nil
-- Returns (Humanoid, Player) the humanoid to spectate and its owner.
-- Priority order:
-- 1. Alive selected players (humanoid.Health > 0, not K.O)
-- 2. Downed/K.O selected players (still has character)
-- 3. Any selected player whose character exists (just died, waiting respawn)
local function pickSpectateTarget(): (Humanoid?, Player?)
	local alive: { { hum: Humanoid, p: Player } } = {}
	local downed: { { hum: Humanoid, p: Player } } = {}
	local anyChar: { { hum: Humanoid, p: Player } } = {}
	for name in Selected do
		local player = Players:FindFirstChild(name)
		if player and player:IsA("Player") and player ~= LocalPlayer then
			local pc, hum = getRig(player :: Player)
			if hum and pc then
				local isDead = hum.Health <= 0 or bodyValue(pc, "Dead") == true
				local isKO = bodyValue(pc, "K.O") == true
				if not isDead and not isKO then
					table.insert(alive, { hum = hum, p = player :: Player })
				elseif not isDead then
					table.insert(downed, { hum = hum, p = player :: Player })
				else
					table.insert(anyChar, { hum = hum, p = player :: Player })
				end
			end
		end
	end
	for _, pool in { alive, downed, anyChar } do
		if #pool > 0 then
			return pool[1].hum, pool[1].p
		end
	end
	return nil, nil
end
local function startSpectate()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local target, targetPlayer = pickSpectateTarget()
	if not target then
		fluentNotify("Spectate", "No selected target to spectate", 3)
		Config.SpectateTarget = false
		if toggles.SpectateTarget then
			toggles.SpectateTarget:SetValue(false)
		end
		return
	end
	if originalCameraSubject == nil then
		originalCameraSubject = camera.CameraSubject
	end
	camera.CameraSubject = target
	-- Watch: every frame, re-check that the current target humanoid is still
	-- valid AND still the best pick. Respawn / death / K.O all trigger a
	-- re-pick so the camera follows wherever the fight is.
	if spectateConn then
		spectateConn:Disconnect()
	end
	spectateConn = RunService.Heartbeat:Connect(function()
		if not Config.SpectateTarget then
			return
		end
		-- Primary refresh: if the owning PLAYER is still selected and has a
		-- character, refresh to their CURRENT humanoid (handles respawn where
		-- old humanoid is destroyed and replaced).
		if targetPlayer and Selected[targetPlayer.Name] then
			local pc, hum = getRig(targetPlayer)
			if hum and pc then
				local isDead = hum.Health <= 0 or bodyValue(pc, "Dead") == true
				-- If the current humanoid is a stale reference OR a different
				-- humanoid now owns the character, repoint.
				if target ~= hum then
					target = hum
					camera.CameraSubject = hum
				elseif not target.Parent then
					-- Humanoid destroyed; wait for respawn by picking next
					local nextHum, nextPlayer = pickSpectateTarget()
					if nextHum then
						target = nextHum
						targetPlayer = nextPlayer
						camera.CameraSubject = nextHum
					end
				elseif isDead then
					-- Current target is dead with no respawn yet try to hop
					-- to a different ALIVE selected target.
					local nextHum, nextPlayer = pickSpectateTarget()
					if nextHum and nextHum ~= target then
						target = nextHum
						targetPlayer = nextPlayer
						camera.CameraSubject = nextHum
					end
				end
				return
			end
		end
		-- Fallback: owning player is gone or unselected hop to any valid pick.
		local nextHum, nextPlayer = pickSpectateTarget()
		if nextHum then
			target = nextHum
			targetPlayer = nextPlayer
			camera.CameraSubject = nextHum
		end
	end)
end
local function stopSpectate()
	if spectateConn then
		spectateConn:Disconnect()
		spectateConn = nil
	end
	local camera = workspace.CurrentCamera
	if camera and originalCameraSubject then
		pcall(function()
			camera.CameraSubject = originalCameraSubject
		end)
		originalCameraSubject = nil
	elseif camera then
		-- Fallback: point back at our own Humanoid.
		local _, hum = getRig(LocalPlayer)
		if hum then
			camera.CameraSubject = hum
		end
	end
end
onCleanup(stopSpectate)
-- Wire the forward-declared hooks the UI toggles reference. Everything above
-- is now defined; the UI handlers will call through these at click time.
local hooks = _G.__DatHubGodHooks
if hooks then
	hooks.setSpecStart(startSpectate)
	hooks.setSpecStop(stopSpectate)
end
end  -- end spectate do-block
---------------------------------------------------------------- remote control
-- Lets a named player drive your hub from THEIR chat. Any chat message from
-- a whitelisted controller that starts with "!" is parsed as a command and
-- executed on YOUR character. Handy for duels where a friend calls shots, or
-- for letting someone run plays for you.
--
-- Controllers are a set of player names in Config.Controllers. Only names in
-- this set can command. Commands are dispatched from TextChatService's
-- MessageReceived same channel the chat spy uses.
do
local controllerListLabel: any = nil
local function refreshControllerList()
	if not controllerListLabel then
		return
	end
	local names = {}
	for n in Config.Controllers do
		table.insert(names, " " .. n)
	end
	table.sort(names)
	local body = #names > 0 and table.concat(names, "\n") or "(none)"
	pcall(function()
		controllerListLabel:SetDesc(body)
	end)
end
-- Fuzzy player resolver: exact match DisplayName match prefix on Name
-- prefix on DisplayName. Case-insensitive.
local function resolvePlayer(query: string): Player?
	if not query or query == "" then
		return nil
	end
	local q = query:lower()
	-- Pass 1: exact Name
	for _, p in Players:GetPlayers() do
		if p.Name:lower() == q then
			return p
		end
	end
	-- Pass 2: exact DisplayName
	for _, p in Players:GetPlayers() do
		if p.DisplayName:lower() == q then
			return p
		end
	end
	-- Pass 3: prefix on Name
	for _, p in Players:GetPlayers() do
		if p.Name:lower():sub(1, #q) == q then
			return p
		end
	end
	-- Pass 4: prefix on DisplayName
	for _, p in Players:GetPlayers() do
		if p.DisplayName:lower():sub(1, #q) == q then
			return p
		end
	end
	-- Pass 5: substring on either
	for _, p in Players:GetPlayers() do
		if p.Name:lower():find(q, 1, true) or p.DisplayName:lower():find(q, 1, true) then
			return p
		end
	end
	return nil
end
-- Command handlers keyed by command name (lowercase, without `!`).
-- Each receives the raw argument string (everything after the command).
local remoteCommands: { [string]: (string) -> () } = {}
local function cmdNotify(label: string, body: string)
	fluentNotify("RC: " .. label, body, 3)
end
remoteCommands.help = function()
	cmdNotify("help", "snipe/kill, stomp, grab/bring, tp, loop, unloop, hide, unhide, die, respawn, spec, unspec, fly, armor, reset, list")
end
remoteCommands.list = function()
	local names = {}
	for _, p in Players:GetPlayers() do
		if p ~= LocalPlayer then
			table.insert(names, p.Name)
		end
	end
	cmdNotify("players", table.concat(names, ", "))
end
-- Force-equip DB if it's in the backpack but not held. Returns once the DB is
-- actually equipped (or the window times out). Used by snipe/kill before the
-- burst fires so we never shoot with a pistol/knife when DB is available.
local function ensureDBEquipped()
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
	if not character or not humanoid or not bp then
		return
	end
	local equipped = character:FindFirstChildOfClass("Tool")
	if equipped and equipped.Name == "[Double-Barrel SG]" then
		return
	end
	local db = bp:FindFirstChild("[Double-Barrel SG]")
	if not db then
		return
	end
	pcall(function()
		humanoid:EquipTool(db)
	end)
	-- Short wait for equip animation + script registration. Checks each frame
	-- so we return as soon as it lands, cap at 10 frames (~160ms).
	for _ = 1, 10 do
		RunService.Heartbeat:Wait()
		local e = character:FindFirstChildOfClass("Tool")
		if e and e.Name == "[Double-Barrel SG]" then
			return
		end
	end
end
remoteCommands.snipe = function(arg: string)
	local target = resolvePlayer(arg)
	if not target then
		cmdNotify("snipe", "no match for '" .. arg .. "'")
		return
	end
	table.clear(Selected)
	Selected[target.Name] = true
	syncSelection()
	ensureDBEquipped()
	if _G.__DatHubHooks and _G.__DatHubHooks.instantKill then
		_G.__DatHubHooks.instantKill()
	end
end
remoteCommands.kill = remoteCommands.snipe
remoteCommands.stomp = function(arg: string)
	local target = resolvePlayer(arg)
	if not target then
		cmdNotify("stomp", "no match for '" .. arg .. "'")
		return
	end
	table.clear(Selected)
	Selected[target.Name] = true
	syncSelection()
	if _G.__DatHubHooks and _G.__DatHubHooks.meleeSnipe then
		_G.__DatHubHooks.meleeSnipe()
	end
end
remoteCommands.grab = function(arg: string)
	local target = resolvePlayer(arg)
	if not target then
		cmdNotify("grab", "no match for '" .. arg .. "'")
		return
	end
	table.clear(Selected)
	Selected[target.Name] = true
	syncSelection()
	Config.AutoGrab = true
	if toggles.AutoGrab then
		toggles.AutoGrab:SetValue(true)
	end
end
remoteCommands.bring = remoteCommands.grab
remoteCommands.tp = function(arg: string)
	local target = resolvePlayer(arg)
	if not target then
		cmdNotify("tp", "no match for '" .. arg .. "'")
		return
	end
	local _, _, troot = getRig(target)
	local _, _, myroot = getRig(LocalPlayer)
	if troot and myroot then
		pcall(function()
			myroot.CFrame = troot.CFrame + Vector3.new(0, 0, 3)
		end)
	end
end
remoteCommands.goto = remoteCommands.tp
remoteCommands.loop = function(arg: string)
	local target = resolvePlayer(arg)
	if not target then
		cmdNotify("loop", "no match for '" .. arg .. "'")
		return
	end
	Selected[target.Name] = true
	syncSelection()
	Config.AutoKillSelected = true
	if toggles.AutoKillSelected then
		toggles.AutoKillSelected:SetValue(true)
	end
end
remoteCommands.unloop = function()
	Config.AutoKillSelected = false
	Config.KillAura = false
	if toggles.AutoKillSelected then
		toggles.AutoKillSelected:SetValue(false)
	end
	if toggles.KillAura then
		toggles.KillAura:SetValue(false)
	end
end
remoteCommands.stop = remoteCommands.unloop
remoteCommands.hide = function()
	Config.HideDesync = true
	if toggles.HideDesync then
		toggles.HideDesync:SetValue(true)
	end
end
remoteCommands.unhide = function()
	Config.HideDesync = false
	Config.HideDesyncExtreme = false
	if toggles.HideDesync then
		toggles.HideDesync:SetValue(false)
	end
	if toggles.HideDesyncExtreme then
		toggles.HideDesyncExtreme:SetValue(false)
	end
end
remoteCommands.die = function()
	if _G.__DatHubHooks and _G.__DatHubHooks.shootYourself then
		_G.__DatHubHooks.shootYourself()
	end
end
remoteCommands.respawn = remoteCommands.die
remoteCommands.spec = function(arg: string)
	local target = resolvePlayer(arg)
	if not target then
		cmdNotify("spec", "no match for '" .. arg .. "'")
		return
	end
	Selected[target.Name] = true
	syncSelection()
	Config.SpectateTarget = true
	if toggles.SpectateTarget then
		toggles.SpectateTarget:SetValue(true)
	end
end
remoteCommands.spectate = remoteCommands.spec
remoteCommands.unspec = function()
	Config.SpectateTarget = false
	if toggles.SpectateTarget then
		toggles.SpectateTarget:SetValue(false)
	end
end
remoteCommands.fly = function()
	Config.Fly = not Config.Fly
	if toggles.Fly then
		toggles.Fly:SetValue(Config.Fly)
	end
end
remoteCommands.armor = function()
	task.spawn(buyArmor)
end
remoteCommands.reset = function()
	-- Fire anti-stomp reset by flipping its toggle; the game-side reset logic
	-- already runs on the Heartbeat watchdog.
	Config.AntiStomp = true
	if toggles.AntiStomp then
		toggles.AntiStomp:SetValue(true)
	end
end
remoteCommands.panic = function()
	if _G.__DatHubHooks and _G.__DatHubHooks.panicOff then
		_G.__DatHubHooks.panicOff()
	end
end
-- Chat listener (parallel to chat spy)
connect(TextChatService.MessageReceived, function(msg: TextChatMessage)
	if not Config.RemoteControl then
		return
	end
	local text = msg.Text or ""
	if text:sub(1, 1) ~= "!" then
		return
	end
	-- Resolve sender
	local senderName: string? = nil
	if msg.TextSource then
		local p = Players:GetPlayerByUserId(msg.TextSource.UserId)
		if p then
			senderName = p.Name
		end
	end
	if not senderName or not Config.Controllers[senderName] then
		return
	end
	-- Parse: strip leading "!", split into command + rest
	local body = text:sub(2)
	local cmd, arg = body:match("^(%S+)%s*(.*)$")
	if not cmd then
		return
	end
	local handler = remoteCommands[cmd:lower()]
	if handler then
		fluentNotify("RC", "@" .. senderName .. " !" .. cmd .. (arg and arg ~= "" and " " .. arg or ""), 2.5)
		pcall(handler, arg or "")
	end
end)
---------------------------------------------------------------- remote tab UI (merged into same do-block as remote control to keep closures in scope)
section(Tabs.Remote, "Remote Control", "whitelisted players drive your hub via chat commands")
addToggle(Tabs.Remote, "RemoteControl", "Enable remote control (listen for commands)")
local controllerInput = Tabs.Remote:AddInput("RCName", {
	Title = "Controller player name",
	Default = "",
	Placeholder = "exact username",
})
Tabs.Remote:AddButton({
	Title = "+ Add controller",
	Callback = function()
		local raw = (controllerInput.Value :: any) or ""
		local trimmed = raw:gsub("^%s+", ""):gsub("%s+$", "")
		if trimmed == "" then
			return
		end
		-- Resolve via fuzzy match to the real Name if the player is in-server,
		-- else store the raw string so they're trusted when they join.
		local resolved = resolvePlayer(trimmed)
		local name = resolved and resolved.Name or trimmed
		Config.Controllers[name] = true
		refreshControllerList()
		fluentNotify("Added", "@" .. name .. " can now command you", 3)
	end,
})
Tabs.Remote:AddButton({
	Title = "- Remove controller",
	Callback = function()
		local raw = (controllerInput.Value :: any) or ""
		local trimmed = raw:gsub("^%s+", ""):gsub("%s+$", "")
		if trimmed == "" then
			return
		end
		-- Try exact first, then fuzzy
		if Config.Controllers[trimmed] then
			Config.Controllers[trimmed] = nil
			refreshControllerList()
			fluentNotify("Removed", "@" .. trimmed, 2)
			return
		end
		local resolved = resolvePlayer(trimmed)
		if resolved and Config.Controllers[resolved.Name] then
			Config.Controllers[resolved.Name] = nil
			refreshControllerList()
			fluentNotify("Removed", "@" .. resolved.Name, 2)
		end
	end,
})
Tabs.Remote:AddButton({
	Title = "Clear all controllers",
	Callback = function()
		table.clear(Config.Controllers)
		refreshControllerList()
		fluentNotify("Cleared", "no controllers remain", 2)
	end,
})
controllerListLabel = Tabs.Remote:AddParagraph({
	Title = "Current controllers",
	Content = "(none)",
})
refreshControllerList()

section(Tabs.Remote, "Custom Staff List", "players flagged here trigger mod-detect warnings")
local staffInput = Tabs.Remote:AddInput("StaffName", {
	Title = "Player name",
	Default = "",
	Placeholder = "exact username",
})
local staffListLabel: any = nil
local function refreshStaffList()
	if not staffListLabel then
		return
	end
	local names = {}
	for n in Config.CustomStaff do
		table.insert(names, " " .. n)
	end
	table.sort(names)
	local body = #names > 0 and table.concat(names, "\n") or "(none)"
	pcall(function()
		staffListLabel:SetDesc(body)
	end)
end
Tabs.Remote:AddButton({
	Title = "+ Mark as staff",
	Callback = function()
		local raw = (staffInput.Value :: any) or ""
		local trimmed = raw:gsub("^%s+", ""):gsub("%s+$", "")
		if trimmed == "" then
			return
		end
		local resolved = resolvePlayer(trimmed)
		local name = resolved and resolved.Name or trimmed
		Config.CustomStaff[name] = true
		refreshStaffList()
		-- Fire a detect-notify immediately if they're in server
		if resolved then
			notifiedMods[resolved] = nil
			scanForMod(resolved)
		end
		fluentNotify("Marked", "@" .. name .. " flagged as staff", 3)
	end,
})
Tabs.Remote:AddButton({
	Title = "- Unmark",
	Callback = function()
		local raw = (staffInput.Value :: any) or ""
		local trimmed = raw:gsub("^%s+", ""):gsub("%s+$", "")
		if trimmed == "" then
			return
		end
		if Config.CustomStaff[trimmed] then
			Config.CustomStaff[trimmed] = nil
		else
			local resolved = resolvePlayer(trimmed)
			if resolved and Config.CustomStaff[resolved.Name] then
				Config.CustomStaff[resolved.Name] = nil
			end
		end
		refreshStaffList()
		fluentNotify("Unmarked", "@" .. trimmed, 2)
	end,
})
staffListLabel = Tabs.Remote:AddParagraph({
	Title = "Flagged staff",
	Content = "(none)",
})
refreshStaffList()

Tabs.Remote:AddParagraph({
	Title = "Commands (controllers type in chat)",
	Content = table.concat({
		"!snipe <name> instant-kill burst",
		"!kill <name> alias for snipe",
		"!stomp <name> melee snipe (stomp from any range)",
		"!grab <name> auto-grab, drop at your feet",
		"!bring <name> alias for grab",
		"!tp <name> teleport to them",
		"!goto <name> alias for tp",
		"!loop <name> select + auto-kill loop",
		"!unloop / !stop stop auto-kill",
		"!hide / !unhide toggle hide-desync",
		"!spec <name> spectate",
		"!unspec stop spectate",
		"!fly toggle fly",
		"!armor force buy armor",
		"!reset anti-stomp reset",
		"!die / !respawn kill self",
		"!panic turn everything off",
		"!list list players",
		"!help show commands",
	}, "\n"),
})
end  -- end remote tab UI do-block
---------------------------------------------------------------- mod + chat connections (functions are defined earlier, right after Fluent loads)
for _, p in Players:GetPlayers() do
	scanForMod(p)
end
connect(Players.PlayerAdded, function(player)
	scanForMod(player)
end)
connect(Players.PlayerRemoving, function(player)
	notifiedMods[player] = nil
end)
connect(TextChatService.MessageReceived, function(msg: TextChatMessage)
	if not Config.ChatSpy then
		return
	end
	local text = msg.Text or ""
	local name = "???"
	if msg.TextSource then
		local p = Players:GetPlayerByUserId(msg.TextSource.UserId)
		name = p and p.Name or ("user " .. tostring(msg.TextSource.UserId))
	end
	local channel = msg.TextChannel and msg.TextChannel.Name or nil
	logChat(name, text, channel)
end)
connect(RunService.Heartbeat, function(dt: number)
	if Fluent.Unloaded then
		unload()
		return
	end
	local character, humanoid, root = getRig(LocalPlayer)
	if not character or not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	local camera = workspace.CurrentCamera
	local knocked = bodyValue(character, "K.O") == true
	local typing = UserInputService:GetFocusedTextBox() ~= nil

	if Config.Fly and not knocked then
		local direction = Vector3.zero
		if not typing then
			local horiz = humanoid.MoveDirection
			if IS_MOBILE then
				-- Mobile: joystick drives forward/strafe AND camera pitch
				-- controls vertical. Push joystick forward while looking
				-- down -> descends; forward + looking up -> climbs.
				-- Decompose the joystick's XZ world-direction onto the
				-- camera's flat forward + right vectors to get scalars,
				-- then apply those to the camera's FULL LookVector (with
				-- pitch) so the vertical component comes out of the look
				-- angle. Strafe stays horizontal.
				if horiz.Magnitude > 0 then
					local camF = camera.CFrame.LookVector
					local camFlat = Vector3.new(camF.X, 0, camF.Z)
					if camFlat.Magnitude > 0 then
						camFlat = camFlat.Unit
					end
					local fwdAmt = horiz:Dot(camFlat)
					local rightAmt = horiz:Dot(camera.CFrame.RightVector)
					direction = camF * fwdAmt + camera.CFrame.RightVector * rightAmt
				end
			else
				-- Desktop: joystick (if plugged in) or WASD for horizontal
				-- (humanoid.MoveDirection covers both). Space/LCtrl for
				-- explicit vertical since the desktop camera doesn't tilt
				-- the way mobile touch-camera does.
				local up = UserInputService:IsKeyDown(Enum.KeyCode.Space) and 1 or 0
				local down = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) and 1 or 0
				direction = horiz + Vector3.yAxis * (up - down)
			end
		end
		root.AssemblyLinearVelocity = Vector3.zero
		if direction.Magnitude > 0 then
			root.CFrame += direction.Unit * Config.FlySpeed * dt
		end
	elseif Config.Speed and not knocked and humanoid.MoveDirection.Magnitude > 0 then
		root.CFrame += humanoid.MoveDirection * Config.ExtraSpeed * dt
	end

	-- Anti-stomp triggers ONLY on a confirmed danger signal on a live character
	-- we have not already reset. forceReset carries the per-character + time
	-- guards, this check just avoids piling task.spawns every frame.
	if Config.AntiStomp and humanoid.Health > 0 and not alreadyReset[character] then
		local danger = knocked or humanoid.Health <= Config.AntiStompHealth
		if danger then
			task.spawn(forceReset)
		end
	end
end)
local function updateTrigger(character: Model)
	local tool = character:FindFirstChildOfClass("Tool")
	local cooldown = tool and tool:GetAttribute("Cooldown")
	local under = IS_MOBILE and X.centerTarget() or Mouse.Target
	local model = under and under:FindFirstAncestorOfClass("Model")
	local player = model and Players:GetPlayerFromCharacter(model)
	if not tool or type(cooldown) ~= "number" or not player or not isValidTarget(player) then
		hoverStart = nil
		return
	end
	local now = os.clock()
	hoverStart = hoverStart or now
	if now - (hoverStart :: number) >= Config.TriggerDelayMs / 1000 and now - lastShot > math.max(cooldown, 0.05) then
		lastShot = now
		X.click(tool)
	end
end
-- Hold-fire: force cooldown to zero, pin ammo attributes, clear Reload, and fire
-- at the configured rate (default 120 rps). The server reads Ammo and Reload from
-- the client; writing them back every tick gives no-reload with infinite shots.
local function updateHoldFire(character: Model)
	local tool = character:FindFirstChildOfClass("Tool")
	if not tool then
		return
	end
	pcall(function()
		tool:SetAttribute("Cooldown", 0)
		tool:SetAttribute("ShotCooldownStarted", 0)
		local maxAmmo = tool:GetAttribute("MaxAmmo") or tool:GetAttribute("DefaultAmmo") or 999
		tool:SetAttribute("Ammo", maxAmmo)
		tool:SetAttribute("TempAmmo", maxAmmo)
		tool:SetAttribute("RealAmmo", maxAmmo)
		tool:SetAttribute("ReloadingWeapon", nil)
		local be = character:FindFirstChild("BodyEffects")
		if be then
			local reload = be:FindFirstChild("Reload")
			if reload and reload:IsA("ValueBase") and (reload :: any).Value ~= false then
				(reload :: any).Value = false
			end
		end
		if LocalPlayer:GetAttribute("DuelReload") then
			LocalPlayer:SetAttribute("DuelReload", nil)
		end
	end)
	local rate = math.max(Config.HoldFireRate or 120, 1)
	local now = os.clock()
	if now - lastShot >= 1 / rate then
		lastShot = now
		pcall(function()
			tool:Activate()
		end)
	end
end
connect(UserInputService.InputBegan, function(input: InputObject, processed: boolean)
	if input.UserInputType == Enum.UserInputType.MouseButton1 and not processed then
		holdingFire = true
	end
end)
connect(UserInputService.InputEnded, function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		holdingFire = false
	end
end)
connect(UserInputService.WindowFocusReleased, function()
	holdingFire = false
end)
local function updateHud()
	local lines = {}
	table.insert(lines, "Target mode: " .. Config.TargetMode)
	local names = {}
	for name in Selected do
		local label = name
		local player = Players:FindFirstChild(name)
		if player and player:IsA("Player") then
			local character, humanoid = getRig(player)
			local status = if character and humanoid then statusOf(character, humanoid) else nil
			if status then
				label ..= " [" .. status .. "]"
			end
		end
		table.insert(names, label)
	end
	table.sort(names)
	if #names > 0 then
		table.insert(lines, string.format(" SELECTED (%d) ", #names))
	end
	for index, label in names do
		if index > 8 then
			table.insert(lines, " +" .. (#names - 8) .. " more")
			break
		end
		table.insert(lines, " " .. label)
	end
	if Config.SilentAim or Config.AimAssist then
		local _, player = findTarget(false)
		if player then
			local _, humanoid = getRig(player)
			table.insert(lines, string.format("Target: %s %d hp", player.Name, humanoid and humanoid.Health or 0))
		end
	end
	if Config.AutoStomp then
		table.insert(lines, string.format("Remote stomps: %d", Stats.remoteStomps))
	end
	if Config.KillAura or Config.AutoKillSelected then
		local _, p = findKillTarget()
		local tag = Config.AutoKillSelected and not Config.KillAura and "SELECTED" or "AURA"
		if p then
			table.insert(lines, string.format("[%s] %s shots %d", tag, p.Name, Stats.killAuraShots))
		else
			table.insert(lines, string.format("[%s] no target shots %d", tag, Stats.killAuraShots))
		end
	end
	hud.Text = table.concat(lines, "\n")
	hud.Visible = #lines > 0
	-- Chat spy on-screen log (independent of the Roblox chat window toggle).
	if Config.ChatSpy and #chatLog > 0 then
		local lines2 = { "=== CHAT SPY ===" }
		for i = math.min(#chatLog, CHAT_LOG_MAX), 1, -1 do
			table.insert(lines2, chatLog[i])
		end
		chatDraw.Text = table.concat(lines2, "\n")
		chatDraw.Visible = true
	else
		chatDraw.Visible = false
	end
end
local function renderFrame(dt: number)
	local camera = workspace.CurrentCamera
	local character, _, myRoot = getRig(LocalPlayer)

	for _, player in Players:GetPlayers() do
		if player ~= LocalPlayer then
			updateEsp(player, myRoot)
		end
	end
	-- HUD is text-only, rate-limit to ~15 Hz. The human eye doesn't need the
	-- "target HP" readout updating 60 times a second, and updateHud does a
	-- getRig + statusOf per selected target plus two findTarget calls.
	local nowHud = os.clock()
	if nowHud - _lastHudAt >= 0.066 then
		_lastHudAt = nowHud
		updateHud()
	end

	fovCircle.Visible = Config.ShowFov and (Config.SilentAim or Config.AimAssist)
	fovCircle.Position = X.aimPoint()
	fovCircle.Radius = Config.AimFovPixels

	local focused = X.isActive() and UserInputService:GetFocusedTextBox() == nil

	if Config.AimAssist and focused and (IS_MOBILE or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)) then
		local target = findTarget(true)
		if target then
			local screen = camera:WorldToViewportPoint(target.Position)
			local delta = Vector2.new(screen.X, screen.Y) - X.aimPoint()
			local alpha = 1 - math.exp(-dt * Config.AimRate)
			if X.api.mousemoverel and not IS_MOBILE then
				X.api.mousemoverel(delta.X * alpha, delta.Y * alpha)
			else
				-- no mouse function (phones, some PC executors): turn the camera instead
				camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(camera.CFrame.Position, target.Position), alpha)
			end
		end
	end

	if Config.TriggerBot and focused and character then
		updateTrigger(character)
	end

	if Config.HoldFire and holdingFire and focused and character then
		updateHoldFire(character)
	end
	-- Ammo/cooldown pin: even when HoldFire isn't actively auto-firing (not
	-- holding LMB), keep ammo + cooldown at max so manual clicks and Q-lock
	-- shots don't run out or get rate-limited. The game doesn't change ammo
	-- more than a few times per second, so running this at 60 Hz burns CPU
	-- for nothing. Rate-limit to 10 Hz (100 ms) which still beats every
	-- reload / cooldown write the game might do.
	if Config.HoldFire and focused and character and not holdingFire then
		local now = os.clock()
		if now - _lastHoldFireIdlePin >= 0.1 then
			_lastHoldFireIdlePin = now
			local tool = character:FindFirstChildOfClass("Tool")
			if tool then
				pcall(function()
					tool:SetAttribute("Cooldown", 0)
					tool:SetAttribute("ShotCooldownStarted", 0)
					local maxAmmo = tool:GetAttribute("MaxAmmo") or tool:GetAttribute("DefaultAmmo") or 999
					tool:SetAttribute("Ammo", maxAmmo)
					tool:SetAttribute("TempAmmo", maxAmmo)
					tool:SetAttribute("RealAmmo", maxAmmo)
					tool:SetAttribute("ReloadingWeapon", nil)
					local be = character:FindFirstChild("BodyEffects")
					if be then
						local reload = be:FindFirstChild("Reload")
						if reload and reload:IsA("ValueBase") and (reload :: any).Value ~= false then
							(reload :: any).Value = false
						end
					end
				end)
			end
		end
	end

	if Config.Fullbright then
		if not savedLighting then
			savedLighting = {
				Brightness = Lighting.Brightness,
				ClockTime = Lighting.ClockTime,
				FogEnd = Lighting.FogEnd,
				GlobalShadows = Lighting.GlobalShadows,
				Ambient = Lighting.Ambient,
			}
		end
		Lighting.Brightness = 2
		Lighting.ClockTime = 14
		Lighting.FogEnd = 100000
		Lighting.GlobalShadows = false
		Lighting.Ambient = Color3.fromRGB(180, 180, 180)
	else
		restoreLighting()
	end

	if Config.CameraFov then
		savedFov = savedFov or camera.FieldOfView
		camera.FieldOfView = Config.FieldOfView
	else
		restoreFov()
	end
end
local renderName = "DatHubRender"
RunService:BindToRenderStep(renderName, Enum.RenderPriority.Camera.Value + 1, function(dt: number)
	X.menuLow, X.menuHigh = Window:Bounds()
	local frameStart = os.clock()
	local ok, err = pcall(renderFrame, dt)
	X.prof.render += os.clock() - frameStart
	X.prof.frames += 1
	local low, high = X.menuLow, X.menuHigh
	if low then
		X.hideIfCovered(fovCircle, "Circle", low, high)
		X.hideIfCovered(hud, "Text", low, high)
		X.hideIfCovered(chatDraw, "Text", low, high)
	end
	if not ok then
		Stats.frameErrors += 1
		if Stats.frameErrors == 1 then
			warn("[dat_hub] frame: " .. tostring(err))
		end
	end
end)
onCleanup(function()
	RunService:UnbindFromRenderStep(renderName)
end)
-- Infinite jump: the old version only listened for JumpRequest, which fires
-- ONCE per space press. It also relied on the game's JumpPower, which DAT's
-- LocalHandler clamps to 0 in some states (low health, sprinting). The fix:
-- on JumpRequest AND while space is held down + airborne, apply a direct Y
-- velocity on the HRP. Bypasses JumpPower entirely.
local JUMP_VELOCITY = 50
local function doInfJump()
	local _, humanoid, root = getRig(LocalPlayer)
	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	-- Direct velocity bump consistent regardless of JumpPower
	root.AssemblyLinearVelocity = Vector3.new(
		root.AssemblyLinearVelocity.X,
		JUMP_VELOCITY,
		root.AssemblyLinearVelocity.Z
	)
	-- Also fire the state change so animations play
	pcall(function()
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end)
end
connect(UserInputService.JumpRequest, function()
	if Config.InfiniteJump then
		doInfJump()
	end
end)
-- Cross-platform jump detection via humanoid.Jumping. Fires on EVERY entry
-- into the Jumping state - Space, mobile tap-jump, gamepad A, keybind
-- remaps - which lets us extend a 300ms "wants jump" window the Heartbeat
-- loop reads below. Guarded against self-triggering: when doInfJump calls
-- ChangeState(Jumping), humanoid.Jumping fires again. We skip any fire
-- within 50ms of lastInfJumpAt so the loop doesn't runaway.
local lastInfJumpAt = 0
local wantsJumpUntil = 0
local function onJumping(active: boolean)
	if not active then return end
	if not Config.InfiniteJump then return end
	if os.clock() - lastInfJumpAt < 0.05 then return end
	wantsJumpUntil = os.clock() + 0.3
end
local function attachJumpingHook(character: Model)
	local hum = character:WaitForChild("Humanoid", 5)
	if hum then
		hum.Jumping:Connect(onJumping)
	end
end
if LocalPlayer.Character then
	task.spawn(attachJumpingHook, LocalPlayer.Character)
end
LocalPlayer.CharacterAdded:Connect(attachJumpingHook)
-- Heartbeat channel: re-fire doInfJump every 100ms while a jump is wanted.
-- Desktop hold-Space keeps IsKeyDown true; mobile / gamepad ride on the
-- wantsJumpUntil window set by humanoid.Jumping. Either source works.
connect(RunService.Heartbeat, function()
	if not Config.InfiniteJump then
		return
	end
	if UserInputService:GetFocusedTextBox() then
		return
	end
	local spaceDown = UserInputService:IsKeyDown(Enum.KeyCode.Space)
	local jumpRecent = os.clock() < wantsJumpUntil
	if not spaceDown and not jumpRecent then
		return
	end
	local now = os.clock()
	if now - lastInfJumpAt < 0.1 then
		return
	end
	lastInfJumpAt = now
	doInfJump()
end)
---------------------------------------------------------------- input
local function cycleTargetMode()
	local index = table.find(TARGET_MODES, Config.TargetMode) or 1
	setMode(TARGET_MODES[index % #TARGET_MODES + 1])
end
local function pickUnderMouse()
	local best: Player? = nil
	local bestDistance = 200
	for _, player in Players:GetPlayers() do
		local _, _, root = getRig(player)
		if player ~= LocalPlayer and root then
			local distance, onScreen = screenDistance(root)
			if onScreen and distance < bestDistance then
				best, bestDistance = player, distance
			end
		end
	end
	if not best then
		return
	end
	local name = best.Name
	if Config.TargetMode == "Everyone" then
		setMode("Single")
		selectOnly(name)
		return
	end
	if Selected[name] then
		Selected[name] = nil
		fluentNotify("TARGET DROPPED", best.DisplayName .. " (@" .. name .. ")", 3)
	else
		if Config.TargetMode == "Single" then
			table.clear(Selected)
		end
		Selected[name] = true
		fluentNotify("TARGET LOCKED", best.DisplayName .. " (@" .. name .. ")", 3)
	end
	syncSelection()
end
-- Mobile variant: picks the player closest to screen CENTER instead of
-- the last mouse position. Mobile users aim with the camera, so whoever
-- is centered is who they mean - tapping a mouse-position-based picker
-- after tapping a HUD button would just select the HUD button's spot.
pickCenter = function()
	local camera = workspace.CurrentCamera
	if not camera then return end
	local viewport = camera.ViewportSize
	local center = Vector2.new(viewport.X / 2, viewport.Y / 2)
	local best: Player? = nil
	local bestDistance = 300
	for _, player in Players:GetPlayers() do
		local _, _, root = getRig(player)
		if player ~= LocalPlayer and root then
			local screen, onScreen = camera:WorldToViewportPoint(root.Position)
			if onScreen then
				local dist = (Vector2.new(screen.X, screen.Y) - center).Magnitude
				if dist < bestDistance then
					best, bestDistance = player, dist
				end
			end
		end
	end
	if not best then
		fluentNotify("PICK", "no player near center of view", 3)
		return
	end
	local name = best.Name
	if Config.TargetMode == "Everyone" then
		setMode("Single")
		selectOnly(name)
		return
	end
	if Selected[name] then
		Selected[name] = nil
		fluentNotify("TARGET DROPPED", best.DisplayName .. " (@" .. name .. ")", 3)
	else
		if Config.TargetMode == "Single" then
			table.clear(Selected)
		end
		Selected[name] = true
		fluentNotify("TARGET LOCKED", best.DisplayName .. " (@" .. name .. ")", 3)
	end
	syncSelection()
end
local hotkeys: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.F1] = "Esp",
	[Enum.KeyCode.F2] = "SilentAim",
	[Enum.KeyCode.F3] = "AimAssist",
	[Enum.KeyCode.F4] = "TriggerBot",
	[Enum.KeyCode.F5] = "Speed",
	[Enum.KeyCode.F6] = "Noclip",
	[Enum.KeyCode.F7] = "Fly",
	[Enum.KeyCode.F8] = "AntiStomp",
	[Enum.KeyCode.F9] = "KillAura",
	[Enum.KeyCode.F10] = "AutoKillSelected",
	[Enum.KeyCode.F11] = "HideDesync",
}
connect(UserInputService.InputBegan, function(input: InputObject)
	if UserInputService:GetFocusedTextBox() then
		return
	end
	local field = hotkeys[input.KeyCode]
	if field then
		toggles[field]:SetValue(not Config[field])
	elseif input.KeyCode == Enum.KeyCode.Q then
		pickUnderMouse()
	elseif input.KeyCode == Enum.KeyCode.V then
		selectInCircle()
	elseif input.KeyCode == Enum.KeyCode.B then
		cycleTargetMode()
	elseif input.KeyCode == Enum.KeyCode.Home then
		task.spawn(buyArmor)
	elseif input.KeyCode == Enum.KeyCode.End then
		unload()
	end
end)
-------------------------------------------------- GODMODE SAFETY
-- When godmode is persistent, the server-side spawn shield is live. Three ways
-- the shield can break — all of them end with a fresh character that has no
-- shield applied. Close all three while godmode is on; do nothing when it's off.
--   1. Reset character (menu button, R key, /e reset) -> block ResetButtonCallback
--   2. Void fall -> auto-TP back to last safe position above FallenPartsDestroyHeight
--   3. Health reaching zero -> clamp back to MaxHealth, kick state out of Dead
task.defer(function()
	local StarterGui = game:GetService("StarterGui")
	-- Void threshold: TP back when character Y drops 20 studs above the game's
	-- FallenPartsDestroyHeight (which is the Y at which Roblox physically
	-- destroys dropped parts, usually a reliable marker of "below here = void").
	-- If destroyHeight is set weirdly (positive, or above -100), we skip the
	-- Y-based TP entirely to avoid false positives on normal play - the Died
	-- signal handler below still catches actual void deaths in that case.
	local function computeVoidY(): number
		local dh = workspace.FallenPartsDestroyHeight
		if dh > -100 then
			return -math.huge  -- disabled: never TPs on Y check
		end
		return dh + 20
	end
	local voidY = computeVoidY()
	workspace:GetPropertyChangedSignal("FallenPartsDestroyHeight"):Connect(function()
		voidY = computeVoidY()
	end)
	local lastVoidNotify = 0

	local lastSafePos: CFrame? = nil
	local resetBlocked = false

	local function applyResetBlock()
		pcall(function()
			StarterGui:SetCore("ResetButtonCallback", false)
		end)
		resetBlocked = true
	end

	-- Rescue TP: used by both the void heartbeat check AND the Dead-state
	-- recovery. Fires character back to last grounded position with zero
	-- velocity. If no safe position has been recorded yet (character just
	-- spawned and fell immediately), falls back to the character's current
	-- CFrame bumped up 50 studs so at least we're above the kill plane.
	local function rescueTP(char: Model, root: BasePart)
		local dest = lastSafePos
		if not dest then
			dest = root.CFrame + Vector3.new(0, 50, 0)
		end
		pcall(function()
			root.CFrame = dest
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
		end)
	end

	local function hookCharacter(char: Model?)
		if not char then return end
		if _G.__NosrGodmodePersistent then applyResetBlock() end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			pcall(function() hum.BreakJointsOnDeath = false end)
			hum.HealthChanged:Connect(function(h)
				if _G.__NosrGodmodePersistent and h < hum.MaxHealth * 0.5 then
					pcall(function() hum.Health = hum.MaxHealth end)
				end
			end)
			hum.StateChanged:Connect(function(_, newState)
				if _G.__NosrGodmodePersistent
					and newState == Enum.HumanoidStateType.Dead then
					-- TP back BEFORE resurrecting - otherwise resurrection
					-- happens mid-fall and we die again instantly.
					local rp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
					if rp then rescueTP(char, rp) end
					pcall(function()
						hum:ChangeState(Enum.HumanoidStateType.GettingUp)
						hum.Health = hum.MaxHealth
					end)
				end
			end)
			hum.Died:Connect(function()
				if _G.__NosrGodmodePersistent then
					local rp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
					if rp then rescueTP(char, rp) end
					pcall(function()
						hum:ChangeState(Enum.HumanoidStateType.GettingUp)
						hum.Health = hum.MaxHealth
					end)
				end
			end)
		end
		-- Seed lastSafePos with spawn location (only if clearly above void).
		task.spawn(function()
			local root = char:WaitForChild("HumanoidRootPart", 5)
			if root and _G.__NosrGodmodePersistent and root.Position.Y > voidY + 50 then
				lastSafePos = root.CFrame + Vector3.new(0, 3, 0)
			end
		end)
	end

	if LocalPlayer.Character then hookCharacter(LocalPlayer.Character) end
	LocalPlayer.CharacterAdded:Connect(hookCharacter)

	game:GetService("RunService").Heartbeat:Connect(function()
		if _G.__NosrGodmodePersistent then
			if not resetBlocked then applyResetBlock() end
			local char = LocalPlayer.Character
			if not char then return end
			local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not root or not hum then return end
			local y = root.Position.Y
			-- Save safe position ONLY when grounded (not mid-jump, not falling)
			-- AND when clearly above the void threshold.
			if hum.FloorMaterial ~= Enum.Material.Air and y > voidY + 30 then
				lastSafePos = root.CFrame
			end
			-- TP back if below the void threshold.
			if y < voidY then
				rescueTP(char, root)
				local now = tick()
				if now - lastVoidNotify > 3 then
					lastVoidNotify = now
					pcall(function()
						fluentNotify("Void catch", "TP back from Y=" .. math.floor(y) .. " (void at " .. math.floor(voidY) .. ")", 3)
					end)
				end
			end
		else
			if resetBlocked then
				pcall(function()
					StarterGui:SetCore("ResetButtonCallback", true)
				end)
				resetBlocked = false
				lastSafePos = nil
			end
		end
	end)
end)
-- floating buttons for touch screens (anyone can switch them on in Settings, then Appearance)
Window:AddQuick("Pick", function()
	if pickCenter then
		pickCenter()
	end
end)
Window:AddQuick("Mode", cycleTargetMode)
Window:AddQuick("Circle", selectInCircle)
Window:AddQuick("Fire", function()
	holdingFire = true
end, function()
	holdingFire = false
end)
Window:AddQuick("Panic", panicOff)
env.DatHub = {
	Config = Config,
	Selected = Selected,
	Stats = Stats,
	Toggles = toggles,
	Unload = unload,
	FindTarget = findTarget,
	CycleMode = cycleTargetMode,
	SelectAll = selectAllEnemies,
	Window = Window,
	X = X,
}
X.mark("ready")
print("[Nosr Script] loaded in " .. string.format("%.2f", os.clock() - X.t0) .. "s (" .. table.concat(X.marks, ", ") .. ") on " .. X.name)
