-- Single-line and auto-wrapping multi-line labels. Labels can carry key pickers and colour pickers.
local Label = setmetatable({}, {__index = A.Base})
Label.__index = Label
A.Elements.Label = Label

function Label.New(container, idx, info)
	local UI = A.UI
	local wrap = info.DoesWrap == true
	local self = A.Base.New(container, "Label", idx, info, wrap and 0 or A.Row(22))
	setmetatable(self, Label)
	self.Value = info.Text or ""
	local props = {Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 1, 0)}
	if wrap then
		props.Size = UDim2.new(1, -8, 0, 0)
		props.AutomaticSize = Enum.AutomaticSize.Y
		props.TextWrapped = true
		props.TextYAlignment = Enum.TextYAlignment.Top
		props.TextTruncate = Enum.TextTruncate.None
	end
	self.Label = UI.Label(self.Holder, info.Text or "", "Body", 13, "Colors.Text", props)
	return self
end

function Label:SetText(t)
	self.Text = t
	self.Value = t
	self.Label.Text = t
	self.Entry.Name = t
end

function A.Mixin:AddLabel(a, b)
	if type(b) == "table" then
		return Label.New(self, a, b)
	end
	return Label.New(self, nil, {Text = a, DoesWrap = b == true})
end
