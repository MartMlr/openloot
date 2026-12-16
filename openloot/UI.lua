local OL = OpenLoot

OL.UI = {}
local UI = OL.UI

UI.WHITE = "Interface\\Buttons\\WHITE8X8"
UI.FONT = "Fonts\\ARIALN.ttf"
UI.FONT_SIZE = 12

function UI:Pixel()
	if self.pixel then
		return self.pixel
	end
	local _, height = GetPhysicalScreenSize()
	local scale = UIParent:GetEffectiveScale()
	if not height or height == 0 or not scale or scale == 0 then
		return 1
	end
	self.pixel = (768 / height) / scale
	return self.pixel
end

function UI:Snap(value)
	local pixel = self:Pixel()
	if not value or not pixel or pixel == 0 then
		return value
	end
	return math.floor((value / pixel) + 0.5) * pixel
end

function UI:P(value)
	return self:Snap(value)
end

function UI:FitHeight(contentHeight)
	local edge = self:Pixel()
	local inner = self:P(4) - edge
	if inner < edge then
		inner = edge
	end
	local title = self:P(24)
	return self:Snap(self:Snap(title + inner) + contentHeight + inner)
end

function UI:Face(widget)
	if not widget or not widget.SetFont then
		return widget
	end
	pcall(widget.SetFont, widget, self.FONT, self.FONT_SIZE, "")
	if widget.SetShadowOffset then
		pcall(widget.SetShadowOffset, widget, 0, 0)
	end
	return widget
end

function UI:Text(parent, layer, template)
	local text = parent:CreateFontString(nil, layer or "OVERLAY", template or "GameFontHighlightSmall")
	return self:Face(text)
end
UI.ICON_CROP = { 0.08, 0.92, 0.08, 0.92 }
UI.UNKNOWN_ICON = "Interface\\InventoryItems\\WoWUnknownItem01"
UI.UNKNOWN_CROP = { 0.22, 0.78, 0.22, 0.78 }

local function missingIcon(icon)
	if not icon or icon == "" or icon == 0 or icon == "0" then
		return true
	end
	if icon == 134400 or icon == 136235 then
		return true
	end
	if type(icon) == "string" then
		local lower = icon:lower()
		if lower:find("questionmark", 1, true) or lower:find("wowunknownitem", 1, true) then
			return true
		end
	end
	return false
end

function UI:Hairline(frame, red, green, blue, alpha)
	local px = self:Pixel()
	local lines = frame.hairline
	if not lines then
		lines = {}
		for index = 1, 4 do
			local tex = frame:CreateTexture(nil, "OVERLAY", nil, 7)
			tex:SetTexture(self.WHITE)
			lines[index] = tex
		end
		frame.hairline = lines
	end
	local r, g, b, a = red or 0.18, green or 0.18, blue or 0.2, alpha or 1
	for _, tex in ipairs(lines) do
		tex:SetVertexColor(r, g, b, a)
		tex:Show()
	end
	local top, bottom, left, right = lines[1], lines[2], lines[3], lines[4]
	top:ClearAllPoints()
	top:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
	top:SetHeight(px)
	bottom:ClearAllPoints()
	bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
	bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
	bottom:SetHeight(px)
	left:ClearAllPoints()
	left:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -px)
	left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, px)
	left:SetWidth(px)
	right:ClearAllPoints()
	right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -px)
	right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, px)
	right:SetWidth(px)
end

function UI:ClearHairline(frame)
	if not frame.hairline then
		return
	end
	for _, tex in ipairs(frame.hairline) do
		tex:Hide()
	end
end

local function paint(frame, red, green, blue, alpha)
	frame:SetBackdrop({ bgFile = UI.WHITE })
	frame:SetBackdropColor(red, green, blue, alpha or 1)
	UI:Hairline(frame, 0.18, 0.18, 0.2, 1)
end

