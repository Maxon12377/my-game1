--!strict
-- RusticMilitaryTheme (ModuleScript): ReplicatedStorage
-- Полевой металл: оливковая сталь, костяной текст, сигнальный красный, углы без скруглений.

local Theme = {}

local rgb = Color3.fromRGB

Theme.Colors = {
	Hull = rgb(20, 23, 15),
	Panel = rgb(36, 42, 27),
	PanelLight = rgb(56, 64, 40),
	Inset = rgb(11, 13, 8),
	Edge = rgb(104, 112, 78),
	Frost = rgb(226, 222, 202),
	Muted = rgb(154, 156, 128),
	Teal = rgb(201, 212, 106),
	TealDark = rgb(112, 128, 58),
	Coral = rgb(217, 83, 63),
	Lime = rgb(150, 214, 104),
	Gold = rgb(240, 235, 210),
	Violet = rgb(190, 198, 160),
	Steel = rgb(168, 170, 156),
}

Theme.Fonts = {
	Title = Enum.Font.GothamBold,
	Body = Enum.Font.Ubuntu,
	Number = Enum.Font.RobotoMono,
}

Theme.AspectRatio = 16 / 9
Theme.StrokeThickness = 1

local C = Theme.Colors

function Theme.stroke(target: GuiObject, color: Color3?, thickness: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or C.Edge
	s.Thickness = thickness or Theme.StrokeThickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.LineJoinMode = Enum.LineJoinMode.Miter
	s.Parent = target
	return s
end

local function shade(target: GuiObject, base: Color3)
	local gradient = target:FindFirstChildOfClass("UIGradient")
	if not gradient then
		local created = Instance.new("UIGradient")
		created.Rotation = 90
		created.Parent = target
		gradient = created
	end
	target.BackgroundColor3 = Color3.new(1, 1, 1)
	;(gradient :: UIGradient).Color = ColorSequence.new(base:Lerp(Color3.new(1, 1, 1), 0.12), base:Lerp(Color3.new(0, 0, 0), 0.35))
end

-- variant: "panel" (по умолчанию), "sunken" или "hull"
function Theme.ApplyPanelStyle(instance: GuiObject, variant: string?)
	local base = variant == "sunken" and C.Inset or variant == "hull" and C.Hull or C.Panel
	instance.BorderSizePixel = 0
	shade(instance, base)
	if not instance:FindFirstChildOfClass("UIStroke") then
		Theme.stroke(instance)
	end
end

-- state: "idle", "hover" или "selected"
function Theme.ApplyButtonStyle(button: GuiButton, state: string?)
	local base = state == "selected" and C.TealDark or state == "hover" and C.Edge or C.PanelLight
	button.BorderSizePixel = 0
	button.AutoButtonColor = false
	shade(button, base)
	if not button:FindFirstChildOfClass("UIStroke") then
		Theme.stroke(button)
	end
end

-- Корневой контейнер 16:9, вписанный в любой экран
function Theme.root(screenGui: ScreenGui): Frame
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundColor3 = C.Hull
	root.BorderSizePixel = 0

	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = Theme.AspectRatio
	ratio.AspectType = Enum.AspectType.FitWithinMaxSize
	ratio.Parent = root

	root.Parent = screenGui
	return root
end

function Theme.panel(parent: Instance, name: string, pos: UDim2, size: UDim2, color: Color3?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Position = pos
	f.Size = size
	Theme.ApplyPanelStyle(f, color == C.Inset and "sunken" or color == C.Hull and "hull" or "panel")

	local edge = Instance.new("Frame")
	edge.Name = "TopEdge"
	edge.Size = UDim2.new(1, 0, 0, 2)
	edge.BackgroundColor3 = C.Edge
	edge.BackgroundTransparency = 0.5
	edge.BorderSizePixel = 0
	edge.Parent = f

	f.Parent = parent
	return f
end

function Theme.label(parent: Instance, text: string, pos: UDim2, size: UDim2, color: Color3?, font: Enum.Font?): TextLabel
	local l = Instance.new("TextLabel")
	l.Position = pos
	l.Size = size
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextColor3 = color or C.Frost
	l.Font = font or Theme.Fonts.Body
	l.TextScaled = true
	l.TextXAlignment = Enum.TextXAlignment.Left

	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = 8
	limit.MaxTextSize = 28
	limit.Parent = l

	l.Parent = parent
	return l
end

function Theme.button(parent: Instance, text: string, pos: UDim2, size: UDim2): TextButton
	local b = Instance.new("TextButton")
	b.Name = text
	b.Position = pos
	b.Size = size
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundColor3 = C.PanelLight
	b.BorderSizePixel = 0
	Theme.stroke(b)

	local caption = Theme.label(b, text, UDim2.fromScale(0.05, 0.18), UDim2.fromScale(0.9, 0.64))
	caption.Name = "Caption"
	caption.TextXAlignment = Enum.TextXAlignment.Center

	b:SetAttribute("Selected", false)
	local function paint(hover: boolean)
		Theme.ApplyButtonStyle(b, b:GetAttribute("Selected") and "selected" or hover and "hover" or "idle")
	end
	paint(false)
	b.MouseEnter:Connect(function() paint(true) end)
	b.MouseLeave:Connect(function() paint(false) end)
	b:GetAttributeChangedSignal("Selected"):Connect(function() paint(false) end)

	b.Parent = parent
	return b
end

function Theme.textBox(parent: Instance, placeholder: string, pos: UDim2, size: UDim2): TextBox
	local t = Instance.new("TextBox")
	t.Position = pos
	t.Size = size
	t.BackgroundColor3 = C.Inset
	t.BorderSizePixel = 0
	t.Text = ""
	t.PlaceholderText = placeholder
	t.PlaceholderColor3 = C.Muted
	t.TextColor3 = C.Frost
	t.Font = Theme.Fonts.Body
	t.TextScaled = true
	t.ClearTextOnFocus = false
	Theme.stroke(t)

	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 22
	limit.Parent = t

	t.Parent = parent
	return t
end

return Theme
