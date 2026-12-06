import os

import sublime
import sublime_plugin

# Settings kept on a table view: that it is one, and which view it copies.
TABLE_FLAG = "dotfiles_table_view"
TABLE_SOURCE = "dotfiles_table_source"

# Per-syntax settings (the CSV and TSV files in Packages/User): whether a
# file opens with its table, and the size above which it does not.
OPEN_SETTING = "table_view_on_open"
MAX_SIZE_SETTING = "table_view_on_open_max_size"
DEFAULT_MAX_SIZE = 5 * 1024 * 1024

STATUS_KEY = "dotfiles_table_view"
FILE_HINT = "Table view: ⌘⇧V"
TABLE_HINT = "Table view: a read-only copy, ⌘⇧V in the file makes a new one"


def is_data_file(view):
    """A CSV or TSV itself, not a table view made from one."""
    return view.match_selector(0, "text.csv") and not view.settings().get(TABLE_FLAG)


def find_table(source):
    """The table view open for this view, if there is one."""
    window = source.window()
    if window is None:
        return None
    for view in window.views():
        if view.settings().get(TABLE_SOURCE) == source.id():
            return view
    return None


def open_table(source):
    """Open an aligned, read-only copy of a CSV/TSV view in a new tab.

    Rainbow CSV's own Align pads the cells inside the file's buffer, and its
    Shrink trims every cell rather than undoing that exactly. This runs the
    same Align on a throwaway copy instead, so the file itself is never
    touched and there is nothing to undo before saving.
    """
    window = source.window()
    if window is None:
        return None
    name = os.path.basename(source.file_name() or source.name() or "untitled")
    table = window.new_file(syntax=source.settings().get("syntax"))
    # Marked before anything else, so nothing takes the copy for a data file.
    table.settings().set(TABLE_FLAG, True)
    table.settings().set(TABLE_SOURCE, source.id())
    table.set_name("Table: " + name)
    table.set_scratch(True)
    table.run_command("append", {"characters": source.substr(sublime.Region(0, source.size()))})
    table.run_command("align")
    table.set_read_only(True)
    table.sel().clear()
    table.sel().add(sublime.Region(0))
    table.show(0)
    table.set_status(STATUS_KEY, TABLE_HINT)
    return table


class CsvTableViewCommand(sublime_plugin.TextCommand):
    """Show the current CSV/TSV as a table (see open_table).

    The table is a copy and does not follow the file, so running this again
    replaces the old table with one made from the file as it is now.
    """

    def is_enabled(self):
        return is_data_file(self.view)

    def run(self, edit):
        stale = find_table(self.view)
        if stale is not None:
            stale.close()
        open_table(self.view)


class CsvTableViewListener(sublime_plugin.EventListener):
    """Says in the status bar how to get the table, and opens it with the file.

    Opening is for a file that was really opened: not the preview Goto
    Anything or a single click in the side bar shows, not a file above the
    size limit, and only where the syntax's settings ask for it.
    """

    def on_activated(self, view):
        if is_data_file(view):
            view.set_status(STATUS_KEY, FILE_HINT)

    def on_load(self, view):
        if not is_data_file(view):
            return
        view.set_status(STATUS_KEY, FILE_HINT)
        settings = view.settings()
        if not settings.get(OPEN_SETTING, False):
            return
        if view.size() > settings.get(MAX_SIZE_SETTING, DEFAULT_MAX_SIZE):
            return
        sheet = view.sheet()
        if sheet is not None and (sheet.is_transient() or sheet.is_semi_transient()):
            return
        # After this event: other packages act on the load as well, and the
        # table should be made from the view as they leave it.
        sublime.set_timeout(lambda: self._open(view), 0)

    @staticmethod
    def _open(view):
        if view.is_valid() and is_data_file(view) and find_table(view) is None:
            open_table(view)
