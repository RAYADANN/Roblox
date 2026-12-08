-- Assemble rider gear + board parts from uploaded FBX models (Open Cloud) into ReplicatedStorage.Assets.
-- Run in Studio Edit (execute_luau). META = assets/models/gear/gear_meta_min.json (centre/size of each mesh, Roblox axes,
-- centre measured from the R15 attachment point; for board parts - from the deck origin = centre of deck bottom).
-- Usage: replace __META__ with the JSON, run once per CATEGORY.
local HS = game:GetService("HttpService"); local IS = game:GetService("InsertService")
local META = HS:JSONDecode([[__META__]])
local SRC = { Helmets = 110895706932229, Goggles = 70937445528878, Backpacks = 88176651401853, Gloves = 116332170262193,
	Neck = 133086739143953, BoardParts_Rookie = 138468040169890, BoardParts_Pine = 93290493680766 }
