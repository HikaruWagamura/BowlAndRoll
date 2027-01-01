#import <Foundation/Foundation.h>
#import <StoreKit/StoreKit.h>

// Apple's payment sheet for the gold packs. Like BowlPush.m it does not link
// Godot: the game leaves store_cmd_*.json files in Documents and reads the
// store_*.json files written here. It never hands out gold. A payment stays
// unfinished until the club server has checked it and the game says so, and
// Apple brings an unfinished payment back on every launch.

static NSString *StoreDocuments(void) {
	NSArray<NSString *> *paths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
	return paths.firstObject ?: NSTemporaryDirectory();
}

static void StoreWrite(NSString *name, id body) {
	NSData *data = [NSJSONSerialization dataWithJSONObject:body options:0 error:NULL];
	[data writeToFile:[StoreDocuments() stringByAppendingPathComponent:name] atomically:YES];
}

static NSString *StoreString(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

@interface BowlStoreKeeper : NSObject <SKPaymentTransactionObserver, SKProductsRequestDelegate>
@property(nonatomic, strong) NSMutableDictionary<NSString *, SKProduct *> *products;
@property(nonatomic, strong) SKProductsRequest *request;
@property(nonatomic, strong) NSTimer *timer;
@property(nonatomic) NSUInteger stops;
@end

@implementation BowlStoreKeeper

+ (instancetype)shared {
	static BowlStoreKeeper *keeper;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		keeper = [BowlStoreKeeper new];
		keeper.products = [NSMutableDictionary dictionary];
	});
	return keeper;
}

- (void)start {
	if (self.timer != nil) {
		return;
	}
	[SKPaymentQueue.defaultQueue addTransactionObserver:self];
	self.timer = [NSTimer scheduledTimerWithTimeInterval:0.3 target:self selector:@selector(readCommands) userInfo:nil repeats:YES];
}

- (void)readCommands {
	NSFileManager *files = NSFileManager.defaultManager;
	NSArray<NSString *> *names = [[files contentsOfDirectoryAtPath:StoreDocuments() error:NULL] sortedArrayUsingSelector:@selector(compare:)];
	for (NSString *name in names) {
		if (![name hasPrefix:@"store_cmd_"] || ![name hasSuffix:@".json"]) {
			continue;
		}
		NSString *path = [StoreDocuments() stringByAppendingPathComponent:name];
		NSData *data = [NSData dataWithContentsOfFile:path];
		[files removeItemAtPath:path error:NULL];
		id parsed = data != nil ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
		if ([parsed isKindOfClass:[NSDictionary class]]) {
			[self run:parsed];
		}
	}
}

- (void)run:(NSDictionary *)command {
	NSString *op = StoreString(command[@"op"]);
	if ([op isEqualToString:@"load"]) {
		NSArray *ids = [command[@"ids"] isKindOfClass:[NSArray class]] ? command[@"ids"] : @[];
		self.request = [[SKProductsRequest alloc] initWithProductIdentifiers:[NSSet setWithArray:ids]];
		self.request.delegate = self;
		[self.request start];
		[self writePaid];
	} else if ([op isEqualToString:@"buy"]) {
		SKProduct *product = self.products[StoreString(command[@"product"])];
		if (product == nil || !SKPaymentQueue.canMakePayments) {
			[self stopped:@"unavailable"];
			return;
		}
		[SKPaymentQueue.defaultQueue addPayment:[SKPayment paymentWithProduct:product]];
	} else if ([op isEqualToString:@"finish"]) {
		NSString *receipt = StoreString(command[@"receipt"]);
		for (SKPaymentTransaction *deal in SKPaymentQueue.defaultQueue.transactions) {
			if (deal.transactionState == SKPaymentTransactionStatePurchased && [deal.transactionIdentifier isEqualToString:receipt]) {
				[SKPaymentQueue.defaultQueue finishTransaction:deal];
			}
		}
	} else if ([op isEqualToString:@"recheck"]) {
		[self writePaid];
	}
}

- (void)productsRequest:(SKProductsRequest *)request didReceiveResponse:(SKProductsResponse *)response {
	dispatch_async(dispatch_get_main_queue(), ^{
		NSMutableArray *rows = [NSMutableArray array];
		NSNumberFormatter *money = [NSNumberFormatter new];
		money.numberStyle = NSNumberFormatterCurrencyStyle;
		for (SKProduct *product in response.products) {
			self.products[product.productIdentifier] = product;
			money.locale = product.priceLocale;
			[rows addObject:@{
				@"id": product.productIdentifier,
				@"price": [money stringFromNumber:product.price] ?: @"",
				@"cost": product.price,
			}];
		}
		StoreWrite(@"store_products.json", rows);
	});
}

// Everything paid for and not yet delivered, every time, so none is missed.
- (void)writePaid {
	NSMutableArray *rows = [NSMutableArray array];
	for (SKPaymentTransaction *deal in SKPaymentQueue.defaultQueue.transactions) {
		if (deal.transactionState == SKPaymentTransactionStatePurchased && deal.transactionIdentifier != nil) {
			[rows addObject:@{@"product": deal.payment.productIdentifier, @"receipt": deal.transactionIdentifier}];
		}
	}
	StoreWrite(@"store_paid.json", rows);
}

- (void)stopped:(NSString *)why {
	self.stops += 1;
	StoreWrite(@"store_stopped.json", @{@"why": why, @"n": @(self.stops)});
}

- (void)paymentQueue:(SKPaymentQueue *)queue updatedTransactions:(NSArray<SKPaymentTransaction *> *)transactions {
	dispatch_async(dispatch_get_main_queue(), ^{
		for (SKPaymentTransaction *deal in transactions) {
			if (deal.transactionState == SKPaymentTransactionStateFailed) {
				BOOL left = [deal.error.domain isEqualToString:SKErrorDomain] && deal.error.code == SKErrorPaymentCancelled;
				[self stopped:left ? @"cancelled" : @"failed"];
				[SKPaymentQueue.defaultQueue finishTransaction:deal];
			} else if (deal.transactionState == SKPaymentTransactionStateDeferred) {
				[self stopped:@"pending"];
			} else if (deal.transactionState == SKPaymentTransactionStateRestored) {
				[SKPaymentQueue.defaultQueue finishTransaction:deal];
			}
		}
		[self writePaid];
	});
}

- (void)paymentQueue:(SKPaymentQueue *)queue removedTransactions:(NSArray<SKPaymentTransaction *> *)transactions {
	dispatch_async(dispatch_get_main_queue(), ^{
		[self writePaid];
	});
}

@end

__attribute__((constructor)) static void BowlStoreInstall(void) {
	dispatch_async(dispatch_get_main_queue(), ^{
		[BowlStoreKeeper.shared start];
	});
}
