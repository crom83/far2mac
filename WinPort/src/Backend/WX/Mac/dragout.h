#pragma once
#include <string>
#include <vector>

class wxWindow;

// macOS: drag files out of the window the way Finder does: one file URL per
// dragged item, and the operations Finder offers (copy, move, link, generic),
// so apps that accept only a generic drop (Telegram) take the files too.
// Must be called while handling a mouse drag event; returns when the drag
// ends, with the NSDragOperation the target chose (0 = none / cancelled).
unsigned long MacDragFilesOut(wxWindow *win, const std::vector<std::string> &files);
