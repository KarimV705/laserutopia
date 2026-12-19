# Provinces of the LaserUtopia map, around 112 AD.
#
# Each province is grown from its seed points (lon, lat): every land cell goes
# to the nearest seed after a smooth noise warp, which gives organic borders.
# Several seeds shape one province (a coastal strip, a river valley, ...).
#
# node:       node name in main.tscn (Latin, ASCII)
# name:       name shown in the game
# owner:      who holds the province
# garrison:   troops stationed there, "" for none
# population, loyalty

ROME = "Рим"

PROVINCES = [
    # --- Roman Africa ------------------------------------------------------
    dict(node="Tingitana", name="Тингитана", owner=ROME, garrison="", population=400_000, loyalty=55,
         seeds=[(-5.5, 35.3), (-6.3, 34.3), (-5.0, 34.6), (-4.2, 35.0)]),
    dict(node="Mauretania", name="Мавретания", owner=ROME, garrison="Легион V", population=900_000, loyalty=50,
         seeds=[(-1.5, 35.1), (0.5, 35.8), (2.5, 36.4), (4.0, 36.3), (1.0, 35.0), (-0.5, 34.6), (3.0, 35.5),
                (0.5, 34.0), (2.5, 34.6), (-2.0, 34.0)]),
    dict(node="Numidia", name="Нумидия", owner=ROME, garrison="Легион III", population=1_000_000, loyalty=50,
         seeds=[(6.0, 36.4), (7.2, 36.3), (6.0, 35.3), (7.8, 35.5), (5.3, 35.0), (7.0, 34.9), (5.5, 34.2), (7.0, 34.0)]),
    dict(node="Africa", name="Африка", owner=ROME, garrison="Легион I", population=1_500_000, loyalty=70,
         seeds=[(9.6, 36.9), (10.4, 36.3), (10.7, 35.5), (10.0, 34.7), (9.0, 36.1), (8.9, 35.1), (9.3, 33.8), (10.2, 33.5)]),
    dict(node="Tripolitania", name="Триполитания", owner=ROME, garrison="", population=500_000, loyalty=60,
         seeds=[(11.2, 33.3), (12.5, 32.8), (14.0, 32.5), (15.2, 31.8), (13.0, 31.7), (11.0, 32.3)]),
    dict(node="Cyrenaica", name="Киренаика", owner=ROME, garrison="Легион IV", population=500_000, loyalty=60,
         seeds=[(20.4, 32.3), (21.7, 32.7), (22.8, 32.5), (20.4, 31.2), (21.8, 31.6), (23.5, 31.8)]),
    dict(node="Marmarica", name="Мармарика", owner=ROME, garrison="", population=100_000, loyalty=45,
         seeds=[(25.0, 31.4), (26.5, 31.2), (28.0, 31.0)]),
    dict(node="Aegyptus", name="Египет", owner=ROME, garrison="Легион II", population=4_500_000, loyalty=65,
         seeds=[(30.3, 30.9), (31.3, 31.1), (32.2, 30.6), (31.2, 29.5), (30.9, 28.2), (31.2, 27.0),
                (32.2, 26.0), (32.8, 24.8), (32.9, 23.8), (33.6, 27.5), (34.0, 26.0), (34.6, 24.3)]),
    dict(node="Sinai", name="Синай", owner=ROME, garrison="", population=50_000, loyalty=40,
         seeds=[(33.7, 30.4), (34.0, 29.1), (33.9, 28.3)]),

    # --- The Sahara and its peoples -------------------------------------------
    dict(node="Atlas", name="Атлас", owner="Мавры", garrison="", population=300_000, loyalty=0,
         seeds=[(-7.0, 31.5), (-4.5, 32.6), (-9.2, 30.6), (-6.0, 30.0)]),
    dict(node="Gaetulia", name="Гетулия", owner="Гетулы", garrison="", population=250_000, loyalty=0,
         seeds=[(-1.0, 31.8), (2.0, 32.2), (4.5, 32.3), (7.0, 31.8), (0.0, 29.8), (3.0, 30.3), (6.0, 30.5), (8.5, 31.0)]),
    dict(node="Garamantes", name="Гарамантида", owner="Гараманты", garrison="", population=150_000, loyalty=0,
         seeds=[(12.0, 27.0), (14.0, 26.0), (11.0, 25.0), (15.5, 27.6), (13.0, 29.0), (10.0, 28.5)]),
    dict(node="Nasamones", name="Насамония", owner="Насамоны", garrison="", population=80_000, loyalty=0,
         seeds=[(17.0, 30.3), (18.6, 28.6), (20.0, 27.2), (18.2, 30.9)]),
    dict(node="Ammonium", name="Аммония", owner="Ливийцы", garrison="", population=40_000, loyalty=0,
         seeds=[(25.5, 28.6), (27.0, 26.5), (28.8, 25.0), (26.0, 25.5), (29.4, 27.8), (24.5, 27.0)]),
    dict(node="Deserta", name="Великая пустыня", owner="Кочевники", garrison="", population=60_000, loyalty=0,
         seeds=[(2.0, 27.0), (5.0, 25.0), (0.0, 24.0), (-3.0, 26.0), (7.0, 23.0), (3.0, 21.5)]),
    dict(node="Autololes", name="Автололия", owner="Автололы", garrison="", population=50_000, loyalty=0,
         seeds=[(-9.5, 29.0), (-11.5, 27.0), (-13.5, 24.5), (-15.5, 22.0), (-8.0, 27.0)]),
    dict(node="Perorsi", name="Перорсия", owner="Перорсы", garrison="", population=60_000, loyalty=0,
         seeds=[(-12.0, 20.0), (-14.0, 18.0), (-10.0, 17.5), (-8.0, 20.5), (-6.0, 22.5)]),
    dict(node="Tibesti", name="Тибести", owner="Кочевники", garrison="", population=30_000, loyalty=0,
         seeds=[(17.5, 20.0), (19.5, 18.5), (15.0, 21.0), (21.5, 20.0), (12.0, 21.0)]),
    dict(node="LibyaInterior", name="Ливийская пустыня", owner="Кочевники", garrison="", population=20_000, loyalty=0,
         seeds=[(24.5, 22.5), (27.0, 21.0), (29.0, 20.5), (22.0, 24.0), (23.5, 25.0)]),

    # --- The Nile and the Horn -------------------------------------------------
    dict(node="Meroe", name="Мероэ", owner="Куш", garrison="", population=800_000, loyalty=0,
         seeds=[(31.5, 21.5), (30.5, 20.0), (32.5, 18.5), (33.5, 17.0), (32.5, 16.0)]),
    dict(node="Blemmyes", name="Блеммиды", owner="Блеммии", garrison="", population=60_000, loyalty=0,
         seeds=[(34.5, 22.2), (35.8, 20.8), (37.0, 19.0), (36.5, 17.0)]),
    dict(node="AethiopiaInterior", name="Внутренняя Эфиопия", owner="Эфиопы", garrison="", population=400_000, loyalty=0,
         seeds=[(24.0, 13.0), (27.0, 12.5), (30.0, 13.0), (23.0, 15.5), (29.5, 15.5)]),
    dict(node="Sudd", name="Судд", owner="Неизвестно", garrison="", population=200_000, loyalty=0,
         seeds=[(30.0, 8.0), (32.0, 7.0), (28.0, 6.0), (31.5, 9.5), (33.5, 5.5)]),
    dict(node="Axum", name="Аксум", owner="Аксум", garrison="", population=600_000, loyalty=0,
         seeds=[(39.0, 14.5), (38.0, 13.0), (37.0, 14.5), (39.5, 12.5), (41.0, 13.5)]),
    dict(node="AethiopiaMontana", name="Горная Эфиопия", owner="Эфиопы", garrison="", population=500_000, loyalty=0,
         seeds=[(38.5, 9.0), (36.5, 7.5), (40.0, 8.0), (38.0, 6.0), (42.0, 9.5)]),
    dict(node="Barbaria", name="Барбария", owner="Барбары", garrison="", population=150_000, loyalty=0,
         seeds=[(45.0, 10.3), (48.0, 9.0), (44.0, 7.0), (46.0, 5.0), (49.5, 10.5), (44.0, 2.5), (45.0, 4.0)]),
    dict(node="Azania", name="Азания", owner="Азаны", garrison="", population=250_000, loyalty=0,
         seeds=[(40.0, -1.0), (39.0, -4.5), (39.3, -7.5), (41.5, 2.0), (38.0, 1.0)]),
    dict(node="MontesLunae", name="Лунные горы", owner="Неизвестно", garrison="", population=400_000, loyalty=0,
         seeds=[(32.5, 1.0), (30.0, -1.0), (34.0, 0.0), (30.0, -3.5), (31.5, 2.5), (33.0, -1.5)]),
    dict(node="Prasum", name="Прасум", owner="Неизвестно", garrison="", population=300_000, loyalty=0,
         seeds=[(35.0, -6.0), (35.5, -10.0), (33.0, -8.5), (37.0, -9.0)]),

    # --- The West and the Forest ----------------------------------------------
    dict(node="Nigritia", name="Нигрития", owner="Нигриты", garrison="", population=500_000, loyalty=0,
         seeds=[(-4.0, 16.0), (-1.0, 15.0), (2.0, 16.0), (5.0, 15.0), (-6.0, 13.5), (0.0, 18.0),
                (8.0, 16.0), (10.0, 15.0), (8.0, 19.0)]),
    dict(node="Hesperia", name="Гесперия", owner="Гесперийцы", garrison="", population=300_000, loyalty=0,
         seeds=[(-16.0, 14.5), (-14.0, 12.5), (-12.0, 10.5), (-13.0, 15.5), (-11.0, 12.5)]),
    dict(node="LitusSilvarum", name="Лесной берег", owner="Неизвестно", garrison="", population=400_000, loyalty=0,
         seeds=[(-10.5, 8.0), (-8.0, 6.5), (-5.5, 6.5), (-2.0, 7.0), (0.5, 8.0), (-6.0, 9.5), (-3.0, 10.5)]),
    dict(node="TheonOchema", name="Колесница богов", owner="Неизвестно", garrison="", population=600_000, loyalty=0,
         seeds=[(3.5, 7.5), (6.0, 6.0), (8.0, 9.0), (10.0, 8.0), (12.0, 6.0), (10.5, 4.5), (7.0, 11.0), (4.0, 10.0)]),
    dict(node="Agisymba", name="Агисимба", owner="Эфиопы", garrison="", population=300_000, loyalty=0,
         seeds=[(14.0, 13.0), (15.5, 15.5), (18.0, 12.0), (19.0, 15.0), (16.0, 10.0), (13.0, 11.0)]),
    dict(node="SavannaSeptentrionalis", name="Северная саванна", owner="Неизвестно", garrison="", population=200_000, loyalty=0,
         seeds=[(19.0, 7.0), (22.0, 6.5), (16.0, 7.5), (25.0, 7.5), (21.0, 9.5)]),
    dict(node="SilvaMagna", name="Великий лес", owner="Неизвестно", garrison="", population=300_000, loyalty=0,
         seeds=[(11.0, 0.0), (13.0, -1.5), (15.0, 1.5), (12.0, -4.0), (16.5, -2.5), (11.0, 2.5)]),
    dict(node="Pygmaei", name="Страна пигмеев", owner="Пигмеи", garrison="", population=200_000, loyalty=0,
         seeds=[(24.0, 1.0), (26.0, -2.5), (21.0, -1.0), (27.5, 1.5), (22.5, -5.0), (26.5, -6.0)]),

    # --- The South -------------------------------------------------------------
    dict(node="TerraeOccidentales", name="Западные земли", owner="Неизвестно", garrison="", population=200_000, loyalty=0,
         seeds=[(15.0, -9.0), (17.0, -12.0), (14.0, -14.0), (19.0, -10.0), (21.0, -13.0)]),
    dict(node="Zambezia", name="Замбезия", owner="Неизвестно", garrison="", population=250_000, loyalty=0,
         seeds=[(27.0, -13.5), (29.0, -16.5), (25.0, -15.0), (31.0, -12.5), (30.0, -19.5), (27.0, -19.0)]),
    dict(node="Sofala", name="Софала", owner="Неизвестно", garrison="", population=150_000, loyalty=0,
         seeds=[(36.0, -15.5), (34.0, -19.0), (33.5, -23.0), (39.0, -14.0), (35.0, -24.0)]),
    dict(node="DesertaAustralis", name="Южные пустыни", owner="Неизвестно", garrison="", population=40_000, loyalty=0,
         seeds=[(16.0, -20.0), (16.5, -25.0), (21.0, -21.0), (23.5, -23.0), (18.0, -18.0)]),
    dict(node="FinisTerrae", name="Край света", owner="Неизвестно", garrison="", population=100_000, loyalty=0,
         seeds=[(20.0, -31.0), (24.0, -29.0), (28.0, -27.0), (29.0, -30.0), (22.0, -33.0), (26.0, -33.0), (31.0, -25.0)]),
    dict(node="Menuthias", name="Менутиас", owner="Неизвестно", garrison="", population=100_000, loyalty=0,
         seeds=[(47.0, -19.0), (46.5, -15.5), (45.5, -22.0), (47.0, -24.5), (49.0, -14.0)]),
]

