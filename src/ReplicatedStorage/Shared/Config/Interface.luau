--!strict
-- Screen UI layout and look, UI v4: flat cartoon with a thick ink outline
-- (design canvas "Mow It UI v4", https://claude.ai/artifact/HWJmgZ4JRiWU22EAMd86hb;
-- icon sources in design/art/ui-v4). One palette for the world signs and the
-- screen: cream panels, ink (#2A2018) outlines, flat fills with a hard lip
-- under buttons, no gloss. Colors is the world palette (billboards, confetti);
-- Theme names every screen surface so no script picks its own colour.
local function hex(value: string): Color3 return Color3.fromHex(value) end
local INK, CREAM, CARD = hex("2A2018"), hex("FBF3DF"), hex("FFF9EA")
return {
	Colors = {
		Ink = INK, Cream = CREAM,
		CreamShade = Color3.fromRGB(217, 199, 154), Track = Color3.fromRGB(228, 214, 174),
		Green = Color3.fromRGB(127, 166, 90), GreenShade = Color3.fromRGB(76, 133, 48),
		Leaf = Color3.fromRGB(183, 224, 140), Gold = Color3.fromRGB(242, 199, 92),
		Coral = Color3.fromRGB(199, 98, 63), Blue = Color3.fromRGB(63, 106, 151),
		Wood = Color3.fromRGB(169, 116, 79),
		Sky = Color3.fromRGB(99, 169, 209), Peach = Color3.fromRGB(223, 134, 94),
	},
	Theme = {
		Ink = INK,
		Surface = CREAM, SurfaceStroke = INK, Backdrop = hex("142016"), BackdropTransparency = 0.4,
		Header = hex("6FB533"), HeaderStroke = INK,
		Card = CARD, CardStroke = INK, QuestStroke = INK,
		Tile = CARD, TileStroke = INK,
		TileActive = hex("BFE88A"), TileActiveStroke = INK,
		TrackerStroke = INK, TrackerHeader = hex("6FB533"),
		Thumb = hex("DDEFF7"), ThumbLocked = hex("CFC4A6"),
		-- Text on cream panels is ink; text over the 3D world or on a coloured
		-- header is white with an ink rim (UiKit.OutlinedText).
		Text = INK, TextMuted = hex("5B4A38"), TextDark = INK, TextDanger = hex("A52D1E"),
		HudText = hex("FFFFFF"), HudCoins = hex("FFD84A"), HudClovers = hex("B9F06A"),
		Coins = hex("B06A08"), Clovers = hex("3F7426"), Stars = hex("C97A0C"),
		Track = hex("E9D9AE"), Fill = hex("6FB533"),
		Outline = INK, Badge = hex("D9432F"),
		-- Outline weights and corner radii: three of each, nothing in between.
		Line = { Thin = 2, Regular = 3, Heavy = 4 },
		Radius = { Small = 8, Medium = 13, Large = 20 },
		Lip = 0.78, -- transparency of the dark strip under a button's face
		-- Button styles: fill and label colour. Flat = no lip (states, not actions).
		Buttons = {
			Blue = { Fill = hex("3F8FD9"), Text = hex("FFFFFF"), Outlined = true },
			Purple = { Fill = hex("8E4FD0"), Text = hex("FFFFFF"), Outlined = true },
			Green = { Fill = hex("6FB533"), Text = INK },
			Gold = { Fill = hex("F2B33A"), Text = INK },
			Progress = { Fill = hex("BFE88A"), Text = INK, Flat = true },
			Close = { Fill = hex("D9432F"), Text = hex("FFFFFF"), Outlined = true },
			Muted = { Fill = hex("E9D9AE"), Text = INK },
			Poor = { Fill = hex("E9D9AE"), Text = hex("A52D1E"), Flat = true }, -- a price the player cannot pay yet
			Disabled = { Fill = hex("CFC4A6"), Text = hex("5B4A38"), Flat = true },
		},
		-- Pass cards: one flat colour each, title band a shade darker.
		Offers = {
			Gold = { Fill = hex("F7C75A"), Stroke = INK, Text = INK },
			Blue = { Fill = hex("6FA8E6"), Stroke = INK, Text = INK },
			Green = { Fill = hex("9CD45E"), Stroke = INK, Text = INK },
			Coral = { Fill = hex("EE8A7A"), Stroke = INK, Text = INK },
			Teal = { Fill = hex("E9D9AE"), Stroke = INK, Text = INK },
		},
		-- Window header colour per page family.
		Headers = {
			Crew = hex("3F8FD9"), Passes = hex("F2B33A"), Quests = hex("8E4FD0"), Rewards = hex("E0589E"),
			Garden = hex("6FB533"), Franchise = hex("F2B33A"), Equipment = hex("6FB533"),
			Admin = hex("7C8A91"),
		},
	},
	-- HUD menu tiles, top-left 2x2: flat colour, icon, outlined label inside.
	Navigation = {
		{ Page = "Crew", Label = "CREW", Icon = "Crew", Tint = hex("3F8FD9") },
		{ Page = "Shop", Label = "PASSES", Icon = "Passes", Tint = hex("F2B33A") },
		{ Page = "Jobs", Label = "QUESTS", Icon = "Quests", Tint = hex("8E4FD0") },
		{ Page = "Rewards", Label = "REWARDS", Icon = "Rewards", Tint = hex("E0589E") },
	},
	-- Pixel sizes are for a 900 px tall screen; Hud.Scale shrinks them on
	-- short screens (phones) so the left rail and panels still fit.
	PanelMaxSize = Vector2.new(1040, 800),
	MinTarget = 44,
	Hud = {
		DesignHeight = 900, MinScale = 0.7, Edge = 20, Top = 20,
		-- Windows shrink less than the HUD so their buttons stay near a finger's size.
		TouchMinScale = 0.85,
		-- Short screens (phones in landscape): tiles go to the top-left corner,
		-- level/currencies/storage to one row at the top, the quest card sits
		-- under weather and fuel. The bottom corners belong to the thumbstick
		-- and the jump button.
		CompactHeight = 500, CompactRailTop = 4, CompactTrackerTop = 144, CompactStatWidth = 150,
		Tile = 104, TileGap = 10, TileIcon = 70,
		RailTop = 160,
		-- Left rail readouts under the tiles: icon + outlined value.
		Stat = Vector2.new(218, 54), StatIcon = 52, StatText = 38, StatGap = 6,
		Status = Vector2.new(146, 50), StatusIcon = 38, StatusText = 22, StatusGap = 10,
		Tracker = Vector2.new(300, 214), TrackerTop = 154, TrackerHeader = 50,
		Badge = Vector2.new(30, 30),
		WindowInset = 0, HeaderHeight = 76, HeaderIcon = 62, ButtonHeight = 48, HeaderBalance = 250,
		CompactHeaderHeight = 54,
		-- The one banner slot (storage full / the yard's next step): top center.
		BannerTop = 20, CompactBannerTop = 64, CompactNotifyTop = 110, NotifyTop = 84,
		RewardTile = Vector2.new(92, 150),
		CoreHotbarHeight = 80,
	},
	Passes = { Upper = 3, UpperHeight = 300, LowerHeight = 196, Gap = 14, Icon = 104, WideIcon = 96, CompactWidth = 620 },
	-- Item grids (equipment, storage, automation): smallest card width and height.
	Cards = { MinWidth = 168, Height = 252, CompactHeight = 226, Gap = 12 },
	-- The hotbar and backpack keep the classic dark look (not redesigned with
	-- UI v4, by the owner's choice), so they carry their own colours.
	Backpack = {
		Slot = 60, Gap = 5, HotbarSlots = 9, Bottom = 8, Radius = 8,
		Fill = hex("0B2E3D"), FillTransparency = 0.12, PanelTransparency = 0.06, Selected = hex("35DDF4"),
		SlotStroke = hex("2C8097"), FilterWidth = 70, FilterHeight = 30,
		Panel = hex("073746"), PanelStroke = hex("31D7EB"), Field = hex("0F495B"), FieldStroke = hex("2C8097"),
		Text = hex("FFFFFF"), TextMuted = hex("A6CBD7"), Outline = hex("1B2452"),
		FilterOn = hex("1F94E9"), FilterOnText = hex("071A28"), FilterOff = hex("28687A"),
		Card = Vector2.new(76, 98), -- backpack cells: icon with the name under it
		Inventory = Vector2.new(9 * 65 + 15, 300), Filters = { "All", "Tools", "Crew" },
		Rarity = { Common = hex("A6CBD7"), Uncommon = hex("8DD737"), Rare = hex("35B6FF"), Epic = hex("C066FF"), Legendary = hex("FFB721"), Mythic = hex("FF4D6D"), Secret = hex("FFFFFF") },
	},
	-- Uploaded from design/art/ui-v4 (ids written by tools/write-ui-images.py).
	Images = require(script.Parent.UiImages),
}
