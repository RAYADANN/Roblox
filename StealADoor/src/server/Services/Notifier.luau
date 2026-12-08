--!strict
-- Notifier (coder-systems): единая точка Notify (игроку) и ServerAnnouncement (всем). Тексты — англ.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local PetConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetConfig"))

local Notifier = {}

-- kind: "Info" | "Error" | "Success" | "Protect" | "Steal" | "Cash" … (ui выбирает стиль по kind)
function Notifier.Tell(player: Player, kind: string, text: string)
	Net.Notify.Fire(player, { kind = kind:sub(1, 32), text = text:sub(1, 200) })
end

function Notifier.Error(player: Player, text: string)
	Notifier.Tell(player, "Error", text)
end

-- Редкая распаковка / перерождение / x2 Luck — видит весь сервер.
function Notifier.Announce(kind: "Unpack" | "Luck" | "Rebirth", player: Player, petId: string?, mutation: string?, untilAt: number?)
	local pet = if petId then PetConfig.ById[petId] else nil
	Net.ServerAnnouncement.FireAll({
		kind = kind,
		player = player.DisplayName:sub(1, 32),
		pet = if pet then pet.Id else "",
		rarity = if pet then pet.Rarity :: any else nil,
		mutation = (mutation or "None") :: any,
		untilAt = untilAt or 0,
	})
end

-- Красивое число для текстов: 1234567 → "1.23M".
function Notifier.Money(n: number): string
	local abs = math.abs(n)
	local steps: { number } = { 1e12, 1e9, 1e6, 1e3 }
	local suffix: { string } = { "T", "B", "M", "K" }
	for i, v in steps do
		if abs >= v then
			local txt = ("$%.2f%s"):format(n / v, suffix[i]):gsub("%.?0+([KMBT])", "%1")
			return txt
		end
	end
	return "$" .. tostring(math.floor(n))
end

return Notifier
