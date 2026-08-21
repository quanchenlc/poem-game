extends Node
## 平台抽象：区分编辑器 / Web(H5) / 微信小游戏等环境。
## 微信侧完整能力依赖 AnranS/godot_for_minigame 插件自带的 SDK。

enum Target {
	DESKTOP,
	WEB,
	WECHAT_MINIGAME,
	UNKNOWN,
}

var target: Target = Target.UNKNOWN


func _ready() -> void:
	target = _detect_target()
	print("[Platform] target=", Target.keys()[target])


func _detect_target() -> Target:
	# 小游戏插件通常会注入自定义 feature；未安装时仍可按 web 处理。
	if OS.has_feature("wechat") or OS.has_feature("minigame") or OS.has_feature("wx"):
		return Target.WECHAT_MINIGAME
	if OS.has_feature("web"):
		return Target.WEB
	if OS.has_feature("windows") or OS.has_feature("macos") or OS.has_feature("linux"):
		return Target.DESKTOP
	return Target.UNKNOWN


func is_web() -> bool:
	return target == Target.WEB or OS.has_feature("web")


func is_minigame() -> bool:
	return target == Target.WECHAT_MINIGAME


func is_desktop() -> bool:
	return target == Target.DESKTOP


## 统一用户数据根路径。微信导出后请用插件 SDK 做文件系统同步。
func user_data_path(relative: String = "") -> String:
	var base := "user://"
	if relative.is_empty():
		return base
	return base.path_join(relative)


func display_name() -> String:
	match target:
		Target.WEB:
			return "H5 / GitHub Pages"
		Target.WECHAT_MINIGAME:
			return "微信小游戏"
		Target.DESKTOP:
			return "桌面预览"
		_:
			return "未知平台"
