extends RefCounted
## Private-display, repeatable views and frame timings. Never saves user preferences.
const ENTRANCE=preload("res://travel.gd").ENTRANCE
const VIEWS={
 "botany_leaf":[Vector3(-3.846,1.575,3.91),0.878105,-0.079752,29.],
 "ephemeris":[Vector3(-4.01,1.685,-4.125),1.407655,-0.237242,28.],
 "river_survey":[Vector3(4.017,1.595,-3.88),-1.259269,-0.240692,29.],
 "mason":[Vector3(3.742,1.676,-1.323),-1.991139,0.547149,26.],
 "crescent_leaf":[Vector3(-4.02,1.636,-4.17),0.810308,-0.170541,28.],
 "meridian_leaf":[Vector3(-4.085,1.541,-3.578),1.673515,0.442839,35.],
 "barley":[Vector3(-3.836,1.455,3.94),1.218884,-0.016198,28.],
 "thrush":[Vector3(-3.77,1.606,3.446),1.134331,0.246617,31.],
 "orrery_leaf":[Vector3(4.047,1.623,-3.987),-1.177682,0.326648,34.],
 "crossing_leaf":[Vector3(3.43,1.624,-1.5),-1.869676,-0.157530,26.],
 "swallow_leaf":[Vector3(3.263,1.654,-1.728),-1.397712,0.156255,23.],
 "river_leaf":[Vector3(3.71,1.701,-1.57),-1.820400,0.511673,28.],
 "matched_boards":[Vector3(-3.7,1.7,3.93),0.873914,0.140669,43.],
 "barley_moon":[Vector3(-3.836,1.455,3.94),1.218884,-0.016198,28.],
 "thrush_moon":[Vector3(-3.77,1.606,3.446),1.134331,0.246617,31.],
 "orrery_leaf_moon":[Vector3(4.047,1.623,-3.987),-1.177682,0.326648,34.],
 "river_leaf_moon":[Vector3(3.71,1.701,-1.57),-1.820400,0.511673,28.],
 "westfoot":[Vector3(-2.16,1.244,1.884),1.875562,-0.402531,26.],
 "westpost":[Vector3(-2.16,1.589,1.884),1.883962,-0.006689,37.],
 "coppercup":[Vector3(-2.134,1.74,2.68),1.556686,0.128624,15.],
 "westhead":[Vector3(-2.19,1.74,1.884),1.882543,0.568369,36.],
 "eastfoot":[Vector3(2.729,1.222,-1.925),-1.202978,-0.450170,33.],
 "eastcup":[Vector3(2.543,1.735,-2.203),-1.317102,0.221995,24.],
 "lastpost":[Vector3(2.43,1.645,-2.88),-0.684170,0.044931,62.],
 "heldshelf":[Vector3(2.32,1.61,-1.154),-2.033406,-0.052932,56.],
 "northcup":[Vector3(-2.452,1.573,-2.639),1.560153,0.225970,51.],
 "tally":[Vector3(2.317,1.246,1.326),-2.105566,-0.187296,41.],
 "ash_lamp":[Vector3(-2.172,1.59,2.012),2.087470,0.114805,67.],
 "ash_register":[Vector3(1.78,1.625,1.681),-0.740617,0.058482,69.],
 "highhall":[Vector3(2.978,4.92,1.34),-2.245761,0.323809,55.],
 "westfoot_moon":[Vector3(-2.16,1.244,1.884),1.875562,-0.402531,26.],
 "coppercup_moon":[Vector3(-2.134,1.74,2.68),1.556686,0.128624,15.],
 "eastcup_moon":[Vector3(2.543,1.735,-2.203),-1.317102,0.221995,24.],
 "ash_lamp_moon":[Vector3(-2.172,1.59,2.012),2.087470,0.114805,67.],
 "heldshelf_moon":[Vector3(2.32,1.61,-1.154),-2.033406,-0.052932,56.],
 "bay_head":[Vector3(2.24,1.59,1.756),-1.948241,0.474186,37.],
 "tallow":[Vector3(-2.426,1.51,-0.892),-1.454756,-0.200787,49.],
 "tallow_moon":[Vector3(-2.426,1.51,-0.892),-1.454756,-0.200787,49.],
 "reading_wick":[Vector3(2.347,1.676,-1.122),1.722348,-0.169035,27.],
 "reading_wick_moon":[Vector3(2.347,1.676,-1.122),1.722348,-0.169035,27.],
 "spilled":[Vector3(-2.36,1.483,-1.145),-1.776291,-0.401961,32.],
 "spilled_moon":[Vector3(-2.36,1.483,-1.145),-1.776291,-0.401961,32.],
 "new_letter":[Vector3(0,1.63,1.19),-0.604528,-0.114350,32.],
 "new_letter_moon":[Vector3(0,1.63,1.19),-0.604528,-0.114350,32.],
 "forged_stand":[Vector3(-2.704,1.43,-0.797),0.852921,-0.664697,64.],
 "poker":[Vector3(-2.677,1.23,-0.844),0.882196,-0.844178,32.],
 "poker_moon":[Vector3(-2.677,1.23,-0.844),0.882196,-0.844178,32.],
 "banked_iron":[Vector3(-2.116,1.628,-2.211),2.334998,-0.537054,58.],
 "banked_iron_moon":[Vector3(-2.116,1.628,-2.211),2.334998,-0.537054,58.],
 "fireside":[Vector3(-2.487,1.612,0.033),1.520940,0.011605,63.],
 "building":[Vector3(-1.116,1.4,2.694),0.824182,0.261621,48.],
 "north_pier":[Vector3(-2.94,1.54,-0.824),0.911590,-0.237133,44.],
 "south_pier":[Vector3(-2.245,1.27,2.217),1.154576,0.028187,49.],
 "heart_leaf":[Vector3(-2.867,1.35,0.53),1.230749,0.696235,29.],
 "footing":[Vector3(-2.945,1.17,-0.848),0.832295,-0.635083,37.],
 "pier_base":[Vector3(-2.133,1.216,2.813),0.989137,-0.433439,40.],
 "wax_basin":[Vector3(-2.311,1.675,1.219),1.652084,0.321318,38.],
 "candles":[Vector3(-2.763,1.676,-1.147),1.542331,0.480927,37.],
 "stone_ledge":[Vector3(-2.502,1.68,-2.011),2.517857,0.269631,30.],
 "fire_turn":[Vector3(-2.62,1.66,0.526),1.332127,-0.288566,61.],
 "cold_pier":[Vector3(-2.373,1.665,-2.789),2.438479,-0.174121,44.],
 "flue":[Vector3(-2.497,1.467,0.12),1.503065,0.650753,43.],
 "breast":[Vector3(-2.1,1.381,-1.772),2.342125,0.452871,30.],
 "truss_face":[Vector3(1.293,1.66,2.418),-1.620167,-0.119440,58.],
 "chair_leg":[Vector3(-1.512,1.2,1.562),2.197452,-0.414364,34.],
 "fireside_moon":[Vector3(-2.487,1.612,0.033),1.520940,0.011605,63.],
 "north_pier_moon":[Vector3(-2.94,1.54,-0.824),0.911590,-0.237133,44.],
 "footing_moon":[Vector3(-2.945,1.17,-0.848),0.832295,-0.635083,37.],
 "flue_moon":[Vector3(-2.497,1.467,0.12),1.503065,0.650753,43.],
 "chair_leg_moon":[Vector3(-1.512,1.2,1.562),2.197452,-0.414364,34.],
 "truss_face_moon":[Vector3(1.293,1.66,2.418),-1.620167,-0.119440,58.],
 "wax_basin_moon":[Vector3(-2.311,1.675,1.219),1.652084,0.321318,38.],
 "supper":[Vector3(2.354,1.186,0.848),-0.42641,-0.47429,34.],
 "supper_late":[Vector3(2.354,1.186,0.848),-0.42641,-0.47429,34.],
 "paring":[Vector3(2.478,1.218,0.243),-0.57748,-0.56943,23.],
 "cooling":[Vector3(2.433,1.193,-1.193),-2.35114,-0.53498,15.],
 "napkin":[Vector3(2.553,1.212,0.598),-0.37131,-0.59315,20.],
 "trestle":[Vector3(2.385,1.219,0.781),-0.38505,-0.67661,25.],
 "farther":[Vector3(2.416,1.186,-1.387),-2.55954,-0.64509,48.],
 "shelf_view":[Vector3(1.832,1.658,2.242),-0.46910,-0.16676,57.],
 "across_wool":[Vector3(2.023,1.214,1.123),-0.72710,-0.92789,39.],
 "thin_place":[Vector3(-2.177,1.186,1.079),0.32537,-0.88137,42.],
 "banked":[Vector3(-2.177,1.186,1.079),1.23371,-0.79811,36.],
 "floor_iron":[Vector3(2.476,1.203,2.147),-2.39477,-0.96475,29.],
 "steeping":[Vector3(2.433,1.193,-1.193),-2.35114,-0.53498,15.],
 "hot_tea":[Vector3(2.478,1.218,0.243),-0.57748,-0.56943,23.],
 "hall_steps":[Vector3(1.44,1.24,3.778),2.39443,-0.75887,40.],
 "hearth_sweep":[Vector3(-2.735,1.178,-0.722),2.37364,-0.83635,34.],
 "hearth_sweep_late":[Vector3(-2.735,1.178,-0.722),2.37364,-0.83635,34.],
 "iron_shoe":[Vector3(2.476,1.203,2.147),-2.42,-.867],
 "iron_shoe_late":[Vector3(2.476,1.203,2.147),-2.42,-.867],
 "soleplate":[Vector3(2.356,1.176,2.5),-2.091,-.961],
 "truss":[Vector3(2.402,1.642,1.923),-2.481,.476],
 "post_head":[Vector3(2.394,1.431,2.353),-2.19,-.422],
 "arch_tie":[Vector3(2.791,1.67,.338),-2.728,.674],
 "wanderer":[Vector3(-3.212,1.17,-.403),3.133,-.659],
 "wanderer_late":[Vector3(-3.212,1.17,-.403),3.133,-.659],
 "worn_laces":[Vector3(-2.736,1.177,.383),2.428,-.922],
 "backstrap":[Vector3(-2.361,1.17,1.301),1.209,-.846],
 "route_in":[Vector3(-1.82,1.68,1.522),1.161,-.749],
 "route_late":[Vector3(-1.82,1.68,1.522),1.161,-.749],
 "cramp":[Vector3(-3.188,1.68,.859),2.47,.394],
 "iron_lip":[Vector3(-3.137,1.56,-.106),1.603,.541],
 "doubler":[Vector3(-3.201,1.68,-.691),1.43,.438],
 "sooty":[Vector3(-2.887,1.388,.628),1.388,.157],
 "kettle_iron":[Vector3(-3.231,1.273,.374),1.708,.323],
 "south_wall":[Vector3(-2.118,1.26,3.011),.796,-.763],
 "dry_rushes":[Vector3(-2.381,1.304,1.262),.939,-.82],
 "fire_stool":[Vector3(-2.179,1.318,1.217),2.137,-.907],
 "andiron":[Vector3(-2.014,1.274,1.054),1.241,-.623],
 "andiron_dusk":[Vector3(-2.014,1.274,1.054),1.241,-.623],
 "ashbed":[Vector3(-2.879,1.2,-.287),1.869,-1.02],
 "knee":[Vector3(1.29,1.164,2.073),-2.469,-.31],
 "hearthstones":[Vector3(-2.618,1.181,-.211),1.703,-.743],
 "latch":[Vector3(1.714,1.582,2.71),-2.487,.316],
 "under_ivy":[Vector3(2.61,1.414,1.358),-2.349,-.825],
 "taper":[Vector3(-1.917,1.38,2.772),1.471,-.419],
 "taper_late":[Vector3(-1.917,1.38,2.772),1.471,-.419],
 "lamp_lens":[Vector3(-1.996,1.456,2.599),1.992,-.018],
 "lamp_late":[Vector3(-1.996,1.456,2.599),1.992,-.018],
 "swing_arm":[Vector3(-1.218,1.725,3.965),1.09,.224],
 "the_dog":[Vector3(-1.84,1.594,1.671),2.05,.131],
 "harp_back":[Vector3(-1.996,1.299,2.599),1.707,-.202],
 "harp_dusk":[Vector3(-1.996,1.299,2.599),1.707,-.202],
 "runner":[Vector3(-2.148,1.168,1.886),2.263,-.673],
 "across_knee":[Vector3(-1.218,1.192,3.965),1.003,-.283],
 "the_throw":[Vector3(-2.228,1.324,2.814),1.294,-.727],
 "plinth":[Vector3(-1.316,1.173,1.864),-.046,-.446],
 "plinth_dark":[Vector3(-1.316,1.173,1.864),-.046,-.446],
 "south_leg":[Vector3(-.69,1.224,1.147),.512,-.643],
 "knee_space":[Vector3(-.065,1.161,1.726),.016,-.461],
 "wide_stool":[Vector3(2.313,1.21,.807),.688,-.616],
 "runner_west":[Vector3(-2.313,1.192,1.363),-.506,-.538],
 "lockplate":[Vector3(-2.313,1.192,1.363),-.718,-.509],
 "rear_leg":[Vector3(-1.334,1.185,-2.627),3.131,-.592],
 "rear_join":[Vector3(-.345,1.185,-2.852),2.842,-.405],
 "rear_light":[Vector3(-.345,1.185,-2.852),2.842,-.405],
 "carcass":[Vector3(-2.761,1.238,-.654),-1.569,-.682],
 "layby":[Vector3(-2.611,1.216,-1.713),-1.939,-.638],
 "arm_end":[Vector3(2.134,1.314,1.681),.357,-.704],
 "tassel":[Vector3(.259,1.192,1.672),.622,-.648],
 "chair_toe":[Vector3(-1.722,1.32,2.658),1.479,-.794],
 "scuttle":[Vector3(-2.285,1.276,-1.041),1.949,-.745],
 "fender":[Vector3(-2.884,1.612,.801),1.213,-.271],
 "chair_rail":[Vector3(-1.84,1.594,1.671),2.162,-.454],
 "drying":[Vector3(3.135,1.518,2.303),-1.983,.047],
 "shears":[Vector3(3.135,1.518,2.303),-2.211,.028],
 "shears_late":[Vector3(3.135,1.518,2.303),-2.211,.028],
 "crook":[Vector3(3.135,1.518,2.303),-1.71,-.023],
 "seedroom":[Vector3(2.216,1.623,1.042),-2.159,-.15],
 "under_stair":[Vector3(2.339,1.68,1.24),-2.223,-.43],
 "wilding":[Vector3(3.135,1.316,2.303),-1.93,-.736],
 "wilding_late":[Vector3(3.135,1.316,2.303),-1.93,-.736],
 "clamp":[Vector3(3.135,1.234,2.303),-1.948,-.808],
 "new_leaf":[Vector3(2.61,1.488,1.358),-2.304,-.378],
 "shod":[Vector3(2.023,1.637,1.123),-2.597,-.537],
 "shod_night":[Vector3(2.023,1.637,1.123),-2.597,-.537],
 "step_wick":[Vector3(2.273,1.088,1.784),-2.51,-.402],
 "step_wick_late":[Vector3(2.273,1.088,1.784),-2.51,-.402],
 "peg":[Vector3(3.135,1.532,2.303),-1.811,-.179],
 "peg_late":[Vector3(3.135,1.532,2.303),-1.811,-.179],
 "loop_top":[Vector3(3.414,1.68,.187),-1.19,.252],
 "pin_hook":[Vector3(3.597,1.68,-.122),-1.524,.086],
 "dropped_hood":[Vector3(3.573,1.689,-.168),-1.581,.079],
 "cloak":[Vector3(2.886,1.534,.179),-1.334,-.347],
 "cloak_late":[Vector3(2.886,1.534,.179),-1.334,-.347],
 "wool_hem":[Vector3(3.641,1.179,-.234),-1.698,-.978],
 "wool_late":[Vector3(3.641,1.179,-.234),-1.698,-.978],
 "from_press":[Vector3(3.211,1.674,-1.361),-2.493,-.16],
 "above_peg":[Vector3(2.238,1.68,1.471),-.897,-.073],
 "lintel":[Vector3(2.316,1.674,-.417),-1.861,-.115],
 "post_shoe":[Vector3(2.476,1.21,2.147),-2.42,-.844],
 "by_steps":[Vector3(.698,1.715,3.944),-1.136,-.28],
 "dais":[Vector3(.195,1.254,3.583),-.849,-.519],
 "gathering":[Vector3(.741,1.691,-3.768),-2.632,-.318],
 "overmantel":[Vector3(-2.334,1.675,-1.21),1.934,.285],
 "mended":[Vector3(2.635,1.67,1.236),-1.891,-.475],
 "mended_night":[Vector3(2.635,1.67,1.236),-1.891,-.475],
 "closer_kit":[Vector3(2.958,1.299,.774),-1.806,-.458],
 "antique":[Vector3(2.88,1.356,1.407),-1.352,-.54],
 "pendant":[Vector3(2.67,1.672,1.399),-.9,.558],
 "inkwork":[Vector3(2.779,1.74,-1.494),-2.687,.142],
 "herbs":[Vector3(2.18,1.678,-.777),-2.459,.381],
 "highpass":[Vector3(2.77,1.703,-2.676),-2.525,.2705],
 "under_table":[Vector3(3.562,4.41,0.716),-1.58265,-0.63699],
 "side_notes":[Vector3(4.733,4.41,2.537),-0.03885,-0.52709],
 "star_letters":[Vector3(4.152,4.647,0.915),-1.48850,-0.51262],
 "wing":[Vector3(3.437,4.89,2.54),-0.26163,-0.86666],
 "zenith":[Vector3(3.682,4.92,2.618),0.05526,-0.87092],
 "zenith_night":[Vector3(3.682,4.92,2.618),0.05526,-0.87092],
 "zenith_worn":[Vector3(3.89,4.01,1.624),0.67423,-1.19125],
 "overlook":[Vector3(3.858,4.92,0.254),2.99144,-0.57073],
 "at_landing":[Vector3(4.8,4.92,3.109),0.53752,-0.61904],
 "top_step":[Vector3(4.782,4.86,3.619),0.72257,-1.02430],
 "last_step":[Vector3(4.559,4.296,4.218),-0.18893,-0.33814],
 "observatory":[Vector3(3.04,4.92,2.391),-0.72915,-0.29004],
 "upper_rail":[Vector3(3.501,4.917,2.162),0.62619,-0.63709],
 "brace_night":[Vector3(1.352,1.704,-2.365),-2.45756,0.28346],
 "upper_rail_join":[Vector3(3.166,4.917,0.463),0.65597,-0.72724],
 "willow":[Vector3(1.204,1.65,-2.602),-2.47826,0.38857],
 "fascia":[Vector3(0.035,1.655,0.934),-1.60677,0.41347],
 "soffit":[Vector3(2.315,1.68,1.077),-2.08891,0.79312],
 "bentwood":[Vector3(2.326,1.64,2.393),-1.47101,0.76552],
 "stirrup":[Vector3(3.608,4.917,1.168),0.62780,0.17699],
 "swallow_light":[Vector3(2.413,1.757,-2.339),-2.65936,0.28120],
 "underbeam":[Vector3(2.782,1.5,1.957),-0.16870,0.55883],
 "near_hours":[Vector3(.0,1.68,-3.668),.0,.013],
 "near_sky":[Vector3(.0,1.68,-3.668),.0,.013],
 "near_red":[Vector3(.0,1.63,1.19),.0,-.24],
 "near_gold":[Vector3(.0,1.63,1.19),.0,-.24],
 "near_perch":[Vector3(.0,1.63,1.19),.0,-.24],
 "near_oil":[Vector3(.0,1.63,1.19),.0,-.24],
 "near_fire":[Vector3(.0,1.68,4.2),.0,-.069],
 "near_bridge":[Vector3(.0,1.684,-7.76),.0,-.179],
 "near_keeper":[Vector3(.0,1.684,-7.76),.0,-.179],
 "visitor":[Vector3(-.938,1.247,.367),-.02,-.315],
 "visitor_throat":[Vector3(-.571,1.236,.382),.698,-.203],
 "visitor_crown":[Vector3(-.931,1.671,.349),-.014,-.918],
 "visitor_coins":[Vector3(-1.529,1.331,.987),-.521,-.18],
 "visitor_night":[Vector3(-.852,1.241,.357),.185,-.263],
 "visitor_bench":[Vector3(-.69,1.328,.414),.334,-.395],
 "visitor_entry":ENTRANCE,
 "visitor_side":[Vector3(-.062,1.338,.576),.96,-.2],
 "visitor_spread":[Vector3(-.948,1.794,.976),.023,.064],
 "visitor_low":[Vector3(-1.009,1.411,.693),-.014,-.086],
 "visitor_approach":[Vector3(.082,1.762,.653),.263,.081],
 "visitor_tucked":[Vector3(-.938,1.247,.367),-.02,-.315],
 "visitor_dawn":[Vector3(-.938,1.247,.367),-.02,-.315],
 "warden":[Vector3(.0,1.677,-7.806),.0,-.041],
 "warden_dark":[Vector3(.0,1.677,-7.806),.0,-.041],
 "warden_west":[Vector3(1.313,1.668,-7.712),.0,-.043],
 "warden_east":[Vector3(-1.716,1.666,-7.712),.0,-.074],
 "warden_rain":[Vector3(1.328,1.67,-7.761),.0,-.074],
 "warden_mid":[Vector3(-1.332,1.657,-7.761),.0,-.074],
 "warden_turn":[Vector3(.826,1.656,-7.781),.0,-.074],
 "causeway":[Vector3(0,1.685,-7.863),.013,-.241],
 "causeway_top":[Vector3(-1.644,1.684,-7.723),-.296,-.158],
 "causeway_toll":[Vector3(-.081,1.684,-7.739),.311,-.042],
 "causeway_dark":[Vector3(-.081,1.684,-7.739),.311,-.042],
 "causeway_fall":[Vector3(-.081,1.684,-7.739),.284,-.554],
 "causeway_side":[Vector3(1.74,1.631,-7.694),.254,-.223],
 "red_maple":[Vector3(-2.53,1.59,-7.463),.771,-.209],
 "amber_maple":[Vector3(2.49,1.666,-7.544),-.491,-.174],
 "leaf_turn":[Vector3(-2.562,1.583,-7.396),.711,-.136],
 "ivy":[Vector3(1.577,1.584,-7.559),.106,-.483],
 "ivy_west":[Vector3(-1.484,1.55,-7.611),.239,-.554],
 "ivy_late":[Vector3(-1.484,1.55,-7.611),.239,-.554],
 "balcony_dawn":[Vector3(0.,1.69,-7.37),-.031,-.124],
 "bridges":[Vector3(.0,1.683,-7.772),-.024,-.287],
 "starwort":[Vector3(2.109,1.286,-4.693),.021,-.344],
 "cut_sprig":[Vector3(2.395,1.134,-4.756),.437,-.137],
 "stems":[Vector3(2.128,1.236,-6.294),-3.1,-.214],
 "dewdrop":[Vector3(2.833,1.576,-7.12),-.747,-.441],
 "edges":[Vector3(-2.53,1.134,-7.923),1.634,-.019],
 "posy":[Vector3(1.826,1.653,-4.574),-.317,-.536],
 "swans":[Vector3(.26,1.17,-6.05),-2.021,-.371],
 "pottery":[Vector3(-1.93,1.272,-6.592),2.948,-.283],
 "willows":[Vector3(-2.776,1.681,-7.09),-3.068,-.187],
 "pansies":[Vector3(2.611,1.681,-7.416),-3.104,-.328],
 "sill_east":[Vector3(.547,1.65,-4.667),-1.283,-.481],
 "sill_west":[Vector3(-.636,1.595,-4.783),1.324,-.446],
 "coping":[Vector3(2.932,1.17,-6.294),2.706,-.74],
 "bench":[Vector3(1.646,1.39,-6.774),-2.653,-.569],
 "hours":[Vector3(-.811,1.672,-4.615),.611,-.125],
 "skyglass":[Vector3(.811,1.657,-4.615),-.611,-.104],
 "star_clock":[Vector3(-.839,1.589,-4.824),.825,.008],
 "mist_plate":[Vector3(.823,1.601,-4.849),-.916,-.015],
 "weather_at_night":[Vector3(.754,1.557,-4.413),-.515,.035],
 "window_watch":preload("res://travel.gd").LOOKS[6],
 "open_glass":[Vector3(-.616,1.527,-3.688),.148,.065],
 "window_rain":preload("res://travel.gd").LOOKS[6],
 "window_mist":preload("res://travel.gd").LOOKS[6],
 "at_the_gap":[Vector3(-.013,1.64,-4.342),.062,.115],
 "arcade":[Vector3(.001,1.667,-1.724),0.,.492],
 "acanthus":[Vector3(.57,1.79,-4.861),-.981,.795],
 "bells":[Vector3(-1.554,1.784,-4.39),-.244,.772],
 "slant":[Vector3(1.861,1.657,-6.491),2.614,.381],
 "buttress":[Vector3(.517,1.215,-4.88),-1.114,-.808],
 "piers":[Vector3(.174,1.644,-5.31),-1.487,-.051],
 "arch_outside":[Vector3(.017,1.79,-7.67),PI,.703],
 "sunshade":[Vector3(2.147,1.716,-6.547),.62,.617],
 "arcade_eve":[Vector3(.001,1.667,-1.724),0.,.492],
 "arcade_dark":[Vector3(.001,1.667,-1.724),0.,.492],
 "above_piers":[Vector3(.147,1.589,-5.374),-.51,1.365],
 "frieze":[Vector3(-.847,1.65,-3.214),.065,.574],
 "books_late":preload("res://travel.gd").LOOKS[2],
 "reed":[Vector3(4.113,1.788,-1.161),-1.728,.143],
 "quarry":[Vector3(3.908,1.61,-1.677),-1.568,-.133],
 "letters_in":[Vector3(4.042,1.508,-.561),-1.48,-.136],
 "unlock":[Vector3(4.18,1.918,-1.292),-1.477,-.011],
 "lightstone":[Vector3(3.792,1.765,-1.396),-1.604,.115],
 "glass_late":[Vector3(3.792,1.765,-1.396),-1.604,.115],
 "codices":preload("res://travel.gd").LOOKS[2],
 "librarian":[Vector3(2.21,1.58,-1.47),-1.565,.051],
 "nave":[Vector3(2.794,1.68,.196),-1.094,.216],
 "griffin":[Vector3(3.59,1.52,-1.65),-1.52,-.068],
 "rushes":[Vector3(3.774,1.671,-.822),-1.214,-.096],
 "quire":[Vector3(3.882,1.382,-1.523),-1.59,-.167],
 "writ":[Vector3(3.81,1.245,-.413),-1.42,-.295],
 "southcase":[Vector3(-1.56,1.715,3.017),1.646,.197],
 "northcase":[Vector3(-2.41,1.771,-2.612),1.212,.242],
 "eastcase":[Vector3(2.314,1.75,-2.702),-1.485,.242],
 "balances":[Vector3(-2.114,1.312,2.324),1.987,.095],
 "leather_side":[Vector3(0.337,1.216,1.425),-1.03,-0.529],
 "joint":[Vector3(0.414,1.185,1.909),-0.65,-0.51],
 "kingfisher":[Vector3(0.47,1.18,1.201),-1.25,-0.67],
 "mantle":[Vector3(2.13,1.445,1.729),0.68,-0.465],
 "coffer":[Vector3(2.34,1.491,1.718),-1.295,-0.55],
 "escutcheon":[Vector3(2.79,1.175,1.334),-1.429,-0.635],
 "key":[Vector3(3.041,1.171,1.438),-1.389,-.962],
 "lap":[Vector3(1.679,1.337,1.929),.56,-.788],
 "hem":[Vector3(1.727,1.291,2.062),.51,-.929],
 "seated":[Vector3(.271,1.15,.694),-2.086,-.192],
 "goods":[Vector3(2.32,1.632,2.294),-0.997,-0.29],
 "approach":[Vector3(0,1.68,4.609),0,-0.072],
 "archway":[Vector3(-0.297,1.686,4.618),-0.071,-0.109],
 "drawer_front":[Vector3(.013,1.175,.894),0.,-.563],
 "drawer_open":[Vector3(-.084,1.576,.969),0.,-1.18],
 "drawer_dark":[Vector3(-.084,1.576,.969),0.,-1.18],
 "drawer_edge":[Vector3(-.69,1.224,1.147),-.69,-.646],
 "drawer_rear":[Vector3(-.084,1.576,.969),0.,-1.18],
 "drawer_lone":[Vector3(-.084,1.576,.969),0.,-1.18],
 "drawer_wax":[Vector3(-.459,1.189,.835),0.,-.926],
 "drawer_empty":[Vector3(-.084,1.576,.969),0.,-1.18],
 "afterglow":ENTRANCE,
 "side_morning":[Vector3(-3.02,1.66,.512),-.834,-.034],
 "side_evening":[Vector3(2.219,1.73,1.481),.724,.019],
 "ink_day":[Vector3(.399,1.332,.439),.477,-.34],
 "ink_dusk":[Vector3(.399,1.332,.439),.477,-.34],
 "rooted":[Vector3(-2.32,1.653,-1.467),.551,.506],
 "hems":[Vector3(-4.027,1.522,-3.17),-.131,.196],
 "canal":[Vector3(1.34,1.71,-1.942),-.879,.424],
 "thread_ties":[Vector3(4.016,1.68,-3.253),.158,1.24],
 "heron":[Vector3(.951,1.689,1.962),-1.21,.57],
 "nook":[Vector3(1.281,1.681,1.638),-1.169,.904],
 "beneath":[Vector3(-4.027,1.563,-3.119),-.173,.537],
 "loom":[Vector3(2.799,1.74,-2.698),-.799,.343],
 "lanterns":[Vector3(0,1.72,-7.17),0.,-.09],
 "lanterns_late":[Vector3(0,1.72,-7.17),0.,-.09],
 "elbow":[Vector3(.112,1.213,-7.353),.092,-.139],
 "elbow_rain":[Vector3(.112,1.213,-7.353),.092,-.139],
 "underfoot":[Vector3(.101,1.63,-7.596),.091,-.682],
 "incision":[Vector3(.034,1.188,-7.841),.079,-.262],
 "north_star":[Vector3(.134,1.51,-7.797),.173,-.76],
 "quoin":[Vector3(1.876,1.23,-7.583),.969,-.126],
 "moulding":[Vector3(-1.757,1.27,-7.577),-1.123,-.138],
 "pier":[Vector3(2.791,1.287,-6.683),-1.162,-.13],
 "mending":[Vector3(-.973,1.176,3.731),.393,-.92],
 "hall":[Vector3(-.997,1.212,-3.517),0.,-.882],
 "hall_rain":[Vector3(-.997,1.212,-3.517),0.,-.882],
 "footfall":[Vector3(-.997,1.18,3.477),.686,-1.012],
 "nap":[Vector3(-.871,1.181,1.174),1.098,-1.074],
 "margin":[Vector3(2.327,1.175,1.377),-.308,-.903],
 "rev":[Vector3(1.279,1.236,3.367),-2.924,-.836],
 "edge":[Vector3(-1.422,1.193,-2.879),.802,-.945],
 "tailor":[Vector3(.211,1.24,4.603),-2.531,-1.121],
 "tread":[Vector3(-1.667,1.29,1.728),1.226,-1.054],
 "casework":[Vector3(0,1.63,1.19),0.,-.24],
 "casework_late":[Vector3(0,1.63,1.19),0.,-.24],
 "casework_wide":[Vector3(0,1.63,1.19),0.,-.24],
 "entry":ENTRANCE,
 "old_place":[Vector3(0,1.68,3.78),0.,.012],
 "pendent":[Vector3(2.938,4.91,.286),1.911,-.126],
 "pendent_late":[Vector3(2.938,4.91,.286),1.911,-.126],
 "spire":[Vector3(4.491,4.818,2.428),2.356,.814],
 "ceiling":[Vector3(0,1.675,3.71),0.,.536],
 "ribbing":[Vector3(.27,1.605,1.2),.053,1.159],
 "vault":[Vector3(.431,1.61,.387),-3.05,.682],
 "west_web":[Vector3(-1.43,1.62,1.63),1.074,.776],
 "east_web":[Vector3(3.194,4.86,.476),-1.72,.597],
 "aisle":[Vector3(3.318,4.8,1.171),1.383,.147],
 "beams":[Vector3(-1.69,1.419,-2.713),-2.67,.406],
 "verandah":[Vector3(-.43,1.685,-7.056),-3.064,.392],
 "writing":[Vector3(-.037,1.227,.363),.01,-.267],
 "seal":[Vector3(-.63,1.268,.351),-.003,-.377],
 "seal_lit":[Vector3(-.63,1.268,.351),-.003,-.377],
 "birds":[Vector3(-.802,1.232,.366),.205,-.031],
 "herons":[Vector3(-1.0,1.291,.374),-.024,-.129],
 "herbarium":[Vector3(-.39,2.103,.38),.032,-.891],
 "cuttings":[Vector3(-.365,1.566,.348),.227,-.043],
 "cuttings_late":[Vector3(-.365,1.566,.348),.227,-.043],
 "clipping":[Vector3(.116,1.644,.366),-.102,-.634],
 "lip":[Vector3(-.997,1.574,.373),-.036,-.616],
 "pitcher":[Vector3(-.654,1.619,-1.593),3.01,-.268],
 "crystal_night":[Vector3(-.891,1.517,.361),.098,-.086],
 "crystal_limit":[Vector3(-.891,1.517,.361),.098,-.086],
 "crystal":[Vector3(-.891,1.517,.361),.098,-.086],
 "crystal_request":[Vector3(-.891,1.517,.361),.098,-.086],
 "post":[Vector3(-.621,1.335,.369),-.01,-.497],
 "ties":[Vector3(.424,1.332,.372),-.354,-.465],
 "manuscript":[Vector3(-.385,1.48,-1.65),-2.726,-.65],
 "stamps":[Vector3(-.953,1.211,.372),.279,-.344],
 "desk":[Vector3(0,1.63,1.19),0.,-.24],
 "binding":[Vector3(.004,1.536,.407),.017,-.59],
 "survey":[Vector3(.027,1.386,.386),.023,-.383],
 "folios":[Vector3(-1.487,1.68,.962),-.168,-.426],
 "anatomy":[Vector3(-.913,1.587,.369),.448,-.339],
 "keeper":[Vector3(-.93,1.609,.46),.211,-.286],
 "coins":[Vector3(-.991,1.248,.357),.374,-.328],
 "atlas_lit":[Vector3(2.737,1.255,-2.829),-.098,-.136],
 "ribbons":[Vector3(1.615,1.724,1.947),-.336,-.441],
 "beryl":[Vector3(-.493,1.643,.495),-.286,-.352],
 "quill":[Vector3(-.733,1.503,.501),-.114,-.363],
 "dial":[Vector3(2.242,1.565,.293),.972,-.121],
 "cairn":[Vector3(-.851,1.57,.414),.15,-.186],
 "hewn":[Vector3(-2.408,1.263,.09),1.546,.037],
 "side":[Vector3(-2.313,1.63,1.363),.855,-.068],
 "brasswork":[Vector3(-2.863,1.18,-1.088),.98,-.41],
 "shank":[Vector3(-2.853,1.182,-1.126),1.022,-.821],
 "irons":[Vector3(-2.327,1.178,-.454),.807,-.374],
 "shovel":[Vector3(-2.331,1.165,-1.567),1.617,-.506],
 "sill":[Vector3(-2.921,1.158,-.09),1.536,-.983],
 "rocker":[Vector3(-1.917,1.38,2.772),1.471,-.419],
 "rocker_late":[Vector3(-1.917,1.38,2.772),1.471,-.419],
 "throw":[Vector3(-2.061,1.216,2.485),1.816,-.684],
 "hearth_night":[Vector3(-1.15,1.65,2.07),1.06,-.07],
 "boughs":[Vector3(-2.123,1.162,-1.738),1.023,-.386],
 "sprigs":[Vector3(-2.408,1.694,.09),1.172,.531],
 "tea":[Vector3(-2.012,1.674,2.172),1.403,.028],
 "tinder":[Vector3(-2.264,1.19,1.58),1.591,-.713],
 "stack":[Vector3(-2.298,1.43,.894),2.24,-.714],
 "tongs":[Vector3(-2.012,1.251,2.172),1.128,-.553],
 "tinder_late":[Vector3(-2.292,1.185,1.67),1.553,-.717],
 "keystone":[Vector3(-3.267,1.496,-.255),1.87,.456],
 "copper":[Vector3(-3.084,1.294,.491),1.363,.052],
 "jet":[Vector3(-3.084,1.294,.491),1.363,.052],
 "steam":[Vector3(-3.084,1.294,.491),1.363,.052],
 "boiling":[Vector3(-2.67,1.39,-.781),2.253,-.125],
 "pot":[Vector3(-1.15,1.65,2.07),1.06,-.07],
 "ash_late":[Vector3(-2.562,1.367,.131),1.536,-.362],
 "ash":[Vector3(-2.562,1.367,.131),1.536,-.362],
 "sparks":[Vector3(-3.206,1.236,-.631),1.99,-.377],
 "turn":[Vector3(-2.27,1.613,-1.51),2.117,-.228],
 "grate":[Vector3(-3.211,1.16,.93),.82,-.349],
 "wax":[Vector3(-1.86,1.60,-1.636),-2.723,.047],
 "mapwax":[Vector3(1.96,1.58,-2.716),0.,-.146],
 "hearth":[Vector3(-1.15,1.65,2.07),1.06,-.07],
 "chapel":[Vector3(-.43,1.67,.883),1.422,.278],
 "truce":[Vector3(-2.618,1.715,.027),1.564,1.01],
 "chimney":[Vector3(-1.876,1.662,1.527),1.,.715],
 "corbel":[Vector3(-2.526,1.78,-1.659),2.185,.892],
 "keep":[Vector3(1.285,1.683,-1.993),1.996,.234],
 "soot":[Vector3(-.475,1.672,-1.652),1.962,.345],
 "chimney_late":[Vector3(-1.876,1.662,1.527),1.,.715],
 "household":[Vector3(2.324,1.652,1.284),-1.57,-.079],
 "instruments":[Vector3(2.635,1.67,1.236),-1.571,.072],
 "at_instruments":preload("res://travel.gd").LOOKS[11],
 "brass_late":[Vector3(2.991,1.67,1.236),-1.571,.08],
 "brass_bird":[Vector3(2.991,1.67,1.939),-1.612,.328],
 "brass_bell":[Vector3(2.991,1.67,.537),-1.468,.364],
 "brass_beacon":[Vector3(3.003,1.232,.581),-1.633,.182],
 "brass_lamp":[Vector3(2.998,1.241,2.003),-1.587,.142],
 "brass_low":[Vector3(2.982,1.168,.264),-1.752,.075],
 "brass_rim":[Vector3(3.012,1.676,1.142),-1.669,.114],
 "brass_angle":[Vector3(2.992,1.702,.255),-2.232,.091],
 "cabinet_close":[Vector3(2.991,1.67,1.236),-1.571,.08],
 "chest":[Vector3(2.725,1.625,1.284),-1.57,.0],
 "house_side":[Vector3(2.08,1.68,2.475),-1.07,-.013],
 "stacks":[Vector3(2.2,1.65,1.18),-1.39,.13],
 "winding":[Vector3(.23,1.596,1.387),-2.284,.193],
 "steps_in":[Vector3(2.211,1.64,1.988),-3.05,-.271],
 "landing_high":[Vector3(4.66,4.92,2.654),.71,-.329],
 "gallery":[Vector3(2.978,4.92,1.34),.714,-.482],
 "rafters":[Vector3(3.08,4.91,.586),2.018,-.554],
 "bookwalk":[Vector3(3.42,4.91,1.972),-2.556,-.144],
 "down":[Vector3(4.765,4.92,2.845),2.79,-.741],
 "bend":[Vector3(3.532,3.48,4.708),-1.564,.208],
 "centre":[Vector3(2.351,1.525,2.313),-1.695,.327],
 "heavens":[Vector3(3.512,4.91,.515),-1.63,-.253],
 "eaves":[Vector3(3.81,4.907,1.383),-1.743,.009],
 "high_glass":[Vector3(4.121,4.844,1.323),-1.649,.021],
 "stars":[Vector3(4.081,4.819,.401),-1.644,-.322],
 "tower":[Vector3(3.81,4.907,1.383),-1.743,.009],
 "loupe":[Vector3(3.81,4.907,1.383),-1.743,.009],
 "lamplight":[Vector3(3.81,4.907,1.383),-1.743,.009],
 "road_lights":[Vector3(3.81,4.907,1.383),-1.743,.009],
 "ships":[Vector3(3.81,4.907,1.383),-1.743,.009],
 "first":[Vector3(3.81,4.907,1.383),-1.743,.009],
 "watch":[Vector3(3.44,4.743,2.176),-2.336,-.139],
 "lens":[Vector3(4.097,4.726,1.067),-1.257,.013],
 "flights":[Vector3(2.413,2.376,3.955),-2.377,.35],
 "forest":[Vector3(3.043,2.991,4.598),-2.633,.74],
 "late":[Vector3(2.427,2.363,3.993),-2.237,.388],
 "astrolabe":[Vector3(3.59,4.93,.666),-1.483,-.243],
 "doors":preload("res://travel.gd").LOOKS[5],
 "doors_before":[Vector3(0,1.64,1.2),PI,.05],
 "luggage":[Vector3(-1.041,1.647,2.041),2.426,-.386],
 "pass":[Vector3(-1.238,1.662,2.713),2.593,.554],
 "sprig":[Vector3(-1.268,1.846,4.063),2.026,.632],
 "staff":[Vector3(-1.301,1.623,3.955),2.324,-.123],
 "fairway":[Vector3(-.22,1.642,1.503),2.443,-.162],
 "ferrule":[Vector3(-1.179,1.666,4.153),1.937,.636],
 "wayfarer":[Vector3(-1.143,1.163,3.148),2.601,.03],
 "wildflowers":[Vector3(-1.299,1.758,3.982),2.013,.531],
 "leavings":[Vector3(-1.208,1.236,3.022),2.378,-.911],
 "trappings":[Vector3(-2.15,1.186,3.103),2.658,-.693],
 "satchel":[Vector3(-2.072,1.159,2.938),2.575,-.591],
 "case":[Vector3(-1.255,1.197,4.369),1.302,-.546],
 "roadpack":[Vector3(-1.218,1.192,3.965),1.529,-.64],
 "bundles":[Vector3(-1.821,1.612,2.352),2.62,-.131],
 "westwall":[Vector3(-.387,1.666,2.428),2.18,.126],
 "doors_late":preload("res://travel.gd").LOOKS[5],
 "lantern_case":[Vector3(-1.372,1.22,2.926),2.483,-.873],
 "satchel_late":[Vector3(-2.072,1.163,2.938),2.575,-.591],
 "luggage_empty":[Vector3(-1.041,1.647,2.041),2.426,-.386],
 "landing":[Vector3(1.286,1.58,2.12),2.51,.061],
 "jamb":[Vector3(1.31,1.56,3.966),2.36,-.092],
 "oak":[Vector3(-.39,1.587,4.421),-2.73,-.209],
 "crown":[Vector3(.014,1.66,3.966),PI,.767],
 "thresholdfloor":[Vector3(.482,1.67,4.16),-.765,-.964],
 "bay":[Vector3(0,1.72,-3.8),0.,.01],
 "ledge":[Vector3(.75,1.68,-4.78),-.35,-.61],
 "inside":[Vector3(-.31,1.68,-4.53),-2.85,-.04],
 "corner":[Vector3(3.27,1.68,2.394),.87,-.04],
 "terrace":[Vector3(0,1.68,-7.17),0.,-.09],
 "abutment":[Vector3(0,1.72,-7.17),0.,-.09],
 "dry":[Vector3(0,1.72,-7.17),0.,-.09],
 "fog":[Vector3(0,1.72,-7.17),0.,-.09],
 "shower":[Vector3(0,1.72,-7.17),0.,-.09],
 "nocturne":[Vector3(0,1.72,-7.17),0.,-.09],
 "storm_at_night":[Vector3(0,1.72,-7.17),0.,-.09],
 "shower_west":[Vector3(-2.44,1.68,-7.42),1.3,-.04],
 "dark_east":[Vector3(2.42,1.68,-7.48),-1.21,-.01],
 "rain_floor":[Vector3(.0,1.545,-5.45),-.828,-1.06],
 "clear_floor":[Vector3(.0,1.545,-5.45),-.828,-1.06],
 "rain_stone":[Vector3(-.941,1.206,-6.23),-1.333,-.64],
 "clear_stone":[Vector3(-.941,1.206,-6.23),-1.333,-.64],
 "floor_night":[Vector3(-.941,1.206,-6.23),-1.333,-.64],
 "source_w":[Vector3(0,1.72,-7.17),1.21,-.051],
 "source_e":[Vector3(0,1.72,-7.17),-1.26,-.051],
 "spring_w":[Vector3(-2.53,1.67,-7.91),1.508,-.096],
 "spring_e":[Vector3(2.45,1.67,-7.42),-1.474,-.096],
 "dark_west":[Vector3(-2.44,1.68,-7.42),1.3,-.04],
 "shower_east":[Vector3(2.42,1.68,-7.48),-1.21,-.01],
 "sky_bank":[Vector3(0,1.72,-7.17),0.,.51],
 "overhead":[Vector3(0,1.72,-7.17),-.52,.96],
 "rainhall":[Vector3(0,1.68,4.2),0.,0.],
 "ravine":[Vector3(-.7,1.68,-7.9),-.36,-.73],
 "threshold":[Vector3(0,1.68,-7.8),PI,.012],
 "rain":[Vector3(-.057,1.67,-4.1),-.26,-.064],
 "mist":[Vector3(.131,1.68,-6.7),.11,-.13],
 "atlas":[Vector3(2.49,1.69,-2.536),-.18,-.39],
 "cartographer":[Vector3(2.77,1.703,-2.676),0.,-.482],
 "choir":[Vector3(-2.452,1.573,-2.639),.246,-.202],
 "minstrel":[Vector3(-2.856,1.45,-2.921),-.114,-.159],
 "stones":[Vector3(-2.532,1.607,-2.67),.245,-.215],
 "backdrop":[Vector3(0.,1.68,-7.913),0.,-.23],
 "north":[Vector3(-.236,1.72,-7.89),.29,.22],
 "west":[Vector3(-2.44,1.68,-7.42),1.3,-.04],
 "east":[Vector3(2.42,1.68,-7.48),-1.21,-.01],
 "drift":[Vector3(.09,1.62,-7.914),-.12,-1.177],
 "steps":[Vector3(-1.08,1.63,-7.8),.94,-.41],
 "lodge":[Vector3(-3.1,1.59,-6.861),-2.146,.37],
 "canopy":[Vector3(1.449,1.55,-6.812),-.76,.373],
 "lodgefloor":[Vector3(2.63,1.49,1.57),-.23,-1.021],
 "roots":[Vector3(-.21,1.68,-7.914),.755,-1.412],
 "wings":[Vector3(-2.762,1.68,-6.747),2.116,-.11],
 "red":[Vector3(-2.47,1.68,-7.35),.734,-.12],
 "dawn":[Vector3(.63,1.68,-3.86),-.183,.047],
 "road":[Vector3(.13,1.68,-7.52),-.01,-.095],
 "night":ENTRANCE,
}
func lanes(r):
 var span=.0
 var count=0
 for name in ["crescent_leaf","meridian_leaf","barley","thrush","orrery_leaf","crossing_leaf","swallow_leaf","river_leaf","botany_leaf","ephemeris","river_survey","mason"]:
  var target=VIEWS[name][0]
  var path=r.travel.route(ENTRANCE[0],target)
  if !path or !r.allowed(target):
   push_error("No passage to "+name)
   return false
  var d=path.get_baked_length()
  span+=d
  var n=ceili(d/.018)
  for i in range(n+1):
   var at=path.sample_baked(d*i/n)
   if !r.allowed(at):
    push_error("An obstruction near "+name+" at "+str(at))
    return false
   count+=1
 print("Shelf passages ",count," samples along ",snappedf(span,.01)," metres")
 return true

