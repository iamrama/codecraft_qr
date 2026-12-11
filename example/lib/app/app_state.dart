import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide settings (persisted with shared_preferences) and navigation state.
class AppState extends ChangeNotifier {
  AppState._(this._prefs) {
    themeMode = ThemeMode.values[(_prefs.getInt('theme') ?? 2).clamp(0, 2)];
    presetName = _prefs.getString('preset') ?? 'Modern';
    errorCorrection = QRErrorCorrection
        .values[(_prefs.getInt('ec') ?? QRErrorCorrection.high.index).clamp(0, 3)];
    continuousScan = _prefs.getBool('continuous') ?? false;
    restrictToArea = _prefs.getBool('restrict') ?? false;
    duplicateSeconds = _prefs.getInt('dupSec') ?? 2;
    historyEnabled = _prefs.getBool('history') ?? true;
    autoSaveScans = _prefs.getBool('autoSaveScans') ?? true;
    haptics = _prefs.getBool('haptics') ?? true;
  }

  final SharedPreferences _prefs;

  late ThemeMode themeMode;
  late String presetName;
  late QRErrorCorrection errorCorrection;
  late bool continuousScan;
  late bool restrictToArea;
  late int duplicateSeconds;
  late bool historyEnabled;
  late bool autoSaveScans;
  late bool haptics;

  /// Bottom navigation index (0 home, 1 create, 2 scan, 3 history, 4 settings).
  final ValueNotifier<int> tab = ValueNotifier(0);

  static Future<AppState> load() async {
    final s = AppState._(await SharedPreferences.getInstance());
    await CodeCraftQR.initialize(
      config: CodeCraftConfig(historyEnabled: s.historyEnabled, defaultStyle: s.defaultStyle),
    );
    return s;
  }

  /// Default style = chosen preset + chosen error correction.
  QRStyle get defaultStyle =>
      (QRStyle.presets[presetName] ?? QRStyle.modern).copyWith(errorCorrection: errorCorrection);

  QRScanConfig get scanConfig => QRScanConfig(
        mode: continuousScan ? QRScanMode.continuous : QRScanMode.single,
        restrictToScanArea: restrictToArea,
        duplicateInterval: Duration(seconds: duplicateSeconds),
      );

  void _apply() {
    CodeCraftQR.setDefaultStyle(defaultStyle);
    notifyListeners();
  }

  void setTheme(ThemeMode m) {
    themeMode = m;
    _prefs.setInt('theme', m.index);
    notifyListeners();
  }

  void setPreset(String name) {
    presetName = name;
    _prefs.setString('preset', name);
    _apply();
  }

  void setErrorCorrection(QRErrorCorrection ec) {
    errorCorrection = ec;
    _prefs.setInt('ec', ec.index);
    _apply();
  }

  void setContinuous(bool v) {
    continuousScan = v;
    _prefs.setBool('continuous', v);
    notifyListeners();
  }

  void setRestrict(bool v) {
    restrictToArea = v;
    _prefs.setBool('restrict', v);
    notifyListeners();
  }

  void setDuplicateSeconds(int v) {
    duplicateSeconds = v;
    _prefs.setInt('dupSec', v);
    notifyListeners();
  }

  void setHaptics(bool v) {
    haptics = v;
    _prefs.setBool('haptics', v);
    notifyListeners();
  }

  void setAutoSaveScans(bool v) {
    autoSaveScans = v;
    _prefs.setBool('autoSaveScans', v);
    notifyListeners();
  }

  void setHistoryEnabled(bool v) {
    historyEnabled = v;
    _prefs.setBool('history', v);
    CodeCraftQR.setHistoryEnabled(v);
    notifyListeners();
  }

  void goTo(int index) => tab.value = index;
}

/// Makes [AppState] available to the widget tree.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Reads without subscribing to changes.
  static AppState read(BuildContext context) =>
      (context.getElementForInheritedWidgetOfExactType<AppScope>()!.widget as AppScope).notifier!;
}
