extends SceneTree
## On-demand checks against the imported dataset. May flag upstream changes.
const KB = preload("res://atlas/knowledge.gd")
const QUESTIONS := {
    "What is an event horizon?":"event horizon",
    "What is dark matter?":"dark matter",
    "What is a neutron star?":"neutron star",
    "What are gravitational waves?":"gravitational waves",
    "What is a spiral galaxy?":"spiral galax",
    "What is a light year?":"light-year",
    "What is a habitable zone?":"habitable zone",
    "What are white dwarfs?":"white dwarf",
    "What is a transit?":"transit",
    "What is Voyager 1?":"voyager 1",
    "What is the big bang?":"big bang",
    "What is a solar flare?":"solar storms",
    "What is Kepler?":"kepler / k2",
    "How did the Moon form?":"moon formation",
    "How is a star born?":"stars born",
    "What causes auroras?":"aurora",
    "What is a supernova?":"supernova",
    "Why is the universe expanding?":"dark energy"
}

func _init() -> void:
    var db := KB.new(true)
    print(db.archive.status)
    var found := 0
    for question in QUESTIONS:
        var hits := db.search(question,"earth")
        var label := str(hits[0].title) if hits else "(no match)"
        if QUESTIONS[question] in label.to_lower() and hits[0].has("checked"):
            found += 1
        else:
            print("Review: ",question," -> ",label)
    print(found,"/",QUESTIONS.size()," first results have the expected topic. This checks titles only.")
    quit(0 if found == QUESTIONS.size() else 1)
