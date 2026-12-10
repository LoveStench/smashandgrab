extends GdUnitTestSuite
## The asset manifest, the art and audio bibles and the README credits agree
## (CLAUDE.md "Art and audio"). The first tests read the real files; the rest
## check each rule on fixtures.

const HEADER := "id,file,kind,source_url,author,licence,date_added,status,where_used"


func _manifest() -> Array[Dictionary]:
	return DocsAudit.parse_manifest(DocsAudit.read_repo_file("assets/manifest.csv"))


func _bibles() -> PackedStringArray:
	var ids: PackedStringArray = DocsAudit.bible_ids(DocsAudit.read_repo_file("docs/art-bible.md"))
	ids.append_array(DocsAudit.bible_ids(DocsAudit.read_repo_file("docs/audio-bible.md")))
	return ids


func _row(
	id: String,
	author: String = "in-house (generated)",
	licence: String = "project",
) -> String:
	return "%s,res://x.png,sprite,src,%s,%s,2026-12-10,placeholder,where" % [id, author, licence]


func test_docs_manifest_is_read() -> void:
	assert_int(_manifest().size()).is_greater(0)


func test_docs_every_manifest_id_has_a_bible_row() -> void:
	assert_array(Array(DocsAudit.missing_bible_rows(_manifest(), _bibles()))).is_empty()


func test_docs_every_bible_file_asset_has_a_manifest_row() -> void:
	assert_array(Array(DocsAudit.missing_manifest_rows(_manifest(), _bibles()))).is_empty()


func test_docs_every_third_party_asset_is_credited() -> void:
	var readme: String = DocsAudit.read_repo_file("README.md")
	assert_array(Array(DocsAudit.uncredited(_manifest(), readme))).is_empty()


func test_docs_every_licence_is_allowed() -> void:
	assert_array(Array(DocsAudit.disallowed_licences(_manifest()))).is_empty()


func test_docs_manifest_ids_are_unique() -> void:
	var seen: Dictionary = { }
	for row: Dictionary in _manifest():
		assert_bool(seen.has(row["id"])).override_failure_message(row["id"]).is_false()
		seen[row["id"]] = true


func test_docs_every_manifest_file_exists() -> void:
	for row: Dictionary in _manifest():
		assert_bool(FileAccess.file_exists(row["file"])).override_failure_message(row["file"]).is_true()


func test_docs_parse_manifest_quoted_cell_keeps_commas() -> void:
	var rows: Array[Dictionary] = DocsAudit.parse_manifest(
		HEADER + "\na,f,k,s,au,CC0,d,free,\"floor, walls\"\n"
	)
	assert_str(rows[0]["where_used"]).is_equal("floor, walls")


func test_docs_parse_manifest_empty_is_no_rows() -> void:
	assert_array(DocsAudit.parse_manifest("")).is_empty()


func test_docs_bible_ids_reads_first_cells_with_backticks() -> void:
	var ids: PackedStringArray = DocsAudit.bible_ids(
		"| Id | What |\n|---|---|\n| `art_a` | x |\n| sfx_b | y |\n"
	)
	assert_array(Array(ids)).is_equal(["art_a", "sfx_b"])


func test_docs_missing_bible_row_is_found() -> void:
	var rows: Array[Dictionary] = DocsAudit.parse_manifest(HEADER + "\n" + _row("art_a"))
	assert_array(Array(DocsAudit.missing_bible_rows(rows, PackedStringArray()))).is_equal(["art_a"])


func test_docs_code_drawn_rows_need_no_manifest_row() -> void:
	var rows: Array[Dictionary] = DocsAudit.parse_manifest(HEADER)
	var ids := PackedStringArray(["fx_spark", "ui_gauge", "sfx_shot"])
	assert_array(Array(DocsAudit.missing_manifest_rows(rows, ids))).is_equal(["sfx_shot"])


func test_docs_third_party_row_without_credit_is_found() -> void:
	var rows: Array[Dictionary] = DocsAudit.parse_manifest(
		HEADER + "\n" + _row("art_a", "Kenney", "CC0")
	)
	assert_array(Array(DocsAudit.uncredited(rows, "## Credits\n- (none yet)\n"))).is_equal(
		["art_a"]
	)


func test_docs_third_party_row_with_credit_passes() -> void:
	var rows: Array[Dictionary] = DocsAudit.parse_manifest(
		HEADER + "\n" + _row("art_a", "Kenney", "CC0")
	)
	var readme: String = "## Credits\n- Kenney, \"Tiles\" (link), CC0.\n"
	assert_array(Array(DocsAudit.uncredited(rows, readme))).is_empty()


func test_docs_credit_outside_the_credits_section_does_not_count() -> void:
	var rows: Array[Dictionary] = DocsAudit.parse_manifest(
		HEADER + "\n" + _row("art_a", "Kenney", "CC0")
	)
	var readme: String = "Kenney CC0 mentioned above.\n## Credits\n- (none yet)\n"
	assert_array(Array(DocsAudit.uncredited(rows, readme))).is_equal(["art_a"])


func test_docs_non_commercial_licence_is_refused() -> void:
	var rows: Array[Dictionary] = DocsAudit.parse_manifest(
		HEADER + "\n" + _row("art_a", "X", "CC-BY-NC 4.0")
	)
	assert_array(Array(DocsAudit.disallowed_licences(rows))).is_equal(["art_a (CC-BY-NC 4.0)"])
