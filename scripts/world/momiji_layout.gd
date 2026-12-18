extends RefCounted
## Side-view coordinates in world pixels. Floor points and walkable edges drive both rendering and collision.
const FLOOR := [[0,256],
	[176,256],
	[272,296],
	[416,296],
	[416,330],
	[620,330],
	[620,258],
	[736,258],
	[832,296],
	[1480,296],
	[1480,330],
	[1720,330],
	[1720,296],
	[2064,296]]
# [x, top, width, debug name]
const DECKS := [
	[226,202,124,"maple_roost"],
	[365,242,82,"river_step"],
	[416,296,98,"lower_pier"],
	[514,258,106,"upper_pier"],
	[744,220,74,"pilgrim_step"],
	[852,184,108,"pine_roost"],
	[1000,152,174,"jade_terrace"],
	[1184,224,78,"rope_walk"],
	[1344,214,122,"west_gallery"],
	[1496,270,208,"floating_stage"],
	[1734,214,122,"east_gallery"],
]
const WATER := [[416,308,204],[1480,306,240]]
const SPAWN := Vector2(112, 256)
const ROOT := Vector2(54, 256)
const JADE := Vector2(1104, 152)
const SEAL := Vector2(1988, 296)