# Roman provinces outside Africa: whole countries of Natural Earth (ADM0_A3 codes).
ROMAN_LANDS = [
    dict(node="Hispania", name="Испания", owner=ROME, garrison="", population=5_000_000, loyalty=80,
         codes=["ESP", "PRT", "AND", "GIB"]),
    dict(node="Gallia", name="Галлия", owner=ROME, garrison="", population=8_000_000, loyalty=70,
         codes=["FRA", "MCO", "BEL", "LUX"]),
    dict(node="Britannia", name="Британия", owner=ROME, garrison="", population=2_000_000, loyalty=40,
         codes=["GBR", "IMN"]),
    dict(node="Italia", name="Италия", owner=ROME, garrison="", population=7_000_000, loyalty=90,
         codes=["ITA", "SMR", "VAT", "MLT"]),
    dict(node="Raetia", name="Реция", owner=ROME, garrison="", population=500_000, loyalty=60,
         codes=["CHE", "AUT", "LIE"]),
    dict(node="Pannonia", name="Паннония", owner=ROME, garrison="", population=1_000_000, loyalty=55,
         codes=["HUN"]),
    dict(node="Illyria", name="Иллирия", owner=ROME, garrison="", population=1_500_000, loyalty=60,
         codes=["HRV", "BIH", "MNE", "SRB", "SVN", "KOS", "ALB", "MKD"]),
    dict(node="Dacia", name="Дакия", owner=ROME, garrison="", population=1_000_000, loyalty=35,
         codes=["ROU"]),
    dict(node="Thracia", name="Фракия", owner=ROME, garrison="", population=1_000_000, loyalty=55,
         codes=["BGR"]),
    dict(node="Graecia", name="Греция", owner=ROME, garrison="", population=3_000_000, loyalty=75,
         codes=["GRC"]),
    dict(node="Asia", name="Малая Азия", owner=ROME, garrison="", population=8_000_000, loyalty=70,
         codes=["TUR"]),
    dict(node="Cyprus", name="Кипр", owner=ROME, garrison="", population=200_000, loyalty=70,
         codes=["CYP", "CYN", "CNM", "ESB", "WSB"]),
    dict(node="Syria", name="Сирия", owner=ROME, garrison="", population=4_000_000, loyalty=60,
         codes=["SYR", "LBN", "ISR", "PSE", "JOR"]),
    dict(node="Arabia", name="Аравия", owner=ROME, garrison="", population=1_000_000, loyalty=40,
         codes=["SAU", "YEM", "OMN", "ARE", "QAT", "KWT", "BHR"]),
    dict(node="Mesopotamia", name="Месопотамия", owner=ROME, garrison="", population=2_000_000, loyalty=35,
         codes=["IRQ"]),
    # Islands cut out of the lands above: the piece of land under (lon, lat), or,
    # when the island touches the mainland at this resolution, the parent's land
    # inside cut=(lon_min, lon_max, lat_min, lat_max).
    dict(node="Sicilia", name="Сицилия", owner=ROME, garrison="", population=600_000, loyalty=85,
         island=("Italia", 14.2, 37.5), cut=(12.0, 15.62, 36.4, 38.35)),
    dict(node="Sardinia", name="Сардиния", owner=ROME, garrison="", population=300_000, loyalty=70,
         island=("Italia", 9.0, 40.0)),
    dict(node="Corsica", name="Корсика", owner=ROME, garrison="", population=100_000, loyalty=65,
         island=("Gallia", 9.1, 42.1)),
    dict(node="Creta", name="Крит", owner=ROME, garrison="", population=300_000, loyalty=75,
         island=("Graecia", 24.8, 35.2)),
]

# Lands beyond the empire: shown for context, not playable.
# group name -> (label, Natural Earth ADM0_A3 codes)
CONTEXT = {
    "Germania": ("Германия", ["DEU", "POL", "CZE", "SVK", "DNK", "NLD"]),
    "Hibernia": ("Гиберния", ["IRL"]),
    "Scythia": ("Скифия", ["RUS", "KAZ", "UKR", "MDA", "BLR", "UZB"]),
    "Armenia": ("Армения", ["ARM", "AZE", "GEO"]),
    "Parthia": ("Парфия", ["IRN", "TKM", "AFG", "PAK"]),
}

RIVER_NAMES_EXCLUDED = ("Canal",)
LAKE_CLASSES = ("Lake", "Alkaline Lake")
