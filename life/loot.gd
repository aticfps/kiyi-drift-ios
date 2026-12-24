extends RefCounted
# What is found where. The dice come from the place itself, so a house holds the same
# things however often the world is built again.
const Items=preload("res://life/items.gd")
const Story=preload("res://life/story.gd")
const Fight=preload("res://life/fight.gd")
const Skills=preload("res://life/skills.gd")
const Farm=preload("res://life/farm.gd")
const Gadgets=preload("res://life/gadgets.gd")
const L=preload("res://world/land.gd")
# kind -> [name on screen, seconds to search, least and most finds, chance it is locked, table]
const HOME:={"novel":3,"cards":2,"harmonica":1,"linden":3,"salt":6,"beans":9,"tuna":5,"compote":5,"biscuits":7,"honey":3,"apricot":4,"bread":3,"cheese":2,"tea_bag":5,"bottle":8,"clean_water":3,"soda":4,
	"bandage":5,"painkiller":4,"syrup":3,"cologne":8,"antibiotic":1,"matches":7,"lighter":4,"paper":7,"rag":8,"blanket":5,"pot":6,"flashlight":3,
	"tee":4,"shirt":5,"sweater":5,"jacket":3,"parka":2,"raincoat":2,"knife":5,"axe":2,"shovel":2,"jeans":4,"cargo":3,"thermal":2,"boots":3,"sneakers":3,"beanie":4,"cap":2,"fur":1,"gloves":3,"scarf":4,"bag":2,"satchel":2,"vest":2,"bat":3,"pistol":1,"rounds":1,"bulb":4,"heater":2,"wire":1,"coolbox":1,"thread":4,"needle":3,"candle":4,"soap":4,"leather_jacket":1,"hammer":2,"nail":2}
