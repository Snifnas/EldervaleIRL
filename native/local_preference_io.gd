extends RefCounted
# Local display preferences only. Stage and replace in the same directory.
static func replace_config(config: ConfigFile,target: String) -> bool:
	var temp: String=target+".tmp"
	if config.save(temp)!=OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
		return false
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(target))!=OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
		return false
	return true