function UI:FlatButton(parent, text, width, height)
	local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
	button:SetSize(self:P(width or 64), self:P(height or 18))
	paint(button, 0.16, 0.16, 0.18, 1)
	local label = self:Text(button, "OVERLAY", "GameFontHighlightSmall")
	label:SetPoint("CENTER")
	button:SetFontString(label)
	button:SetText(text or "")
	button:SetScript("OnEnter", function(self)
		if self:IsEnabled() then
			self:SetBackdropColor(0.24, 0.24, 0.27, 1)
		end
	end)
	button:SetScript("OnLeave", function(self)
		local color = self.baseColor or { 0.16, 0.16, 0.18, 1 }
		self:SetBackdropColor(color[1], color[2], color[3], color[4])
	end)
	function button:SetBaseColor(red, green, blue, alpha)
		self.baseColor = { red, green, blue, alpha or 1 }
		self:SetBackdropColor(red, green, blue, alpha or 1)
	end
	return button
end

function UI:Icon(parent, size)
	local holder = CreateFrame("Button", nil, parent, "BackdropTemplate")
	size = self:P(size)
	holder:SetSize(size, size)
	holder:SetFrameLevel((parent:GetFrameLevel() or 0) + 10)
	holder:SetClipsChildren(true)
	holder:SetBackdrop({ bgFile = UI.WHITE })
	holder:SetBackdropColor(0, 0, 0, 1)
	local texture = holder:CreateTexture(nil, "ARTWORK")
	texture:SetAllPoints()
	texture:SetTexCoord(unpack(self.ICON_CROP))
	holder.texture = texture
	function holder:ApplyCrop()
		local crop = self.crop or UI.ICON_CROP
		texture:SetTexCoord(crop[1], crop[2], crop[3], crop[4])
	end
	function holder:SetIcon(icon)
		if icon ~= nil and icon == self.icon then
			return
		end
		self.icon = icon
		local missing = missingIcon(icon)
		self.crop = missing and UI.UNKNOWN_CROP or UI.ICON_CROP
		if missing then
			texture:SetTexture(UI.UNKNOWN_ICON)
		else
			texture:SetTexture(icon)
		end
		self:ApplyCrop()
		C_Timer.After(0, function()
			local shown = texture:GetTexture()
			if missingIcon(shown) then
				holder.crop = UI.UNKNOWN_CROP
				if shown ~= UI.UNKNOWN_ICON then
					texture:SetTexture(UI.UNKNOWN_ICON)
				end
			end
			holder:ApplyCrop()
		end)
	end
	return holder
end

function UI:CreateScroll(parent)
	local scroll = CreateFrame("ScrollFrame", nil, parent)
	scroll:SetClipsChildren(true)
	local child = CreateFrame("Frame", nil, scroll)
	child:SetSize(100, 1)
	scroll:SetScrollChild(child)
	scroll.content = child
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(self, delta)
		local nextScroll = UI:Snap(self:GetVerticalScroll() - delta * UI:P(28))
		local maxScroll = self:GetVerticalScrollRange()
		if nextScroll < 0 then
			nextScroll = 0
		elseif nextScroll > maxScroll then
			nextScroll = UI:Snap(maxScroll)
		end
		self:SetVerticalScroll(nextScroll)
	end)
	UI:AddScrollBar(scroll)
	return scroll
end

-- A thin bar on the right of a scroll area, in the window's flat style: a
-- dark track and a grey thumb that lightens on hover and while dragged. Drag
-- the thumb, click the track to page, or use the wheel. It shows only when
-- the rows do not fit; then the rows narrow to make room. A list that adds
-- empty space below its last row (so that row can scroll to the top) sets
-- scroll.realHeight to the rows' own height, so a list that fits shows no bar.
local BAR_WIDTH = 6
local BAR_GAP = 4
local THUMB_MIN = 18
local THUMB_IDLE = { 0.3, 0.3, 0.33, 1 }
local THUMB_HOT = { 0.5, 0.5, 0.54, 1 }

