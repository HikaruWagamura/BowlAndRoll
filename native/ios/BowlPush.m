#import <UIKit/UIKit.h>
#import <UserNotifications/UserNotifications.h>
#import <objc/runtime.h>

// Compiled into the exported Xcode app. It does not link Godot. The game
// reads and writes JSON in Documents, which is Godot's user:// directory.

static IMP bowl_original_finish = NULL;
static IMP bowl_original_open_url = NULL;
static dispatch_source_t bowl_timer = NULL;

static NSString *BowlDocuments(void) {
	NSArray<NSString *> *paths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
	return paths.firstObject ?: NSTemporaryDirectory();
}

static void BowlWriteJSON(NSString *name, NSDictionary *body) {
	NSString *path = [BowlDocuments() stringByAppendingPathComponent:name];
	NSData *data = [NSJSONSerialization dataWithJSONObject:body options:0 error:NULL];
	if (data == nil) {
		return;
	}
	NSString *temp = [path stringByAppendingString:@".tmp"];
	[data writeToFile:temp atomically:YES];
	[[NSFileManager defaultManager] removeItemAtPath:path error:NULL];
	[[NSFileManager defaultManager] moveItemAtPath:temp toPath:path error:NULL];
}

static NSString *BowlHexToken(NSData *deviceToken) {
	const unsigned char *bytes = deviceToken.bytes;
	NSMutableString *hex = [NSMutableString stringWithCapacity:deviceToken.length * 2];
	for (NSUInteger i = 0; i < deviceToken.length; i++) {
		[hex appendFormat:@"%02x", bytes[i]];
	}
	return hex;
}

static void BowlRememberToken(NSString *token) {
	if (token.length == 0) {
		return;
	}
	BowlWriteJSON(@"push_state.json", @{@"token": token, @"permission": @"granted"});
}

static void BowlRememberOpen(NSString *event, NSString *code, NSString *from, NSString *title, NSString *body) {
	if (event.length == 0 && code.length == 0) {
		return;
	}
	BowlWriteJSON(@"push_open.json", @{
		@"event": event ?: @"",
		@"code": code ?: @"",
		@"from": from ?: @"",
		@"title": title ?: @"",
		@"body": body ?: @"",
	});
}

static NSString *BowlString(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

static void BowlOpenFromUserInfo(NSDictionary *userInfo) {
	if (![userInfo isKindOfClass:[NSDictionary class]]) {
		return;
	}
	NSDictionary *aps = [userInfo[@"aps"] isKindOfClass:[NSDictionary class]] ? userInfo[@"aps"] : @{};
	NSDictionary *alert = [aps[@"alert"] isKindOfClass:[NSDictionary class]] ? aps[@"alert"] : @{};
	NSString *title = BowlString(userInfo[@"title"]);
	NSString *body = BowlString(userInfo[@"body"]);
	if (title.length == 0) {
		title = BowlString(alert[@"title"]);
	}
	if (body.length == 0) {
		body = BowlString(alert[@"body"]);
	}
	BowlRememberOpen(BowlString(userInfo[@"event"]), BowlString(userInfo[@"code"]), BowlString(userInfo[@"from"]), title, body);
}

static void BowlOpenFromURL(NSURL *url) {
	if (url == nil || ![url.scheme isEqualToString:@"bowlandroll"]) {
		return;
	}
	NSURLComponents *parts = [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO];
	NSString *event = @"";
	NSString *code = @"";
	NSString *from = @"";
	for (NSURLQueryItem *item in parts.queryItems) {
		if ([item.name isEqualToString:@"event"]) {
			event = item.value ?: @"";
		} else if ([item.name isEqualToString:@"code"]) {
			code = item.value ?: @"";
		} else if ([item.name isEqualToString:@"from"]) {
			from = item.value ?: @"";
		}
	}
	BowlRememberOpen(event, code, from, @"", @"");
}

@interface BowlPushCenter : NSObject <UNUserNotificationCenterDelegate>
@end

@implementation BowlPushCenter

+ (instancetype)shared {
	static BowlPushCenter *center;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		center = [BowlPushCenter new];
	});
	return center;
}

- (void)userNotificationCenter:(UNUserNotificationCenter *)center
	didReceiveNotificationResponse:(UNNotificationResponse *)response
			 withCompletionHandler:(void (^)(void))completionHandler {
	BowlOpenFromUserInfo(response.notification.request.content.userInfo);
	if (completionHandler != nil) {
		completionHandler();
	}
}

- (void)userNotificationCenter:(UNUserNotificationCenter *)center
	   willPresentNotification:(UNNotification *)notification
		 withCompletionHandler:(void (^)(UNNotificationPresentationOptions))completionHandler {
	// The club does not push someone who is in this match. If a note still
	// arrives while the app is open, keep it in the tray.
	UNNotificationPresentationOptions options = UNNotificationPresentationOptionAlert | UNNotificationPresentationOptionSound;
	completionHandler(options);
}

@end

