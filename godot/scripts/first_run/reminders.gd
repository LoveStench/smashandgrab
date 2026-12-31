class_name Reminders
extends RefCounted
## What the crew remind you of on the deck in the first run (Draft 106): a place with
## something for you that you have not been to since you came home. One at a time, once
## for each place each time home, and going there counts as told. Pure; ShipGuide shows
## them.

## In the order they are brought up.
const PLACES: Array[String] = ["quests", "upgrades", "bench"]


## You went to `place`, or somebody told you about it.
static func tend(profile: Profile, place: String) -> void:
	if PLACES.has(place):
		profile.tended[place] = Arrivals.homecomings(profile)


## Nothing there for you, or you know about it.
static func is_tended(profile: Profile, news: DeckNews, place: String) -> bool:
	if news.count(place) == 0 and not news.has_offer(place):
		return true
	return profile.tended.get(place, -1) == Arrivals.homecomings(profile)


## The place to bring up now, or "".
static func next(profile: Profile, news: DeckNews) -> String:
	for place: String in PLACES:
		if not is_tended(profile, news, place):
			return place
	return ""
