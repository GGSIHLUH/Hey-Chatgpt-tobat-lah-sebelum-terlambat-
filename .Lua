--[[
    NoPoon Hub | Blox Fruits | NO KEY
    UI : tema lautan (tab atas, panel fitur kiri, Status Server kanan)
    Farming NPC: melayang 10 stud di atas NPC dan terus mengikuti (ubah di Main > Configuration > Farm Distance)
    RightControl = buka/tutup UI
]]

repeat
	task.wait()
until game:IsLoaded()

-- stub atribut obfuscator (agar fungsi LPH_* tidak error)
function LPH_NO_VIRTUALIZE(f) return f end
function LPH_JIT_MAX(f) return f end
function LPH_JIT(f) return f end
function LPH_ENCNUM(n, ...) return n end
function LPH_ENCSTR(s, ...) return s end
function LPH_ENCFUNC(f, ...) return f end
function LPH_ENCBUF(b, ...) return b end
function LPH_ATTRIBUTES(...) end
function LPH_REWRITE(expr, ...) return expr end
function LPH_STACKALLOC(size, zeroOrOne) return {} end
function LPH_PRECHECK(...) end
function VM(...) end
function PRESET(...) end
function ENCRYPT(...) end
function OPTIMIZE(...) end
function ERROR_HANDLING(...) end
function TRANSFORM(...) end
NONE, OPAL, ONYX = 0, 1, 2
FAST, SECURE = 0, 1
CONTROL_FLOW, EXTRACT, INLINE, UNROLL, NO_UPVALUES, level = 0, 0, 0, 0, 0, 0

-- ==========================================================================
-- NoPoon UI Library  (tema lautan | layout: tab atas, panel fitur kiri, Status Server kanan)
-- API kompatibel dengan script lama: CreateWindow / CreateTab / AddSection / Toggle / Button / Dropdown / Textbox
-- ==========================================================================
local NoPoonLib = { Unloaded = false, _pending = {}, _ready = false, _conns = {} }

