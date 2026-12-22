class_name Cmdline
## Build 23 (security check): the test options (--dev=, --stage=, --level=, --autoplay...) work only when run from
## the editor binary or in a build exported with the custom feature "testhooks". A shipped build keeps only these:
const ALWAYS := ["--server=", "--bench", "--spike", "--print-fps", "--quality="]


static func args() -> PackedStringArray:
	return filter(OS.get_cmdline_user_args(), OS.has_feature("editor") or OS.has_feature("testhooks"))


static func filter(all: PackedStringArray, test_build: bool) -> PackedStringArray:
	if test_build:
		return all
	var kept := PackedStringArray()
	for a in all:
		for ok: String in ALWAYS:
			if a == ok or (ok.ends_with("=") and a.begins_with(ok)):
				kept.append(a)
				break
	return kept
