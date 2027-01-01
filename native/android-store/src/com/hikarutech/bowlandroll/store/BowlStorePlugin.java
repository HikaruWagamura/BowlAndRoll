package com.hikarutech.bowlandroll.store;

import android.app.Activity;
import android.view.View;

import com.android.billingclient.api.BillingClient;
import com.android.billingclient.api.BillingClientStateListener;
import com.android.billingclient.api.BillingFlowParams;
import com.android.billingclient.api.BillingResult;
import com.android.billingclient.api.ConsumeParams;
import com.android.billingclient.api.PendingPurchasesParams;
import com.android.billingclient.api.ProductDetails;
import com.android.billingclient.api.Purchase;
import com.android.billingclient.api.PurchasesUpdatedListener;
import com.android.billingclient.api.QueryProductDetailsParams;
import com.android.billingclient.api.QueryPurchasesParams;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;
import org.json.JSONArray;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Google Play's payment sheet, and nothing more. It reports what Google says.
 * It never hands out gold: the club server does that after asking Google.
 */
public class BowlStorePlugin extends GodotPlugin implements PurchasesUpdatedListener {
    private final Map<String, ProductDetails> products = new ConcurrentHashMap<>();
    private BillingClient client;
    private boolean connecting = false;
    private List<String> wanted = Collections.emptyList();

    public BowlStorePlugin(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "BowlStore";
    }

    @Override
    public List<String> getPluginMethods() {
        return Arrays.asList("load", "buy", "finish", "recheck");
    }

    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> signals = new HashSet<>();
        signals.add(new SignalInfo("products", String.class));
        signals.add(new SignalInfo("purchase", String.class));
        signals.add(new SignalInfo("stopped", String.class));
        return signals;
    }

    @Override
    public View onMainCreate(Activity activity) {
        return null;
    }

    @Override
    public void onMainResume() {
        // A payment can clear while the game is in the background.
        recheck();
    }

    @Override
    public void onMainDestroy() {
        if (client != null) {
            client.endConnection();
            client = null;
        }
    }

    /** Takes a JSON list of product ids and answers with their prices. */
    @UsedByGodot
    public void load(String json) {
        List<String> ids = new ArrayList<>();
        try {
            JSONArray list = new JSONArray(json);
            for (int i = 0; i < list.length(); i++) {
                ids.add(list.getString(i));
            }
        } catch (Exception bad) {
            return;
        }
        runOnHostThread(() -> {
            wanted = ids;
            connect();
        });
    }

    @UsedByGodot
    public void buy(String product) {
        runOnHostThread(() -> {
            Activity activity = getActivity();
            ProductDetails details = products.get(product);
            if (activity == null || details == null || client == null || !client.isReady()) {
                stopped("unavailable");
                return;
            }
            BillingFlowParams params = BillingFlowParams.newBuilder()
                    .setProductDetailsParamsList(Collections.singletonList(
                            BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(details).build()))
                    .build();
            BillingResult result = client.launchBillingFlow(activity, params);
            if (result.getResponseCode() != BillingClient.BillingResponseCode.OK) {
                onPurchasesUpdated(result, null);
            }
        });
    }

    /** Called after the gold is in the player's purse, so the pack can be bought again. */
    @UsedByGodot
    public void finish(String receipt) {
        runOnHostThread(() -> {
            if (client == null || !client.isReady() || receipt == null || receipt.isEmpty()) {
                return;
            }
            client.consumeAsync(
                    ConsumeParams.newBuilder().setPurchaseToken(receipt).build(),
                    (result, token) -> {
                        // The club has normally done this already. Either is fine.
                    });
        });
    }

    /** Finds payments that were made but never delivered. */
    @UsedByGodot
    public void recheck() {
        runOnHostThread(() -> {
            if (client == null || !client.isReady()) {
                return;
            }
            client.queryPurchasesAsync(
                    QueryPurchasesParams.newBuilder().setProductType(BillingClient.ProductType.INAPP).build(),
                    (result, purchases) -> {
                        if (result.getResponseCode() == BillingClient.BillingResponseCode.OK) {
                            report(purchases, false);
                        }
                    });
        });
    }

    private void connect() {
        Activity activity = getActivity();
        if (activity == null || connecting) {
            return;
        }
        if (client != null && client.isReady()) {
            fetch();
            return;
        }
        if (client == null) {
            client = BillingClient.newBuilder(activity)
                    .setListener(this)
                    .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
                    .enableAutoServiceReconnection()
                    .build();
        }
        connecting = true;
        client.startConnection(new BillingClientStateListener() {
            @Override
            public void onBillingSetupFinished(BillingResult result) {
                connecting = false;
                if (result.getResponseCode() == BillingClient.BillingResponseCode.OK) {
                    fetch();
                    recheck();
                }
            }

            @Override
            public void onBillingServiceDisconnected() {
                connecting = false;
            }
        });
    }

    private void fetch() {
        List<QueryProductDetailsParams.Product> list = new ArrayList<>();
        for (String id : wanted) {
            list.add(QueryProductDetailsParams.Product.newBuilder()
                    .setProductId(id)
                    .setProductType(BillingClient.ProductType.INAPP)
                    .build());
        }
        if (list.isEmpty() || client == null) {
            return;
        }
        client.queryProductDetailsAsync(
                QueryProductDetailsParams.newBuilder().setProductList(list).build(),
                (result, found) -> {
                    if (result.getResponseCode() != BillingClient.BillingResponseCode.OK) {
                        return;
                    }
                    JSONArray rows = new JSONArray();
                    for (ProductDetails details : found.getProductDetailsList()) {
                        ProductDetails.OneTimePurchaseOfferDetails offer = details.getOneTimePurchaseOfferDetails();
                        if (offer == null) {
                            continue;
                        }
                        products.put(details.getProductId(), details);
                        try {
                            rows.put(new JSONObject()
                                    .put("id", details.getProductId())
                                    .put("price", offer.getFormattedPrice())
                                    .put("cost", offer.getPriceAmountMicros() / 1000000.0));
                        } catch (Exception skipped) {
                            // A row that cannot be written is a pack that is not shown.
                        }
                    }
                    emitSignal("products", rows.toString());
                });
    }

    @Override
    public void onPurchasesUpdated(BillingResult result, List<Purchase> purchases) {
        int code = result.getResponseCode();
        if (code == BillingClient.BillingResponseCode.OK && purchases != null) {
            report(purchases, true);
        } else if (code == BillingClient.BillingResponseCode.USER_CANCELED) {
            stopped("cancelled");
        } else if (code == BillingClient.BillingResponseCode.ITEM_ALREADY_OWNED) {
            stopped("waiting");
            recheck();
        } else {
            stopped("failed");
        }
    }

    private void report(List<Purchase> purchases, boolean fresh) {
        for (Purchase purchase : purchases) {
            if (purchase.getPurchaseState() == Purchase.PurchaseState.PENDING) {
                if (fresh) {
                    stopped("pending");
                }
                continue;
            }
            if (purchase.getPurchaseState() != Purchase.PurchaseState.PURCHASED || purchase.getProducts().isEmpty()) {
                continue;
            }
            try {
                emitSignal("purchase", new JSONObject()
                        .put("product", purchase.getProducts().get(0))
                        .put("receipt", purchase.getPurchaseToken())
                        .toString());
            } catch (Exception skipped) {
                // Google keeps it, and the next recheck finds it again.
            }
        }
    }

    private void stopped(String why) {
        emitSignal("stopped", why);
    }
}
