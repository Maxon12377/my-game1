--!strict
-- UITheme (ModuleScript): ReplicatedStorage/Shared
-- Стиль «арктическая станция»: холодная сталь, прямые углы, светлая кромка сверху.

local UITheme = {}

local rgb = Color3.fromRGB

UITheme.Colors = {
	Hull = rgb(16, 28, 36),
	Panel = rgb(27, 46, 56),
	PanelLight = rgb(39, 64, 76),
	Inset = rgb(10, 19, 24),
	Edge = rgb(78, 110, 122),
	Frost = rgb(220, 236, 239),
	Muted = rgb(134, 166, 176),
	Teal = rgb(47, 166, 160),
	TealDark = rgb(24, 104, 106),
	Coral = rgb(224, 82, 92),
	Lime = rgb(170, 220, 92),
	Gold = rgb(240, 198, 84),
	Violet = rgb(156, 134, 232),
	Steel = rgb(160, 178, 188),
}

UITheme.Fonts = {
	Title = Enum.Font.GothamBold,
	Body = Enum.Font.Ubuntu,
	Number = Enum.Font.RobotoMono,
}

UITheme.AspectRatio = 16 / 9
UITheme.StrokeThickness = 1

local C = UITheme.Colors

function UITheme.stroke(target: GuiObject, color: Color3?, thickness: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or C.Edge
	s.Thickness = thickness or UITheme.StrokeThickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.LineJoinMode = Enum.LineJoinMode.Miter
	s.Parent = target
	return s
end

-- Корневой контейнер 16:9, вписанный в любой экран
function UITheme.root(screenGui: ScreenGui): Frame
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundColor3 = C.Hull
	root.BorderSizePixel = 0

	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = UITheme.AspectRatio
	ratio.AspectType = Enum.AspectType.FitWithinMaxSize
	ratio.Parent = root

	root.Parent = screenGui
	return root
end

function UITheme.panel(parent: Instance, name: string, pos: UDim2, size: UDim2, color: Color3?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Position = pos
	f.Size = size
	f.BackgroundColor3 = color or C.Panel
	f.BorderSizePixel = 0
	UITheme.stroke(f)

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

function UITheme.label(parent: Instance, text: string, pos: UDim2, size: UDim2, color: Color3?, font: Enum.Font?): TextLabel
	local l = Instance.new("TextLabel")
	l.Position = pos
	l.Size = size
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextColor3 = color or C.Frost
	l.Font = font or UITheme.Fonts.Body
	l.TextScaled = true
	l.TextXAlignment = Enum.TextXAlignment.Left

	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = 8
	limit.MaxTextSize = 28
	limit.Parent = l

	l.Parent = parent
	return l
end

function UITheme.button(parent: Instance, text: string, pos: UDim2, size: UDim2): TextButton
	local b = Instance.new("TextButton")
	b.Name = text
	b.Position = pos
	b.Size = size
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundColor3 = C.PanelLight
	b.BorderSizePixel = 0
	UITheme.stroke(b)

	local caption = UITheme.label(b, text, UDim2.fromScale(0.05, 0.18), UDim2.fromScale(0.9, 0.64))
	caption.Name = "Caption"
	caption.TextXAlignment = Enum.TextXAlignment.Center

	b:SetAttribute("Selected", false)
	local function paint(hover: boolean)
		if b:GetAttribute("Selected") then
			b.BackgroundColor3 = C.TealDark
		elseif hover then
			b.BackgroundColor3 = C.Edge
		else
			b.BackgroundColor3 = C.PanelLight
		end
	end
	b.MouseEnter:Connect(function() paint(true) end)
	b.MouseLeave:Connect(function() paint(false) end)
	b:GetAttributeChangedSignal("Selected"):Connect(function() paint(false) end)

	b.Parent = parent
	return b
end

function UITheme.textBox(parent: Instance, placeholder: string, pos: UDim2, size: UDim2): TextBox
	local t = Instance.new("TextBox")
	t.Position = pos
	t.Size = size
	t.BackgroundColor3 = C.Inset
	t.BorderSizePixel = 0
	t.Text = ""
	t.PlaceholderText = placeholder
	t.PlaceholderColor3 = C.Muted
	t.TextColor3 = C.Frost
	t.Font = UITheme.Fonts.Body
	t.TextScaled = true
	t.ClearTextOnFocus = false
	UITheme.stroke(t)

	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 22
	limit.Parent = t

	t.Parent = parent
	return t
end

return UITheme