function UI:AddScrollBar(scroll)
	local child = scroll.content
	local bar = CreateFrame("Button", nil, scroll)
	bar:SetWidth(self:P(BAR_WIDTH))
	bar:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 0, 0)
	bar:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", 0, 0)
	bar:SetFrameLevel(scroll:GetFrameLevel() + 30)
	local track = bar:CreateTexture(nil, "BACKGROUND")
	track:SetAllPoints()
	track:SetTexture(self.WHITE)
	track:SetVertexColor(0.07, 0.07, 0.08, 1)
	local thumb = CreateFrame("Button", nil, bar)
	thumb:SetWidth(self:P(BAR_WIDTH))
	thumb:SetFrameLevel(bar:GetFrameLevel() + 1)
	local fill = thumb:CreateTexture(nil, "ARTWORK")
	fill:SetAllPoints()
	fill:SetTexture(self.WHITE)
	bar:Hide()
	scroll.bar = bar

	local function paintThumb()
		local color = (thumb.dragging or thumb:IsMouseOver()) and THUMB_HOT or THUMB_IDLE
		fill:SetVertexColor(color[1], color[2], color[3], color[4])
	end
	paintThumb()

	local function layout()
		local view = scroll:GetHeight() or 0
		local range = scroll:GetVerticalScrollRange() or 0
		local rows = scroll.realHeight or child:GetHeight() or 0
		local show = view > 0 and range > 0.5 and rows > view + 0.5
		local width = scroll:GetWidth() or 0
		if show ~= bar:IsShown() or scroll.barWidthFor ~= width then
			bar:SetShown(show)
			scroll.barWidthFor = width
			child:SetWidth(UI:Snap(math.max(1, width - (show and UI:P(BAR_WIDTH + BAR_GAP) or 0))))
		end
		if not show then
			return
		end
		local barHeight = bar:GetHeight() or view
		local size = math.max(UI:P(THUMB_MIN), UI:Snap(barHeight * view / (view + range)))
		size = math.min(size, barHeight)
		local travel = barHeight - size
		local offset = travel * math.min(1, math.max(0, (scroll:GetVerticalScroll() or 0) / range))
		thumb:SetHeight(size)
		thumb:ClearAllPoints()
		thumb:SetPoint("TOP", bar, "TOP", 0, -UI:Snap(offset))
		scroll.barTravel = travel
	end
	scroll.UpdateBar = layout

	local function scrollTo(value)
		local range = scroll:GetVerticalScrollRange() or 0
		scroll:SetVerticalScroll(UI:Snap(math.min(range, math.max(0, value))))
	end

	local function cursorY()
		local _, y = GetCursorPosition()
		return y / (bar:GetEffectiveScale() or 1)
	end
	thumb:SetScript("OnMouseDown", function(self, button)
		if button ~= "LeftButton" then
			return
		end
		self.dragging = true
		self.startY = cursorY()
		self.startScroll = scroll:GetVerticalScroll() or 0
		paintThumb()
		self:SetScript("OnUpdate", function()
			local travel = scroll.barTravel or 0
			if travel <= 0 then
				return
			end
			local moved = self.startY - cursorY()
			scrollTo(self.startScroll + moved * (scroll:GetVerticalScrollRange() or 0) / travel)
		end)
	end)
	thumb:SetScript("OnMouseUp", function(self)
		self.dragging = false
		self:SetScript("OnUpdate", nil)
		paintThumb()
	end)
	thumb:SetScript("OnEnter", paintThumb)
	thumb:SetScript("OnLeave", paintThumb)
	-- Clicking the track above or below the thumb moves one view's worth.
	bar:SetScript("OnClick", function()
		local top = thumb:GetTop()
		local page = scroll:GetHeight() or 0
		if top and cursorY() > top then
			scrollTo((scroll:GetVerticalScroll() or 0) - page)
		else
			scrollTo((scroll:GetVerticalScroll() or 0) + page)
		end
	end)
	bar:SetScript("OnMouseWheel", function(_, delta)
		local wheel = scroll:GetScript("OnMouseWheel")
		if wheel then
			wheel(scroll, delta)
		end
	end)

	scroll:SetScript("OnSizeChanged", layout)
	scroll:SetScript("OnScrollRangeChanged", layout)
	scroll:SetScript("OnVerticalScroll", layout)
	child:HookScript("OnSizeChanged", layout)
end

local titleOrder = 0

local function rememberPlace(frame)
	if not OL.db or not frame.placeKey then
		return
	end
	local left = frame:GetLeft()
	local top = frame:GetTop()
	local parentLeft = UIParent:GetLeft() or 0
	local parentTop = UIParent:GetTop()
	if not left or not top or not parentTop then
		return
	end
	OL.db.frames = OL.db.frames or {}
	OL.db.frames[frame.placeKey] = {
		x = UI:Snap(left - parentLeft),
		y = UI:Snap(top - parentTop),
		w = UI:Snap(frame.layoutWidth or frame:GetWidth()),
		h = UI:Snap(frame:GetHeight()),
		a = frame.alphaValue or 1,
		s = frame.gripSized and true or nil,
	}
