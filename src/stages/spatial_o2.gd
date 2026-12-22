extends RefCounted

## Authored expansion sectors; coordinates use the native 1 m stage grid.
const SECTIONS := {
	"o2_1":
	[
		[
			[
				[Vector3i(-6, -1, 11), Vector3i(-5, -1, 11), "rock"],
				[Vector3i(-3, -2, 11), Vector3i(-1, -1, 13), "rock"],
				[Vector3i(-6, -2, 12), Vector3i(-4, -1, 13), "rock"],
				[Vector3i(0, -2, 12), Vector3i(2, -1, 13), "rock"],
				[Vector3i(-6, -3, 14), Vector3i(-3, -2, 17), "rock"],
				[Vector3i(-2, -1, 14), Vector3i(2, 0, 14), "sand"],
				[Vector3i(-2, -1, 15), Vector3i(2, 1, 16), "sand"],
				[Vector3i(-2, -1, 17), Vector3i(1, 1, 18), "sand"],
				[Vector3i(-5, -1, 15), Vector3i(-4, -1, 15), "sand"],
			],
			[
				["decor_cloud_tuft", Vector3(-0.5, 2, 17.5), 0.70],
				["decor_crescent_lamp", Vector3(-4.5, -1, 17.5), 0.60],
			],
			Vector3(-1.5, 0, 13.5),
			[
				[Vector3i(-6, -1, 15), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(-2, -1, -57), Vector3i(1, 4, -56), "sand"],
				[Vector3i(-3, -1, -56), Vector3i(-3, 4, -56), "sand"],
				[Vector3i(2, -1, -56), Vector3i(5, 0, -54), "rock"],
				[Vector3i(-3, -1, -55), Vector3i(1, 3, -55), "sand"],
				[Vector3i(-3, -1, -54), Vector3i(1, 2, -54), "sand"],
				[Vector3i(-3, -1, -53), Vector3i(5, 1, -52), "rock"],
				[Vector3i(0, -1, -51), Vector3i(2, 1, -51), "rock"],
				[Vector3i(4, -1, -51), Vector3i(5, 1, -51), "rock"],
				[Vector3i(3, 1, -55), Vector3i(4, 1, -55), "sand"],
			],
			[
				["decor_cloud_tuft", Vector3(0.5, 5, -55.5), 0.70],
				["decor_crescent_lamp", Vector3(4.5, 1, -55.5), 0.60],
			],
			null,
			[
				[Vector3i(2, 1, -55), Vector2i(0, 1)],
			],
		],
	],
	"o2_2":
	[
		[
			[
				[Vector3i(-6, -1, 11), Vector3i(-5, -1, 11), "rock"],
				[Vector3i(-3, -2, 11), Vector3i(-1, -1, 13), "rock"],
				[Vector3i(-7, -2, 12), Vector3i(-4, -1, 13), "rock"],
				[Vector3i(0, -2, 12), Vector3i(3, -1, 13), "rock"],
				[Vector3i(-7, -1, 14), Vector3i(-2, 0, 14), "sand"],
				[Vector3i(-1, -3, 14), Vector3i(3, -2, 18), "rock"],
				[Vector3i(-7, -1, 15), Vector3i(-2, 1, 15), "sand"],
				[Vector3i(-7, -1, 16), Vector3i(-2, 2, 16), "sand"],
				[Vector3i(-6, -1, 17), Vector3i(-2, 2, 19), "sand"],
				[Vector3i(0, -1, 15), Vector3i(2, -1, 15), "sand"],
			],
			[
				["decor_cloud_tuft", Vector3(-2.5, 3, 18.5), 0.70],
				["decor_crescent_lamp", Vector3(2.5, -1, 18.5), 0.60],
			],
			Vector3(-1.5, 0, 13.5),
			[
				[Vector3i(-1, -1, 15), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(0, -1, -88), Vector3i(3, 3, -85), "sand"],
				[Vector3i(-4, -1, -87), Vector3i(-1, 0, -84), "rock"],
				[Vector3i(4, -1, -86), Vector3i(4, 3, -85), "sand"],
				[Vector3i(0, -1, -84), Vector3i(4, 2, -84), "sand"],
				[Vector3i(-4, -1, -83), Vector3i(4, 1, -82), "rock"],
				[Vector3i(-1, -1, -81), Vector3i(1, 1, -81), "rock"],
				[Vector3i(3, -1, -81), Vector3i(4, 1, -81), "rock"],
				[Vector3i(-3, 1, -85), Vector3i(-2, 1, -85), "sand"],
			],
			[
				["decor_cloud_tuft", Vector3(1.5, 4, -86.5), 0.70],
				["decor_crescent_lamp", Vector3(-2.5, 1, -86.5), 0.60],
			],
			null,
			[
				[Vector3i(-4, 1, -85), Vector2i(0, 1)],
			],
		],
	],
	"o2_3":
	[
		[
			[
				[Vector3i(-3, -1, 7), Vector3i(-1, 7, 9), "rock"],
				[Vector3i(1, -1, 7), Vector3i(2, 7, 9), "rock"],
				[Vector3i(-6, -1, 8), Vector3i(-4, 7, 9), "rock"],
				[Vector3i(0, -1, 8), Vector3i(0, 7, 9), "rock"],
				[Vector3i(-6, -1, 10), Vector3i(-3, 6, 13), "rock"],
				[Vector3i(-2, -1, 10), Vector3i(2, 8, 10), "sand"],
				[Vector3i(-2, -1, 11), Vector3i(2, 9, 11), "sand"],
				[Vector3i(-2, -1, 12), Vector3i(2, 10, 12), "sand"],
				[Vector3i(-2, -1, 13), Vector3i(1, 10, 14), "sand"],
				[Vector3i(-5, 7, 11), Vector3i(-4, 7, 11), "sand"],
			],
			[
				["decor_cloud_tuft", Vector3(-0.5, 11, 13.5), 0.70],
				["decor_crescent_lamp", Vector3(-4.5, 7, 13.5), 0.60],
			],
			Vector3(-1.5, 8, 9.5),
			[
				[Vector3i(-6, 7, 11), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(-3, -1, -15), Vector3i(-1, 0, -13), "rock"],
				[Vector3i(0, -1, -15), Vector3i(2, 1, -11), "rock"],
				[Vector3i(-4, -1, -12), Vector3i(-2, 3, -10), "sand"],
				[Vector3i(-1, -1, -12), Vector3i(-1, 2, -9), "sand"],
				[Vector3i(0, -1, -10), Vector3i(1, 1, -9), "rock"],
				[Vector3i(-3, -1, -9), Vector3i(-2, 3, -9), "sand"],
				[Vector3i(-2, 1, -14), Vector3i(-2, 1, -14), "sand"],
			],
			[
				["decor_cloud_tuft", Vector3(-2.5, 4, -10.5), 0.70],
				["decor_crescent_lamp", Vector3(-2.5, 1, -13.5), 0.60],
			],
			null,
			[
				[Vector3i(-2, 1, -15), Vector2i(1, 0)],
			],
		],
	],
	"o2_4":
	[
		[
			[
				[Vector3i(-3, -1, 7), Vector3i(-1, 8, 9), "rock"],
				[Vector3i(1, -1, 7), Vector3i(2, 8, 9), "rock"],
				[Vector3i(-7, -1, 8), Vector3i(-4, 8, 9), "rock"],
				[Vector3i(0, -1, 8), Vector3i(0, 8, 9), "rock"],
				[Vector3i(3, -1, 8), Vector3i(3, 8, 9), "rock"],
				[Vector3i(-7, -1, 10), Vector3i(-2, 9, 10), "sand"],
				[Vector3i(-1, -1, 10), Vector3i(3, 7, 13), "rock"],
				[Vector3i(-7, -1, 11), Vector3i(-2, 10, 12), "sand"],
				[Vector3i(-6, -1, 13), Vector3i(-2, 10, 14), "sand"],
				[Vector3i(0, 8, 11), Vector3i(2, 8, 11), "sand"],
			],
			[
				["decor_cloud_tuft", Vector3(-2.5, 11, 13.5), 0.70],
				["decor_crescent_lamp", Vector3(2.5, 8, 13.5), 0.60],
			],
			Vector3(-1.5, 9, 9.5),
			[
				[Vector3i(-1, 8, 11), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(-2, -1, -52), Vector3i(1, 4, -50), "sand"],
				[Vector3i(-6, -1, -51), Vector3i(-3, 0, -48), "rock"],
				[Vector3i(2, -1, -50), Vector3i(2, 4, -50), "sand"],
				[Vector3i(-2, -1, -49), Vector3i(2, 3, -49), "sand"],
				[Vector3i(-2, -1, -48), Vector3i(2, 2, -48), "sand"],
				[Vector3i(-6, -1, -47), Vector3i(2, 1, -46), "rock"],
				[Vector3i(-3, -1, -45), Vector3i(-1, 1, -45), "rock"],
				[Vector3i(1, -1, -45), Vector3i(2, 1, -45), "rock"],
				[Vector3i(-5, 1, -49), Vector3i(-4, 1, -49), "sand"],
			],
			[
				["decor_cloud_tuft", Vector3(-0.5, 5, -50.5), 0.70],
				["decor_crescent_lamp", Vector3(-4.5, 1, -50.5), 0.60],
			],
			null,
			[
				[Vector3i(-6, 1, -49), Vector2i(0, 1)],
			],
		],
	],
	"o2_5":
	[
		[
			[
				[Vector3i(-6, -1, 11), Vector3i(-5, -1, 11), "rock"],
				[Vector3i(-3, -2, 11), Vector3i(-1, -1, 13), "rock"],
				[Vector3i(-8, -2, 12), Vector3i(-4, -1, 13), "rock"],
				[Vector3i(0, -2, 12), Vector3i(4, -1, 13), "rock"],
				[Vector3i(-8, -3, 14), Vector3i(-3, -2, 18), "rock"],
				[Vector3i(-2, -1, 14), Vector3i(4, 0, 14), "sand"],
				[Vector3i(-2, -1, 15), Vector3i(4, 1, 15), "sand"],
				[Vector3i(-2, -1, 16), Vector3i(4, 2, 16), "sand"],
				[Vector3i(-2, -1, 17), Vector3i(3, 2, 19), "sand"],
				[Vector3i(-7, -1, 15), Vector3i(-4, -1, 15), "sand"],
			],
			[
				["decor_cloud_tuft", Vector3(-0.5, 3, 18.5), 0.70],
				["decor_crescent_lamp", Vector3(-6.5, -1, 18.5), 0.60],
			],
			Vector3(-1.5, 0, 13.5),
			[
				[Vector3i(-8, -1, 15), Vector2i(0, -1)],
			],
		],
		[
			[
				[Vector3i(-6, -1, -77), Vector3i(-2, 9, -73), "sand"],
				[Vector3i(-1, -1, -76), Vector3i(3, 6, -72), "rock"],
				[Vector3i(-7, -1, -74), Vector3i(-7, 9, -73), "sand"],
				[Vector3i(-7, -1, -72), Vector3i(-2, 8, -72), "sand"],
				[Vector3i(-7, -1, -71), Vector3i(3, 7, -70), "rock"],
				[Vector3i(-3, -1, -69), Vector3i(-1, 7, -69), "rock"],
				[Vector3i(1, -1, -69), Vector3i(2, 7, -69), "rock"],
				[Vector3i(0, 7, -73), Vector3i(2, 7, -73), "sand"],
			],
			[
				["decor_cloud_tuft", Vector3(-2.5, 10, -75.5), 0.70],
				["decor_crescent_lamp", Vector3(2.5, 7, -75.5), 0.60],
			],
			null,
			[
				[Vector3i(-1, 7, -73), Vector2i(0, 1)],
			],
		],
	],
}
