/// The platform channels shared by the bridge ports. Each port (listener,
/// device, simulator, inbox, device key) is its own interface in its own file;
/// this is the only place the channel names live.
library;

import 'package:flutter/services.dart';

const bridgeMethods = MethodChannel('com.paidcheck/bridge');
const inboxEvents = EventChannel('com.paidcheck/inbox_events');