end

local function pinTop(frame)
	local left = frame:GetLeft()
	local top = frame:GetTop()
	local parentLeft = UIParent:GetLeft() or 0
	local parentTop = UIParent:GetTop()
	if not left or not top or not parentTop then
		return
	end
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", UI:Snap(left - parentLeft), UI:Snap(top - parentTop))
	rememberPlace(frame)
end

local function placeWindow(frame)
	local saved = OL.db and OL.db.frames and frame.placeKey and OL.db.frames[frame.placeKey]
	local x = 100
	local y = -100
	if saved and saved.x and saved.y then
		x = saved.x
		y = saved.y
	end
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", UI:Snap(x), UI:Snap(y))
	if saved and saved.w and saved.h and saved.w > 40 and saved.h > 24 then
		frame:SetSize(UI:Snap(saved.w), UI:Snap(saved.h))
		frame.userSized = true
		frame.gripSized = saved.s and true or false
	end
	if frame.ApplyAlpha then
		frame:ApplyAlpha((saved and saved.a) or 1)
	end
	if frame.alphaSlider then
		frame.alphaSlider:SetValue(frame.alphaValue or 1)
	end
end

local function raiseWindow(frame)
	titleOrder = titleOrder + 1
	if titleOrder > 40 then
		titleOrder = 1
	end
	local strata = frame:GetFrameStrata() or "DIALOG"
	local level = 10 + titleOrder * 6
	frame:SetFrameLevel(level)
	local function lift(widget, offset)
		if not widget then
			return
		end
		widget:SetFrameStrata(strata)
		widget:SetFrameLevel(level + offset)
	end
	lift(frame.titleBar, 2)
	lift(frame.closeButton, 4)
	lift(frame.alphaSlider, 4)
	if frame.grip then
		frame.grip:SetFrameStrata(strata)
		frame.grip:SetFrameLevel(level + 80)
	end
end

function UI:SyncGrip(frame)
	if not frame or not frame.grip then
		return
	end
	frame.grip:SetShown(self.resizeMode and frame:IsShown() and not frame.collapsed)
end

function UI:ToggleResize()
	self.resizeMode = not self.resizeMode
	for _, frame in ipairs(self.windows or {}) do
		self:SyncGrip(frame)
	end
	if self.resizeMode then
		OL:Print("Resize handles on.")
	else
		OL:Print("Resize handles off.")
	end
end

