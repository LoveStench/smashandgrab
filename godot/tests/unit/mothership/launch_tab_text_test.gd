extends GdUnitTestSuite
## The LAUNCH tab's note (Stage 7a): the offer periods come from data.


func test_launch_period_whole_hours() -> void:
	assert_array([LaunchTab.period(3600), LaunchTab.period(7200)]).is_equal(["1 hour", "2 hours"])


func test_launch_period_whole_minutes() -> void:
	assert_array([LaunchTab.period(60), LaunchTab.period(1800)]).is_equal(
		["1 minute", "30 minutes"]
	)


func test_launch_period_odd_seconds_and_zero() -> void:
	assert_array([LaunchTab.period(90), LaunchTab.period(0)]).is_equal(["90 seconds", "0 seconds"])


func test_launch_note_uses_the_offer_periods() -> void:
	var def := OfferDef.new()
	def.small_window_seconds = 900
	def.event_window_seconds = 3600
	var text: String = LaunchTab.note(def)
	assert_str(text).contains("every 15 minutes")
	assert_str(text).contains("stays for 1 hour")
