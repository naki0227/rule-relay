extends RefCounted

## Authored expansion sectors; coordinates use the native 1 m stage grid.
const SECTIONS := {
	"w6_river_run":
	[
		[
			[
				[Vector3i(-6, -1, 13), Vector3i(-5, -1, 13), "rock"],
				[Vector3i(-3, -2, 13), Vector3i(-1, -1, 15), "rock"],
				[Vector3i(-8, -2, 14), Vector3i(-4, -1, 15), "rock"],
				[Vector3i(0, -2, 14), Vector3i(4, -1, 15), "rock"],
				[Vector3i(-9, -3, 16), Vector3i(-3, -2, 20), "rock"],
				[Vector3i(-2, -1, 16), Vector3i(5, 0, 16), "rock"],
				[Vector3i(-2, -1, 17), Vector3i(4, 0, 20), "sand"],
				[Vector3i(-7, -3, 21), Vector3i(-2, -2, 21), "rock"],
				[Vector3i(3, -1, 21), Vector3i(4, 0, 21), "sand"],
			],
			[
				["decor_potted_plant", Vector3(3.5, 1, 19.5), 0.90],
			],
			Vector3(-1.5, 0, 15.5),
			[
				[Vector3i(-8, -1, 17), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(16, -1, -18), Vector3i(16, 2, -13), "rock"],
				[Vector3i(14, -1, -17), Vector3i(15, 1, -9), "rock"],
				[Vector3i(17, -1, -17), Vector3i(18, 3, -13), "sand"],
				[Vector3i(19, -1, -17), Vector3i(20, 2, -16), "sand"],
				[Vector3i(19, -1, -15), Vector3i(19, 3, -13), "sand"],
				[Vector3i(13, -1, -14), Vector3i(13, 1, -12), "rock"],
				[Vector3i(20, -1, -13), Vector3i(20, 0, -10), "rock"],
				[Vector3i(16, -1, -12), Vector3i(19, 0, -8), "rock"],
				[Vector3i(13, -1, -10), Vector3i(13, 1, -9), "rock"],
			],
			[
				["decor_boat", Vector3(17.5, 1, -8.5), 0.80],
				["decor_potted_plant", Vector3(18.5, 4, -15.5), 0.90],
			],
			null,
			[
				[Vector3i(17, 1, -12), Vector2i(-1, 0)],
			],
		],
	],
	"w6_long_ridge":
	[
		[
			[
				[Vector3i(-3, -2, 39), Vector3i(-1, -1, 41), "rock"],
				[Vector3i(1, -1, 39), Vector3i(2, -1, 39), "rock"],
				[Vector3i(-6, -2, 40), Vector3i(-4, -1, 41), "rock"],
				[Vector3i(0, -2, 40), Vector3i(2, -1, 41), "rock"],
				[Vector3i(-7, -1, 42), Vector3i(-2, 0, 42), "rock"],
				[Vector3i(-1, -3, 42), Vector3i(3, -2, 47), "rock"],
				[Vector3i(-6, -1, 43), Vector3i(-2, 1, 46), "sand"],
				[Vector3i(-6, -1, 47), Vector3i(-5, 0, 48), "sand"],
				[Vector3i(-4, -1, 47), Vector3i(-2, 1, 47), "sand"],
				[Vector3i(-2, -3, 48), Vector3i(1, -2, 48), "rock"],
			],
			[
				["decor_boat", Vector3(2.5, -1, 43.5), 0.80],
				["decor_potted_plant", Vector3(-4.5, 2, 46.5), 0.90],
			],
			Vector3(-1.5, 0, 41.5),
			[
				[Vector3i(-1, -1, 43), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(10, -3, -19), Vector3i(14, -2, -15), "rock"],
				[Vector3i(8, -2, -18), Vector3i(9, -1, -10), "rock"],
				[Vector3i(15, -3, -17), Vector3i(15, -2, -14), "rock"],
				[Vector3i(7, -2, -15), Vector3i(7, -1, -13), "rock"],
				[Vector3i(10, -1, -14), Vector3i(10, 0, -9), "rock"],
				[Vector3i(11, -1, -14), Vector3i(14, 0, -10), "sand"],
				[Vector3i(15, -1, -11), Vector3i(15, 0, -10), "sand"],
			],
			[
				["decor_potted_plant", Vector3(13.5, 1, -10.5), 0.90],
			],
			null,
			[
				[Vector3i(11, -1, -18), Vector2i(-1, 0)],
			],
		],
	],
	"w7_summit_1":
	[
		[
			[
				[Vector3i(-6, -1, 11), Vector3i(-5, 0, 13), "rock"],
				[Vector3i(-3, -1, 11), Vector3i(-1, 0, 13), "rock"],
				[Vector3i(-7, -1, 12), Vector3i(-7, 0, 13), "rock"],
				[Vector3i(-4, -1, 12), Vector3i(-4, 0, 13), "rock"],
				[Vector3i(0, -1, 12), Vector3i(3, 0, 13), "rock"],
				[Vector3i(-8, -2, 14), Vector3i(-3, -1, 18), "rock"],
				[Vector3i(-2, -1, 14), Vector3i(4, 1, 14), "rock"],
				[Vector3i(-2, -1, 15), Vector3i(3, 2, 17), "sand"],
				[Vector3i(-2, -1, 18), Vector3i(1, 2, 18), "sand"],
				[Vector3i(2, -1, 18), Vector3i(3, 1, 19), "sand"],
				[Vector3i(-6, -2, 19), Vector3i(-2, -1, 19), "rock"],
			],
			[
				["decor_potted_plant", Vector3(2.5, 3, 17.5), 0.90],
			],
			Vector3(-1.5, 1, 13.5),
			[
				[Vector3i(-7, 0, 15), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(-23, -3, -20), Vector3i(-20, -2, -16), "rock"],
				[Vector3i(-19, -2, -19), Vector3i(-18, -1, -11), "rock"],
				[Vector3i(-24, -3, -18), Vector3i(-24, -2, -15), "rock"],
				[Vector3i(-17, -2, -16), Vector3i(-17, -1, -14), "rock"],
				[Vector3i(-23, -1, -15), Vector3i(-21, 0, -11), "sand"],
				[Vector3i(-20, -1, -15), Vector3i(-20, 0, -10), "rock"],
				[Vector3i(-17, -1, -13), Vector3i(-17, -1, -12), "rock"],
				[Vector3i(-24, -1, -12), Vector3i(-24, 0, -11), "sand"],
			],
			[
				["decor_potted_plant", Vector3(-21.5, 1, -11.5), 0.90],
			],
			null,
			[
				[Vector3i(-21, -1, -19), Vector2i(1, 0)],
			],
		],
	],
	"w7_summit_2":
	[
		[
			[
				[Vector3i(-6, -1, 9), Vector3i(-5, 0, 11), "rock"],
				[Vector3i(-3, -1, 9), Vector3i(-1, 0, 11), "rock"],
				[Vector3i(-4, -1, 10), Vector3i(-4, 0, 11), "rock"],
				[Vector3i(0, -1, 10), Vector3i(2, 0, 11), "rock"],
				[Vector3i(-7, -1, 12), Vector3i(-2, 1, 12), "rock"],
				[Vector3i(-1, -2, 12), Vector3i(3, -1, 16), "rock"],
				[Vector3i(-6, -1, 13), Vector3i(-2, 1, 16), "sand"],
				[Vector3i(-6, -1, 17), Vector3i(-5, 1, 17), "sand"],
				[Vector3i(-2, -2, 17), Vector3i(1, -1, 17), "rock"],
			],
			[
				["decor_boat", Vector3(2.5, 0, 13.5), 0.80],
				["decor_potted_plant", Vector3(-4.5, 2, 15.5), 0.90],
			],
			Vector3(-1.5, 1, 11.5),
			[
				[Vector3i(-1, 0, 13), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(12, -3, -19), Vector3i(15, -2, -15), "rock"],
				[Vector3i(10, -2, -18), Vector3i(11, -1, -10), "rock"],
				[Vector3i(16, -3, -17), Vector3i(16, -2, -14), "rock"],
				[Vector3i(9, -2, -15), Vector3i(9, -1, -13), "rock"],
				[Vector3i(12, -1, -14), Vector3i(12, 0, -9), "rock"],
				[Vector3i(13, -1, -14), Vector3i(15, 1, -12), "sand"],
				[Vector3i(9, -1, -12), Vector3i(9, -1, -11), "rock"],
				[Vector3i(13, -1, -11), Vector3i(14, 1, -10), "sand"],
				[Vector3i(15, -1, -11), Vector3i(16, 0, -10), "sand"],
			],
			[
				["decor_potted_plant", Vector3(14.5, 2, -10.5), 0.90],
			],
			null,
			[
				[Vector3i(13, -1, -18), Vector2i(-1, 0)],
			],
		],
	],
	"w7_summit_4":
	[
		[
			[
				[Vector3i(-6, -1, 9), Vector3i(-5, 0, 11), "rock"],
				[Vector3i(-3, -1, 9), Vector3i(-1, 0, 11), "rock"],
				[Vector3i(-8, -1, 10), Vector3i(-7, 0, 11), "rock"],
				[Vector3i(-4, -1, 10), Vector3i(-4, 0, 11), "rock"],
				[Vector3i(0, -1, 10), Vector3i(4, 0, 11), "rock"],
				[Vector3i(-9, -2, 12), Vector3i(-3, -1, 16), "rock"],
				[Vector3i(-2, -1, 12), Vector3i(5, 1, 12), "rock"],
				[Vector3i(-2, -1, 13), Vector3i(4, 2, 15), "sand"],
				[Vector3i(-2, -1, 16), Vector3i(2, 2, 16), "sand"],
				[Vector3i(3, -1, 16), Vector3i(4, 1, 17), "sand"],
				[Vector3i(-7, -2, 17), Vector3i(-2, -1, 17), "rock"],
			],
			[
				["decor_potted_plant", Vector3(3.5, 3, 15.5), 0.90],
			],
			Vector3(-1.5, 1, 11.5),
			[
				[Vector3i(-8, 0, 13), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(23, -1, -19), Vector3i(23, 1, -13), "rock"],
				[Vector3i(21, -1, -18), Vector3i(22, 0, -8), "rock"],
				[Vector3i(24, -1, -18), Vector3i(27, 1, -17), "sand"],
				[Vector3i(24, -1, -16), Vector3i(26, 1, -13), "sand"],
				[Vector3i(20, -1, -14), Vector3i(20, 0, -10), "rock"],
				[Vector3i(27, -2, -13), Vector3i(27, -1, -9), "rock"],
				[Vector3i(23, -2, -12), Vector3i(26, -1, -7), "rock"],
			],
			[
				["decor_boat", Vector3(24.5, 0, -7.5), 0.80],
				["decor_potted_plant", Vector3(25.5, 2, -16.5), 0.90],
			],
			null,
			[
				[Vector3i(24, 0, -12), Vector2i(-1, 0)],
			],
		],
	],
}