function UI:CreateWindow(title, width, height, placeKey)
	local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
	frame:SetSize(UI:Snap(width), UI:Snap(height))
	frame.placeKey = placeKey or title
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)
	frame:SetFrameStrata("DIALOG")
	frame:SetFrameLevel(1)
	frame:SetClipsChildren(true)
	frame:EnableMouse(true)
	paint(frame, 0.07, 0.07, 0.08, 1)
	local function chrome(self, shown)
		for _, widget in ipairs({ self.titleBar, self.closeButton, self.alphaSlider }) do
			if widget then
				widget:SetShown(shown)
			end
		end
	end
	frame:HookScript("OnShow", function(self)
		UI.pixel = nil
		chrome(self, true)
		UI:SyncGrip(self)
		raiseWindow(self)
	end)
	frame:HookScript("OnHide", function(self)
		chrome(self, false)
		if self.grip then
			self.grip:Hide()
		end
		self.sizing = false
	end)
	frame.expandedHeight = height

	local titleBar = CreateFrame("Button", nil, UIParent, "BackdropTemplate")
	titleBar:SetParent(UIParent)
	titleBar:SetFrameStrata("DIALOG")
	titleBar:SetFrameLevel(200)
	titleBar:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	titleBar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
	titleBar:SetHeight(UI:P(24))
	paint(titleBar, 0.12, 0.12, 0.14, 1)
	titleBar:Hide()
	titleBar:RegisterForDrag("LeftButton")
	titleBar:SetScript("OnMouseDown", function(self, button)
		if button ~= "LeftButton" then
			return
		end
		self.downX, self.downY = GetCursorPosition()
		self.dragging = true
		self.moved = false
		raiseWindow(frame)
		-- Watched per frame only while the button is held, never otherwise.
		self:SetScript("OnUpdate", self.WatchDrag)
	end)
	function titleBar.WatchDrag(self)
		if not self.dragging then
			self:SetScript("OnUpdate", nil)
			return
		end
		if not IsMouseButtonDown("LeftButton") then
			if self.moved then
				frame:StopMovingOrSizing()
				pinTop(frame)
			end
			self.dragging = false
			self.moved = false
			self:SetScript("OnUpdate", nil)
			return
		end
		if self.moved then
			return
		end
		local x, y = GetCursorPosition()
		if self.downX and (math.abs(x - self.downX) > 4 or math.abs(y - self.downY) > 4) then
			self.moved = true
			frame:StartMoving()
		end
	end
	titleBar:SetScript("OnMouseUp", function(self, button)
		if self.moved then
			frame:StopMovingOrSizing()
			pinTop(frame)
		end
		self.dragging = false
		self.moved = false
		self:SetScript("OnUpdate", nil)
		if button ~= "LeftButton" then
			return
		end
		local x, y = GetCursorPosition()
		local moved = self.downX and (math.abs(x - self.downX) > 4 or math.abs(y - self.downY) > 4)
		if moved then
			self.lastClick = nil
			return
		end
		if self.lastClick and GetTime() - self.lastClick <= 0.5 then
			self.lastClick = nil
			frame:ToggleCollapse()
		else
			self.lastClick = GetTime()
		end
	end)

	local titleText = self:Text(titleBar, "OVERLAY", "GameFontHighlightSmall")
	titleText:SetPoint("LEFT", UI:P(4), 0)
	titleText:SetText(title)
	frame.titleText = titleText

	local close = self:FlatButton(UIParent, "X", 16, 16)
	close:SetFrameStrata("DIALOG")
	close:SetFrameLevel(titleBar:GetFrameLevel() + 2)
	close:SetPoint("RIGHT", titleBar, "RIGHT", -UI:P(4), 0)
	close:Hide()
	frame.closeButton = close
	close:SetScript("OnClick", function()
		if frame.CloseAction then
			frame:CloseAction()
		end
		frame:Hide()
	end)

	local slider = CreateFrame("Slider", nil, UIParent)
	slider:SetFrameStrata("DIALOG")
	slider:SetFrameLevel(titleBar:GetFrameLevel() + 3)
	slider:SetSize(UI:P(52), UI:P(10))
	slider:SetPoint("RIGHT", close, "LEFT", -UI:P(6), 0)
	slider:SetOrientation("HORIZONTAL")
	slider:SetMinMaxValues(0.45, 1)
	slider:SetValueStep(0.05)
	if slider.SetObeyStepOnDrag then
		slider:SetObeyStepOnDrag(true)
	end
	local track = slider:CreateTexture(nil, "BACKGROUND")
	track:SetAllPoints()
	track:SetTexture(UI.WHITE)
	track:SetVertexColor(0.07, 0.07, 0.08, 1)
	local thumb = slider:CreateTexture(nil, "OVERLAY")
	thumb:SetTexture(UI.WHITE)
	thumb:SetVertexColor(0.82, 0.82, 0.86, 1)
	slider:SetThumbTexture(thumb)
	thumb:SetSize(UI:P(8), UI:P(10))
	slider:Hide()
	frame.alphaSlider = slider
	function frame:ApplyAlpha(value)
		if value < 0.45 then
			value = 0.45
		elseif value > 1 then
			value = 1
		end
		self.alphaValue = value
		self:SetAlpha(value)
		for _, widget in ipairs({ self.titleBar, self.closeButton, self.alphaSlider }) do
			if widget then
				widget:SetAlpha(value)
			end
		end
	end
	slider:SetScript("OnValueChanged", function(_, value)
		frame:ApplyAlpha(value)
		rememberPlace(frame)
	end)
	titleText:SetPoint("RIGHT", slider, "LEFT", -UI:P(6), 0)
	titleText:SetJustifyH("LEFT")
	titleText:SetWordWrap(false)

	local px = UI:Pixel()
	local grip = CreateFrame("Button", nil, frame)
	grip:SetFrameStrata("DIALOG")
	grip:SetFrameLevel(400)
	grip:SetSize(12 * px, 10 * px)
	grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -px, px)
	local function gripLine(length, up)
		local tex = grip:CreateTexture(nil, "OVERLAY")
		tex:SetTexture(UI.WHITE)
		tex:SetVertexColor(0.55, 0.55, 0.58, 0.9)
		tex:SetSize(length * px, px)
		tex:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", -2 * px, up * px)
	end
	gripLine(9, 2)
	gripLine(6, 4)
	gripLine(3, 6)
	grip:Hide()
	frame.grip = grip
	frame.minW = width * 0.6
	frame.minH = math.max(48, height * 0.5)
	frame.maxW = 1400
	frame.maxH = 1000
	local function finishSizing(target)
		if not target.sizing then
			return
		end
		target.sizing = false
		if target.grip then
			target.grip:SetScript("OnUpdate", nil)
		end
		target:StopMovingOrSizing()
		target.userSized = true
		target.gripSized = true
		target.expandedHeight = target:GetHeight()
		pinTop(target)
	end
	grip:SetScript("OnMouseDown", function(_, button)
		if button ~= "LeftButton" then
			return
		end
		local cursorX, cursorY = GetCursorPosition()
		local scale = frame:GetEffectiveScale()
		frame.sizing = true
		frame.sizeX = cursorX / scale
		frame.sizeY = cursorY / scale
		frame.sizeW = frame:GetWidth()
		frame.sizeH = frame:GetHeight()
		grip:SetScript("OnUpdate", grip.WatchSize)
	end)
	function grip.WatchSize()
		if not frame.sizing then
			grip:SetScript("OnUpdate", nil)
			return
		end
		if not IsMouseButtonDown("LeftButton") then
			finishSizing(frame)
			return
		end
		local cursorX, cursorY = GetCursorPosition()
		local scale = frame:GetEffectiveScale()
		local nextW = frame.sizeW + (cursorX / scale - frame.sizeX)
		local nextH = frame.sizeH + (frame.sizeY - cursorY / scale)
		if nextW < frame.minW then
			nextW = frame.minW
		elseif nextW > frame.maxW then
			nextW = frame.maxW
		end
		if nextH < frame.minH then
			nextH = frame.minH
		elseif nextH > frame.maxH then
			nextH = frame.maxH
		end
		frame:SetSize(UI:Snap(nextW), UI:Snap(nextH))
	end

	local content = CreateFrame("Frame", nil, frame)
	local edge = UI:Pixel()
	local side = UI:P(4)
	local inner = side - edge
	if inner < edge then
		inner = edge
	end
	content:SetPoint("TOPLEFT", side, -UI:Snap(titleBar:GetHeight() + inner))
	content:SetPoint("BOTTOMRIGHT", -side, inner)
	frame.content = content
	frame.titleBar = titleBar

	function frame:ToggleCollapse()
		pinTop(self)
		if self.collapsed then
			self.collapsed = false
			self.content:Show()
			self:SetHeight(self.expandedHeight)
			UI:SyncGrip(self)
		else
			self.collapsed = true
			self.expandedHeight = self:GetHeight()
			self.content:Hide()
			self:SetHeight(self.titleBar:GetHeight())
			UI:SyncGrip(self)
		end
	end

	UI.windows = UI.windows or {}
	UI.windows[#UI.windows + 1] = frame
	placeWindow(frame)
	frame:Hide()
	return frame
end

local prompt
local promptQueue = {}

-- Prompts open in the middle of the screen, sized to their text, with the
-- buttons centred under it.
local PROMPT_WIDTH = 320
local PROMPT_PAD = 6
local PROMPT_BUTTON_W = 90
local PROMPT_BUTTON_H = 20

local function showPrompt(title, body, buttons)
	if not prompt then
		prompt = UI:CreateWindow("OpenLoot", PROMPT_WIDTH, 96, "OpenLoot Prompt")
		prompt:SetFrameStrata("FULLSCREEN_DIALOG")
		prompt.titleBar:SetFrameStrata("FULLSCREEN_DIALOG")
		prompt.closeButton:SetFrameStrata("FULLSCREEN_DIALOG")
		if prompt.alphaSlider then
			prompt.alphaSlider:SetFrameStrata("FULLSCREEN_DIALOG")
		end
		prompt:SetFrameLevel(20)
		prompt.body = UI:Text(prompt.content, "OVERLAY", "GameFontHighlight")
		prompt.body:SetPoint("TOP", prompt.content, "TOP", 0, -UI:P(PROMPT_PAD))
		prompt.body:SetJustifyH("CENTER")
		prompt.body:SetWordWrap(true)
		prompt.buttons = {}
		-- Closing with X (or any hide without a button) counts as dismissing:
		-- tell the asker, then show the next queued prompt. A hide caused by
		-- the whole UI hiding leaves IsShown true, so it is not a dismissal.
		prompt:HookScript("OnHide", function(self)
			if self:IsShown() then
				return
			end
			local open = self.current
			self.current = nil
			if open and open.onClose then
				open.onClose()
			end
			local nextPrompt = table.remove(promptQueue, 1)
			if nextPrompt then
				showPrompt(nextPrompt[1], nextPrompt[2], nextPrompt[3])
			end
		end)
	end
	prompt.current = buttons
	prompt.titleText:SetText(title)
	local side = UI:P(4)
	local contentWidth = UI:Snap(PROMPT_WIDTH) - 2 * side
	prompt:SetWidth(UI:Snap(PROMPT_WIDTH))
	prompt.body:SetWidth(contentWidth - 2 * UI:P(PROMPT_PAD))
	prompt.body:SetText(body)
	local textHeight = prompt.body:GetStringHeight() or UI:P(14)
	prompt:SetHeight(UI:FitHeight(UI:Snap(UI:P(PROMPT_PAD) + textHeight + UI:P(10) + UI:P(PROMPT_BUTTON_H) + UI:P(PROMPT_PAD))))
	prompt:ClearAllPoints()
	prompt:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	local gap = UI:P(6)
	local count = #buttons
	local rowWidth = count * UI:P(PROMPT_BUTTON_W) + math.max(0, count - 1) * gap
	local startX = UI:Snap((contentWidth - rowWidth) / 2)
	for _, button in ipairs(prompt.buttons) do
		button:Hide()
	end
	local previous
	for index, entry in ipairs(buttons) do
		local button = prompt.buttons[index]
		if not button then
			button = UI:FlatButton(prompt.content, entry.text, PROMPT_BUTTON_W, PROMPT_BUTTON_H)
			prompt.buttons[index] = button
		end
		button:SetText(entry.text)
		button:SetScript("OnClick", function()
			prompt.current = nil
			if entry.onClick then
				entry.onClick()
			end
			prompt:Hide()
		end)
		button:ClearAllPoints()
		if not previous then
			button:SetPoint("BOTTOMLEFT", prompt.content, "BOTTOMLEFT", startX, UI:P(PROMPT_PAD))
		else
			button:SetPoint("LEFT", previous, "RIGHT", gap, 0)
		end
		button:Show()
		previous = button
	end
	prompt:Show()
end

function UI:Prompt(title, body, buttons)
	if prompt and prompt:IsShown() then
		promptQueue[#promptQueue + 1] = { title, body, buttons }
		return
	end
	showPrompt(title, body, buttons)
end

function UI:ItemTip(owner, link)
	if not link or link == "" then
		return
	end
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	GameTooltip:SetHyperlink(link)
	GameTooltip:Show()
end

function UI:NoteTip(owner, note)
	if not note or note == "" then
		return
	end
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	GameTooltip:AddLine("Note", 1, 1, 1)
	GameTooltip:AddLine(note, 0.9, 0.9, 0.9, true)
	GameTooltip:Show()
end

function UI:HideTip()
	GameTooltip:Hide()
end

function UI:ClassColor(classFile)
	local color = classFile and RAID_CLASS_COLORS[classFile]
	if not color then
		return 1, 1, 1
	end
	return color.r, color.g, color.b
end

function UI:DiffColor(diff)
	if diff == nil then
		return 0.6, 0.6, 0.6
	end
	if diff > 0 then
		return 0.2, 0.9, 0.3
	end
	if diff < 0 then
		return 0.95, 0.25, 0.2
	end
	return 0.7, 0.7, 0.7
end

function UI:DiffText(diff)
	if diff == nil then
		return ""
	end
	if diff > 0 then
		return "+" .. diff
	end
	return tostring(diff)
end
