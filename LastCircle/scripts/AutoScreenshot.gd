extends Node

# ===== 自动截图测试工具 =====
# 用于远程测试，自动截取游戏关键画面

const CAPTURE_PATH := "user://test_capture_"

var frame_count := 0
var shots_taken := 0
var phase := 0  # 0=等待, 1=已启动安全圈, 2=已合成武器, 3=战斗中

func _ready():
    print("[AutoScreenshot] Started, will capture at game start")
    # 延迟一帧等 GameManager 加载
    get_tree().process_frame.connect(_on_frame)

func _on_frame():
    frame_count += 1
    
    # 每个阶段截一张
    match frame_count:
        20:  # 刚启动，有安全圈和敌人
            capture_phase("01_游戏启动_安全圈")
        120:  # 玩家走几步后
            capture_phase("02_玩家探索")
        240:
            capture_phase("03_战斗前_敌人聚集")
    
    # 300 帧后强制结束（约 5 秒）
    if frame_count >= 300:
        print("[AutoScreenshot] Test complete, exiting...")
        get_tree().quit()

func capture_phase(label: String):
    var vp := get_viewport()
    if vp == null:
        return
    var img: Image = vp.get_texture().get_image()
    var fname := CAPTURE_PATH + label + ".png"
    if img.save_png(fname) == OK:
        print("[AutoScreenshot] Saved: " + label + " -> " + fname)
        shots_taken += 1
    else:
        print("[AutoScreenshot] FAILED to save: " + label)
