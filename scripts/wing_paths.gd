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
# The bell foundry has three long galleries, linked by short ladder-like
# landings. The high shelf in the middle is a safe altar, facing west.
const BELFRY := [
	Vector3(0,1376,456), Vector3(510,1330,222), Vector3(784,1284,398),
	Vector3(1236,1244,170), Vector3(1458,1205,352), Vector3(1862,1156,200),
	Vector3(2114,1114,386), Vector3(2298,1058,178), Vector3(2168,1004,194),
	Vector3(1920,965,196), Vector3(1458,925,410), Vector3(1198,884,206),
	Vector3(761,842,385), Vector3(532,793,177), Vector3(84,746,396),
	Vector3(72,692,173), Vector3(184,638,184), Vector3(422,595,318),
	Vector3(794,546,198), Vector3(1044,507,362), Vector3(1460,464,158),
	Vector3(1668,412,996)
]
# Tall vaults in the archive have wind lifts in the reading desks. The
# crossed route returns to the north side twice, always above the last row.
const ARCHIVE := [
	Vector3(0,1770,430), Vector3(480,1724,215), Vector3(748,1680,396),
	Vector3(1256,1574,162), Vector3(1474,1530,378), Vector3(1672,1475,175),
	Vector3(1544,1421,170), Vector3(1110,1376,378), Vector3(836,1334,218),
	Vector3(376,1291,408), Vector3(112,1243,212), Vector3(70,1189,176),
	Vector3(191,1134,190), Vector3(432,1092,388), Vector3(934,984,218),
	Vector3(1204,935,298), Vector3(1556,893,294), Vector3(1682,837,156),
	Vector3(1558,782,190), Vector3(1108,740,396), Vector3(852,697,208),
	Vector3(425,653,374), Vector3(78,609,289), Vector3(72,554,180),
	Vector3(196,500,174), Vector3(420,463,256), Vector3(780,361,1096)
]
# Narrow ice bridges surround a wider central landing and a final gauntlet.
const SPIRE := [
	Vector3(0,1844,454), Vector3(508,1798,302), Vector3(870,1750,174),
	Vector3(1096,1704,344), Vector3(1498,1658,146), Vector3(1702,1614,420),
	Vector3(1954,1558,152), Vector3(1836,1502,180), Vector3(1578,1453,206),
	Vector3(1114,1409,404), Vector3(886,1365,176), Vector3(484,1320,350),
	Vector3(98,1276,332), Vector3(84,1222,172), Vector3(208,1166,174),
	Vector3(438,1121,364), Vector3(856,1076,446), Vector3(1356,1033,172),
	Vector3(1582,990,224), Vector3(1862,942,260), Vector3(1934,888,174),
	Vector3(1802,833,196), Vector3(1362,792,388), Vector3(1104,749,200),
	Vector3(674,703,376), Vector3(420,658,202), Vector3(86,614,280),
	Vector3(68,559,165), Vector3(182,505,194), Vector3(432,459,368),
	Vector3(858,414,164), Vector3(1078,365,1078)
]
const MAPS := {12: GARDEN, 13: CLOCK, 14: EYRIE, 15: BELFRY, 16: ARCHIVE, 17: SPIRE}
const BRANCHES := {12: GARDEN_HIGH, 13: [], 14: EYRIE_HIGH, 15: [], 16: [], 17: []}
const WINDS := [2, 9, 16]
const LIFTS := {14: WINDS, 16: [2, 13, 25]}
const TOWERS := [13, 15, 16, 17]
const PENDULUMS := [3, 13, 15, 17]
const FOES := {
	12: {0:"lance", 2:"lance", 4:"blade", 7:"lance", 8:"lance",
		9:"blade", 12:"mage", 13:"lance", 15:"blade", 17:"lance", 19:"lance", 21:"blade"},
	13: {0:"lance", 2:"blade", 4:"mage", 8:"hunter", 10:"blade", 11:"mage",
		14:"lance", 17:"blade", 19:"hunter", 22:"mage", 24:"blade", 26:"lance", 29:"blade"},
	14: {0:"lance", 2:"blade", 5:"mage", 7:"hunter", 9:"blade",
		12:"mage", 14:"lance", 15:"blade", 18:"blade", 20:"hunter"},
	15: {0:"lance", 2:"blade", 4:"lance", 6:"mage", 9:"lance", 12:"blade",
		14:"lance", 17:"blade", 19:"mage"},
	16: {0:"blade", 2:"lance", 4:"mage", 7:"hunter", 9:"blade", 15:"lance",
		16:"mage", 19:"blade", 21:"hunter", 22:"lance", 25:"blade"},
	17: {0:"lance", 1:"hunter", 3:"mage", 5:"blade", 9:"hunter", 11:"blade",
		12:"mage", 15:"lance", 18:"lance", 19:"blade", 22:"hunter", 24:"mage",
		26:"blade", 29:"hunter"}
}
const DANGERS := {12: [0,4,7,9,12,17,21], 13: [2,8,11,14,19,22,26], 14: [5,7,12,15,18],
	15: [2,6,12,17], 16: [1,4,7,9,16,19,21], 17: [1,3,5,9,11,15,22,24,26,29]}
const MIDPOINT := {12: 9, 13: 15, 14: 11, 15: 10, 16: 13, 17: 16}
const NAMES := {12: "Терновый сад", 13: "Звёздные часы", 14: "Воронье гнездо",
	15: "Медная звонница", 16: "Лунный архив", 17: "Ледяной шпиль"}
