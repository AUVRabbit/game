extends Node2D

# ===== InputInjector：模拟 WASD 按键，测试移动 =====
# 按时间顺序按不同方向，检测位置是否变化

var step_index: int = 0
var step_timer: float = 0.0
var steps: Array = [
    {"key": "ui_up",    "label": "UP",     "duration": 0.8},
    {"key": "",         "label": "STOP",   "duration": 0.5},
    {"key": "ui_down",  "label": "DOWN",   "duration": 0.8},
    {"key": "",         "label": "STOP",   "duration": 0.5},
    {"key": "ui_left",  "label": "LEFT",   "duration": 0.8},
    {"key": "",         "label": "STOP",   "duration": 0.5},
    {"key": "ui_right", "label": "RIGHT",  "duration": 0.8},
    {"key": "",         "label": "STOP",   "duration": 0.5},
    {"key": "ui_up",    "label": "UP->",   "duration": 0.5},
    {"key": "ui_right", "label": "RIGHT/", "duration": 0.5},  # 同时按两键 = 斜向
    {"key": "",         "label": "END",    "duration": 1.0},
]
var last_pos: Vector2 = Vector2.ZERO

func _ready():
    print("[Injector] 开始模拟 WASD 输入...")
    print("[Injector] Input.get_vector() 用的是 ui_left/ui_right/ui_up/ui_down")

func _process(delta):
    step_timer += delta
    
    if step_index >= steps.size():
        print("[Injector] 模拟结束，退出")
        get_tree().quit()
        return
    
    var step = steps[step_index]
    
    # 检查 player 位置变化
    var world = get_node_or_null("/root/Main/World")
    if world and world.player:
        var delta_pos = world.player.global_position - last_pos
        if delta_pos.length() > 0.1:
            print("[Injector] frame=%d pos=%s delta=%s step=%s" % [
                step_index, str(world.player.global_position), str(delta_pos), step.label])
        last_pos = world.player.global_position
    
    if step_timer >= step.duration:
        step_timer = 0.0
        print("[Injector] → 下一步: %s (key=%s)" % [step.label, step.key if step.key else "none"])
        
        # 模拟按键：先释放之前的按键
        _release_all()
        
        # 按下新按键
        if step.key != "":
            _press_action(step.key)
        
        step_index += 1

func _press_action(action: String):
    var ev = InputEventAction.new()
    ev.action = action
    ev.pressed = true
    Input.parse_input_event(ev)

func _release_action(action: String):
    var ev = InputEventAction.new()
    ev.action = action
    ev.pressed = false
    Input.parse_input_event(ev)

func _release_all():
    for a in ["ui_left", "ui_right", "ui_up", "ui_down", "switch_weapon", "interact", "restart"]:
        _release_action(a)