static void BowlRegister(void) {
	UNUserNotificationCenter *center = UNUserNotificationCenter.currentNotificationCenter;
	center.delegate = BowlPushCenter.shared;
	[center requestAuthorizationWithOptions:UNAuthorizationOptionAlert | UNAuthorizationOptionSound | UNAuthorizationOptionBadge
						  completionHandler:^(BOOL granted, NSError *error) {
							  BowlWriteJSON(@"push_state.json", @{
								  @"token": @"",
								  @"permission": granted ? @"granted" : @"denied",
							  });
							  if (!granted) {
								  return;
							  }
							  dispatch_async(dispatch_get_main_queue(), ^{
								  [UIApplication.sharedApplication registerForRemoteNotifications];
							  });
						  }];
}

static void BowlPollCommand(void) {
	NSString *path = [BowlDocuments() stringByAppendingPathComponent:@"push_command.json"];
	NSData *data = [NSData dataWithContentsOfFile:path];
	if (data == nil) {
		return;
	}
	[[NSFileManager defaultManager] removeItemAtPath:path error:NULL];
	id parsed = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
	if (![parsed isKindOfClass:[NSDictionary class]]) {
		return;
	}
	if ([BowlString(parsed[@"op"]) isEqualToString:@"register"]) {
		BowlRegister();
	}
}

static void BowlStartPolling(void) {
	if (bowl_timer != NULL) {
		return;
	}
	dispatch_queue_t queue = dispatch_get_global_queue(QOS_CLASS_UTILITY, 0);
	bowl_timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, queue);
	dispatch_source_set_timer(bowl_timer, dispatch_time(DISPATCH_TIME_NOW, 0), (uint64_t)(0.4 * NSEC_PER_SEC), (uint64_t)(0.1 * NSEC_PER_SEC));
	dispatch_source_set_event_handler(bowl_timer, ^{
		BowlPollCommand();
	});
	dispatch_resume(bowl_timer);
}

static BOOL BowlDidFinish(id self, SEL _cmd, UIApplication *application, NSDictionary *launchOptions) {
	UNUserNotificationCenter.currentNotificationCenter.delegate = BowlPushCenter.shared;
	BowlStartPolling();
	NSURL *launchURL = launchOptions[UIApplicationLaunchOptionsURLKey];
	if ([launchURL isKindOfClass:[NSURL class]]) {
		BowlOpenFromURL(launchURL);
	}
	NSDictionary *remote = launchOptions[UIApplicationLaunchOptionsRemoteNotificationKey];
	if ([remote isKindOfClass:[NSDictionary class]]) {
		BowlOpenFromUserInfo(remote);
	}
	if (bowl_original_finish == NULL) {
		return YES;
	}
	return ((BOOL (*)(id, SEL, UIApplication *, NSDictionary *))bowl_original_finish)(self, _cmd, application, launchOptions);
}

static void BowlDidRegister(id self, SEL _cmd, UIApplication *application, NSData *deviceToken) {
	(void)self;
	(void)_cmd;
	(void)application;
	BowlRememberToken(BowlHexToken(deviceToken));
}

static void BowlDidFail(id self, SEL _cmd, UIApplication *application, NSError *error) {
	(void)self;
	(void)_cmd;
	(void)application;
	(void)error;
	BowlWriteJSON(@"push_state.json", @{@"token": @"", @"permission": @"denied"});
}

static BOOL BowlOpenURL(id self, SEL _cmd, UIApplication *application, NSURL *url, NSDictionary *options) {
	if ([url.scheme isEqualToString:@"bowlandroll"]) {
		BowlOpenFromURL(url);
		return YES;
	}
	if (bowl_original_open_url == NULL) {
		return NO;
	}
	return ((BOOL (*)(id, SEL, UIApplication *, NSURL *, NSDictionary *))bowl_original_open_url)(self, _cmd, application, url, options);
}

__attribute__((constructor)) static void BowlPushInstall(void) {
	Class delegate = NSClassFromString(@"GDTApplicationDelegate");
	if (delegate == Nil) {
		return;
	}
	SEL finish = @selector(application:didFinishLaunchingWithOptions:);
	Method finishMethod = class_getInstanceMethod(delegate, finish);
	if (finishMethod != NULL) {
		bowl_original_finish = method_getImplementation(finishMethod);
		method_setImplementation(finishMethod, (IMP)BowlDidFinish);
	}
	SEL registered = @selector(application:didRegisterForRemoteNotificationsWithDeviceToken:);
	if (!class_addMethod(delegate, registered, (IMP)BowlDidRegister, "v@:@@")) {
		Method existing = class_getInstanceMethod(delegate, registered);
		if (existing != NULL) {
			method_setImplementation(existing, (IMP)BowlDidRegister);
		}
	}
	SEL failed = @selector(application:didFailToRegisterForRemoteNotificationsWithError:);
	class_addMethod(delegate, failed, (IMP)BowlDidFail, "v@:@@");
	SEL openURL = @selector(application:openURL:options:);
	Method openMethod = class_getInstanceMethod(delegate, openURL);
	if (openMethod != NULL) {
		bowl_original_open_url = method_getImplementation(openMethod);
		method_setImplementation(openMethod, (IMP)BowlOpenURL);
	}
	dispatch_async(dispatch_get_main_queue(), ^{
		BowlStartPolling();
	});
}
