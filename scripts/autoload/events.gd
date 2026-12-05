extends Node

signal stats_changed
signal credits_changed(credits: int)
signal player_hp_changed(hull: float, max_hull: float, shield: float, max_shield: float)
signal player_damaged(amount: float)
signal player_died
signal wave_started(wave: int)
signal wave_ended(wave: int)
signal wave_time_changed(time_left: float)
signal enemy_killed(position: Vector2, credits: int)
signal item_purchased
