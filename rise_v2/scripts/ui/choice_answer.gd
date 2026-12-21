class_name ChoiceAnswer
extends RefCounted
## What the player did on a choice screen.
##
## PICK    took the option at `index`
## REROLL  asked for new cards. `index` means nothing
## BANISH  removed the card at `index` from the run

enum Action { PICK, REROLL, BANISH }

var action: Action = Action.PICK
var index: int = 0


static func pick(option_index: int) -> ChoiceAnswer:
	return ChoiceAnswer.make(Action.PICK, option_index)


static func make(answer_action: Action, option_index: int) -> ChoiceAnswer:
	var answer: ChoiceAnswer = ChoiceAnswer.new()
	answer.action = answer_action
	answer.index = option_index
	return answer
