-- Hides the system cursor over the UI and draws nothing (useful with games that draw their own).
A.Cursor.Register("Hidden", {
	Hotspot = Vector2.zero,
	Hidden = true,
	Build = function() end,
})