const SHOP:={"linden":4,"cards":2,"salt":7,"beans":14,"tuna":12,"compote":9,"biscuits":14,"chocolate":9,"soda":12,"clean_water":9,"apricot":6,"honey":4,"matches":8,"lighter":5,"paper":6,"cologne":6,"tea_bag":7,"bread":5,"candle":5,"soap":6,"thread":3}
const DRUGS:={"calmer":6,"antibiotic":8,"painkiller":12,"syrup":10,"charcoal":8,"bandage":16,"cologne":9,"vitamins":8}
const SHED:={"tin":5,"cement":5,"mesh":3,"barbed":3,"sack":7,"glass":3,"dead_generator":2,"dead_heater":2,"solder":2,"solder_iron":1,"rag":12,"axe":8,"shovel":9,"knife":4,"cord":8,"lighter":5,"matches":6,"boots":6,"rubber":6,"gloves":9,"cargo":5,"jacket":4,"raincoat":5,"bottle":8,"flashlight":5,"blanket":3,"paper":4,"vest":4,"satchel":3,"painkiller":2,"crowbar":5,"shells":3,"shotgun":1,"wrench":5,"hose":4,"canister":4,"pump":3,"seeds":9,"hoe":6,"bucket":8,"wire":6,"bulb":4,"heater":2,"generator":2,"radio":2,"hammer":7,"saw":5,"nail":10,"whetstone":4,"scrap":8,"sickle":3,"plank":4,"cartridges":3,"rifle":1,"gun_oil":3,"choke":1,"pickaxe":4,"sledge":3,"rake":6,"pitchfork":5,"scythe":3,"screwdriver":5,"pliers":5,"tape":5,"chainsaw":1,"power_drill":1}
const CAR:={"rag":8,"knife":2,"cord":2,"bottle":7,"clean_water":3,"paper":6,"lighter":5,"blanket":4,"jacket":3,"cap":3,"soda":3,"biscuits":4,"bandage":4,"flashlight":4,"painkiller":2,"cologne":4,"gloves":2,"raincoat":2,"chocolate":2,"wrench":2,"crowbar":2,"bat":1,"jack":5,"patch":3,"oil":2,"canister":2,"scrap":3,"screwdriver":2,"pliers":2,"tape":3}
# What a workshop for cars has on its shelves.
const AUTO:={"tin":4,"glass":2,"dead_generator":2,"solder":2,"solder_iron":2,"crowbar":5,"tow_rope":4,"wrench":9,"jack":6,"hose":7,"canister":8,"pump":6,"patch":8,"oil":10,"antifreeze":6,"battery":5,"belt":6,"tyre":4,"lamp":5,"rag":6,"gloves":5,"wire":6,"bulb":3,"generator":3,"scrap":10,"hammer":5,"nail":4,"leather":1,"screwdriver":8,"pliers":8,"tape":7,"power_drill":2,"grinder":2,"sledge":2}
# What somebody who mends sets and radios keeps.
const TECH:={"chip":14,"circuit":5,"solder":10,"solder_iron":5,"wire":9,"bulb":6,"cell":6,"dead_set":9,"dead_radio":7,"dead_flashlight":6,"dead_heater":3,"radio":2,"flashlight":3,"magazine":16,"book":12,"battery":1,"screwdriver":8,"pliers":5,"tape":4,"multitool":1}
# The shelves of a library: whoever wants to learn goes there.
const SHELVES:={"book":16,"magazine":14,"novel":8,"paper":5}
# What an army left: more to wear and to eat than to shoot with.
# Seldom something an army alone had.
const ARMY:={"barbed":4,"sack":5,"batteries":3,"filter":2,"camo_top":4,"camo_legs":4,"combat_boots":4,"helmet":2,"army_pack":1,"ration":6,"medkit":1,"mil_rounds":3,"bayonet":1,"binoculars":1,"field_radio":1,"boots":8,"vest":7,"jacket":6,"cargo":6,"gloves":6,"flashlight":7,"dead_radio":4,"circuit":2,"bandage":9,"painkiller":5,"antibiotic":3,"beans":9,"clean_water":7,"biscuits":5,"radio":4,"battery":3,"cord":5,"wire":4,"blanket":6,"pack":2,"parka":3,"cartridges":4,"rounds":5,"shells":3,"rifle":1,"pistol":2,"scope":1,"gun_oil":4,"matches":5}
# The store rooms of a base under the ground: here lies what nobody finds elsewhere.
const VAULT:={"ration":16,"batteries":9,"filter":9,"mil_rounds":11,"rounds":7,"cartridges":4,"medkit":6,"camo_top":6,"camo_legs":6,"combat_boots":6,"helmet":6,"gasmask":6,"army_pack":3,"plate_vest":3,"nvg":2,"heatgog":1,"binoculars":4,"field_radio":3,"carbine":3,"smg":2,"grenade":3,"bayonet":4,"gun_oil":5,"scope":2,"silencer":1,"clean_water":8,"candle":4,"blanket":5,"flashlight":5}
const GUNS:={"mil_rounds":16,"rounds":8,"carbine":5,"smg":3,"rifle":2,"pistol":4,"grenade":4,"gun_oil":8,"scope":3,"silencer":2,"gunlamp":3,"strap":4,"bayonet":5,"plate_vest":2,"helmet":3}
const SUITS:={"gasmask":12,"filter":18,"gloves":7,"rubber":7,"raincoat":6,"flashlight":3}
const WARD:={"lab_coat":4,"medkit":7,"antibiotic":8,"painkiller":10,"bandage":14,"syrup":5,"calmer":6,"vitamins":6,"charcoal":5}
const SIGNALS:={"batteries":14,"field_radio":4,"binoculars":4,"chip":10,"circuit":7,"wire":8,"magazine":4,"dead_radio":7,"letter":6,"paper":6,"flashlight":4,"nvg":1}
const RATIONS:={"beans":14,"tuna":9,"clean_water":13,"biscuits":8,"salt":5,"chocolate":4,"vitamins":5,"candle":7,"matches":6,"blanket":5,"soap":4,"canister":3}
const ARMED:=["barracks","hq","bunker","vault"]
const PLACE:={
	"car":["Araba",3.2,0,2,0.,CAR],
	# Along the streets: world/kerbside.gd.
	"vending":["Otomat",3.,1,4,.55,{"soda":14,"chocolate":9,"biscuits":9,"clean_water":8}],
	"toolbox":["Alet sandığı",4.,1,3,.3,{"shovel":7,"hammer":7,"crowbar":6,"wrench":7,"gloves":9,"nail":8,"wire":5,"cord":5,"saw":3,"flashlight":4,"vest":3,"screwdriver":7,"pliers":7,"tape":6,"power_drill":1,"grinder":1,"multitool":1}],
	"bin":["Çöp",2.2,0,2,0.,{"paper":10,"bottle":9,"rag":8,"tee":2,"apple":3,"bread":3}],
	"boat":["Tekne",3.,0,3,0.,{"rag":8,"bottle":7,"raincoat":6,"rubber":5,"tuna":4,"blanket":3,"flashlight":3,"matches":4,"cord":6,"knife":3,"rod":5,"radio":6}],
	"tent":["Çadır",3.,1,3,0.,{"blanket":10,"knife":5,"axe":3,"beans":7,"matches":6,"flashlight":5,"pack":2,"bandage":5,"sweater":4,"bottle":6,"pot":5,"cartridges":3,"rifle":1,"scope":1,"gun_oil":2}],
	"BAKKAL":["Bakkal",6.,3,6,.35,SHOP],"FIRIN":["Fırın",5.,1,4,.3,{"bread":12,"biscuits":9,"apricot":5,"paper":6,"matches":7,"tea_bag":4}],
	"TEKNIK":["Elektronikçi",6.,3,6,.4,TECH],
	"BERBER":["Berber",4.5,1,3,.3,{"cologne":14,"rag":13,"paper":5,"soda":4,"bandage":3}],"KAFE":["Kafe",5.,2,4,.3,{"linden":5,"cards":5,"tea_bag":11,"biscuits":9,"soda":9,"pot":6,"clean_water":7,"chocolate":5}],
	"ECZANE":["Eczane",5.,2,5,.55,DRUGS],"BANKA":["Banka",5.,0,2,.7,{"paper":14,"shirt":4,"soda":3}],
	"market":["Market",7.,4,7,.35,SHOP],"health":["Sağlık ocağı",7.,3,6,.4,DRUGS],
	"garage":["Tamirhane",6.,2,5,.4,AUTO],"mill":["Atölye",6.,1,4,.4,SHED],"barn":["Ahır",5.,1,3,.1,SHED],"workshops":["İşlik",6.,1,4,.4,AUTO],
	"station":["Akaryakıt istasyonu",6.,2,5,.3,{"soda":11,"chocolate":9,"biscuits":8,"lighter":9,"raincoat":6,"paper":6,"clean_water":8,"cap":5,"gloves":5,"coolbox":3,"bulb":3,"oil":8,"antifreeze":6,"canister":6,"patch":4,"battery":2}],
	"police":["Karakol",6.,1,4,.6,{"flashlight":9,"boots":8,"jacket":8,"bandage":8,"painkiller":4,"vest":6,"pistol":5,"rounds":10,"shells":4,"shotgun":2,"radio":9,"letter":4,"revolver":3,"rifle":2,"cartridges":5,"gun_oil":5,"silencer":1,"gunlamp":2,"scope":2,"strap":2}],
	"fire":["İtfaiye",6.,1,4,.5,{"boots":9,"axe":9,"parka":6,"blanket":9,"bandage":9,"flashlight":7,"gloves":8,"generator":4,"wire":4,"radio":7,"sledge":4,"pickaxe":4,"chainsaw":2,"grinder":2}],
	"school":["Okul",6.,1,4,.4,{"paper":12,"bag":9,"sweater":6,"biscuits":6,"cap":4,"bottle":7}],
	"townhall":["Belediye",6.,1,3,.5,{"paper":12,"tea_bag":8,"lighter":6,"shirt":5,"cologne":5,"radio":5,"letter":5}],
	"station_hall":["Gar",6.,1,5,.3,{"soda":9,"biscuits":8,"paper":10,"novel":6,"bag":8,"satchel":5,"jacket":5,"tea_bag":6,"clean_water":6,"cards":4,"flashlight":4,"letter":4}],
	"hotel":["Otel",6.,2,5,.35,{"soap":9,"blanket":9,"cologne":8,"bag":7,"bottle":7,"shirt":6,"jacket":5,"soda":7,"biscuits":6,"tea_bag":7,"sneakers":4,"satchel":4,"harmonica":1,"painkiller":4,"cards":4}],
	"otogar":["Otogar",6.,1,5,.3,{"bag":9,"satchel":7,"biscuits":8,"soda":9,"clean_water":7,"novel":5,"paper":8,"jacket":5,"blanket":4,"lighter":5,"tea_bag":6}],
	"long_coach":["Otobüs",5.,1,4,.1,{"bag":9,"satchel":6,"clean_water":6,"biscuits":6,"soda":5,"jacket":6,"scarf":4,"novel":5,"painkiller":4,"cards":3,"blanket":5,"crowbar":2,"wrench":2}],
	"booth":["Büfe",3.6,0,3,.15,{"soda":9,"biscuits":8,"chocolate":7,"clean_water":5,"paper":5,"lighter":4,"salt":4,"bat":1,"cards":2}],
	"han":["Han odası",4.,0,3,.2,{"rag":7,"blanket":5,"pot":6,"salt":5,"cord":6,"drybean":4,"candle":7,"matches":4,"wool":2,"book":3}],
	# The country's larger places: world/landmark.gd, world/outpost.gd.
	"airport":["Havalimanı",7.,2,6,.3,{"bag":10,"satchel":8,"jacket":6,"soda":7,"chocolate":6,"biscuits":6,"cologne":6,"novel":5,"radio":3,"painkiller":4,"clean_water":6,"flashlight":4,"scarf":4,"letter":4}],
	"plane":["Uçak",7.,2,5,.15,{"blanket":10,"bag":8,"clean_water":7,"biscuits":7,"bandage":6,"painkiller":4,"flashlight":5,"radio":4,"scrap":8,"wire":7,"satchel":5,"soda":5,"battery":3}],
	"hangar":["Hangar",7.,2,5,.3,{"tin":8,"mesh":5,"cement":4,"cell":5,"circuit":4,"solder":4,"dead_generator":2,"wrench":9,"scrap":10,"wire":8,"oil":8,"canister":7,"hose":5,"battery":6,"gloves":6,"crowbar":5,"hammer":5,"bulb":5,"generator":2,"flashlight":4,"power_drill":3,"grinder":2,"screwdriver":6,"pliers":5,"tape":5}],
	"control":["Kontrol kulesi",6.,2,5,.4,{"chip":9,"circuit":6,"cell":5,"dead_set":7,"dead_radio":6,"magazine":3,"radio":7,"wire":8,"battery":6,"paper":7,"flashlight":6,"bulb":5,"tea_bag":4,"jacket":4,"scope":1}],
	"luggage":["Bavullar",4.,1,3,0.,CLOTHES],
	"copter":["Helikopter",6.,1,4,.1,{"radio":7,"wire":7,"scrap":8,"bandage":7,"flashlight":5,"rounds":4,"cord":6,"vest":4,"battery":4,"parka":3}],
	"barracks":["Koğuş",7.,2,5,.4,ARMY],"hq":["Karargâh",7.,2,5,.5,ARMY],"bunker":["Sığınak",8.,3,6,.75,RATIONS],"vault":["Yeraltı üssü",9.,3,6,.8,VAULT],
	"army_truck":["Askerî araç",5.,1,3,.1,ARMY],"army_box":["Sandık",5.,1,3,.35,ARMY],"army_tent":["Askerî çadır",5.,1,4,0.,{"bandage":14,"painkiller":9,"antibiotic":5,"blanket":10,"beans":7,"clean_water":7,"flashlight":5,"boots":4,"syrup":5,"calmer":4,"pot":3}],
	"gatehouse":["Nöbetçi kulübesi",4.,0,3,.3,{"flashlight":8,"raincoat":7,"tea_bag":7,"radio":4,"rounds":3,"matches":6,"cap":5,"paper":6}],
	"container":["Konteyner",7.,1,5,.6,{"tin":5,"cement":6,"mesh":4,"barbed":4,"glass":4,"sack":5,"beans":7,"tuna":6,"salt":6,"flour":5,"soda":6,"boots":5,"sneakers":5,"jacket":5,"blanket":5,"tyre":4,"wire":6,"nail":6,"hammer":3,"scrap":8,"cord":6,"generator":1,"soap":5,"clean_water":5,"battery":3}],
	"ship":["Gemi",8.,2,6,.25,{"cord":10,"raincoat":8,"rubber":7,"tuna":7,"beans":6,"flashlight":6,"radio":5,"rod":5,"blanket":6,"knife":4,"wrench":5,"scrap":7,"salt":5,"clean_water":5,"canister":4}],
	"mill_tower":["Yel değirmeni",5.,0,3,.15,{"flour":12,"wheat":9,"cord":6,"plank":7,"nail":5,"basket":3,"cloth_bag":5}],
	# Trains: what travelled in them, and what kept them going.
	"wagon":["Yük vagonu",6.,1,5,.35,{"cement":9,"tin":6,"sack":7,"mesh":3,"beans":9,"tuna":6,"salt":5,"flour":5,"scrap":10,"nail":8,"wire":6,"cord":7,"blanket":5,"boots":4,"crowbar":4,"tyre":2,"clean_water":5,"shovel":4,"axe":2}],
	"coach":["Yolcu vagonu",5.,1,4,.1,{"bag":8,"satchel":5,"novel":7,"cards":4,"bottle":8,"clean_water":4,"biscuits":6,"jacket":5,"scarf":4,"cap":4,"letter":5,"painkiller":4,"soda":5,"paper":7,"blanket":4}],
	"engine":["Lokomotif",6.,1,4,.3,{"wrench":7,"oil":9,"wire":7,"bulb":4,"hose":5,"gloves":6,"flashlight":6,"scrap":9,"rag":8,"crowbar":4,"canister":5,"belt":4,"sledge":3,"pliers":4,"screwdriver":4}],
	"tank_car":["Tanker vagon",4.,0,2,0.,{"rag":8,"hose":7,"gloves":6,"canister":4,"paper":5}],
	"library":["Kütüphane",6.,1,4,.35,{"magazine":7,"novel":9,"paper":12,"book":10,"letter":4,"tea_bag":4,"satchel":3,"lighter":3}],
	"estate":["Çiftlik",6.,2,5,.3,SHED],
	"arcade":["Oyun salonu",5.,1,3,.4,{"soda":10,"chocolate":7,"biscuits":6,"cards":5,"wire":5,"bulb":5,"chip":3}],"ghost":["Korku tüneli",5.,0,3,.4,{"candle":9,"rag":8,"scarf":4,"bulb":5,"wire":5}],"reptile":["Sürüngen evi",5.,1,3,.4,{"gloves":7,"bulb":7,"glass":5,"bottle":6,"flashlight":3}],
	"vet":["Veteriner",6.,2,5,.45,DRUGS],"diner":["Lokanta",6.,2,5,.35,KITCHEN],"clubhouse":["Kulüp binası",6.,1,4,.35,{"sneakers":9,"track":7,"tee":8,"bandage":7,"clean_water":7,"soap":5,"bag":6}],"kiosk":["Büfe",4.,1,4,.3,SHOP]}
