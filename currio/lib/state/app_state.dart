import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/mock_data.dart';
import '../models/conversion.dart';
import '../models/currency.dart';
import '../models/currency_pair.dart';
import '../models/rate_alert.dart';
import '../services/currio_api.dart';

/// All app state in one place.
///
/// Screens read values from here and call methods to change them. Every
/// method that changes something calls `notifyListeners()`, and every
/// widget that used `AppScope.of(context)` rebuilds.
///
/// Backend: on start, [loadFromBackend] tries to fetch live rates,
/// history, favorites, settings and recents from the Currio backend.
/// If the backend is off or unreachable, the app keeps working on its
/// built-in sample data (the seed below) — nothing freezes and nothing
/// is lost. Local state is always the source of truth on screen; every
/// change is also sent to the backend in the background (fire-and-forget,
/// errors swallowed), so the server stays in sync when it is online.
class AppState extends ChangeNotifier {
  AppState({DateTime? now}) : _history = buildSeedHistory(now ?? DateTime.now()) {
    loadFromBackend();
  }

  final CurrioApi _api = const CurrioApi();

  Timer? _refreshTimer;

  /// Starts/stops the 5-minute rate refresh to match the setting.
  void _applyAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
    if (_autoRefresh) {
      _refreshTimer = Timer.periodic(
        const Duration(minutes: 5),
        (_) => refreshRates(),
      );
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  /// True once the backend has answered at least once.
  bool backendOnline = false;

  /// 'live' (fresh rates from the API) or 'fallback' (sample rates).
  String ratesSource = 'fallback';

  /// Rates fetched from the backend, as per-USD values. Empty = use mock.
  Map<String, double> _perUsd = {};

  /// Currencies from the backend when available, else the built-in list.
  Map<String, Currency> _currenciesByCode = Map.of(kCurrencyByCode);

  /// Loads rates, history, favorites, settings, alerts and recents from
  /// the backend and replaces the seed state. Silently keeps the seed
  /// state when the backend cannot be reached.
  Future<void> loadFromBackend() async {
    try {
      final currencies = await _api.fetchCurrencies();
      final perUsd = <String, double>{};
      final byCode = <String, Currency>{};
      for (final c in currencies) {
        final code = c['code'] as String;
        perUsd[code] = (c['perUsd'] as num).toDouble();
        byCode[code] = Currency(
          code: code,
          name: (c['name'] as String?) ?? code,
          symbol: (c['symbol'] as String?) ?? code,
          perUsd: perUsd[code]!,
        );
      }
      if (perUsd.length >= 13) {
        _perUsd = perUsd;
        _currenciesByCode = byCode;
      }
      ratesSource = await _api.fetchSource();
      backendOnline = true;

      // The backend answered, so its data is the truth — even when a
      // list is empty (e.g. after Clear all, the seed history must not
      // come back on the next app start).
      final remoteHistory = await _api.fetchHistory();
      _history = remoteHistory.map(_conversionFromJson).toList();
      _nextId = _history.map((c) => c.id).fold(99, (a, b) => a > b ? a : b) + 1;
      final remoteFavorites = await _api.fetchFavorites();
      _favorites
        ..clear()
        ..addAll(remoteFavorites.map((f) => CurrencyPair(f['from'] as String, f['to'] as String)));
      final remoteSettings = await _api.fetchSettings();
      _defaultCurrency = (remoteSettings['defaultCurrency'] as String?) ?? _defaultCurrency;
      _decimalPlaces = (remoteSettings['decimalPlaces'] as num?)?.toInt() ?? _decimalPlaces;
      _autoRefresh = (remoteSettings['autoRefresh'] as bool?) ?? _autoRefresh;
      _saveConversions = (remoteSettings['saveConversions'] as bool?) ?? _saveConversions;
      // The saved default currency is what "You send" starts with.
      if (_defaultCurrency == _toCode) _toCode = _fromCode;
      _fromCode = _defaultCurrency;
      final remoteRecents = await _api.fetchRecents();
      _recentCodes
        ..clear()
        ..addAll(remoteRecents.take(3));
      final remoteAlerts = await _api.fetchAlerts();
      for (final entry in remoteAlerts.entries) {
        final parts = entry.key.split('-');
        if (parts.length == 2 && entry.value is Map) {
          final v = entry.value as Map<String, dynamic>;
          _alerts[entry.key] = RateAlert(
            target: (v['target'] as num).toDouble(),
            enabled: (v['enabled'] as bool?) ?? false,
          );
        }
      }
      _applyAutoRefresh();
      notifyListeners();
    } catch (_) {
      // Backend is off — keep the seed/sample state and stay usable.
      backendOnline = false;
    }
  }

  /// Re-fetches just the rates (auto-refresh timer, or turning the
  /// auto-refresh switch on). Keeps the old rates if it fails.
  Future<void> refreshRates() async {
    try {
      final currencies = await _api.fetchCurrencies();
      final perUsd = <String, double>{};
      for (final c in currencies) {
        perUsd[c['code'] as String] = (c['perUsd'] as num).toDouble();
      }
      if (perUsd.length >= 13) {
        _perUsd = perUsd;
        ratesSource = await _api.fetchSource();
        backendOnline = true;
        notifyListeners();
      }
    } catch (_) {
      if (backendOnline) {
        backendOnline = false;
        notifyListeners();
      }
    }
  }

  static Conversion _conversionFromJson(Map<String, dynamic> json) {
    return Conversion(
      id: (json['id'] as num).toInt(),
      from: json['from'] as String,
      to: json['to'] as String,
      amount: (json['amount'] as num).toDouble(),
      rate: (json['rate'] as num).toDouble(),
      time: DateTime.tryParse(json['time'] as String? ?? '') ?? DateTime.now(),
      saved: (json['saved'] as bool?) ?? false,
    );
  }

  static Map<String, dynamic> _conversionToJson(Conversion c) => {
        // The id travels too, so an undo-restore keeps the same ids on
        // the server and starring the item later still finds it there.
        'id': c.id,
        'from': c.from,
        'to': c.to,
        'amount': c.amount,
        'rate': c.rate,
        'time': c.time.toIso8601String(),
        'saved': c.saved,
      };

  /// Sends [fn] to the backend without blocking the UI; a failed sync
  /// is ignored — the local state on screen is already correct.
  void _sync(Future<void> Function() fn) {
    fn().catchError((_) {});
  }

  // ---------------------------------------------------------------------------
  // Bottom navigation
  // ---------------------------------------------------------------------------

  int _tabIndex = 0;
  int get tabIndex => _tabIndex;

  void selectTab(int index) {
    if (index == _tabIndex) return;
    _tabIndex = index;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Rates
  // ---------------------------------------------------------------------------

  Currency currency(String code) => _currenciesByCode[code] ?? kCurrencyByCode[code]!;

  double rate(String from, String to) {
    if (_perUsd.containsKey(from) && _perUsd.containsKey(to)) {
      return _perUsd[to]! / _perUsd[from]!;
    }
    return mockRate(from, to);
  }

  // ---------------------------------------------------------------------------
  // Converter
  // ---------------------------------------------------------------------------

  String _fromCode = 'USD';
  String _toCode = 'BDT';
  double _amount = 100;

  String get fromCode => _fromCode;
  String get toCode => _toCode;
  double get amount => _amount;

  double get currentRate => rate(_fromCode, _toCode);
  double get convertedAmount => _amount * currentRate;

  void setAmount(double value) {
    if (value == _amount) return;
    _amount = value;
    notifyListeners();
  }

  void setFrom(String code) {
    if (code == _fromCode) return;
    if (code == _toCode) {
      swap(); // picking the other side's currency swaps them
      return;
    }
    _fromCode = code;
    notifyListeners();
  }

  void setTo(String code) {
    if (code == _toCode) return;
    if (code == _fromCode) {
      swap();
      return;
    }
    _toCode = code;
    notifyListeners();
  }

  void swap() {
    final oldFrom = _fromCode;
    _fromCode = _toCode;
    _toCode = oldFrom;
    notifyListeners();
  }

  /// Saves the current conversion to History.
  /// Returns false when "Save conversions" is turned off.
  bool recordConversion() {
    if (!_saveConversions) return false;
    final local = Conversion(
      id: _nextId++,
      from: _fromCode,
      to: _toCode,
      amount: _amount,
      rate: currentRate,
      time: DateTime.now(),
    );
    _history.insert(0, local);
    notifyListeners();
    _sync(() async {
      final saved = await _api.addHistory(local.from, local.to, local.amount);
      // Adopt the server's id (and rate) so starring this item later
      // updates the same row on the backend, even if another device
      // added history in between.
      final serverId = (saved['id'] as num?)?.toInt();
      final index = _history.indexWhere((c) => c.id == local.id);
      if (serverId != null && index >= 0 && serverId != local.id) {
        _history[index] = _history[index].copyWith(id: serverId);
        if (serverId >= _nextId) _nextId = serverId + 1;
        notifyListeners();
      }
    });
    return true;
  }

  /// Puts an old conversion back into the converter and opens that tab.
  void loadConversion(Conversion conversion) {
    _fromCode = conversion.from;
    _toCode = conversion.to;
    _amount = conversion.amount;
    _tabIndex = 0;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // History (newest first)
  // ---------------------------------------------------------------------------

  List<Conversion> _history;
  int _nextId = 100;

  List<Conversion> get history => List.unmodifiable(_history);

  void toggleSaved(int id) {
    final index = _history.indexWhere((c) => c.id == id);
    if (index < 0) return;
    final saved = !_history[index].saved;
    _history[index] = _history[index].copyWith(saved: saved);
    notifyListeners();
    _sync(() => _api.toggleSaved(id, saved));
  }

  /// Removes everything and returns what was removed (so it can be undone).
  List<Conversion> clearHistory() {
    final removed = List.of(_history);
    _history.clear();
    notifyListeners();
    _sync(() => _api.clearHistory());
    return removed;
  }

  void restoreHistory(List<Conversion> items) {
    _history = [...items, ..._history]..sort((a, b) => b.time.compareTo(a.time));
    notifyListeners();
    _sync(() => _api.restoreHistory(items.map(_conversionToJson).toList()));
  }

  // ---------------------------------------------------------------------------
  // Favorites
  // ---------------------------------------------------------------------------

  final List<CurrencyPair> _favorites = [...kSeedFavorites];

  List<CurrencyPair> get favorites => List.unmodifiable(_favorites);

  bool isFavorite(CurrencyPair pair) => _favorites.contains(pair);

  /// Returns false if the pair was already a favorite.
  bool addFavorite(CurrencyPair pair) {
    if (isFavorite(pair)) return false;
    _favorites.add(pair);
    notifyListeners();
    _sync(() => _api.addFavorite(pair.from, pair.to));
    return true;
  }

  /// Returns the position it was removed from (for undo), or -1.
  int removeFavorite(CurrencyPair pair) {
    final index = _favorites.indexOf(pair);
    if (index >= 0) {
      _favorites.removeAt(index);
      notifyListeners();
      _sync(() => _api.removeFavorite(pair.from, pair.to));
    }
    return index;
  }

  void insertFavorite(int index, CurrencyPair pair) {
    if (isFavorite(pair)) return;
    _favorites.insert(index.clamp(0, _favorites.length), pair);
    notifyListeners();
    _sync(() => _api.addFavorite(pair.from, pair.to));
  }

  // ---------------------------------------------------------------------------
  // Recently picked currencies (chips on Select currency)
  // ---------------------------------------------------------------------------

  final List<String> _recentCodes = [...kSeedRecentCodes];

  List<String> get recentCodes => List.unmodifiable(_recentCodes);

  void rememberCurrency(String code) {
    _recentCodes
      ..remove(code)
      ..insert(0, code);
    if (_recentCodes.length > 3) _recentCodes.removeRange(3, _recentCodes.length);
    notifyListeners();
    _sync(() => _api.addRecent(code));
  }

  // ---------------------------------------------------------------------------
  // Settings
  // ---------------------------------------------------------------------------

  String _defaultCurrency = 'USD';
  int _decimalPlaces = 2;
  bool _autoRefresh = true;
  bool _saveConversions = true;

  String get defaultCurrency => _defaultCurrency;
  int get decimalPlaces => _decimalPlaces;
  bool get autoRefresh => _autoRefresh;
  bool get saveConversions => _saveConversions;

  /// Also makes it the "You send" currency right away, so the change is
  /// visible without restarting the app.
  void setDefaultCurrency(String code) {
    _defaultCurrency = code;
    if (code == _toCode) _toCode = _fromCode;
    _fromCode = code;
    notifyListeners();
    _sync(() => _api.updateSettings({'defaultCurrency': code}));
  }

  void setDecimalPlaces(int value) {
    _decimalPlaces = value;
    notifyListeners();
    _sync(() => _api.updateSettings({'decimalPlaces': value}));
  }

  void setAutoRefresh(bool value) {
    _autoRefresh = value;
    _applyAutoRefresh();
    if (value) refreshRates();
    notifyListeners();
    _sync(() => _api.updateSettings({'autoRefresh': value}));
  }

  void setSaveConversions(bool value) {
    _saveConversions = value;
    notifyListeners();
    _sync(() => _api.updateSettings({'saveConversions': value}));
  }

  // ---------------------------------------------------------------------------
  // Rate alerts
  // ---------------------------------------------------------------------------

  final Map<String, RateAlert> _alerts = {...kSeedAlerts};

  /// The saved alert, or a switched-off suggestion about 1.25% above today.
  RateAlert alertFor(CurrencyPair pair) {
    final saved = _alerts[pair.key];
    if (saved != null) return saved;
    final current = rate(pair.from, pair.to);
    final suggestion = current * 1.0125;
    return RateAlert(
      target: double.parse(suggestion.toStringAsFixed(current >= 1 ? 2 : 4)),
      enabled: false,
    );
  }

  void setAlert(CurrencyPair pair, RateAlert alert) {
    _alerts[pair.key] = alert;
    notifyListeners();
    _sync(() => _api.saveAlert(pair.from, pair.to, alert.target, alert.enabled));
  }
}
