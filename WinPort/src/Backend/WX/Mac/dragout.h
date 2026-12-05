#pragma once
#include <functional>
#include <string>
#include <vector>

class wxWindow;

// macOS: drag files out of the window the way Finder does: one file URL per
// dragged item, and the operations Finder offers (copy, move, link, generic),
// so apps that accept only a generic drop (Telegram) take the files too.
// Must be called while handling a mouse drag event. The drag runs on in the
// app's own event loop, as in native apps (a nested loop loses it when the
// user switches apps with Cmd+Tab while dragging); done gets the
// NSDragOperation the target chose (0 = none / cancelled) when it ends.
// Returns false if no drag was started (done is not called then).
bool MacDragFilesOut(wxWindow *win, const std::vector<std::string> &files,
	std::function<void(unsigned long operation)> done);
