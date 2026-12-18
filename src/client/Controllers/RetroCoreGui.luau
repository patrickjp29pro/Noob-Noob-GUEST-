--!strict
-- Hides modern touches that break the 2006-2008 feel. Kept small on purpose;
-- the retro HUD itself is built in a later step.

local StarterGui = game:GetService("StarterGui")

local RetroCoreGui = {}

function RetroCoreGui.start()
	-- Emotes and the modern backpack bar did not exist back then.
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, false)
	end)
end

return RetroCoreGui
