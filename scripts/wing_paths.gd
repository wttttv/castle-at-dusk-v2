extends RefCounted

## Walkable surface runs in traversal order (left edge, height, length).
## Extra balconies on the first and last maps offer a route above the patrols.
const GARDEN := [
	Vector3(0,540,545), Vector3(598,510,260), Vector3(910,464,335),
	Vector3(1308,420,168), Vector3(1530,381,558),
	Vector3(2160,426,149), Vector3(2370,462,193), Vector3(2630,508,430),
	Vector3(3108,546,412), Vector3(3576,584,548),
	Vector3(4176,539,177), Vector3(4410,490,164), Vector3(4630,448,364),
	Vector3(5056,448,284), Vector3(5396,404,138), Vector3(5588,360,346),
	Vector3(6002,394,162), Vector3(6230,440,436), Vector3(6732,402,194),
	Vector3(6984,357,272), Vector3(7310,384,145), Vector3(7522,426,430),
	Vector3(8010,468,144), Vector3(8210,510,984)
]
const GARDEN_HIGH := [
	Vector3(250,482,115), Vector3(421,434,133), Vector3(591,382,236),
	Vector3(868,342,216), Vector3(1138,368,98),
	Vector3(2700,452,168), Vector3(2934,406,234), Vector3(3228,436,148),
	Vector3(3422,480,214), Vector3(3690,516,152),
	Vector3(6200,338,215), Vector3(6470,302,210), Vector3(6745,286,154),
]

# The ascent changes direction four times. Each return has several screenfuls
# of clear height over the preceding route. The tiny steps at the ends are one-way.
const CLOCK := [
	Vector3(0,1694,432), Vector3(486,1644,248), Vector3(784,1607,488),
	Vector3(1324,1564,156), Vector3(1536,1516,376), Vector3(1966,1466,204),
	Vector3(1996,1411,166), Vector3(1870,1358,166),
	Vector3(1428,1319,388), Vector3(1205,1275,166), Vector3(844,1234,306),
	Vector3(370,1194,422), Vector3(104,1148,215),
	Vector3(78,1092,166), Vector3(196,1038,172),
	Vector3(420,1002,444), Vector3(912,956,218), Vector3(1180,913,344),
	Vector3(1574,870,168), Vector3(1794,828,376),
	Vector3(1998,772,162), Vector3(1870,720,164),
	Vector3(1398,682,416), Vector3(1174,645,171), Vector3(778,610,344),
	Vector3(508,574,218), Vector3(70,536,386),
	Vector3(70,480,164), Vector3(180,428,190),
	Vector3(424,382,332), Vector3(810,342,285), Vector3(1148,302,1052)
]

# The three high jumps use marked updrafts. There is no power-up requirement.
const EYRIE := [
	Vector3(0,673,482), Vector3(540,628,168), Vector3(770,590,466),
	Vector3(1356,490,246), Vector3(1658,445,176), Vector3(1902,413,462),
	Vector3(2422,465,168), Vector3(2646,514,324), Vector3(3034,562,236),
	Vector3(3330,603,470), Vector3(3916,500,162), Vector3(4132,456,338),
	Vector3(4530,425,528), Vector3(5124,473,190), Vector3(5380,525,317),
	Vector3(5758,564,396), Vector3(6210,610,394), Vector3(6720,512,164),
	Vector3(6940,463,462), Vector3(7464,420,171), Vector3(7690,382,310),
	Vector3(8054,344,1056)
]
const EYRIE_HIGH := [
	Vector3(1992,356,178), Vector3(2228,306,160), Vector3(2450,315,195),
	Vector3(2702,360,164), Vector3(2924,412,216),
	Vector3(4520,370,190), Vector3(4736,324,201), Vector3(5002,339,260),
	Vector3(5310,382,175), Vector3(5532,430,168)
]
const MAPS := {12: GARDEN, 13: CLOCK, 14: EYRIE}
const BRANCHES := {12: GARDEN_HIGH, 13: [], 14: EYRIE_HIGH}
const WINDS := [2, 9, 16]
const FOES := {
	12: {0:"lance", 2:"lance", 4:"blade", 7:"lance", 8:"lance",
		9:"blade", 12:"mage", 13:"lance", 15:"blade", 17:"lance", 19:"lance", 21:"blade"},
	13: {0:"lance", 2:"blade", 4:"mage", 8:"hunter", 10:"blade", 11:"mage",
		14:"lance", 17:"blade", 19:"hunter", 22:"mage", 24:"blade", 26:"lance", 29:"blade"},
	14: {0:"lance", 2:"blade", 5:"mage", 7:"hunter", 9:"blade",
		12:"mage", 14:"lance", 15:"blade", 18:"blade", 20:"hunter"}
}
const DANGERS := {12: [0,4,7,9,12,17,21], 13: [2,8,11,14,19,22,26], 14: [5,7,12,15,18]}
const MIDPOINT := {12: 9, 13: 15, 14: 11}
const NAMES := {12: "Терновый сад", 13: "Звёздные часы", 14: "Воронье гнездо"}
