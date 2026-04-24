class_name TileType
extends RefCounted

enum Type {
	ROAD,
	BUSINESS,
	RESIDENTIAL,
	INDUSTRIAL,
	RURAL
}

enum BuildingLevel {
	EMPTY = 1,
	BASIC = 2,
	ADVANCED = 3,
	LANDMARK = 4
}

const TILE_NAMES = {
	Type.ROAD: "道路",
	Type.BUSINESS: "商业区",
	Type.RESIDENTIAL: "住宅区",
	Type.INDUSTRIAL: "工业区",
	Type.RURAL: "乡村"
}

const TILE_COLORS = {
	Type.ROAD: Color("#808080"),
	Type.BUSINESS: Color("#4169E1"),
	Type.RESIDENTIAL: Color("#228B22"),
	Type.INDUSTRIAL: Color("#FF8C00"),
	Type.RURAL: Color("#DAA520")
}

const BASE_PRICES = {
	Type.ROAD: 0,
	Type.BUSINESS: 2000,
	Type.RESIDENTIAL: 1500,
	Type.INDUSTRIAL: 1800,
	Type.RURAL: 500
}

const ACTION_COSTS = {
	Type.ROAD: 0.5,
	Type.BUSINESS: 1.0,
	Type.RESIDENTIAL: 1.0,
	Type.INDUSTRIAL: 1.0,
	Type.RURAL: 1.0
}

const LEVEL_REQUIREMENTS = {
	BuildingLevel.EMPTY: 0.0,
	BuildingLevel.BASIC: 0.2,
	BuildingLevel.ADVANCED: 0.5,
	BuildingLevel.LANDMARK: 0.8
}

const LEVEL_UPGRADE_COSTS = {
	BuildingLevel.BASIC: 0.5,
	BuildingLevel.ADVANCED: 1.5,
	BuildingLevel.LANDMARK: 4.0
}

const LEVEL_TOLL_RATES = {
	BuildingLevel.EMPTY: 0.05,
	BuildingLevel.BASIC: 0.15,
	BuildingLevel.ADVANCED: 0.35,
	BuildingLevel.LANDMARK: 0.60
}
