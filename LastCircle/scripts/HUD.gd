extends Node2D

# ===== HUD v2：去掉 await，直接在第一帧初始化 =====

var camera: Camera2D = null
var world: Node = null
var timer_label: Label = null
var enemy_count_label: Label = null
var kill_count_label: Label = null
var state_label: Label = null
var shield_tip: Label = null
var frame_count: int = 0
var hud_ready: bool = false
var debug_frames: Array = []  # 收集前 30 帧日志，后面自动清空

func _ready():
    camera = get_node_or_null("/root/Main/Camera2D")
    world = get_node_or_null("/root/Main/World")
    _init_labels()
    hud_ready = true
    # 打印 ready 表示没卡死
    print("[HUD] _ready done, world=", world != null, "camera=", camera != null)

func _init_labels():
    var canvas = get_node_or_null("/root/Main/CanvasLayer")
    if canvas:
        timer_label = canvas.get_node_or_null("TimerLabel")
        shield_tip = canvas.get_node_or_null("ShieldTip")
        # 其他 label 如果不存在也不报错

func _process(delta):
    if not hud_ready:
        return
    frame_count += 1
    
    # 收集前 30 帧日志用于诊断
    if frame_count <= 30:
        var player_pos = world.player.global_position if world and world.player else Vector2.ZERO
        var input_vec = Vector2(
    (1 if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) else 0) 
    - (1 if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) else 0), 
    (1 if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) else 0) 
    - (1 if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) else 0))
        debug_frames.append("[Frame %d] pos=%s input=%s state=%d" % [
            frame_count, str(player_pos), str(input_vec), GameManager.current_state])
        if frame_count == 30:
            for line in debug_frames:
                print(line)
            debug_frames.clear()
    
    if frame_count % 60 == 0:
        var player_pos = world.player.global_position if world and world.player else Vector2.ZERO
        var input_vec = Vector2(
    (1 if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) else 0) 
    - (1 if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) else 0), 
    (1 if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) else 0) 
    - (1 if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) else 0))
        print("[HUD frame=%d] player=%s input=%s speed_vec=%s" % [
            frame_count, str(player_pos), str(input_vec), str(player_pos)])
    
    # Camera 跟随
    if camera and world and world.player:
        camera.position = world.player.global_position
    
    # 倒计时
    if world and world.shield and timer_label:
        var remaining = world.shield.timer
        if remaining > 0:
            var mm = int(remaining) / 60
            var ss = int(remaining) % 60
            timer_label.text = "%02d:%02d" % [mm, ss]
        else:
            timer_label.text = "生存中"
    
    # Shield 提示
    if shield_tip:
        var shield = world.shield if world else null
        if shield and shield.is_active and shield_tip:
            shield_tip.visible = true
            shield_tip.text = "走到圈外 或 等 %d 秒" % int(shield.timer)
            # 根据距离提示
            if world and world.player and shield:
                var dist = world.player.global_position.distance_to(shield.center)
                var remaining_dist = shield.radius - dist
                if remaining_dist < 30:
                    shield_tip.text = "⚠️ 快出圈了！剩余 %dpx" % int(remaining_dist)
        else:
            shield_tip.visible = false
