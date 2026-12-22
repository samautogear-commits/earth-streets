extends "res://../show28.gd"
# Asks the real GitHub release, downloads its installer the way the game does, compares fingerprints. Starts nothing.
func run():
	town=load("res://town.tscn").instantiate()
	town.savefile="user://claude-qa-github-city-qa.bin"
	root.add_child(town)
	await process_frame
	town.checking=true
	town.muted=true
	var u=town.updater
	u.check(false)
	await until(20,func(): return u.state in ["current","ready","failed"])
	ok("asks GitHub",u.state=="current" and u.latest=="v"+u.VERSION and u.newer(u.latest,"2028.1"),u.state+" "+u.latest+"  "+town.message)
	ok("link accepted",u.trusted(u.link) and u.digest.length()==64)
	var r=HTTPRequest.new()
	town.add_child(r)
	var path=ProjectSettings.globalize_path("user://claude-qa-download.bin")
	r.download_file=path
	r.use_threads=true
	r.download_chunk_size=1<<18
	r.request(u.link,PackedStringArray(["User-Agent: EarthStreets"]))
	var got=await r.request_completed
	ok("download matches",got[0]==0 and got[1]==200 and FileAccess.get_sha256(path)==u.digest,"%d bytes"%u.size)
	DirAccess.remove_absolute(path)
	town.finish()
