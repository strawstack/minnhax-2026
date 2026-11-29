extends CanvasLayer

# Structure Explination
# Dialog typeof Mesage[]
# Mesage typeof Dict: Name, Avatar, Lines typeof Line[]
# Line typeof Dict: voice_file, text

const skipTime = 3.0
var currentSkipTime = 0.0
var playingMusic = false

const avatarLookup = {
	"Richard": preload("res://dialog/avatar/Richard.png"),
	"CrabPalace": preload("res://dialog/avatar/CrabPalace.png"),
	"CroissantDuh": preload("res://dialog/avatar/CroissantDuh.png"),
	"Drummer": preload("res://dialog/avatar/Drummer.png"),
	"GreenDay": preload("res://dialog/avatar/GreenDay.png"),
	"LadyInRed": preload("res://dialog/avatar/LadyInRed.png"),
	"LeBooBoo": preload("res://dialog/avatar/LeBooBoo.png"),
	"M": preload("res://dialog/avatar/M.png"),
	"MoneyPony": preload("res://dialog/avatar/MoneyPony.png"),
	"MonRoll": preload("res://dialog/avatar/MonRoll.png"),
	"Nevi": preload("res://dialog/avatar/Nevi.png"),
	"Q": preload("res://dialog/avatar/Q.png"),
	"RampGuy": preload("res://dialog/avatar/RampGuy.png"),
	"SecretTape": preload("res://dialog/avatar/SecretTape.png"),
	"TattooArtist": preload("res://dialog/avatar/TattooArtist.png"),
	"TCB": preload("res://dialog/avatar/TCB.png"),
	"Unknown": preload("res://dialog/avatar/Unknown.png"),
	"Yu": preload("res://dialog/avatar/Yu.png"),
	"AgentForty": preload("res://dialog/avatar/AgentForty.png")
}

# State
const dialogState = {
	"NOT_PLAYING": 0,
	"LOAD_LINE": 1,
	"ANIMATING_LINE": 2,
	"WAITING_FOR_INPUT": 3,
	"AWAIT_IN_PROGRESS": 4,
}
var state = dialogState.NOT_PLAYING

# Variables
var activeDialog = null
var activeLine = null
var messageIndex = 0
var lineIndex = 0
var charIndex = 0

var label_Message

const letterSpeed = 40
const punctuationSpeed = 2

var gc

func _ready() -> void:
	gc = get_tree().current_scene
	showDialog(false)
	label_Message = $Label_Message

func resetDialog():
	messageIndex = 0
	lineIndex = 0
	charIndex = 0
	label_Message.set_text("")

# Call with JSON obj to trigger a set of dialog boxes in succession
func playDialog(dialog: Array):
	if state == dialogState.NOT_PLAYING:
		resetDialog()
		activeDialog = dialog
		state = dialogState.LOAD_LINE
		AudioServer.set_bus_volume_db(1, -20.0)
		gc.hideObjective()
		gc.showCrossHairs(false)
		showDialog(true)
	else:
		print("playDialog called while already playing")

func playDialogAlways(dialog: Array):
	resetDialog()
	activeDialog = dialog
	state = dialogState.LOAD_LINE
	AudioServer.set_bus_volume_db(1, -20.0)
	gc.hideObjective()
	gc.showCrossHairs(false)
	showDialog(true)

# Set image and character name in UI
func setAvatar(message: Dictionary):
	if message["name"] in avatarLookup:
		$TextureRect_Avatar.set_texture(avatarLookup[message["name"]])
	else:
		$TextureRect_Avatar.set_texture(avatarLookup["Unknown"])
	$Label_CharacterName.set_text(message["name"])

func setMusicAvatar(message: Dictionary):
	var mouth = message["mouth"]
	gc.setMusicDialogAvatar(avatarLookup[mouth])
	gc.setMusicDialogCharacterName(mouth)

func setMouth(message):
	if message["name"] == "Music":
		gc.setMouth(message["mouth"])
	else:
		gc.setMouth(message["name"])

func toggleEnterPrompt(value):
	$Label.set_visible(value)
	$ColorRect_Stop.set_visible(value)

# Set dialog visibility in UI
func showDialog(value: bool):
	visible = value

# Place line in label in UI
func setLine(line: String):
	label_Message.set_text(line)

func playVoice(voiceFile: String):
	gc.playVoice(voiceFile)

# Called to ensure voice audio stops when player advances to next line
func stopVoice():
	gc.stopVoice()

func playMusic(track: String):
	gc.playMusic(track)

# Set number of visible characters in label
func setCharacterVisible(charIndex: float):
	label_Message.set_visible_characters(charIndex)

func dialogOver():
	state = dialogState.NOT_PLAYING
	showDialog(false)
	AudioServer.set_bus_volume_db(1, 0)
	gc.dialogEnds()

func endAwait():
	playingMusic = false
	state = dialogState.LOAD_LINE

func endMusic():
	gc.stopMusic()

func _process(delta: float) -> void:
	toggleEnterPrompt(state == dialogState.WAITING_FOR_INPUT)
	if state == dialogState.AWAIT_IN_PROGRESS:
		if playingMusic and Input.is_action_pressed("skip"):
			currentSkipTime += delta
			if skipTime <= currentSkipTime:
				currentSkipTime = 0
				endMusic()
		else:
			currentSkipTime = 0
		return # State changed by 'endAwait' above
	if state == dialogState.LOAD_LINE:
		if messageIndex >= activeDialog.size():
			dialogOver()
			return
		var message = activeDialog[messageIndex]
		if message["name"] == "Music":
			state = dialogState.AWAIT_IN_PROGRESS
			setMusicAvatar(message)
			gc.showMusicUI()
			setMouth(message)
			playingMusic = true
			playMusic(message["track"])
			messageIndex += 1
		elif message["name"] == "Command":
			gc.triggerCommand(message["command"])
			if "await" in message:
				state = dialogState.AWAIT_IN_PROGRESS
			messageIndex += 1
		else:
			setAvatar(message)
			setMouth(message)
			activeLine = message["lines"][lineIndex]
			charIndex = 0
			setCharacterVisible(charIndex)
			setLine(activeLine["text"])
			playVoice(activeLine["voice"])
			state = dialogState.ANIMATING_LINE

	if state == dialogState.WAITING_FOR_INPUT:
		if Input.is_action_just_pressed("enter"):
			stopVoice()
			lineIndex += 1
			if lineIndex >= activeDialog[messageIndex]["lines"].size():
				lineIndex = 0
				messageIndex += 1
			state = dialogState.LOAD_LINE

	if state == dialogState.ANIMATING_LINE:
		if Input.is_action_just_pressed("enter"):
			charIndex = activeLine["text"].length()
			setCharacterVisible(charIndex)
			state = dialogState.WAITING_FOR_INPUT

		elif charIndex >= activeLine["text"].length():
			state = dialogState.WAITING_FOR_INPUT

		else:
			var isLetter = not ".?!,;".contains(activeLine["text"][max(0, charIndex - 1)])
			var speed = letterSpeed if isLetter else punctuationSpeed
			charIndex += delta * speed
			setCharacterVisible(charIndex)
