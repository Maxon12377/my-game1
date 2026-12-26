-- ModuleScript с именем Windows -> ReplicatedStorage
-- Одновременно открыто только одно окно
local Windows = {}
local list = {}

function Windows.add(window)
	table.insert(list, window)
	window:GetPropertyChangedSignal("Visible"):Connect(function()
		if not window.Visible then return end
		for _, other in ipairs(list) do
			if other ~= window then
				other.Visible = false
			end
		end
	end)
end

-- открыто ли сейчас хоть одно окно
function Windows.isOpen()
	for _, window in ipairs(list) do
		if window.Visible then return true end
	end
	return false
end

return Windows