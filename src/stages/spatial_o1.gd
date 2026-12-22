extends RefCounted

## Authored expansion sectors; coordinates use the native 1 m stage grid.
const SECTIONS := {
	"o1_1":
	[
		[
			[
				[Vector3i(-6, -1, 13), Vector3i(-5, -1, 13), "sand"],
				[Vector3i(-3, -2, 13), Vector3i(-1, -1, 15), "sand"],
				[Vector3i(-6, -2, 14), Vector3i(-4, -1, 15), "sand"],
				[Vector3i(0, -2, 14), Vector3i(2, -1, 15), "sand"],
				[Vector3i(-6, -3, 16), Vector3i(-3, -2, 18), "rock"],
				[Vector3i(-2, -2, 16), Vector3i(0, -1, 20), "sand"],
				[Vector3i(1, -1, 16), Vector3i(2, 0, 16), "sand"],
				[Vector3i(1, -1, 17), Vector3i(2, 1, 17), "sand"],
				[Vector3i(1, -1, 18), Vector3i(2, 2, 18), "sand"],
				[Vector3i(-6, -2, 19), Vector3i(-3, -1, 20), "sand"],
				[Vector3i(1, -2, 19), Vector3i(2, -1, 19), "sand"],
				[Vector3i(1, -2, 20), Vector3i(1, -1, 20), "sand"],
				[Vector3i(-6, 2, 18), Vector3i(0, 2, 19), "rock"],
			],
			[
				["decor_gear", Vector3(-3.5, -1, 17.5), 1.15],
			],
			Vector3(-1.5, 0, 17.5),
			[
				[Vector3i(-6, -1, 17), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(9, -1, -16), Vector3i(9, -1, -15), "sand"],
				[Vector3i(10, -2, -16), Vector3i(11, -1, -8), "sand"],
				[Vector3i(12, -1, -16), Vector3i(12, 0, -15), "sand"],
				[Vector3i(13, -1, -16), Vector3i(13, 1, -15), "sand"],
				[Vector3i(14, -1, -16), Vector3i(14, 2, -15), "sand"],
				[Vector3i(15, -2, -15), Vector3i(15, -1, -8), "sand"],
				[Vector3i(12, -2, -14), Vector3i(14, -1, -12), "sand"],
				[Vector3i(9, -2, -13), Vector3i(9, -1, -11), "sand"],
				[Vector3i(12, -3, -11), Vector3i(13, -2, -8), "rock"],
				[Vector3i(14, -2, -11), Vector3i(14, -1, -8), "sand"],
				[Vector3i(14, 2, -14), Vector3i(15, 2, -8), "rock"],
			],
			[
				["decor_gear", Vector3(13.5, -1, -9.5), 1.15],
			],
			null,
			[
				[Vector3i(12, -1, -10), Vector2i(0, -1)],
			],
		],
	],
	"o1_2":
	[
		[
			[
				[Vector3i(-16, -2, 3), Vector3i(-15, -1, 8), "sand"],
				[Vector3i(-14, -1, 3), Vector3i(-14, 2, 4), "sand"],
				[Vector3i(-13, -1, 3), Vector3i(-13, 1, 4), "sand"],
				[Vector3i(-12, -1, 3), Vector3i(-12, 0, 4), "sand"],
				[Vector3i(-11, -2, 3), Vector3i(-10, -1, 13), "sand"],
				[Vector3i(-17, -2, 4), Vector3i(-17, -1, 13), "sand"],
				[Vector3i(-9, -1, 4), Vector3i(-9, -1, 5), "sand"],
				[Vector3i(-14, -2, 5), Vector3i(-12, -1, 8), "sand"],
				[Vector3i(-9, -2, 7), Vector3i(-9, -1, 9), "sand"],
				[Vector3i(-16, -2, 9), Vector3i(-16, -1, 13), "sand"],
				[Vector3i(-15, -3, 9), Vector3i(-12, -2, 13), "rock"],
				[Vector3i(-15, 2, 5), Vector3i(-14, 2, 13), "rock"],
			],
			[
				["decor_gear", Vector3(-12.5, -1, 10.5), 1.15],
				["decor_cog", Vector3(-15.5, 0, 7.5), 0.85],
			],
			Vector3(-12.5, 0, 8.5),
			[
				[Vector3i(-13, -1, 9), Vector2i(1, 0)],
			],
		],
		[
			[
				[Vector3i(-14, -1, -12), Vector3i(-14, 2, -11), "sand"],
				[Vector3i(-13, -1, -12), Vector3i(-13, 1, -11), "sand"],
				[Vector3i(-12, -1, -12), Vector3i(-12, 0, -11), "sand"],
				[Vector3i(-11, -2, -12), Vector3i(-10, -1, -4), "sand"],
				[Vector3i(-9, -1, -12), Vector3i(-9, -1, -11), "sand"],
				[Vector3i(-15, -2, -11), Vector3i(-15, -1, -4), "sand"],
				[Vector3i(-14, -2, -10), Vector3i(-12, -1, -8), "sand"],
				[Vector3i(-9, -2, -9), Vector3i(-9, -1, -7), "sand"],
				[Vector3i(-14, -2, -7), Vector3i(-14, -1, -4), "sand"],
				[Vector3i(-13, -3, -7), Vector3i(-12, -2, -4), "rock"],
				[Vector3i(-15, 2, -10), Vector3i(-14, 2, -4), "rock"],
			],
			[
				["decor_gear", Vector3(-12.5, -1, -5.5), 1.15],
			],
			null,
			[
				[Vector3i(-13, -1, -7), Vector2i(1, 0)],
			],
		],
	],
	"o1_3":
	[
		[
			[
				[Vector3i(-6, -1, 14), Vector3i(-5, -1, 14), "sand"],
				[Vector3i(-3, -2, 14), Vector3i(-1, -1, 16), "sand"],
				[Vector3i(-7, -2, 15), Vector3i(-4, -1, 16), "sand"],
				[Vector3i(0, -2, 15), Vector3i(3, -1, 16), "sand"],
				[Vector3i(-7, -3, 17), Vector3i(-3, -2, 19), "rock"],
				[Vector3i(-2, -2, 17), Vector3i(1, -1, 21), "sand"],
				[Vector3i(2, -1, 17), Vector3i(3, 0, 17), "sand"],
				[Vector3i(2, -1, 18), Vector3i(3, 1, 18), "sand"],
				[Vector3i(2, -1, 19), Vector3i(3, 2, 19), "sand"],
				[Vector3i(-7, -2, 20), Vector3i(-3, -1, 21), "sand"],
				[Vector3i(2, -2, 20), Vector3i(3, -1, 20), "sand"],
				[Vector3i(2, -2, 21), Vector3i(2, -1, 21), "sand"],
				[Vector3i(-7, 2, 19), Vector3i(1, 2, 20), "rock"],
			],
			[
				["decor_gear", Vector3(-3.5, -1, 18.5), 1.15],
			],
			Vector3(-1.5, 0, 18.5),
			[
				[Vector3i(-7, -1, 18), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(-14, -2, -1), Vector3i(-13, -1, 5), "sand"],
				[Vector3i(-12, -3, -1), Vector3i(-11, -2, 2), "rock"],
				[Vector3i(-10, -2, -1), Vector3i(-9, -1, 7), "sand"],
				[Vector3i(-8, -2, 2), Vector3i(-8, -1, 4), "sand"],
				[Vector3i(-12, -2, 3), Vector3i(-11, -1, 5), "sand"],
				[Vector3i(-14, -2, 6), Vector3i(-14, -1, 6), "sand"],
				[Vector3i(-13, -1, 6), Vector3i(-13, 2, 7), "sand"],
				[Vector3i(-12, -1, 6), Vector3i(-12, 1, 7), "sand"],
				[Vector3i(-11, -1, 6), Vector3i(-11, 0, 7), "sand"],
				[Vector3i(-8, -1, 6), Vector3i(-8, -1, 7), "sand"],
				[Vector3i(-14, 2, -1), Vector3i(-13, 2, 5), "rock"],
			],
			[
				["decor_gear", Vector3(-11.5, -1, 1.5), 1.15],
			],
			null,
			[
				[Vector3i(-12, -1, -1), Vector2i(1, 0)],
			],
		],
	],
	"o1_4":
	[
		[
			[
				[Vector3i(-13, -2, 2), Vector3i(-13, -1, 12), "sand"],
				[Vector3i(-12, -1, 2), Vector3i(-12, 2, 3), "sand"],
				[Vector3i(-11, -1, 2), Vector3i(-11, 1, 3), "sand"],
				[Vector3i(-10, -1, 2), Vector3i(-10, 0, 3), "sand"],
				[Vector3i(-9, -2, 2), Vector3i(-8, -1, 12), "sand"],
				[Vector3i(-14, -2, 3), Vector3i(-14, -1, 12), "sand"],
				[Vector3i(-7, -1, 3), Vector3i(-7, -1, 4), "sand"],
				[Vector3i(-12, -2, 4), Vector3i(-10, -1, 7), "sand"],
				[Vector3i(-7, -2, 6), Vector3i(-7, -1, 8), "sand"],
				[Vector3i(-12, -3, 8), Vector3i(-10, -2, 12), "rock"],
				[Vector3i(-13, 2, 4), Vector3i(-12, 2, 12), "rock"],
			],
			[
				["decor_gear", Vector3(-10.5, -1, 9.5), 1.15],
			],
			Vector3(-10.5, 0, 7.5),
			[
				[Vector3i(-11, -1, 8), Vector2i(1, 0)],
			],
		],
		[
			[
				[Vector3i(-14, -1, -13), Vector3i(-14, 2, -12), "sand"],
				[Vector3i(-13, -1, -13), Vector3i(-13, 1, -12), "sand"],
				[Vector3i(-12, -1, -13), Vector3i(-12, 0, -12), "sand"],
				[Vector3i(-11, -2, -13), Vector3i(-10, -1, -5), "sand"],
				[Vector3i(-9, -1, -13), Vector3i(-9, -1, -12), "sand"],
				[Vector3i(-15, -2, -12), Vector3i(-15, -1, -5), "sand"],
				[Vector3i(-14, -2, -11), Vector3i(-12, -1, -9), "sand"],
				[Vector3i(-9, -2, -10), Vector3i(-9, -1, -8), "sand"],
				[Vector3i(-14, -2, -8), Vector3i(-14, -1, -5), "sand"],
				[Vector3i(-13, -3, -8), Vector3i(-12, -2, -5), "rock"],
				[Vector3i(-15, 2, -11), Vector3i(-14, 2, -5), "rock"],
			],
			[
				["decor_gear", Vector3(-12.5, -1, -6.5), 1.15],
			],
			null,
			[
				[Vector3i(-13, -1, -8), Vector2i(1, 0)],
			],
		],
	],
	"o1_5":
	[
		[
			[
				[Vector3i(-6, -1, 9), Vector3i(-5, -1, 9), "sand"],
				[Vector3i(-3, -2, 9), Vector3i(-1, -1, 11), "sand"],
				[Vector3i(-8, -2, 10), Vector3i(-4, -1, 11), "sand"],
				[Vector3i(0, -2, 10), Vector3i(4, -1, 11), "sand"],
				[Vector3i(-8, -3, 12), Vector3i(-3, -2, 15), "rock"],
				[Vector3i(-2, -2, 12), Vector3i(2, -1, 17), "sand"],
				[Vector3i(3, -1, 12), Vector3i(4, 0, 12), "sand"],
				[Vector3i(3, -1, 13), Vector3i(4, 1, 13), "sand"],
				[Vector3i(3, -1, 14), Vector3i(4, 2, 14), "sand"],
				[Vector3i(3, -2, 15), Vector3i(4, -1, 16), "sand"],
				[Vector3i(-8, -2, 16), Vector3i(-3, -1, 17), "sand"],
				[Vector3i(3, -2, 17), Vector3i(3, -1, 17), "sand"],
				[Vector3i(-8, 2, 14), Vector3i(2, 2, 15), "rock"],
			],
			[
				["decor_gear", Vector3(-3.5, -1, 13.5), 1.15],
				["decor_cog", Vector3(-0.5, 0, 16.5), 0.85],
			],
			Vector3(-1.5, 0, 13.5),
			[
				[Vector3i(-8, -1, 13), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(-15, -2, -19), Vector3i(-14, -1, -12), "sand"],
				[Vector3i(-13, -3, -19), Vector3i(-11, -2, -16), "rock"],
				[Vector3i(-10, -2, -19), Vector3i(-9, -1, -11), "sand"],
				[Vector3i(-8, -1, -19), Vector3i(-8, -1, -18), "sand"],
				[Vector3i(-8, -2, -16), Vector3i(-8, -1, -14), "sand"],
				[Vector3i(-13, -2, -15), Vector3i(-11, -1, -13), "sand"],
				[Vector3i(-13, -1, -12), Vector3i(-13, 2, -11), "sand"],
				[Vector3i(-12, -1, -12), Vector3i(-12, 1, -11), "sand"],
				[Vector3i(-11, -1, -12), Vector3i(-11, 0, -11), "sand"],
				[Vector3i(-14, -2, -11), Vector3i(-14, -1, -11), "sand"],
				[Vector3i(-14, 2, -19), Vector3i(-13, 2, -13), "rock"],
			],
			[
				["decor_gear", Vector3(-11.5, -1, -16.5), 1.15],
			],
			null,
			[
				[Vector3i(-12, -1, -19), Vector2i(1, 0)],
			],
		],
	],
}
