extends Node

const PATH_CURSOR = "res://assets/ui/cursor.png"
const PATH_CURSOR_PRESSED = "res://assets/ui/cursor_pressed.png"

var normal_cursor: Texture2D
var pressed_cursor: Texture2D

func _ready():
	# Загружаем курсоры
	if ResourceLoader.exists(PATH_CURSOR):
		normal_cursor = load(PATH_CURSOR)
		Input.set_custom_mouse_cursor(normal_cursor, Input.CURSOR_ARROW, Vector2(4, 4))
	
	if ResourceLoader.exists(PATH_CURSOR_PRESSED):
		pressed_cursor = load(PATH_CURSOR_PRESSED)

func _input(event):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_set_pressed()
			else:
				_set_normal()

func _set_pressed():
	if pressed_cursor:
		Input.set_custom_mouse_cursor(pressed_cursor, Input.CURSOR_ARROW, Vector2(4, 4))

func _set_normal():
	if normal_cursor:
		Input.set_custom_mouse_cursor(normal_cursor, Input.CURSOR_ARROW, Vector2(4, 4))
