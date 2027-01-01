extends RefCounted
## Optional local science archive. No HTTP or app actions.
const FILE := "res://assets/nasa/atlas_library.dat"
const STARTER := "res://assets/nasa/atlas_starter.dat"
var notes := {}
var vectors := {}
var topics := {}
var leads := {}
var headings := {}
var counts := {}
var frequency := {}
var lengths := {}
var pages := {}
var average := 0.0
var built := ""
var status := "No imported articles. Run python tools/atlas_import.py in your project folder."
var tokenizer := RegEx.new()

func _init() -> void:
    tokenizer.compile("[a-z0-9]+")

func load_file(file := FILE) -> bool:
    if not FileAccess.file_exists(file): return false
    status = "The local index could not be read. Run the importer again."
    var f := FileAccess.open(file,FileAccess.READ)
    if not f or f.get_length() > 12000000 or f.get_length() < 67: return false
    var fingerprint := f.get_line()
    var raw := f.get_buffer(f.get_length()-f.get_position()).get_string_from_utf8()
    if fingerprint != raw.sha256_text(): return false
    var json := JSON.new()
    if json.parse(raw) != OK or not json.data is Dictionary: return false
    var data: Dictionary = json.data
    if data.get("version") != 1 or data.get("model") != "all-minilm": return false
    if not data.get("pages") is Dictionary or not data.get("notes") is Array: return false
    if data.notes.is_empty() or data.notes.size()>2400: return false
    var path_regex := RegEx.new()
    path_regex.compile("^(?:[a-z0-9-]+/)+$")
    var seen := {}
    for n in data.notes:
        if not n is Dictionary: return false
        for key in ["id","title","text","path","v"]:
            if not n.get(key) is String: return false
        if n.id in seen or not n.id.begins_with("n") or ":" in n.id: return false
        if n.text.length()>750 or n.text.is_empty() or n.title.length()>180: return false
        if not path_regex.search(n.path) or not data.pages.get(n.path) is Dictionary: return false
        seen[n.id] = true
    pages = data.pages
    built = str(data.get("built","")).left(10)
    var sections := {}
    for n in data.notes:
        var id := str(n.id)
        var meta: Dictionary = pages[n.path]
        var encoded := str(n.v)
        if encoded.length()==2048:
            var bytes := Marshalls.base64_to_raw(encoded)
            if bytes.size()==1536: vectors[id] = bytes.to_float32_array()
        n.erase("v")
        if file == STARTER: n["starter"] = true
        n["checked"] = str(meta.get("checked","")).left(10)
        n["published"] = str(meta.get("published","")).left(10)
        n["modified"] = str(meta.get("modified","")).left(10)
        notes[id] = n
        var title := terms(n.title)
        var tf := {}
        var body := terms(n.text)
        for word in body: tf[word] = int(tf.get(word,0))+1
        for word in title:
            if word not in tf: tf[word] = 0
        topics[id] = title
        if not sections.has(n.title): leads[id] = true
        sections[n.title] = true
        var label: String = n.title.get_slice(" · ",1) if " · " in n.title else n.title
        var heading := []
        for word in terms(label):
            if word not in ["a","an","the","is","are","what","how","do","does","did","can","why","of","s","and"]:
                heading.append(word)
        headings[id] = heading
        counts[id] = tf
        lengths[id] = body.size()
        average += body.size()
        for word in tf: frequency[word] = int(frequency.get(word,0))+1
    average = maxf(1.0,average / notes.size())
    status = "%d passages from %d NASA pages  ·  %d vectors\nIndex built %s UTC. Article dates appear below each result." % [notes.size(),pages.size(),vectors.size(),built]
    if file == STARTER:
        status = "%d offline summaries based on %d NASA pages. Full import unavailable. Run python tools/atlas_import.py and restart." % [notes.size(),pages.size()]
    return true

func terms(text: String) -> Array[String]:
    var words: Array[String] = []
    for m in tokenizer.search_all(text.to_lower()):
        var w := m.get_string()
        if w.length()>4 and w.ends_with("ies"): w = w.left(-3)+"y"
        elif w.length()>3 and w.ends_with("s") and not w.ends_with("ss"): w = w.left(-1)
        words.append(w)
    return words

func search(query: String, keywords: Dictionary, scope: Dictionary, vector: PackedFloat32Array) -> Array[Dictionary]:
    var hits: Array[Dictionary] = []
    if notes.is_empty() or keywords.is_empty(): return hits
    var words := {}
    for term in keywords:
        if term in ["give","tell","describe","explain","work","actually","really","happen","please","information"]: continue
        var stem := str(term)
        if stem.ends_with("ie") and stem.length()>3: stem = stem.left(-2)+"y"
        words[stem] = true
    if words.is_empty(): return hits
    var names := terms(" ".join(scope.keys()))
    var concept := words.keys()
    var phrase := " ".join(concept)
    var defining := query.begins_with("what is") or query.begins_with("what are")
    var scored: Array[Dictionary] = []
    for id in notes:
        var tf: Dictionary = counts[id]
        if not names.is_empty():
            var found := false
            for name in names:
                if name in tf or name in str(notes[id].path).split("/"):
                    found = true
                    break
            if not found: continue
        var score := 0.0
        var overlap := 0
        var title_hits := 0
        var body_hits := 0
        for w in words:
            if w not in tf: continue
            overlap += 1
            var count := float(tf[w])
            if count>0: body_hits += 1
            if w in topics[id]:
                title_hits += 1
                count += 0.8
            var weight := log((notes.size()+1.0)/(float(frequency[w])+0.5))
            score += weight * count * 2.2 / (count + 1.2*(0.25+0.75*float(lengths[id])/average))
        var cosine := 0.0
        if vector.size()==384 and vectors.has(id):
            var v: PackedFloat32Array = vectors[id]
            for i in 384: cosine += v[i]*vector[i]
            if not is_finite(cosine) or cosine>1.001: continue
        if cosine<0.61 and (overlap*2<=words.size() or (body_hits==0 and title_hits<words.size())): continue
        if overlap==0 and cosine<0.68: continue
        if words.size()==1 and title_hits==0 and cosine<0.52 and tf.get(concept[0],0)<2: continue
        var heading: Array = headings[id]
        for w in words:
            if w in heading: score += 1.8
        if heading == concept or (names.size()==1 and heading==Array(names)+concept):
            score += 7.0
        if id in leads:
            score += 2.3
            if defining and "overview" in heading: score += 3.0
        if title_hits==words.size() and ("/"+phrase.replace(" ","-")+"/") in ("/"+str(notes[id].path)):
            score += 3.0
        if concept.size()>1 and body_hits==concept.size():
            if phrase in str(notes[id].text).to_lower(): score += 2.5
        score += 1.3*title_hits + 1.1*body_hits + 16.0*cosine
        if not names.is_empty():
            for name in names:
                if name in topics[id]: score += 3.0
        if query.rstrip("?.!") in str(notes[id].title).to_lower(): score += 5.0
        if body_hits == words.size() and title_hits == words.size(): score += 1.8
        scored.append({"id":id,"score":score})
    scored.sort_custom(func(a,b): return a.score>b.score)
    for row in scored:
        if hits.size()==2 or row.score<scored[0].score*0.87: break
        var note: Dictionary = notes[row.id]
        if not hits.is_empty() and hits[0].title==note.title: continue
        hits.append(note)
    return hits
