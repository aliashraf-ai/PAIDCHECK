/// Phone-specific wording for the three battery changes that keep the
/// notification listener alive (PRD 10.2). Pure data, no widgets, so the
/// brand detection is unit-testable.
library;

class BatteryGuide {
  final String brand;
  final String reason;

  /// Exactly three steps: autostart, battery, lock in recents.
  final List<(String, String)> steps;

  const BatteryGuide(this.brand, this.reason, this.steps);

  /// Brands whose skins kill background apps hardest, matched on the
  /// manufacturer string Android reports (Redmi and Poco are Xiaomi, Realme and
  /// OnePlus share Oppo's ColorOS settings, iQOO is Vivo, itel is Transsion).
  static BatteryGuide forManufacturer(String manufacturer) {
    final m = manufacturer.toLowerCase();
    bool any(List<String> names) => names.any(m.contains);

    if (any(['xiaomi', 'redmi', 'poco'])) return _xiaomi;
    if (any(['oppo', 'realme', 'oneplus'])) return _oppo;
    if (any(['vivo', 'iqoo'])) return _vivo;
    if (m.contains('tecno')) return _transsion('Tecno');
    if (m.contains('infinix')) return _transsion('Infinix');
    if (m.contains('itel')) return _transsion('itel');
    if (m.contains('samsung')) return _samsung;
    return _generic;
  }

  static const _xiaomi = BatteryGuide('Xiaomi', 'Xiaomi closes background apps to save battery.', [
    ('Allow autostart', 'Settings → Apps → Autostart'),
    ('Battery saver: No restrictions', 'App info → Battery saver'),
    ('Lock in recent apps', 'Open recents, long-press, tap the lock'),
  ]);

  static const _oppo = BatteryGuide('Oppo', 'Oppo closes background apps to save battery.', [
    ('Allow auto-launch', 'Settings → Apps → Auto launch'),
    ('Allow background activity', 'App info → Battery usage'),
    ('Lock in recent apps', 'Open recents, tap the menu, choose Lock'),
  ]);

  static const _vivo = BatteryGuide('Vivo', 'Vivo closes background apps to save battery.', [
    ('Allow autostart', 'iManager → App manager → Autostart'),
    ('Allow high background power use', 'Settings → Battery → Background power'),
    ('Lock in recent apps', 'Open recents, pull the app card down'),
  ]);

  static const _samsung = BatteryGuide('Samsung', 'Samsung can put unused apps to sleep.', [
    ('Never sleeping apps', 'Settings → Battery → Background limits'),
    ('Battery: Unrestricted', 'App info → Battery'),
    ('Lock in recent apps', 'Open recents, tap the icon, Keep open'),
  ]);

  static const _generic = BatteryGuide(
    'This phone',
    'Android can close background apps to save battery.',
    [
      ('Allow background activity', 'Settings → Apps → PaidCheck → Battery'),
      ('Battery: No restrictions', 'App info → Battery'),
      ('Lock in recent apps', 'Open recents and lock PaidCheck if you can'),
    ],
  );

  /// Tecno, Infinix and itel (HiOS / XOS) share their settings.
  static BatteryGuide _transsion(String brand) =>
      BatteryGuide(brand, '$brand closes background apps to save battery.', const [
        ('Allow autostart', 'Phone Master → Autostart'),
        ('Battery: No restrictions', 'App info → Battery'),
        ('Lock in recent apps', 'Open recents, tap the lock'),
      ]);
}
