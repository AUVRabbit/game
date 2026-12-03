extends Node2D

# ===== HUD =====
# Camera2D 跟随玩家、更新计时器、显示结算
# 延迟一帧启动避免首帧 Enemy 分组未注册

var camera: Camera2D = null
var world: Node = null
var timer_label: Label = null
var enemy_count_label: Label = null
var kill_count_label: Label = null
var state_label: Label = null
var shield_tip: Label = null
var frame_count: int = 0
var hud_ready: bool = false

func _ready():
    camera = get_node_or_null("Camera2D")
    world = get_node_or_null("World")
    var canvas = get_node_or_null("CanvasLayer")
    if canvas:
        timer_label = canvas.get_node_or_null("TimerLabel")
        enemy_count_label = canvas.get_node_or_null("EnemyCount")
        kill_count_label = canvas.get_node_or_null("KillCount")
        state_label = canvas.get_node_or_null("StateLabel")
        shield_tip = canvas.get_node_or_null("ShieldTip")
    
    # 延迟 2 帧让所有节点 _ready 执行完毕
    await get_tree().process_frame
    await get_tree().process_frame
    hud_ready = true

func _process(delta):
    if not hud_ready:
        return
    
    frame_count += 1
    
    # Camera 跟随玩家
    if world and world.player and camera:
        camera.position = world.player.global_position
    
    # 更新计时器
    if world and world.shield and timer_label:
        var remaining = world.shield.timer
        var mm = int(remaining) / 60
        var ss = int(remaining) % 60
        timer_label.text = "%02d:%02d" % [mm, ss]
        
        if remaining <= 30:
            timer_label.add_theme_color_override("font_color", Color.RED)
            var flash = 0.9 + 0.1 * sin(float(frame_count) * 0.3)
            timer_label.modulate = Color(1, 1, 1, flash)
        elif remaining <= 60:
            timer_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.0))
        else:
            timer_label.add_theme_color_override("font_color", Color(1, 1, 0))
            timer_label.modulate = Color.WHITE
        
        if not world.shield.is_active and shield_tip:
            shield_tip.visible = false
    
    # 更新敌人数量
    if enemy_count_label:
        var enemies = get_tree().get_nodes_in_group("enemy")
        enemy_count_label.text = "敌人: %d" % enemies.size()
    
    # 更新击杀数 & 状态
    if kill_count_label:
        kill_count_label.text = "击杀: %d" % GameManager.kill_count
    
    # 状态显示
    if state_label:
        if GameManager.current_state == GameManager.GameState.GAMEOVER:
            state_label.visible = true
            state_label.text = "💀 失败！按 R 重新开始"
        elif GameManager.current_state == GameManager.GameState.VICTORY:
            state_label.visible = true
            state_label.text = "🎉 胜利！击杀 %d 个敌人\n按 R 再来一局" % GameManager.kill_count
        else:
            state_label.visible = false

func _unhandled_input(event: InputEvent):
    if GameManager.current_state != GameManager.GameState.PLAYING and event.is_action_pressed("restart"):
        get_tree().reload_current_scene()
