import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../core/app_info.dart';

typedef GooglePlayPurchaseCallback = Future<bool> Function({
  required String productId,
  required String orderId,
  required DateTime purchasedAt,
});

/// Thin Flutter wrapper around the Google Play Billing plugin.
///
/// The store remains the authority for the purchase. On a purchased or
/// restored product the callback stores a local entitlement, so the app can
/// continue to work offline. The same callback is used by the startup restore
/// flow and by the manual "Restore purchase" action.
class GooglePlayBillingController extends ChangeNotifier {
  GooglePlayBillingController({
    required GooglePlayPurchaseCallback onPurchase,
    Duration restoreTimeout = const Duration(seconds: 8),
  })  : _onPurchase = onPurchase,
        _restoreTimeout = restoreTimeout;

  final GooglePlayPurchaseCallback _onPurchase;
  final Duration _restoreTimeout;

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;
  Timer? _restoreTimer;

  bool _initialized = false;
  bool _available = false;
  bool _loading = false;
  bool _purchasing = false;
  bool _restoring = false;
  bool _owned = false;
  ProductDetails? _product;
  String? _messageKey;
  bool _messageIsError = false;

  bool get isAvailable => _available;
  bool get isLoading => _loading;
  bool get isPurchasing => _purchasing;
  bool get isRestoring => _restoring;
  bool get isBusy => _purchasing || _restoring;
  bool get isOwned => _owned;
  ProductDetails? get product => _product;
  String? get messageKey => _messageKey;
  bool get messageIsError => _messageIsError;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    _loading = true;
    _clearMessages();
    notifyListeners();
    try {
      _available = await _iap.isAvailable();
      if (!_available) {
        _setError('playBillingUnavailable');
        return;
      }
      _purchaseSubscription = _iap.purchaseStream.listen(
        _handlePurchases,
        onError: (_) => _setError('playPurchaseFailed'),
      );
      await _loadProduct();
      // A reinstall or a new device must automatically pick up a previous
      // one-time purchase. Restored purchases arrive on purchaseStream.
      try {
        await _iap.restorePurchases();
      } catch (_) {
        // A failed automatic restore must not block the rest of the app.
      }
    } catch (_) {
      _setError('playPurchaseFailed');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> _loadProduct() async {
    final response = await _iap.queryProductDetails(
      {AppInfo.playLicenseProductId},
    );
    if (response.error != null) {
      _setError('playPurchaseFailed');
      return;
    }
    if (response.productDetails.isEmpty) {
      _setError('playBillingProductMissing');
      return;
    }
    _product = response.productDetails.first;
  }

  Future<void> buy() async {
    if (_purchasing || _restoring) return;
    final product = _product;
    if (!_available || product == null) {
      _setError(_available
          ? 'playBillingProductMissing'
          : 'playBillingUnavailable');
      return;
    }
    _purchasing = true;
    _clearMessages();
    notifyListeners();
    try {
      final started = await _iap.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      );
      if (!started) {
        _purchasing = false;
        _setError('playPurchaseFailed');
      }
    } catch (_) {
      _purchasing = false;
      _setError('playPurchaseFailed');
    }
  }

  Future<void> restore() async {
    if (_purchasing || _restoring) return;
    if (!_available) {
      _setError('playBillingUnavailable');
      return;
    }
    _restoring = true;
    _clearMessages();
    _restoreTimer?.cancel();
    _restoreTimer = Timer(_restoreTimeout, () {
      if (!_restoring) return;
      _restoring = false;
      _messageKey = 'playRestoreNoPurchase';
      _messageIsError = false;
      notifyListeners();
    });
    notifyListeners();
    try {
      await _iap.restorePurchases();
    } catch (_) {
      _cancelRestoreTimer();
      _restoring = false;
      _setError('playPurchaseFailed');
    }
  }

  Future<void> _handlePurchases(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.productID != AppInfo.playLicenseProductId) continue;
      switch (purchase.status) {
        case PurchaseStatus.pending:
          _finishBusy();
          _messageKey = 'playPurchasePending';
          _messageIsError = false;
          notifyListeners();
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _deliverPurchase(purchase);
          break;
        case PurchaseStatus.canceled:
          _finishBusy();
          _messageKey = 'playPurchaseCanceled';
          _messageIsError = false;
          notifyListeners();
          break;
        case PurchaseStatus.error:
          _finishBusy();
          _messageKey = 'playPurchaseFailed';
          _messageIsError = true;
          notifyListeners();
          break;
      }
    }
  }

  Future<void> _deliverPurchase(PurchaseDetails purchase) async {
    final rawOrderId = purchase.purchaseID?.trim() ?? '';
    final orderId = rawOrderId.isNotEmpty
        ? rawOrderId
        : 'google-play-${DateTime.now().millisecondsSinceEpoch}';
    final rawDate = purchase.transactionDate;
    final millis = rawDate == null ? null : int.tryParse(rawDate);
    final purchasedAt = millis == null
        ? DateTime.now().toUtc()
        : DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);

    bool saved;
    try {
      saved = await _onPurchase(
        productId: purchase.productID,
        orderId: orderId,
        purchasedAt: purchasedAt,
      );
    } catch (_) {
      saved = false;
    }

    // Always try to acknowledge an owned product. Otherwise Google Play treats
    // it as undelivered and may refund the purchase after three days.
    if (purchase.pendingCompletePurchase) {
      try {
        await _iap.completePurchase(purchase);
      } catch (_) {
        // The purchase remains pending and is redelivered next launch.
      }
    }

    _finishBusy();
    if (saved) {
      _owned = true;
      _messageKey = 'playPurchaseSuccess';
      _messageIsError = false;
    } else {
      _messageKey = 'playPurchaseActivationFailed';
      _messageIsError = true;
    }
    notifyListeners();
  }

  void _finishBusy() {
    _purchasing = false;
    _restoring = false;
    _cancelRestoreTimer();
  }

  void _cancelRestoreTimer() {
    _restoreTimer?.cancel();
    _restoreTimer = null;
  }

  void _clearMessages() {
    _messageKey = null;
    _messageIsError = false;
  }

  void _setError(String key) {
    _messageKey = key;
    _messageIsError = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _cancelRestoreTimer();
    _purchaseSubscription?.cancel();
    _purchaseSubscription = null;
    super.dispose();
  }
}
