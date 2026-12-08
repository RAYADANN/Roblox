-- anime heroes. each one names the strike it hits with.
--
-- shops, unlocks and the equipped-hero attribute do not read this yet. it is the
-- roster the attacks belong to, so a strike can be pointed at a person instead of
-- living only as a debug button.
local Heroes = {
	Roster = {
		Tanjiro = { Id = "Tanjiro", Strike = "Tanjiro" },
		Deku = { Id = "Deku", Strike = "Deku" },
		Zoro = { Id = "Zoro", Strike = "Zoro" },
		Naruto = { Id = "Naruto", Strike = "Naruto" },
		Denji = { Id = "Denji", Strike = "Denji" },
		Killua = { Id = "Killua", Strike = "Killua" },
		Sasuke = { Id = "Sasuke", Strike = "Sasuke" },
		Luffy = { Id = "Luffy", Strike = "Luffy" },
		Ichigo = { Id = "Ichigo", Strike = "Ichigo" },
		Levi = { Id = "Levi", Strike = "Levi" },
		Itachi = { Id = "Itachi", Strike = "Itachi" },
		Vegeta = { Id = "Vegeta", Strike = "Vegeta" },
		Goku = { Id = "Goku", Strike = "Goku" },
		Gojo = { Id = "Gojo", Strike = "Wide" },
		Sukuna = { Id = "Sukuna", Strike = "Sukuna" },
		Saitama = { Id = "Saitama", Strike = "Saitama" },
		Eren = { Id = "Eren", Strike = "Eren" },
		Jinwoo = { Id = "Jinwoo", Strike = "Jinwoo" },
	},
}

function Heroes.Get(id: string)
	return Heroes.Roster[id]
end

return Heroes
