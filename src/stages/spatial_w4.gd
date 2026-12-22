extends RefCounted

## Authored expansion sectors; coordinates use the native 1 m stage grid.
const SECTIONS := {
	"w3_dash_beach":
	[
		[
			[
				[Vector3i(-3, -2, 7), Vector3i(-1, -1, 9), "rock"],
				[Vector3i(1, -1, 7), Vector3i(2, -1, 7), "rock"],
				[Vector3i(-6, -2, 8), Vector3i(-4, -1, 9), "rock"],
				[Vector3i(0, -2, 8), Vector3i(2, -1, 9), "rock"],
				[Vector3i(-7, -3, 10), Vector3i(-2, -2, 11), "rock"],
				[Vector3i(-1, -1, 10), Vector3i(3, 0, 10), "rock"],
				[Vector3i(0, -1, 11), Vector3i(3, 0, 13), "rock"],
				[Vector3i(-7, -3, 12), Vector3i(-3, -2, 13), "rock"],
				[Vector3i(-2, -2, 12), Vector3i(-1, -1, 14), "rock"],
				[Vector3i(-6, -2, 14), Vector3i(-3, -1, 14), "rock"],
				[Vector3i(-4, -1, 11), Vector3i(-4, 1, 11), "grass"],
			],
			[
				["tree_round", Vector3(2.5, 1, 12.5), 0.88],
				["decor_fern", Vector3(-0.5, 0, 13.5), 1.00],
			],
			Vector3(-1.5, 0, 9.5),
			[
				[Vector3i(-6, -1, 11), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(14, -1, -12), Vector3i(14, 0, -9), "rock"],
				[Vector3i(15, -1, -12), Vector3i(16, 1, -10), "rock"],
				[Vector3i(11, -1, -11), Vector3i(11, -1, -10), "rock"],
				[Vector3i(12, -2, -11), Vector3i(13, -1, -5), "rock"],
				[Vector3i(11, -2, -9), Vector3i(11, -1, -7), "rock"],
				[Vector3i(16, -2, -9), Vector3i(17, -1, -8), "rock"],
				[Vector3i(14, -3, -8), Vector3i(15, -2, -4), "rock"],
				[Vector3i(16, -3, -7), Vector3i(16, -2, -4), "rock"],
				[Vector3i(17, -2, -7), Vector3i(17, -1, -5), "rock"],
				[Vector3i(15, -1, -6), Vector3i(15, 1, -6), "grass"],
			],
			[
				["tree_tall", Vector3(15.5, -1, -4.5), 1.00],
				["tree_round", Vector3(15.5, 2, -10.5), 0.88],
				["decor_fern", Vector3(16.5, 0, -8.5), 1.00],
			],
			null,
			[
				[Vector3i(14, -1, -8), Vector2i(1, 0)],
			],
		],
	],
	"w4_creature_ladder":
	[
		[
			[
				[Vector3i(-16, -1, 0), Vector3i(-12, 0, 4), "rock"],
				[Vector3i(-11, -2, 1), Vector3i(-10, -1, 11), "rock"],
				[Vector3i(-9, -1, 2), Vector3i(-9, -1, 3), "rock"],
				[Vector3i(-17, -2, 5), Vector3i(-14, -1, 6), "rock"],
				[Vector3i(-12, -1, 5), Vector3i(-12, 0, 5), "rock"],
				[Vector3i(-9, -2, 5), Vector3i(-9, -1, 7), "rock"],
				[Vector3i(-13, -3, 6), Vector3i(-12, -2, 12), "rock"],
				[Vector3i(-17, -2, 7), Vector3i(-17, -1, 11), "rock"],
				[Vector3i(-16, -3, 7), Vector3i(-14, -2, 12), "rock"],
				[Vector3i(-13, -1, 8), Vector3i(-13, 1, 8), "grass"],
			],
			[
				["tree_tall", Vector3(-12.5, -1, 11.5), 1.00],
				["tree_round", Vector3(-14.5, 1, 1.5), 0.88],
				["decor_fern", Vector3(-15.5, 0, 5.5), 1.00],
			],
			Vector3(-10.5, 0, 6.5),
			[
				[Vector3i(-16, -1, 8), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(0, -1, -22), Vector3i(5, 8, -22), "rock"],
				[Vector3i(-1, -1, -21), Vector3i(3, 7, -19), "rock"],
				[Vector3i(4, -1, -21), Vector3i(5, 8, -21), "rock"],
				[Vector3i(6, -1, -21), Vector3i(9, 10, -20), "rock"],
				[Vector3i(4, -1, -20), Vector3i(4, 7, -19), "rock"],
				[Vector3i(5, -1, -19), Vector3i(9, 9, -19), "rock"],
				[Vector3i(0, -1, -18), Vector3i(8, 8, -17), "rock"],
				[Vector3i(3, -1, -16), Vector3i(5, 8, -16), "rock"],
				[Vector3i(7, -1, -16), Vector3i(8, 8, -16), "rock"],
				[Vector3i(2, 8, -20), Vector3i(2, 10, -20), "grass"],
			],
			[
				["tree_round", Vector3(8.5, 11, -19.5), 0.88],
				["decor_fern", Vector3(5.5, 9, -20.5), 1.00],
			],
			null,
			[
				[Vector3i(0, 8, -20), Vector2i(0, 1)],
			],
		],
	],
	"creature_nest":
	[
		[
			[
				[Vector3i(-6, -1, 9), Vector3i(-5, -1, 9), "rock"],
				[Vector3i(-3, -2, 9), Vector3i(-1, -1, 11), "rock"],
				[Vector3i(-7, -2, 10), Vector3i(-4, -1, 11), "rock"],
				[Vector3i(0, -2, 10), Vector3i(3, -1, 11), "rock"],
				[Vector3i(-8, -3, 12), Vector3i(-2, -2, 13), "rock"],
				[Vector3i(-1, -1, 12), Vector3i(4, 0, 12), "rock"],
				[Vector3i(0, -1, 13), Vector3i(4, 1, 15), "rock"],
				[Vector3i(-8, -3, 14), Vector3i(-3, -2, 15), "rock"],
				[Vector3i(-2, -2, 14), Vector3i(-1, -1, 16), "rock"],
				[Vector3i(-7, -2, 16), Vector3i(-3, -1, 16), "rock"],
				[Vector3i(-4, -1, 13), Vector3i(-4, 1, 13), "grass"],
			],
			[
				["tree_round", Vector3(3.5, 2, 14.5), 0.88],
				["decor_fern", Vector3(-0.5, 0, 15.5), 1.00],
			],
			Vector3(-1.5, 0, 11.5),
			[
				[Vector3i(-7, -1, 13), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(16, -1, -14), Vector3i(18, 2, -11), "rock"],
				[Vector3i(14, -1, -13), Vector3i(15, 1, -5), "rock"],
				[Vector3i(13, -1, -10), Vector3i(13, 1, -6), "rock"],
				[Vector3i(16, -1, -10), Vector3i(16, 2, -10), "rock"],
				[Vector3i(18, -1, -10), Vector3i(19, 1, -9), "rock"],
				[Vector3i(16, -1, -9), Vector3i(17, 0, -4), "rock"],
				[Vector3i(18, -1, -8), Vector3i(18, 0, -4), "rock"],
				[Vector3i(19, -1, -8), Vector3i(19, 1, -5), "rock"],
				[Vector3i(17, 1, -7), Vector3i(17, 3, -7), "grass"],
			],
			[
				["tree_tall", Vector3(17.5, 1, -4.5), 1.00],
				["tree_round", Vector3(17.5, 3, -12.5), 0.88],
				["decor_fern", Vector3(18.5, 2, -9.5), 1.00],
			],
			null,
			[
				[Vector3i(16, 1, -9), Vector2i(1, 0)],
			],
		],
	],
	"w4_weight_plates":
	[
		[
			[
				[Vector3i(-14, -1, 1), Vector3i(-11, 1, 4), "rock"],
				[Vector3i(-10, -1, 2), Vector3i(-8, 0, 3), "rock"],
				[Vector3i(-10, -1, 4), Vector3i(-9, 0, 10), "rock"],
				[Vector3i(-15, -1, 5), Vector3i(-13, 0, 6), "rock"],
				[Vector3i(-11, -1, 5), Vector3i(-11, 1, 5), "rock"],
				[Vector3i(-8, -1, 5), Vector3i(-8, 0, 7), "rock"],
				[Vector3i(-12, -2, 6), Vector3i(-11, -1, 11), "rock"],
				[Vector3i(-15, -1, 7), Vector3i(-15, 0, 10), "rock"],
				[Vector3i(-14, -2, 7), Vector3i(-13, -1, 11), "rock"],
				[Vector3i(-12, 0, 8), Vector3i(-12, 2, 8), "grass"],
			],
			[
				["tree_tall", Vector3(-11.5, 0, 10.5), 1.00],
				["tree_round", Vector3(-12.5, 2, 2.5), 0.88],
				["decor_fern", Vector3(-13.5, 1, 5.5), 1.00],
			],
			Vector3(-9.5, 1, 6.5),
			[
				[Vector3i(-14, 0, 8), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(-9, -1, -25), Vector3i(-4, 0, -25), "rock"],
				[Vector3i(-10, -2, -24), Vector3i(-6, -1, -22), "rock"],
				[Vector3i(-5, -1, -24), Vector3i(-4, 0, -24), "rock"],
				[Vector3i(-3, -1, -24), Vector3i(0, 2, -23), "rock"],
				[Vector3i(-5, -2, -23), Vector3i(-5, -1, -22), "rock"],
				[Vector3i(-4, -1, -22), Vector3i(0, 1, -22), "rock"],
				[Vector3i(-9, -1, -21), Vector3i(-1, 0, -20), "rock"],
				[Vector3i(-6, -1, -19), Vector3i(-4, 0, -19), "rock"],
				[Vector3i(-2, -1, -19), Vector3i(-1, 0, -19), "rock"],
				[Vector3i(-7, 0, -23), Vector3i(-7, 2, -23), "grass"],
			],
			[
				["tree_round", Vector3(-0.5, 3, -22.5), 0.88],
				["decor_fern", Vector3(-3.5, 1, -23.5), 1.00],
			],
			null,
			[
				[Vector3i(-9, 0, -23), Vector2i(0, 1)],
			],
		],
	],
	"w4_herd_path":
	[
		[
			[
				[Vector3i(-6, -1, 9), Vector3i(-5, 0, 11), "rock"],
				[Vector3i(-3, -1, 9), Vector3i(-1, 0, 11), "rock"],
				[Vector3i(-7, -1, 10), Vector3i(-7, 0, 11), "rock"],
				[Vector3i(-4, -1, 10), Vector3i(-4, 0, 11), "rock"],
				[Vector3i(0, -1, 10), Vector3i(3, 0, 11), "rock"],
				[Vector3i(-8, -2, 12), Vector3i(-2, -1, 13), "rock"],
				[Vector3i(-1, -1, 12), Vector3i(4, 1, 12), "rock"],
				[Vector3i(0, -1, 13), Vector3i(4, 1, 16), "rock"],
				[Vector3i(-8, -2, 14), Vector3i(-3, -1, 16), "rock"],
				[Vector3i(-2, -1, 14), Vector3i(-1, 0, 17), "rock"],
				[Vector3i(-7, -1, 17), Vector3i(-3, 0, 17), "rock"],
				[Vector3i(-4, 0, 13), Vector3i(-4, 2, 13), "grass"],
			],
			[
				["tree_round", Vector3(3.5, 2, 15.5), 0.88],
				["decor_fern", Vector3(-0.5, 1, 16.5), 1.00],
			],
			Vector3(-1.5, 1, 11.5),
			[
				[Vector3i(-7, 0, 13), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(28, -1, -3), Vector3i(28, 1, 1), "rock"],
				[Vector3i(29, -1, -3), Vector3i(30, 2, 0), "rock"],
				[Vector3i(26, -1, -2), Vector3i(27, 0, 6), "rock"],
				[Vector3i(25, -1, 1), Vector3i(25, 0, 3), "rock"],
				[Vector3i(30, -1, 1), Vector3i(31, 0, 2), "rock"],
				[Vector3i(28, -2, 2), Vector3i(29, -1, 7), "rock"],
				[Vector3i(30, -2, 3), Vector3i(30, -1, 7), "rock"],
				[Vector3i(31, -1, 3), Vector3i(31, 0, 6), "rock"],
				[Vector3i(25, -1, 5), Vector3i(25, 0, 6), "rock"],
				[Vector3i(29, 0, 4), Vector3i(29, 2, 4), "grass"],
			],
			[
				["tree_tall", Vector3(29.5, 0, 6.5), 1.00],
				["tree_round", Vector3(29.5, 3, -1.5), 0.88],
				["decor_fern", Vector3(30.5, 1, 1.5), 1.00],
			],
			null,
			[
				[Vector3i(28, 0, 2), Vector2i(1, 0)],
			],
		],
	],
	"w4_deep_forest":
	[
		[
			[
				[Vector3i(-6, -1, 11), Vector3i(-5, 0, 13), "rock"],
				[Vector3i(-3, -1, 11), Vector3i(-1, 0, 13), "rock"],
				[Vector3i(-8, -1, 12), Vector3i(-7, 0, 13), "rock"],
				[Vector3i(-4, -1, 12), Vector3i(-4, 0, 13), "rock"],
				[Vector3i(0, -1, 12), Vector3i(4, 0, 13), "rock"],
				[Vector3i(-9, -1, 14), Vector3i(-3, 1, 14), "rock"],
				[Vector3i(-2, -2, 14), Vector3i(5, -1, 15), "rock"],
				[Vector3i(-9, -1, 15), Vector3i(-4, 2, 19), "rock"],
				[Vector3i(-3, -1, 16), Vector3i(-2, 0, 20), "rock"],
				[Vector3i(-1, -2, 16), Vector3i(5, -1, 19), "rock"],
				[Vector3i(-1, -1, 20), Vector3i(4, 0, 20), "rock"],
				[Vector3i(0, 0, 15), Vector3i(0, 2, 15), "grass"],
			],
			[
				["tree_tall", Vector3(4.5, 0, 15.5), 1.00],
				["tree_round", Vector3(-7.5, 3, 18.5), 0.88],
				["decor_fern", Vector3(-2.5, 1, 19.5), 1.00],
			],
			Vector3(-1.5, 1, 13.5),
			[
				[Vector3i(-2, 0, 14), Vector2i(0, 1)],
			],
		],
		[
			[
				[Vector3i(29, -2, -3), Vector3i(32, -1, 1), "rock"],
				[Vector3i(27, -1, -2), Vector3i(28, 0, 6), "rock"],
				[Vector3i(33, -1, -2), Vector3i(33, 0, 3), "rock"],
				[Vector3i(26, -1, 1), Vector3i(26, 0, 3), "rock"],
				[Vector3i(29, -2, 2), Vector3i(30, -1, 2), "rock"],
				[Vector3i(31, -1, 2), Vector3i(32, 0, 3), "rock"],
				[Vector3i(29, -1, 3), Vector3i(29, 1, 7), "rock"],
				[Vector3i(30, -1, 4), Vector3i(32, 1, 7), "rock"],
				[Vector3i(26, -1, 5), Vector3i(26, 0, 6), "rock"],
				[Vector3i(30, 0, 0), Vector3i(30, 2, 0), "grass"],
			],
			[
				["tree_tall", Vector3(30.5, 0, -1.5), 1.00],
				["tree_round", Vector3(31.5, 2, 6.5), 0.88],
				["decor_fern", Vector3(32.5, 1, 3.5), 1.00],
			],
			null,
			[
				[Vector3i(29, 0, 2), Vector2i(1, 0)],
			],
		],
	],
}
