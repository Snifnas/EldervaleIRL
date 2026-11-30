extends RefCounted
# Windows DPAPI, current OS user. No password, plaintext file or token in argv.
# A short-lived process environment variable is cleared immediately after the synchronous call.
const PATH = "user://remembered-session.dpapi"
static func supported() -> bool:
	return OS.get_name()=="Windows" and FileAccess.file_exists(OS.get_environment("SystemRoot").path_join("System32/WindowsPowerShell/v1.0/powershell.exe"))

static func exists() -> bool:
	return FileAccess.file_exists(PATH)

static func erase() -> void:
	if exists():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))

static func _transform(value: String,encrypt: bool) -> String:
	if not supported() or value.is_empty() or value.contains("\n") or value.length()>16384:
		return ""
	var script: String = "$ErrorActionPreference='Stop'; $v=$env:ELDERVALE_SESSION_EPHEMERAL; Remove-Item Env:ELDERVALE_SESSION_EPHEMERAL -ErrorAction SilentlyContinue; "
	if encrypt:
		script += "$s=ConvertTo-SecureString -String $v -AsPlainText -Force; [Console]::WriteLine((ConvertFrom-SecureString -SecureString $s))"
	else:
		script += "$s=ConvertTo-SecureString -String $v; $p=[Runtime.InteropServices.Marshal]::SecureStringToBSTR($s); try {[Console]::WriteLine([Runtime.InteropServices.Marshal]::PtrToStringBSTR($p))} finally {[Runtime.InteropServices.Marshal]::ZeroFreeBSTR($p)}"
	var exe: String = OS.get_environment("SystemRoot").path_join("System32/WindowsPowerShell/v1.0/powershell.exe")
	var output: Array = []
	OS.set_environment("ELDERVALE_SESSION_EPHEMERAL",value)
	var code: int = OS.execute(exe,PackedStringArray(["-NoLogo","-NoProfile","-NonInteractive","-Command",script]),output,false,false)
	OS.unset_environment("ELDERVALE_SESSION_EPHEMERAL")
	if code!=0 or output.is_empty(): return ""
	var result: String = str(output[0]).strip_edges()
	return result if result.length()<=32768 else ""

static func save_token(value: String) -> bool:
	var encrypted: String = _transform(value,true)
	if encrypted.is_empty(): return false
	var f := FileAccess.open(PATH,FileAccess.WRITE)
	if f==null: return false
	f.store_string(encrypted)
	f.close()
	return true

static func load_token() -> String:
	if not supported() or not exists(): return ""
	var f := FileAccess.open(PATH,FileAccess.READ)
	if f==null or f.get_length()>32768: return ""
	var encrypted: String = f.get_as_text().strip_edges()
	f.close()
	return _transform(encrypted,false)
