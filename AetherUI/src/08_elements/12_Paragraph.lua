-- Titled rich-text description card.
local Para = setmetatable({}, {__index = A.Base})
Para.__index = Para
A.Elements.Paragraph = Para

function A.Mixin:AddParagraph(a, b)
	local UI = A.UI
	local info = type(a) == "table" and a or {Title = a, Text = b}
	local el = A.Base.New(self, "Paragraph", info.Idx, {Visible = info.Visible}, 0)
	setmetatable(el, Para)
	local card = UI.Surface(el.Holder, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y}, "Colors.Surface2", "Transparency.Surface2", 9)
	UI.Padding(card, 12, 10, 12, 10)
	UI.List(card, 4)
	el.TitleLabel = UI.Label(card, info.Title or "", "Bold", 13, "Colors.Text", {Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 1})
	el.TextLabel = UI.Label(card, info.Text or "", "Small", 12, "Colors.SubText", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		RichText = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextTruncate = Enum.TextTruncate.None,
		LayoutOrder = 2,
	})
	el.TitleLabel.Visible = (info.Title or "") ~= ""
	function el:SetTitle(t)
		self.TitleLabel.Text = t
		self.TitleLabel.Visible = t ~= ""
	end
	function el:SetText(t)
		self.TextLabel.Text = t
	end
	return el
end
