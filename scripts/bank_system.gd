class_name BankSystem
extends Control

signal bank_closed

const GameManagerRef = preload("res://scripts/game_manager.gd")
const PlayerDataRef = preload("res://scripts/player_data.gd")

@onready var deposit_input: LineEdit
@onready var withdraw_input: LineEdit
@onready var loan_input: LineEdit
@onready var deposit_button: Button
@onready var withdraw_button: Button
@onready var loan_button: Button
@onready var repay_button: Button
@onready var close_button: Button
@onready var balance_label: Label
@onready var loan_label: Label
@onready var interest_info: Label

var game_manager = null
var current_player = null

func _ready():
	setup_ui()
	visible = false

func setup_ui():
	var panel := Panel.new()
	panel.name = "Panel"
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(panel)

	var vbox = VBoxContainer.new()
	vbox.name = "VBox"
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 18.0
	vbox.offset_top = 18.0
	vbox.offset_right = -18.0
	vbox.offset_bottom = -18.0
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)
	
	var title = Label.new()
	title.name = "Title"
	title.text = "银行"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.custom_minimum_size = Vector2(0, 40)
	vbox.add_child(title)
	
	balance_label = Label.new()
	balance_label.name = "Balance"
	balance_label.text = "存款: G0\n贷款: G0"
	balance_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(balance_label)
	
	interest_info = Label.new()
	interest_info.name = "InterestInfo"
	interest_info.text = "存款利率: 2%/回合\n贷款利率: 8%/回合"
	interest_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(interest_info)
	
	var deposit_hbox = HBoxContainer.new()
	deposit_hbox.name = "DepositHBox"
	var deposit_lbl = Label.new()
	deposit_lbl.text = "存款:"
	deposit_input = LineEdit.new()
	deposit_input.name = "DepositInput"
	deposit_input.custom_minimum_size = Vector2(200, 30)
	deposit_input.placeholder_text = "输入正整数"
	deposit_button = Button.new()
	deposit_button.text = "存款"
	deposit_button.pressed.connect(_on_deposit_pressed)
	deposit_hbox.add_child(deposit_lbl)
	deposit_hbox.add_child(deposit_input)
	deposit_hbox.add_child(deposit_button)
	vbox.add_child(deposit_hbox)
	
	var withdraw_hbox = HBoxContainer.new()
	withdraw_hbox.name = "WithdrawHBox"
	var withdraw_lbl = Label.new()
	withdraw_lbl.text = "取款:"
	withdraw_input = LineEdit.new()
	withdraw_input.name = "WithdrawInput"
	withdraw_input.custom_minimum_size = Vector2(200, 30)
	withdraw_input.placeholder_text = "输入正整数"
	withdraw_button = Button.new()
	withdraw_button.text = "取款"
	withdraw_button.pressed.connect(_on_withdraw_pressed)
	withdraw_hbox.add_child(withdraw_lbl)
	withdraw_hbox.add_child(withdraw_input)
	withdraw_hbox.add_child(withdraw_button)
	vbox.add_child(withdraw_hbox)
	
	var loan_hbox = HBoxContainer.new()
	loan_hbox.name = "LoanHBox"
	var loan_lbl = Label.new()
	loan_lbl.text = "贷款:"
	loan_input = LineEdit.new()
	loan_input.name = "LoanInput"
	loan_input.custom_minimum_size = Vector2(200, 30)
	loan_input.placeholder_text = "输入正整数"
	loan_button = Button.new()
	loan_button.text = "申请贷款"
	loan_button.pressed.connect(_on_loan_pressed)
	loan_hbox.add_child(loan_lbl)
	loan_hbox.add_child(loan_input)
	loan_hbox.add_child(loan_button)
	vbox.add_child(loan_hbox)
	
	repay_button = Button.new()
	repay_button.name = "RepayButton"
	repay_button.text = "偿还全部贷款"
	repay_button.pressed.connect(_on_repay_pressed)
	vbox.add_child(repay_button)
	
	close_button = Button.new()
	close_button.name = "CloseButton"
	close_button.text = "关闭"
	close_button.pressed.connect(_on_close_pressed)
	vbox.add_child(close_button)

func open(player, manager) -> void:
	current_player = player
	game_manager = manager
	deposit_input.text = ""
	withdraw_input.text = ""
	loan_input.text = ""
	update_display()
	visible = true
	grab_focus()

func update_display():
	if not current_player:
		return
	
	balance_label.text = "现金: G%d\n存款: G%d\n贷款: G%d\n可用贷款: G%d" % [
		current_player.cash,
		current_player.deposit,
		current_player.loan,
		current_player.get_available_loan_capacity()
	]
	interest_info.text = "存款利率: 2%%/回合\n贷款利率: 8%%/回合\n下回合存款利息: G%d\n下回合贷款利息: G%d" % [
		current_player.get_next_deposit_interest(),
		current_player.get_next_loan_interest()
	]

func _on_deposit_pressed():
	if not current_player or not deposit_input.text:
		return
	
	var amount = int(deposit_input.text)
	if amount > 0 and current_player.deposit_money(amount):
		game_manager.add_log("%s 存款 G%d" % [current_player.player_name, amount])
		update_display()
	deposit_input.text = ""

func _on_withdraw_pressed():
	if not current_player or not withdraw_input.text:
		return
	
	var amount = int(withdraw_input.text)
	if amount > 0 and current_player.withdraw_money(amount):
		game_manager.add_log("%s 取款 G%d" % [current_player.player_name, amount])
		update_display()
	withdraw_input.text = ""

func _on_loan_pressed():
	if not current_player or not loan_input.text:
		return
	
	var amount = int(loan_input.text)
	if amount > 0 and current_player.take_loan(amount):
		game_manager.add_log("%s 贷款 G%d" % [current_player.player_name, amount])
		update_display()
	loan_input.text = ""

func _on_repay_pressed():
	if not current_player:
		return
	
	var loan_before_repay: int = current_player.loan
	if loan_before_repay > 0 and current_player.repay_loan(loan_before_repay):
		game_manager.add_log("%s 偿还全部贷款 G%d" % [current_player.player_name, loan_before_repay])
		update_display()

func _on_close_pressed():
	visible = false
	emit_signal("bank_closed")

func is_open() -> bool:
	return visible
