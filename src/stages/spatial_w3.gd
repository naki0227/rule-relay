extends RefCounted

## Authored expansion sectors; coordinates use the native 1 m stage grid.
const SECTIONS := {
	"w4_nut_toss":
	[
		[
			[
				[Vector3i(-5, -1, 9), Vector3i(-4, -1, 9), "grass"],
				[Vector3i(-2, -2, 9), Vector3i(0, -1, 16), "grass"],
				[Vector3i(-6, -2, 10), Vector3i(-3, -1, 11), "grass"],
				[Vector3i(1, -2, 10), Vector3i(4, -1, 11), "grass"],
				[Vector3i(-6, -3, 12), Vector3i(-4, -2, 16), "sand"],
				[Vector3i(-3, -2, 12), Vector3i(-3, -1, 16), "grass"],
				[Vector3i(1, -1, 12), Vector3i(3, 0, 12), "grass"],
				[Vector3i(1, -1, 13), Vector3i(3, 0, 15), "sand"],
				[Vector3i(-5, -3, 17), Vector3i(1, -2, 17), "grass"],
			],
			[
				["decor_boat", Vector3(-3.5, -1, 16.5), 1.00],
				["wind_fan", Vector3(0.5, 0, 11.5), 0.64],
			],
			Vector3(-0.5, 0, 16.5),
			[
				[Vector3i(-6, -1, 13), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(-12, -1, 0), Vector3i(-11, 0, 1), "sand"],
				[Vector3i(-10, -1, 0), Vector3i(-9, 1, 8), "grass"],
				[Vector3i(-13, -1, 1), Vector3i(-13, 0, 6), "grass"],
				[Vector3i(-12, -1, 2), Vector3i(-11, 1, 5), "grass"],
				[Vector3i(-8, -1, 3), Vector3i(-8, 1, 7), "grass"],
				[Vector3i(-11, -1, 6), Vector3i(-11, 2, 7), "grass"],
			],
			[
				["decor_boat", Vector3(-11.5, 1, 1.5), 1.00],
				["wind_fan", Vector3(-9.5, 2, 5.5), 0.64],
			],
			null,
			[
				[Vector3i(-12, 1, 0), Vector2i(1, 0)],
			],
		],
	],
	"w3_shuttle_cove":
	[
		[
			[
				[Vector3i(-9, -1, 1), Vector3i(-8, 0, 11), "grass"],
				[Vector3i(-12, -1, 2), Vector3i(-11, 1, 4), "sand"],
				[Vector3i(-10, -1, 2), Vector3i(-10, 1, 4), "grass"],
				[Vector3i(-7, -1, 2), Vector3i(-7, 0, 3), "grass"],
				[Vector3i(-14, -2, 4), Vector3i(-14, -1, 10), "grass"],
				[Vector3i(-13, -1, 5), Vector3i(-10, 0, 8), "grass"],
				[Vector3i(-7, -1, 5), Vector3i(-7, 0, 7), "grass"],
				[Vector3i(-13, -2, 9), Vector3i(-10, -1, 11), "sand"],
			],
			[
				["wind_fan", Vector3(-8.5, 1, 5.5), 0.64],
			],
			Vector3(-12.5, 1, 6.5),
			[
				[Vector3i(-13, 0, 10), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(15, -1, -9), Vector3i(16, 0, 3), "grass"],
				[Vector3i(17, -2, -9), Vector3i(19, -1, -6), "sand"],
				[Vector3i(20, -2, -8), Vector3i(20, -1, -1), "grass"],
				[Vector3i(17, -1, -5), Vector3i(19, 0, -2), "grass"],
				[Vector3i(14, -1, -4), Vector3i(14, 0, -2), "grass"],
				[Vector3i(17, -1, -1), Vector3i(17, 1, 2), "grass"],
				[Vector3i(18, -1, -1), Vector3i(18, 2, 2), "sand"],
				[Vector3i(14, -1, 0), Vector3i(14, 0, 1), "grass"],
			],
			[
				["decor_boat", Vector3(19.5, 0, -5.5), 1.00],
				["wind_fan", Vector3(16.5, 1, -1.5), 0.64],
			],
			null,
			[
				[Vector3i(17, 0, -7), Vector2i(0, 1)],
			],
		],
	],
	"floating_isles":
	[
		[
			[
				[Vector3i(-11, -2, -7), Vector3i(-8, -1, -4), "grass"],
				[Vector3i(-12, -3, -6), Vector3i(-12, -1, -3), "grass"],
				[Vector3i(-7, -2, -6), Vector3i(-7, -1, -4), "grass"],
				[Vector3i(-9, -2, -3), Vector3i(-8, -1, -3), "grass"],
			],
			[
				["wind_fan", Vector3(-8.5, 0, -3.5), 0.64],
			],
			null,
			[],
		],
		[
			[
				[Vector3i(-4, -1, -26), Vector3i(2, 0, -26), "grass"],
				[Vector3i(-3, -1, -25), Vector3i(0, 1, -20), "grass"],
				[Vector3i(1, -1, -25), Vector3i(3, 0, -22), "sand"],
				[Vector3i(-6, -1, -24), Vector3i(-4, 2, -23), "sand"],
				[Vector3i(-6, -1, -22), Vector3i(-4, 2, -22), "grass"],
				[Vector3i(-7, -1, -21), Vector3i(-4, 1, -20), "grass"],
				[Vector3i(1, -1, -21), Vector3i(3, 1, -20), "grass"],
				[Vector3i(-3, -1, -19), Vector3i(-1, 1, -19), "grass"],
				[Vector3i(1, -1, -19), Vector3i(2, 1, -19), "grass"],
			],
			[
				["decor_boat", Vector3(1.5, 1, -24.5), 1.00],
				["wind_fan", Vector3(-2.5, 2, -20.5), 0.64],
			],
			null,
			[
				[Vector3i(1, 1, -23), Vector2i(0, 1)],
			],
		],
	],
	"w3_wind_path":
	[
		[
			[
				[Vector3i(-4, -1, 9), Vector3i(-3, -1, 9), "grass"],
				[Vector3i(-1, -2, 9), Vector3i(1, -1, 15), "grass"],
				[Vector3i(-5, -2, 10), Vector3i(-2, -1, 11), "grass"],
				[Vector3i(2, -2, 10), Vector3i(5, -1, 11), "grass"],
				[Vector3i(-4, -1, 12), Vector3i(-2, 0, 12), "grass"],
				[Vector3i(2, -2, 12), Vector3i(2, -1, 15), "grass"],
				[Vector3i(3, -3, 12), Vector3i(5, -2, 15), "sand"],
				[Vector3i(-4, -1, 13), Vector3i(-2, 0, 14), "sand"],
				[Vector3i(-2, -3, 16), Vector3i(4, -2, 16), "grass"],
			],
			[
				["decor_boat", Vector3(3.5, -1, 15.5), 1.00],
				["wind_fan", Vector3(-0.5, 0, 11.5), 0.64],
			],
			Vector3(0.5, 0, 15.5),
			[
				[Vector3i(3, -1, 13), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(8, -1, -13), Vector3i(8, -1, -12), "grass"],
				[Vector3i(9, -2, -13), Vector3i(10, -1, -5), "grass"],
				[Vector3i(11, -3, -13), Vector3i(14, -2, -12), "sand"],
				[Vector3i(15, -3, -12), Vector3i(15, -2, -7), "grass"],
				[Vector3i(11, -2, -11), Vector3i(14, -1, -8), "grass"],
				[Vector3i(8, -2, -10), Vector3i(8, -1, -8), "grass"],
				[Vector3i(11, -1, -7), Vector3i(11, 0, -6), "grass"],
				[Vector3i(12, -1, -7), Vector3i(13, 1, -6), "sand"],
			],
			[
				["decor_boat", Vector3(14.5, -1, -11.5), 1.00],
				["wind_fan", Vector3(10.5, 0, -7.5), 0.64],
			],
			null,
			[
				[Vector3i(11, -1, -13), Vector2i(0, 1)],
			],
		],
	],
	"w3_gap_relay":
	[
		[
			[
				[Vector3i(-13, -3, 0), Vector3i(-10, -2, 3), "sand"],
				[Vector3i(-9, -2, 0), Vector3i(-8, -1, 12), "grass"],
				[Vector3i(-14, -3, 1), Vector3i(-14, -2, 8), "grass"],
				[Vector3i(-7, -1, 2), Vector3i(-7, -1, 3), "grass"],
				[Vector3i(-13, -2, 4), Vector3i(-10, -1, 7), "grass"],
				[Vector3i(-7, -2, 5), Vector3i(-7, -1, 7), "grass"],
				[Vector3i(-12, -1, 8), Vector3i(-11, 1, 11), "sand"],
				[Vector3i(-10, -1, 8), Vector3i(-10, 0, 11), "grass"],
			],
			[
				["wind_fan", Vector3(-8.5, 0, 7.5), 0.64],
			],
			Vector3(-12.5, 0, 6.5),
			[
				[Vector3i(-13, -1, 2), Vector2i(0, 1)],
			],
		],
		[
			[
				[Vector3i(-2, -3, -27), Vector3i(4, -2, -27), "grass"],
				[Vector3i(-1, -2, -26), Vector3i(2, -1, -22), "grass"],
				[Vector3i(3, -3, -26), Vector3i(5, -2, -24), "sand"],
				[Vector3i(-4, -1, -25), Vector3i(-2, 0, -25), "sand"],
				[Vector3i(-4, -1, -24), Vector3i(-2, 0, -24), "grass"],
				[Vector3i(-5, -2, -23), Vector3i(-2, -1, -22), "grass"],
				[Vector3i(3, -2, -23), Vector3i(5, -1, -22), "grass"],
				[Vector3i(-1, -2, -21), Vector3i(1, -1, -21), "grass"],
				[Vector3i(3, -1, -21), Vector3i(4, -1, -21), "grass"],
			],
			[
				["decor_boat", Vector3(3.5, -1, -25.5), 1.00],
				["wind_fan", Vector3(-0.5, 0, -22.5), 0.64],
			],
			null,
			[
				[Vector3i(3, -1, -25), Vector2i(0, 1)],
			],
		],
	],
	"w3_cloud_corridor":
	[
		[
			[
				[Vector3i(-6, -1, 11), Vector3i(-5, 0, 13), "grass"],
				[Vector3i(-3, -1, 11), Vector3i(-1, 0, 17), "grass"],
				[Vector3i(-8, -1, 12), Vector3i(-7, 0, 13), "grass"],
				[Vector3i(-4, -1, 12), Vector3i(-4, 0, 13), "grass"],
				[Vector3i(0, -1, 12), Vector3i(4, 0, 13), "grass"],
				[Vector3i(-7, -1, 14), Vector3i(-4, 1, 14), "grass"],
				[Vector3i(0, -1, 14), Vector3i(0, 0, 17), "grass"],
				[Vector3i(1, -2, 14), Vector3i(4, -1, 17), "sand"],
				[Vector3i(-7, -1, 15), Vector3i(-4, 1, 16), "sand"],
				[Vector3i(-4, -2, 18), Vector3i(3, -1, 18), "grass"],
			],
			[
				["decor_boat", Vector3(1.5, 0, 17.5), 1.00],
				["wind_fan", Vector3(-2.5, 1, 13.5), 0.64],
			],
			Vector3(-1.5, 1, 17.5),
			[
				[Vector3i(1, 0, 15), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(-10, -2, -38), Vector3i(-3, -1, -38), "grass"],
				[Vector3i(-11, -2, -37), Vector3i(-8, -1, -34), "sand"],
				[Vector3i(-7, -1, -37), Vector3i(-4, 0, -32), "grass"],
				[Vector3i(-3, -1, -36), Vector3i(0, 2, -35), "sand"],
				[Vector3i(-3, -1, -34), Vector3i(0, 1, -34), "grass"],
				[Vector3i(-11, -1, -33), Vector3i(-8, 0, -32), "grass"],
				[Vector3i(-3, -1, -33), Vector3i(1, 0, -32), "grass"],
				[Vector3i(-6, -1, -31), Vector3i(-4, 0, -31), "grass"],
				[Vector3i(-2, -1, -31), Vector3i(-1, 0, -31), "grass"],
			],
			[
				["decor_boat", Vector3(-7.5, 0, -36.5), 1.00],
				["wind_fan", Vector3(-3.5, 1, -32.5), 0.64],
			],
			null,
			[
				[Vector3i(-11, 0, -35), Vector2i(0, 1)],
			],
		],
	],
}
