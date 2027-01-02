// Loaded into Godot by run_gallery.sh only. Godot calls macOS to become the front
// app as it starts, and again when the game captures the mouse. Here those calls do
// nothing, so a film never takes the focus or the pointer from whoever works at the
// computer.
#import <AppKit/AppKit.h>
#import <ApplicationServices/ApplicationServices.h>
#import <objc/runtime.h>

static CGError leave_pointer(boolean_t connected) { return kCGErrorSuccess; }
static CGError leave_place(CGPoint place) { return kCGErrorSuccess; }
static CGError leave_cursor(CGDirectDisplayID display) { return kCGErrorSuccess; }
static OSStatus leave_type(const ProcessSerialNumber *process, ProcessApplicationTransformState wanted) { return noErr; }

__attribute__((used, section("__DATA,__interpose"))) static const struct { const void *ours, *theirs; } swaps[] = {
	{leave_pointer, CGAssociateMouseAndMouseCursorPosition},
	{leave_place, CGWarpMouseCursorPosition},
	{leave_cursor, CGDisplayHideCursor},
	{leave_cursor, CGDisplayShowCursor},
	{leave_type, TransformProcessType},
};

static void set(Class owner, SEL name, id block) {
	Method method = class_getInstanceMethod(owner, name);
	if (method) {
		method_setImplementation(method, imp_implementationWithBlock(block));
	}
}

__attribute__((constructor)) static void stay_in_the_back(void) {
	// macOS reads this as the app signs in. An app that signs in as an accessory
	// is not brought to the front for having been started.
	NSMutableDictionary *info = (NSMutableDictionary *)[[NSBundle mainBundle] infoDictionary];
	info[@"LSUIElement"] = @"1";
	SEL policy = @selector(setActivationPolicy:);
	BOOL (*set_policy)(id, SEL, NSInteger) = (void *)class_getMethodImplementation([NSApplication class], policy);
	// A prohibited app can never be the front app. An accessory can: when another app
	// quits, macOS hands the front to the next one that has a window.
	set([NSApplication class], policy, ^BOOL(id app, NSInteger wanted) {
		return set_policy(app, policy, NSApplicationActivationPolicyProhibited);
	});
	set([NSApplication class], @selector(activateIgnoringOtherApps:), ^(id app, BOOL all) {});
	set([NSApplication class], @selector(activate), ^(id app) {});
	set([NSRunningApplication class], @selector(activateWithOptions:), ^BOOL(id app, NSUInteger options) { return NO; });
	// A window comes up without becoming the key window.
	set([NSWindow class], @selector(makeKeyAndOrderFront:), ^(NSWindow *window, id sender) { [window orderBack:nil]; });
	set([NSWindow class], @selector(makeKeyWindow), ^(id window) {});
	set([NSWindow class], @selector(toggleFullScreen:), ^(id window, id sender) {});
	// If it comes to the front anyway, the log says what did it.
	[[NSNotificationCenter defaultCenter] addObserverForName:NSApplicationDidBecomeActiveNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
		fprintf(stderr, "ERROR: in front, by %s\n", [[[NSThread callStackSymbols] componentsJoinedByString:@" < "] UTF8String]);
	}];
}
