extends Area2D
## Aiming locks at release. Accurate parries send the projectile back toward its caster.
const FX=preload("res://scripts/journey/fx.gd")
var source:Node2D
var speed:Vector2
var damage:float
var key:String
var art:AnimatedSprite2D
var age:=0.0
var reflected:=false
var consumed:=false

func launch(caster:Node2D,from:Vector2,aim:Vector2,kind:String,power:float,rate:float)->void:
	source=caster
	position=from
	key=kind
	damage=power
	speed=from.direction_to(aim)*rate
	collision_layer=0
	collision_mask=1|2
	var box:=CollisionShape2D.new()
	var ball:=CircleShape2D.new()
	ball.radius=5.5 if kind!="BossGroundWave" else 10.0
	box.shape=ball
	add_child(box)
	caster.get_parent().add_child(self)
	body_entered.connect(_touch,CONNECT_DEFERRED)
	art=FX.play(self,key,Vector2.ZERO,0.34,0.62 if kind=="BossGroundWave" else 0.91,6,true)
	art.flip_h=speed.x<0
	if kind=="BossGroundWave":art.position.y=12

func _physics_process(dt:float):
	age+=dt
	if age>3.0 or (not reflected and (not is_instance_valid(source) or not source.visible)):
		queue_free()
		return
	position+=speed*dt

func _touch(body:Node2D):
	if not is_instance_valid(body) or consumed or (body==source and not reflected):return
	if body.has_method("receive_hit"):
		var before:=reflected
		var hit:=HitData.new()
		hit.attacker=self
		hit.direction=speed.normalized()
		hit.contact_point=global_position
		hit.damage=damage*2.0 if reflected else damage
		hit.is_projectile=true
		body.receive_hit(hit)
		if before!=reflected:return
	consumed=true
	FX.play(get_parent(),"hit-spark",position,0.24,0.33)
	queue_free()

func on_parried_by_player(_player:Node2D,accurate:bool,_counter:bool):
	if reflected or not accurate:return
	reflected=true
	age=0.0
	var dir:Vector2=-speed.normalized()
	if is_instance_valid(source):
		dir=position.direction_to(source.position+Vector2(0,-19))
	speed=dir*speed.length()*1.3
	set_deferred("collision_mask",1|4)
	art.queue_free()
	art=FX.play(self,"DarkOrb_ReflectedCyan",Vector2.ZERO,0.3,1,6,true)
