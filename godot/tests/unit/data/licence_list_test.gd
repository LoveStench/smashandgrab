extends GdUnitTestSuite
## LicenceList (CLAUDE.md Licences rule, Draft 31): built from the manifest,
## in-house rows counted, third-party rows listed with their licences, the
## shipped data/licences.json in step with the manifest, and the README
## credits matching it.

const HEADER := "id,file,kind,source_url,author,licence,date_added,status,where_used\n"


func test_licence_csv_quoted_fields_keep_commas_and_quotes() -> void:
	var rows: Array[PackedStringArray] = LicenceList.parse_csv(
		"a,\"b, c\",\"say \"\"hi\"\"\"\r\nd,e,f\n"
	)
	assert_int(rows.size()).is_equal(2)
	assert_array(Array(rows[0])).is_equal(["a", "b, c", "say \"hi\""])
	assert_array(Array(rows[1])).is_equal(["d", "e", "f"])


func test_licence_csv_empty_text_has_no_rows() -> void:
	assert_array(LicenceList.parse_csv("")).is_empty()


func test_licence_build_counts_in_house_and_lists_the_rest() -> void:
	var csv: String = HEADER
	csv += "sfx_a,res://a.wav,sfx,tools/x.gd,in-house (generated),project,2026-12-11,placeholder,somewhere\n"
	csv += "tiles_b,res://b.png,tiles,https://example.org/b,Some Artist,CC0,2026-12-11,free,\"floor, walls\"\n"
	var data: Dictionary = LicenceList.build(csv, { "z.txt": "Z", "a.txt": "A" })
	assert_int(data["in_house"]).is_equal(1)
	assert_int(data["credits"].size()).is_equal(1)
	assert_str(data["credits"][0]["author"]).is_equal("Some Artist")
	assert_str(data["credits"][0]["licence"]).is_equal("CC0")
	assert_array(data["texts"].keys()).is_equal(["a.txt", "z.txt"])


func test_licence_display_shows_credits_engine_and_texts() -> void:
	var csv: String = HEADER + "tiles_b,res://b.png,tiles,https://example.org/b,Some Artist,CC-BY 4.0,2026-12-11,free,x\n"
	var text: String = LicenceList.display_text(
		LicenceList.build(csv, { "cc-by.txt": "Attribution text" }),
		"MIT body",
		[],
	)
	assert_str(text).contains("Some Artist")
	assert_str(text).contains("CC-BY 4.0")
	assert_str(text).contains("https://example.org/b")
	assert_str(text).contains("MIT body")
	assert_str(text).contains("Attribution text")


func test_licence_display_with_no_credits_says_none_yet() -> void:
	var text: String = LicenceList.display_text(LicenceList.build(HEADER, { }), "MIT", [])
	assert_str(text).contains("None yet")


func test_licence_display_lists_engine_components() -> void:
	var parts: Array = [{ "license": "OFL-1.1" }]
	var text: String = LicenceList.display_text(
		LicenceList.build(HEADER, { }),
		"MIT",
		[{ "name": "Some Font", "parts": parts }],
	)
	assert_str(text).contains("Some Font: OFL-1.1")


func test_licence_check_flags_a_bad_shape() -> void:
	assert_array(Array(LicenceList.check({ "credits": [{ "id": "x" }], "texts": [] }))).is_not_empty()
	assert_array(Array(LicenceList.check(LicenceList.build(HEADER, { })))).is_empty()


func test_licence_matches_spots_a_difference() -> void:
	var built: Dictionary = LicenceList.build(HEADER, { })
	var stale: Dictionary = built.duplicate(true)
	stale["in_house"] = 5
	assert_bool(LicenceList.matches(built, built)).is_true()
	assert_bool(LicenceList.matches(stale, built)).is_false()
	assert_bool(LicenceList.matches(stale, { })).is_true()


## The shipped list is what the manifest says now (run tools/gen_licences.gd
## after changing the manifest).
func test_licence_shipped_list_matches_the_manifest() -> void:
	var built: Dictionary = LicenceList.from_repo(LicenceList.repo_root())
	assert_bool(built.is_empty()) \
			.override_failure_message("assets/manifest.csv not found") \
			.is_false()
	assert_bool(LicenceList.matches(GameData.licences(), built)) \
			.override_failure_message("data/licences.json is out of date: run tools/gen_licences.gd") \
			.is_true()


## README credits match the manifest: every third-party row's author and
## link appear there, and with none every list says "(none yet)".
func test_licence_readme_credits_match_the_manifest() -> void:
	var readme: String = FileAccess.get_file_as_string(
		LicenceList.repo_root().path_join("README.md")
	)
	var start: int = readme.find("## Credits")
	assert_int(start).is_greater_equal(0)
	var end: int = readme.find("\n## ", start + 3)
	var credits: String = readme.substr(start, end - start if end > 0 else -1)
	var listed: Array = GameData.licences()["credits"]
	for credit: Dictionary in listed:
		assert_str(credits).contains(credit["author"])
		assert_str(credits).contains(credit["source_url"])
	if listed.is_empty():
		assert_int(credits.count("(none yet)")).is_equal(3)
