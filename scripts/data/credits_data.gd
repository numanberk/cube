class_name CreditsData
## The in-game Credits screen's data (task 9.3), read from assets/CREDITS.md itself, so the screen always matches the
## file. An export must pack it (and assets/fonts/*.txt): task 10.1's export preset includes them. Pure data, no nodes.
## parse() keeps every "##"/"###" section: its prose (markdown stripped) and its table rows, each normalised to
## {file, name, author, license, source}, plus the section's level (2 or 3). Text before the first "##" and paragraphs starting with "Dev note:" are notes
## for the people working on the game, not the player, and are left out.

const PATH := "res://assets/CREDITS.md"
## Table columns -> the row key they fill (the file's tables differ: File|Asset|Author|License|Source, File|Sound, ...).
const COLUMNS := {"file": "file", "asset": "name", "icon": "name", "sound": "name", "track": "name", "author": "author",
		"artist": "author", "license": "license", "source": "source"}


## The sections of assets/CREDITS.md (empty if it can't be read).
static func load_sections(path: String = PATH) -> Array[Dictionary]:
	return parse(FileAccess.get_file_as_string(path))


## [{title, level, text: [paragraphs], rows: [{file, name, author, license, source}]}], in file order.
static func parse(markdown: String) -> Array[Dictionary]:
	var sections: Array[Dictionary] = []
	var section: Dictionary = {}
	var columns: Array[String] = []
	var paragraph := ""
	for raw: String in markdown.split("\n"):
		var line := raw.strip_edges()
		if line.begins_with("#") and line.trim_prefix("#").begins_with("#"):  # "##" or "###": a new section
			_end_paragraph(section, paragraph)
			paragraph = ""
			columns.clear()
			section = {"title": line.lstrip("#").strip_edges(), "level": line.length() - line.lstrip("#").length(),
					"text": [], "rows": []}
			sections.append(section)
			continue
		if section.is_empty():
			continue  # the title and the notes for contributors above the first section
		if line.begins_with("|"):
			_end_paragraph(section, paragraph)
			paragraph = ""
			var cells := _cells(line)
			if columns.is_empty():
				for cell: String in cells:
					columns.append(cell.to_lower())
			elif not _is_rule(cells):
				var row := {"file": "", "name": "", "author": "", "license": "", "source": ""}
				for i in mini(cells.size(), columns.size()):
					var key := String(COLUMNS.get(columns[i], ""))
					if key != "":
						row[key] = "" if cells[i] == "—" else strip(cells[i])
				(section["rows"] as Array).append(row)
			continue
		columns.clear()
		if line == "":
			_end_paragraph(section, paragraph)
			paragraph = ""
		else:
			paragraph = line if paragraph == "" else paragraph + " " + line
	_end_paragraph(section, paragraph)
	return sections


## Every row of every section, in order.
static func all_rows(sections: Array[Dictionary]) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for section: Dictionary in sections:
		for row: Dictionary in section["rows"]:
			rows.append(row)
	return rows


## Markdown to plain text: `code`, **bold**, [text](url) -> "text (url)". Our own bookkeeping goes too: task numbers
## ("(V.9)", "; V.2"), the tools that made an asset ("by tools/make_sfx.py", "; tools/...") and open decisions ("(open
## decision D8)"): the player doesn't need them.
static func strip(text: String) -> String:
	var out := RegEx.create_from_string("\\[([^\\]]+)\\]\\(([^)]+)\\)").sub(text, "$1 ($2)", true)
	out = out.replace("**", "").replace("`", "")
	for pattern: String in ["\\s*\\([A-Z]\\.\\d+[a-z]?\\)", "[;,]\\s*[A-Z]\\.\\d+[a-z]?(?=\\))",
			"[;,]\\s*tools/[\\w./]+(?=\\))", "\\s+by tools/[\\w./]+", "\\s*\\(open decision D\\d+\\)"]:
		out = RegEx.create_from_string(pattern).sub(out, "", true)
	return out.strip_edges()


static func _end_paragraph(section: Dictionary, paragraph: String) -> void:
	if section.is_empty() or paragraph == "" or paragraph.begins_with("Dev note:"):
		return
	(section["text"] as Array).append(strip(paragraph))


static func _cells(line: String) -> Array[String]:
	var cells: Array[String] = []
	var inner := line.strip_edges().trim_prefix("|").trim_suffix("|")
	for cell: String in inner.split("|"):
		cells.append(cell.strip_edges())
	return cells


static func _is_rule(cells: Array[String]) -> bool:
	for cell: String in cells:
		if cell.replace("-", "").replace(":", "") != "":
			return false
	return true
