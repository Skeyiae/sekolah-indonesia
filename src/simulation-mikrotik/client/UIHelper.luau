-- UIHelper.luau
-- Helper functions for UI interactions (mobile + desktop support)

local UIHelper = {}

-- Connect button click handler with both PC and Mobile support
-- Usage: UIHelper.ConnectButton(button, function() ... end)
function UIHelper.ConnectButton(button: TextButton | ImageButton, callback: () -> ())
	if not button then
		warn("[UIHelper] ConnectButton called with nil button")
		return
	end
	
	-- PC/Desktop support
	button.MouseButton1Click:Connect(callback)
	
	-- Mobile/Touch/Console support
	button.Activated:Connect(callback)
end

-- Connect multiple buttons at once
-- Usage: UIHelper.ConnectButtons({btn1 = func1, btn2 = func2})
function UIHelper.ConnectButtons(buttons: {[TextButton | ImageButton]: () -> ()})
	for button, callback in pairs(buttons) do
		UIHelper.ConnectButton(button, callback)
	end
end

return UIHelper
