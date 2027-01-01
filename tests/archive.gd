extends SceneTree
const KB = preload("res://atlas/knowledge.gd")
const Archive = preload("res://atlas/science_archive.gd")
const FIXTURE := "user://archive-test.dat"
var failures := 0
var checks := 0

func check(value: bool, label: String) -> void:
    checks += 1
    if not value:
        failures += 1
        printerr("FAIL ",label)

func save(data: Dictionary, corrupt := false) -> void:
    var f := FileAccess.open(FIXTURE,FileAccess.WRITE)
    var raw := JSON.stringify(data)
    f.store_line("invalid" if corrupt else raw.sha256_text())
    f.store_string(raw)
    f.close()

func _init() -> void:
    call_deferred("run")

func run() -> void:
    var path := "universe/black-holes/anatomy/"
    var id := "n0001"
    var n := {"path":path,"title":"Black holes · Event horizon","id":id,
        "text":"An event horizon is a boundary. Light cannot escape from inside that boundary.","v":""}
    var data := {"version":1,"model":"all-minilm","notes":[n],
        "built":"2026-01-02","pages":{path:{"checked":"2026-01-02","published":"2025-07-12"}}}
    var recovery := KB.new()
    check(recovery.archive.load_file(Archive.STARTER),"fallback checksum")
    var offline := recovery.search("What is an event horizon?","earth")
    check(offline.size()>0 and offline[0].has("starter"),"fallback stays separate from NASA excerpts")
    check(recovery.archive.notes.size()==29 and recovery.archive.vectors.size()==29,"fallback vectors")
    check("offline summaries" in recovery.archive.status,"report offline coverage")
    var kb := KB.new()
    save(data,true)
    check(not kb.archive.load_file(FIXTURE),"fingerprint mismatch")
    check(not kb.search("Saturn rings","").is_empty(),"curated fallback")
    n.path = "https://example.com/"
    save(data)
    check(not kb.archive.load_file(FIXTURE),"reject off-site source")
    n.path = path
    data.notes.append(n)
    save(data)
    check(not kb.archive.load_file(FIXTURE),"reject duplicate ID")
    data.notes.pop_back()
    save(data)
    check(kb.archive.load_file(FIXTURE),"valid archive loads")
    check(kb.source_url(id)=="https://science.nasa.gov/"+path,"source URL comes from validated record")
    var hits := kb.search("What is an event horizon?","saturn")
    check(hits.size()==1 and hits[0].id==id and hits[0].published=="2025-07-12","unseen query with source")
    check(kb.search("What is the GDP of Mars?","saturn").is_empty(),"unsupported topic")
    var app = load("res://observatory.tscn").instantiate()
    root.add_child(app)
    await process_frame
    var c = app.atlas_console
    c.model.library = kb
    c.open()
    c.submit("library")
    check("1 passages" in c.history.get_parsed_text(),"archive status")
    c.submit("What is an event horizon?")
    check("NASA EXCERPT" in c.history.get_parsed_text() and "Checked 2026-01-02" in c.history.get_parsed_text(),"answer with check date")
    check(not app.travel.is_traveling() and c.model.request==null,"offline read only")
    var before: int = c.history.get_parsed_text().length()
    c._source("note:"+id)
    check("An event horizon" in c.history.get_parsed_text().substr(before),"read note")
    c.submit("Where am I?")
    check("Target" in c.history.get_parsed_text(),"simulation still owns status")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(FIXTURE))
    print(checks," archive checks, ",failures," failures")
    quit(1 if failures else 0)
