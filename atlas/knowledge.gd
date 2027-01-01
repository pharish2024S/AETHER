extends RefCounted
## Local retrieval over curated science notes. No simulation or action APIs.
const FILE := "res://assets/nasa/knowledge.json"
const INDEX := "res://assets/nasa/knowledge_vectors.json"
const MODEL := "all-minilm"
const Catalog = preload("res://world/celestial_catalog.gd")
const STOP := "a an the and or to its it their they this that those there we i you of in on at from by about with for as have has had do does did is are be was were would will could can why what which who how much many where when explain tell me give my more please get got so than look looks like makes make causes cause"
var notes := {}
var vectors := {}
var subjects := {}
var counts := {}
var frequency := {}
var lengths := {}
var average := 0.0
var tokenizer := RegEx.new()

var archive := preload("res://atlas/science_archive.gd").new()

func _init(imported := false) -> void:
    if imported and not archive.load_file():
        archive.load_file(archive.STARTER)
    tokenizer.compile("[a-z0-9]+")
    var raw := FileAccess.get_file_as_string(FILE).replace("\r\n","\n")
    var parsed := JSON.new()
    if parsed.parse(raw) != OK or not parsed.data is Array: return
    for n in parsed.data:
        if not n is Dictionary: continue
        if not valid(n) or notes.has(n.id): continue
        var id := str(n.id)
        notes[id] = n
        subjects[n.subject] = true
        var terms := tokens(n.title + " " + n.tags + " " + n.text)
        var tf := {}
        for word in terms: tf[word] = int(tf.get(word,0)) + 1
        for word in tf: frequency[word] = int(frequency.get(word,0)) + 1
        counts[id] = tf
        lengths[id] = terms.size()
        average += terms.size()
    average /= maxi(notes.size(),1)
    if not FileAccess.file_exists(INDEX): return
    if parsed.parse(FileAccess.get_file_as_string(INDEX)) != OK or not parsed.data is Dictionary: return
    var index: Dictionary = parsed.data
    if index.get("model") != MODEL or index.get("digest") != raw.sha256_text(): return
    var rows: Variant = index.get("rows")
    if not rows is Dictionary: return
    for id in notes:
        var vector := unit(rows.get(id))
        if vector.is_empty():
            vectors.clear()
            return
        vectors[id] = vector

static func valid(n: Dictionary) -> bool:
    for key in ["subject","title","text","path","id","tags"]:
        if not n.get(key) is String or str(n[key]).strip_edges().is_empty(): return false
    for c in str(n.path):
        if c not in "abcdefghijklmnopqrstuvwxyz0123456789-/": return false
    return not n.path.begins_with("/")

func source_url(id: String) -> String:
    if archive.notes.has(id): return "https://science.nasa.gov/" + str(archive.notes[id].path)
    if not notes.has(id): return ""
    return "https://science.nasa.gov/" + str(notes[id].path)

static func unit(values: Variant) -> PackedFloat32Array:
    if not values is Array or values.size() != 384: return []
    var norm := 0.0
    for v in values:
        if typeof(v) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(v)): return []
        norm += float(v)*float(v)
    if norm <= 0 or not is_finite(norm): return []
    var out := PackedFloat32Array()
    var scale := 1.0 / sqrt(norm)
    for v in values: out.append(float(v)*scale)
    return out

func tokens(s: String) -> Array[String]:
    var result: Array[String] = []
    for m in tokenizer.search_all(s.to_lower()):
        var w := m.get_string()
        if w == "s" or (" "+w+" ") in (" "+STOP+" "): continue
        if w.length() > 3 and w.ends_with("s") and not w.ends_with("ss"): w = w.left(-1)
        result.append(w)
    return result

# Conservative drift check. Vocabulary overlap cannot prove factual entailment.
func supported(answer: String, hits: Array[Dictionary]) -> bool:
    if answer.is_empty() or answer.length() > 580 or "://" in answer or "{" in answer: return false
    var vocabulary := {}
    for note in hits:
        for word in tokens(note.text): vocabulary[word] = true
    var checked := 0
    for sentence in answer.replace("\n",".").replace("!",".").replace("?",".").split(".",false):
        var words := tokens(sentence)
        if words.is_empty(): continue
        var shared := 0
        for word in words:
            if vocabulary.has(word): shared += 1
            elif word.is_valid_int(): return false
        if shared < 2 or shared*5 < words.size()*3: return false
        checked += 1
    return checked > 0 and checked <= 2

func search(question: String, current: String, vector := PackedFloat32Array()) -> Array[Dictionary]:
    var words := tokens(question)
    var scope := {}
    var terms := {}
    var contextual := false
    for m in tokenizer.search_all(question.to_lower()):
        var w := m.get_string()
        if w in ["it","its","this","here","their"]: contextual = true
        if w in subjects or w in Catalog.BODIES: scope[w] = true
    if scope.size() > 1: scope.erase("moon")
    if scope.is_empty() and contextual and current != "": scope[current] = true
    var names := tokens(" ".join(scope.keys()))
    for w in words:
        if w not in names: terms[w] = true
    var ranked: Array[Dictionary] = []
    if terms.is_empty(): return ranked
    for id in notes:
        var note: Dictionary = notes[id]
        if not scope.is_empty() and note.subject not in scope: continue
        # BM25 with length normalization, plus optional local cosine similarity.
        var score := 0.0
        var matched := 0
        for w in terms:
            var tf := float(counts[id].get(w,0))
            if tf == 0: continue
            var idf := log(1.0 + (notes.size()-float(frequency[w])+0.5)/(float(frequency[w])+0.5))
            score += idf * tf * 2.2 / (tf + 1.2*(0.25 + 0.75*float(lengths[id])/average))
            matched += 1
        var cosine := 0.0
        if vector.size() == 384 and vectors.has(id):
            var data: PackedFloat32Array = vectors[id]
            for i in vector.size(): cosine += vector[i]*data[i]
        # A body name alone can produce high similarity for unrelated questions.
        if matched == 0 and cosine < 0.60: continue
        if matched*3 < terms.size() and cosine < 0.48: continue
        if matched == 1 and score < 1.45 and cosine < 0.60: continue
        ranked.append({"id":id,"score":score + cosine*6.0})
    ranked.sort_custom(func(a,b): return a.score > b.score)
    var hits: Array[Dictionary] = []
    for row in ranked:
        if hits.size() == 2 or row.score < ranked[0].score * 0.82: break
        hits.append(notes[row.id])
    if archive.notes.is_empty(): return hits
    # Keep short, on-topic explanations for named bodies. Let more specific
    # questions and broad topics reach the larger, independently ranked archive.
    if not hits.is_empty() and not scope.is_empty():
        var known: Dictionary = counts[hits[0].id]
        var coverage := 0
        for word in terms:
            if word in known: coverage += 1
        if coverage>0 and coverage*2>=terms.size(): return hits
    var extra := archive.search(question.to_lower(),terms,scope,vector)
    return extra if not extra.is_empty() else hits