const HOUSE:=["Ev",5.5,1,4,.45,HOME]

# --- Furniture ---
const KITCHEN:={"apron":2,"linden":4,"potato":5,"onion":4,"drybean":6,"flour":5,"salt":9,"beans":10,"tuna":6,"compote":6,"honey":3,"tea_bag":7,"biscuits":7,"apricot":4,"pot":7,"knife":6,"matches":7,"bottle":8,"rag":5,"candle":5,"soap":4}
const FRIDGE:={"soda":8,"clean_water":7,"bottle":6,"bread":3,"cheese":4,"apple":3,"compote":3}
const CLOTHES:={"tee":7,"shirt":8,"sweater":7,"jacket":5,"parka":2,"raincoat":3,"jeans":7,"cargo":4,"thermal":3,"beanie":4,"scarf":5,"gloves":4,"cap":3,"fur":1,"vest":2,"blanket":7,"bag":2,"satchel":2,"leather_jacket":2,"cloth":4,"hoodie":5,"blazer":3,"long_coat":2,"skirt":4,"track":4,"kerchief":3,"flat_cap":2,"shorts":2}
const DRAWER:={"dead_flashlight":3,"magazine":2,"solder":1,"cards":4,"harmonica":2,"novel":3,"calmer":2,"rounds":1,"paper":9,"lighter":5,"matches":6,"flashlight":4,"cologne":4,"painkiller":4,"knife":2,"rag":4,"cord":4,"scarf":2,"gloves":2,"letter":3,"radio":1,"thread":5,"needle":4,"candle":5,"revolver":1}
const MEDICINE:={"calmer":3,"bandage":8,"painkiller":7,"cologne":8,"syrup":5,"antibiotic":2,"charcoal":3,"rag":6,"soap":7,"vitamins":4}
const SHOES:={"boots":7,"sneakers":10,"rubber":4}
const COATS:={"blazer":3,"long_coat":4,"flat_cap":4,"hoodie":2,"bat":2,"jacket":7,"parka":3,"raincoat":6,"cap":6,"beanie":5,"scarf":6,"gloves":4,"bag":3,"satchel":2,"leather_jacket":2}
const PAPER:={"magazine":4,"novel":6,"paper":10,"book":7,"bag":2,"lighter":1,"letter":4}
const WATER:={"soda":12,"clean_water":9,"bottle":8}
const WORKWEAR:={"hivis":5,"hard_hat":5,"crowbar":3,"boots":7,"jacket":6,"gloves":7,"vest":5,"cargo":5,"flashlight":5,"beanie":3,"bandage":4,"bag":3,"hammer":4,"leather_jacket":1,"screwdriver":3,"pliers":3,"tape":4,"pickaxe":1,"multitool":1}
# kind -> [name, seconds, chance there is nothing, most finds, table]; an empty table takes
# what the room is for.
const BOX:={
	"counter":["Tezgâh",3.6,.35,2,KITCHEN],"pantry":["Kiler dolabı",4.2,.28,3,KITCHEN],"fridge":["Buzdolabı",2.8,.4,2,FRIDGE],"stove":["Ocak",2.2,.8,1,{"pot":8,"matches":5,"lighter":3}],
	"wardrobe":["Gardırop",4.6,.25,2,CLOTHES],"dresser":["Şifonyer",3.6,.4,2,CLOTHES],"night":["Komodin",2.2,.5,1,DRAWER],"desk":["Masa",2.8,.55,1,DRAWER],
	"tv":["Konsol",2.6,.55,1,DRAWER],"sideboard":["Büfe",3.4,.45,2,DRAWER],"books":["Kitaplık",3.,.6,1,PAPER],"basin":["Banyo dolabı",2.8,.42,2,MEDICINE],
	"washer":["Çamaşır makinesi",2.4,.65,1,CLOTHES],"shoes":["Ayakkabılık",2.6,.45,1,SHOES],"coats":["Askı",2.2,.55,1,COATS],
	"shelf":["Raf",3.8,.45,2,{}],"crates":["Koli",3.4,.45,2,{}],"rack":["Reyon",4.2,.5,2,{}],"cooler":["Soğutucu",3.,.45,2,WATER],"till":["Kasa",2.6,.6,1,DRAWER],
	"cabinet":["Dosya dolabı",3.2,.55,1,PAPER],"bench":["Tezgâh",3.8,.35,2,SHED],"drugs":["İlaç dolabı",3.8,.35,2,DRUGS],"locker":["Soyunma dolabı",3.4,.35,2,WORKWEAR],"gunrack":["Silah rafı",4.6,.5,1,GUNS],"ammo":["Mühimmat sandığı",4.4,.42,2,GUNS],"suits":["Koruyucu giysi askısı",3.6,.4,2,SUITS],"console":["Kumanda masası",3.4,.55,1,SIGNALS],"maptable":["Harita masası",2.8,.55,1,SIGNALS],"genset":["Üs jeneratörü",4.2,.4,2,{"oil":9,"wire":9,"hose":6,"belt":7,"canister":5,"wrench":5,"scrap":8,"batteries":6}],
	"barber":["Berber koltuğu",2.4,.5,1,{"cologne":10,"rag":9}],
	# The pieces of world/decor.gd.
	"reception":["Danışma masası",3.,.45,1,DRAWER],"keys":["Anahtar dolabı",2.,.6,1,{"paper":6,"letter":4,"flashlight":3,"cord":3}],"luggage":["Bavullar",3.6,.3,2,CLOTHES],"trolley":["Bagaj arabası",2.6,.6,1,CLOTHES],"checkin":["Bilet masası",3.,.5,1,DRAWER],
	"booth":["Gişe",3.,.45,1,DRAWER],"vending":["Otomat",4.4,.5,3,{"soda":12,"chocolate":8,"biscuits":8,"clean_water":7}],"scanner":["Röntgen bandı",3.,.55,1,CLOTHES],"postboxes":["Posta kutuları",2.8,.4,2,{"letter":12,"paper":8,"magazine":4}],
	"hbed":["Hasta yatağı",2.6,.6,1,MEDICINE],"wheelchair":["Tekerlekli sandalye",1.8,.8,1,{"blanket":6,"rag":4}],"instruments":["Alet masası",2.4,.4,2,{"bandage":10,"needle":7,"cologne":6,"knife":3,"gloves":5}],"optable":["Ameliyat masası",2.6,.65,1,{"bandage":9,"painkiller":5,"rag":6}],
	"monitor":["Hasta monitörü",2.6,.6,1,{"wire":8,"circuit":5,"chip":4}],"xray":["Röntgen cihazı",3.6,.5,1,{"wire":9,"circuit":6,"chip":5,"glass":3}],
	"labbench":["Deney masası",3.,.5,2,{"bottle":8,"cologne":6,"glass":4,"matches":5,"salt":6,"charcoal":5}],"ballrack":["Top rafı",2.2,.7,1,{"rag":5,"cord":6,"sneakers":4}],"vaultbox":["Atlama kasası",2.,.75,1,{"rag":6,"cloth":5}],
	"cubicle":["Çalışma bölmesi",3.,.5,1,DRAWER],"copier":["Fotokopi makinesi",2.8,.5,2,{"paper":14,"wire":4,"chip":3}],"server":["Sunucu dolabı",4.,.4,2,{"wire":10,"chip":9,"circuit":8,"cell":4}],"safe":["Kasa",7.,.4,2,{"letter":6,"revolver":3,"rounds":5,"paper":7,"cologne":3}],
	"boxes":["Kiralık kasalar",5.,.4,2,{"letter":8,"paper":8,"harmonica":2,"revolver":1,"rounds":2,"magazine":3}],"judge":["Kürsü",2.4,.65,1,PAPER],
	"popcorn":["Mısır makinesi",2.4,.6,1,{"salt":9,"biscuits":4,"soda":6}],"costumes":["Kostüm askısı",3.4,.3,2,CLOTHES],"makeup":["Makyaj masası",2.4,.45,1,{"cologne":7,"soap":5,"needle":5,"thread":5,"scarf":4}],"projector":["Film makinesi",3.,.5,1,{"wire":8,"bulb":7,"belt":4,"glass":3}],
	"glasscase":["Vitrin",3.,.7,1,{"knife":5,"paper":6,"candle":4,"revolver":1,"letter":3}],
	"range":["Kuzine",2.8,.5,2,{"pot":10,"knife":6,"matches":5,"rag":5}],"sinks":["Bulaşıklık",2.6,.5,2,{"soap":9,"rag":8,"bottle":7,"pot":5}],"freezer":["Derin dondurucu",3.2,.55,2,FRIDGE],"produce":["Manav tezgâhı",2.8,.6,2,{"potato":8,"onion":8,"drybean":6,"seeds":3}],"cart":["Alışveriş arabası",2.,.6,1,SHOP],
	"conveyor":["Taşıma bandı",2.8,.5,2,{"belt":8,"scrap":9,"nail":7,"wire":5}],"press":["Pres",3.4,.5,1,{"scrap":10,"oil":6,"wrench":5,"gloves":5}],"pallet":["Palet",4.,.35,2,{}],"forklift":["Forklift",3.6,.45,2,{"battery":6,"oil":7,"wrench":4,"hose":5,"gloves":5}],
	"toolchest":["Takım dolabı",3.8,.3,2,{"wrench":9,"screwdriver":8,"pliers":7,"hammer":6,"tape":5,"nail":8,"gloves":5}],"welder":["Kaynak takımı",2.8,.5,1,{"gloves":8,"wire":7,"solder":5,"scrap":6}],"engineblock":["Sökülmüş motor",3.4,.45,2,{"scrap":10,"belt":6,"oil":6,"hose":5,"wrench":4}],
	"hosereel":["Yangın dolabı",2.6,.4,1,{"hose":10,"axe":2,"crowbar":2}],"gearrack":["İtfaiye giysileri",3.4,.35,2,{"jacket":7,"boots":8,"gloves":8,"hard_hat":6,"axe":3,"flashlight":5}],"feed":["Yem çuvalları",3.,.35,2,{"wheat":10,"seeds":6,"sack":7,"cloth_bag":5}],"harness":["Koşum takımı",2.6,.4,2,{"cord":9,"leather":3,"belt":5,"scythe":2,"pitchfork":3}],
	"toybox":["Oyuncak sandığı",2.4,.55,1,{"cards":5,"rag":5,"harmonica":2,"cloth":4}],"sewing":["Dikiş makinesi",2.6,.35,2,{"thread":11,"needle":10,"cloth":7,"lace":5}],"basket":["Çamaşır sepeti",2.2,.45,1,CLOTHES],"bin":["Çöp kutusu",1.8,.5,1,{"bottle":8,"rag":6,"paper":7,"cloth":3}],
	"piano":["Piyano",2.4,.7,1,{"paper":7,"wire":6,"novel":3}],"pram":["Bebek arabası",2.,.6,1,{"blanket":7,"bottle":5,"cloth":5}],"washtub":["Leğen",2.,.6,1,{"soap":9,"rag":6}],"bike":["Bisiklet",2.6,.55,1,{"belt":4,"scrap":7,"oil":4,"wrench":3}],"radio":["Eski radyo",2.6,.4,1,{"dead_radio":8,"wire":7,"circuit":5}],
	"woodstove":["Soba",2.4,.55,1,{"matches":7,"charcoal":8,"stick":6}],
	# What is left of those who stayed.
	"sleepbag":["Uyku tulumu",2.6,.45,1,{"blanket":10,"flashlight":4,"letter":4,"sweater":4,"matches":4}],"jugs":["Su bidonları",2.4,.4,2,{"clean_water":9,"dirty_water":8,"bottle":8}],"cans":["Konserve kutuları",2.,.6,1,{"beans":7,"tuna":6,"scrap":6}],"heap":["Dağılmış eşya",3.,.45,2,{"rag":7,"shirt":4,"paper":6,"bottle":5,"cloth":5,"letter":2,"novel":2}],
	"arcade":["Oyun makinesi",2.8,.55,1,{"wire":8,"chip":6,"circuit":5,"bulb":4}],"jukebox":["Müzik kutusu",2.6,.5,1,{"wire":7,"bulb":7,"circuit":4}],"coffin":["Tabut",2.4,.6,1,{"rag":7,"candle":6,"scarf":4,"letter":2}],"cages":["Kafesler",2.6,.5,1,{"blanket":6,"cord":5,"gloves":5,"bandage":4}],"terrarium":["Teraryum",2.2,.65,1,{"bulb":7,"glass":6,"stone":5}],"trophies":["Kupa dolabı",2.4,.6,1,{"scrap":6,"scarf":5,"paper":5}],"levers":["Makas kolları",2.4,.6,1,{"oil":7,"cord":5,"wrench":4}],
	"barrier":["Yığılmış eşya",2.8,.55,1,{"nail":8,"plank":7,"hammer":2}],"covered":["Örtülü ceset",3.4,.35,2,{"letter":6,"painkiller":4,"lighter":4,"knife":2,"rounds":2,"antibiotic":1}],"candles":["Mumlar",1.8,.3,2,{"candle":13,"matches":6,"letter":4}],"campstove":["Taş ocak",2.,.5,1,{"charcoal":8,"pot":4,"matches":6}]}
