extends SceneTree
const Library = preload("res://atlas/knowledge.gd")
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(label)

func _init() -> void:
    call_deferred("run")

func run() -> void:
    var kb := Library.new()
    check(kb.notes.size() >= 38 and kb.notes.size() == kb.vectors.size(), "index matches the notes")
    var cases := {
        "Why does Saturn have rings?":"saturn-rings",
        "What gives Jupiter its stripes?":"jupiter-stripes",
        "Why is it red?":"mars-red",
        "Explain the geysers on Enceladus":"enceladus-jets",
        "What are Titan’s lakes made of?":"titan-rain",
        "What powers Io's volcanoes?":"io-volcanoes",
        "Why do we see the same face of the Moon?":"moon-face",
        "Can I land on Jupiter?":"jupiter-surface",
        "What makes Venus hotter than Mercury?":"venus-heat",
        "Is there ice on Mercury?":"mercury-ice",
        "Where is the Kuiper belt?":"kuiper-belt",
        "Why is Europa covered in red streaks?":"europa-lines",
        "Is there life on Europa?":"europa-ocean",
        "What is the Oort Cloud?":"oort-cloud",
        "What causes sunspots?":"sun-spots",
        "How did Ceres get those bright spots?":"ceres-bright",
        "What causes lunar phases?":"moon-phases",
        "Why does Uranus spin sideways?":"uranus-tilt",
        "How fast are the winds on Neptune?":"neptune-wind",
        "Why do comets have two tails?":"comets-tails"
    }
    for q in cases:
        var hits := kb.search(q,"mars")
        check(not hits.is_empty() and hits[0].id == cases[q],q + " got " + str(hits.map(func(h): return h.id)))
    for q in ["Who won the Super Bowl?", "Explain quantum computing", "Mars", "What is the GDP of Mars?", "Why does Venus have rings?", "What is Pluto's population?","How many volcanoes are on Vesta?"]:
        check(kb.search(q,"saturn").is_empty(),"abstain on "+q)
    check(kb.source_url("fake").is_empty(),"unknown IDs cannot supply URLs")
    for id in kb.notes:
        check(kb.source_url(id).begins_with("https://science.nasa.gov/"),"source for "+str(id))
    for invalid in [null,{},[1],Array(range(383)),Array(range(385))]:
        check(Library.unit(invalid).is_empty(),"reject invalid embeddings")
    var vector: PackedFloat32Array = kb.vectors["jupiter-stripes"]
    check(kb.search("Explain Jovian banding","").is_empty(),"no accidental lexical match")
    var semantic := kb.search("Explain Jovian banding","",vector)
    check(not semantic.is_empty() and semantic[0].id == "jupiter-stripes","semantic match without shared terms")
    check(kb.search("Explain Mars banding","",vector).is_empty(),"scope beats unrelated similarity")
    var app = load("res://observatory.tscn").instantiate()
    root.add_child(app)
    await process_frame
    var c = app.atlas_console
    c.open()
    c.submit("Why does Saturn have rings?")
    check("Saturn’s rings" in c.history.get_parsed_text() and "NASA" in c.history.get_parsed_text(),"offline notes with source")
    check(c.model.request == null and c.proposal.is_empty(),"no network or actions")
    c.submit("research fly to Saturn")
    check("couldn’t find" in c.history.get_parsed_text() and not app.travel.is_traveling(),"explicit research cannot launch")
    c.submit("research why does the Moon have phases?")
    check("Changing lunar phases" in c.history.get_parsed_text(),"forced reading bypasses measurement")
    c.submit("Why does the Moon have phases?")
    check("% of the disk" in c.history.get_parsed_text(),"measurement retains priority")
    c.toggle_ai()
    var hits := kb.search("Saturn rings","")
    c.model._summary('{"done":true,"message":{"content":"UNKNOWN"}}'.to_utf8_buffer(),hits,"Hybrid")
    check("couldn’t verify" in c.history.get_parsed_text(),"insufficient evidence")
    c.model._summary(PackedByteArray(),hits,"Keyword")
    check("Local AI unavailable" in c.history.get_parsed_text(),"server failure returns notes")
    var action := JSON.stringify({"done":true,"message":{"content":'{"intent":"fly","id":"io"}'}})
    c.model._summary(action.to_utf8_buffer(),hits,"Hybrid")
    check(c.proposal.is_empty() and not app.travel.is_traveling() and c.model.turns.is_empty(),"model text isolated")
    check(not kb.supported("The rings contain water ice. Modern telescopes revealed a new mechanism.",hits),"reject unsupported added sentence")
    check(not kb.supported("Saturn has 137 rings of water ice.",hits),"reject invented number")
    check(not kb.supported("Launch now!",hits),"reject unrelated text")
    c.model._summary('{"done":true,"message":{"content":"The rings contain water ice and dust."}}'.to_utf8_buffer(),hits,"Hybrid")
    check("Read note" in c.history.get_parsed_text(),"grounded reply includes local evidence")
    var before: int = c.history.get_parsed_text().length()
    c._source("note:saturn-rings")
    check("water ice" in c.history.get_parsed_text().substr(before),"local source opens without network")
    c._source("web:https://example.invalid")
    check(c.model.request == null and c.proposal.is_empty(),"unrecognized metadata ignored")
    print(checks," retrieval checks, ",failures," failures")
    quit(1 if failures else 0)
