extends RefCounted
## One table drives runtime layouts, map bounds and designer markers.
## Each of the 16 rooms features a distinct signature architectural structure (suspension bridges, enclosed multi-story
## buildings, double underground tunnels, cliff grottoes, Gothic clerestories, aqueducts, and gatehouse keeps).
const REGIONS := ["Làng ven thành","Đền cổ","Kinh thành (Bản đầy đủ)"]
const NAMES := {
	"1A":"Đường vào làng", "1B":"Sân làng", "1C":"Trạm gác", "1D":"Nhà hai tầng", "1E":"Hầm bí mật",
	"2A":"Sân trước", "2B":"Mái đền", "2C":"Hầm mộ", "2D":"Chính điện", "2E":"Đỉnh mái cao", "2F":"Tháp chuông"
}
const CHECKPOINTS := {"1B":1,"1C":2,"2A":3,"2D":4}
const FAST := ["1B","2A","2D"]
const SECRETS := ["1E","2F"]
const ARENAS := ["1C","2F"]
const CHAPTER := {
	"1A":{
		# Signature Architecture: Stepped Village Hill + Catenary Suspension Chain Bridge over Gorge + 3-Story Enclosed Timber Watchtower
		"w":3328, "top":-184, "bottom":396, "art":0,
		"ground":[[0,272,256],[272,880,288],[880,1136,264],[1136,1776,288],[1776,2368,256],[2368,2864,336],[2864,3328,256]],
		"stairs":[[272,256,352,288,"moss"],[800,288,880,264,"moss"],[1136,264,1200,288,"moss"],[1696,288,1776,256,"moss"],[2304,256,2368,336,"moss"],[2864,336,2928,256,"moss"]],
		"solids":[
			[2224,88,32,80,"wood"],
			[2912,-32,24,224,"wood"],[3208,-32,24,272,"wood"],
			[2936,144,184,24,"wood"],[3016,48,192,24,"wood"],[2896,-56,352,24,"wood"]
		],
		"ports":[[2096,256,"1B",""]],
		"decks":[
			[416,248,112],[584,208,128],[1208,248,104],[1344,208,144],[1512,160,120],[1656,200,120],
			[1744,136,128],[1912,104,136],[2080,104,136],
			[2392,176,160],[2568,176,160],[2744,184,136],
			[3128,192,80],[2944,96,72]
		],
		"pools":[[480,576],[1248,1360]],
		"lanterns":[[1496,220]],
		"caches":[[1592,160,"cache_1A","blade","Đá Mài Cổ (Đồi Làng)   •   Sức chém +2 (Rèn thêm tại 1B)"]],
		"foes":[
			["goblin",740,288],["goblin",1040,264],["spore",1420,288],["eye",1620,188],["goblin",1920,256],
			["spore",2616,336],["eye",2616,136],["elite_goblin",3064,256],["blade_duelist",3024,144]
		],
		"decor":[
			["tree",56,284],["sign",236,38],["palisade_stakes",376,48,289],["mill",640,280],["abandoned_cart",782,58,289],["tree",1044,236],["watch",1572,132],["tree",1830,224],["stockade",2096,232],
			["mill",2616,264,337],["lantern",3040,16,192],["lantern",3088,16,96],["tree",3280,188,257]
		],
		"tips":[[0,"A / D  Di chuyển   •   Space  Nhảy đôi"],[620,"J  Combo 3 nhát   •   W + J  Chém lên"],[900,"L  Đỡ chuẩn khi địch lóe vàng nạp Linh lực"],[1420,"S + J trên không   •   Chém xuống bật nảy (Pogo)"],[1760,"Shift  Lướt né   •   Giữ R  Tụ Linh lực hồi máu"]]
	},
	"1B":{
		# Signature Architecture: Village Well Plaza + Stone River Viaduct + 2-Story Enclosed Timber-and-Stone Forge Foundry with Central Chimney
		"w":3584, "top":-184, "art":0, "cp":264,
		"ground":[[0,368,256],[368,568,272],[568,768,264],[768,2176,288],[2176,3584,272]],
		"stairs":[[368,256,432,272,"moss"],[520,272,568,264,"moss"],[768,264,848,288,"moss"],[2112,288,2176,272,"moss"]],
		"solids":[
			[2480,96,32,80,"wood"],
			[2640,16,24,192,"wood"],[3008,-48,40,256,"brick"],[3400,16,24,192,"wood"],
			[2664,152,216,24,"wood"],[3048,152,240,24,"wood"],[3048,56,232,24,"brick"],
			[2624,-8,384,24,"wood"],[3280,-8,160,24,"wood"]
		],
		"pools":[[1584,1968]],
		"ports":[[64,256,"1A",""],[648,264,"1D","seal"],[1128,288,"1E","crack"],[2352,272,"1C",""]],
		"decks":[
			[864,244,112],[1000,200,128],[1168,160,128],[1328,224,112],[2064,192,144],
			[1480,168,128],[1648,120,144],[1832,120,144],[2264,136,136],
			[2896,216,96],[3296,104,96]
		],
		"breaks":[[2144,136,24,56,"break1B","wood"]],
		"caches":[[2188,192,"cache_1B","vital","Bùa Trấn Hồn   •   Thể lực tối đa +10"]],
		"decor":[
			["mill",8,248],["prisoner_crates",142,44,257],["tree",360,220],["village_well",474,52,273],["house",648,256],["abandoned_cart",736,64,265],["tree",960,244],["watch",1232,132],["tree",2008,192,289],["stockade",2352,244],
			["prisoner_crates",2824,48,273],["lantern",2768,16,204],["lantern",3176,16,204],["abandoned_cart",3224,62,273],["tree",3504,204,273]
		],
		"foes":[["spore",1376,224],["eye",1760,72],["goblin",2224,272],["goblin",2816,272],["elite_goblin",3200,272],["blade_duelist",2768,152],["stone_sentinel",3160,152],["eye",2920,108]],
		"note":[1224,160,"Mẹ dặn nấp sau bức tường đá dưới chân tháp canh. Con đếm tới một trăm rồi mà mẹ chưa quay lại."],
		"tips":[[0,"F tại đèn lửa xanh để nghỉ và lưu   •   M  Bản đồ thế giới"],[540,""]]
	},
	"1C":{
		# Signature Architecture: Palisade Boss Arena + Elevated Crenelated Fortress Rampart Walk + Double Wall-Jump Stone Keep Chimney
		"w":2880, "top":-208, "art":0, "cp":264,
		"ground":[[0,368,256],[368,1488,288],[1488,2880,264]],
		"stairs":[[368,256,448,288,"moss"],[1424,288,1488,264,"moss"]],
		"solids":[
			[1520,16,24,208,"brick"],[1624,48,24,176,"brick"],[1904,96,32,80,"brick"],
			[1936,104,384,32,"brick"],
			[2416,-64,24,256,"brick"],[2528,-32,24,280,"brick"],[2528,-64,256,32,"brick"]
		],
		"wall_marks":[[1544,16,224,1],[1624,48,224,-1],[2440,-64,192,1],[2528,-32,248,-1]],
		"ports":[[64,256,"1B",""],[1568,264,"1B","bridge"],[1776,264,"2A","seal"]],
		"decks":[[528,224,208],[1168,224,176],[1624,48,168],[1808,80,88],[2328,168,80]],
		"caches":[[1728,48,"cache_1C","flask","Bình Linh Khí Cổ   •   Tụ khí hồi máu +5"]],
		"foes":[["goblin",2120,264],["stone_sentinel",2136,104],["blade_duelist",2680,264],["eye",2656,-96]],
		"decor":[
			["stockade",64,236],["palisade_stakes",186,56,257],["palisade_stakes",328,56,257],["tree",396,184],["palisade_stakes",468,56,289],["watch",772,184],["stockade",1096,284],["palisade_stakes",1344,56,289],["lamp",1392,40],["crystal",1680,34,49],["stockade",1776,214,265],["crystal",1828,42,265],
			["palisade_stakes",2296,56,265],["lamp",2656,38,-63],["stockade",2784,224,265]
		],
		"waves":[["goblin","spore"],["executioner"]], "arena":"Đao Phủ"
	},
	"1D":{
		# Signature Architecture: Complete 3-Story Divided Timber Warehouse Interior (solid oak slabs, stairwells, diagonal stairs, partition doors & skylight)
		"w":2240, "top":-120, "art":3,
		"ground":[[0,768,288],[768,1472,304],[1472,2000,320],[2000,2240,304]],
		"stairs":[[768,288,832,304,"wood"],[1472,304,1536,320,"wood"],[1936,320,2000,304,"wood"]],
		"solids":[
			[0,-120,688,40,"wood"],[944,-120,1296,40,"wood"],[0,-80,48,352,"wood"],[2192,-80,48,368,"wood"],
			[576,144,672,24,"wood"],[760,48,384,24,"wood"],[1328,128,32,80,"wood"],
			[1440,184,336,24,"wood"],[1560,72,480,24,"wood"],[1920,96,24,160,"wood"]
		],
		"ports":[[72,288,"1B",""],[936,304,"1E","latch"]],
		"decks":[[224,244,128],[368,200,128],[488,144,96],[1160,96,88],[1376,128,88],[1792,248,104]],
		"decor":[
			["lamp",156,38],["prisoner_crates",528,52,289],["prisoner_wagon",648,76,289],["prisoner_crates",856,52,305],["prisoner_crates",1092,52,305],["lantern",740,22,202],["lantern",980,22,202],["lantern",620,22,20],["lantern",1040,22,20],
			["prisoner_wagon",1640,76,321],["prisoner_crates",1832,52,321],["lantern",1584,22,232],["lantern",1760,22,128],["lamp",2096,38,305]
		],
		"foes":[["goblin",384,288],["eye",808,106],["goblin",1664,320],["spore",2064,304],["elite_goblin",1800,72],["blade_duelist",1584,184]],
		"gift":[1088,144,"life"],
		"note":[1156,304,"Xe thứ ba trong tuần. Ghi tên xong phải đốt sổ trước khi trời sáng, lệnh trên bảo vậy. Tôi giữ lại một trang."]
	},
	"1E":{
		# Signature Architecture: Stacked Double-Underground Tunnel (deep smuggler sub-tunnel running beneath solid stone gallery slab)
		"w":2368, "top":-96, "bottom":408, "art":3,
		"ground":[[0,144,264],[144,848,288],[848,1520,240],[1520,2144,336],[2144,2368,256]],
		"stairs":[[144,264,208,288,"crypt"],[768,288,848,240,"crypt"],[1456,240,1520,336,"crypt"],[2080,336,2144,256,"crypt"]],
		"solids":[
			[0,-96,2368,48,"cellar"],[0,-48,48,296,"cellar"],[2320,-48,48,288,"cellar"],
			[432,-48,144,64,"cellar"],[752,-48,152,64,"cellar"],[1392,64,32,88,"cellar"],
			[1584,208,432,32,"cellar"],[1648,96,336,24,"cellar"]
		],
		"ports":[[64,264,"1B",""],[288,288,"1D","back"]],
		"decks":[[272,232,128],[488,184,160],[680,184,128],[864,152,128],[1024,104,128],[1224,80,136],[1464,144,96],[2048,152,104]],
		"breaks":[[584,128,24,56,"break1E","stone"]],
		"caches":[[624,184,"cache_1E","blade","Đá Mài Cổ (Hầm Làng)   •   Sức chém +2 (Rèn thêm tại 1B)"]],
		"pools":[[528,688]],
		"decor":[
			["prisoner_crates",224,52,289],["lantern",336,16,258],["prisoner_crates",896,52,241],["cloister",1048,284,241],["crystal",1128,48,241],["crystal",1236,56,241],["lamp",1268,38,241],
			["prisoner_crates",1760,52,337],["lantern",1792,16,264],["crystal",1800,48,209],["lamp",2216,38,257]
		],
		"foes":[["elite_goblin",1048,240],["spore",1792,336],["goblin",1800,208],["elite_goblin",1816,96],["goblin",2180,256]],
		"gift":[1184,240,"mark"]
	},
	"2A":{
		# Signature Architecture: Moonlit Waterfall Zigzag Spire + Carved Overhanging Cliff Grotto & Inner Cliff Wall-Jump Chimney
		"w":2496, "top":-556, "art":1, "cp":220, "balcony":[1110,-398],
		"ground":[[0,144,272],[144,1312,288],[1312,1664,296],[1664,2176,320],[2176,2496,288]],
		"stairs":[[144,272,192,288,"stone"],[1312,288,1360,296,"crypt"],[1664,296,1736,320,"stone"],[2104,320,2176,288,"stone"]],
		"solids":[
			[1424,-32,48,184,"brick"],[1520,128,32,80,"brick"],
			[1648,56,528,36,"brick"],[1744,-64,480,32,"brick"],
			[2224,-64,24,288,"brick"],[2336,-120,24,344,"brick"],[2448,-160,48,432,"brick"]
		],
		"wall_marks":[[1424,-32,152,-1],[2248,-64,224,1],[2336,-120,224,-1]],
		"ports":[[64,272,"1C",""],[1312,-398,"2B",""],[1405,296,"2C",""]],
		"decks":[
			[369,245,120],[542,205,134],[748,242,121],[905,204,113],[1063,168,132],[1242,154,164],[1304,72,96],
			[700,144,128],[854,88,200],[1100,32,104],[1220,-26,168],
			[1040,-88,152],[797,-143,208],[643,-193,112],[469,-247,136],
			[345,-310,112],[498,-366,264],[834,-398,136],[1035,-398,328],
			[1480,88,88],[1568,144,88],[2360,224,80]
		],
		"caches":[[1356,154,"cache_2A","vital","Thánh Tích Đền Cổ   •   Thể lực tối đa +10"]],
		"decor":[
			["cloister",4,342],["column",128,74,273],["soul_lantern",254,16,289],["soul_lantern",316,16,289],["lamp",511,42],["prisoner_wagon",684,76,289],["cloister",764,234],["abbey",1143,239],["lamp",1268,28,155],["soul_lantern",1306,16,289],["soul_lantern",1376,17,297],
			["soul_lantern",1920,17,321],["lantern",1888,16,120],["soul_lantern",1960,17,-63],["lamp",2064,36,57]
		],
		"foes":[["bone",593,288],["shield",986,288],["bat",688,-250],["bat",1080,-142],["stone_sentinel",1944,320],["wizard",1920,56],["bat",1960,-96]],
		"tips":[[0,"Đèn vàng lên Mái đền   •   Vòm đá dưới tới Hầm mộ"],[860,""]]
	},
	"2B":{
		# Signature Architecture: Moonlit Temple Roofs + Iron-Chain Suspension Bridge over Crimson-Crystal Abyss + 2-Chamber Stone Sub-Belfry
		"w":3456, "top":-224, "art":1,
		"ground":[[0,352,272],[736,1088,224],[1488,1664,216],[1936,2432,272],[2816,3456,256]],
		"solids":[
			[2288,96,32,80,"brick"],
			[2912,-24,24,216,"brick"],[3320,-24,24,216,"brick"],
			[2936,128,272,24,"brick"],[3032,16,288,24,"brick"],[2896,-52,464,28,"brick"]
		],
		"ports":[[64,272,"2A",""],[1408,80,"2E","sky"],[2160,272,"2D",""]],
		"decks":[
			[208,240,144],[392,200,144],[576,176,136],[1064,168,112],[1184,120,112],[1296,80,224],[1152,224,136],[1328,240,144],[1688,208,136],[1856,244,112],
			[2104,208,112],[1968,144,120],[2128,96,144],
			[2448,168,176],[2640,168,160],
			[3224,192,88],[2944,72,80]
		],
		"pools":[[352,736],[1088,1488],[1664,1936],[2432,2816]], "hazard":true,
		"lanterns":[[584,228],[1224,200],[1720,236],[2624,224]],
		"decor":[
			["abbey",64,264],["cloister",912,280,225],["lamp",956,38,225],["column",1576,68,217],["abbey",2160,248],
			["bell",3128,56,88],["soul_lantern",3176,17,17],["lamp",3392,38,257]
		],
		"foes":[["bat",540,120],["wizard",920,224],["bat",1280,126],["wizard",1576,216],["shield",2032,272],["bat",2624,112],["talisman_phantom",3112,256],["stone_sentinel",3080,128]],
		"tips":[[0,"Theo đèn vàng sang Chính điện   •   S + J trên đèn xanh để bật lên"],[1020,"Cổng tím trên cao cần Lướt Tàn Ảnh   •   Đường chính đi mái dưới sang phải"]]
	},
	"2C":{
		# Signature Architecture: Three-Bell Flooded Crypt + Divided Two-Story Vaulted Ossuary Chambers (solid 2nd-story stone gallery looping back to shortcut)
		"w":3136, "top":-128, "bottom":400, "art":4,
		"ground":[[0,160,264],[160,1776,288],[1776,2144,264],[2144,2848,304],[2848,3136,264]],
		"stairs":[[160,264,240,288,"crypt"],[1696,288,1776,264,"crypt"],[2144,264,2216,304,"crypt"],[2776,304,2848,264,"crypt"]],
		"solids":[
			[0,-128,3136,48,"brick"],[0,-80,40,328,"brick"],[3096,-80,40,328,"brick"],
			[2032,96,32,80,"brick"],[2160,112,688,28,"brick"],[2528,140,32,96,"brick"]
		],
		"ports":[[64,264,"2A",""],[1904,264,"2D",""]],
		"decks":[
			[272,240,128],[464,196,160],[768,224,144],[920,176,192],[1200,228,112],[1400,192,200],
			[1848,136,136],[2880,208,104],[2968,152,112]
		],
		"breaks":[[1512,136,24,56,"break2C","stone"]],
		"caches":[[1568,192,"cache_2C","quiver","Chuông Cộng Hưởng   •   Kiếm Khí mạnh hơn +5"]],
		"pools":[[416,624],[1152,1344]],
		"decor":[
			["column",132,74,265],["soul_lantern",248,17,289],["soul_lantern",636,17,289],["drained_husks",742,56,289],["cloister",920,304],["soul_lantern",1042,17,289],["crystal",1126,48],["column",1356,62,289],["soul_lantern",1384,17,289],["drained_husks",1446,56,289],["belltower_grille",1648,66,266],["soul_lantern",1796,17,265],["crystal",1848,52,265],
			["drained_husks",2336,56,305],["drained_husks",2688,56,305],["soul_lantern",2480,17,113],["crystal",2720,48,113]
		],
		"foes":[["shield",304,288],["bone",1072,288],["bat",1540,136],["bone",2292,304],["stone_sentinel",2688,304],["bronze_warden",2420,112],["wizard",2740,112]],
		"gift":[1032,176,"echo"],
		"note":[544,196,"Đêm thứ chín. Bà cụ ô số bốn không dậy ăn cháo nữa. Thằng bé nằm cạnh hỏi chuông đánh cho ai. Tôi không biết trả lời."]
	},
	"2D":{
		# Signature Architecture: Grand Gothic Cathedral Sanctuary + Continuous Clerestory Stained-Glass Balcony & High Apse Altar Sanctum
		"w":3200, "top":-168, "art":4, "cp":352,
		"ground":[[0,208,288],[208,432,272],[432,1568,288],[1568,2240,264],[2240,2752,296],[2752,3200,264]],
		"stairs":[[160,288,208,272,"stone"],[432,272,496,288,"stone"],[1504,288,1568,264,"stone"],[2240,264,2312,296,"stone"],[2680,296,2752,264,"stone"]],
		"solids":[
			[0,-168,3200,48,"brick"],[0,-120,40,392,"brick"],[3160,-120,40,368,"brick"],
			[2096,88,32,80,"brick"],[2160,112,560,28,"brick"],[2784,0,320,28,"brick"]
		],
		"ports":[[72,288,"2C",""],[144,168,"2B",""],[1664,264,"2F","bell"]],
		"gift":[1952,264,"end"],
		"decks":[
			[64,168,168],[264,220,120],[608,220,168],[816,242,120],[960,184,136],[1224,220,152],[1712,152,136],
			[1888,104,144],[2752,192,112],[2896,136,112],[2656,56,112]
		],
		"caches":[[1784,152,"cache_2D","spirit","Suối Trấn Hồn   •   Hồi đầy Máu & Linh lực"]],
		"foes":[["wizard",2496,296],["talisman_phantom",2360,112],["elite_shield",2520,112],["bronze_warden",2920,264],["wizard",2984,0]],
		"decor":[
			["cloister",144,312],["column",408,44,273],["soul_lantern",504,17,289],["lamp",552,36],["lancet_window",692,56,221],["abbey",1000,296],["lancet_window",1184,56,221],["column",1418,68],["lamp",1468,38],["soul_lantern",1500,17,289],["crystal",1884,68,265],["palace",1952,256],
			["lancet_window",2328,56,70],["lancet_window",2568,56,70],["soul_lantern",2848,17,1],["lamp",3056,36,265]
		],
		"lanterns":[[1620,224]],
		"waves":[["abbot"]], "arena":"Chủ Đền",
		"note":[1028,184,"Kính gửi Chủ Trì. Người dưới hầm không trụ nổi tới cuối tháng. Con xin thêm ít thời gian. Con không dám ngừng chuông."],
		"tips":[[408,"Chính điện Đền cổ — Hạ Chủ Đền Biến Chất để mở Cổng Kết Thúc Bản Demo"],[536,""],[1520,"Q bắn Hồi Âm Kiếm Khí rung chuông     •     hoặc S + J bật đèn rồi lướt qua"],[1776,"Nhấn F tại Ấn Kết Thúc phía trước để khép lại Bản Demo 75%"]]
	},
	"2E":{
		# Signature Architecture: High Moonlit Spires + Monumental Two-Deck Stone Cloud Viaduct & Eastern Moon-Watch Tower
		"w":2432, "top":-208, "art":1,
		"ground":[[0,320,272],[992,1568,272],[1856,2432,256]],
		"solids":[
			[1456,104,32,80,"brick"],
			[1520,88,592,28,"brick"],[2192,-8,192,28,"brick"]
		],
		"ports":[[72,272,"2B",""],[1328,272,"2F","latch"]],
		"decks":[
			[224,228,120],[392,176,136],[608,144,136],[816,208,128],[992,136,168],
			[1192,104,112],[1344,104,96],[1600,216,224],[2112,152,112],[2096,40,96]
		],
		"pools":[[320,992],[1568,1856]], "hazard":true,
		"lanterns":[[384,236],[584,188],[792,208],[952,208]],
		"decor":[
			["abbey",64,264],["lamp",184,36],["soul_lantern",1008,16,273],["bell",1116,52,110],["column",1232,56],["abbey",1336,244,273],
			["soul_lantern",1792,16,89],["lamp",2016,36,89],["abbey",2288,236,257],["soul_lantern",2288,16,-7]
		],
		"foes":[["wizard",672,144],["shield",1216,272],["bat",1712,160],["talisman_phantom",1808,88],["elite_shield",2048,256],["wizard",2288,-8]],
		"gift":[1056,136,"focus"]
	},
	"2F":{
		# Signature Architecture: Great Bell Sanctuary + Vertical Enclosed Counterweight Belfry Shaft (wall-jump stone chimney & stacked chambers)
		"w":2560, "top":-208, "art":4,
		"ground":[[0,272,272],[272,1376,288],[1376,1744,256],[1744,2208,288],[2208,2560,256]],
		"stairs":[[272,272,336,288,"crypt"],[1312,288,1376,256,"crypt"],[1744,256,1816,288,"crypt"],[2136,288,2208,256,"crypt"]],
		"solids":[
			[0,-208,2560,48,"brick"],[0,-160,40,416,"brick"],[2512,-160,48,400,"brick"],
			[1648,88,32,80,"brick"],
			[1760,-88,24,280,"brick"],[2128,-88,24,280,"brick"],
			[2152,128,320,24,"brick"],[1784,-88,344,28,"brick"]
		],
		"wall_marks":[[1784,-88,192,1],[2128,-88,192,-1]],
		"ports":[[72,272,"2D",""],[208,272,"2E","back"]],
		"decks":[[368,228,160],[576,180,152],[1064,216,176],[1472,136,136],[2368,192,112],[1912,192,112]],
		"caches":[[652,180,"cache_2F","blade","Đá Mài Cổ (Tháp Chuông)   •   Sức chém +2 (Rèn thêm tại 1B)"]],
		"foes":[["bronze_warden",1976,288],["stone_sentinel",2356,256],["wizard",2312,128],["elite_shield",1960,-88]],
		"decor":[
			["cloister",248,296,273],["lamp",252,38,273],["lantern",520,22,84],["lantern",744,22,64],["crystal",804,54],["bell",896,148,164],["crystal",988,54],["lantern",1048,22,64],["lantern",1256,22,84],["lamp",1388,40,257],["cloister",1456,232,257],["crystal",1448,68,257],["crystal",1508,88,257],
			["bell",2312,56,72],["lantern",1956,22,24],["lamp",2408,40,257]
		],
		"waves":[["shield","bat"],["elite_shield","wizard"]], "arena":"Tháp chuông",
		"gift":[896,288,"mark"]
	},
}

static func width(id: String) -> int:
	return CHAPTER[id].w

static func bottom_y(id: String) -> int:
	var cfg: Dictionary = CHAPTER[id]
	return int(cfg.get("bottom", 360))

static func floor_y(id: String, x: float) -> int:
	var cfg: Dictionary = CHAPTER[id]
	for pool in cfg.get("pools", []):
		if x >= pool[0] and x < pool[1]:
			return int(pool[2]) if pool.size() > 2 else 328
	for seg in cfg.get("ground", []):
		if x >= seg[0] and x < seg[1]:
			return int(seg[2])
	return 288

static func arena_bounds(id: String) -> Vector2:
	# Leave a safe approach to each checkpoint, even when arriving from the far door.
	match id:
		"2F": return Vector2(320,1296)
		"2D": return Vector2(512,1488)
	return Vector2(464,1392)