# To lie on: [name, height, how good].
const BEDS:={"hbed":["Hasta yatağı",.68,.88],"sleepbag":["Uyku tulumu",.2,.72],"bed":["Yatak",.55,.95],"cot":["Karyola",.5,.84],"bunk":["Ranza",.55,.86],"sofa":["Kanepe",.52,.7]}

static func stock_of(room:String,building:String)->Dictionary:
	if PLACE.has(room):return PLACE[room][5]
	match room:
		"GIYIM":return CLOTHES
		"MARKET","canteen":return SHOP
		"garage":return AUTO
		"TEKNIK","radio":return TECH
		"HIRDAVAT","mill","depot","shed","barn","hosebay":return SHED
		"class","office","archive","study","openplan","meeting","servers","courtroom","post":return PAPER
		"kitchen","bigkitchen","restaurant":return KITCHEN
	if building=="health":return DRUGS
	if building=="garage":return AUTO
	if building in ["mill","depot","barn","fire"]:return SHED
	if building=="market":return SHOP
	return SHED if building in ["house","hut"] else HOME

# What one piece of furniture still holds. Others were here before: in some homes and shops
# nearly everything is gone.
static func box(kind:String,room:String,building:String,p:Vector2,floor:int,today:float)->Array:
	var b=BOX[kind]
	var r=dice(p,100+floor)
	var picked=dice((p/7.).round()*7.,200+floor).randf()<.4
	var out=[]
	# Nobody ran off with the books.
	var read=building=="library" and kind in ["books","shelf","cabinet"]
	if r.randf()<(.35 if read else minf(.92,b[2]+(.34 if picked else 0.))):return out
	var stock=b[4] if not b[4].is_empty() else stock_of(room,building)
	if building in ARMED and kind in ["locker","crates","shelf"]:stock=ARMY if room!="store" else RATIONS
	if building=="vault":
		if kind in ["crates","shelf","locker"]:stock=GUNS if room=="arsenal" else VAULT
		elif kind=="drugs":stock=WARD
	if read:stock=SHELVES
	return draw(r,stock,r.randi_range(1,b[3]),today)

