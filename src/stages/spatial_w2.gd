extends RefCounted

## Authored expansion sectors; coordinates use the native 1 m stage grid.
const SECTIONS := {
	"bell_valley":
	[
		[
			[
				[Vector3i(-5, -2, 6), Vector3i(-3, -1, 7), "sand"],
				[Vector3i(-2, -1, 6), Vector3i(-1, -1, 6), "sand"],
				[Vector3i(-7, -2, 7), Vector3i(-6, -1, 8), "sand"],
				[Vector3i(-2, -2, 7), Vector3i(-1, -1, 7), "sand"],
				[Vector3i(-5, -2, 8), Vector3i(-4, -1, 8), "sand"],
				[Vector3i(-3, -1, 8), Vector3i(-1, 0, 9), "rock"],
				[Vector3i(-8, -3, 9), Vector3i(-5, -2, 11), "sand"],
				[Vector3i(-4, -2, 9), Vector3i(-4, -1, 13), "sand"],
				[Vector3i(0, -1, 9), Vector3i(0, 0, 9), "rock"],
				[Vector3i(-3, -1, 10), Vector3i(0, 1, 11), "rock"],
				[Vector3i(-7, -3, 12), Vector3i(-5, -2, 13), "sand"],
				[Vector3i(-3, -1, 12), Vector3i(-1, 1, 12), "rock"],
				[Vector3i(-3, -2, 13), Vector3i(-1, -1, 13), "sand"],
			],
			[
				["decor_sand_pillar", Vector3(-5.5, -1, 12.5), 1.00],
				["decor_sand_pillar", Vector3(-1.5, 2, 12.5), 1.00],
			],
			Vector3(-3.5, 0, 12.5),
			[
				[Vector3i(-7, -1, 10), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(4, -2, -9), Vector3i(7, -1, -9), "sand"],
				[Vector3i(8, -3, -9), Vector3i(10, -2, -7), "sand"],
				[Vector3i(3, -1, -8), Vector3i(6, 1, -8), "rock"],
				[Vector3i(7, -2, -8), Vector3i(7, -1, -4), "sand"],
				[Vector3i(11, -3, -8), Vector3i(11, -2, -7), "sand"],
				[Vector3i(3, -1, -7), Vector3i(6, 0, -6), "rock"],
				[Vector3i(8, -2, -6), Vector3i(11, -1, -6), "sand"],
				[Vector3i(4, -2, -5), Vector3i(6, -1, -5), "sand"],
				[Vector3i(8, -2, -5), Vector3i(10, -1, -5), "sand"],
				[Vector3i(6, -2, -4), Vector3i(6, -1, -4), "sand"],
				[Vector3i(8, -2, -4), Vector3i(8, -1, -4), "sand"],
				[Vector3i(5, 2, -6), Vector3i(5, 3, -6), "rock"],
			],
			[
				["decor_sand_pillar", Vector3(9.5, -1, -7.5), 1.00],
				["decor_sand_pillar", Vector3(5.5, 2, -7.5), 1.00],
			],
			null,
			[
				[Vector3i(8, -1, -8), Vector2i(0, 1)],
			],
		],
	],
	"w2_echo_bells":
	[
		[
			[
				[Vector3i(-6, -1, 9), Vector3i(-5, -1, 9), "sand"],
				[Vector3i(-3, -2, 9), Vector3i(-1, -1, 10), "sand"],
				[Vector3i(-6, -2, 10), Vector3i(-4, -1, 10), "sand"],
				[Vector3i(0, -2, 10), Vector3i(2, -1, 11), "sand"],
				[Vector3i(-7, -1, 11), Vector3i(-3, 0, 12), "rock"],
				[Vector3i(-2, -2, 11), Vector3i(-1, -1, 11), "sand"],
				[Vector3i(3, -2, 11), Vector3i(3, -1, 11), "sand"],
				[Vector3i(-2, -2, 12), Vector3i(-2, -1, 15), "sand"],
				[Vector3i(-1, -3, 12), Vector3i(3, -2, 13), "sand"],
				[Vector3i(-7, -1, 13), Vector3i(-3, 1, 13), "rock"],
				[Vector3i(-6, -1, 14), Vector3i(-3, 1, 14), "rock"],
				[Vector3i(-1, -3, 14), Vector3i(2, -2, 15), "sand"],
				[Vector3i(-6, -2, 15), Vector3i(-3, -1, 15), "sand"],
				[Vector3i(-4, 2, 12), Vector3i(-4, 3, 12), "rock"],
			],
			[
				["decor_sand_pillar", Vector3(0.5, -1, 14.5), 1.00],
				["decor_sand_pillar", Vector3(-3.5, 2, 14.5), 1.00],
			],
			Vector3(-1.5, 0, 14.5),
			[
				[Vector3i(-1, -1, 13), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(11, -1, -9), Vector3i(11, 1, -5), "sand"],
				[Vector3i(12, -1, -9), Vector3i(13, 0, -6), "sand"],
				[Vector3i(10, -1, -8), Vector3i(10, 1, -2), "sand"],
				[Vector3i(14, -1, -8), Vector3i(15, 0, -6), "sand"],
				[Vector3i(9, -1, -6), Vector3i(9, 1, -2), "sand"],
				[Vector3i(12, -1, -5), Vector3i(15, 1, -5), "sand"],
				[Vector3i(11, -1, -4), Vector3i(12, 2, -1), "rock"],
				[Vector3i(13, -1, -4), Vector3i(14, 3, -2), "rock"],
				[Vector3i(15, -1, -4), Vector3i(15, 1, -2), "sand"],
				[Vector3i(13, -1, -1), Vector3i(13, 3, -1), "rock"],
			],
			[
				["decor_sand_pillar", Vector3(14.5, 1, -6.5), 1.00],
				["decor_sand_pillar", Vector3(14.5, 4, -2.5), 1.00],
			],
			null,
			[
				[Vector3i(12, 1, -7), Vector2i(0, 1)],
			],
		],
	],
	"three_bells":
	[
		[
			[
				[Vector3i(3, -2, 10), Vector3i(5, -1, 11), "sand"],
				[Vector3i(7, -1, 10), Vector3i(8, -1, 10), "sand"],
				[Vector3i(-1, -2, 11), Vector3i(2, -1, 12), "sand"],
				[Vector3i(6, -2, 11), Vector3i(9, -1, 11), "sand"],
				[Vector3i(3, -2, 12), Vector3i(4, -1, 12), "sand"],
				[Vector3i(5, -1, 12), Vector3i(9, 0, 13), "rock"],
				[Vector3i(-2, -3, 13), Vector3i(3, -2, 15), "sand"],
				[Vector3i(4, -2, 13), Vector3i(4, -1, 17), "sand"],
				[Vector3i(10, -1, 13), Vector3i(10, 0, 13), "rock"],
				[Vector3i(5, -1, 14), Vector3i(10, 1, 15), "rock"],
				[Vector3i(-1, -3, 16), Vector3i(3, -2, 17), "sand"],
				[Vector3i(5, -1, 16), Vector3i(9, 1, 16), "rock"],
				[Vector3i(5, -2, 17), Vector3i(9, -1, 17), "sand"],
				[Vector3i(6, 2, 14), Vector3i(6, 3, 14), "rock"],
			],
			[
				["decor_sand_pillar", Vector3(2.5, -1, 16.5), 1.00],
				["decor_sand_pillar", Vector3(6.5, 2, 16.5), 1.00],
			],
			Vector3(4.5, 0, 16.5),
			[
				[Vector3i(-1, -1, 14), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(-15, -3, -17), Vector3i(-13, -2, -14), "sand"],
				[Vector3i(-17, -3, -16), Vector3i(-16, -2, -14), "sand"],
				[Vector3i(-12, -2, -16), Vector3i(-11, -1, -13), "sand"],
				[Vector3i(-10, -1, -16), Vector3i(-10, -1, -15), "sand"],
				[Vector3i(-10, -2, -14), Vector3i(-10, -1, -12), "sand"],
				[Vector3i(-17, -2, -13), Vector3i(-13, -1, -13), "sand"],
				[Vector3i(-17, -2, -12), Vector3i(-17, -1, -10), "sand"],
				[Vector3i(-16, -1, -12), Vector3i(-14, 1, -10), "rock"],
				[Vector3i(-13, -1, -12), Vector3i(-12, 0, -10), "rock"],
				[Vector3i(-11, -2, -12), Vector3i(-11, -1, -10), "sand"],
				[Vector3i(-15, -1, -9), Vector3i(-14, 1, -9), "rock"],
				[Vector3i(-13, -1, -9), Vector3i(-13, 0, -9), "rock"],
			],
			[
				["decor_sand_pillar", Vector3(-15.5, -1, -14.5), 1.00],
				["decor_sand_pillar", Vector3(-15.5, 2, -10.5), 1.00],
			],
			null,
			[
				[Vector3i(-17, -1, -15), Vector2i(0, 1)],
			],
		],
	],
	"w2_rolling_shots":
	[
		[
			[
				[Vector3i(-7, -1, 9), Vector3i(-6, -1, 9), "sand"],
				[Vector3i(-5, -2, 9), Vector3i(-3, -1, 10), "sand"],
				[Vector3i(-7, -2, 10), Vector3i(-6, -1, 10), "sand"],
				[Vector3i(-2, -2, 10), Vector3i(-1, -1, 11), "sand"],
				[Vector3i(-7, -1, 11), Vector3i(-5, 0, 12), "rock"],
				[Vector3i(-4, -2, 11), Vector3i(-3, -1, 11), "sand"],
				[Vector3i(-8, -1, 12), Vector3i(-8, 0, 12), "rock"],
				[Vector3i(-4, -2, 12), Vector3i(-4, -1, 17), "sand"],
				[Vector3i(-3, -3, 12), Vector3i(0, -2, 14), "sand"],
				[Vector3i(-8, -1, 13), Vector3i(-5, 1, 14), "rock"],
				[Vector3i(-7, -1, 15), Vector3i(-5, 1, 16), "rock"],
				[Vector3i(-3, -3, 15), Vector3i(-1, -2, 16), "sand"],
				[Vector3i(-6, -2, 17), Vector3i(-5, -1, 17), "sand"],
				[Vector3i(-3, -3, 17), Vector3i(-2, -2, 17), "sand"],
			],
			[
				["decor_sand_pillar", Vector3(-1.5, -1, 16.5), 1.00],
				["decor_sand_pillar", Vector3(-5.5, 2, 16.5), 1.00],
			],
			Vector3(-3.5, 0, 16.5),
			[
				[Vector3i(-3, -1, 13), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(-15, -1, -11), Vector3i(-15, 3, -8), "rock"],
				[Vector3i(-14, -1, -11), Vector3i(-13, 2, -8), "rock"],
				[Vector3i(-16, -1, -10), Vector3i(-16, 1, -7), "sand"],
				[Vector3i(-12, -1, -10), Vector3i(-11, 1, -6), "sand"],
				[Vector3i(-15, -1, -7), Vector3i(-13, 1, -7), "sand"],
				[Vector3i(-16, -1, -6), Vector3i(-14, 0, -4), "sand"],
				[Vector3i(-13, -1, -6), Vector3i(-13, 1, -3), "sand"],
				[Vector3i(-12, -1, -5), Vector3i(-12, 1, -4), "sand"],
				[Vector3i(-15, -1, -3), Vector3i(-14, 0, -3), "sand"],
				[Vector3i(-13, 4, -9), Vector3i(-13, 5, -9), "rock"],
			],
			[
				["decor_sand_pillar", Vector3(-14.5, 1, -4.5), 1.00],
				["decor_sand_pillar", Vector3(-14.5, 4, -8.5), 1.00],
			],
			null,
			[
				[Vector3i(-16, 1, -5), Vector2i(0, -1)],
			],
		],
	],
	"w2_timed_bells":
	[
		[
			[
				[Vector3i(-8, -1, 9), Vector3i(-7, -1, 9), "sand"],
				[Vector3i(-5, -2, 9), Vector3i(-3, -1, 10), "sand"],
				[Vector3i(-9, -2, 10), Vector3i(-6, -1, 11), "sand"],
				[Vector3i(-2, -2, 10), Vector3i(1, -1, 10), "sand"],
				[Vector3i(-10, -2, 11), Vector3i(-10, -1, 11), "sand"],
				[Vector3i(-5, -2, 11), Vector3i(-4, -1, 11), "sand"],
				[Vector3i(-3, -1, 11), Vector3i(2, 0, 12), "rock"],
				[Vector3i(-10, -3, 12), Vector3i(-5, -2, 13), "sand"],
				[Vector3i(-4, -2, 12), Vector3i(-4, -1, 15), "sand"],
				[Vector3i(-3, -1, 13), Vector3i(2, 1, 13), "rock"],
				[Vector3i(-9, -3, 14), Vector3i(-5, -2, 15), "sand"],
				[Vector3i(-3, -1, 14), Vector3i(1, 1, 14), "rock"],
				[Vector3i(-3, -2, 15), Vector3i(1, -1, 15), "sand"],
			],
			[
				["decor_sand_pillar", Vector3(-5.5, -1, 14.5), 1.00],
				["decor_sand_pillar", Vector3(-1.5, 2, 14.5), 1.00],
			],
			Vector3(-3.5, 0, 14.5),
			[
				[Vector3i(-10, -1, 13), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(-9, -1, -11), Vector3i(-7, 1, -10), "sand"],
				[Vector3i(-6, -1, -11), Vector3i(-5, 2, -9), "sand"],
				[Vector3i(-4, -1, -10), Vector3i(-4, 2, -8), "sand"],
				[Vector3i(-9, -1, -9), Vector3i(-7, 2, -9), "sand"],
				[Vector3i(-9, -1, -8), Vector3i(-9, 2, -7), "sand"],
				[Vector3i(-8, -1, -8), Vector3i(-8, 4, -7), "rock"],
				[Vector3i(-7, -1, -8), Vector3i(-6, 3, -7), "rock"],
				[Vector3i(-5, -1, -8), Vector3i(-5, 2, -7), "sand"],
				[Vector3i(-6, 5, -7), Vector3i(-6, 6, -7), "rock"],
			],
			[
				["decor_sand_pillar", Vector3(-7.5, 2, -10.5), 1.00],
				["decor_sand_pillar", Vector3(-7.5, 5, -6.5), 1.00],
			],
			null,
			[
				[Vector3i(-9, 2, -11), Vector2i(0, 1)],
			],
		],
	],
	"windy_ridge":
	[
		[
			[
				[Vector3i(-6, -1, 9), Vector3i(-5, -1, 9), "sand"],
				[Vector3i(-3, -2, 9), Vector3i(-1, -1, 10), "sand"],
				[Vector3i(-7, -2, 10), Vector3i(-4, -1, 10), "sand"],
				[Vector3i(0, -2, 10), Vector3i(3, -1, 11), "sand"],
				[Vector3i(-7, -1, 11), Vector3i(-3, 0, 12), "rock"],
				[Vector3i(-2, -2, 11), Vector3i(-1, -1, 11), "sand"],
				[Vector3i(-8, -1, 12), Vector3i(-8, 0, 12), "rock"],
				[Vector3i(-2, -2, 12), Vector3i(-2, -1, 16), "sand"],
				[Vector3i(-1, -3, 12), Vector3i(4, -2, 14), "sand"],
				[Vector3i(-8, -1, 13), Vector3i(-3, 1, 14), "rock"],
				[Vector3i(-7, -1, 15), Vector3i(-3, 1, 15), "rock"],
				[Vector3i(-1, -3, 15), Vector3i(3, -2, 16), "sand"],
				[Vector3i(-7, -2, 16), Vector3i(-3, -1, 16), "sand"],
				[Vector3i(-4, 2, 13), Vector3i(-4, 3, 13), "rock"],
			],
			[
				["decor_sand_pillar", Vector3(0.5, -1, 15.5), 1.00],
				["decor_sand_pillar", Vector3(-3.5, 2, 15.5), 1.00],
			],
			Vector3(-1.5, 0, 15.5),
			[
				[Vector3i(-1, -1, 13), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(-16, -1, -21), Vector3i(-15, 5, -18), "rock"],
				[Vector3i(-14, -1, -21), Vector3i(-14, 4, -18), "rock"],
				[Vector3i(-18, -1, -20), Vector3i(-18, 3, -17), "sand"],
				[Vector3i(-17, -1, -20), Vector3i(-17, 5, -18), "rock"],
				[Vector3i(-13, -1, -20), Vector3i(-13, 4, -18), "rock"],
				[Vector3i(-12, -1, -20), Vector3i(-11, 3, -16), "sand"],
				[Vector3i(-17, -1, -17), Vector3i(-13, 3, -17), "sand"],
				[Vector3i(-18, -1, -16), Vector3i(-14, 2, -14), "sand"],
				[Vector3i(-13, -1, -16), Vector3i(-13, 3, -14), "sand"],
				[Vector3i(-12, -1, -15), Vector3i(-12, 3, -14), "sand"],
				[Vector3i(-16, -1, -13), Vector3i(-14, 2, -13), "sand"],
			],
			[
				["decor_sand_pillar", Vector3(-16.5, 3, -14.5), 1.00],
				["decor_sand_pillar", Vector3(-16.5, 6, -18.5), 1.00],
			],
			null,
			[
				[Vector3i(-18, 3, -15), Vector2i(0, -1)],
			],
		],
	],
}
