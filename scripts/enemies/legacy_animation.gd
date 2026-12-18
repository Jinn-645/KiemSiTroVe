extends RefCounted
## The original atlases include partial rig exports for these six actions.
## Substitute complete poses from the same soldier at the selected resolution.
const POSES={
	"minion":{"Hurt":["Stun",1,2,3,2]},
	"spearman":{"Hurt":["BigHurt",0,1],"Walk":["Attack",11,0,1,2,3,2,1,10]},
	"gunboy":{"Hurt":["Run",1,2],"Shoot":["Idle",1,3,5,4,2,0],"Melee":["Run",6,7,0,1,2,3]}
}

static func repair(bank:SpriteFrames,kind:String):
	for state in POSES[kind]:
		var poses:Array=POSES[kind][state]
		for i in range(1,poses.size()):
			var tex=bank.get_frame_texture(poses[0],poses[i])
			bank.set_frame(state,i-1,tex)
	bank.set_animation_speed("Hurt",bank.get_frame_count("Hurt")/0.20)
	if kind=="spearman":
		bank.set_animation_speed("Roll",16.0)
		bank.set_animation_speed("Walk",8.0)

# Use the controller clock for windup and contact, including after a hit stop.
# Attack and movement speeds stay unchanged. Offset props with the fighter's feet.
static func sync(mob):
	var spr:AnimatedSprite2D=mob.sprite
	var id:String=mob.enemy_id
	var remaining:float=mob._state_timer
	var state:int=mob.ai_state
	var fraction:=0.0
	var lean:=0.0
	var shove:=0.0
	var dip:=0.0
	var queued:bool=state==mob.AIState.WINDUP
	if id=="gunboy":
		if queued:
			lean=-0.12
			shove=-2.0
		elif state==mob.AIState.ATTACK:
			fraction=clampf(1.0-remaining/0.36,0,1)
			var snap:=smoothstep(0.0,0.32,fraction)*(1.0-smoothstep(0.42,1.0,fraction))
			if spr.animation=="Melee":
				shove=6.5*snap
				lean=0.32*snap
				dip=2.5*snap
			else:
				var kick:float=sin(clampf((fraction-0.36)/0.61,0,1)*PI)
				shove=2.5*snap-4*kick
				lean=0.12*snap-0.20*kick
				dip=snap
			_seek(spr,fraction*6)
	elif spr.animation=="Attack" and (queued or state==mob.AIState.ATTACK):
		var contact:=7 if id=="minion" else 5
		var frames:=spr.sprite_frames.get_frame_count("Attack")
		var wind:=0.36 if id=="minion" else (0.56 if mob._is_crimson_attack else 0.38)
		if queued:
			_seek(spr,maxi(1,contact-2)*clampf(1.0-remaining/wind,0,1))
		elif remaining>0.22:
			_seek(spr,contact-2+2.0*(0.36-remaining)/0.14)
		else:
			_seek(spr,contact+(frames-contact)*(1.0-remaining/0.22))
	if state==mob.AIState.HURT:
		var hit:=sin(PI*clampf(remaining/0.20,0,1))
		shove=-3.4*hit
		lean=-0.24*hit
		dip=2.3*hit
	spr.position=Vector2(roundf(mob.facing*shove),mob.sprite_offset_y+roundf(dip))
	spr.rotation=mob.facing*lean

static func _seek(spr:AnimatedSprite2D,frame:float):
	spr.pause()
	spr.set_frame_and_progress(clampi(floori(frame),0,spr.sprite_frames.get_frame_count(spr.animation)-1),0.0)
