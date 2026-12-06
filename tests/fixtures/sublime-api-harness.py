"""Runs table_view.py against a stand-in for Sublime's API. argv[1]: the plugin."""
import importlib.util
import sys
import types

# The plugin's folder is linked into Sublime Text's Packages: leave no
# __pycache__ beside it.
sys.dont_write_bytecode = True

timeouts = []

class Region:
    def __init__(self, a, b=None):
        self.a, self.b = a, a if b is None else b

sublime = types.ModuleType("sublime")
sublime.Region = Region
sublime.set_timeout = lambda fn, delay=0: timeouts.append(fn)
sublime_plugin = types.ModuleType("sublime_plugin")

class TextCommand:
    def __init__(self, view):
        self.view = view

class EventListener:
    pass

sublime_plugin.TextCommand = TextCommand
sublime_plugin.EventListener = EventListener
sys.modules["sublime"] = sublime
sys.modules["sublime_plugin"] = sublime_plugin

class Settings(dict):
    def set(self, key, value):
        self[key] = value

class Sheet:
    def __init__(self, transient=False, semi=False):
        self._t, self._s = transient, semi
    def is_transient(self):
        return self._t
    def is_semi_transient(self):
        return self._s

class Sel:
    def __init__(self):
        self.regions = []
    def clear(self):
        self.regions = []
    def add(self, region):
        self.regions.append(region)

class View:
    count = 0
    def __init__(self, window, scope, path=None, text="", settings=None, sheet=None):
        View.count += 1
        self._id, self._window, self._scope, self._path, self.text = View.count, window, scope, path, text
        self._settings = Settings(settings or {})
        self._sheet = sheet or Sheet()
        self.status, self.commands, self.title = {}, [], None
        self.scratch = self.read_only = False
        self._sel = Sel()
        window._views.append(self)
    def id(self): return self._id
    def window(self): return self._window
    def is_valid(self): return self in self._window._views
    def match_selector(self, point, selector): return self._scope.startswith(selector)
    def settings(self): return self._settings
    def file_name(self): return self._path
    def name(self): return self.title
    def size(self): return len(self.text)
    def substr(self, region): return self.text[region.a:region.b]
    def set_status(self, key, value): self.status[key] = value
    def sheet(self): return self._sheet
    def set_name(self, name): self.title = name
    def set_scratch(self, value): self.scratch = value
    def set_read_only(self, value): self.read_only = value
    def sel(self): return self._sel
    def show(self, point): pass
    def close(self): self._window._views.remove(self)
    def run_command(self, name, args=None):
        self.commands.append(name)
        if name == "append":
            self.text += args["characters"]

class Window:
    def __init__(self):
        self._views = []
    def views(self): return list(self._views)
    def new_file(self, syntax=None):
        return View(self, "text.csv.rbcstn44", settings={"syntax": syntax})

spec = importlib.util.spec_from_file_location("table_view", sys.argv[1])
plugin = importlib.util.module_from_spec(spec)
spec.loader.exec_module(plugin)

def run_timeouts():
    while timeouts:
        timeouts.pop(0)()

def tables(window):
    return [v for v in window.views() if v.settings().get(plugin.TABLE_FLAG)]

results = []
def check(label, ok):
    results.append(("ok" if ok else "FAIL") + " " + label)

listener = plugin.CsvTableViewListener()
ON = {"syntax": "CSV (Rainbow)", "table_view_on_open": True}
TEXT = "id,name  ,note \n1,a\tb,   \n2,c,no newline at the end"

# A CSV that was really opened, with the setting on
w = Window()
src = View(w, "text.csv.rbcstn44", "/data/sales.csv", TEXT, ON)
listener.on_load(src)
check("the file's status bar says how to get the table", src.status.get(plugin.STATUS_KEY) == "Table view: ⌘⇧V")
check("the table is not made inside the load event", tables(w) == [])
run_timeouts()
t = tables(w)
check("a file opened with the setting on gets one table", len(t) == 1)
table = t[0]
check("the table is named after the file", table.title == "Table: sales.csv")
check("it holds the file's text", table.text == TEXT)
check("the copy is aligned, not the file", "align" in table.commands and src.commands == [])
check("the file's own text is untouched", src.text == TEXT)
check("the table is a scratch view and read-only", table.scratch and table.read_only)
check("the table has the file's syntax", table.settings().get("syntax") == "CSV (Rainbow)")
check("the table says it is a copy", "read-only copy" in table.status.get(plugin.STATUS_KEY, ""))

# The table itself is never taken for a data file
listener.on_load(table)
listener.on_activated(table)
run_timeouts()
check("loading or focusing the table makes no table of the table", len(tables(w)) == 1)
check("the command is disabled inside the table", plugin.CsvTableViewCommand(table).is_enabled() is False)
check("and enabled in the file", plugin.CsvTableViewCommand(src).is_enabled() is True)

# Loading the same file again, and asking again
listener.on_load(src)
run_timeouts()
check("a reload does not add a second table", len(tables(w)) == 1)
src.text = TEXT + "\n3,d,added"
plugin.CsvTableViewCommand(src).run(None)
t = tables(w)
check("running the command again replaces the table", len(t) == 1 and t[0] is not table)
check("with one made from the file as it is now", t[0].text == src.text)

def opened(scope="text.csv.rbcsmn9", settings=ON, text=TEXT, sheet=None):
    win = Window()
    view = View(win, scope, "/data/x.tsv", text, settings, sheet)
    listener.on_load(view)
    run_timeouts()
    return view, tables(win)

view, t = opened()
check("a TSV gets its table too", len(t) == 1)
view, t = opened(settings={"syntax": "CSV (Rainbow)"})
check("with the setting off no table opens", t == [])
check("but the hint is still shown", view.status.get(plugin.STATUS_KEY) == "Table view: ⌘⇧V")
view, t = opened(settings=dict(ON, table_view_on_open_max_size=10))
check("a file above the size limit is left as text", t == [])
view, t = opened(sheet=Sheet(transient=True))
check("a Goto Anything preview opens no table", t == [])
view, t = opened(sheet=Sheet(semi=True))
check("nor does a single-click preview from the side bar", t == [])
view, t = opened(scope="source.python")
check("a file that is not CSV or TSV gets no table", t == [])
check("and no hint", plugin.STATUS_KEY not in view.status)
win = Window()
view = View(win, "text.csv.rbcstn44", "/data/y.csv", TEXT, ON)
listener.on_activated(view)
check("focusing a data file shows the hint", view.status.get(plugin.STATUS_KEY) == "Table view: ⌘⇧V")
listener.on_load(view)
view.close()
run_timeouts()
check("a file closed before its table was made gets none", tables(win) == [])

print("\n".join(results))
sys.exit(1 if any(r.startswith("FAIL") for r in results) else 0)
