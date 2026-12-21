extends SceneTree

const Scout = preload("res://atlas/scout.gd")

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var day := 0.0
    if not args.is_empty():
        day = args[0].to_float()
        if not args[0].is_valid_float() or not is_finite(day) or day < 0 or day > 100000:
            printerr("Start day must be a number from 0 to 100000.")
            quit(2)
            return
    var report := Scout.run(day)
    print("Synthetic Jovian model | scan days: ", report.days, " | matches: ", report.events.size())
    for event in report.events.slice(0, 3):
        print(event.pair, "  ", Scout.System.stamp(event.time))
    if not Scout.save(report):
        printerr("Could not save latest_scan.json")
        quit(1)
        return
    print(ProjectSettings.globalize_path("user://latest_scan.json"))
    quit()
