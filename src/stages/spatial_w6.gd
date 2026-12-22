extends RefCounted

## Authored expansion sectors; coordinates use the native 1 m stage grid.
const SECTIONS := {
	"w6_warp_stones":
	[
		[
			[
				[Vector3i(-17, -1, 1), Vector3i(-12, 0, 3), "rock"],
				[Vector3i(-11, -2, 1), Vector3i(-10, -1, 13), "sand"],
				[Vector3i(-18, -1, 3), Vector3i(-18, 1, 11), "rock"],
				[Vector3i(-9, -1, 3), Vector3i(-9, -1, 4), "sand"],
				[Vector3i(-17, -1, 4), Vector3i(-16, 1, 5), "rock"],
				[Vector3i(-17, -1, 6), Vector3i(-17, 1, 7), "rock"],
				[Vector3i(-16, -1, 6), Vector3i(-15, 2, 10), "rock"],
				[Vector3i(-9, -2, 6), Vector3i(-9, -1, 8), "sand"],
				[Vector3i(-12, -1, 8), Vector3i(-12, 0, 13), "sand"],
				[Vector3i(-16, -1, 11), Vector3i(-13, 1, 13), "sand"],
			],
			[
				["decor_snow_pine", Vector3(-10.5, 0, 2.5), 0.90],
				["decor_snow_pine", Vector3(-15.5, 2, 12.5), 0.80],
			],
			Vector3(-10.5, 0, 7.5),
			[],
		],
		[
			[
				[Vector3i(-4, -1, -24), Vector3i(2, 1, -24), "rock"],
				[Vector3i(-1, -1, -23), Vector3i(1, 1, -23), "rock"],
				[Vector3i(2, -1, -23), Vector3i(4, 0, -20), "rock"],
				[Vector3i(-6, -1, -22), Vector3i(-4, 0, -20), "sand"],
				[Vector3i(-3, -1, -22), Vector3i(0, 2, -21), "rock"],
				[Vector3i(1, -1, -22), Vector3i(1, 1, -22), "rock"],
				[Vector3i(-3, -1, -20), Vector3i(-2, 0, -20), "sand"],
				[Vector3i(-6, -2, -19), Vector3i(4, -1, -18), "sand"],
				[Vector3i(-2, -2, -17), Vector3i(0, -1, -17), "sand"],
				[Vector3i(2, -1, -17), Vector3i(3, -1, -17), "sand"],
			],
			[
				["decor_snow_pine", Vector3(3.5, 0, -18.5), 0.90],
				["decor_snow_pine", Vector3(-4.5, 1, -21.5), 0.80],
			],
			null,
			[],
		],
	],
	"w6_misty_terraces":
	[
		[
			[
				[Vector3i(-12, -1, 13), Vector3i(-11, -1, 13), "sand"],
				[Vector3i(-9, -2, 13), Vector3i(-7, -1, 15), "sand"],
				[Vector3i(-15, -2, 14), Vector3i(-10, -1, 15), "sand"],
				[Vector3i(-6, -2, 14), Vector3i(-1, -1, 15), "sand"],
				[Vector3i(-15, -1, 16), Vector3i(-9, 0, 16), "sand"],
				[Vector3i(-3, -1, 16), Vector3i(-1, 0, 20), "rock"],
				[Vector3i(-15, -1, 17), Vector3i(-13, 0, 19), "sand"],
				[Vector3i(-12, -1, 18), Vector3i(-7, 2, 19), "rock"],
				[Vector3i(-6, -1, 19), Vector3i(-4, 1, 21), "rock"],
				[Vector3i(-8, -1, 20), Vector3i(-7, 1, 21), "rock"],
				[Vector3i(-13, -1, 21), Vector3i(-9, 1, 21), "rock"],
				[Vector3i(-3, -1, 21), Vector3i(-3, 1, 21), "rock"],
			],
			[
				["decor_snow_pine", Vector3(-1.5, 0, 15.5), 0.90],
				["decor_snow_pine", Vector3(-13.5, 1, 19.5), 0.80],
			],
			Vector3(-7.5, 0, 15.5),
			[],
		],
		[
			[
				[Vector3i(16, -1, -21), Vector3i(17, 1, -9), "sand"],
				[Vector3i(18, -1, -21), Vector3i(22, 2, -19), "rock"],
				[Vector3i(23, -1, -19), Vector3i(23, 3, -11), "rock"],
				[Vector3i(21, -1, -18), Vector3i(22, 3, -17), "rock"],
				[Vector3i(15, -1, -16), Vector3i(15, 1, -14), "sand"],
				[Vector3i(20, -1, -16), Vector3i(21, 4, -12), "rock"],
				[Vector3i(22, -1, -16), Vector3i(22, 3, -15), "rock"],
				[Vector3i(18, -1, -14), Vector3i(18, 2, -9), "sand"],
				[Vector3i(15, -1, -12), Vector3i(15, 1, -11), "sand"],
				[Vector3i(19, -1, -11), Vector3i(21, 3, -9), "sand"],
			],
			[
				["decor_snow_pine", Vector3(17.5, 2, -19.5), 0.90],
				["decor_snow_pine", Vector3(21.5, 4, -9.5), 0.80],
			],
			null,
			[],
		],
	],
	"w6_peak_bells":
	[
		[
			[
				[Vector3i(-6, -1, 15), Vector3i(-5, -1, 15), "sand"],
				[Vector3i(-3, -2, 15), Vector3i(-1, -1, 17), "sand"],
				[Vector3i(-9, -2, 16), Vector3i(-4, -1, 17), "sand"],
				[Vector3i(0, -2, 16), Vector3i(5, -1, 17), "sand"],
				[Vector3i(-9, -1, 18), Vector3i(-7, 0, 23), "rock"],
				[Vector3i(-1, -1, 18), Vector3i(5, 0, 18), "sand"],
				[Vector3i(3, -1, 19), Vector3i(5, 1, 22), "sand"],
				[Vector3i(-3, -1, 21), Vector3i(2, 2, 22), "rock"],
				[Vector3i(-6, -1, 22), Vector3i(-4, 1, 24), "rock"],
				[Vector3i(-3, -1, 23), Vector3i(-2, 1, 24), "rock"],
				[Vector3i(-7, -1, 24), Vector3i(-7, 1, 24), "rock"],
				[Vector3i(-1, -1, 24), Vector3i(3, 1, 24), "rock"],
			],
			[
				["decor_snow_pine", Vector3(-7.5, 0, 17.5), 0.90],
				["decor_snow_pine", Vector3(4.5, 2, 22.5), 0.80],
			],
			Vector3(-1.5, 0, 17.5),
			[],
		],
		[
			[
				[Vector3i(1, -1, -33), Vector3i(7, 5, -33), "rock"],
				[Vector3i(4, -1, -32), Vector3i(6, 5, -32), "rock"],
				[Vector3i(7, -1, -32), Vector3i(9, 4, -28), "rock"],
				[Vector3i(-1, -1, -31), Vector3i(1, 4, -28), "sand"],
				[Vector3i(2, -1, -31), Vector3i(5, 6, -30), "rock"],
				[Vector3i(6, -1, -31), Vector3i(6, 5, -31), "rock"],
				[Vector3i(2, -1, -28), Vector3i(3, 4, -28), "sand"],
				[Vector3i(-1, -1, -27), Vector3i(9, 3, -26), "sand"],
				[Vector3i(3, -1, -25), Vector3i(5, 3, -25), "sand"],
				[Vector3i(7, -1, -25), Vector3i(8, 3, -25), "sand"],
			],
			[
				["decor_snow_pine", Vector3(8.5, 4, -26.5), 0.90],
				["decor_snow_pine", Vector3(0.5, 5, -30.5), 0.80],
			],
			null,
			[],
		],
	],
	"long_expedition":
	[
		[
			[
				[Vector3i(-6, -1, 13), Vector3i(-5, -1, 13), "sand"],
				[Vector3i(-3, -2, 13), Vector3i(-1, -1, 15), "sand"],
				[Vector3i(-10, -2, 14), Vector3i(-4, -1, 15), "sand"],
				[Vector3i(0, -2, 14), Vector3i(6, -1, 15), "sand"],
				[Vector3i(-10, -1, 16), Vector3i(-3, 0, 16), "sand"],
				[Vector3i(4, -1, 16), Vector3i(6, 0, 22), "rock"],
				[Vector3i(-10, -1, 17), Vector3i(-8, 0, 21), "sand"],
				[Vector3i(-7, -1, 20), Vector3i(-1, 2, 21), "rock"],
				[Vector3i(0, -1, 21), Vector3i(3, 1, 23), "rock"],
				[Vector3i(-2, -1, 22), Vector3i(-1, 1, 23), "rock"],
				[Vector3i(-8, -1, 23), Vector3i(-3, 1, 23), "rock"],
				[Vector3i(4, -1, 23), Vector3i(4, 1, 23), "rock"],
			],
			[
				["decor_snow_pine", Vector3(5.5, 0, 15.5), 0.90],
				["decor_snow_pine", Vector3(-8.5, 1, 21.5), 0.80],
			],
			Vector3(-1.5, 0, 15.5),
			[],
		],
		[
			[
				[Vector3i(14, -1, -30), Vector3i(15, 2, -18), "sand"],
				[Vector3i(16, -1, -30), Vector3i(20, 3, -28), "rock"],
				[Vector3i(13, -1, -28), Vector3i(13, 2, -27), "sand"],
				[Vector3i(21, -1, -28), Vector3i(21, 4, -20), "rock"],
				[Vector3i(19, -1, -27), Vector3i(20, 4, -26), "rock"],
				[Vector3i(13, -1, -25), Vector3i(13, 2, -23), "sand"],
				[Vector3i(18, -1, -25), Vector3i(19, 5, -21), "rock"],
				[Vector3i(20, -1, -25), Vector3i(20, 4, -24), "rock"],
				[Vector3i(16, -1, -23), Vector3i(16, 3, -18), "sand"],
				[Vector3i(17, -1, -20), Vector3i(19, 4, -18), "sand"],
			],
			[
				["decor_snow_pine", Vector3(15.5, 3, -28.5), 0.90],
				["decor_snow_pine", Vector3(19.5, 5, -18.5), 0.80],
			],
			null,
			[],
		],
	],
}
