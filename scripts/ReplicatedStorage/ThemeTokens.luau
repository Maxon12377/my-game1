-- ThemeTokens (ModuleScript): ReplicatedStorage
-- Обсидиан и тёмный фиолет. Размеры заданы в "макетных пикселях", UIScale подгоняет их под экран.

local Theme = {}
local hex = Color3.fromHex

Theme.Colors = {
	Hull = hex("#0E0A14"),
	Panel = hex("#181122"),
	Card = hex("#241933"),
	Hover = hex("#3B2654"),
	Active = hex("#5C3485"),
	Edge = hex("#4A3366"),
	Inset = hex("#09060E"),
	Text = hex("#C8BED6"),
	Muted = hex("#8F82A3"),
	White = hex("#F4F0FA"),
	Coin = hex("#F2C94C"),
	Cash = hex("#6EE7B7"),
	Lavender = hex("#D9A7FF"),
	Promo = hex("#4CE87A"),
	Danger = hex("#E0657A"),
}
Theme.Fonts = { Title = Enum.Font.GothamBold, Body = Enum.Font.Gotham }
Theme.DesignSize = Vector2.new(1212, 760)

local C = Theme.Colors

local function child(target, class)
	local found = target:FindFirstChildOfClass(class)
	if not found then
		found = Instance.new(class)
		found.Parent = target
	end
	return found
end

function Theme.stroke(target, color, thickness)
	local s = child(target, "UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.LineJoinMode = Enum.LineJoinMode.Miter
	s.Color = color or C.Edge
	s.Thickness = thickness or 1
	return s
end

-- BackgroundColor3 белый, цвет целиком задаёт вертикальный градиент
local function shade(target, base, light, dark)
	target.BackgroundColor3 = Color3.new(1, 1, 1)
	local g = child(target, "UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(base:Lerp(Color3.new(1, 1, 1), light), base:Lerp(Color3.new(0, 0, 0), dark))
end

-- variant: "panel" | "card" | "sunken" | "hull"
function Theme.ApplyPanelStyle(target, variant)
	local bases = { panel = C.Panel, card = C.Card, sunken = C.Inset, hull = C.Hull }
	variant = variant or "panel"
	target.BorderSizePixel = 0
	child(target, "UICorner").CornerRadius = UDim.new(0, 2)
	shade(target, bases[variant], variant == "card" and 0.07 or 0.03, 0.22)
	Theme.stroke(target, variant == "sunken" and C.Inset or C.Edge, variant == "card" and 2 or 1)
end

-- state: "idle" | "hover" | "selected" | "action" | "disabled"
function Theme.ApplyButtonStyle(button, state)
	local bases = { idle = C.Card, hover = C.Hover, selected = C.Active, action = C.Hover, disabled = C.Panel }
	state = state or "idle"
	button.BorderSizePixel = 0
	button.AutoButtonColor = false
	child(button, "UICorner").CornerRadius = UDim.new(0, 2)
	shade(button, bases[state], 0.12, 0.3)
	Theme.stroke(button, (state == "selected" or state == "action") and C.Lavender:Lerp(C.Edge, 0.6) or C.Edge)
end

function Theme.frame(parent, variant, pos, size, name)
	local f = Instance.new("Frame")
	f.Name = name or "Frame"
	f.Position, f.Size = pos, size
	f.BorderSizePixel = 0
	if variant then
		Theme.ApplyPanelStyle(f, variant)
	else
		f.BackgroundTransparency = 1
	end
	f.Parent = parent
	return f
end

function Theme.label(parent, text, pos, size, color, textSize, align, font)
	local l = Instance.new("TextLabel")
	l.Position, l.Size = pos, size
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextColor3 = color or C.Text
	l.TextSize = textSize or 14
	l.Font = font or Theme.Fonts.Body
	l.TextXAlignment = align or Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = parent
	return l
end

-- Атрибуты Selected / Action / Disabled перекрашивают кнопку сами
function Theme.button(parent, text, pos, size, textSize)
	local b = Instance.new("TextButton")
	b.Name = text
	b.Position, b.Size = pos, size
	b.Text = ""
	local caption = Theme.label(b, text, UDim2.fromOffset(4, 0), UDim2.new(1, -8, 1, 0),
		C.White, textSize or 14, Enum.TextXAlignment.Center)
	caption.Name = "Caption"

	local hover = false
	local function paint()
		Theme.ApplyButtonStyle(b, b:GetAttribute("Disabled") and "disabled"
			or b:GetAttribute("Selected") and "selected"
			or hover and "hover"
			or b:GetAttribute("Action") and "action"
			or "idle")
	end
	b.MouseEnter:Connect(function() hover = true paint() end)
	b.MouseLeave:Connect(function() hover = false paint() end)
	b.AttributeChanged:Connect(paint)
	paint()
	b.Parent = parent
	return b
end

function Theme.textBox(parent, placeholder, pos, size)
	local t = Instance.new("TextBox")
	t.Position, t.Size = pos, size
	t.Text = ""
	t.PlaceholderText = placeholder
	t.PlaceholderColor3 = C.Muted
	t.TextColor3 = C.White
	t.Font = Theme.Fonts.Body
	t.TextSize = 14
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.ClearTextOnFocus = false
	t.ClipsDescendants = true
	-- без UIGradient: он перекрасил бы и сам текст
	t.BackgroundColor3 = C.Inset
	t.BorderSizePixel = 0
	child(t, "UICorner").CornerRadius = UDim.new(0, 2)
	Theme.stroke(t, C.Edge)
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 8)
	padding.Parent = t
	t.Parent = parent
	return t
end

-- ScrollingFrame со списком; CanvasSize считается вручную с учётом UIScale
function Theme.scroller(parent, pos, size, grid)
	local s = Instance.new("ScrollingFrame")
	s.Position, s.Size = pos, size
	s.BackgroundColor3 = C.Inset
	s.BackgroundTransparency = 0.3
	s.BorderSizePixel = 0
	s.ScrollBarThickness = 8
	s.ScrollBarImageColor3 = C.Edge
	s.ScrollingDirection = Enum.ScrollingDirection.Y
	s.CanvasSize = UDim2.new()
	local layout = Instance.new(grid and "UIGridLayout" or "UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = s
	s.Parent = parent

	local function fit()
		local gui = s:FindFirstAncestorOfClass("ScreenGui")
		local scale = gui and gui:FindFirstChildWhichIsA("UIScale", true)
		s.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y / (scale and scale.Scale or 1) + 4)
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
	return s, layout
end

-- Корневой контейнер на всю ширину: макет не меньше DesignSize, затем масштаб
function Theme.root(screenGui)
	local root = Theme.frame(screenGui, nil, UDim2.new(), UDim2.fromScale(1, 1), "Root")
	local scale = Instance.new("UIScale")
	scale.Parent = root
	local function fit()
		local size = screenGui.AbsoluteSize
		if size.X < 1 or size.Y < 1 then return end
		scale.Scale = math.min(size.X / Theme.DesignSize.X, size.Y / Theme.DesignSize.Y)
		root.Size = UDim2.fromOffset(size.X / scale.Scale, size.Y / scale.Scale)
	end
	screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	return root
end

return Theme
