/// Fixtures for the debug Notification Simulator: the packages it can pretend
/// to be and one-tap example notifications. Invented text, never real receipts.
library;

class SimulatorPackage {
  final String name;
  final String id;
  const SimulatorPackage(this.name, this.id);
}

const simulatorPackages = [
  SimulatorPackage('JazzCash', 'com.techlogix.mobilinkcustomer'),
  SimulatorPackage('Easypaisa', 'com.easypaisa.easypaisa'),
  SimulatorPackage('SadaPay', 'com.sadapay.app'),
  SimulatorPackage('NayaPay', 'com.nayapay.app'),
  SimulatorPackage('Meezan Bank', 'com.meezan.mbl'),
  SimulatorPackage('HBL Mobile', 'com.hbl.android'),
  SimulatorPackage('WhatsApp (Denied)', 'com.whatsapp'),
];

class SimulatorPreset {
  final String label;
  final String package;
  final String title;
  final String text;
  const SimulatorPreset(this.label, this.package, this.title, this.text);
}

const simulatorPresets = [
  SimulatorPreset(
    'JazzCash +',
    'com.techlogix.mobilinkcustomer',
    'JazzCash',
    'You have received Rs 1,500.00 from Ahmed Khan (03001234567). TID: ABC123456789',
  ),
  SimulatorPreset(
    'Easypaisa +',
    'com.easypaisa.easypaisa',
    'Easypaisa',
    'You have received Rs 3,200.50 from Bilal Hussain (03451234567). Transaction ID: EP9876543210',
  ),
  SimulatorPreset(
    'SadaPay +',
    'com.sadapay.app',
    'SadaPay',
    'Received Rs 2,500.00 from Zainab Tariq TID: SP456789123',
  ),
  SimulatorPreset(
    'NayaPay +',
    'com.nayapay.app',
    'NayaPay',
    'You have received Rs 4,000.00 from Usman Tariq. Reference: NP11223344',
  ),
  SimulatorPreset(
    'Meezan +',
    'com.meezan.mbl',
    'Meezan Bank',
    'Your account has been credited with PKR 15,000.00 from Fatima Bibi. Ref: MZ99887766',
  ),
  SimulatorPreset(
    'HBL +',
    'com.hbl.android',
    'HBL Mobile',
    'Credited PKR 10,000.00 from Kamran Akmal Reference: HBL554433',
  ),
  SimulatorPreset(
    'Outgoing (Reject)',
    'com.techlogix.mobilinkcustomer',
    'JazzCash',
    'You have sent Rs 2,000.00 to Hassan Raza. TID: OUT123456789',
  ),
  SimulatorPreset(
    'OTP (Reject)',
    'com.easypaisa.easypaisa',
    'Easypaisa',
    'Your OTP code is 9182. Valid for 5 minutes.',
  ),
  SimulatorPreset('WhatsApp (Denied)', 'com.whatsapp', 'WhatsApp', 'Received Rs 500 from Contact'),
];
