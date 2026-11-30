extends RefCounted
# Windows DPAPI, current OS user. No password, plaintext file or token in argv.
# A short-lived process environment variable is cleared immediately after the synchronous call.
const PATH = "user://remembered-session.dpapi"
const TEMP = "user://remembered-session.dpapi.tmp"
static func supported() -> bool:
	return OS.get_name()=="Windows" and FileAccess.file_exists(OS.get_environment("SystemRoot").path_join("System32/WindowsPowerShell/v1.0/powershell.exe"))

static func exists() -> bool:
	return FileAccess.file_exists(PATH)

static func erase() -> bool:
	for file in [PATH,TEMP]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	return not FileAccess.file_exists(PATH) and not FileAccess.file_exists(TEMP)

static func _transform(value: String,encrypt: bool) -> String:
	if not supported() or value.is_empty() or value.contains("\n") or value.length()>16384:
		return ""
	var script: String = "$ErrorActionPreference='Stop'; $ProgressPreference='SilentlyContinue'; $v=$env:ELDERVALE_SESSION_EPHEMERAL; Remove-Item Env:ELDERVALE_SESSION_EPHEMERAL -ErrorAction SilentlyContinue; if ([string]::IsNullOrEmpty($v)) {exit 12}; Add-Type -AssemblyName System.Security; "
	if encrypt:
		script += "$b=[Text.Encoding]::UTF8.GetBytes($v); $o=[Security.Cryptography.ProtectedData]::Protect($b,$null,[Security.Cryptography.DataProtectionScope]::CurrentUser); Write-Output ([Convert]::ToBase64String($o))"
	else:
		script += "$b=[Convert]::FromBase64String($v); $o=[Security.Cryptography.ProtectedData]::Unprotect($b,$null,[Security.Cryptography.DataProtectionScope]::CurrentUser); Write-Output ([Text.Encoding]::UTF8.GetString($o))"
	var exe: String = OS.get_environment("SystemRoot").path_join("System32/WindowsPowerShell/v1.0/powershell.exe")
	var output: Array = []
	var encoded: String = Marshalls.raw_to_base64(script.to_utf16_buffer())
	OS.set_environment("ELDERVALE_SESSION_EPHEMERAL",value)
	var code: int = OS.execute(exe,PackedStringArray(["-NoLogo","-NoProfile","-NonInteractive","-EncodedCommand",encoded]),output,false,false)
	OS.unset_environment("ELDERVALE_SESSION_EPHEMERAL")
	if code!=0 or output.is_empty():
		push_warning("Windows secure storage subprocess unavailable (code "+str(code)+")")
		return ""
	var result: String = str(output[0]).strip_edges()
	if result.is_empty(): push_warning("Windows secure storage returned no output")
	return result if result.length()<=32768 else ""

static func save_token(value: String) -> bool:
	var encrypted: String = _transform(value,true)
	if encrypted.is_empty(): return false
	# Stage encrypted bytes, then replace in the same directory.
	var f:=FileAccess.open(TEMP,FileAccess.WRITE)
	if f==null: return false
	f.store_string(encrypted)
	f.flush()
	var ok: bool=f.get_error()==OK
	f.close()
	if ok: ok=DirAccess.rename_absolute(ProjectSettings.globalize_path(TEMP),ProjectSettings.globalize_path(PATH))==OK
	if not ok and FileAccess.file_exists(TEMP): DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP))
	return ok

static func load_token() -> String:
	if not supported() or not exists(): return ""
	var f := FileAccess.open(PATH,FileAccess.READ)
	if f==null or f.get_length()>32768: return ""
	var encrypted: String = f.get_as_text().strip_edges()
	f.close()
	return _transform(encrypted,false)
