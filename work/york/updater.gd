extends Node
# Checks GitHub for a newer release, downloads its installer, verifies it, and starts it.
# Nothing is sent except the ordinary web request. Nothing is installed until the player asks.
const VERSION="2028.6"
const REPO="samautogear-commits/earth-streets"
const FILE="Earth-Streets-Setup.exe"
var town
# idle, checking, current, ready, loading, starting, failed
var state="idle"
var latest=""
var link=""
var digest=""
var size=0
var request
var told=false
var after=false
func setup(owner): town=owner
func numbers(v):
	var out=[]
	for part in v.trim_prefix("v").split("."): out.append(int(part) if part.is_valid_int() else 0)
	return out
func newer(a,b):
	a=numbers(a)
	b=numbers(b)
	for i in maxi(a.size(),b.size()):
		var x=a[i] if i<a.size() else 0
		var y=b[i] if i<b.size() else 0
		if x!=y: return x>y
	return false
func api():
	# A test copy of the game may point at a stand-in server on this PC. Finished games never do.
	if OS.is_debug_build():
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--update-test="): return a.get_slice("=",1)
	return "https://api.github.com/repos/%s/releases/latest"%REPO
func trusted(url): return url.begins_with("https://github.com/%s/releases/download/"%REPO) or (OS.is_debug_build() and url.begins_with("http://127.0.0.1:"))
func check(quiet=true):
	if state in ["checking","loading","starting"]: return
	state="checking"
	request=HTTPRequest.new()
	add_child(request)
	request.timeout=15
	request.request_completed.connect(read_release.bind(quiet))
	if request.request(api(),PackedStringArray(["User-Agent: EarthStreets","Accept: application/vnd.github+json"]))!=OK: fail("No connection to GitHub",quiet)
func read_release(result,status,_headers,body,quiet):
	request.queue_free()
	var d=JSON.parse_string(body.get_string_from_utf8()) if result==0 and status==200 else null
	if not d is Dictionary:
		fail("Could not reach GitHub   •   Try again later",quiet)
		return
	latest=str(d.get("tag_name",""))
	link=""
	for a in d.get("assets",[]):
		if a.get("name","")==FILE:
			link=str(a.get("browser_download_url",""))
			digest=str(a.get("digest","")).trim_prefix("sha256:").to_lower()
			size=int(a.get("size",0))
	if newer(latest,VERSION) and trusted(link) and digest.length()==64:
		state="ready"
		town.note("Update %s is ready   •   Press Esc and click Update"%latest.trim_prefix("v"))
		if after: install()
	else:
		state="current"
		if not quiet: town.note("You have the newest version   •   %s"%VERSION)
	after=false
func fail(why,quiet=false):
	state="failed"
	after=false
	if not quiet: town.note(why)
func press():
	# The Update button: checks first if needed, then installs.
	match state:
		"ready": install()
		"loading","starting","checking": town.note(status())
		_:
			after=true
			town.note("Checking GitHub for an update")
			check(false)
func folder(): return ProjectSettings.globalize_path("user://update/")
func install():
	state="loading"
	DirAccess.make_dir_recursive_absolute(folder())
	request=HTTPRequest.new()
	add_child(request)
	request.download_file=folder()+FILE
	request.use_threads=true
	request.download_chunk_size=1<<18
	request.request_completed.connect(verify)
	if request.request(link,PackedStringArray(["User-Agent: EarthStreets"]))!=OK: fail("The download could not start")
	else: town.note("Downloading the update   •   You can keep playing")
func verify(result,status,_headers,_body):
	request.queue_free()
	var path=folder()+FILE
	if result!=0 or status!=200:
		fail("The download stopped   •   Try again")
		return
	# Only the exact file GitHub lists for this release is ever started.
	if FileAccess.get_sha256(path)!=digest:
		DirAccess.remove_absolute(path)
		fail("The download was damaged, so it was not installed   •   Try again")
		return
	state="starting"
	town.save_game()
	if OS.create_process(path,["/update",str(OS.get_process_id())])<0:
		fail("Windows did not start the installer")
		return
	town.finish()
func status():
	match state:
		"checking": return "Checking GitHub"
		"ready": return "Update to %s"%latest.trim_prefix("v")
		"loading":
			var got=request.get_downloaded_bytes() if is_instance_valid(request) else 0
			return "Downloading %d%%"%int(100.*got/maxf(1.,size))
		"starting": return "Starting the installer"
		"current": return "Up to date  /  %s"%VERSION
	return "Check for updates"
