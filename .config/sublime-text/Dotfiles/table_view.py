import os

import sublime
import sublime_plugin


class CsvTableViewCommand(sublime_plugin.TextCommand):
    """Open an aligned, read-only copy of the current CSV/TSV in a new tab.

    Rainbow CSV's own Align pads the cells inside the file's buffer, and its
    Shrink trims every cell rather than undoing that exactly. This runs the
    same Align on a throwaway copy instead, so the file itself is never
    touched and there is nothing to undo before saving.
    """

    def is_enabled(self):
        return self.view.match_selector(0, "text.csv")

    def run(self, edit):
        source = self.view
        name = os.path.basename(source.file_name() or source.name() or "untitled")
        table = source.window().new_file(syntax=source.settings().get("syntax"))
        table.set_name("Table: " + name)
        table.set_scratch(True)
        table.run_command("append", {"characters": source.substr(sublime.Region(0, source.size()))})
        table.run_command("align")
        table.set_read_only(True)
        table.sel().clear()
        table.sel().add(sublime.Region(0))
        table.show(0)