do
	local Players = game:GetService("Players")
	local TweenService = game:GetService("TweenService")
	local UserInputService = game:GetService("UserInputService")
	local RunService = game:GetService("RunService")
	local LP = Players.LocalPlayer

	local ICON_ID = 73146758999498   -- icon / logo
	local BG_ID = 132657873643515    -- background

	local C = {
		BG_TOP = Color3.fromRGB(3, 15, 30),
		BG_BOT = Color3.fromRGB(3, 56, 82),
		PANEL = Color3.fromRGB(6, 26, 44),
		DEEP = Color3.fromRGB(4, 20, 34),
		ROW = Color3.fromRGB(11, 42, 64),
		ROW_H = Color3.fromRGB(17, 62, 90),
		STROKE = Color3.fromRGB(24, 110, 150),
		ACC = Color3.fromRGB(0, 200, 230),
		ACC2 = Color3.fromRGB(30, 130, 255),
		TEXT = Color3.fromRGB(228, 246, 255),
		SUB = Color3.fromRGB(125, 170, 192),
		OFF = Color3.fromRGB(34, 62, 82),
		WHITE = Color3.fromRGB(255, 255, 255),
	}

	local function new(class, props, parent)
		local o = Instance.new(class)
		for k, v in pairs(props or {}) do o[k] = v end
		if parent then o.Parent = parent end
		return o
	end
	local function corner(o, r)
		return new("UICorner", { CornerRadius = UDim.new(0, r) }, o)
	end
	local function stroke(o, col, th, tr)
		return new("UIStroke", { Color = col or C.STROKE, Thickness = th or 1, Transparency = tr or 0,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	end
	local function tween(o, t, p)
		local tw = TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), p)
		tw:Play()
		return tw
	end
	local function label(parent, props)
		local d = { BackgroundTransparency = 1, TextColor3 = C.TEXT, Font = Enum.Font.GothamBold, TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, BorderSizePixel = 0 }
		for k, v in pairs(props) do d[k] = v end
		return new("TextLabel", d, parent)
	end
	local function randName(n)
		local chars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
		local t = table.create(n)
		for i = 1, n do
			local k = math.random(1, #chars)
			t[i] = chars:sub(k, k)
		end
		return table.concat(t)
	end
	local function safe(cb, ...)
		if type(cb) ~= "function" then return end
		local args = table.pack(...)
		task.spawn(function()
			local ok, err = pcall(cb, table.unpack(args, 1, args.n))
			if not ok then warn("[NoPoon Hub] " .. tostring(err)) end
		end)
	end
	-- callback awal dijalankan setelah semua UI selesai dibuat (Flush)
	local function initCall(f)
		if NoPoonLib._ready then
			task.spawn(f)
		else
			table.insert(NoPoonLib._pending, f)
		end
	end
	local function conn(c)
		table.insert(NoPoonLib._conns, c)
		return c
	end
	local function isPress(i)
		return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
	end
	local function isMove(i)
		return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch
	end

	function NoPoonLib:Flush()
		self._ready = true
		local list = self._pending
		self._pending = {}
		for _, f in ipairs(list) do
			task.spawn(function()
				local ok, err = pcall(f)
				if not ok then warn("[NoPoon Hub] init: " .. tostring(err)) end
			end)
		end
	end

	-- ================= NOTIFIKASI =================
	local toastHolder, logPush
	function NoPoonLib:SetNotification(t)
		t = type(t) == "table" and t or { tostring(t) }
		local title = tostring(t[1] or "NoPoon Hub")
		local sub = t[2] and tostring(t[2]) or ""
		local msg = tostring(t[3] or "")
		local dur = tonumber(t[4]) or 5
		local line = (sub ~= "" and (sub .. ": ") or "") .. msg
		if logPush then pcall(logPush, line) end
		if not toastHolder or not toastHolder.Parent then return end
		local f = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.PANEL,
			BorderSizePixel = 0 }, toastHolder)
		corner(f, 8)
		stroke(f, C.ACC, 1.2, 0.15)
		new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, f)
		new("UIListLayout", { Padding = UDim.new(0, 2) }, f)
		label(f, { Size = UDim2.new(1, 0, 0, 14), Text = title, TextColor3 = C.ACC, TextSize = 12, LayoutOrder = 1 })
		if line ~= "" then
			label(f, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = line, Font = Enum.Font.Gotham, TextSize = 11,
				TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 2 })
		end
		task.delay(dur, function()
			if f.Parent then f:Destroy() end
		end)
	end

	-- ================= ROW BUILDER =================
	local Section = {}
	Section.__index = Section
	local Tab = {}
	Tab.__index = Tab

	local function rowHeight(desc)
		return (desc ~= nil and desc ~= "") and 46 or 38
	end
	local function rowBase(sec, h)
		local r = new("Frame", { Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = C.ROW, BackgroundTransparency = 0.1,
			BorderSizePixel = 0, ClipsDescendants = true }, sec.Content)
		corner(r, 8)
		return r
	end
	local function titleDesc(r, name, desc, padRight, centered)
		local hasDesc = desc ~= nil and desc ~= ""
		local al = centered and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
		label(r, { Position = UDim2.fromOffset(12, hasDesc and 5 or 0), Size = UDim2.new(1, -(padRight + 12), 0, hasDesc and 18 or 38),
			Text = tostring(name), TextSize = 13, TextXAlignment = al, TextTruncate = Enum.TextTruncate.AtEnd })
		if hasDesc then
			label(r, { Position = UDim2.fromOffset(12, 23), Size = UDim2.new(1, -(padRight + 12), 0, 16), Text = tostring(desc),
				Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = C.SUB, TextXAlignment = al, TextTruncate = Enum.TextTruncate.AtEnd })
		end
	end
	local function hitButton(r)
		local b = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, r)
		b.MouseEnter:Connect(function() tween(r, 0.12, { BackgroundColor3 = C.ROW_H }) end)
		b.MouseLeave:Connect(function() tween(r, 0.12, { BackgroundColor3 = C.ROW }) end)
		return b
	end

	function Section:AddSeperator(t)
		local name = type(t) == "table" and (t[1] or t.Title) or t
		local f = new("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1 }, self.Content)
		label(f, { Size = UDim2.new(1, 0, 0, 18), Text = string.upper(tostring(name or "")), TextSize = 10, TextColor3 = C.ACC })
		new("Frame", { Position = UDim2.fromOffset(0, 20), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.STROKE, BackgroundTransparency = 0.5, BorderSizePixel = 0 }, f)
	end
	function Section:AddLine()
		new("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.STROKE, BackgroundTransparency = 0.55, BorderSizePixel = 0 }, self.Content)
	end

	function Section:AddParagraph(t)
		t = type(t) == "table" and t or { tostring(t) }
		local card = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.DEEP,
			BackgroundTransparency = 0.2, BorderSizePixel = 0 }, self.Content)
		corner(card, 8)
		stroke(card, C.STROKE, 1, 0.5)
		new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7) }, card)
		new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, card)
		local tl = label(card, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextColor3 = C.ACC, TextSize = 12,
			TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 1 })
		local cl = label(card, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Font = Enum.Font.Gotham, TextSize = 11,
			TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 2 })
		local obj = {}
		function obj:Set(v)
			v = type(v) == "table" and v or { tostring(v) }
			local title = v.Title or v[1] or ""
			local content = v.Content or v[2] or ""
			tl.Text = tostring(title)
			tl.Visible = tostring(title) ~= ""
			cl.Text = tostring(content)
			cl.Visible = tostring(content) ~= ""
		end
		obj:Set(t)
		return obj
	end

	function Section:AddToggle(name, desc, default, cb, state)
		local r = rowBase(self, rowHeight(desc))
		local hit = hitButton(r)
		titleDesc(r, name, desc, 50)
		local circ = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(26, 26),
			BackgroundColor3 = C.OFF, BorderSizePixel = 0 }, r)
		corner(circ, 13)
		stroke(circ, C.STROKE, 1.5)
		local dot = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(0, 0),
			BackgroundColor3 = C.WHITE, BorderSizePixel = 0 }, circ)
		corner(dot, 8)

		local saved = state and state[name]
		local cur
		if type(saved) == "boolean" then cur = saved else cur = (default == true) end
		local function paint(anim)
			local bg = cur and C.ACC or C.OFF
			local sz = cur and UDim2.fromOffset(12, 12) or UDim2.fromOffset(0, 0)
			if anim then
				tween(circ, 0.15, { BackgroundColor3 = bg })
				tween(dot, 0.15, { Size = sz })
			else
				circ.BackgroundColor3 = bg
				dot.Size = sz
			end
		end
		paint(false)

		local obj = {}
		function obj:GetValue() return cur end
		function obj:SetValue(v)
			v = not not v
			if v == cur then return end
			cur = v
			paint(true)
			safe(cb, cur)
		end
		hit.Activated:Connect(function()
			cur = not cur
			paint(true)
			safe(cb, cur)
		end)
		initCall(function() if type(cb) == "function" then cb(cur) end end)
		return obj
	end

	function Section:AddButton(name, desc, cb)
		local r = rowBase(self, rowHeight(desc))
		local hit = hitButton(r)
		titleDesc(r, name, desc, 12, true)
		hit.Activated:Connect(function()
			r.BackgroundColor3 = C.ACC2
			tween(r, 0.25, { BackgroundColor3 = C.ROW })
			safe(cb)
		end)
	end

	function Section:AddSlider(name, desc, min, max, default, cb)
		local r = rowBase(self, 58)
		label(r, { Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -90, 0, 18), Text = tostring(name), TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd })
		if desc ~= nil and desc ~= "" then
			label(r, { Position = UDim2.fromOffset(12, 21), Size = UDim2.new(1, -90, 0, 14), Text = tostring(desc), Font = Enum.Font.Gotham,
				TextSize = 10, TextColor3 = C.SUB, TextTruncate = Enum.TextTruncate.AtEnd })
		end
		local val = label(r, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 5), Size = UDim2.fromOffset(60, 18),
			TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.ACC })
		local track = new("Frame", { Position = UDim2.fromOffset(12, 43), Size = UDim2.new(1, -24, 0, 6), BackgroundColor3 = C.OFF, BorderSizePixel = 0 }, r)
		corner(track, 3)
		local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.ACC2, BorderSizePixel = 0 }, track)
		corner(fill, 3)
		local knob = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(14, 14),
			BackgroundColor3 = C.WHITE, BorderSizePixel = 0 }, track)
		corner(knob, 7)
		local hit = new("TextButton", { Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Text = "" }, r)

		local value = math.clamp(tonumber(default) or min, min, max)
		local function render()
			local f = (max > min) and ((value - min) / (max - min)) or 0
			fill.Size = UDim2.fromScale(f, 1)
			knob.Position = UDim2.fromScale(f, 0.5)
			val.Text = tostring(value)
		end
		render()
		local function setFrom(x)
			local w = track.AbsoluteSize.X
			if w <= 0 then return end
			local f = math.clamp((x - track.AbsolutePosition.X) / w, 0, 1)
			local v = math.floor(min + f * (max - min) + 0.5)
			if v ~= value then
				value = v
				render()
				safe(cb, value)
			end
		end
		local dragging = false
		hit.InputBegan:Connect(function(i)
			if isPress(i) then
				dragging = true
				setFrom(i.Position.X)
			end
		end)
		conn(UserInputService.InputChanged:Connect(function(i)
			if dragging and isMove(i) then setFrom(i.Position.X) end
		end))
		conn(UserInputService.InputEnded:Connect(function(i)
			if isPress(i) then dragging = false end
		end))
		initCall(function() if type(cb) == "function" then cb(value) end end)
		local obj = {}
		function obj:GetValue() return value end
		return obj
	end

	function Section:AddTextbox(name, desc, default, cb, state)
		local r = rowBase(self, rowHeight(desc))
		titleDesc(r, name, desc, 150)
		local boxBg = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(130, 26),
			BackgroundColor3 = C.DEEP, BorderSizePixel = 0 }, r)
		corner(boxBg, 6)
		stroke(boxBg, C.STROKE, 1)
		local tb = new("TextBox", { Size = UDim2.new(1, -12, 1, 0), Position = UDim2.fromOffset(6, 0), BackgroundTransparency = 1, Text = "",
			PlaceholderText = "...", PlaceholderColor3 = C.SUB, TextColor3 = C.TEXT, Font = Enum.Font.Gotham, TextSize = 11, ClearTextOnFocus = false,
			TextXAlignment = Enum.TextXAlignment.Left }, boxBg)
		if type(default) == "string" and default ~= "Save" then tb.Text = default end
		tb.FocusLost:Connect(function()
			safe(cb, tb.Text)
		end)
		local obj = {}
		function obj:SetValue(v) tb.Text = tostring(v) end
		function obj:GetValue() return tb.Text end
		return obj
	end

	function Section:AddDropdown(name, desc, multi, options, defaults, cb, state)
		options = type(options) == "table" and options or {}
		local HEAD = rowHeight(desc)
		local r = rowBase(self, HEAD)
		titleDesc(r, name, desc, 150)

		local box = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, (HEAD - 26) / 2), Size = UDim2.fromOffset(132, 26),
			BackgroundColor3 = C.DEEP, BorderSizePixel = 0, Text = "", AutoButtonColor = false }, r)
		corner(box, 6)
		stroke(box, C.STROKE, 1)
		local boxLbl = label(box, { Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -26, 1, 0), Font = Enum.Font.Gotham, TextSize = 11,
			TextTruncate = Enum.TextTruncate.AtEnd, Text = "" })
		local arrow = label(box, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(14, 14),
			Text = "v", TextSize = 10, TextColor3 = C.ACC, TextXAlignment = Enum.TextXAlignment.Center })

		local listFrame = new("ScrollingFrame", { Position = UDim2.fromOffset(8, HEAD + 2), Size = UDim2.new(1, -16, 0, 0), BackgroundTransparency = 1,
			BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = C.ACC, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Visible = false }, r)
		new("UIListLayout", { Padding = UDim.new(0, 3) }, listFrame)

		local selected = nil          -- single
		local set = {}                -- multi
		local opened = false
		local optBtns = {}
		local function listHeight() return math.min(#options * 27, 162) end

		local function visual()
			if multi then
				local picked = {}
				for _, o in ipairs(options) do
					if set[o] then picked[#picked + 1] = o end
				end
				boxLbl.Text = (#picked == 0) and "None" or (#picked <= 2 and table.concat(picked, ", ") or (#picked .. " selected"))
			else
				boxLbl.Text = (selected ~= nil and selected ~= "") and tostring(selected) or "Select..."
			end
			for o, b in pairs(optBtns) do
				local on = multi and set[o] or (not multi and selected == o)
				b.BackgroundColor3 = on and C.ACC2 or C.ROW_H
			end
		end
		local function resize()
			tween(r, 0.15, { Size = UDim2.new(1, 0, 0, opened and (HEAD + 10 + listHeight()) or HEAD) })
			listFrame.Size = UDim2.new(1, -16, 0, listHeight())
		end
		local function getList()
			local out = {}
			for _, o in ipairs(options) do
				if set[o] then out[#out + 1] = o end
			end
			return out
		end
		local function build()
			for _, b in pairs(optBtns) do b:Destroy() end
			optBtns = {}
			for i, o in ipairs(options) do
				local b = new("TextButton", { Size = UDim2.new(1, -6, 0, 24), BackgroundColor3 = C.ROW_H, BorderSizePixel = 0, Text = tostring(o),
					TextColor3 = C.TEXT, Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
					LayoutOrder = i }, listFrame)
				corner(b, 5)
				new("UIPadding", { PaddingLeft = UDim.new(0, 10) }, b)
				optBtns[o] = b
				b.Activated:Connect(function()
					if multi then
						set[o] = not set[o] or nil
						visual()
						safe(cb, getList())
					else
						selected = o
						visual()
						opened = false
						arrow.Rotation = 0
						resize()
						listFrame.Visible = false
						safe(cb, o)
					end
				end)
			end
			visual()
			if opened then resize() end
		end
		local function applyDefaults(d)
			selected = nil
			set = {}
			if type(d) ~= "table" then return end
			if multi then
				for _, v in ipairs(d) do set[v] = true end
			else
				local v = d[1]
				if v ~= nil and v ~= "" then selected = v end
			end
		end

		box.Activated:Connect(function()
			opened = not opened
			arrow.Rotation = opened and 180 or 0
			if opened then listFrame.Visible = true end
			resize()
			if not opened then
				task.delay(0.16, function()
					if not opened and listFrame.Parent then listFrame.Visible = false end
				end)
			end
		end)

		-- nilai awal
		local d = defaults
		if type(d) ~= "table" then
			local s = state and state[name]
			if multi then
				d = type(s) == "table" and s or {}
			else
				d = (type(s) == "string") and { s } or {}
			end
		end
		applyDefaults(d)
		build()
		initCall(function()
			if type(cb) ~= "function" then return end
			if multi then
				cb(getList())
			elseif selected ~= nil then
				cb(selected)
			end
		end)

		local obj = {}
		function obj:Clear()
			options = {}
			applyDefaults(nil)
			build()
		end
		function obj:Refresh(list, defs)
			options = type(list) == "table" and list or {}
			applyDefaults(defs)
			build()
		end
		function obj:SetValue(v)
			if multi then
				set = {}
				for _, x in ipairs(type(v) == "table" and v or {}) do set[x] = true end
			else
				selected = v
			end
			visual()
			safe(cb, multi and getList() or selected)
		end
		function obj:GetValue() return multi and getList() or selected end
		return obj
	end

	-- helper yang dipakai script (result2:Toggle(section, ...))
	NoPoonLib.Helpers = {
		state = {},
		SetTable = function(self, t) self.state = t end,
		Toggle = function(self, sec, name, desc, default, cb) return sec:AddToggle(name, desc, default, cb, self.state) end,
		Button = function(self, sec, name, desc, cb) return sec:AddButton(name, desc, cb) end,
		Dropdown = function(self, sec, name, desc, multi, options, defaults, cb) return sec:AddDropdown(name, desc, multi, options, defaults, cb, self.state) end,
		Textbox = function(self, sec, name, desc, default, cb) return sec:AddTextbox(name, desc, default, cb, self.state) end,
		Slider = function(self, sec, name, desc, min, max, default, cb) return sec:AddSlider(name, desc, min, max, default, cb) end,
	}

	-- ================= TAB & SECTION =================
	function Tab:AddSection(name, open)
		local frame = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.PANEL,
			BackgroundTransparency = 0.3, BorderSizePixel = 0, LayoutOrder = self._order }, self.Page)
		self._order += 1
		corner(frame, 8)
		stroke(frame, C.STROKE, 1, 0.4)
		new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, frame)
		new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8) }, frame)

		local header = new("TextButton", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, LayoutOrder = 1 }, frame)
		label(header, { Size = UDim2.new(1, -24, 1, 0), Text = tostring(name), TextSize = 13, TextColor3 = C.ACC })
		local chev = label(header, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(18, 18), Text = "v",
			TextSize = 11, TextColor3 = C.ACC, TextXAlignment = Enum.TextXAlignment.Center })

		local content = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2 }, frame)
		new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, content)

		local isOpen = (open ~= false)
		local function paint()
			content.Visible = isOpen
			chev.Rotation = isOpen and 0 or -90
		end
		paint()
		header.Activated:Connect(function()
			isOpen = not isOpen
			paint()
		end)
		return setmetatable({ Content = content, Frame = frame }, Section)
	end

	-- ================= WINDOW =================
	function NoPoonLib:CreateWindow(cfg)
		cfg = cfg or {}
		local W, H = 620, 350

		local gui = new("ScreenGui", { Name = randName(14), ResetOnSpawn = false, DisplayOrder = 999, IgnoreGuiInset = true,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
		do
			local ok = pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
			if not ok or not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end
		end
		self.Gui = gui

		local holder = new("Frame", { Name = "Holder", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1 }, gui)
		local uiScale = new("UIScale", { Scale = 1 }, holder)
		local function fit()
			local cam = workspace.CurrentCamera
			if not cam then return end
			local vp = cam.ViewportSize
			uiScale.Scale = math.clamp(math.min(vp.X * 0.94 / W, vp.Y * 0.92 / H, 1.2), 0.45, 1.2)
		end
		fit()
		if workspace.CurrentCamera then
			conn(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit))
		end

		local win = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.WHITE, BorderSizePixel = 0, ClipsDescendants = true }, holder)
		corner(win, 12)
		stroke(win, C.ACC2, 1.5, 0.2)
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.BG_TOP, C.BG_BOT) }, win)

		-- background gambar + ombak
		new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "rbxassetid://" .. BG_ID, ImageTransparency = 0.8,
			ScaleType = Enum.ScaleType.Crop, ZIndex = 0 }, win)
		for i = 1, 3 do
			local wv = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(W / 2 + (i - 2) * 90, H - 46 + i * 10),
				Size = UDim2.fromOffset(W * 1.3, 70), BackgroundColor3 = C.ACC, BackgroundTransparency = 0.86 + i * 0.03, BorderSizePixel = 0,
				Rotation = (i - 2) * 3, ZIndex = 0 }, win)
			corner(wv, 35)
		end

		-- top bar
		local top = new("Frame", { Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, Active = true }, win)
		new("ImageLabel", { Position = UDim2.fromOffset(16, 11), Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1,
			Image = "rbxassetid://" .. ICON_ID, ScaleType = Enum.ScaleType.Fit }, top)
		local tabBar = new("Frame", { Position = UDim2.fromOffset(62, 10), Size = UDim2.new(1, -62 - 84, 0, 36), BackgroundColor3 = C.PANEL,
			BackgroundTransparency = 0.2, BorderSizePixel = 0 }, top)
		corner(tabBar, 8)
		stroke(tabBar, C.STROKE, 1, 0.5)
		local tabScroll = new("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X }, tabBar)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder }, tabScroll)
		new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, tabScroll)

		-- tombol window
		local minBtn = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -46, 0, 14), Size = UDim2.fromOffset(28, 28),
			BackgroundColor3 = C.PANEL, BackgroundTransparency = 0.2, Text = "", AutoButtonColor = false }, top)
		corner(minBtn, 8)
		new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 3), Size = UDim2.fromOffset(12, 2), BackgroundColor3 = C.TEXT, BorderSizePixel = 0 }, minBtn)
		local closeBtn = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 14), Size = UDim2.fromOffset(28, 28),
			BackgroundColor3 = Color3.fromRGB(170, 40, 60), BackgroundTransparency = 0.25, Text = "", AutoButtonColor = false }, top)
		corner(closeBtn, 8)
		for _, rot in ipairs({ 45, -45 }) do
			new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(14, 2), Rotation = rot,
				BackgroundColor3 = C.WHITE, BorderSizePixel = 0 }, closeBtn)
		end

		-- body
		local bodyY, bodyH = 60, H - 70
		local leftW = 378
		local rightW = W - 24 - leftW - 10

		local left = new("Frame", { Position = UDim2.fromOffset(12, bodyY), Size = UDim2.fromOffset(leftW, bodyH), BackgroundColor3 = C.PANEL,
			BackgroundTransparency = 0.25, BorderSizePixel = 0 }, win)
		corner(left, 8)
		stroke(left, C.STROKE, 1, 0.45)
		local leftTitle = label(left, { Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -28, 0, 20), Text = "NoPoon Hub", TextSize = 13 })
		new("Frame", { Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -24, 0, 1), BackgroundColor3 = C.STROKE, BackgroundTransparency = 0.4, BorderSizePixel = 0 }, left)
		local pagesHolder = new("Frame", { Position = UDim2.fromOffset(6, 36), Size = UDim2.new(1, -12, 1, -42), BackgroundTransparency = 1, ClipsDescendants = true }, left)

		local right = new("Frame", { Position = UDim2.fromOffset(12 + leftW + 10, bodyY), Size = UDim2.fromOffset(rightW, bodyH), BackgroundColor3 = C.PANEL,
			BackgroundTransparency = 0.25, BorderSizePixel = 0 }, win)
		corner(right, 8)
		stroke(right, C.STROKE, 1, 0.45)
		label(right, { Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 20), Text = "Status Server", TextSize = 13, TextXAlignment = Enum.TextXAlignment.Center })
		new("Frame", { Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -24, 0, 1), BackgroundColor3 = C.STROKE, BackgroundTransparency = 0.4, BorderSizePixel = 0 }, right)

		-- baris status
		local statVals = {}
		local statNames = { "Players", "Ping", "FPS", "World", "Uptime", "Server Age" }
		for i, n in ipairs(statNames) do
			local y = 38 + (i - 1) * 22
			label(right, { Position = UDim2.fromOffset(14, y), Size = UDim2.fromOffset(80, 20), Text = n, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = C.SUB })
			statVals[n] = label(right, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, y), Size = UDim2.new(1, -100, 0, 20), Text = "-",
				TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.ACC })
		end
		local logY = 38 + #statNames * 22 + 6
		new("Frame", { Position = UDim2.fromOffset(12, logY), Size = UDim2.new(1, -24, 0, 1), BackgroundColor3 = C.STROKE, BackgroundTransparency = 0.5, BorderSizePixel = 0 }, right)
		label(right, { Position = UDim2.fromOffset(14, logY + 4), Size = UDim2.new(1, -28, 0, 18), Text = "Log", TextSize = 11, TextColor3 = C.ACC })
		local logScroll = new("ScrollingFrame", { Position = UDim2.fromOffset(8, logY + 24), Size = UDim2.new(1, -16, 1, -(logY + 30)), BackgroundTransparency = 1,
			BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = C.ACC, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, right)
		new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, logScroll)
		local logN = 0
		logPush = function(text)
			logN += 1
			label(logScroll, { Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = os.date("%H:%M") .. "  " .. tostring(text),
				Font = Enum.Font.Gotham, TextSize = 10, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = C.TEXT, LayoutOrder = -logN })
			local kids = {}
			for _, k in ipairs(logScroll:GetChildren()) do
				if k:IsA("TextLabel") then kids[#kids + 1] = k end
			end
			if #kids > 12 then
				table.sort(kids, function(a, b) return a.LayoutOrder > b.LayoutOrder end)
				kids[1]:Destroy()
			end
		end

		-- toast (kanan atas layar)
		toastHolder = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12), Size = UDim2.fromOffset(250, 0),
			AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 80 }, gui)
		new("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }, toastHolder)

		-- update status server
		do
			local frames, t0 = 0, os.clock()
			conn(RunService.RenderStepped:Connect(function() frames += 1 end))
			local started = os.time()
			local placeId = game.PlaceId
			local world = (placeId == 2753915549 or placeId == 85211729168715) and "First Sea"
				or (placeId == 4442272183 or placeId == 79091703265657) and "Second Sea"
				or (placeId == 7449423635 or placeId == 100117331123089) and "Third Sea" or "Unknown"
			local function fmt(s)
				return string.format("%02d:%02d:%02d", s // 3600, (s // 60) % 60, s % 60)
			end
			task.spawn(function()
				while not NoPoonLib.Unloaded and gui.Parent do
					local now = os.clock()
					local fps = math.floor(frames / math.max(now - t0, 0.001) + 0.5)
					frames, t0 = 0, now
					local ping = "-"
					pcall(function()
						ping = tostring(math.floor(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5)) .. " ms"
					end)
					statVals["Players"].Text = #Players:GetPlayers() .. "/" .. Players.MaxPlayers
					statVals["Ping"].Text = ping
					statVals["FPS"].Text = tostring(fps)
					statVals["World"].Text = world
					statVals["Uptime"].Text = fmt(os.time() - started)
					statVals["Server Age"].Text = fmt(math.floor(workspace.DistributedGameTime))
					task.wait(1)
				end
			end)
		end

		-- window object
		local window = { _tabs = {}, _n = 0 }
		local current
		local function selectTab(t)
			current = t
			for _, o in ipairs(window._tabs) do
				local on = (o == t)
				o.Page.Visible = on
				tween(o.Btn, 0.15, { BackgroundColor3 = on and C.ACC2 or C.ROW })
				o.Btn.TextColor3 = on and C.WHITE or C.SUB
			end
			leftTitle.Text = "NoPoon Hub  |  " .. t.Name
		end

		function window:CreateTab(c)
			c = c or {}
			self._n += 1
			local btn = new("TextButton", { Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.ROW, Text = tostring(c.Name),
				TextColor3 = C.SUB, Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false, LayoutOrder = self._n }, tabScroll)
			corner(btn, 6)
			new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, btn)
			local page = new("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
				ScrollBarImageColor3 = C.ACC, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false }, pagesHolder)
			new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, page)
			new("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8) }, page)
			local tab = setmetatable({ Name = tostring(c.Name), Page = page, Btn = btn, _order = 1 }, Tab)
			table.insert(self._tabs, tab)
			btn.Activated:Connect(function() selectTab(tab) end)
			if not current then selectTab(tab) end
			return tab
		end

		-- drag window
		do
			local dragging, sm, sp
			top.InputBegan:Connect(function(i)
				if isPress(i) then dragging, sm, sp = true, i.Position, holder.Position end
			end)
			conn(UserInputService.InputChanged:Connect(function(i)
				if dragging and isMove(i) then
					local d = i.Position - sm
					holder.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
				end
			end))
			conn(UserInputService.InputEnded:Connect(function(i)
				if isPress(i) then dragging = false end
			end))
		end

		-- icon melayang (buka / tutup UI)
		local icon = new("ImageButton", { Name = "FloatIcon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(48, 48),
			BackgroundColor3 = C.PANEL, Image = "rbxassetid://" .. ICON_ID, ScaleType = Enum.ScaleType.Fit, AutoButtonColor = false, ZIndex = 60 }, gui)
		corner(icon, 10)
		stroke(icon, C.ACC2, 2)
		new("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) }, icon)
		do
			local dragging, moved, sm, sp
			icon.InputBegan:Connect(function(i)
				if isPress(i) then dragging, moved, sm, sp = true, false, i.Position, icon.Position end
			end)
			conn(UserInputService.InputChanged:Connect(function(i)
				if dragging and isMove(i) then
					local d = i.Position - sm
					if d.Magnitude > 6 then moved = true end
					if moved then icon.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y) end
				end
			end))
			conn(UserInputService.InputEnded:Connect(function(i)
				if dragging and isPress(i) then
					dragging = false
					if not moved then holder.Visible = not holder.Visible end
				end
			end))
		end
		minBtn.Activated:Connect(function() holder.Visible = false end)
		conn(UserInputService.InputBegan:Connect(function(i)
			if i.KeyCode == Enum.KeyCode.RightControl and not UserInputService:GetFocusedTextBox() then
				holder.Visible = not holder.Visible
			end
		end))

		local function unload()
			NoPoonLib.Unloaded = true
			for _, c2 in ipairs(NoPoonLib._conns) do pcall(function() c2:Disconnect() end) end
			pcall(function() gui:Destroy() end)
		end
		closeBtn.Activated:Connect(unload)
		self.Unload = unload

		return window
	end
end

local function fn2()
	local now = tick()
	local v9 = NoPoonLib
	local result2 = NoPoonLib.Helpers

	local v10 = v9:CreateWindow({ Title = "NoPoon Hub | Blox Fruits | No Key" })

	local tbl3 = { __tabs = {}, __lock = false }

	local function fn4(...)
		local tbl4 = {}

		for i, v11 in ipairs({ ... }) do
			if type(v11) == "table" and #v11 >= 2 then
				local v12 = v10:CreateTab({ Name = v11[1], Icon = "rbxassetid://" .. tostring(v11[2]) })
				tbl4[i] = v12
				tbl3.__tabs[v11[1]] = v12
			end
		end

		return table.unpack(tbl4)
	end

	local v11, v12, v13, v14, v15, v16, v17, v18 = fn4({ "Home", "10734942198" }, { "Main", "10723407389" }, { "Automatically", "10734923549" }, { "Sea Event", "16175025368" }, { "Teleport", "10734910680" }, { "Shop", "10734952273" }, { "Misc", "11447063791" }, { "Settings", "10734950309" })

	local tbl4 = {
		__spawn = task.spawn,
		__isLoaded = false,
		__unloadRequested = false,
		__locks = {},
		__timers = {},
		__hooks = {},
	}

	local function fn5(arg)
		return ({ [arg] = game:GetService(arg) })[arg]
	end

	local tbl5 = {
		Players = fn5("Players"),
		ReplicatedStorage = fn5("ReplicatedStorage"),
		HttpService = fn5("HttpService"),
		UserInputService = fn5("UserInputService"),
		Workspace = fn5("Workspace"),
		VirtualInputManager = fn5("VirtualInputManager"),
		TweenService = fn5("TweenService"),
		RunService = fn5("RunService"),
		Lighting = fn5("Lighting"),
		CollectionService = fn5("CollectionService"),
		TeleportService = fn5("TeleportService"),
	}

	local localPlayer = tbl5.Players.LocalPlayer
	local playerGui = localPlayer.PlayerGui

	local tbl6 = {
		Enemies = tbl5.Workspace:FindFirstChild("Enemies"),
		Characters = tbl5.Workspace:FindFirstChild("Characters"),
		Map = tbl5.Workspace:FindFirstChild("Map"),
		WorldOrigin = tbl5.Workspace:FindFirstChild("_WorldOrigin"),
		Remotes = tbl5.ReplicatedStorage:FindFirstChild("Remotes"),
		CommF_ = nil,
		Modules = tbl5.ReplicatedStorage:FindFirstChild("Modules"),
		Net = nil,
	}

	tbl6.CommF_ = tbl6.Remotes:WaitForChild("CommF_")
	tbl6.Net = tbl6.Modules:WaitForChild("Net")

	local tbl7 = {
		RegisterAttack = tbl6.Net:WaitForChild("RE/RegisterAttack"),
		RegisterHit = tbl6.Net:WaitForChild("RE/RegisterHit"),
		ReceivedHit = tbl6.Net:WaitForChild("RE/ReceivedHit"),
		ShootGunEvent = tbl6.Net:WaitForChild("RE/ShootGunEvent"),
	}

	local placeId = game.PlaceId

	local tbl8 = {
		placeId == 2753915549 or placeId == 85211729168715,
		placeId == 4442272183 or placeId == 79091703265657,
		placeId == 7449423635 or placeId == 100117331123089,
	}

	local tbl9 = {
		BoatShop = {
			[2] = CFrame.new(-13.488054275512695, 10.311711311340332, 2927.69287109375),
			[3] = CFrame.new(-16927.17578125, 9.0563430786132812, 435.248779296875),
		},
		BoatShopPos = {
			[2] = Vector3.new(-13.488054, 10.311711, 2927.6929),
			[3] = Vector3.new(-16927.176, 9.056343, 435.24878),
		},
		LevelSea = {
			["1"] = CFrame.new(-21332.876953125, 0, 1356.6005859375),
			["2"] = CFrame.new(-25077.7109375, 0, 2876.619140625),
			["3"] = CFrame.new(-29325.326171875, 0, 4763.1796875),
			["4"] = CFrame.new(-31615.3671875, 0, 5669.40478515625),
			["5"] = CFrame.new(-36453.9921875, 0, 6484.83056640625),
			["6"] = CFrame.new(-42170.15234375, 0, 4071.352294921875),
			Infinite = CFrame.new(0, 5, -1e14),
		},
		Islands = {
			["Sky 2"] = Vector3.new(-4607.8228, 872.5425, -1667.5569),
			["Sky 3"] = Vector3.new(-7894.6177, 5547.1416, -380.2912),
		},
	}

	local tbl10 = {
		"Rocket Fruit",
		"Spin Fruit",
		"Chop Fruit",
		"Spring Fruit",
		"Bomb Fruit",
		"Smoke Fruit",
		"Spike Fruit",
		"Flame Fruit",
		"Falcon Fruit",
		"Ice Fruit",
		"Sand Fruit",
		"Dark Fruit",
		"Ghost Fruit",
		"Diamond Fruit",
		"Light Fruit",
		"Rubber Fruit",
		"Barrier Fruit",
		"Magma Fruit",
		"Quake Fruit",
		"Buddha Fruit",
		"Love Fruit",
		"Spider Fruit",
		"Sound Fruit",
		"Phoenix Fruit",
		"Portal Fruit",
		"Rumble Fruit",
		"Pain Fruit",
		"Blizzard Fruit",
		"Gravity Fruit",
		"Mammoth Fruit",
		"T-Rex Fruit",
		"Dough Fruit",
		"Shadow Fruit",
		"Venom Fruit",
		"Control Fruit",
		"Spirit Fruit",
		"Dragon Fruit",
		"Leopard Fruit",
		"Yeti Fruit",
		"Kitsune Fruit",
		"Gas Fruit",
		"Blade Fruit",
	}

	local tbl11 = {
		Frags = {
			{ "Race Rerol", { "BlackbeardReward", "Reroll", "2" } },
			{ "Reset Stats", { "BlackbeardReward", "Refund", "2" } },
		},
		["Fighting Style"] = {
			{ "Buy Black Leg", { "BuyBlackLeg" } },
			{ "Buy Electro", { "BuyElectro" } },
			{ "Buy Fishman Karate", { "BuyFishmanKarate" } },
			{ "Buy Dragon Claw", { "BlackbeardReward", "DragonClaw", "2" } },
			{ "Buy Superhuman", { "BuySuperhuman" } },
			{ "Buy Death Step", { "BuyDeathStep" } },
			{ "Buy Sharkman Karate", { "BuySharkmanKarate" } },
			{ "Buy Electric Claw", { "BuyElectricClaw" } },
			{ "Buy Dragon Talon", { "BuyDragonTalon" } },
			{ "Buy GodHuman", { "BuyGodhuman" } },
			{ "Buy Sanguine Art", { "BuySanguineArt" } },
		},
		["Ability Teacher"] = {
			{ "Buy Geppo", { "BuyHaki", "Geppo" } },
			{ "Buy Buso", { "BuyHaki", "Buso" } },
			{ "Buy Soru", { "BuyHaki", "Soru" } },
			{ "Buy Ken", { "KenTalk", "Buy" } },
		},
		Sword = {
			{ "Buy Katana", { "BuyItem", "Katana" } },
			{ "Buy Cutlass", { "BuyItem", "Cutlass" } },
			{ "Buy Dual Katana", { "BuyItem", "Dual Katana" } },
			{ "Buy Iron Mace", { "BuyItem", "Iron Mace" } },
			{ "Buy Triple Katana", { "BuyItem", "Triple Katana" } },
			{ "Buy Pipe", { "BuyItem", "Pipe" } },
			{ "Buy Dual-Headed Blade", { "BuyItem", "Dual-Headed Blade" } },
			{ "Buy Soul Cane", { "BuyItem", "Soul Cane" } },
			{ "Buy Bisento", { "BuyItem", "Bisento" } },
		},
		Gun = {
			{ "Buy Musket", { "BuyItem", "Musket" } },
			{ "Buy Slingshot", { "BuyItem", "Slingshot" } },
			{ "Buy Flintlock", { "BuyItem", "Flintlock" } },
			{ "Buy Refined Slingshot", { "BuyItem", "Refined Slingshot" } },
			{ "Buy Refined Flintlock", { "BuyItem", "Refined Flintlock" } },
			{ "Buy Cannon", { "BuyItem", "Cannon" } },
			{ "Buy Kabucha", { "BlackbeardReward", "Slingshot", "2" } },
		},
		Accessories = {
			{ "Buy Black Cape", { "BuyItem", "Black Cape" } },
			{ "Buy Swordsman Hat", { "BuyItem", "Swordsman Hat" } },
			{ "Buy Tomoe Ring", { "BuyItem", "Tomoe Ring" } },
		},
		Race = {
			{ "Ghoul Race", { "Ectoplasm", "Change", 4 } },
			{ "Cyborg Race", { "CyborgTrainer", "Buy" } },
		},
	}

	local tbl12 = {
		"Flame",
		"Ice",
		"Quake",
		"Light",
		"Dark",
		"Spider",
		"Rumble",
		"Magma",
		"Buddha",
		"Sand",
		"Phoenix",
		"Dough",
	}

	local ItemReplicationService = require(tbl5.ReplicatedStorage.ItemReplicationService)
	local KEYS = require(tbl5.ReplicatedStorage.ItemReplicationService.KEYS)
	local ItemId = require(tbl5.ReplicatedStorage.Economy.ItemId)
	local ItemConfig = require(tbl5.ReplicatedStorage.ItemConfig)
	local RarityUtil = require(tbl5.ReplicatedStorage.Modules.Asset.RarityUtil)
	local PriceService = require(tbl5.ReplicatedStorage.PriceService)

	local tbl13 = {
		Moveset = "Melee",
		PhysicalMoveset = "Blox Fruit",
		Material = "Material",
		Accessory = "Accessory",
	}

	local function fn6()
		local tbl14 = {}

		local ok3, result3 = pcall(function()
			return tbl5.ReplicatedStorage.Remotes.CommF_:InvokeServer("GetFruits")
		end)

		if ok3 and typeof(result3) == "table" then
			for _, v19 in ipairs(result3) do
				if v19.Name and v19.Price then
					tbl14[v19.Name] = v19.Price
				end
			end
		end

		return tbl14
	end

	local function fn7(arg, arg2)
		local v19 = ItemConfig.match(arg, arg2)
		local v20 = nil

		if v19 then
			if v19.asNullable then
				v20 = v19:asNullable()
			else
				v20 = nil

				if v19.unwrap then
					v20 = v19:unwrap()
				end
			end
		end

		if not v20 then
			return nil
		end
		local rarity = v20.Quality and v20.Quality.Rarity
		if not rarity then
			return nil
		end
		return RarityUtil.tryGetRarity(rarity)
	end

	local function fn8()
		local tbl14 = {}
		local items = ItemReplicationService:GetItems(KEYS.QUANTITY)
		if not items then
			return tbl14
		end
		local v19 = fn6()

		for _, item in pairs(items) do
			local n = item.Value or 0

			if n > 0 then
				local itemId = item.ItemId
				local v20 = ItemConfig.match(itemId)
				local str = "Other"

				if v20:isOk() then
					local v21 = v20:unwrap()
					local index = v21.Index or v21.Data or v21
					str = index.IdType or index.Type or "Other"
				end

				local v21 = tbl13[str]

				if v21 then
					local v22 = ItemId.getDataFromId(itemId)
					local storageKey = nil

					if v22:isOk() then
						storageKey = v22:unwrap().StorageKey
					end

					local name = fn7(itemId)
					name = name and name.Name or "Unknown"

					local tbl15 = {
						Name = storageKey or "Item_" .. tostring(itemId),
						Count = n,
						Type = v21,
						Rarity = name,
						ItemId = itemId,
					}

					if v21 == "Blox Fruit" and storageKey then
						local price = v19[storageKey] or 0
						local robuxPrice = 0

						if PriceService:GetIfInitialized() then
							local v23 = ItemId.getId("Permanent " .. storageKey, "Redeemable"):asNullable()

							if v23 then
								robuxPrice = PriceService.getPrice(v23) or 0
							end
						end

						tbl15.Price = price
						tbl15.RobuxPrice = robuxPrice
					end

					table.insert(tbl14, tbl15)
				end
			end
		end

		return tbl14
	end

	local tbl14 = {}
	local str = "NoPoonHub/BloxFruit.json"
	local tbl15 = {}
	local n = 0
	local n2 = 0.5

	local tbl16 = {
		SetSave = function(arg, arg2, arg3, arg4)
			if not (arg4 or false) and type(arg3) == "table" then
				for _, v19 in pairs(arg3) do
					tbl14[arg2] = v19
					tbl15[arg2] = true
				end
			else
				tbl14[arg2] = arg3
				tbl15[arg2] = true
			end

			if n2 <= tick() - n then
				n = tick()

				pcall(function()
					local json = tbl5.HttpService:JSONEncode(tbl14)

					if writefile and isfolder and makefolder then
						if not isfolder("NoPoonHub") then
							makefolder("NoPoonHub")
						end

						writefile(str, json)
						table.clear(tbl15)
					end
				end)
			end
		end,
		SetLoad = function()
			if not isfile then
				return
			end

			pcall(function()
				if isfile(str) then
					local data = tbl5.HttpService:JSONDecode(readfile(str))

					if data and type(data) == "table" then
						for k, v19 in pairs(data) do
							tbl14[k] = v19
						end
					end
				end
			end)
		end,
	}

	tbl16:SetLoad()
	result2:SetTable(tbl14)
	tbl14["Fast Attack Delay"] = 0
	local tbl17 = { __spawn = task.spawn, __loops = {}, __connections = {}, __metadata = {}, __running = true }

	tbl4.__spawn(function()
		if not _G.ExecutedRemove then
			_G.ExecutedRemove = true
			local container = tbl5.ReplicatedStorage.Effect.Container
			local CameraShaker = require(tbl5.ReplicatedStorage.Util.CameraShaker)

			hookfunction(require(container:FindFirstChild("Death")), function()
			end)

			CameraShaker:Stop()
		end
	end)

	tbl4.__spawn(function()
		local enemySpawns = tbl5.Workspace:FindFirstChild("EnemySpawns") or Instance.new("Folder", tbl5.Workspace)
		enemySpawns.Name = "EnemySpawns"
		local enemyCDKSpawns = tbl5.Workspace:FindFirstChild("EnemyCDKSpawns") or Instance.new("Folder", tbl5.Workspace)
		enemyCDKSpawns.Name = "EnemyCDKSpawns"

		local function fn9(arg)
			if arg:IsA("Model") and arg:FindFirstChild("HumanoidRootPart") or arg:IsA("Part") then
				local clone = arg:IsA("Model") and arg.HumanoidRootPart:Clone() or arg:Clone()
				clone.Name = arg.Name:gsub("Lv. ", ""):gsub("[%[%] %d]", "")
				clone.Parent = enemySpawns
				clone.Anchored = true
			end
		end

		local tbl18 = {}

		for _, v19 in pairs({ tbl6.WorldOrigin.EnemySpawns, tbl6.Enemies, tbl5.ReplicatedStorage }) do
			for _, child in pairs(v19:GetChildren()) do
				table.insert(tbl18, child)
			end
		end

		for _, v19 in ipairs(tbl18) do
			fn9(v19)
		end

		local tbl19 = {}

		for _, child in ipairs(enemySpawns:GetChildren()) do
			local name = child.Name

			if not tbl19[name] then
				tbl19[name] = true

				if not enemyCDKSpawns:FindFirstChild(name) then
					local clone = child:Clone()
					clone.Parent = enemyCDKSpawns
					clone.Anchored = true
				end
			end
		end
	end)

	local tbl18

	tbl18 = {
		ValidateState = function(arg, arg2, arg3)
			if not arg2 then
				tbl18:HandleError(arg3 or "State validation failed")
				return false
			end
			return true
		end,
		HandleError = function(arg, arg2)
			if localPlayer.Name == "KXbMrzy" or localPlayer.Name == "fanoffgteev999" or localPlayer.Name == "blacjacqv" or localPlayer.Name == "Eljisoo951" then
				tbl5.Players.LocalPlayer.PlayerGui:SetCore("SendNotification", { Title = "System Error", Text = tostring(arg2), Icon = "rbxassetid://0", Duration = 5 })
			end
		end,
		CreateLoop = function(arg, arg2, arg3, arg4)
			local n3 = math.max(arg4 or 0, 0)
			if tbl17.__loops[arg2] then
				return
			end
			tbl17.__loops[arg2] = true
			tbl17.__metadata[arg2] = { start = tick(), errors = 0, runs = 0, lastRun = 0 }

			local function fn9()
				local ok3, result3 = pcall(arg3)
				local v19 = tbl17.__metadata[arg2]

				if v19 then
					if ok3 then
						v19.runs = v19.runs + 1
						v19.lastRun = tick()
					else
						v19.errors = v19.errors + 1
						tbl18:HandleError(result3)
					end
				end

				return ok3
			end

			tbl4.__spawn(function()
				while true do
					if tbl17.__loops[arg2] and tbl17.__running then
						if not v9.Unloaded then
							if tbl14[arg2] then
								fn9()
							end

							if n3 > 0 then
								task.wait(n3)
							else
								task.wait()
							end

							continue
						end
					end

					break
				end

				tbl17.__loops[arg2] = nil
				tbl17.__metadata[arg2] = nil
			end)
		end,
	}

	local tbl19 = {
		__features = {
			"Auto Farm Level",
			"Auto Farm Nearest",
			"Auto Farm Mastery",
			"Auto Collect Chest",
			"Auto Collect Berry",
			"Auto Factory",
			"Auto Attack Boss",
			"Auto Attack All Boss",
			"Auto Pirates Sea",
			"Auto Farm Material",
			"Auto Get Sword",
			"Auto Get Serpent Bow",
			"Auto Farm Bones",
			"Auto Cake Prince",
			"Auto Dough King",
			"Auto Elite Hunter",
			"Auto Soul Reaper",
			"Auto Citizen Quest",
			"Auto Summon Kitsune Island",
			"Tween to Kitsune Island",
			"Auto Collect Azure Ember",
			"Auto Farm Sea",
			"Tween to Frozen Dimension",
			"Auto Find Leviathan",
			"Auto Attack Leviathan",
			"Auto Attack Leviathan Segment",
			"Auto Attack Leviathan Tail",
			"Auto Wood Planks",
			"Tween To Island",
			"Auto Find Fruit",
			"Auto Gets Fruit Spawner",
			"Auto Summon Mirage Island",
			"Tween To Mirage Island",
			"Auto Raid",
			"Auto Collect Gift",
			"Auto Summon Prehistoric Island",
			"Tween To Prehistoric Island",
			"Auto Dragon Hunter Quests",
			"Auto Kill Player After Trial",
			"Auto Trial",
			"Auto V2",
			"Auto V3",
		},
	}

	tbl18.IsAnyFeatureActive = function()
		for i = 1, #tbl19.__features do
			if tbl14[tbl19.__features[i]] then
				return true
			end
		end

		return false
	end

	tbl18.FindNearestTeleporter = function(arg, arg2)
		local position = arg2.Position
		local placeId2 = game.PlaceId
		local tbl20 = {}

		if placeId2 == 7449423635 then
			tbl20 = {
				["Castle On The Sea"] = Vector3.new(-5058.775, 314.5155, -3155.8833),
				Hydra = Vector3.new(5756.8374, 610.424, -253.9254),
				Mansion = Vector3.new(-12463.874, 374.9145, -7523.774),
				["Great Tree"] = Vector3.new(28282.57, 14896.851, 105.1043),
				["Temple Clock"] = Vector3.new(28282.57, 14896.851, 105.10427),
			}
		elseif placeId2 == 4442272183 then
			tbl20 = {
				Mansion = Vector3.new(-288.4625, 306.1306, 597.9988),
				Flamingo = Vector3.new(2284.912, 15.152, 905.4829),
				["122"] = Vector3.new(923.2125, 126.976, 32852.832),
				["3032"] = Vector3.new(-6508.558, 89.035, -132.8395),
			}
		elseif placeId2 == 2753915549 then
			tbl20 = {
				["1"] = Vector3.new(-7894.62, 5545.4917, -380.2467),
				["2"] = Vector3.new(-4607.8228, 872.5423, -1667.5569),
				["3"] = Vector3.new(61163.85, 11.7595, 1819.7842),
				["4"] = Vector3.new(3876.2805, 35.1061, -1939.3202),
			}
		end

		if not next(tbl20) then
			return nil
		end
		local huge = math.huge
		local v19 = nil

		for _, v20 in pairs(tbl20) do
			local magnitude = (v20 - position).Magnitude

			if magnitude < huge then
				huge = magnitude
				v19 = v20
			end
		end

		local character = localPlayer.Character
		local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
		if not humanoidRootPart then
			return nil
		end

		if huge <= (position - humanoidRootPart.Position).Magnitude then
			return v19
		end
		return nil
	end

	local tbl20 = { __activeController = nil }

	tbl18.CreateTweenController = function(arg, arg2)
		local tbl21 = {}
		if not arg2 or not arg2.Parent then
			return nil
		end
		local v19 = arg2
		local assemblyLinearVelocity = v19.AssemblyLinearVelocity
		local tbl22 = {}
		local tbl23 = {}
		local tween = nil
		local bodyVelocity = nil
		local flag = false
		local connection = nil

		local function fn9()
			if connection then
				connection:Disconnect()
				connection = nil
			end

			if tween then
				tween:Cancel()
				tween = nil
			end

			if bodyVelocity then
				bodyVelocity:Destroy()
				bodyVelocity = nil
			end

			for _, descendant in pairs(v19.Parent:GetDescendants()) do
				if descendant:IsA("BasePart") then
					if tbl22[descendant] ~= nil then
						descendant.CanCollide = tbl22[descendant]
					else
						descendant.CanCollide = true
					end

					tbl22[descendant] = nil

					if tbl23[descendant] ~= nil then
						descendant.Anchored = tbl23[descendant]
						tbl23[descendant] = nil
					end
				end
			end

			v19.AssemblyLinearVelocity = assemblyLinearVelocity
			v19.AssemblyAngularVelocity = Vector3.zero
			flag = false
		end

		tbl21.ExecuteTween = function(arg3, arg4, arg5)
			if flag then
				fn9()
			end

			assemblyLinearVelocity = v19.AssemblyLinearVelocity

			for _, descendant in pairs(v19.Parent:GetDescendants()) do
				if descendant:IsA("BasePart") then
					tbl22[descendant] = descendant.CanCollide
					tbl23[descendant] = descendant.Anchored
					descendant.CanCollide = false
				end
			end

			v19.AssemblyLinearVelocity = Vector3.zero
			v19.AssemblyAngularVelocity = Vector3.zero
			bodyVelocity = Instance.new("BodyVelocity")
			bodyVelocity.MaxForce = Vector3.new(4000, 4000, 4000)
			bodyVelocity.Velocity = Vector3.zero
			bodyVelocity.Parent = v19
			local n3 = math.max(0.05, (v19.CFrame.Position - arg4.Position).Magnitude / math.max(arg5 or 100, 0.01))
			flag = true
			tween = tbl5.TweenService:Create(v19, TweenInfo.new(n3, Enum.EasingStyle.Linear), { CFrame = arg4 })

			connection = tween.Completed:Connect(function()
				fn9()
			end)

			tween:Play()
		end

		tbl21.Destroy = function()
			fn9()
		end

		return tbl21
	end

	tbl18.ExecuteTween = function(arg, arg2, arg3)
		local character = localPlayer.Character
		character = character and character:FindFirstChild("HumanoidRootPart")
		if not character then
			return
		end

		if tbl20.__activeController then
			pcall(function()
				tbl20.__activeController:Destroy()
			end)
		end

		tbl20.__activeController = tbl18:CreateTweenController(character)
		local n3 = tonumber(arg3) or tonumber(tbl14["Tween Speed"]) or 100

		if n3 <= 0 then
			n3 = 100
		end

		local position = arg2.Position

		if (Vector3.new(10213.701, -1733.5026, 9940.189) - position).Magnitude <= 3500 and localPlayer:DistanceFromCharacter(Vector3.new(10213.701, -1733.5026, 9940.189)) > 3500 then
			if localPlayer:DistanceFromCharacter(Vector3.new(-16267, 25, 1371)) > 5 then
				tbl20.__activeController:ExecuteTween(CFrame.new(-16267, 25, 1371), n3)
			else
				tbl5.ReplicatedStorage.Modules.Net["RF/SubmarineWorkerSpeak"]:InvokeServer("TravelToSubmergedIsland")
			end

			return
		end

		if localPlayer:GetAttribute("CurrentLocation") == "Submerged Island" and (Vector3.new(10213.701, -1733.5026, 9940.189) - position).Magnitude > 3500 then
			if localPlayer:DistanceFromCharacter(Vector3.new(11426, -2155, 9730)) > 5 then
				tbl20.__activeController:ExecuteTween(CFrame.new(11426, -2155, 9730), n3)
			else
				tbl5.ReplicatedStorage.Modules.Net:FindFirstChild("RF/SubmarineTransportation"):InvokeServer("InitiateTeleport", "Tiki Outpost")
			end

			return
		end

		if not _G.Teleporting then
			local v19 = tbl18:FindNearestTeleporter(arg2)

			if v19 then
				_G.Teleporting = true
				character.AssemblyLinearVelocity = Vector3.zero
				character.AssemblyAngularVelocity = Vector3.zero
				tbl5.ReplicatedStorage.Remotes.CommF_:InvokeServer("requestEntrance", v19)

				task.delay(1, function()
					_G.Teleporting = false
				end)

				return
			end
		end

		if tbl20.__activeController then
			tbl20.__activeController:ExecuteTween(arg2, n3)
		end
	end

	tbl18.StopTween = function(arg, arg2)
		tbl4.__spawn(function()
			if not arg2 then
				if tbl20.__activeController then
					tbl20.__activeController:Destroy()
					tbl20.__activeController = nil
				end
			end
		end)
	end

	local tbl21 = {
		__connection = nil,
		__characterConnection = nil,
		__currentCharacter = nil,
		__lastUpdate = 0,
		__updateInterval = 0.2,
		__disabledParts = {},
	}

	local function fn9(arg)
		if not arg or not arg.Parent then
			return
		end

		for _, descendant in pairs(arg:GetDescendants()) do
			if descendant:IsA("BasePart") and descendant.CanCollide then
				if not tbl21.__disabledParts[descendant] then
					tbl21.__disabledParts[descendant] = true
					descendant.CanCollide = false
				end
			end
		end

		if tbl21.__characterConnection then
			tbl21.__characterConnection:Disconnect()
			tbl21.__characterConnection = nil
		end

		tbl21.__characterConnection = arg.DescendantAdded:Connect(function(descendant)
			if descendant:IsA("BasePart") and descendant.CanCollide then
				if not tbl21.__disabledParts[descendant] then
					tbl21.__disabledParts[descendant] = true

					task.defer(function()
						descendant.CanCollide = false
					end)
				end
			end
		end)
	end

	local function fn10(arg)
		if not arg then
			return
		end

		for k in pairs(tbl21.__disabledParts) do
			if k and k.Parent and k:IsA("BasePart") then
				k.CanCollide = true
			end

			tbl21.__disabledParts[k] = nil
		end

		if tbl21.__characterConnection then
			tbl21.__characterConnection:Disconnect()
			tbl21.__characterConnection = nil
		end
	end

	tbl21.__connection = tbl5.RunService.Stepped:Connect(function()
		local now2 = tick()
		if now2 - tbl21.__lastUpdate < tbl21.__updateInterval then
			return
		end
		tbl21.__lastUpdate = now2
		local character = localPlayer.Character

		if v9.Unloaded then
			tbl21.__connection:Disconnect()

			if tbl21.__characterConnection then
				tbl21.__characterConnection:Disconnect()
				tbl21.__characterConnection = nil
			end

			fn10(tbl21.__currentCharacter)
			return
		end

		if tbl18:IsAnyFeatureActive() and character and character ~= tbl21.__currentCharacter then
			if tbl21.__currentCharacter then
				fn10(tbl21.__currentCharacter)
			end

			tbl21.__currentCharacter = character
			fn9(character)
		elseif not tbl18:IsAnyFeatureActive() and tbl21.__currentCharacter then
			fn10(tbl21.__currentCharacter)
			tbl21.__currentCharacter = nil
		end
	end)

	tbl18.TweenToTargetIfFar = function(arg, arg2, arg3)
		if tbl18:GetDistance(arg2) > arg3 then
			tbl18:ExecuteTween(arg2)
			return true
		end
		return false
	end

	tbl18.ExecuteBoatTween = function(arg, arg2, arg3)
		if not (arg2 and arg2.PrimaryPart and arg3) then
			return
		end
		local primaryPart = arg2.PrimaryPart

		if not primaryPart:FindFirstChild("Speed_Hub_X_Boat_BodyVelocity") then
			local bodyVelocity = Instance.new("BodyVelocity")
			bodyVelocity.Name = "Speed_Hub_X_Boat_BodyVelocity"
			bodyVelocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
			bodyVelocity.Velocity = Vector3.zero
			bodyVelocity.Parent = primaryPart
		end

		local linear = Enum.EasingStyle.Linear
		local out = Enum.EasingDirection.Out
		local tween = tbl5.TweenService:Create(primaryPart, TweenInfo.new(math.max(0.1, (primaryPart.Position - arg3.p).Magnitude / 250), linear, out), { CFrame = arg3 })

		pcall(function()
			tween:Play()
		end)
	end

	tbl18.ServerHop = function(arg, text, arg2)
		local n3 = arg2 or tonumber(tbl14["Count Player"]) or 5
		text = text or "Singapore"

		for i = 1, 100 do
			pcall(function()
				playerGui.ServerBrowser.Frame.Filters.SearchRegion.TextBox.Text = text
			end)

			local response = tbl5.ReplicatedStorage.__ServerBrowser:InvokeServer(i)

			for k, v19 in pairs(response) do
				if k ~= game.JobId and v19.Count <= n3 and not string.find(tostring(v19.Private), "true") then
					tbl4.__spawn(function()
						tbl5.ReplicatedStorage.__ServerBrowser:InvokeServer("teleport", k)
					end)
				end
			end
		end
	end

	tbl18.FireRemote = function(...)
		return tbl6.CommF_:InvokeServer(select(2, ...))
	end

	tbl18.IsEntityAlive = function(arg, arg2)
		local humanoid = arg2:FindFirstChild("Humanoid")
		return humanoid and humanoid.Health > 0
	end

	tbl18.GetDistance = function(arg, arg2)
		local character = localPlayer.Character
		if not character or not character.PrimaryPart then
			return math.huge
		end
		local position

		if typeof(arg2) == "CFrame" then
			position = arg2.Position
		else
			if typeof(arg2) ~= "Vector3" then
				return math.huge
			end
			position = arg2
		end

		return (character.PrimaryPart.Position - position).Magnitude
	end

	tbl18.ActivateHaki = function()
		local character = localPlayer.Character

		if not character or not character:FindFirstChild("HasBuso") then
			tbl18:FireRemote("Buso")
		end
	end

	tbl18.EquipToolByName = function(arg, arg2)
		local backpack = localPlayer.Backpack
		local character = localPlayer.Character
		if not (backpack and character) then
			return
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local v19 = backpack:FindFirstChild(arg2)

		if humanoid and v19 and v19:IsA("Tool") then
			humanoid:EquipTool(v19)
		end
	end

	tbl18.EquipToolByTip = function(arg, arg2)
		local backpack = localPlayer.Backpack
		if not backpack then
			return
		end
		local children = backpack:GetChildren()

		for i = 1, #children do
			local v19 = children[i]
			if v19:IsA("Tool") and v19.ToolTip == arg2 then
				tbl18:EquipToolByName(v19.Name)
				return
			end
		end
	end

	tbl18.EquipSelectedTool = function()
		local backpack = localPlayer.Backpack
		if not backpack then
			return
		end
		local weaponTool = tbl14["Weapon Tool"]
		local children = backpack:GetChildren()

		for i = 1, #children do
			local v19 = children[i]
			if v19:IsA("Tool") and v19.ToolTip == weaponTool then
				tbl18:EquipToolByName(v19.Name)
				return
			end
		end
	end

	tbl18.UnequipTool = function(arg, arg2)
		local character = localPlayer.Character
		if not character then
			return
		end
		local v19 = character:FindFirstChild(arg2)

		if v19 and v19:IsA("Tool") then
			v19.Parent = localPlayer.Backpack
		end
	end

	tbl18.HasTool = function(arg, arg2)
		local character = localPlayer.Character
		if not character then
			return false
		end
		return character:FindFirstChild(arg2) ~= nil or localPlayer.Backpack:FindFirstChild(arg2) ~= nil
	end

	tbl18.FindToolByTip = function(arg, arg2)
		local function fn11(arg3)
			if not arg3 then
				return nil
			end
			local children = arg3:GetChildren()

			for i = 1, #children do
				local v19 = children[i]
				if v19:IsA("Tool") and v19.ToolTip == arg2 then
					return v19
				end
			end

			return nil
		end

		return fn11(localPlayer.Backpack) or fn11(localPlayer.Character)
	end

	tbl18.SendKeyPress = function(arg, arg2, arg3)
		local n3 = arg3 or 0
		tbl5.VirtualInputManager:SendKeyEvent(true, arg2, false, game)

		if n3 > 0 then
			task.wait(n3)
		end

		tbl5.VirtualInputManager:SendKeyEvent(false, arg2, false, game)
	end

	local tbl22 = {
		["rbxassetid://9802959564"] = true,
		["rbxassetid://507766388"] = true,
		["http://www.roblox.com/asset/?id=9884584522"] = true,
	}

	tbl18.MonitorSkillUsage = function(arg, arg2)
		if not arg2 or not arg2.Parent then
			return
		end
		local humanoid = arg2:FindFirstChildOfClass("Humanoid")
		if not humanoid then
			return
		end
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if not animator then
			return
		end

		animator.AnimationPlayed:Connect(function(arg3)
			if not arg3 or not arg3.Animation then
				return
			end

			if tbl22[arg3.Animation.AnimationId] then
				return
			end
			local n3 = math.max(arg3.TimePosition or 1.5, 1.5)

			if tbl14["Auto Dodge Skill"] then
				local dodgeTime = _G.DodgeTime or 0

				if tick() < dodgeTime then
					_G.DodgeTime = dodgeTime + math.floor(n3)
				else
					_G.DodgeTime = tick() + math.floor(n3)
				end
			end
		end)
	end

	tbl18.isInTable = function(arg, arg2, arg3)
		for _, v19 in pairs(arg2) do
			if v19 == arg3 then
				return true
			end
		end

		return false
	end

	tbl18.converttoTable = function(arg, arg2)
		local tbl23 = {}

		for match in arg2:gmatch("[^%[%],%s]+") do
			local str2 = match:gsub("^'", ""):gsub("'$", "")

			if tonumber(str2) then
				table.insert(tbl23, tonumber(str2))
			else
				table.insert(tbl23, str2)
			end
		end

		return tbl23
	end

	tbl18.smartBossTeleport = function(arg, arg2, arg3, arg4, arg5)
		for _, v19 in pairs(arg2) do
			if arg:isInTable(v19, arg3) then
				if arg4 and arg4 ~= "" then
					local v20 = v9
					local setNotification = v20.SetNotification
					local tbl23 = {}
					local str2 = "JobId: " .. tostring(arg4) .. " | Boss: " .. tostring(arg3)
					tbl23[1] = "NoPoon Hub"
					tbl23[2] = "Hop Boss"
					tbl23[3] = str2
					tbl23[4] = 5
					tbl23[5] = 0.5
					setNotification(v20, tbl23)
					task.wait(1)
					game:GetService("TeleportService"):TeleportToPlaceInstance(arg5, arg4, localPlayer)
					return
				end
			end
		end
	end

	tbl18.bossData = function(arg, arg2)
		local tbl23 = {}
		local request_ = syn and syn.request
		local request_2

		if request_ then
			request_2 = request_
		else
			request_2 = http and http.request
		end

		local v19 = (request_2 or http_request or request)({ Url = "https://prvf.onrender.com/data", Method = "GET" })
		if not v19 or not v19.Body then
			return {}
		end
		local data = game:GetService("HttpService"):JSONDecode(v19.Body)

		for k, v20 in pairs(data) do
			for _, v21 in v20, nil, nil do
				if v21 == arg2 then
					tbl23[#tbl23 + 1] = { id = k, name = v20 }
				end
			end
		end

		local n3 = math.random(1, #tbl23)
		return #tbl23 > 0 and tbl23[n3]
	end

	local str2 = tostring(localPlayer.UserId):sub(2, 4) .. "078da"

	local function fn11()
		local ok3, result3 = pcall(function()
			local global = tbl5.ReplicatedStorage and tbl5.ReplicatedStorage:FindFirstChild("Global")

			if global then
				for _, v19 in pairs(getupvalues(require(global).SendHitsToServer)) do
					if type(v19) == "thread" and coroutine.status(v19) ~= "dead" then
						return v19
					end
				end
			end
		end)

		return ok3 and result3 or nil
	end

	local tbl23

	tbl23 = {
		__cache = {
			enemy = { t = 0, list = {} },
			enemySnapshot = { t = 0, list = nil },
			attack = { t = 0, isAttacking = false, lastGunTime = 0, hit = { [2] = {} } },
		},
		__m1State = { last = 0, delay = 0 },
		__animCache = {},
		__snapshotExpiry = 0,
		__cachedSnapshot = nil,
		__range = 4225,
		__cacheInterval = 0.5,
		ExecuteFruitM1 = function(arg, arg2)
			local ok3, result3 = pcall(function()
				local now2 = tick()
				local last = tbl23.__m1State.last or 0
				local delay_ = tbl23.__m1State.delay or 0
				local delay_2

				if now2 - last <= 0.4 then
					delay_2 = math.min(delay_ + 1, 4)
				else
					delay_2 = 1
				end

				tbl23.__m1State.last = now2
				tbl23.__m1State.delay = delay_2
				local character = localPlayer.Character
				if not character then
					return
				end
				local primaryPart = character.PrimaryPart
				if not primaryPart then
					return
				end
				local position = primaryPart.Position
				local children = tbl6.Enemies and tbl6.Enemies:GetChildren() or {}

				for i = 1, #children do
					local v19 = children[i]

					if v19 and v19.Parent then
						local primaryPart2 = v19.PrimaryPart

						if primaryPart2 and tbl18 and tbl18:IsEntityAlive(v19) then
							local n3 = primaryPart2.Position.X - position.X
							local n4 = primaryPart2.Position.Y - position.Y
							local n5 = primaryPart2.Position.Z - position.Z

							if n3 * n3 + n4 * n4 + n5 * n5 <= 2500 then
								arg2.LeftClickRemote:FireServer((primaryPart2.Position - position).Unit, delay_2)
							end
						end
					end
				end
			end)

			if not ok3 then
				warn("[FruitM1 Error]: " .. tostring(result3))
			end
		end,
	}

	local thread = coroutine.create(function()
		pcall(function()
			if not tbl7.RegisterHit then
				return
			end
			tbl7.RegisterHit:FireServer(str2)

			while true do
				local v19, v20 = coroutine.yield()
				tbl7.RegisterHit:FireServer(v19, v20, nil, str2)
			end
		end)
	end)

	coroutine.resume(thread)

	tbl23.GetHits = function(arg, arg2)
		local tbl24 = {}
		local character = localPlayer.Character
		local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
		if not humanoidRootPart then
			return tbl24
		end

		for _, v19 in ipairs({ workspace.Enemies, workspace.Characters }) do
			for _, child in ipairs(v19:GetChildren()) do
				local humanoid = child:FindFirstChildOfClass("Humanoid")
				local humanoidRootPart2 = child:FindFirstChild("HumanoidRootPart")

				if child ~= character and humanoid and humanoidRootPart2 and humanoid.Health > 0 and (humanoidRootPart2.Position - humanoidRootPart.Position).Magnitude <= arg2 then
					local insert = table.insert
					local tbl25 = {}
					local head = child:FindFirstChild("Head") or humanoidRootPart2
					tbl25[1] = child
					tbl25[2] = head
					insert(tbl24, tbl25)
				end
			end
		end

		return tbl24
	end

	tbl23.ExecuteAttack = function(arg)
		local character = localPlayer.Character
		local tool = character and character:FindFirstChildOfClass("Tool")
		if not (tool and table.find({ "Melee", "Sword", "Blox Fruit", "Gun" }, tool.ToolTip)) then
			return
		end
		local hits = arg:GetHits(60)

		if #hits > 0 then
			tbl7.RegisterAttack:FireServer(0)
			local v19 = table.remove(hits, 1)[2]
			local v20 = fn11() or thread

			if v20 then
				coroutine.resume(v20, v19, hits)
			else
				tbl7.RegisterHit:FireServer(v19, hits, nil, str2)
			end
		end
	end

	tbl18.ExecuteBladeHits = function()
		xpcall(function()
			local character = localPlayer.Character
			if not character then
				return
			end
			local tool = character:FindFirstChildWhichIsA("Tool")
			if not tool then
				return
			end
			local toolTip = tool.ToolTip

			if toolTip == "Blox Fruit" and tool:FindFirstChild("LeftClickRemote") then
				tbl23:ExecuteFruitM1(tool)
			elseif toolTip ~= "Gun" then
				tbl23:ExecuteAttack()
			else
				task.wait(0.5)
			end
		end, function(arg)
			warn("[ExecuteBladeHits Error]: " .. tostring(arg))
			tbl23.__cache.attack.isAttacking = false
		end)
	end

	tbl18.InteractWithMirror = function()
		local character = localPlayer.Character
		character = character and character:FindFirstChild("HumanoidRootPart")
		if not character then
			return
		end
		local main = tbl5.Workspace.Map.CakeLoaf.BigMirror.Main
		firetouchinterest(character, main, 0)
		task.wait()
		firetouchinterest(character, main, 1)
	end

	tbl18.CheckStackPriority = function(arg, arg2)
		if not tbl14["Stack Farming Enabled"] then
			return true
		end
		local tbl24 = {}

		local tbl25 = {
			name = "Auto Farm Level",
			priority = tonumber(tbl14["Priority: Auto Farm Level"]) or 1,
			check = function()
				if not tbl14["Auto Farm Level"] then
					return false
				end

				local ok3, result3 = pcall(function()
					return tbl18:GetQuestInfo(tbl14["Auto Farm Level"])
				end)

				if not ok3 or not result3 or not result3[3] then
					return false
				end
				return tbl18:FindEnemy({ result3[3] }) ~= nil
			end,
		}

		local tbl26 = {
			name = "Auto Farm Nearest",
			priority = tonumber(tbl14["Priority: Auto Farm Nearest"]) or 2,
			check = function()
				if not tbl14["Auto Farm Nearest"] then
					return false
				end

				for _, child in pairs(tbl6.Enemies:GetChildren()) do
					if child and tbl18:IsEntityAlive(child) and child:FindFirstChild("HumanoidRootPart") then
						return true
					end
				end

				return false
			end,
		}

		local tbl27 = {
			name = "Auto Farm Mastery",
			priority = tonumber(tbl14["Priority: Auto Farm Mastery"]) or 3,
			check = function()
				if not tbl14["Auto Farm Mastery"] then
					return false
				end

				if not tbl14["Choose Mastery Mode"] then
					return false
				end
				local chooseMasteryMode = tbl14["Choose Mastery Mode"]

				if chooseMasteryMode == "Level" then
					local ok3, result3 = pcall(function()
						return tbl18:GetQuestInfo(tbl14["Auto Farm Mastery"])
					end)

					if ok3 and result3 and result3[3] then
						return tbl18:FindEnemy({ result3[3] }) ~= nil
					end
				else
					if chooseMasteryMode == "Bone" then
						return tbl18:FindEnemy({ "Reborn Skeleton", "Demonic Soul", "Living Zombie", "Possessed Mummy" }) ~= nil
					end

					if chooseMasteryMode == "Cake Prince" then
						return tbl18:FindEnemy({ "Baking Staff", "Head Baker", "Cake Guard", "Cookie Crafter" }) ~= nil
					end

					if chooseMasteryMode == "Neareast" then
						for _, child in pairs(tbl6.Enemies:GetChildren()) do
							if child and tbl18:IsEntityAlive(child) and child:FindFirstChild("HumanoidRootPart") then
								return true
							end
						end
					end
				end

				return false
			end,
		}

		local tbl28 = {
			name = "Auto Collect Chest",
			priority = tonumber(tbl14["Priority: Auto Collect Chest"]) or 4,
			check = function()
				if not tbl14["Auto Collect Chest"] then
					return false
				end
				local tagged = tbl5.CollectionService:GetTagged("_ChestTagged")
				local flag = false

				for _, v19 in ipairs(tagged) do
					v19 = v19 and not v19:GetAttribute("IsDisabled")
					if v19 then
						flag = true
						break
					end
				end

				return flag
			end,
		}

		local tbl29 = {
			name = "Auto Collect Berry",
			priority = tonumber(tbl14["Priority: Auto Collect Berry"]) or 5,
			check = function()
				if not tbl14["Auto Collect Berry"] then
					return false
				end

				for _, descendant in pairs(tbl5.Workspace.Map:GetDescendants()) do
					if descendant.Name ~= "Berries" then
						continue
					end

					for i = 1, 8 do
						if descendant:GetAttribute("_BerryCFrame" .. i) then
							return true
						end
					end
				end

				return false
			end,
		}

		local tbl30 = {
			name = "Auto Farm Material",
			priority = tonumber(tbl14["Priority: Auto Farm Material"]) or 6,
			check = function()
				if not tbl14["Auto Farm Material"] then
					return false
				end
				local chooseMaterial = tbl14["Choose Material"]
				if not chooseMaterial or chooseMaterial == "" then
					return false
				end
				local materialData = tbl18:GetMaterialData(chooseMaterial)
				if not materialData or not materialData.NPCs then
					return false
				end
				return tbl18:FindEnemy(materialData.NPCs) ~= nil
			end,
		}

		local tbl31 = {
			name = "Auto Farm Bones",
			priority = tonumber(tbl14["Priority: Auto Farm Bones"]) or 7,
			check = function()
				if not tbl14["Auto Farm Bones"] then
					return false
				end
				return tbl18:FindEnemy({ "Soul Reaper" }) ~= nil or tbl18:FindEnemy({ "Reborn Skeleton", "Living Zombie", "Demonic Soul", "Possessed Mummy" }) ~= nil
			end,
		}

		local tbl32 = {
			name = "Auto Attack Boss",
			priority = tonumber(tbl14["Priority: Auto Attack Boss"]) or 8,
			check = function()
				if not tbl14["Auto Attack Boss"] then
					return false
				end
				local chooseBoss = tbl14["Choose Boss"]
				if not chooseBoss or chooseBoss == "" then
					return false
				end
				return tbl18:FindEnemy({ chooseBoss }) ~= nil
			end,
		}

		local tbl33 = {
			name = "Auto Attack All Boss",
			priority = tonumber(tbl14["Priority: Auto Attack All Boss"]) or 9,
			check = function()
				if not tbl14["Auto Attack All Boss"] then
					return false
				end

				for _, child in pairs(tbl5.ReplicatedStorage:GetChildren()) do
					if child and child:GetAttribute("IsBoss") and child:FindFirstChild("HumanoidRootPart") then
						return true
					end
				end

				for _, child in pairs(tbl6.Enemies:GetChildren()) do
					if child and child:GetAttribute("IsBoss") and tbl18:IsEntityAlive(child) and child:FindFirstChild("HumanoidRootPart") then
						return true
					end
				end

				return false
			end,
		}

		local tbl34 = {
			name = "Auto Soul Reaper",
			priority = tonumber(tbl14["Priority: Auto Soul Reaper"]) or 10,
			check = function()
				if not tbl14["Auto Soul Reaper"] then
					return false
				end
				return tbl18:FindEnemy({ "Soul Reaper" }) ~= nil or tbl18:HasTool("Hallow Essence")
			end,
		}

		local tbl35 = {
			name = "Auto Elite Hunter",
			priority = tonumber(tbl14["Priority: Auto Elite Hunter"]) or 11,
			check = function()
				if not tbl14["Auto Elite Hunter"] then
					return false
				end
				return tbl18:FindEnemy({ "Diablo", "Deandre", "Urban" }) ~= nil or tbl18:isQuestOn()
			end,
		}

		local tbl36 = {
			name = "Auto Kill Tyrant of the Skies",
			priority = tonumber(tbl14["Priority: Auto Kill Tyrant of the Skies"]) or 12,
			check = function()
				if not tbl14["Auto Kill Tyrant of the Skies"] then
					return false
				end
				return tbl18:FindEnemy({ "Auto Kill Tyrant of the Skies" }) ~= nil
			end,
		}

		local tbl37 = {
			name = "Auto Citizen Quest",
			priority = tonumber(tbl14["Priority: Auto Citizen Quest"]) or 13,
			check = function()
				if not tbl14["Auto Citizen Quest"] then
					return false
				end
				return tbl18:FindEnemy({ "Stone", "Island Empress", "Kilo Admiral", "Captain Elephant", "Beautiful Pirate" }) ~= nil
			end,
		}

		local tbl38 = {
			name = "Auto Dough King",
			priority = tonumber(tbl14["Priority: Auto Dough King"]) or 14,
			check = function()
				if not tbl14["Auto Dough King"] then
					return false
				end
				return tbl18:HasTool("God's Chalice") or tbl18:HasTool("Sweet Chalice") or tbl18:FindEnemy({ "Dough King" }) ~= nil
			end,
		}

		local tbl39 = {
			name = "Auto Cake Prince",
			priority = tonumber(tbl14["Priority: Auto Cake Prince"]) or 15,
			check = function()
				if not tbl14["Auto Cake Prince"] then
					return false
				end
				return tbl18:FindEnemy({ "Cake Prince", "Dough King" }) ~= nil or tbl18:FindEnemy({ "Baking Staff", "Head Baker", "Cake Guard", "Cookie Crafter" }) ~= nil
			end,
		}

		tbl24[1] = tbl25
		tbl24[2] = tbl26
		tbl24[3] = tbl27
		tbl24[4] = tbl28
		tbl24[5] = tbl29
		tbl24[6] = tbl30
		tbl24[7] = tbl31
		tbl24[8] = tbl32
		tbl24[9] = tbl33
		tbl24[10] = tbl34
		tbl24[11] = tbl35
		tbl24[12] = tbl36
		tbl24[13] = tbl37
		tbl24[14] = tbl38
		tbl24[15] = tbl39
		local v19, v20, v21 = ipairs(tbl24)
		local v22 = nil

		for _, v23 in v19, v20, v21 do
			if v23.name == arg2 then
				v22 = v23
				break
			else
				v22 = nil
			end
		end

		if not v22 or not tbl14[arg2] then
			return false
		end
		local priority = v22.priority

		for _, v23 in ipairs(tbl24) do
			if tbl14[v23.name] and v23.priority < priority then
				local ok3, result3 = pcall(v23.check)
				if ok3 and result3 then
					return false
				end
			end
		end

		return true
	end

	tbl18.BringEnemyToPosition = function(arg, arg2, cFrame)
		if not tbl14["Bring Mob"] then
			return
		end

		if not arg2 or not arg2.Parent or not cFrame then
			return
		end
		local n3 = tonumber(tbl14["Bring Mob Radius"]) or 300
		local n4 = n3 * n3
		local position = cFrame.Position

		pcall(function()
			sethiddenproperty(localPlayer, "SimulationRadius", math.huge)
			sethiddenproperty(localPlayer, "MaxSimulationRadius", math.huge)
		end)

		local children = tbl6.Enemies:GetChildren()

		for i = 1, #children do
			local v19 = children[i]

			if v19 and v19.Name == arg2.Name and not table.find({ "Shark", "Piranha", "Terrorshark" }, v19.Name) then
				local humanoid = v19:FindFirstChildOfClass("Humanoid")
				local humanoidRootPart = v19:FindFirstChild("HumanoidRootPart")
				local characterReady = v19:FindFirstChild("CharacterReady")

				if humanoid and humanoidRootPart and characterReady and humanoid.Health > 0 and humanoidRootPart:IsDescendantOf(tbl5.Workspace) then
					local n5 = humanoidRootPart.Position.X - position.X
					local n6 = humanoidRootPart.Position.Y - position.Y
					local n7 = humanoidRootPart.Position.Z - position.Z

					if n5 * n5 + n6 * n6 + n7 * n7 <= n4 then
						if not humanoidRootPart:GetAttribute("BeingBrought") then
							humanoidRootPart:SetAttribute("BeingBrought", true)
							humanoidRootPart.CanCollide = false
							humanoidRootPart.Massless = true
							local descendants = v19:GetDescendants()

							for i2 = 1, #descendants do
								local v20 = descendants[i2]

								if v20:IsA("BasePart") then
									v20.CanCollide = false
									v20.CanTouch = false
									v20.Massless = true
									v20.AssemblyLinearVelocity = Vector3.zero
									v20.AssemblyAngularVelocity = Vector3.zero
								end
							end

							local lock = humanoidRootPart:FindFirstChild("Lock")

							if not lock or not lock.Parent then
								lock = Instance.new("BodyVelocity")
								lock.Name = "Lock"
								lock.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
								lock.P = 9000
								lock.Velocity = Vector3.zero
								lock.Parent = humanoidRootPart
							end

							local bringGyro = humanoidRootPart:FindFirstChild("BringGyro")

							if not bringGyro or not bringGyro.Parent then
								bringGyro = Instance.new("BodyGyro")
								bringGyro.Name = "BringGyro"
								bringGyro.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
								bringGyro.P = 30000
								bringGyro.D = 1000
								bringGyro.Parent = humanoidRootPart
							end

							lock.P = 9000
							bringGyro.CFrame = cFrame
							humanoid.AutoRotate = false
							humanoid.PlatformStand = false
							humanoid.BreakJointsOnDeath = false

							pcall(function()
								humanoid:ChangeState(Enum.HumanoidStateType.Physics)
							end)

							humanoidRootPart.AssemblyLinearVelocity = Vector3.zero
							humanoidRootPart.AssemblyAngularVelocity = Vector3.zero

							tbl4.__spawn(function()
								local n8 = position + Vector3.new(math.random(-20, 20) / 100, math.random(-20, 20) / 100, math.random(-20, 20) / 100)
								local n9 = n8 - humanoidRootPart.Position
								local magnitude = n9.Magnitude

								if magnitude > 0.5 then
									lock.Velocity = n9.Unit * math.clamp(magnitude * 10, 20, 1200)
								else
									lock.Velocity = Vector3.zero

									pcall(function()
										humanoidRootPart.CFrame = CFrame.new(n8)
									end)
								end

								bringGyro.CFrame = cFrame
								humanoid.AutoRotate = false
								humanoid.PlatformStand = false
								humanoid.BreakJointsOnDeath = false

								pcall(function()
									humanoid:ChangeState(Enum.HumanoidStateType.Physics)
								end)

								humanoidRootPart.AssemblyLinearVelocity = Vector3.zero
								humanoidRootPart.AssemblyAngularVelocity = Vector3.zero
								task.wait(0.12)

								pcall(function()
									if lock and lock.Parent then
										lock:Destroy()
									end

									if bringGyro and bringGyro.Parent then
										bringGyro:Destroy()
									end

									if humanoidRootPart and humanoidRootPart.Parent then
										humanoidRootPart:SetAttribute("BeingBrought", false)
									end
								end)
							end)
						end
					end
				end
			end
		end
	end

	local tbl24 = {}

	updateES = function()
		for _, child in pairs(tbl5.ReplicatedStorage.FortBuilderReplicatedSpawnPositionsFolder:GetChildren()) do
			if child:IsA("Part") and child:GetAttribute("Active") then
				tbl24[child.Name] = child:GetPivot()
			end
		end
	end

	updateES()

	getEnemySpawn = function(arg)
		for k, v19 in tbl24, nil, nil do
			if k == arg then
				return v19
			end
		end
	end

	local tbl25 = {}

	tbl18.FindEnemy = function(arg, arg2, arg3, arg4)
		local character = localPlayer.Character
		character = character and character:FindFirstChild("HumanoidRootPart")
		if not character then
			return nil
		end
		local position = character.Position
		local huge = arg3 and arg3 * arg3 or math.huge
		local tbl26 = {}

		for _, v19 in ipairs(arg2) do
			tbl26[v19] = true
		end

		local children = tbl6.Enemies:GetChildren()
		local v19 = nil

		for i = 1, #children do
			local v20 = children[i]
			local humanoid = v20:FindFirstChild("Humanoid")

			if humanoid and humanoid.Health > 0 then
				local match = tbl25[v20.Name] or v20.Name:match("^(.-)%s*%[") or v20.Name
				tbl25[v20.Name] = match

				if tbl26[match] then
					local vehicleSeat = arg4 == "Boat" and v20:FindFirstChild("VehicleSeat") or v20:FindFirstChild("HumanoidRootPart")

					if vehicleSeat then
						local n3 = vehicleSeat.Position.X - position.X
						local n4 = vehicleSeat.Position.Y - position.Y
						local n5 = vehicleSeat.Position.Z - position.Z
						local n6 = n3 * n3 + n4 * n4 + n5 * n5

						if n6 < huge then
							huge = n6
							v19 = v20
						end
					end
				end
			end
		end

		return v19
	end

	local tbl26 = { angle = 0, radius = 35 }

	local function fn12(arg)
		-- NoPoon: tepat di atas NPC (default 10 stud), tanpa orbit
		local n3 = tonumber(tbl14["Farm Distance"]) or 10
		return CFrame.new(arg.Position + Vector3.new(0, n3, 0))
	end

	local function fn13(arg)
		return fn12(arg)
	end

	tbl18.EngageEnemy = function(arg, arg2)
		for _, child in pairs(tbl6.Enemies:GetChildren()) do
			if child and table.find(arg2, child.Name) then
				local primaryPart = child.PrimaryPart
				local cFrame = primaryPart and primaryPart.CFrame

				if primaryPart and tbl18:IsEntityAlive(child) then
					tbl18:MonitorSkillUsage(child)

					while true do
						tbl5.RunService.Heartbeat:Wait()

						if not _G.DodgeTime or _G.DodgeTime < tick() then
							tbl18:EquipSelectedTool()
							tbl18:ActivateHaki()
							tbl18:BringEnemyToPosition(child, cFrame)
							tbl18:ExecuteTween(fn13((child.PrimaryPart or primaryPart).CFrame))
						else
							localPlayer.Character.PrimaryPart.CFrame = child.PrimaryPart.CFrame * CFrame.new(0, 500, 0)
						end

						if not (not tbl18:IsAnyFeatureActive() or v9.Unloaded or not child or not child.Parent or not tbl18:IsEntityAlive(child)) then
							continue
						end
						break
					end
				end
			end
		end

		for _, child in pairs(tbl5.ReplicatedStorage:GetChildren()) do
			if table.find(arg2, child.Name) and child and child.PrimaryPart then
				tbl18:ExecuteTween(CFrame.new(child.PrimaryPart.CFrame.Position + Vector3.new(0, tbl14["Farm Distance"], 10)))
			end
		end
	end

	tbl18.GetQuestInfo = function()
		local value = localPlayer.Data.Level.Value
		local str3 = tostring(localPlayer.Team)
		local character = localPlayer.Character
		character = character and character:FindFirstChild("HumanoidRootPart")
		local n3 = nil
		local cframe = nil
		local str4 = nil
		local str5 = nil
		local n4 = nil
		local str6 = nil

		local function fn14()
			return { n3, cframe, str4, str5, n4, str6 }
		end

		if value >= 1 and value <= 9 then
			if str3 == "Marines" then
				n3 = 1
				str5 = "MarineQuest"
				str4 = "Trainee"
				str6 = "Trainee"
				cframe = CFrame.new
				cframe = cframe(-2709.67944, 24.5206585, 2104.24585)
			else
				n3 = 1
				str5 = "BanditQuest1"
				str4 = "Bandit"
				str6 = "Bandit"
				cframe = CFrame.new
				cframe = cframe(1059.99731, 16.9222069, 1549.28162)
			end

			n4 = 1
			return (fn14())
		end

		if value >= 210 and value <= 249 then
			n3 = 2
			str5 = "PrisonerQuest"
			str4 = "Dangerous Prisoner"
			str6 = "Dangerous Prisoner"
			n4 = 210
			cframe = CFrame.new
			cframe = cframe(5308.93115, 1.65517521, 475.120514)
			return (fn14())
		end

		n4 = 0

		for k, v19 in pairs(require(tbl5.ReplicatedStorage.GuideModule).Data.NPCList) do
			local levels = v19.Levels

			for i = 1, #levels do
				local v20 = levels[i]

				if value >= v20 and v20 > n4 then
					n4 = v20
					n3 = #levels == 3 and i == 3 and 2 or i
					cframe = k.CFrame
				end
			end
		end

		if character and cframe then
			local magnitude = (cframe.Position - character.Position).Magnitude

			if value >= 375 and value <= 449 and magnitude > 3000 then
				tbl18:FireRemote("requestEntrance", Vector3.new(61163.85, 11.6797, 1819.7842))
			elseif value >= 450 and value <= 474 and magnitude > 3000 then
				tbl18:FireRemote("requestEntrance", Vector3.new(-4607.8228, 872.5425, -1667.5569))
			elseif value >= 475 and value <= 624 and magnitude > 5000 then
				tbl18:FireRemote("requestEntrance", Vector3.new(-7894.6177, 5547.1416, -380.2912))
			end
		end

		local Quests = require(tbl5.ReplicatedStorage.Quests)

		for k, Quest in pairs(Quests) do
			if k ~= "CitizenQuest" then
				for k2, v19 in pairs(Quest) do
					if v19.LevelReq == n4 then
						str5 = k
						n3 = k2

						for k3 in pairs(v19.Task) do
							str4 = k3
							str6 = string.split(k3, " [Lv. " .. v19.LevelReq .. "]")[1]
						end
					end
				end
			end
		end

		if str5 == "ImpelQuest" then
			str5 = "PrisonerQuest"
			n3 = 2
			str4 = "Dangerous Prisoner"
			str6 = "Dangerous Prisoner"
			n4 = 210
			cframe = CFrame.new
			cframe = cframe(5310.60547, 0.350014925, 474.946594)
		elseif str5 == "Area2Quest" and n3 == 2 then
			n3 = 1
			str4 = "Swan Pirate"
			str6 = "Swan Pirate"
			n4 = 775
		end

		if value >= 2500 and value <= 2524 then
			str4 = "Sun-kissed Warrior"
			str6 = "Sun-kissed Warriors"
		end

		return (fn14())
	end

	local n3 = 1

	tbl18.NavigateToSpawn = function(arg, arg2)
		n3 = n3 or 1
		local tbl27 = {}

		for i = 1, #arg2 do
			tbl27[arg2[i]:gsub("Lv%.", ""):gsub("[%[%] %d]", ""):gsub("%s+", "")] = true
		end

		local tbl28 = {}
		local fortBuilderReplicatedSpawnPositi = game:GetService("ReplicatedStorage"):FindFirstChild("FortBuilderReplicatedSpawnPositionsFolder")

		if fortBuilderReplicatedSpawnPositi then
			for _, child in ipairs(fortBuilderReplicatedSpawnPositi:GetChildren()) do
				if child:IsA("Part") and child:GetAttribute("Active") then
					if tbl27[child.Name:gsub("Lv%.", ""):gsub("[%[%] %d]", ""):gsub("%s+", "")] then
						table.insert(tbl28, child:GetPivot())
					end
				end
			end
		end

		if #tbl28 == 0 then
			return false
		end

		if #tbl28 < n3 then
			n3 = 1
		end

		local v19 = tbl28[n3]
		if not v19 then
			return false
		end
		local distance = tbl18:GetDistance(v19.Position)

		if distance > 20 then
			if distance > 150 then
				tbl18:ExecuteTween(v19 * CFrame.new(0, 65, 5))
			else
				tbl18:ExecuteTween(v19 * CFrame.new(0, 30, 5))
			end
		end

		n3 = n3 % #tbl28 + 1
		return true
	end

	tbl18.IsSkillAvailable = function(arg, arg2)
		local tool = localPlayer.Character:FindFirstChildOfClass("Tool")
		if not tool then
			return false
		end
		local v19 = playerGui.Main.Skills[tool.Name]
		if not v19 then
			return false
		end
		local v20 = next
		local children, v21 = v19:GetChildren()

		for _, v22 in v20, children, v21 do
			if v22 and v22:IsA("Frame") and v22.Name == arg2 then
				local title = v22:FindFirstChild("Title")
				if title and title.TextColor3 == Color3.fromRGB(255, 255, 255) then
					return true
				end
			end
		end

		return false
	end

	tbl18.InteractWithPrompt = function(arg, arg2, maxActivationDistance)
		if not (arg2 and arg2:IsA("ProximityPrompt")) then
			return
		end
		arg2.MaxActivationDistance = maxActivationDistance or 10

		pcall(function()
			arg2:InputHoldBegin()
			task.wait(arg2.HoldDuration + 1)
			arg2:InputHoldEnd()
		end)
	end

	tbl18.FindNearestPrompt = function(arg, arg2)
		local v19 = next
		local descendants, v20 = tbl5.Workspace:GetDescendants()

		for _, v21 in v19, descendants, v20 do
			if v21:IsA("ProximityPrompt") then
				if ((v21.Parent:IsA("BasePart") and v21.Parent.Position or v21.Parent:IsA("Model") and v21.Parent:GetPivot().Position) - localPlayer.Character:FindFirstChild("HumanoidRootPart").Position).Magnitude <= arg2 then
					tbl18:InteractWithPrompt(v21)
				end
			end
		end
	end

	tbl18.GetBossList = function()
		local tbl27 = {}

		local function fn14(arg)
			for _, v19 in ipairs(arg) do
				local humanoid = v19:FindFirstChildOfClass("Humanoid")

				if humanoid and humanoid.DisplayName:find("Boss") then
					table.insert(tbl27, v19.Name)
				end
			end
		end

		fn14(tbl5.ReplicatedStorage:GetDescendants())
		fn14(tbl6.Enemies:GetDescendants())
		return tbl27
	end

	tbl18.GetBossID = function()
		return nil
	end

	tbl18.GetMaterialList = function()
		if tbl8[1] then
			return { "Angel Wings", "Leather + Scrap Metal", "Magma Ore", "Fish Tail" }
		end

		if tbl8[2] then
			return {
				"Leather + Scrap Metal",
				"Magma Ore",
				"Mystic Droplet",
				"Radioactive Material",
				"Vampire Fang",
			}
		end

		if tbl8[3] then
			return {
				"Leather + Scrap Metal",
				"Fish Tail",
				"Gunpowder",
				"Mini Tusk",
				"Conjured Cocoa",
				"Dragon Scale",
			}
		end
	end

	tbl18.GetMaterialData = function(arg, arg2)
		local tbl27 = {
			Sea1 = {
				["Angel Wings"] = { { "Royal Soldier", "Royal Squad" }, CFrame.new(-7742, 5634, -1564) },
				["Leather + Scrap Metal"] = { { "Pirate", "Brute" }, CFrame.new(-1257, 54, 4091) },
				["Magma Ore"] = { { "Military Soldier" }, CFrame.new(-5408, 11, 8456) },
				["Fish Tail"] = { { "Fishman Warrior" }, CFrame.new(60931, 19, 1574) },
			},
			Sea2 = {
				["Leather + Scrap Metal"] = { { "Scrap Metal" }, CFrame.new(-1026, 73, 1375) },
				["Magma Ore"] = { { "Lava Pirate" }, CFrame.new(-5241, 50, -4713) },
				["Mystic Droplet"] = { { "Water Fighter" }, CFrame.new(-3350, 282, -10527) },
				["Radioactive Material"] = { { "Factory Staff" }, CFrame.new(-73, 149, -112) },
				["Vampire Fang"] = { { "Vampire" }, CFrame.new(-6030, 6, -1281) },
			},
			Sea3 = {
				["Leather + Scrap Metal"] = { { "Pirate Millionaire" }, CFrame.new(-364, 116, 5692) },
				["Fish Tail"] = { { "Fishman Captain", "Fishman Raider" }, CFrame.new(-10679, 398, -8975) },
				Gunpowder = { { "Pistol Billionaire" }, CFrame.new(-394, 135, 5981) },
				["Mini Tusk"] = { { "Mythological Pirate" }, CFrame.new(-13510, 584, -6986) },
				["Conjured Cocoa"] = { { "Cocoa Warrior", "Chocolate Bar Battler" }, CFrame.new(400, 81, -12257) },
				["Dragon Scale"] = { { "Dragon Crew Archer" }, CFrame.new(6689, 378, 331) },
			},
		}

		local v19 = tbl8[1] or tbl8[2] or tbl8[3]
		local value = nil
		local v20 = nil

		if v19 then
			local v21 = tbl27[tbl8[1] and "Sea1" or tbl8[2] and "Sea2" or "Sea3"][arg2]
			value = nil
			v20 = nil

			if v21 then
				value, v20 = unpack(v21)
			end
		end

		return { NPCs = value, Position = v20 }
	end

	tbl18.GetMaterialCount = function(arg, arg2)
		for _, v19 in pairs(fn8()) do
			if type(v19) == "table" and v19.Type == "Material" then
				if v19.Name == arg2 then
					return v19.Count
				end
			end
		end

		return 0
	end

	tbl18.GetRaceInfo = function()
		local value = localPlayer.Data.Race.Value
		local commF = tbl5.ReplicatedStorage.Remotes.CommF_
		if localPlayer.Character:FindFirstChild("RaceTransformed") then
			return value .. " V4"
		end

		if commF:InvokeServer("Wenlocktoad", "1") == -2 then
			return value .. " V3"
		end

		if commF:InvokeServer("Alchemist", "1") == -2 then
			return value .. " V2"
		end
		return value .. " V1"
	end

	tbl18.GetPlayerBoat = function()
		for _, child in pairs(tbl5.Workspace.Boats:GetChildren()) do
			if child:IsA("Model") then
				local owner = child:FindFirstChild("Owner")
				local humanoid = child:FindFirstChild("Humanoid")
				local v19 = owner and humanoid
				local flag

				if v19 then
					local name = localPlayer.Name
					flag = tostring(owner.Value) == name
				else
					flag = v19
				end

				flag = flag and humanoid.Value > 0
				if flag then
					return child
				end
			end
		end

		return nil
	end

	tbl18.FindTree = function()
		for _, child in pairs(tbl5.Workspace.Map["Boat Castle"].IslandModel:GetChildren()) do
			if child and child:FindFirstChild("Tree") then
				local v19 = nil

				for _, child2 in pairs(child:GetChildren()) do
					if child2 and child2.PrimaryPart then
						if not v19 or tbl18:GetDistance(child2.PrimaryPart.Position) < tbl18:GetDistance(v19.PrimaryPart.Position) then
							v19 = child2
						end
					end
				end

				return v19
			end
		end
	end

	tbl18.GetIslandList = function()
		local tbl27 = {}
		local tbl28 = {}
		local tbl29 = { "Sky 2", "Sky 3" }
		local v19 = next
		local children, v20 = tbl6.WorldOrigin.Locations:GetChildren()

		for _, v21 in v19, children, v20 do
			if v21 and not tbl28[v21.name] then
				table.insert(tbl27, v21.name)
				tbl28[v21.name] = true
			end
		end

		if tbl8[1] then
			for _, v21 in next, tbl29, nil do
				table.insert(tbl27, v21)
			end
		end

		return tbl27
	end

	tbl18.TeleportToTemple = function()
		local humanoidRootPart = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")

		if localPlayer.Character then
			humanoidRootPart.CFrame = CFrame.new(28286.35546875, 14895.301757812, 102.62469482422)
		end

		local mapStash = tbl5.ReplicatedStorage:FindFirstChild("MapStash")
		local templeOfTime = mapStash and mapStash:FindFirstChild("Temple of Time")

		if templeOfTime then
			templeOfTime.Parent = tbl5.Workspace.Map
		end
	end

	tbl18.NavigateToIsland = function(arg, arg2)
		if tbl9.Islands[arg2] then
			tbl18:FireRemote("requestEntrance", tbl9.Islands[arg2])
		else
			for _, child in pairs(tbl6.WorldOrigin.Locations:GetChildren()) do
				if child.Name == arg2 then
					tbl18:ExecuteTween(child.CFrame * CFrame.new(0, 180, 0))
				end
			end
		end
	end

	local tbl27 = {}

	tbl18.ProcessHumanV3 = function()
		local v19 = tbl18:FindEnemy({ "Jeremy", "Fajita", "Diamond" })
		if not v19 then
			return
		end

		while true do
			task.wait()
			tbl18:EngageEnemy({ v19.Name })
			if not (not v19 or not v19.Parent or v19.Humanoid.Health <= 0 or not tbl14["Auto V3"]) then
				continue
			end
			break
		end

		if v19 and not table.find(tbl27, v19.Name) then
			v9:SetNotification({ "NoPoon Hub", "Auto V3", "Killed: " .. v19.Name, 5, 0.5 })
			table.insert(tbl27, v19.Name)
		end
	end

	tbl18.HandleFishmanV2 = function()
		local seaBeast1 = tbl5.Workspace.SeaBeasts:FindFirstChild("SeaBeast1")
		local character = localPlayer.Character
		local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")

		if not seaBeast1 then
			local playerBoat = tbl18:GetPlayerBoat()

			if not playerBoat then
				local cframe = CFrame.new(-13.5, 10, 2928)

				if localPlayer:DistanceFromCharacter(cframe.Position) > 8 then
					tbl18:ExecuteTween(cframe)
				else
					tbl5.ReplicatedStorage.Remotes.CommF_:InvokeServer("BuyBoat", "PirateBasic")
				end

				return
			end

			local vehicleSeat = playerBoat:FindFirstChild("VehicleSeat")
			local cframe = CFrame.new(48.41, 11.23, 3690)
			if vehicleSeat and (vehicleSeat.Position - cframe.Position).Magnitude > 50 then
				vehicleSeat.CFrame = cframe
				return
			end

			if not character or not character:FindFirstChildOfClass("Humanoid") then
				return
			end
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Sit then
				return
			end

			if vehicleSeat and humanoidRootPart then
				if (vehicleSeat.Position - humanoidRootPart.Position).Magnitude > 50 then
					tbl18:ExecuteTween(vehicleSeat.CFrame)
				else
					humanoidRootPart.CFrame = vehicleSeat.CFrame
				end
			end

			return
		end

		local humanoidRootPart2 = seaBeast1:FindFirstChild("HumanoidRootPart")
		if not humanoidRootPart2 then
			return
		end
		local distance = tbl18:GetDistance(humanoidRootPart2.Position)

		if distance <= 5000 then
			TeleportToSeaBeast(seaBeast1)

			if distance <= 800 then
				SetAim(humanoidRootPart2.CFrame)
				tbl18:EquipToolByTip(tbl14["Choose Equip "] == "Random" and ({ "Melee", "Blox Fruit", "Sword", "Gun" })[math.random(1, 4)] or tbl14["Choose Equip "])
				local v19 = next
				local skill = tbl14["Skill  "] or {}

				for _, v20 in v19, skill, nil do
					if tbl18:IsSkillAvailable(v20) then
						tbl18:SendKeyPress(v20)
					end
				end
			end
		end
	end

	tbl18.IsInSafeZone = function(arg, arg2)
		if not arg2 then
			return false
		end
		local humanoidRootPart = arg2:FindFirstChild("HumanoidRootPart")
		local humanoid = arg2:FindFirstChildOfClass("Humanoid")
		if not humanoidRootPart or not humanoid then
			return false
		end

		for _, child in pairs(tbl6.WorldOrigin.SafeZones:GetChildren()) do
			if child:IsA("BasePart") then
				if (child.Position - humanoidRootPart.Position).Magnitude <= 400 and humanoid.Health / humanoid.MaxHealth >= 0.9 then
					return true
				end
			end
		end

		return false
	end

	tbl18.CheckRecentDeath = function()
		for _, child in pairs(playerGui.Notifications:GetChildren()) do
			if child:IsA("TextLabel") and (string.find(string.lower(child.Text), "player") or string.find(string.lower(child.Text), "người chơi")) th
