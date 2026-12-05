// macOS: native file drag out of the far2m window (see dragout.h).
// wxDropSource is not used: it drops NSDragOperationGeneric from the allowed
// operations, puts all files into one pasteboard item, where the standard
// file URL type holds only one of them, and waits for the drop in a nested
// event loop.
#include <wx/wx.h>
#import <AppKit/AppKit.h>
#include "dragout.h"

// built with or without ARC (-fobjc-arc depends on how the compiler is named)
#if __has_feature(objc_arc)
# define FAR2M_AUTORELEASE(x) (x)
#else
# define FAR2M_AUTORELEASE(x) [(x) autorelease]
#endif

@interface Far2mDragOutSource : NSObject <NSDraggingSource>
{
@public
	std::function<void(unsigned long)> done;
}
@end

// the source lives until its drag ends
static NSMutableSet *s_active_sources;

@implementation Far2mDragOutSource
- (NSDragOperation)draggingSession:(NSDraggingSession *)session
	sourceOperationMaskForDraggingContext:(NSDraggingContext)context
{
	// as Finder, but no Delete: far does not delete files a drop asks to delete
	// (the Trash takes a generic/move drop and moves the files itself)
	if (context == NSDraggingContextOutsideApplication) {
		return NSDragOperationCopy | NSDragOperationMove | NSDragOperationLink | NSDragOperationGeneric;
	}
	return NSDragOperationCopy | NSDragOperationMove | NSDragOperationGeneric;
}

- (void)draggingSession:(NSDraggingSession *)session
	endedAtPoint:(NSPoint)screenPoint operation:(NSDragOperation)operation
{
	auto cb = std::move(done);
	done = nullptr;
	[s_active_sources removeObject:self];
	if (cb) {
		cb((unsigned long)operation);
	}
}
@end

bool MacDragFilesOut(wxWindow *win, const std::vector<std::string> &files,
	std::function<void(unsigned long operation)> done)
{
	NSView *view = (NSView *)win->GetHandle();
	NSEvent *event = [NSApp currentEvent];
	if (!view || !event || files.empty()) {
		return false;
	}

	@autoreleasepool {
		const NSPoint at = [view convertPoint:[event locationInWindow] fromView:nil];
		NSMutableArray<NSDraggingItem *> *items = [NSMutableArray array];
		CGFloat shift = 0;
		for (const auto &f : files) {
			NSString *path = [NSString stringWithUTF8String:f.c_str()];
			NSURL *url = path ? [NSURL fileURLWithPath:path] : nil;
			if (!url) {
				continue;
			}
			NSDraggingItem *item = FAR2M_AUTORELEASE([[NSDraggingItem alloc] initWithPasteboardWriter:url]);
			NSImage *icon = [[NSWorkspace sharedWorkspace] iconForFile:path];
			// the first few icons fan out a little, as in Finder
			[item setDraggingFrame:NSMakeRect(at.x - 16 + shift, at.y - 16 + shift, 32, 32) contents:icon];
			if (shift < 12) {
				shift+= 4;
			}
			[items addObject:item];
		}
		if ([items count] == 0) {
			return false;
		}

		Far2mDragOutSource *source = FAR2M_AUTORELEASE([[Far2mDragOutSource alloc] init]);
		source->done = std::move(done);
		if (!s_active_sources) {
			s_active_sources = [[NSMutableSet alloc] init];
		}
		[s_active_sources addObject:source];
		NSDraggingSession *session = [view beginDraggingSessionWithItems:items event:event source:source];
		session.animatesToStartingPositionsOnCancelOrFail = YES;
		session.draggingFormation = NSDraggingFormationDefault;
	}
	return true;
}
