class_name PlayerData
extends RefCounted

var player_id: int
var player_name: String
var cash: int
var deposit: int = 0
var loan: int = 0
var position: Vector2i = Vector2i.ZERO
var action_points: float = 10.0
var properties: Array = []
var stocks: Dictionary = {}
var is_bankrupt: bool = false
var color: Color
var is_ai: bool = false

const INITIAL_CASH = 10000
const DEPOSIT_INTEREST_RATE = 0.02
const LOAN_INTEREST_RATE = 0.08

func _init(id: int, name: String, player_color: Color):
	player_id = id
	player_name = name
	cash = INITIAL_CASH
	color = player_color

func get_total_assets() -> int:
	var property_value = 0
	for tile in properties:
		property_value += int(tile.current_price)
	var stock_value = 0
	for amount in stocks.values():
		stock_value += amount
	return cash + deposit - loan + property_value + stock_value

func calculate_total_debt() -> int:
	return loan

func can_afford(amount: int) -> bool:
	return cash >= amount

func spend_cash(amount: int) -> bool:
	if cash >= amount:
		cash -= amount
		return true
	return false

func earn_cash(amount: int) -> void:
	cash += amount

func deposit_money(amount: int) -> bool:
	if cash >= amount:
		cash -= amount
		deposit += amount
		return true
	return false

func withdraw_money(amount: int) -> bool:
	if deposit >= amount:
		deposit -= amount
		cash += amount
		return true
	return false

func take_loan(amount: int) -> bool:
	var max_loan = int(get_total_assets() * 0.5)
	if loan + amount <= max_loan:
		loan += amount
		cash += amount
		return true
	return false

func repay_loan(amount: int) -> bool:
	var repay_amount = mini(amount, loan)
	if cash >= repay_amount:
		cash -= repay_amount
		loan -= repay_amount
		return true
	return false

func calculate_interest() -> void:
	if deposit > 0:
		var interest = int(deposit * DEPOSIT_INTEREST_RATE)
		deposit += interest
	if loan > 0:
		var interest = int(loan * LOAN_INTEREST_RATE)
		loan += interest

func get_next_deposit_interest() -> int:
	return int(deposit * DEPOSIT_INTEREST_RATE)

func get_next_loan_interest() -> int:
	return int(loan * LOAN_INTEREST_RATE)

func get_available_loan_capacity() -> int:
	return maxi(0, int(get_total_assets() * 0.5) - loan)

func check_bankruptcy() -> bool:
	return get_total_assets() < 0

func add_property(tile) -> void:
	if not properties.has(tile):
		properties.append(tile)

func remove_property(tile) -> void:
	properties.erase(tile)

func reset_turn() -> void:
	action_points = 10.0

func spend_action_points(cost: float) -> bool:
	if action_points >= cost:
		action_points -= cost
		return true
	return false
