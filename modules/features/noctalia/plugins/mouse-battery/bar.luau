--!nonstrict
-- The kernel has no Logitech Bolt support, so UPower never sees the mouse.

local LOW = 20

noctalia.setUpdateInterval(10 * 60 * 1000)

barWidget.setGlyph("mouse")
barWidget.setGlyphColor("error")
barWidget.setVisible(false)

function update()
	noctalia.runAsync({ "solaar", "show" }, function(result)
		local percent = tonumber(string.match(result.stdout, "Battery: (%d+)%%"))
		-- A switched-off mouse reports no percentage; keep the last one.
		if percent then
			barWidget.setText(percent .. "%")
			barWidget.setVisible(percent < LOW)
		end
	end)
end

update()