static func of(kind:String)->Array:
	return PLACE.get(kind,HOUSE)

static func dice(p:Vector2,salt:=0)->RandomNumberGenerator:
	var r=RandomNumberGenerator.new()
	r.seed=hash(Vector4i(roundi(p.x*4.),roundi(p.y*4.),salt,L.SEED))
	return r

static func locked(kind:String,p:Vector2)->bool:
	return dice(p,17).randf()<of(kind)[4]

# Everything perishable was left behind long ago.
static func roll(kind:String,p:Vector2,today:float)->Array:
	var r=dice(p)
	var k=of(kind)
	return draw(r,k[5],r.randi_range(k[2],k[3]),today)

static func draw(r:RandomNumberGenerator,table:Dictionary,n:int,today:float)->Array:
	var sum=0
	for id in table:sum+=table[id]
	var out=[]
	for i in n:
		var at=r.randi_range(0,sum-1)
		for id in table:
			at-=table[id]
			if at>=0:continue
			var item=Items.make(id)
			var d=Items.DEF[id]
			if item.has("left"):item.left=maxi(1,int(item.left*r.randf_range(.2,1.)))
			if d.has("empties"):item.full=snappedf(r.randf_range(.4,1.),.01)
			if d.has("days"):item.born=today-d.days*r.randf_range(.9,3.)
			var issued=d.has("camo") or d.get("slot","")=="face" or id=="combat_boots"
			if d.has("slot") and d.slot!="back" and not issued:item.tint=Color(d.col).lerp(Color.from_hsv(r.randf(),.45,.5),.45).to_html(false)
			# Checks, stripes and knitted bands, by dice of their own.
			var print_={"shirt":[0,2,1,0,2],"tee":[0,0,1],"sweater":[0,4,1],"skirt":[0,2,0]}.get(id)
			if print_!=null:
				var w_=print_[(hash(Vector3i(r.state&0x7fffffff,i,77))&1023)%print_.size()]
				if w_>0:item.weave=w_
			# Nobody left new clothes behind. Dice of its own, so that nothing else shifts.
			if d.has("slot") and not d.slot in ["back","face"]:
				var worn=(hash(Vector3i(r.state&0x7fffffff,i,id.length()))&1023)/1023.
				if worn>.5:item.hole=snappedf((worn-.5)*1.1,.01)
			match id:
				"chainsaw":item.petrol=snappedf(maxf(0.,r.randf_range(-.2,.4)),.01)
				"nail":item.n=r.randi_range(8,24)
				"thread":item.n=r.randi_range(3,9)
				"scrap","candle","plank","cloth","tin","cement":item.n=r.randi_range(1,3)
				"sack":item.n=r.randi_range(2,6)
				"generator":
					item.wear=snappedf(r.randf_range(.25,.9),.01)
					item.petrol=snappedf(r.randf_range(0.,2.5),.1)
				"field_radio","nvg","heatgog","power_drill","grinder":item.charge=snappedf(r.randf_range(0.,.8),.01)
				"gasmask":item.filter=snappedf(maxf(0.,r.randf_range(-.3,.9)),.01)
				"mil_rounds":item.n=r.randi_range(6,20)
				"ration","batteries":item.n=r.randi_range(1,2)
				"carbine":item.load=r.randi_range(0,12)
				"smg":item.load=r.randi_range(0,14)
				"radio":item.charge=snappedf(r.randf_range(.2,.9),.01)
				"letter":item=Story.letter(r.randi_range(0,Story.Tale.letters()-1))
				"book":item=Gadgets.book([1,1,2,3][r.randi_range(0,3)]) if table==TECH or table==SHELVES and r.randf()<.4 else Skills.book(r)
				"magazine":item=Gadgets.paper(r.randi_range(0,Gadgets.ISSUES.size()-1))
				"chip":item.n=r.randi_range(1,4)
				"cell":item.n=r.randi_range(1,3)
				"solder":item.n=r.randi_range(1,3)
				"seeds":item=Farm.packet(r)
				"potato","onion":item.n=r.randi_range(2,7)
				"drybean","flour":item.n=r.randi_range(1,3)
				"rounds":item.n=r.randi_range(4,14)
				"shells":item.n=r.randi_range(2,7)
				"pistol":item.load=r.randi_range(0,6)
				"shotgun","sawn":item.load=r.randi_range(0,2)
				"revolver":item.load=r.randi_range(0,6)
				"rifle":item.load=r.randi_range(0,4)
				"cartridges":item.n=r.randi_range(3,9)
				"battery":
					item.health=snappedf(r.randf_range(.45,1.),.01)
					item.charge=snappedf(r.randf_range(.15,.9),.01)
				"tyre":
					item.wear=snappedf(r.randf_range(.3,1.),.01)
					item.air=snappedf(r.randf_range(.1,.9),.01)
				"belt":item.wear=snappedf(r.randf_range(.4,1.),.01)
				"oil","antifreeze":item.vol=snappedf(r.randf_range(.5,2.),.1)
				"canister":
					if r.randf()<.3:
						item.petrol=snappedf(r.randf_range(.5,6.),.1)
						item.stale=snappedf(r.randf_range(.1,.6),.01)
			# Not everything still works after all this time.
			if Gadgets.DEAD.has(item.id) and (hash(Vector3i(r.state&0x7fffffff,i,71))&1023)/1023.<Gadgets.DEAD[item.id][1]:item=Items.make(Gadgets.DEAD[item.id][0])
			if d.get("tool","")=="gun":
				# Lying about for months. Dice of its own again; now and then something is on it.
				var old=hash(Vector3i(r.state&0x7fffffff,i,97))
				item.dirt=snappedf(.12+(old&255)/255.*.55,.01)
				for f in Fight.FIT:
					if id in Fight.FIT[f] and hash(Vector2i(old,f.length()*7+f.unicode_at(0)))%100<9:
						if not item.has("fit"):item.fit={}
						item.fit[f]=30 if f=="silencer" else 1
			Items.put(out,item)
			break
	return out