func capture(r):
 var args=OS.get_cmdline_user_args()
 var seconds=float(OS.get_environment("STUDY_SECONDS"))
 var directory=OS.get_environment("STUDY_OUT")
 var vp=r.get_viewport()
 var filter=OS.get_environment("STUDY_VIEWS").split(",",false)
 if directory.is_empty() or !DirAccess.dir_exists_absolute(directory):
  r.get_tree().quit(2)
  return
 if "--fixtures" in args:r.navigator.demo()
 if "--native" in args:r.apply_scale(1.)
 if "--uncap" in args:
  DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
  Engine.max_fps=0
 for i in 12:await RenderingServer.frame_post_draw
 if "--budget" in args:
  await preload("res://budget.gd").new().run(r,directory)
  return
 for requested in filter:
  if !VIEWS.has(requested):
   push_error("Unrecognised study view: "+requested)
   r.get_tree().quit(3)
   return
 r.set_process(false)
 for node in r.get_children():
  if node is Control:node.hide()
 print("FRAME ",r.get_window().size," scale ",vp.scaling_3d_scale," ",RenderingServer.get_current_rendering_method())
 if "--sightlines" in args and "--test" in args:
  await preload("res://sightlines.gd").new().visit(r,directory,args)
  return
 if "--miniature" in args and "--test" in args:
  var model=load("res://miniature.gd").new()
  await model.miniature(r,directory)
  await r.get_tree().process_frame
  r.get_tree().quit()
  return
 for key in VIEWS:
  if filter.size() and !filter.has(key):continue
  r.detail_lens.normal(r.cam)
  r.drawer.leave()
  r.lookout.leave()
  r.spy.leave()
  r.handle_command("lectern off")
  r.satchel.count(3 if key in ["satchel","case","trappings","leavings","roadpack","luggage","satchel_late"] else 0)
  r.handle_command("letters 2" if key=="seal_lit" or key.begins_with("visitor") else "letters 0")
  if !"--fixtures" in args:
   r.gem.set_shader_parameter("attention",1. if key=="crystal_request" else 0.)
   r.gem.set_shader_parameter("warning",1. if key=="crystal_limit" else 0.)
  r.blaze.boiling(546 if key=="jet" else (28 if key in ["steam","boiling","pot","steeping","hot_tea"] else 0))
  var shot=VIEWS[key]
  r.navigator.lantern.change(key in ["taper","taper_late","lamp_late"])
  r.navigator.lantern.update(.0,r.t,true)
  r.clock_mode=3 if key in ["barley_moon","thrush_moon","orrery_leaf_moon","river_leaf_moon","westfoot_moon","coppercup_moon","eastcup_moon","ash_lamp_moon","heldshelf_moon","tallow_moon","reading_wick_moon","spilled_moon","new_letter_moon","poker_moon","banked_iron_moon","fireside_moon","north_pier_moon","footing_moon","flue_moon","chair_leg_moon","truss_face_moon","wax_basin_moon","supper_late","hearth_sweep_late","cuttings_late","cloak_late","wool_late","step_wick_late","peg_late","iron_shoe_late","wanderer_late","route_late","plinth_dark","rear_light","taper_late","lamp_late","harp_dusk","shears_late","wilding_late","andiron_dusk","shod_night","mended_night","zenith_night","brace_night","storm_at_night","nocturne","floor_night","dark_west","dark_east","night","visitor_night","warden_dark","warden_turn","ivy_late","causeway_dark","star_clock","weather_at_night","arcade_dark","glass_late","brass_late","books_late","doors_late","satchel_late","chimney_late","rocker_late","hearth_night","ash_late","drawer_dark","lanterns_late","casework_late","tinder_late","crystal_night","road","late","pendent_late","astrolabe","lamplight","road_lights"] else (2 if key in ["dawn","visitor_dawn","balcony_dawn","arcade_eve","side_evening","ink_dusk","afterglow"] else 1)
  r.air.mode=3 if key in ["rainhall","rain_floor","rain_stone","floor_night","overhead","sky_bank","storm_at_night","shower","shower_west","shower_east","rain","warden_rain","window_rain","weather_at_night","hall_rain","elbow_rain"] else (2 if key in ["fog","mist","window_mist","mist_plate"] else (1 if key in ["dry","clear_floor","clear_stone","nocturne","west","east","dark_west","dark_east","source_e","source_w","spring_w","spring_e"] else 0))
  r.clock_min=-1
  r.cycle_sky()
  r.navigator.hours.update(true)
  r.cam.position=shot[0]
  r.face(shot[2],shot[1])
  r.cam.fov=22. if key.begins_with("causeway") else (16. if key=="leaf_turn" else 68.)
  var passage={"warden":13.871,"warden_dark":14.126,"warden_west":83.2,"warden_east":25.7,"warden_mid":51.6,"warden_rain":12.41,"warden_turn":30.83,"causeway_dark":74.52,"causeway_toll":4.123}
  r.air.keeper.at(passage.get(key,12.792),r.air.sun,r.air.storm)
  if shot.size()>3:r.cam.fov=shot[3]
  if key in ["cramp","doubler"]:r.cam.fov=26.
  if key in ["step_wick","step_wick_late","iron_shoe","iron_shoe_late","post_head"]:r.cam.fov=33.
  if key=="soleplate":r.cam.fov=20.
  if key in ["wanderer","wanderer_late"]:r.cam.fov=18.
  if key in ["backstrap","worn_laces"]:r.cam.fov=21.
  if key=="kettle_iron":r.cam.fov=14.
  if key=="clamp":r.cam.fov=32.
  if key in ["shears","shears_late"]:r.cam.fov=25.
  if key in ["dropped_hood","wool_hem","wool_late"]:r.cam.fov=41.
  if key in ["pin_hook","loop_top"]:r.cam.fov=28.
  if key in ["lockplate","rear_leg","tassel"]:r.cam.fov=34.
  if key in ["lamp_lens","lamp_late","harp_back","harp_dusk","the_throw"]:r.cam.fov=33.
  if key.begins_with("warden"):
   r.cam.look_at(r.air.keeper.body.position+Vector3.UP*1.239)
   r.cam.fov=5.48 if key in ["warden","warden_dark","warden_mid"] else 9.73
  if key.begins_with("visitor"):
   var times={"visitor_spread":1.141,"visitor_low":1.288,"visitor_approach":.878}
   r.cam.v_offset=.0
   if key in times:
    r.courier.sail(times[key],false)
   else:
    r.courier.habit(4.712 if key=="visitor_throat" else (1.919 if key=="visitor_tucked" else .123))
   if key=="visitor_coins":r.cam.fov=12.
   elif key=="visitor_approach":r.cam.fov=12.
   elif key in ["visitor_coins","visitor_throat","visitor_crown"]:r.cam.fov=18.
   elif key=="visitor_side":r.cam.fov=11.
   elif key=="visitor_spread":r.cam.fov=16.
   elif key=="visitor_low":r.cam.fov=31.
   elif key not in ["visitor_bench","visitor_entry"]:r.cam.fov=23.
  if key.begins_with("drawer_"):
   r.cam.v_offset=.0
   var open=key!="drawer_front"
   var kinds=[6,7,8,9,10,11] if key=="drawer_rear" else [0,1,2,3,4,5]
   if key=="drawer_lone":kinds=[1]
   if key=="drawer_empty" or !open:kinds=[]
   r.cedar.travel(1. if open else .0)
   r.cedar.present(kinds)
   if kinds.size():r.cedar.pose(0 if kinds.size()<=1 else 1,1.)
   if key=="drawer_wax":r.cam.fov=28.
   elif key not in ["drawer_front","drawer_edge"]:
    r.drawer.begin()
    r.drawer.receive("slips "+str(r.drawer.ticket)+" "+" ".join(kinds.map(func(i):return str(i))))
    r.drawer.choose(1)
    r.drawer.tick(.77,vp.get_visible_rect().size)
    for i in kinds.size():
     var point=r.drawer.eye.unproject_position(r.cedar.letters[i][0].global_position)
     if !vp.get_visible_rect().has_point(point) or r.drawer.hit(point)!=i:
      push_error("Missed writing drawer slot "+str(i))
    print("DRAWER ",key," checked ",kinds.size()," impressions at ",r.drawer.eye.fov," degrees")
  else:
   r.cedar.travel(.0)
   r.cedar.present([])
  if key.begins_with("casework"):
   r.handle_command("lectern 1400 1350 7200 6010" if key=="casework_wide" else "lectern 1655 1040 6690 6600")
   r.handle_command("inlay 2" if key=="casework_late" else "inlay 0")
  if key.begins_with("lanterns"):
   r.lookout.begin()
   r.lookout.tick(.51,vp.get_visible_rect().size)
   var frame=vp.get_visible_rect()
   for i in range(10):
    for point in [r.lookout.numbers[i],r.lookout.centres[i]]:
     if !frame.has_point(point) or r.lookout.hit(point)!=i:
      push_error("Missed standard "+str(i+1)+" at "+str(point))
   print("RIVER viewport ",frame.size,"   first cloth ",r.lookout.numbers[0],"   last cloth ",r.lookout.numbers[9])
  var scopes={"tower":5,"loupe":2,"lamplight":7,"road_lights":5,"ships":9,"first":0}
  if key in scopes:
   r.spy.begin(scopes[key])
   if key=="loupe":r.spy.aperture=10.69
   elif key in ["road_lights","first"]:r.spy.aperture=40.
   r.spy.tick(.2,vp.get_visible_rect().size)
  var instruments=["brass_bird","brass_bell","brass_lamp","brass_beacon","brass_rim"]
  if key in instruments or key in ["near_hours","near_sky","near_perch","near_bridge","near_oil","near_keeper","near_fire","near_red","near_gold"]:
   var uv=Vector2(.5,.5)
   var mult=2.39 if key in instruments else 4.
   var size=vp.get_visible_rect().size
   if key in ["near_hours","near_sky"]:
    var p=r.navigator.hours.positions[1 if key=="near_sky" else 0]
    uv=r.cam.unproject_position(p.origin)/size
   if key=="near_perch":
    r.handle_command("letters 1")
    uv=r.cam.unproject_position(r.courier.AIM)/size
    mult=6.4
   if key in ["near_red","near_gold"]:
    var stud=r.navigator.ribbons[0 if key=="near_red" else 1]
    uv=r.cam.unproject_position(r.targets[stud][0])/size
    mult=7.62 if key=="near_red" else 4.5
   if key=="near_oil":uv=Vector2(.796,.316)
   if key=="near_keeper":
    uv=r.cam.unproject_position(r.air.keeper.body.position+Vector3.UP*1.227)/size
    mult=11.4
   if key=="near_fire":uv=Vector2(.214,.417)
   r.detail_lens.adjust(log(mult)/log(r.detail_lens.NOTCH),uv,false,key in ["near_hours","near_sky","near_perch","near_red","near_gold"])
   r.detail_lens.tick(r.cam,size,1.)
   print("LENS ",key," at ",uv," span ",r.detail_lens.width)
  for i in 7:await RenderingServer.frame_post_draw
  if "--check-light" in args:check_lights(r,key)
  var elapsed=[]
  if seconds>0:
   r.set_process(true)
   r.yaw=shot[1]
   r.tilt=shot[2]
   print("SAMPLING ",key)
   var first=Time.get_ticks_usec()
   var prev=first
   while prev-first<seconds*1e6:
    await RenderingServer.frame_post_draw
    var sample=Time.get_ticks_usec()
    elapsed.append((sample-prev)/1000.)
    prev=sample
   elapsed.sort()
   print("PERF ",key," duration=",snapped((prev-first)*.000001,.01)," frames=",elapsed.size()," fps=",snapped(elapsed.size()*1e6/(prev-first),.1)," p50_ms=",elapsed[elapsed.size()/2]," p95_ms=",elapsed[int(elapsed.size()*.95)]," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
   r.set_process(false)
   if !r.cam.position.is_equal_approx(shot[0]):
    push_error("Position changed in "+key+" from "+str(shot[0])+" to "+str(r.cam.position))
   for node in r.get_children():
    if node is Control:node.hide()
   for i in 3:await RenderingServer.frame_post_draw
  # A full cycle of the hearth and the first second of the next. Use the
  # adapter’s 30 Hz simulation clock for one complete draw per sample.
  if "--ember-test" in args and "--still-time" in args and key in ["ash","ash_late"]:
   var record=FileAccess.open(directory+"/"+key+".rgb",FileAccess.WRITE)
   if !record:
    r.get_tree().quit(4)
    return
   for frame in 202:
    r.blaze.animate(frame/30.)
    await RenderingServer.frame_post_draw
    var data=vp.get_texture().get_image()
    data.convert(Image.FORMAT_RGB8)
    record.store_buffer(data.get_data())
   record.close()
   print("HEAT ",key," ",202," ",vp.size.x," ",vp.size.y)
  if "--vapour-test" in args and key=="steam":
   for i in 9:
    for frame in 7:await RenderingServer.frame_post_draw
    vp.get_texture().get_image().save_png(directory+"/plume%d.png"%i)
  if "--succession" in args and key=="ash":
   for i in 8:
    r.blaze.animate(.33+.241*i)
    for frame in 3:await RenderingServer.frame_post_draw
    vp.get_texture().get_image().save_png(directory+"/light%d.png"%i)
  var path=directory+"/"+key+".png"
  var shot_image=vp.get_texture().get_image()
  var err=shot_image.save_png(path)
  if "--wall" in args and key=="entry" and err==OK:
   err=shot_image.save_jpg(directory+"/desktop.jpg",.968)
  if err!=OK:
   push_error("Capture failed")
   r.get_tree().quit(3)
   return
  print("VIEW ",key," valid=",r.allowed(shot[0]))
 await r.get_tree().process_frame
 r.get_tree().quit()

# Optional only on the private gallery display. Include emitters that are
# currently dim and the closed drawer. The budget must hold as they brighten.
func check_lights(r,key):
 var plates=0
 var eyes=[r.cam,r.drawer.eye,r.lectern.eye]
 for eye in eyes:
  if eye:
   for node in eye.get_children():
    if node is MeshInstance3D and node.material_override==r.finish:plates+=1
 if plates!=1:push_error("Expected one shared contact pass at "+key)
 if key!="entry" or RenderingServer.get_current_rendering_method()!="mobile":return
 var bulbs=[]
 var desk=[]
 for source in r.lamps:
  var light=source[0]
  bulbs.append(light)
  if absf(light.position.z+1.)<.01 and absf(absf(light.position.x)-1.6)<.01:desk.append(light)
 bulbs.append(r.cedar.lamp)
 var limit=preload("res://lamplight.gd").MAX_ACTIVE
 var reported={}
 var floor_count=0
 var total=0
 var peak=0
 for node in r.find_children("*","GeometryInstance3D",true,false):
  if !(node is MeshInstance3D or node is MultiMeshInstance3D):continue
  if node.is_queued_for_deletion() or !node.is_visible_in_tree():continue
  if node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:continue
  if !(node.layers & (1 | preload("res://lamplight.gd").MASK)):continue
  var material=node.material_override
  var shader=material.shader.resource_path.get_file() if material is ShaderMaterial and material.shader else ""
  if shader=="marquetry.gdshader":continue
  var box=node.global_transform*node.get_aabb()
  var n=0
  for bulb in bulbs:
   if !(bulb.light_cull_mask & node.layers):continue
   var v=Vector3.ONE*bulb.omni_range
   if box.intersects(AABB(bulb.global_position-v,2.*v)):n+=1
  if n>limit:push_error(str(node.get_path()," has ",n," overlapping sources"))
  peak=maxi(n,peak)
  if shader=="flagstone.gdshader":floor_count+=1
  if shader in ["walnut.gdshader","boards.gdshader","missive.gdshader"] and box.has_point(Vector3(0,1.,-.54)):
   for candle in desk:
    if !(candle.light_cull_mask & node.layers):push_error("Missing desk light on "+shader)
   reported[shader]=true
  total+=1
 if desk.size()!=2 or reported.size()!=3 or floor_count<4 or peak<2:push_error("Incomplete lamp check "+str(reported))
 print("INTERIOR ",total," meshes ",bulbs.size()," lights peak ",peak," floor groups ",floor_count," desk ",reported.size())
